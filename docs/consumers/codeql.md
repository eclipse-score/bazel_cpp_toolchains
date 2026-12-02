<!-- ----------------------------------------------------------------------------
  Copyright (c) 2026 Contributors to the Eclipse Foundation

  See the NOTICE file(s) distributed with this work for additional
  information regarding copyright ownership.

  This program and the accompanying materials are made available under the
  terms of the Apache License Version 2.0 which is available at
  https://www.apache.org/licenses/LICENSE-2.0

  SPDX-License-Identifier: Apache-2.0
----------------------------------------------------------------------------- -->

# Analyze C/C++ code with CodeQL

This guide helps module maintainers create a CodeQL database from a Bazel
build that uses a Linux toolchain from this module. QNX toolchains need no
extra configuration.

## Why the Linux compilers need a wrapper

CodeQL's C/C++ build tracer is a shared library that the dynamic loader
injects into each new process through `LD_PRELOAD`. Inside the process, it
compares the executable name with known compiler names and, on a match,
records the command line for extraction. A statically linked program never
runs the dynamic loader, so the tracer never runs inside it. The S-CORE GCC
packages are statically linked, so a traced `bazel build` extracts no
compilations.

The `@score_bazel_cpp_toolchains//rules:codeql_compiler_wrapper` flag makes
every Linux toolchain call its compilers through a generated bash script. The
script keeps the compiler's name with a `_wrapper` suffix, for example
`x86_64-unknown-linux-gnu-gcc_wrapper`, and replaces itself with the real
compiler through `exec`. Bash is dynamically linked, so the tracer runs inside
the script, recognizes the compiler name and records the command line. The
CodeQL extractor also calls the wrapper to read the compiler's built-in macros
and include paths.

The compilers themselves stay statically linked and produce the same output.
A dynamically linked compiler would be visible to the tracer without a
wrapper, but it would make every build depend on the host's C library, which
the static packages avoid. With the wrapper, only builds that set the flag
depend on the host, through `/bin/bash`. The flag is therefore off by default.
Without it, the generated toolchains are unchanged: compile and link actions
keep their command lines and inputs, so cached results stay valid.

## Enable the wrapper

1. Add a configuration to `.bazelrc` that you use only for CodeQL builds:

   ```text
   build:codeql --@score_bazel_cpp_toolchains//rules:codeql_compiler_wrapper
   ```

2. Trace a build with that configuration and the toolchain configuration of
   your module. The tracer's environment variables, such as `LD_PRELOAD`,
   reach Bazel's actions only through `--action_env`, and the extractor writes
   into the database from inside the sandbox. Disable the caches so that
   Bazel runs every compile action under the tracer:

   ```bash
   DB=/tmp/codeql-db
   bazel shutdown
   codeql database init --begin-tracing --language=cpp --source-root=. "$DB"
   source "$DB/temp/tracingEnvironment/start-tracing.sh"
   bazel build --config=x86_64-linux --config=codeql \
     --nouse_action_cache --noremote_accept_cached --disk_cache= \
     --sandbox_writable_path="$DB" \
     $(jq -r 'keys[] | "--action_env=" + .' "$DB/temp/tracingEnvironment/start-tracing.json") \
     //...
   source "$DB/temp/tracingEnvironment/end-tracing.sh"
   bazel shutdown
   codeql database finalize "$DB"
   ```

   `bazel shutdown` makes the traced build start a fresh Bazel server.
   `codeql database finalize` fails with "could not process any of it" if
   the build extracted no compilation.

Enabling the flag changes the compile and link actions, so they don't share
cache entries with builds that don't set it.
