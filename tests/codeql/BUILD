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

load("@score_tools//codeql:defs.bzl", "codeql_analysis")

codeql_analysis(
    name = "toolchain_analysis",
    bazel_args = [
        "--define=expect_codeql_wrappers=true",
        "--lockfile_mode=error",
        "--repo_env=codeql_build=true",
    ],
    build_configs = ["x86_64-linux"],
    include_testonly = True,
    precompile = "disabled",
    targets = [
        "//guardrails:codeql_wrapper_guard_test",
        "//language_and_standards:c_lang_test",
        "//language_and_standards:cpp20_test",
    ],
)
