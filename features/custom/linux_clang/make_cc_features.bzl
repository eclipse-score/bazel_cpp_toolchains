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

load("//features/custom/linux:make_cc_features.bzl", "linux_enabled_features", "linux_known_features")

_GCC_COMPILE_FLAGS = "@score_bazel_cpp_toolchains//features/native/default_compile_flags"
_CLANG_COMPILE_FLAGS = "@score_bazel_cpp_toolchains//features/custom/linux_clang/compile_flags"

def _to_clang(labels):
    return [_CLANG_COMPILE_FLAGS if label == _GCC_COMPILE_FLAGS else label for label in labels]

def get_feature_lists():
    """Returns the generic Linux feature lists with clang-compatible compile flags.

    Returns:
        (known_features, enabled_features) tuple of flat label lists.
    """
    return _to_clang(linux_known_features()), _to_clang(linux_enabled_features())
