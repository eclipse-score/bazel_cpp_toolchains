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

"""Compiler wrapper generated from a caller-provided template."""

def _compiler_wrapper_impl(ctx):
    templates = ctx.files._template
    if len(templates) != 1:
        fail("--//rules:compiler_wrapper_template must point to a target with exactly one file")
    compiler = ctx.executable.compiler

    # Keeps the compiler's name: build tracers such as CodeQL's recognise a
    # compiler by the name of its process.
    wrapper = ctx.actions.declare_file(compiler.basename + "_wrapper")
    ctx.actions.expand_template(
        template = templates[0],
        output = wrapper,
        substitutions = {"%{compiler}": "'" + compiler.path.replace("'", "'\"'\"'") + "'"},
        is_executable = True,
    )
    return [DefaultInfo(executable = wrapper)]

compiler_wrapper = rule(
    implementation = _compiler_wrapper_impl,
    doc = "Expands the template of `//rules:compiler_wrapper_template`; `%{compiler}` becomes the shell-quoted compiler path.",
    executable = True,
    attrs = {
        "compiler": attr.label(allow_single_file = True, executable = True, cfg = "exec", mandatory = True),
        "_template": attr.label(default = Label("//rules:compiler_wrapper_template")),
    },
)

def _exec_files_impl(ctx):
    return [DefaultInfo(files = depset(transitive = [target[DefaultInfo].files for target in ctx.attr.srcs]))]

exec_files = rule(
    implementation = _exec_files_impl,
    doc = "The files of `srcs` in the exec configuration, where `cc_toolchain_config` resolves the compilers.",
    attrs = {"srcs": attr.label_list(cfg = "exec")},
)
