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

"""Guardrail for the opt-in CodeQL compiler wrapper of Linux toolchains."""

load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")
load("@bazel_tools//tools/build_defs/cc:action_names.bzl", "ACTION_NAMES")
load("@rules_cc//cc:defs.bzl", "cc_common")
load("@rules_cc//cc:find_cc_toolchain.bzl", "find_cpp_toolchain", "use_cc_toolchain")

_COMPILER_ACTIONS = [
    ACTION_NAMES.assemble,
    ACTION_NAMES.preprocess_assemble,
    ACTION_NAMES.c_compile,
    ACTION_NAMES.cpp_compile,
    ACTION_NAMES.cpp_link_executable,
    ACTION_NAMES.cpp_link_dynamic_library,
    ACTION_NAMES.cpp_link_nodeps_dynamic_library,
]

_WRAPPER_SUFFIX = "_wrapper"

def _impl(ctx):
    cc_toolchain = find_cpp_toolchain(ctx)
    feature_configuration = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )
    enabled = ctx.attr._codeql_compiler_wrapper[BuildSettingInfo].value
    toolchain_files = [file.path for file in cc_toolchain.all_files.to_list()]

    problems = []
    for action_name in _COMPILER_ACTIONS:
        tool = cc_common.get_tool_for_action(
            feature_configuration = feature_configuration,
            action_name = action_name,
        )
        wrapped = tool.endswith(_WRAPPER_SUFFIX)
        if enabled and not wrapped:
            problems.append("{} uses {} instead of a compiler wrapper".format(action_name, tool))
        if enabled and wrapped and tool not in toolchain_files:
            problems.append("{} uses {}, which is missing from the toolchain files".format(action_name, tool))
        if not enabled and wrapped:
            problems.append("{} uses the compiler wrapper {} although the flag is off".format(action_name, tool))

    script = ctx.actions.declare_file(ctx.label.name + ".sh")
    if problems:
        message = [
            "=======================================================================",
            "CODEQL COMPILER WRAPPER GUARDRAIL FAILED",
            "=======================================================================",
            "Target: {}".format(str(ctx.label)),
            "@score_bazel_cpp_toolchains//rules:codeql_compiler_wrapper = {}".format(enabled),
            "",
            "Problems detected:",
        ]
        message.extend(["  - " + problem for problem in problems])
        message.extend([
            "",
            "Expected the compile and link actions to use the real compiler by",
            "default and <compiler>_wrapper only when the flag is set.",
            "=======================================================================",
        ])
        content = (
            "#!/usr/bin/env bash\n" +
            "cat >&2 <<'GUARDRAIL_EOF'\n" +
            "\n".join(message) + "\n" +
            "GUARDRAIL_EOF\n" +
            "exit 1\n"
        )
    else:
        content = (
            "#!/usr/bin/env bash\n" +
            "echo 'GUARDRAIL OK: compile and link actions use the {} compiler.'\n".format(
                "wrapped" if enabled else "real",
            ) +
            "exit 0\n"
        )

    ctx.actions.write(output = script, content = content, is_executable = True)
    return DefaultInfo(executable = script)

compiler_wrapper_guard_test = rule(
    implementation = _impl,
    doc = "Fails if compile and link actions don't use the CodeQL compiler wrapper exactly when it is enabled.",
    attrs = {
        "_cc_toolchain": attr.label(
            default = Label("@bazel_tools//tools/cpp:current_cc_toolchain"),
        ),
        "_codeql_compiler_wrapper": attr.label(
            default = Label("@score_bazel_cpp_toolchains//rules:codeql_compiler_wrapper"),
        ),
    },
    toolchains = use_cc_toolchain(),
    fragments = ["cpp"],
    test = True,
)
