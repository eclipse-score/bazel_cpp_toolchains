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

"""Checks the compiler drivers selected for CodeQL builds."""

load("@bazel_tools//tools/build_defs/cc:action_names.bzl", "ACTION_NAMES")
load("@rules_cc//cc:defs.bzl", "cc_common")
load("@rules_cc//cc:find_cc_toolchain.bzl", "find_cpp_toolchain", "use_cc_toolchain")

def _impl(ctx):
    features = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = find_cpp_toolchain(ctx),
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )

    # The wrapper keeps the compiler's name: CodeQL's tracer recognises a
    # compiler by the name of its process (e.g. `*gcc*`, `*g++*`).
    actions = [
        (ACTION_NAMES.assemble, "gcc_wrapper"),
        (ACTION_NAMES.preprocess_assemble, "gcc_wrapper"),
        (ACTION_NAMES.c_compile, "gcc_wrapper"),
        (ACTION_NAMES.cpp_compile, "g++_wrapper"),
        (ACTION_NAMES.cpp_link_executable, "g++_wrapper"),
        (ACTION_NAMES.cpp_link_dynamic_library, "g++_wrapper"),
        (ACTION_NAMES.cpp_link_nodeps_dynamic_library, "g++_wrapper"),
    ]
    for action, wrapper in actions:
        tool = cc_common.get_tool_for_action(feature_configuration = features, action_name = action)
        uses_wrapper = tool.endswith("_wrapper")
        if (ctx.attr.expect_wrappers and not tool.endswith("-" + wrapper)) or (not ctx.attr.expect_wrappers and uses_wrapper):
            fail("{} uses unexpected tool {} (expect_wrappers = {})".format(action, tool, ctx.attr.expect_wrappers))

    script = ctx.actions.declare_file(ctx.label.name + ".sh")
    ctx.actions.write(script, "#!/bin/bash\nexit 0\n", is_executable = True)
    return DefaultInfo(executable = script)

codeql_wrapper_guard_test = rule(
    implementation = _impl,
    attrs = {
        "expect_wrappers": attr.bool(),
        "_cc_toolchain": attr.label(default = Label("@bazel_tools//tools/cpp:current_cc_toolchain")),
    },
    toolchains = use_cc_toolchain(),
    fragments = ["cpp"],
    test = True,
)
