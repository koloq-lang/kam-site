#!/usr/bin/env bash
# Copyright (c) 2026 Koloq contributors
# SPDX-License-Identifier: MIT OR Apache-2.0
#########################################################################################
# The gate of the site of KAM: its program builds and holds its cases (tests/test_build_site.sh),
# the site builds from the version of kam that site.toml fixes, and none of its links is
# broken (build.sh). The Koloq toolchain is on PATH. KAM_SRC names a checkout of kam to take
# instead of fetching it.
#
#   tests/run_checks.sh   PASSED, or the first stage that fails
#########################################################################################
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${KOLOQ_TARGET_DIR:-$HERE/target}/site"
rc=0
bash "$HERE/tests/test_build_site.sh" || rc=1
bash "$HERE/build.sh" "$OUT" || rc=1
if [ $rc = 0 ]; then echo "run_checks: PASSED"; else echo "run_checks: FAILED"; fi
exit $rc
