<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# Toolchain tests

This separate Bazel workspace helps contributors validate toolchain
configuration and behavior. It isn't a complete platform development example.

See [Verify the toolchain](../docs/toolchain-development.md#verify-the-toolchain)
for prerequisites, native and cross-target checks, QNX emulation, and EBcLfSA
high-integrity tests. See [`tests/BUILD`](BUILD) for suite membership and the
linked test targets for individual tests.
