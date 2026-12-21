<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# GCC extension API

Use this reference to configure the `gcc` module extension in your Bazel
module. It describes the extension tags, attributes, and package requirements
for this repository revision. For configuration examples, see
[Integrate toolchains](integration.md).

## Extension entry point

The root module uses the `gcc` module extension from
`@score_bazel_cpp_toolchains//extensions:gcc.bzl`. The extension rejects
declarations from non-root modules.

For example:

```starlark
bazel_dep(name = "score_bazel_cpp_toolchains", version = "1.1.0")

gcc = use_extension("@score_bazel_cpp_toolchains//extensions:gcc.bzl", "gcc")

gcc.toolchain(
    name = "score_gcc_toolchain",
    target_cpu = "x86_64",
    target_os = "linux",
    version = "12.2.0",
    use_default_package = True,
)

use_repo(gcc, "score_gcc_toolchain")
```

## Public tags

`gcc.toolchain(...)`

Declares a toolchain repository to generate.

`gcc.sdp(...)`

Declares a package archive explicitly when you don't use a default package
from the version matrix. The extension forwards its archive attributes to
the repository's `http_archive` wrapper, which handles GitHub release asset
API URLs separately.

## `gcc.toolchain(...)` attributes

The following attributes are required:

- `name` (string): generated toolchain repository name; there is no default.
- `target_cpu` (string): `x86_64` or `aarch64`.
- `target_os` (string): `linux` or `qnx`.

All other attributes are optional unless stated otherwise.

Common package selection attributes:

- `use_default_package` (boolean, default `False`): whether to use a package
  from the version matrix.
- `version` (string, default `""`): GCC version, for example `12.2.0` or
  `15.3.0`. See the [version matrix](../packages/version_matrix.bzl). For
  QNX toolchains with an `sdp_version`, the extension defaults or validates
  `version` against the known GCC version for the SDP major release.
- `sdp_version` (string, default `""`): version of the SDP package.
- `sdk_version` (string, default `""`): SDK version, an alternative identifier
  used in matrix resolution.
- `sdp_to_link` (string, default `""`): name of the toolchain package to link
  with this toolchain. Set it together with `use_default_package = False` to
  link a package declared with `gcc.sdp`. Setting it together with
  `use_default_package = True` is an error.
- `use_system_toolchain` (boolean, default `False`): skips default package
  linking. Its full system-toolchain behavior is not documented; check the
  implementation before relying on it.

Flag and runtime attributes (lists default to `[]` and strings to `""`):

- `extra_compile_flags` (string list): additional flags passed to the compiler.
- `extra_c_compile_flags` (string list): additional flags passed to the C
  compiler.
- `extra_cxx_compile_flags` (string list): additional flags passed to the C++
  compiler.
- `extra_link_flags` (string list): additional flags passed to the linker.
- `extra_known_features` (label list): extra `cc_feature` features to add in
  an initially disabled state. See [Feature injection](#feature-injection).
- `extra_enabled_features` (label list): extra `cc_feature` features to add in
  an initially enabled state. See [Feature injection](#feature-injection).
- `ld_library_paths` (string list): paths relative to the execution root for
  the tool binaries' `LD_LIBRARY_PATH`. The Linux feature list enables this
  setting. A default matrix entry that specifies
  `compiler_library_search_paths` replaces this list.
- `runtime_ecosystem` (string, default `""`): identifies the system-level
  runtime environment that a target is built to run in. Unless
  `use_base_constraints_only` is enabled, the value is included in the
  target constraints and toolchain name. On Linux, `ebclfsa-hi` selects the
  EBcLfSA high-integrity feature list; see
  [Toolchain features](features.md). For other values, see
  the runtime constraints in
  [`score_bazel_platforms`](https://github.com/eclipse-score/bazel_platforms).
- `use_base_constraints_only` (boolean, default `False`): experimental.
  If true, omits version and runtime constraints from the toolchain target
  constraints and name. Toolchains with the same CPU and OS constraints can
  then match the same target platform.

QNX-specific attributes:

- `license_path` (string): path to the shared license file, default
  `/opt/score_qnx/license/licenses`.
- `license_info_variable` (string, default `""`): QNX license info variable.
- `license_info_url` (string, default `""`): URL of the QNX license server.

## `gcc.sdp(...)` attributes

The `gcc.sdp` tag defines a package archive. Archive attributes correspond to
the identically named `http_archive` attributes. Specify a package name for
an explicit declaration; the tag's declared default is an empty string.

- `name` (string, default `""`): package repository name.
- `build_file` (label, default `None`): BUILD file for the archive.
- `url` (string, default `""`): URL of the toolchain archive.
- `sha256` (string, default `""`): checksum of the archive.
- `type` (string, default `""`): archive type, such as `tar.gz`; required for
  URLs without an archive extension.
- `strip_prefix` (string, default `""`): archive extraction prefix.
- `files` (string-to-label dictionary, default `{}`): paths to file labels
  to overlay on the repository as symlinks.
- `patches` (label list, default `[]`): patches to apply to the archive.
- `patch_args` (string list, default `[]`): arguments given to the patch tool.
  The effective default strip level is `-p0` (see
  `patch_strip`); `-p1` is usually needed for patches generated by Git.
  Arguments other than `-p` cause Bazel to use a patch command-line tool.
  Only affects files in `patches`.
- `patch_cmds` (string list, default `[]`): Bash commands run in the extracted
  archive root after extraction.
- `patch_strip` (integer, default `0`): equivalent to inserting `-pN` at the
  beginning of `patch_args` for value `N`.
- `patch_tool` (string, default `""`): patch utility to use instead of the
  Bazel-native implementation.

Archive attributes can be supplied either directly through `gcc.sdp(...)` or
through `packages/version_matrix.bzl`. Matrix entries can supply `patches`,
`patch_cmds`, `files`, `patch_args`, `patch_strip`, and `patch_tool`. If a
matrix entry omits `patch_args`, `patch_strip`, or `patch_tool`, the extension
uses the defaults documented for those attributes.

For default QNX packages, the extension derives the repository name from the
SDP version, so toolchains for different CPUs can share a package. For
example, SDP 8.0.5 uses `qnx_sdp_8_0_5_pkg`. Other default packages use the
toolchain name followed by `_pkg`. The default SDP 8.0.5 and 8.0.6 packages
are private; see [Private GitHub release assets](#private-github-release-assets)
for download authentication.

### Package targets that the toolchain requires

The generated toolchain reads tools and action input groups from the package
repository. If you supply your own `build_file`, define the following targets
in it:

- `cc`, `cxx`: compiler tools, used without a suffix.
- `ar`, `gcov`, `strip`: tools. The extension adds a CPU suffix for QNX packages.
- `sysroot_dir`: the Linux sysroot used by sysroot argument rules.
- `ar_files`, `as_files`, `compiler_files`, `coverage_files`, `dwp_files`,
  `linker_files`, `objcopy_files`, `strip_files`: the file groups that the
  generated toolchain uses for the matching tools. The
  `coverage_files` group needs to contain the `gcov` binary and its runtime
  dependencies. The extension adds the generated `gcov_wrapper` script itself.

For QNX toolchains, the extension appends `_CPU` to the targets in the
second and third bullets, where `CPU` is the `target_cpu` value. For example,
the targets include `ar_x86_64` and `compiler_files_x86_64`. For Linux
toolchains, these targets have no suffix. The targets in the first bullet
never have a suffix.

QNX packages also need a `target_dir` target for the generated `io_pkt_ddk`
feature. Package layouts must also match the paths used by the generated
`gcov_wrapper`. For Linux, it expects
`bin/CPU-unknown-linux-gnu-gcov` relative to the package root. For QNX, it
expects the target-specific `gcov` binary under
`host/linux/x86_64/usr/bin/`. See the [repository rule](../rules/gcc.bzl)
for the QNX executable names.

A package that doesn't need a separate file group can define the target as an
`alias` to `all_files` or to an empty `filegroup`, as the Linux package
descriptors under `packages/` do.

### Private GitHub release assets

The extension instantiates archives through the `http_archive` wrapper in
`rules/http_archive.bzl`, which supports the attributes used by the extension.
If `url` is a GitHub REST API release asset URL
(`https://api.github.com/repos/OWNER/REPO/releases/assets/ASSET_ID`), the
wrapper uses the `github_release_archive` repository rule from
`rules/github_release_archive.bzl`; all other URLs go to the native
`http_archive`.
The attributes stay the same, but `sha256` and `type` are mandatory.
Bazel 8's downloader sends a browser-like `Accept` header, so GitHub returns
JSON metadata instead of the archive. The wrapper uses the helper for matching
API asset URLs regardless of the Bazel version.

`tools/fetch_github_release_asset.py` downloads the asset and hands it to
Bazel as a local file, so the checksum check and the repository cache still
apply.
If the archive is available in the repository cache or Bazel's distdir, no
token or network access is needed to retrieve that archive.
The short-lived signed download URL never reaches Bazel, so it does not
appear in the console output or the Build Event Protocol.
On a cache miss, the script requires `python3` on the host and reads the token
in this order:

- `SCORE_GITHUB_TOKEN`, `GITHUB_TOKEN` or `GH_TOKEN`
- the netrc entry for `api.github.com` or `github.com` (`$NETRC` or `~/.netrc`)

The token needs read access to the repository contents.
It is not part of the repository definition, so rotating it does not trigger
a refetch.
No `--credential_helper` is needed for these URLs.

To declare such a package, use a call like the following:

```starlark
gcc.sdp(
    name = "my_qnx_sdp_pkg",
    build_file = "//toolchains:qnx_sdp.BUILD",
    sha256 = "ASSET_SHA256",
    type = "tar.gz",
    url = "https://api.github.com/repos/OWNER/REPO/releases/assets/ASSET_ID",
)
```

Replace `ASSET_SHA256` with the checksum of the asset, and replace `OWNER`,
`REPO`, and `ASSET_ID` with the repository owner, the repository name, and the
numeric ID of the release asset. Use a `build_file` label that describes the
selected package.

## Feature injection

`extra_known_features` and `extra_enabled_features` let a workspace add
rule-based `cc_feature` targets (defined outside this repository) to the
generated toolchain:

- `extra_known_features` — registers external features so they can be toggled
  per target using the `features` attribute or build-wide using `--features`.
- `extra_enabled_features` — registers *and* enables external features by
  default.

If an injected feature depends on other features that the toolchain doesn't
already provide, include those features in the injection attributes as well.
The injection doesn't automatically register dependent features.

Sanitizers are one use case: they are defined by the `score_cpp_policies`
module and brought into the toolchain through these attributes. See
[Toolchain features](features.md#sanitizers-linux-opt-in).

Feature injection is a migration bridge with limited integration: it does not
perform additional correctness checks or handle feature `data` files. See
the attribute documentation in [`gcc.bzl`](../extensions/gcc.bzl).

## Toolchain registration

Declaring a toolchain repository doesn't register it. For registration and
selection examples, see [Integrate toolchains](integration.md).

## Migration to the explicit-feature model

The generated toolchains run under Bazel's explicit-feature model
(`no_legacy_features`), so behaviors that Bazel adds implicitly in its legacy
model are not automatic. For available features and how to configure them,
see [Toolchain features](features.md).

## Behavior notes

- When `use_default_package` is enabled, the version matrix can supply extra
  C, C++, and link flags required by non-standard sysroot layouts. A
  nonempty list in the corresponding toolchain attribute replaces the matrix
  list; the lists aren't combined.
- Sanitizer features are not registered automatically. They are defined by the
  `score_cpp_policies` module and made available through *feature injection* —
  the `extra_known_features` / `extra_enabled_features` attributes on
  `gcc.toolchain(...)`. See
  [Toolchain features](features.md#sanitizers-linux-opt-in)
  for the injected feature names.
- QNX toolchains use additional licensing and include-path parameters that do
  not apply to Linux toolchains.
