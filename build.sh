#!/usr/bin/env bash
# Copyright (c) 2026 Koloq contributors
# SPDX-License-Identifier: MIT OR Apache-2.0
#########################################################################################
# Builds the site of KAM from the version of kam that site.toml fixes, then checks that none
# of its links is broken. The gate runs it; the Koloq toolchain of the gate is on PATH.
#
#   build.sh [OUT]   the site in OUT (default: target/site), replaced if it exists
#
# KAM_SRC names a checkout of kam to take instead of fetching [kam] ref of site.toml (its
# commit is then checked to be that ref, unless KAM_SRC_ANY is set).
# 1. the version of kam is put in a temporary tree, with this repository's files in its
#    site/ (the place build_site.kq reads them from);
# 2. koloq doc -p kam: the reference of the library, in a directory of its own;
# 3. build_site.kq, compiled into a temporary directory, renders the pages (pages/,
#    doc/guide, examples/, doc/spec of kam) in layout.html, copies assets/, the PDF of the
#    specification (under spec/) and the reference (under api/), and checks every link and
#    anchor of the site. It runs koloq-doc to colour the code of Koloq.
# Exit 0, or 1 when a step fails or a link is broken. The site is static: open
# OUT/index.html, or serve OUT (python3 -m http.server -d OUT).
#########################################################################################
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:-${KOLOQ_TARGET_DIR:-$HERE/target}/site}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/kamsite.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
fail() { echo "site: FAILED -- $1"; [ -n "${2:-}" ] && cat "$2"; exit 1; }

kam_value() { sed -n '/^\[kam\]/,/^\[/{s/^'"$1"' *= *"\(.*\)".*/\1/p;}' "$HERE/site.toml" | head -1; }
REF="$(kam_value ref)"
[ -n "$REF" ] || fail "site.toml has no [kam] ref"
TREE="$WORK/tree"
mkdir -p "$TREE"
if [ -n "${KAM_SRC:-}" ]; then
    got="$(git -C "$KAM_SRC" rev-parse "$REF^{commit}" 2>/dev/null)" || fail "$KAM_SRC does not know $REF"
    if [ -z "${KAM_SRC_ANY:-}" ] && [ "$got" != "$(git -C "$KAM_SRC" rev-parse HEAD)" ]; then
        fail "$KAM_SRC is not at $REF (KAM_SRC_ANY=1 takes it as it is)"
    fi
    git -C "$KAM_SRC" archive "$got" | tar -x -C "$TREE" || fail "git archive of $KAM_SRC"
else
    URL="$(kam_value repository)"
    git init -q "$WORK/src" && git -C "$WORK/src" fetch -q --depth 1 "$URL" "$REF" >"$WORK/fetch.out" 2>&1 \
        || fail "the fetch of $REF from $URL" "$WORK/fetch.out"
    git -C "$WORK/src" archive FETCH_HEAD | tar -x -C "$TREE" || fail "git archive of $REF"
fi
mkdir -p "$TREE/site"
cp -R "$HERE/build_site.kq" "$HERE/layout.html" "$HERE/pages" "$HERE/assets" "$HERE/site.toml" "$TREE/site/"

if ! (cd "$TREE" && koloq doc -p kam --target-dir "$WORK/target" >"$WORK/doc.out" 2>&1); then
    fail "koloq doc -p kam" "$WORK/doc.out"
fi
if ! (cd "$WORK" && kqc "$TREE/site/build_site.kq" --kqx build_site.kqx -d "$WORK" -c "$WORK/cache" >"$WORK/kqc.out" 2>&1); then
    fail "build_site.kq did not compile" "$WORK/kqc.out"
fi
rm -rf "$OUT"
mkdir -p "$(dirname "$OUT")"
kqvm --heap-size 512M "$WORK/build_site.kqx" "$TREE" "$OUT" "$WORK/target/doc"
