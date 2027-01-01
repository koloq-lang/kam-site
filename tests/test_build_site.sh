#!/usr/bin/env bash
# Copyright (c) 2026 Koloq contributors
# SPDX-License-Identifier: MIT OR Apache-2.0
#########################################################################################
# The cases of site/build_site.kq that the site itself does not show: the words of the
# repository are filled in before the code is coloured, a block of Koloq that holds a fence is
# coloured whole, the build fails when koloq-doc does, the shell colouring knows a command
# that goes on after a "\" and a comment after a tab, and the build fails when a page of the
# reference keeps the banner of Koloq. It builds the program of the site on a copy of the
# repository with one more page, and a reference of its own.
#########################################################################################
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/kam-site-test.XXXXXX")"
trap 'rm -r "$W"' EXIT
rc=0
ok() { echo "test_build_site: $1 ... ok"; }
bad() { echo "test_build_site: FAILED: $1"; rc=1; }

# The version of kam that site.toml fixes, with the files of this repository in its site/
# (build.sh does the same); KAM_SRC is the checkout to take it from.
R="$W/repo"
mkdir -p "$R/site"
ref="$(sed -n '/^\[kam\]/,/^\[/{s/^ref *= *"\(.*\)".*/\1/p;}' "$HERE/site.toml" | head -1)"
if [ -n "${KAM_SRC:-}" ]; then
    git -C "$KAM_SRC" archive "$ref" | tar -x -C "$R" || { echo "test_build_site: FAILED: the version of kam"; exit 1; }
else
    git init -q "$W/src" && git -C "$W/src" fetch -q --depth 1 "$(sed -n '/^\[kam\]/,/^\[/{s/^repository *= *"\(.*\)".*/\1/p;}' "$HERE/site.toml" | head -1)" "$ref" \
        && git -C "$W/src" archive FETCH_HEAD | tar -x -C "$R" || { echo "test_build_site: FAILED: the version of kam"; exit 1; }
fi
cp -R "$HERE/build_site.kq" "$HERE/layout.html" "$HERE/pages" "$HERE/assets" "$HERE/site.toml" "$R/site/"
printf '%s\n' '# Fixture' '' 'Fixture page.' '' '```koloq' 'var u = @@KOLOQ@@' '```' '' '```sh' 'koloq add kam \' '    --branch x' 'ls	# a comment after a tab' '```' '' '````koloq' '```' 'var after = 1' '````' > "$R/doc/guide/08-fixture.md"

if ! (cd "$W" && kqc "$R/site/build_site.kq" --kqx build_site.kqx -d "$W" -c "$W/cache" > "$W/kqc.out" 2>&1); then
    bad "site/build_site.kq did not compile"; cat "$W/kqc.out"; exit 1
fi

# A reference whose only page is the plain index of a workspace: no banner, nothing to change.
mkdir -p "$W/ref-plain"
printf '<!doctype html><title>Documentation</title><h1>Documentation</h1>\n' > "$W/ref-plain/index.html"
out="$(kqvm --heap-size 512M "$W/build_site.kqx" "$R" "$W/out1" "$W/ref-plain" 2>&1)"
page="$W/out1/guide/08-fixture.html"
if [ -f "$page" ]; then
    if grep -q 'KOLOQ' "$page"; then bad "a word of the repository is cut by the colouring: $(grep -m1 'KOLOQ' "$page")"
    elif grep -q 'koloq.org' "$page"; then ok "the words of the repository are filled in before the colouring"
    else bad "the fixture page does not show the address of Koloq"; fi
    if grep -q '<span class="kd">var</span> <span class="n">u</span>' "$page"; then ok "a block of Koloq is coloured"
    else bad "a block of Koloq is not coloured: $(grep -m1 'language-koloq' "$page")"; fi
    if grep -q '<span class="kd">var</span> <span class="n">after</span>' "$page"; then ok "a block that holds a fence is coloured whole"
    else bad "a block that holds a fence is cut: $(grep -m1 'after' "$page")"; fi
    if grep -q '<span class="nb">--branch</span>' "$page" && ! grep -q '<span class="nf">--branch' "$page"; then
        ok "the line after a \\ goes on the command"
    else bad "the line after a \\ starts a command: $(grep -m1 'branch' "$page")"; fi
    if grep -q '<span class="c1"># a comment after a tab</span>' "$page"; then ok "a # after a tab is a comment"
    else bad "a # after a tab is not a comment: $(grep -m1 'comment' "$page")"; fi
else
    bad "the fixture page was not built: $out"
fi
if printf '%s' "$out" | grep -q 'FAILED -- .*banner'; then bad "the plain index of the reference was refused: $out"
else ok "a page of the reference without banner is left alone"; fi

# The specification: the PDF files of doc/spec are copied under spec/, the README is the page.
if [ -f "$W/out1/spec/index.html" ] && grep -q 'href="kam-spec-tier-0.pdf"' "$W/out1/spec/index.html"; then ok "spec/index.html links the PDF"
else bad "spec/index.html is missing or does not link the PDF"; fi
if [ -f "$W/out1/spec/kam-spec-tier-0.pdf" ] && cmp -s "$W/out1/spec/kam-spec-tier-0.pdf" "$R/doc/spec/kam-spec-tier-0.pdf"; then
    ok "the PDF of the specification is copied as it is"
else bad "the PDF of the specification is not copied under spec/"; fi
if grep -q 'href="spec/index.html"' "$W/out1/index.html" && grep -q '>Specification</a>' "$W/out1/guide/index.html"; then
    ok "the menu and the home page lead to the specification"
else bad "the menu or the home page does not lead to the specification"; fi

# A version of kam without doc/spec, or with no PDF in it, is not published.
for variant in missing empty; do
    cp -R "$R" "$W/repo-$variant"
    rm -rf "$W/repo-$variant/doc/spec"
    if [ $variant = empty ]; then mkdir -p "$W/repo-$variant/doc/spec"; printf '# The specification\n' > "$W/repo-$variant/doc/spec/README.md"; fi
    out="$(kqvm --heap-size 512M "$W/build_site.kqx" "$W/repo-$variant" "$W/out-$variant" "$W/ref-plain" 2>&1)"; got=$?
    if [ $got != 0 ] && printf '%s' "$out" | grep -q 'FAILED -- .*doc/spec holds no PDF' && [ ! -e "$W/out-$variant/index.html" ]; then
        ok "a kam without PDF in doc/spec ($variant) fails the build"
    else bad "a kam without PDF in doc/spec ($variant): exit $got, said '$out'"; fi
done

# A koloq-doc that fails, put before that of the toolchain, is a failure of the build.
mkdir -p "$W/bin"
printf '%s\n' '#!/bin/sh' 'echo "no colour today" >&2' 'exit 3' > "$W/bin/koloq-doc"
chmod +x "$W/bin/koloq-doc"
out="$(PATH="$W/bin:$PATH" kqvm --heap-size 512M "$W/build_site.kqx" "$R" "$W/out0" "$W/ref-plain" 2>&1)"; got=$?
if [ $got = 1 ] && printf '%s' "$out" | grep -q 'FAILED -- koloq-doc did not colour the code (exit 3): no colour today'; then
    ok "a koloq-doc that fails fails the build"
else bad "a koloq-doc that fails: exit $got, said '$out'"; fi

# A page with a banner that build_site.kq cannot find is a failure of the build.
mkdir -p "$W/ref-kept"
printf '<!doctype html><title>kam — Koloq Docs</title><header><a href="../index.html" class="kq-brand"><span class="kq-brand-name">Koloq</span></a></header>\n' > "$W/ref-kept/index.html"
out="$(kqvm --heap-size 512M "$W/build_site.kqx" "$R" "$W/out2" "$W/ref-kept" 2>&1)"; got=$?
if [ $got != 0 ] && printf '%s' "$out" | grep -q 'FAILED -- .*index.html: the banner of koloq doc is not where build_site.kq looks for it'; then
    ok "a page that keeps the banner of Koloq fails the build"
else bad "a page that keeps the banner of Koloq: exit $got, said '$out'"; fi
exit $rc
