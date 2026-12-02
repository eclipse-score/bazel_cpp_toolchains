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

"""Default compile flags for Linux toolchains driven by clang."""

load("@rules_cc//cc/toolchains:args.bzl", "cc_args")
load("@rules_cc//cc/toolchains:feature.bzl", "cc_feature")

# Same as the generic Linux defaults, minus the GCC-only
# -fno-canonical-system-headers and the misplaced "-z noexecstack".
cc_args(
    name = "compile_flags_args",
    actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
    args = [
        "-U_FORTIFY_SOURCE",
        "-D_XOPEN_SOURCE=700",
        "-fstack-protector",
        "-fdiagnostics-color=always",
        "-fno-omit-frame-pointer",
        "-ffunction-sections",
        "-fdata-sections",
        "-no-canonical-prefixes",
    ],
)

cc_feature(
    name = "compile_flags",
    args = [
        ":compile_flags_args",
        "//features/native/default_compile_flags:target_cpu_flags_args",
        "//features/native/default_compile_flags:c_std_c11_args",
        "//features/native/default_compile_flags:c_std_gnu11_args",
        "//features/native/default_compile_flags:c_std_c99_args",
        "//features/native/default_compile_flags:default_cxx_compile_flags_args",
        "//features/native/default_compile_flags:dbg_compile_flags_args",
        "//features/native/default_compile_flags:opt_compile_flags_args",
    ],
    feature_name = "default_compile_flags",
    visibility = ["//visibility:public"],
)
