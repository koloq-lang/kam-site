#!/usr/bin/env bash
# Copyright (c) 2026 Koloq contributors
# SPDX-License-Identifier: MIT OR Apache-2.0
#########################################################################################
# The cases of site/build_site.kq that the site itself does not show: the words of the
# repository are filled in before the code is coloured, the install page names the version of
# Koloq that koloq.toml requires, a block of Koloq that holds a fence is
# coloured whole, the build fails when koloq-doc does, the shell colouring knows a command
# that goes on after a "\" and a comment after a tab, the build fails when a page of the
# reference keeps the banner of Koloq, and the changelog becomes a page whose links to the guide
# go to its pages and the others to the public repository. It builds the program of the site on a copy of the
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
# A requirement no toolchain has: the install page must take it from here.
printf '[toolchain]\nrequired = ">=9.8.7"\n' > "$R/koloq.toml"
printf '%s\n' '# Fixture' '' 'Fixture page.' '' '```koloq' 'var u = @@KOLOQ@@' '```' '' '```sh' 'koloq add kam \' '    --branch x' 'ls	# a comment after a tab' '```' '' '````koloq' '```' 'var after = 1' '````' > "$R/doc/guide/08-fixture.md"

printf '%s\n' '# Changelog' '' '- See [the guide](doc/guide/03-kinds-of-names.md#on-demand-an-actor-for-every-key) and [the skills](doc/skills/README.md).' > "$R/CHANGELOG.md"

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
if grep -q '<code>9.8.7</code> or later' "$W/out1/install.html" 2>/dev/null; then
    ok "the install page names the version of Koloq that koloq.toml requires"
else bad "the install page does not name the version of koloq.toml: $(grep -m1 'needs Koloq' "$W/out1/install.html" 2>/dev/null)"; fi
log="$W/out1/changelog.html"
if [ -f "$log" ] && grep -q 'href="guide/03-kinds-of-names.html#on-demand-an-actor-for-every-key"' "$log" \
    && grep -q 'href="https://github.com/koloq-lang/mesh/blob/[^"]*/doc/skills/README.md"' "$log" \
    && grep -q 'href="news.html" aria-current="page"' "$log"; then
    ok "the changelog is a page of the news, its links lead to the guide and to the repository"
else bad "the changelog page: $(grep -o 'href="[^"]*"' "$log" 2>/dev/null | tr '\n' ' ')"; fi
if printf '%s' "$out" | grep -q 'FAILED -- .*banner'; then bad "the plain index of the reference was refused: $out"
else ok "a page of the reference without banner is left alone"; fi

# A koloq-doc that fails, put before that of the toolchain, is a failure of the build.
# Not under Windows: a program looks there for koloq-doc in the directory of kqvm.exe before PATH,
# so the one of the toolchain runs whatever is put before it.
if command -v cygpath >/dev/null 2>&1; then
    echo "test_build_site: a koloq-doc that fails fails the build ... SKIPPED (Windows runs the koloq-doc beside kqvm.exe, not the first of PATH)"
else
    mkdir -p "$W/bin"
    printf '%s\n' '#!/bin/sh' 'echo "no colour today" >&2' 'exit 3' > "$W/bin/koloq-doc"
    chmod +x "$W/bin/koloq-doc"
    out="$(PATH="$W/bin:$PATH" kqvm --heap-size 512M "$W/build_site.kqx" "$R" "$W/out0" "$W/ref-plain" 2>&1)"; got=$?
    if [ $got = 1 ] && printf '%s' "$out" | grep -q 'FAILED -- koloq-doc did not colour the code (exit 3): no colour today'; then
        ok "a koloq-doc that fails fails the build"
    else bad "a koloq-doc that fails: exit $got, said '$out'"; fi
fi

# A page with a banner that build_site.kq cannot find is a failure of the build.
mkdir -p "$W/ref-kept"
printf '<!doctype html><title>kam — Koloq Docs</title><header><a href="../index.html" class="kq-brand"><span class="kq-brand-name">Koloq</span></a></header>\n' > "$W/ref-kept/index.html"
out="$(kqvm --heap-size 512M "$W/build_site.kqx" "$R" "$W/out2" "$W/ref-kept" 2>&1)"; got=$?
if [ $got != 0 ] && printf '%s' "$out" | grep -q 'FAILED -- .*index.html: the banner of koloq doc is not where build_site.kq looks for it'; then
    ok "a page that keeps the banner of Koloq fails the build"
else bad "a page that keeps the banner of Koloq: exit $got, said '$out'"; fi
exit $rc
