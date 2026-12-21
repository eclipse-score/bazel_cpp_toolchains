<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# Toolchain features

Use this reference to configure features in the generic Linux and QNX
toolchain profiles. It describes the features and their default states.
Feature definitions are in
[`features/`](../features/); the ordered profile lists are in
[`features/custom/`](../features/custom/).

The EB corbos Linux for Safety Applications (EBcLfSA) high-integrity profile
uses a [separate feature list](../features/custom/ebclfsa_hi/make_cc_features.bzl).
The generic Linux descriptions don't all apply to that profile. For example,
it uses a different `default_compile_flags` implementation and omits
`default_link_flags`, dynamic linking, and coverage features.

The generic Linux and QNX toolchains, and the high-integrity profile, enable
**`no_legacy_features`**, which turns off the features Bazel would otherwise
add implicitly. Toolchain flags come from explicitly declared features and
other toolchain wiring. If your builds depended on implicit legacy behavior,
configure the features needed by your build.

Each entry is tagged with the generic platform(s) it applies to: **(both)**,
**(Linux)**, or **(QNX)**. Unless noted as *opt-in (disabled by default)* or a
build-mode marker, a feature is enabled by default.

> **Note:** The order of features in the toolchain's profile list determines
> their flag order. Changing the order in a target's `features` attribute
> doesn't reorder those flags.

## Configure features

Use the `features` attribute on a C++ target or package to enable a known
feature. Prefix its name with `-` to disable it. You can also use Bazel's
`--features` flag for the target configuration or `--host_features` for the
host configuration.

To add features defined outside this module, use the `extra_known_features`
or `extra_enabled_features` attributes; see
[Feature injection](extension.md#feature-injection).

## Capability markers

- **`no_legacy_features`** (both) — Disables Bazel's implicit legacy features.
- **`supports_pic`** (both) — Declares position-independent-code support.
- **`supports_dynamic_linker`** (both) — Declares dynamic-linking support.
- **`supports_fission`** (Linux) — Declares Fission (split DWARF) support.
- **`supports_header_path_normalization`** (Linux) — Suppresses absolute-path
  warnings for system headers.
- **`dbg`** / **`opt`** (both) — Well-known build-mode markers used to select flags.
- **`gnu11`** / **`c_std_c99`** (both, opt-in) — Select GNU C11 or C99
  compilation instead of the default C11 mode. If both are enabled, C99 takes
  precedence.

## Compilation

- **`unfiltered_compile_flags`** (both) — Redacts `__DATE__`/`__TIME__`/`__TIMESTAMP__`
  for reproducible builds.
- **`default_compile_flags`** (both) — Core compile flags plus build-mode
  variants: `dbg` uses `-Og -g3`, `opt` uses `-O2 -DNDEBUG`, and `fastbuild`
  does not add those mode-specific flags (exact core flags differ per target).
- **`pic`** (both) — Emits `-fPIC` when the `pic` build variable is available.
- **`random_seed`** (both) — Emits `-frandom-seed=<output_file>` for
  deterministic output.
- **`include_paths`** (both) — Emits `-iquote` / `-I` / `-isystem` from the
  `quote_include_paths`, `include_paths`, and `system_include_paths` variables.
- **`preprocessor_defines`** (both) — Emits `-D` defines (from `defines` /
  `local_defines`).
- **`includes`** (Linux) — Emits `-include <hdr>` for force-included headers.
- **`user_compile_flags`** (both) — Passes through user-supplied compile flags
  (`copts`).
- **`compiler_input_flags`** (both) — `-c` and the source file.
- **`compiler_output_flags`** (both) — `-S` / `-E` / `-o` output flags.
- **`compiler_library_search_paths`** (Linux) — Sets `LD_LIBRARY_PATH` for
  tool binaries when library paths are configured.
- **`dependency_file`** (both) — Generates `.d` dependency files. On QNX,
  the opt-in **`dependency_file_named_implicitly`** marker toggles between
  explicit and implicit naming.
- **`per_object_debug_info`** (Linux) — Emits `-gsplit-dwarf -g` under
  `--fission` (guarded; no-op otherwise).

## Link and archive features

- **`archiver_flags`** (both) — `ar` flags (`rcsD`) and the object-file list for
  static archives.
- **`user_link_flags`** (both) — Passes through user-supplied link flags
  (`linkopts`).
- **`linker_param_file`** (both) — Uses `@param_file` for linker/archiver args.
- **`default_link_flags`** (both) — Default/hardening link flags (exact flags
  differ per target and build mode).
- **`library_search_directories`** (both) — Emits `-L` search paths.
- **`runtime_library_search_directories`** (both) — Emits `-Wl,-rpath` entries
  using `$ORIGIN` for Linux `cc_test` targets and `$EXEC_ORIGIN` for other
  Linux targets and QNX targets.
- **`shared_flag`** (both) — `-shared` for dynamic libraries.
- **`output_execpath_flags`** (both) — `-o` for the link output.
- **`libraries_to_link`** (both) — Handles whole-archive, static, object-file,
  dynamic, and versioned-dynamic library linking.
- **`sysroot_link_flags`** (Linux) — Adds `--sysroot` / `-Wl,--sysroot` at link,
  and `--sysroot` for assemble/preprocess-assemble actions (preprocessed `.S`
  sources need it to resolve sysroot headers).

### Conditional and opt-in link features (Linux)

These features are enabled by default except where noted. Most emit flags only
when the relevant build variable or feature is present:

- **`fission_support`** — `-Wl,--gdb-index` under `--fission`.
- **`linkstamps`** — Passes `%{linkstamp_paths}` to the linker (`--stamp`).
- **`force_pic_flags`** — `-pie` for executables under `--force_pic`.
- **`strip_debug_symbols`** — `-Wl,-S` when Bazel provides the
  `strip_debug_symbols` build variable.
- **`static_libgcc`** — `-static-libgcc` when `static_link_cpp_runtimes` is
  enabled. The generic Linux profile doesn't itself register that marker.
- **`fully_static_link`** — `-static` for executable and dynamic-library link
  actions. **Opt-in (disabled by default)**. It requires static system
  archives, which aren't available in some packages, such as AutoSD.

## Warning features

The warning-level features (`minimal_warnings`, `strict_warnings`,
`all_wall_warnings`, `warnings_as_errors`) are defined in
[`score_cpp_policies`](https://github.com/eclipse-score/score_cpp_policies),
not in this toolchain. Provide them through *feature injection* with the
`extra_known_features` / `extra_enabled_features` attributes on
`gcc.toolchain(...)`. For the policy definitions and version requirements,
see the [warnings documentation](https://github.com/eclipse-score/score_cpp_policies/blob/main/docs/warnings.md).

## Sanitizers (Linux, opt-in)

Sanitizers are **not** defined by this toolchain. They are provided as
rule-based `cc_feature` definitions by the `score_cpp_policies` module and made
available through *feature injection* — the `extra_known_features` /
`extra_enabled_features` attributes on `gcc.toolchain(...)`. The former makes
them available as opt-in features; the latter enables them by default.

- **`score_asan`** — AddressSanitizer (`-fsanitize=address`).
- **`score_lsan`** — LeakSanitizer (`-fsanitize=leak`).
- **`score_tsan`** — ThreadSanitizer (`-fsanitize=thread`).
- **`score_ubsan_gcc`** / **`score_ubsan_clang`** — compiler-specific
  UndefinedBehaviorSanitizer features.
- **`score_tysan`** — TypeSanitizer (`-fsanitize=type`, Clang/LLVM only).

The available names depend on the policy module version. See the
[`score_cpp_policies` sanitizer documentation](https://github.com/eclipse-score/score_cpp_policies/blob/main/sanitizers/README.md)
for registration requirements, supported combinations, and usage. Feature
injection has limitations; see [Feature injection](extension.md#feature-injection).

## Thread support

- **`use_pthread`** (Linux) — Links with `-pthread`.

## Extra flag hooks (template-substituted)

- **`extra_compile_flags`** (both) — Extra flags for all compile actions.
- **`extra_c_compile_flags`** / **`extra_cxx_compile_flags`** (both) — Extra C /
  C++ compile flags.
- **`extra_link_flags`** (both) — Extra link flags.

## Coverage

- **`coverage`** (both, opt-in) — Base coverage feature.
- **`gcc_coverage_map_format`** (both, opt-in) — Requires `coverage`; adds
  `-fprofile-arcs -ftest-coverage` at compile time, `--coverage` at link time
  on Linux, and `-lgcov` at link time on QNX.

## QNX environment

- **`sdp_env`** (QNX) — Injects QNX SDP environment variables (`QNX_HOST`,
  `QNX_TARGET`, and license settings) into compile and link actions.
- **`gcc_version_flags`** (QNX) — Selects the QNX compiler version and CPU.
- **`io_pkt_ddk`** (QNX, opt-in) — Adds C compilation flags and headers for
  QNX io-pkt drivers and modules.