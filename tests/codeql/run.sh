#!/usr/bin/env bash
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

set -euo pipefail

workspace="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
bazel="$(command -v "${BAZEL:-bazel}")"
work_dir="$(mktemp -d "${TMPDIR:-/tmp}/bazel-codeql-test.XXXXXX")"

cleanup() {
    rm -rf -- "$work_dir"
}
trap cleanup EXIT

cd "$workspace"
"$bazel" run \
    --lockfile_mode=error \
    //codeql:toolchain_analysis -- \
    "--bazel=$bazel" \
    "--output-dir=$work_dir/results"

report="$work_dir/results/analysis_reports/codeql/database_integrity_report.md"
if [[ ! -s "$work_dir/results/codeql.sarif" || ! -f "$report" ]]; then
    printf 'CodeQL did not produce the SARIF and database integrity report.\n' >&2
    exit 1
fi
for source in language_and_standards/c_lang_test.c language_and_standards/cpp20_test.cpp; do
    if ! grep -Fq "$source" "$report"; then
        printf 'CodeQL did not extract %s\n' "$source" >&2
        cat "$report" >&2
        exit 1
    fi
done
if ! grep -Eq '^ - 0 errors reported$' "$report"; then
    printf 'CodeQL reported extraction errors:\n' >&2
    cat "$report" >&2
    exit 1
fi

printf 'CodeQL extracted both C and C++ sources without errors.\n'
