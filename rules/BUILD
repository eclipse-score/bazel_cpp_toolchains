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

# Opt-in compiler wrapper, e.g. for build tracers such as CodeQL. The caller
# provides the wrapper's template and takes responsibility for it; this module
# ships no wrapper. Without the flag, the toolchains call the compilers
# directly. See docs/consumers/extension_api.md.
label_flag(
    name = "compiler_wrapper_template",
    build_setting_default = ":no_compiler_wrapper_template",
    visibility = ["//visibility:public"],
)

filegroup(name = "no_compiler_wrapper_template")

config_setting(
    name = "compiler_wrapper_disabled",
    flag_values = {":compiler_wrapper_template": ":no_compiler_wrapper_template"},
    visibility = ["//visibility:public"],
)
