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

"""Generates a compiler entry point for build tracers."""

def _compiler_wrapper_impl(ctx):
    # CodeQL matches compiler process names, so retain the driver's basename.
    wrapper = ctx.actions.declare_file(ctx.label.name + "/" + ctx.executable.compiler.basename + "_wrapper")
    compiler_path = "'" + ctx.executable.compiler.path.replace("'", "'\"'\"'") + "'"
    ctx.actions.expand_template(
        template = ctx.file._template,
        output = wrapper,
        substitutions = {"%{compiler_path}": compiler_path},
        is_executable = True,
    )
    return [DefaultInfo(executable = wrapper)]

compiler_wrapper = rule(
    implementation = _compiler_wrapper_impl,
    executable = True,
    attrs = {
        "compiler": attr.label(allow_single_file = True, executable = True, cfg = "exec", mandatory = True),
        "_template": attr.label(
            default = Label("//templates:cc_bin_wrapper.template"),
            allow_single_file = True,
        ),
    },
)

def _compiler_wrapper_files_impl(ctx):
    return [DefaultInfo(files = depset(transitive = [target[DefaultInfo].files for target in ctx.attr.wrappers]))]

compiler_wrapper_files = rule(
    implementation = _compiler_wrapper_files_impl,
    attrs = {
        "wrappers": attr.label_list(cfg = "exec"),
    },
)
