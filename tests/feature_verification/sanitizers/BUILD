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

"""Smoke tests for GCC sanitizer feature injection on Linux x86_64.

Run the supported runtime checks with `bazel test --config=x86_64-linux
//feature_verification/sanitizers:sanitizer_tests` or the matching GCC 15
configuration. Build `:tsan_test` separately to verify its compile and link
flags; TSan execution depends on the host kernel's memory layout.
"""

load("@rules_cc//cc:defs.bzl", "cc_test")

_LINUX_X86_64 = [
    "@platforms//cpu:x86_64",
    "@platforms//os:linux",
]

cc_test(
    name = "asan_test",
    srcs = ["sanitizer_smoke.cpp"],
    features = ["score_asan"],
    tags = ["manual"],
    target_compatible_with = _LINUX_X86_64,
)

cc_test(
    name = "lsan_test",
    srcs = ["sanitizer_smoke.cpp"],
    features = ["score_lsan"],
    tags = ["manual"],
    target_compatible_with = _LINUX_X86_64,
)

cc_test(
    name = "tsan_test",
    srcs = ["sanitizer_smoke.cpp"],
    features = ["score_tsan"],
    tags = ["manual"],
    target_compatible_with = _LINUX_X86_64,
)

cc_test(
    name = "ubsan_test",
    srcs = ["sanitizer_smoke.cpp"],
    features = ["score_ubsan_gcc"],
    tags = ["manual"],
    target_compatible_with = _LINUX_X86_64,
)

test_suite(
    name = "sanitizer_tests",
    tags = ["manual"],
    tests = [
        ":asan_test",
        ":lsan_test",
        ":ubsan_test",
    ],
)
