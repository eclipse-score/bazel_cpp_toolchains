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

""" Module rule for defining GCC toolchains in Bazel.
"""

load("@score_bazel_cpp_toolchains//rules:common.bzl", "get_flag_groups", "get_flag_strings", "label_list_to_string", "map_sdp_version")

# Constants
_OS_QNX = "qnx"
_OS_LINUX = "linux"
_CPU_AARCH64 = "aarch64"
_CPU_AARCH64LE = "aarch64le"
_CANONICAL_REPO_SEPARATOR = "++"
_CANONICAL_REPO_TAG_SEPARATOR = "+"
_PLACEHOLDER_TOOLCHAIN_PKG = "%{toolchain_pkg}%"
_TRIPLE_AARCH64_QNX_FMT = "aarch64-unknown-nto-qnx{sdp}"
_TRIPLE_GENERIC_QNX_FMT = "{cpu}-pc-nto-qnx{sdp}"
_CODEQL_COMPILER_WRAPPER_SETTING = "@score_bazel_cpp_toolchains//rules:codeql_compiler_wrapper_enabled"

def dict_union(x, y):
    """Merges two dictionaries into a new dictionary.

    Args:
        x: dict, the first dictionary to merge.
        y: dict, the second dictionary to merge (values override x on conflicts).

    Returns:
        dict: A new dictionary containing merged values from both x and y.
    """
    z = {}
    z.update(x)
    z.update(y)
    return z

def _select_codeql_compiler_wrapper(enabled, default):
    """Returns a select() expression that picks `enabled` when the CodeQL compiler wrapper flag is set.

    Args:
        enabled: str, Starlark expression used when the flag is set.
        default: str, Starlark expression used otherwise.

    Returns:
        str: The select() expression.
    """
    return """select({{
        "{setting}": {enabled},
        "//conditions:default": {default},
    }})""".format(setting = _CODEQL_COMPILER_WRAPPER_SETTING, enabled = enabled, default = default)

def _get_compiler_wrapper_config(rctx):
    """Generates the opt-in CodeQL compiler wrapper targets for a Linux toolchain.

    Returns empty targets and plain package labels for other operating systems
    (QNX's qcc is dynamically linked and therefore already visible to CodeQL).
    Without the flag, the select() expressions resolve to exactly the labels
    used before, so default builds keep their command lines and inputs.

    Args:
        rctx: RepositoryContext object with toolchain attributes.

    Returns:
        A struct with the BUILD content for the wrapper targets and the
        expressions for cc_binary, cxx_binary, and the compiler and linker files.
    """
    cc_binary = "\"@{}//:cc\"".format(rctx.attr.tc_pkg_repo)
    cxx_binary = "\"@{}//:cxx\"".format(rctx.attr.tc_pkg_repo)
    pkg_files = "\"@{}//:all_files\"".format(rctx.attr.tc_pkg_repo)
    if rctx.attr.tc_os != _OS_LINUX:
        return struct(targets = "", cc_binary = cc_binary, cxx_binary = cxx_binary, files = pkg_files)

    targets = """
compiler_wrapper(
    name = "cc_wrapper",
    compiler = {cc_binary},
)

compiler_wrapper(
    name = "cxx_wrapper",
    compiler = {cxx_binary},
)

# The wrappers come from cc_toolchain_config, which builds them for the exec
# configuration that its compile and link command lines refer to.
filegroup(
    name = "codeql_compiler_files",
    srcs = [
        {pkg_files},
        ":cc_toolchain_config",
    ],
)
""".format(cc_binary = cc_binary, cxx_binary = cxx_binary, pkg_files = pkg_files)
    return struct(
        targets = targets,
        cc_binary = _select_codeql_compiler_wrapper("\":cc_wrapper\"", cc_binary),
        cxx_binary = _select_codeql_compiler_wrapper("\":cxx_wrapper\"", cxx_binary),
        files = _select_codeql_compiler_wrapper("\":codeql_compiler_files\"", pkg_files),
    )

def _get_cc_config(rctx, compiler_wrapper_config):
    """Generates cc_toolchain_config filegroup and rule content for a toolchain.

    Args:
        rctx: RepositoryContext object with toolchain attributes.
        compiler_wrapper_config: struct returned by _get_compiler_wrapper_config.

    Returns:
        str: BUILD file content defining filegroup and cc_toolchain_config.
    """
    return """
filegroup(
    name = "all_files",
    srcs = [
        "@{tc_pkg_repo}//:all_files",
        "gcov_wrapper",
    ]
)
{compiler_wrapper_targets}
cc_toolchain_config(
    name = "cc_toolchain_config",
    ar_binary = "@{tc_pkg_repo}//:ar{tc_tool_suffix}",
    cc_binary = {cc_binary},
    cxx_binary = {cxx_binary},
    gcov_binary = "@{tc_pkg_repo}//:gcov{tc_tool_suffix}",
    strip_binary = "@{tc_pkg_repo}//:strip{tc_tool_suffix}",
    sysroot = "@{tc_pkg_repo}//:sysroot_dir",
    cxx_builtin_include_directories = ["@{tc_pkg_repo}//:cxx_builtin_include_directories{tc_tool_suffix}"],
    target_cpu = "{tc_cpu}",
    target_os = "{tc_os}",
    known_features = _KNOWN_FEATURES,
    enabled_features = _ENABLED_FEATURES,
    extra_known_features = {tc_extra_known_features},
    extra_enabled_features = {tc_extra_enabled_features},
    visibility = ["//visibility:public"],
)
""".format(
        compiler_wrapper_targets = compiler_wrapper_config.targets,
        cc_binary = compiler_wrapper_config.cc_binary,
        cxx_binary = compiler_wrapper_config.cxx_binary,
        tc_pkg_repo = rctx.attr.tc_pkg_repo,
        tc_cpu = rctx.attr.tc_cpu,
        tc_os = rctx.attr.tc_os,
        tc_extra_known_features = label_list_to_string(rctx.attr.extra_known_features),
        tc_extra_enabled_features = label_list_to_string(rctx.attr.extra_enabled_features),
        tc_tool_suffix = rctx.attr.tc_tool_suffix,
    )

def get_custom_cc_features_qnx(rctx, canonical_pkg_name):
    """Returns the QNX-specific feature loads and generated feature declarations.

    Args:
        rctx: RepositoryContext object with toolchain attributes.
        canonical_pkg_name: Canonical repository name of the toolchain package.

    Returns:
        A tuple of the Starlark load statements and feature declarations.
    """
    # sdp_env's host_dir/target_dir must be plain resolved paths, not labels:
    # cc_args' `env` rejects format() variables that aren't builtin cc_toolchain
    # variables ("The variable host_dir does not exist").

    # TODO: Once Bazel enables label resolution in cc_args' env, we can use labels instead of resolved paths.

    target_dir = "/proc/self/cwd/external/{canonical_pkg}/target/qnx".format(canonical_pkg = canonical_pkg_name)

    # io_pkt_ddk's cc_args (unlike sdp_env's env) supports label resolution via
    # `format`, so it references the package's own target_dir filegroup directly
    # instead of a hardcoded path. Uses the plain declared repo name (like
    # sysroot/cxx_builtin_include_directories above), not canonical_pkg_name --
    # that form is only valid for on-disk "/proc/self/cwd/external/..." paths.
    target_dir_label = "@{tc_pkg_repo}//:target_dir".format(tc_pkg_repo = rctx.attr.tc_pkg_repo)

    custom_load = "\n".join([
        """load("@score_bazel_cpp_toolchains//features/custom/qnx/sdp_env:feature.bzl", "make_sdp_env_feature")""",
        """load("@score_bazel_cpp_toolchains//features/custom/qnx/gcc_version_flags:feature.bzl", "make_gcc_version_flags_feature")""",
        """load("@score_bazel_cpp_toolchains//features/custom/qnx/io_pkt_ddk:feature.bzl", "make_io_pkt_ddk_feature")""",
    ])
    custom_features = """
make_sdp_env_feature(
    host_dir = "{host_dir}",
    target_dir = "{target_dir}",
    license_path = "{license_path}",
    license_info_variable = "{license_info_variable}",
    license_info_value = "{license_info_value}",
)

make_gcc_version_flags_feature(
    cpu = "{gcc_version_cpu}",
    version = "{gcc_version}",
)
make_io_pkt_ddk_feature(
    target_dir = "{target_dir_label}",
    cpu = "{cpu}",
)
""".format(
        host_dir = "/proc/self/cwd/external/{canonical_pkg}/host/linux/x86_64".format(canonical_pkg = canonical_pkg_name),
        target_dir = target_dir,
        target_dir_label = target_dir_label,
        cpu = rctx.attr.tc_cpu,
        license_path = rctx.attr.license_path,
        license_info_variable = rctx.attr.license_info_variable,
        license_info_value = rctx.attr.license_info_value,
        gcc_version_cpu = _normalize_cpu(rctx.attr.tc_cpu),
        gcc_version = rctx.attr.gcc_version,
    )
    return custom_load, custom_features

def _normalize_cpu(cpu):
    """Converts CPU name to its normalized form for toolchain paths.

    Maps aarch64 to aarch64le for use in GCC triple names. Other CPUs pass through unchanged.

    Args:
        cpu: str, the CPU architecture name.

    Returns:
        str: Normalized CPU name suitable for GCC triple.
    """
    return _CPU_AARCH64LE if cpu == _CPU_AARCH64 else cpu

def _apply_sdp_version_mapping(sdp_version):
    """Applies version mapping for SDP compatibility constraints.

    Maps certain SDP versions to constraint-compatible versions for platform definitions.

    Args:
        sdp_version: str, the original SDP version.

    Returns:
        str: Mapped SDP version, or original if no mapping exists.
    """
    return map_sdp_version(sdp_version)

def _get_gcov_path(rctx, canonical_pkg_name):
    """Computes the gcov binary path used by the gcov_wrapper template.

    NOTE: The path is hand-built using Bazel's default exec-path convention
    ("external/<repo>/...") because a repository rule cannot resolve a
    label's execpath (that only exists at analysis/execution time). This will
    break under --experimental_sibling_repository_layout ("../<repo>/...").
    See the related TODO in get_custom_cc_features_qnx.

    Args:
        rctx: RepositoryContext object with toolchain attributes.
        canonical_pkg_name: str, canonical repository name of the toolchain package.

    Returns:
        str: Path to the gcov binary, relative to the execroot.
    """
    if rctx.attr.tc_os == _OS_LINUX:
        return "external/{canonical_pkg}/bin/{cpu}-unknown-linux-gnu-gcov".format(
            canonical_pkg = canonical_pkg_name,
            cpu = rctx.attr.tc_cpu,
        )

    mapped_sdp_version = _apply_sdp_version_mapping(rctx.attr.sdp_version)
    if rctx.attr.tc_cpu == _CPU_AARCH64:
        gcov_triple = _TRIPLE_AARCH64_QNX_FMT.format(sdp = mapped_sdp_version)
    else:
        gcov_triple = _TRIPLE_GENERIC_QNX_FMT.format(cpu = rctx.attr.tc_cpu, sdp = mapped_sdp_version)
    return "external/{canonical_pkg}/host/linux/x86_64/usr/bin/{triple}-gcov".format(
        canonical_pkg = canonical_pkg_name,
        triple = gcov_triple,
    )

def _get_canonical_pkg_name(rctx):
    """Resolves the canonical repository name for the toolchain package.

    In bzlmod, repos created by module extensions follow the pattern:
    module++extension+repo_name. This function extracts the canonical name
    for the package repository.

    Args:
        rctx: RepositoryContext object.

    Returns:
        str: Canonical package repository name.
    """
    my_canonical_name = rctx.name
    if _CANONICAL_REPO_SEPARATOR in my_canonical_name:
        parts = my_canonical_name.rsplit(_CANONICAL_REPO_TAG_SEPARATOR, 1)
        prefix = parts[0] + _CANONICAL_REPO_TAG_SEPARATOR
        return prefix + rctx.attr.tc_pkg_repo
    else:
        return rctx.attr.tc_pkg_repo

def _impl(rctx):
    """Implementation of the gcc_toolchain repository rule.

    Creates toolchain configuration by instantiating templates with proper substitutions.
    Handles both Linux and QNX target platforms with platform-specific configuration.

    Args:
        rctx: RepositoryContext object providing access to rule attributes and methods.

    Fails:
        If an unsupported OS (not Linux or QNX) is specified in tc_os attribute.
    """
    tc_identifier = rctx.attr.tc_identifier

    if rctx.attr.tc_os not in (_OS_QNX, _OS_LINUX):
        fail("Unsupported OS '{}' detected! Supported values: {}, {}".format(
            rctx.attr.tc_os,
            _OS_LINUX,
            _OS_QNX,
        ))
    compiler_wrapper_config = _get_compiler_wrapper_config(rctx)
    cc_toolchain_config = _get_cc_config(rctx, compiler_wrapper_config)

    # Build constraint identifiers for toolchain registration
    tc_identifier_short_1 = ""
    tc_identifier_long_1 = "[]"
    tc_identifier_short_2 = ""
    tc_identifier_long_2 = "[]"
    if not rctx.attr.use_base_constraints_only:
        if tc_identifier != "":
            tc_identifier_short_1 = "-{}".format(tc_identifier)
            tc_identifier_long_1 = "[\"@score_bazel_platforms//version:{}\"]".format(tc_identifier)
        if rctx.attr.tc_runtime_ecosystem != "":
            tc_identifier_short_2 = "-{}".format(rctx.attr.tc_runtime_ecosystem)
            tc_identifier_long_2 = "[\"@score_bazel_platforms//runtime_es:{}\"]".format(rctx.attr.tc_runtime_ecosystem)

    # Get canonical repository name for the toolchain package
    canonical_pkg_name = _get_canonical_pkg_name(rctx)

    # Replace %{toolchain_pkg}% placeholder in extra flags with canonical name
    def replace_placeholder(flags):
        return [flag.replace(_PLACEHOLDER_TOOLCHAIN_PKG, canonical_pkg_name) for flag in flags]

    compiler_library_search_paths = replace_placeholder(rctx.attr.tc_compiler_library_search_paths)
    compiler_library_search_paths_str = ":".join(["/proc/self/cwd/" + entry for entry in compiler_library_search_paths])

    rctx.template(
        "BUILD",
        rctx.attr._cc_toolchain_build,
        {
            "%{tc_custom_feature_load}": get_custom_cc_features_qnx(rctx, canonical_pkg_name)[0] if rctx.attr.tc_os == _OS_QNX else "",
            "%{tc_custom_features}": get_custom_cc_features_qnx(rctx, canonical_pkg_name)[1] if rctx.attr.tc_os == _OS_QNX else "",
            "%{cc_toolchain_config}": cc_toolchain_config,
            "%{tc_compiler_files}": compiler_wrapper_config.files,
            "%{tc_cpu}": rctx.attr.tc_cpu,
            "%{tc_identifier}": tc_identifier,
            "%{tc_os}": rctx.attr.tc_os,
            "%{tc_feature_os}": "ebclfsa_hi" if rctx.attr.tc_os == _OS_LINUX and rctx.attr.tc_runtime_ecosystem == "ebclfsa-hi" else rctx.attr.tc_os,
            "%{tc_pkg_repo}": rctx.attr.tc_pkg_repo,
            "%{tc_runtime_es}": rctx.attr.tc_runtime_ecosystem,
            "%{tc_version}": rctx.attr.gcc_version,
            "%{tc_sysroot}": "@{tc_pkg_repo}//:sysroot_dir".format(tc_pkg_repo = rctx.attr.tc_pkg_repo),
            "%{tc_extra_compile_flags}": get_flag_strings(replace_placeholder(rctx.attr.extra_compile_flags)),
            "%{tc_extra_c_compile_flags}": get_flag_strings(replace_placeholder(rctx.attr.extra_c_compile_flags)),
            "%{tc_extra_cxx_compile_flags}": get_flag_strings(replace_placeholder(rctx.attr.extra_cxx_compile_flags)),
            "%{tc_extra_link_flags}": get_flag_strings(replace_placeholder(rctx.attr.extra_link_flags)),
            "%{tc_compiler_library_search_paths}": compiler_library_search_paths_str,
            "%{tc_identifier_short_1}": tc_identifier_short_1,
            "%{tc_identifier_short_2}": tc_identifier_short_2,
            "%{tc_identifier_long_1}": tc_identifier_long_1,
            "%{tc_identifier_long_2}": tc_identifier_long_2,
        },
    )

    extra_compile_flags = get_flag_groups(replace_placeholder(rctx.attr.extra_compile_flags))
    extra_c_compile_flags = get_flag_groups(replace_placeholder(rctx.attr.extra_c_compile_flags))
    extra_cxx_compile_flags = get_flag_groups(replace_placeholder(rctx.attr.extra_cxx_compile_flags))
    extra_link_flags = get_flag_groups(replace_placeholder(rctx.attr.extra_link_flags))

    template_dict = {
        "%{compiler_library_search_paths_switch}": "True" if len(rctx.attr.tc_compiler_library_search_paths) else "False",
        "%{compiler_library_search_paths}": compiler_library_search_paths_str,
        "%{extra_c_compile_flags_switch}": "True" if len(rctx.attr.extra_c_compile_flags) else "False",
        "%{extra_c_compile_flags}": extra_c_compile_flags,
        "%{extra_compile_flags_switch}": "True" if len(rctx.attr.extra_compile_flags) else "False",
        "%{extra_compile_flags}": extra_compile_flags,
        "%{extra_cxx_compile_flags_switch}": "True" if len(rctx.attr.extra_cxx_compile_flags) else "False",
        "%{extra_cxx_compile_flags}": extra_cxx_compile_flags,
        "%{extra_link_flags_switch}": "True" if len(rctx.attr.extra_link_flags) else "False",
        "%{extra_link_flags}": extra_link_flags,
        "%{tc_compiler}": "gcc",
        "%{tc_cpu}": _normalize_cpu(rctx.attr.tc_cpu),
        "%{tc_identifier}": "gcc",
        "%{tc_runtime_es}": rctx.attr.tc_runtime_ecosystem,
        "%{tc_version}": rctx.attr.gcc_version,
    }

    if rctx.attr.tc_os == _OS_QNX:
        mapped_sdp_version = _apply_sdp_version_mapping(rctx.attr.sdp_version)
        qnx_identifier = "{cpu}-qnx{sdp}".format(cpu = _normalize_cpu(rctx.attr.tc_cpu), sdp = mapped_sdp_version)
        extra_template_dict = {
            "%{license_info_value}": rctx.attr.license_info_value,
            "%{license_info_variable}": rctx.attr.license_info_variable,
            "%{license_path}": rctx.attr.license_path,
            "%{sdp_version}": mapped_sdp_version,
            "%{tc_abi_version}": qnx_identifier,
            "%{tc_compiler}": "qcc",
            "%{tc_cpu_cxx}": _normalize_cpu(rctx.attr.tc_cpu),
            "%{tc_identifier}": qnx_identifier,
            "%{use_license_info}": "False" if rctx.attr.license_info_value == "" else "True",
        }
        template_dict = dict_union(template_dict, extra_template_dict)

    rctx.template(
        "cc_toolchain_config.bzl",
        rctx.attr.cc_toolchain_config,
        template_dict,
    )

    # There is an issue with gcov and cc_toolchain config.
    # See: https://github.com/bazelbuild/rules_cc/issues/351
    rctx.template(
        "gcov_wrapper",
        rctx.attr._cc_gcov_wrapper_script,
        {
            "%{tc_gcov_path}": _get_gcov_path(rctx, canonical_pkg_name),
        },
    )

gcc_toolchain = repository_rule(
    implementation = _impl,
    attrs = {
        "cc_toolchain_config": attr.label(
            doc = "Path to the cc_config.bzl template file.",
        ),
        "extra_c_compile_flags": attr.string_list(doc = "Extra/Additional C-specific compile flags."),
        "extra_compile_flags": attr.string_list(doc = "Extra/Additional compile flags."),
        "extra_cxx_compile_flags": attr.string_list(doc = "Extra/Additional C++-specific compile flags."),
        "extra_known_features": attr.label_list(doc = "Extra/Additional C++ FeatureInfo provider list"),
        "extra_enabled_features": attr.label_list(doc = "Extra/Additional C++ FeatureInfo provider list enabled by default"),
        "extra_link_flags": attr.string_list(doc = "Extra/Additional link flags."),
        "gcc_version": attr.string(doc = "GCC version string"),
        "use_base_constraints_only": attr.bool(doc = "Boolean flag to state only base constraints should be used for toolchain compatibility definition"),
        "license_info_value": attr.string(doc = "License info value (custom settings)"),
        "license_info_variable": attr.string(doc = "License info variable name (custom settings)"),
        "license_path": attr.string(doc = "Lincese path"),
        "sdk_version": attr.string(doc = "SDK version string"),
        "sdp_version": attr.string(doc = "SDP version string"),
        "tc_compiler_library_search_paths": attr.string_list(doc = "Additional search path which compiler needs."),
        "tc_cpu": attr.string(doc = "Target platform CPU."),
        "tc_identifier": attr.string(doc = "Constraint to be used for toolchain definition (e.g. gcc_12.2.0)."),
        "tc_os": attr.string(doc = "Target platform OS."),
        "tc_pkg_repo": attr.string(doc = "The label name of toolchain tarbal."),
        "tc_runtime_ecosystem": attr.string(doc = "Runtime ecosystem."),
        "tc_system_toolchain": attr.bool(doc = "Boolean flag to state if this is a system toolchain"),
        "tc_tool_suffix": attr.string(doc = "Suffix appended to the package tool/label names (ar, gcov, strip, cxx_builtin_include_directories), e.g. `_x86_64` for QNX packages; empty for Linux packages."),
        "_cc_gcov_wrapper_script": attr.label(
            default = "@score_bazel_cpp_toolchains//templates:cc_gcov_wrapper.template",
        ),
        "_cc_toolchain_build": attr.label(
            default = "@score_bazel_cpp_toolchains//templates:BUILD.template",
            doc = "Path to the Bazel BUILD file template for the toolchain.",
        ),
    },
)
