<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# Develop and verify toolchains

This guide helps contributors add a package-backed toolchain, verify its
behavior, and configure continuous integration (CI) checks. It covers new
versions and runtime variants for supported platforms as well as the additional
work needed for a new central processing unit (CPU) or operating system. For
using an existing toolchain in a project, see
[Integrate toolchains](integration.md).

## Before you begin

- Identify the target CPU, operating system (OS), compiler or software
  development kit (SDK) version, runtime ecosystem, and execution host. The
  generated toolchains require an x86_64 Linux execution platform.
- Obtain the package and check its redistribution terms, archive URL, SHA-256,
  extraction layout, executables, headers, libraries, and target sysroot.
- Check the [version matrix](../packages/version_matrix.bzl), existing
  [package descriptors](../packages/), and
  [platform constraints](https://github.com/eclipse-score/bazel_platforms).
- Use the Bazel version in [`tests/.bazelversion`](../tests/.bazelversion).
  Obtain any package credentials, licenses, and target hardware or emulators
  required for verification. QNX package access and licensing are described in
  [Integrate toolchains](integration.md#configure-qnx-toolchains).

## Choose the scope

An existing-platform variant uses an already supported CPU and operating
system, but can introduce a compiler version, SDK, package layout, or runtime.
Follow [Add a toolchain](#add-a-toolchain).

A new platform might also require new CPU, operating system, version, or runtime
constraints and changes to the generator. The `gcc.toolchain` extension accepts
only `x86_64` or `aarch64` and `linux` or `qnx`; adding a matrix entry alone
doesn't add support for another CPU or operating system. Complete
[Extend platform support](#extend-platform-support), then follow the common
steps.

## Extend platform support

1. Define or obtain the target platform and any missing CPU, OS, version, and
   runtime constraints.
2. If the constraints or platform targets need to change, coordinate with
   [`score_bazel_platforms`](https://github.com/eclipse-score/bazel_platforms)
   maintainers.
3. Update the supported CPU or OS values and package-key resolution in
   [`extensions/gcc.bzl`](../extensions/gcc.bzl) as needed.
4. When the required constraints become available, update the
   `score_bazel_platforms` dependency in the module and test workspace.
5. Update [`rules/gcc.bzl`](../rules/gcc.bzl) and
   [`templates/BUILD.template`](../templates/BUILD.template) for the execution
   and target constraints, package labels, tool paths, and naming conventions
   that differ for the platform.
6. Review the generated
   [`cc_toolchain_config.bzl` template](../templates/cc_toolchain_config.bzl.template)
   and [gcov wrapper](../templates/cc_gcov_wrapper.template) for compiler,
   linker, archiver, coverage, and environment assumptions.
7. If the applicable [features](features.md) don't cover the platform, add or
   adapt definitions under [`features/`](../features/).
8. Select the correct ordered feature list in the generated toolchain.
9. Check compile, assembly, link, and archive actions, including sysroot and
   runtime library paths.
10. Add focused tests for the new constraints and platform-specific behavior.
11. Define how target binaries run on hardware or through an emulator; a
    successful cross-build alone doesn't verify runtime behavior.

## Add a toolchain

1. Check whether the archive provides a suitable package BUILD descriptor.
   The descriptor needs the compiler and tool labels, `sysroot_dir`, and action
   input groups required by the generator.
   Include all files needed by each action, including compiler components,
   headers, link libraries, and coverage tools. See
   [Package targets that the toolchain requires](extension.md#package-targets-that-the-toolchain-requires)
   and compare a descriptor for a similar package, such as
   [x86_64 GCC 15](../packages/linux/x86_64/gcc/15.3.0/gcc.BUILD).
2. If the archive doesn't provide a suitable descriptor, add or adapt one
   under [`packages/`](../packages/) to match the extracted archive.
3. If the package is a supported default, add an entry to
   [`packages/version_matrix.bzl`](../packages/version_matrix.bzl) with the
   resolved key, BUILD descriptor or package-provided BUILD file, URL,
   checksum, extraction prefix, and any required flags or patches. See
   `_create_and_link_sdp` in [`extensions/gcc.bzl`](../extensions/gcc.bzl)
   for how CPU, OS, version, and runtime select the key. If the package is
   project-specific instead, declare it with `gcc.sdp` and `sdp_to_link`;
   see [Use a custom toolchain](integration.md#use-a-custom-toolchain).
4. Check platform constraints and version mapping. For QNX, the matrix key
   uses the actual Software Development Platform (SDP) package version, while
   [`rules/common.bzl`](../rules/common.bzl) maps SDP versions to platform
   constraints. QNX package tool and action-file targets use CPU suffixes;
   Linux targets don't.
5. Confirm the package layout and license requirements rather than assuming
   they match an older SDK.
6. Configure the features for the compiler and runtime. For a default package,
   set package-specific include paths, linker flags, or compiler library paths
   in the corresponding matrix fields; the extension applies them through
   `_apply_matrix_defaults`. Nonempty `extra_c_compile_flags`,
   `extra_cxx_compile_flags`, and `extra_link_flags` attributes take
   precedence over their corresponding matrix defaults. When present, the
   matrix's `compiler_library_search_paths` replaces `ld_library_paths`.
   For a custom package, set these values through
   the applicable [`gcc.toolchain` attributes](extension.md#gcctoolchain-attributes).
   For shared behavior, reuse or change the relevant feature definitions
   rather than duplicating flags.
7. Verify feature ordering and default versus opt-in states in the applicable
   `make_cc_features.bzl`.
8. Declare the new toolchain in
   [`tests/MODULE.bazel`](../tests/MODULE.bazel).
9. Import the generated repository with `use_repo` in
   [`tests/MODULE.bazel`](../tests/MODULE.bazel).
10. Add a configuration to [`tests/.bazelrc`](../tests/.bazelrc) with the
    matching platform and `--extra_toolchains` label. Use an existing native or
    cross-target configuration as a model; don't select a cross target only
    through `--host_platform`.
11. Add tests for behavior or restrictions not covered by the existing suites.
12. Add suitable targets to [`tests/BUILD`](../tests/BUILD), using
    `target_compatible_with` for incompatible targets.
13. Document required feature flags, emulators, and licenses.
14. Update the relevant consumer documentation.
15. Update the Bazel lockfiles.
16. [Verify the toolchain](#verify-the-toolchain).
17. [Configure its CI gates](#configure-ci-gates).

## Verify the toolchain

Run the following examples from the [`tests/`](../tests/) workspace. Its
`MODULE.bazel` uses a local override of this repository, and its `.bazelrc`
defines the named configurations. Use the new configuration in place of
the examples when verifying a new variant.

The main suites are defined in [`tests/BUILD`](../tests/BUILD):

- `//:language_and_standards_tests`: C and C++ language and standard checks.
- `//:feature_verification_tests`: toolchain feature build and runtime checks.
- `//:guardrail_tests`: host-side checks of feature lists, legacy features, and
  Linux assembly sysroot flags. See [Guardrail tests](../tests/guardrails/README.md).
- `//:ebclfsa_hi_tests`: checks specific to the EB corbos Linux for Safety
  Applications (EBcLfSA) high-integrity profile.
- `//:all_tests`: an aggregate whose applicable members depend on platform
  compatibility and test filters.

### Verify a native Linux target

On an x86_64 Linux host, build and run the standard checks:

```bash
bazel test --lockfile_mode=error --config=x86_64-linux \
  //:language_and_standards_tests //:feature_verification_tests \
  //:guardrail_tests
```

Confirm that the selected tests pass. For the GCC 15 variant, use
`--config=x86_64-linux-gcc15`. The native Linux workflow also runs `force_pic`
and coverage checks; see
[x86_64 Linux CI](../.github/workflows/x86_64-linux.yml) for their commands.
Run manual feature tests with any build modes or inputs
specified in the
[manual feature test definitions](../tests/feature_verification/opt_in_features/BUILD).

### Verify a cross target

For example, verify an AArch64 Linux target:

1. Build the standard suites:

   ```bash
   bazel build --config=aarch64-linux \
     //:language_and_standards_tests //:feature_verification_tests
   ```

   The build checks compilation and linking; it doesn't run the AArch64 test
   binaries.

2. Run the host-side guardrails:

   ```bash
   bazel test --config=aarch64-linux //:guardrail_tests
   ```

3. Run applicable target tests on a compatible target or with a configured
   emulator and target runtime.
4. Confirm that the runner uses the target's libraries and reports test
   failures.
5. Record unavailable execution checks rather than describing a build-only
   result as a runtime pass.

### Verify QNX

With package access and a QNX license, verify the toolchain:

1. Build the standard suites:

   ```bash
   bazel build --config=x86_64-qnx \
     //:language_and_standards_tests //:feature_verification_tests
   ```

2. Provide the QNX runner's emulator and Kernel-based Virtual Machine (KVM)
   setup.
3. Run the tests:

   ```bash
   bazel test --config=x86_64-qnx //:all_tests
   ```

For the other target, use `aarch64-qnx`. These test configurations set
`--run_under` and filter to C++ tests; host-side guardrails aren't run by this
command. See the [QNX workflow](../.github/workflows/qnx.yml) for its runner,
credentials, and test configuration.

### Verify EBcLfSA high integrity

To verify the high-integrity profile:

1. Run the host-side checks:

   ```bash
   bazel test --lockfile_mode=error --config=aarch64-linux-ebclfsa-hi \
     --test_lang_filters=-cc -- //:ebclfsa_hi_tests //:guardrail_tests
   ```

2. With the AArch64 user-mode emulator installed at `/usr/bin/qemu-aarch64`,
   run the target runtime test:

   ```bash
   bazel test --lockfile_mode=error --config=aarch64-linux-ebclfsa-hi \
     --run_under=/usr/bin/qemu-aarch64 -- //ebclfsa_hi:runtime_test
   ```

The high-integrity profile has different language and runtime restrictions
from the generic Linux profile. See its
[test definitions](../tests/ebclfsa_hi/BUILD) and
[CI workflow](../.github/workflows/ebclfsa.yml).

### Confirm toolchain selection and outputs

Add `--toolchain_resolution_debug=@bazel_tools//tools/cpp:toolchain_type` to
the relevant build command and confirm that Bazel selects the intended
toolchain. Inspect compile and link commands when verifying target-specific
flags, headers, libraries, and sysroot paths. A passing test that resolves a
different toolchain doesn't validate the new variant.

Confirm that the applicable tests actually ran; compatibility constraints and
test filters can exclude targets. To verify coverage for x86_64 Linux, run:

```bash
bazel coverage --lockfile_mode=error --config=x86_64-linux \
  --combined_report=lcov -- //feature_verification:coverage_test
```

Inspect `bazel-out/_coverage/_coverage_report.dat` in the `tests/` workspace.
Confirm that the report contains `SF:` source file entries and `DA:` line
coverage entries. Other platforms need a suitable coverage configuration and a
compatible target execution environment; not every platform workflow runs
coverage. Record the configurations, build checks, executed tests, and any
unavailable checks and prerequisites in the change description.

## Configure CI gates

1. Add the configuration to an existing platform workflow or create a
   workflow under [`.github/workflows/`](../.github/workflows/).
2. Follow the existing triggers for pull requests, pushes, and merge groups.
3. Use `working-directory: ./tests` for commands in the test workspace.
4. Select a runner with package access and the execution environment needed
   by the toolchain.
5. Add separate build, host-side guardrail, and target runtime checks where
   applicable, using the same configurations and flags as the locally verified
   commands.
6. For cross targets, label build-only checks accurately.
7. For cross targets with an available runner, add target execution.
8. For a version matrix, give each configuration a distinguishable job or
   matrix name with its corresponding Bazel config. Use the
   [AArch64 Linux workflow](../.github/workflows/aarch64-linux.yml) for
   cross-build checks, the [x86_64 Linux workflow](../.github/workflows/x86_64-linux.yml)
   for native execution, and the [EBcLfSA workflow](../.github/workflows/ebclfsa.yml)
   for emulated target execution. The
   [AutoSD workflow](../.github/workflows/autosd.yml) shows a variant-specific
   feature override; don't copy that override to unrelated toolchains.
9. For restricted packages or licensed environments, follow the
   [QNX workflow](../.github/workflows/qnx.yml): use the appropriate reusable
   workflow, credential helper, runner, and repository secrets. Never put
   credentials in workflow files or logs.
10. Confirm that the workflow can access its prerequisites on the events where
    it is expected to run.
11. Commit updated lockfiles, using `--lockfile_mode=error` in CI where the
    workflow enforces a checked-in lockfile.
12. Confirm that the job fails on compilation errors, failed tests, or missing
    prerequisites instead of reporting success after skipping required
    validation.
13. Verify the resulting checks on a pull request and, where applicable, a
    merge-group run.
14. Configure repository branch protection or rulesets to require the desired
    status checks; adding a workflow alone doesn't make its checks mandatory.
    Coordinate this repository setting with a maintainer.

## Review checklist

- [ ] Package metadata, tools, sysroot, and action inputs match the archive.
- [ ] Platform constraints resolve the intended toolchain and variant.
- [ ] Feature order, compile and link behavior, and runtime requirements match
      the target.
- [ ] Applicable build, guardrail, and runtime checks pass, or their missing
      prerequisites and coverage gaps are recorded.
- [ ] CI runs the intended checks, and required status checks are configured
      separately where needed.
- [ ] Consumer documentation and lockfiles reflect the new toolchain.
