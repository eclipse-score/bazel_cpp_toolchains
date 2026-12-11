<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# S-CORE Bazel C/C++ toolchains

This repository provides Bazel configuration for external Linux and QNX C/C++
toolchain packages. It does not contain compiler binaries.

## Use a toolchain

For an overview and suggested reading order, start with the
[documentation](docs/README.md). To add a toolchain to your Bazel module, see
[Integrate toolchains](docs/integration.md).

## Develop toolchain support

The [`tests/`](tests/) directory contains a separate Bazel workspace for
toolchain validation.
