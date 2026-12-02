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

load("@bazel_skylib//rules:common_settings.bzl", "bool_flag")

# Opt-in: run the Linux compilers through a bash wrapper so that CodeQL's build
# tracer can see them. See docs/consumers/codeql.md.
bool_flag(
    name = "codeql_compiler_wrapper",
    build_setting_default = False,
    visibility = ["//visibility:public"],
)

config_setting(
    name = "codeql_compiler_wrapper_enabled",
    flag_values = {":codeql_compiler_wrapper": "true"},
    visibility = ["//visibility:public"],
)
