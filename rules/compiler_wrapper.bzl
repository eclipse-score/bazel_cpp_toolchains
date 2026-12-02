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

"""Shell wrapper that makes a statically linked compiler visible to CodeQL.

CodeQL's C/C++ build tracer injects itself with LD_PRELOAD, so it only sees
processes started from a dynamically linked process and recognizes compilers
by their executable name. The S-CORE GCC packages are fully static. The
wrapper runs in the host's dynamically linked /bin/bash, keeps the real
compiler's name with a `_wrapper` suffix, and replaces itself with the real
compiler.
"""

def _compiler_wrapper_impl(ctx):
    compiler = ctx.file.compiler

    # The real compiler's path is resolved here rather than in the repository
    # rule, because only analysis knows the execroot-relative path of a label.
    wrapper = ctx.actions.declare_file(compiler.basename + "_wrapper")
    ctx.actions.write(
        output = wrapper,
        content = "#!/bin/bash\nexec \"{}\" \"$@\"\n".format(compiler.path),
        is_executable = True,
    )
    return DefaultInfo(
        executable = wrapper,
        runfiles = ctx.runfiles(files = [compiler]),
    )

compiler_wrapper = rule(
    implementation = _compiler_wrapper_impl,
    doc = "Generates `<compiler basename>_wrapper`, a bash script that executes the given compiler.",
    attrs = {
        "compiler": attr.label(
            allow_single_file = True,
            executable = True,
            cfg = "exec",
            mandatory = True,
            doc = "The real compiler executable.",
        ),
    },
    executable = True,
)
