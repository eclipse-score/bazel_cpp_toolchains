# *******************************************************************************
# Copyright (c) 2025 Contributors to the Eclipse Foundation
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

load("@rules_cc//cc/toolchains:args.bzl", "cc_args")
load("@rules_cc//cc/toolchains:feature.bzl", "cc_feature")
load("@rules_cc//cc/toolchains:feature_constraint.bzl", "cc_feature_constraint")

cc_args(
    name = "default_compile_flags_args",
    actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
    args = select(
        {
            "@platforms//os:linux": [
                "-U_FORTIFY_SOURCE",
                "-D_XOPEN_SOURCE=700",
                "-fstack-protector",
                "-fdiagnostics-color=always",
                "-fno-omit-frame-pointer",
                "-ffunction-sections",
                "-fdata-sections",
                "-fno-canonical-system-headers",
                "-no-canonical-prefixes",
                "-z noexecstack",
            ],
            "@platforms//os:qnx": [
                "-D_QNX_SOURCE",
                "-fno-canonical-system-headers",
            ],
            "//conditions:default": [],
        },
    ),
)

# x86_64 requires -m64; other architectures need no CPU flags here
cc_args(
    name = "target_cpu_flags_args",
    actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
    args = select({
        "@platforms//cpu:x86_64": ["-m64"],
        "//conditions:default": [],
    }),
    visibility = ["//visibility:public"],
)

# requires_any_of is an OR, so each std flag needs a single constraint that fully describes its case.
cc_feature_constraint(
    name = "is_c11",
    none_of = [
        "//features/native/markers:gnu11",
        "//features/native/markers:c_std_c99",
    ],
)

cc_feature_constraint(
    name = "is_gnu11",
    all_of = ["//features/native/markers:gnu11"],
    none_of = ["//features/native/markers:c_std_c99"],
)

cc_feature_constraint(
    name = "is_c99",
    all_of = ["//features/native/markers:c_std_c99"],
)

cc_args(
    name = "c_std_c99_args",
    actions = ["@rules_cc//cc/toolchains/actions:c_compile_actions"],
    args = ["-std=iso9899:1999"],
    requires_any_of = [
        ":is_c99",
    ],
    visibility = ["//visibility:public"],
)

cc_args(
    name = "c_std_c11_args",
    actions = ["@rules_cc//cc/toolchains/actions:c_compile"],
    args = ["-std=c11"],
    requires_any_of = [":is_c11"],
    visibility = ["//visibility:public"],
)

cc_args(
    name = "c_std_gnu11_args",
    actions = ["@rules_cc//cc/toolchains/actions:c_compile"],
    args = ["-std=gnu11"],
    requires_any_of = [":is_gnu11"],
    visibility = ["//visibility:public"],
)

cc_args(
    name = "default_cxx_compile_flags_args",
    actions = ["@rules_cc//cc/toolchains/actions:cpp_compile"],
    args = ["-std=c++17"] +
           select({
               "@platforms//os:qnx": [
                   "-D_QNX_SOURCE",
               ],
               "//conditions:default": [],
           }),
    visibility = ["//visibility:public"],
)

cc_feature_constraint(
    name = "is_dbg",
    all_of = ["//features/native/markers:dbg"],
)

cc_args(
    name = "dbg_compile_flags_args",
    actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
    args = [
        "-Og",
        "-g3",
    ],
    requires_any_of = [":is_dbg"],
    visibility = ["//visibility:public"],
)

cc_feature_constraint(
    name = "is_opt",
    all_of = ["//features/native/markers:opt"],
)

cc_feature_constraint(
    name = "is_fastbuild",
    all_of = ["//features/native/markers:fastbuild"],
)

cc_args(
    name = "opt_compile_flags_args",
    actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
    args = [
        "-O2",
        "-DNDEBUG",
    ],
    requires_any_of = [
        ":is_opt",
        ":is_fastbuild",
    ],
    visibility = ["//visibility:public"],
)

cc_args(
    name = "gcc_compile_flag_version_args",
    actions = ["@rules_cc//cc/toolchains/actions:compile_actions"],
    args = select({
        "@score_bazel_platform//settings:aarch64-qnx8": [
            "-V{version},gcc_nto{cpu}".format(
                cpu = "aarch64le",
                version = "12.2.0",
            ),
        ],
        "@score_bazel_platform//settings:x86_64-qnx8": [
            "-V{version},gcc_nto{cpu}".format(
                cpu = "x86_64",
                version = "12.2.0",
            ),
        ],
        "//conditions:default": [],
    }),
)

cc_feature(
    name = "default_compile_flags",
    args = [
        ":default_compile_flags_args",
        ":target_cpu_flags_args",
        ":c_std_c11_args",
        ":c_std_gnu11_args",
        ":c_std_c99_args",
        ":default_cxx_compile_flags_args",
        ":dbg_compile_flags_args",
        ":opt_compile_flags_args",
    ],
    overrides = "@rules_cc//cc/toolchains/features/legacy:default_compile_flags",
    visibility = ["//visibility:public"],
)
