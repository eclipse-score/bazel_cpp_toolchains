# *******************************************************************************
# Copyright (c) 2026 Contributors to the Eclipse Foundation
#
# See the NOTICE file(s) distributed with this work for additional
# information regarding copyright ownership.
#
# This program and the accompanying materials are made available under the
# terms of the Apache License Version 2.0 which is available at
# https://www.apache.org/licenses/LICENSE-2.0
#
# SPDX-License-Identifier: Apache-2.0
# *******************************************************************************

"""Manual tests for conditional Linux toolchain features.

These targets select features explicitly through their `features` attributes.
The generic Linux toolchain enables the tested features by default, but some
emit flags only when a build mode or other inputs are present. The
`static_libgcc` feature also requires `static_link_cpp_runtimes`, which the
generic Linux profile doesn't register. See each target's comments for its
requirements.

All targets are tagged "manual" so that:
  * wildcard runs (`bazel test //...`) skip them, and
  * they are NOT part of the `//:feature_verification_tests` suite.

Run them explicitly, for example:
    bazel test --config x86_64-linux --force_pic \\
        //feature_verification/opt_in_features:force_pic_flags_test
"""

load("@rules_cc//cc:defs.bzl", "cc_test")

# ---------------------------------------------------------------------------
# Compile-side features
# ---------------------------------------------------------------------------

# per_object_debug_info -> "-gsplit-dwarf -g" (fission split DWARF).
# Only emitted when fission is active; run with:
#   bazel test --config x86_64-linux --fission=yes \
#       //feature_verification/opt_in_features:per_object_debug_info_test
cc_test(
    name = "per_object_debug_info_test",
    srcs = ["opt_in_smoke.cpp"],
    features = ["per_object_debug_info"],
    tags = ["manual"],
)

# includes -> "-include %{includes}" (force-included headers).
# The `includes` build variable is only populated for force-included headers.
cc_test(
    name = "includes_test",
    srcs = ["opt_in_smoke.cpp"],
    features = ["includes"],
    tags = ["manual"],
)

# ---------------------------------------------------------------------------
# Link-side features
# ---------------------------------------------------------------------------

# fission_support -> "-Wl,--gdb-index". Only emitted when fission is active:
#   bazel test --config x86_64-linux --fission=yes \
#       //feature_verification/opt_in_features:fission_support_test
cc_test(
    name = "fission_support_test",
    srcs = ["opt_in_smoke.cpp"],
    features = ["fission_support"],
    tags = ["manual"],
)

# linkstamps -> passes "%{linkstamp_paths}" to the linker.
# Requires linkstamp inputs and --stamp to populate linkstamp_paths.
cc_test(
    name = "linkstamps_test",
    srcs = ["opt_in_smoke.cpp"],
    features = ["linkstamps"],
    tags = ["manual"],
)

# force_pic_flags -> "-pie" for executables. Only emitted under --force_pic. The
# test asserts its own ELF type is ET_DYN (PIE), so it must be run with:
#   bazel test --config x86_64-linux --force_pic \
#       //feature_verification/opt_in_features:force_pic_flags_test
cc_test(
    name = "force_pic_flags_test",
    srcs = ["force_pic_test.cpp"],
    features = ["force_pic_flags"],
    tags = ["manual"],
)

# strip_debug_symbols -> "-Wl,-S". Emitted when debug-symbol stripping is
# requested for the link output.
cc_test(
    name = "strip_debug_symbols_test",
    srcs = ["opt_in_smoke.cpp"],
    features = ["strip_debug_symbols"],
    tags = ["manual"],
)

# static_libgcc -> "-static-libgcc" (gated on the static_link_cpp_runtimes
# feature, which must also be enabled).
cc_test(
    name = "static_libgcc_test",
    srcs = ["opt_in_smoke.cpp"],
    features = [
        "static_libgcc",
        "static_link_cpp_runtimes",
    ],
    tags = ["manual"],
)

# ---------------------------------------------------------------------------
# Convenience suite (also manual; not wired into CI).
# ---------------------------------------------------------------------------
test_suite(
    name = "opt_in_feature_tests",
    tags = ["manual"],
    tests = [
        ":fission_support_test",
        ":force_pic_flags_test",
        ":includes_test",
        ":linkstamps_test",
        ":per_object_debug_info_test",
        ":static_libgcc_test",
        ":strip_debug_symbols_test",
    ],
)
