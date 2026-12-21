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

""" Common rules used by all drivers (cc configs)
"""

load("@bazel_tools//tools/cpp:cc_toolchain_config_lib.bzl", "flag_group")

# SDP version mapping for constraint compatibility.
# Certain SDP versions are mapped to canonical versions used in platform constraints.
# Keys are "<major>.<minor>" series; every patch version of that series
# (e.g. 8.0.4, 8.0.5, 8.0.12) is mapped to the canonical version because
# platform constraint support uses the older identifier.
SDP_VERSION_MAPPING = {
    "8.0": "8.0.0",
}

def map_sdp_version(sdp_version):
    """Maps an SDP version to its canonical constraint version.

    Args:
        sdp_version (str): The original SDP version, e.g. "8.0.5".

    Returns:
        str: The canonical version, or the original if its series is not mapped.
    """
    parts = sdp_version.split(".")
    if len(parts) < 3:
        return sdp_version
    return SDP_VERSION_MAPPING.get(".".join(parts[:2]), sdp_version)

# GCC version bundled with each QNX SDP major release, keyed by SDP major version.
# Used to default/validate a toolchain's `version` attribute from its `sdp_version`.
QNX_SDP_TO_GCC_VERSION = {
    "7": "8.3.0",
    "8": "12.2.0",
}

def get_flag_strings(flags):
    """Converts a list of warning flags into a Bazel flag group representation.

    Args:
        flags (list[str]): A list of compiler warning flags.

    Returns:
        str: A formatted string representing the flag group in Bazel syntax.
    """
    if len(flags):
        return "[" + ", ".join(['"%s"' % f for f in flags]) + "]"
    return "None"

def get_flag_groups(flags):
    """Converts a list of warning flags into a Bazel flag group representation.

    Args:
        flags (list[str]): A list of compiler warning flags.

    Returns:
        str: A formatted string representing the flag group in Bazel syntax.
    """
    if len(flags):
        return "[flag_group(flags = [" + ", ".join(['"%s"' % f for f in flags]) + "])]"
    return "[]"

def label_list_to_string(input_list):
    """ Small helper function to transform label list into string list

    Args:
        input_list (list[labels]): A list of Bazel labels.

    Returns:
        str: Formatted string
    """
    return "[{}]".format(", ".join(["\"{}\"".format(item) for item in input_list]))

def string_list_to_string(input_list):
    """Formats a list of strings as a Starlark list literal."""
    return "[{}]".format(", ".join(["\"{}\"".format(item) for item in input_list]))
