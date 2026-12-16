<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# Bazel C/C++ toolchains

## Introduction

This overview is the starting point for consumers and contributors of the
`score_bazel_cpp_toolchains` Bazel module. It explains the module's purpose,
its configuration model based on a Bazel module extension, and the repository
structure. It doesn't provide a toolchain setup or platform integration guide.

## Purpose and scope

The module provides Bazel C and C++ toolchain configurations for Linux and QNX.
It separates the configuration of compilers, tools, flags, and platform
constraints from the packages that supply the toolchain binaries.

The repository doesn't contain compiler binaries. The module references
packages for supported platforms and fetches them from external URLs. Some
packages are private and restricted to authorized S-CORE committers and
members. Packages can also require separate credentials or licenses.

## Supported platforms

The repository defines toolchains for x86_64 and AArch64 Linux and QNX
targets. Linux configurations include runtime-specific variants such as
AutoSD and EB corbos Linux for Safety Applications (EBcLfSA). The generated
toolchains require an x86_64 Linux execution platform.

Available packages, versions, and configurations depend on the module version
you use. For the defaults in this repository revision, see the
[version matrix](../packages/version_matrix.bzl).

## Configuration model

As a consumer, you declare a toolchain through the
[`gcc` module extension](../extensions/gcc.bzl). The extension can select a
default package from the version matrix or use an explicitly declared package.
It creates repositories for the package and generated toolchain configuration.

Bazel selects the toolchain using its target and execution platform
constraints. Your project must make the generated toolchain available and
select a compatible target platform.

## Repository structure

The main components are:

- [`extensions/`](../extensions/): module extension and toolchain declarations.
- [`packages/`](../packages/): default package metadata and BUILD descriptors.
- [`rules/`](../rules/): repository rules and shared configuration helpers.
- [`features/`](../features/): compiler and linker features for the toolchains.
- [`templates/`](../templates/): templates for generated toolchain repositories.
- [`tools/`](../tools/): package download and authentication helpers.
- [`tests/`](../tests/): a separate Bazel workspace for toolchain validation.
- [`docs/`](./): the documentation set that starts with this README.

## Documentation map

Use the documentation in this order to integrate a toolchain:

1. Read this overview to understand the module's purpose, supported platforms,
   configuration model, and repository structure.
2. Follow [Integrate toolchains](integration.md) to add the module to your
   Bazel project and configure Linux toolchains, including runtime-specific
   targets, or an x86_64 QNX toolchain. The guide covers default and custom
   Linux packages, and project-provided or locally built QNX SDP packages.
3. Consult the following references when you need more configuration details.
   You can use them in either order:

   - [Extension API](extension.md): look up `gcc.toolchain` and `gcc.sdp`
     attributes, package requirements, and feature injection.
   - [Toolchain features](features.md): find feature behavior, default states,
     and ways to configure features.

The following topics are planned:

- `requirements.md`: module dependencies and prerequisites for each toolchain.
- `structure.md`: the purpose of each repository directory.
- `validation.md`: test suites, the validation process, and
  continuous integration (CI) quality gates.

The documentation is organized by topic, rather than by consumer or
contributor. Dedicated contributor guidance will cover the rules for adding
or modifying a toolchain.
