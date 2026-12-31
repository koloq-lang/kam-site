# kam-site

The website of the Koloq Actor Mesh. The product, its guide and its specification are in
[koloq-lang/kam](https://github.com/koloq-lang/kam); this repository holds what makes the site.

- `build.sh`, `build_site.kq`, `layout.html`, `pages/`, `assets/`: the program and the pages of the site.
- `site.toml`: its settings, and `[kam]`, the **tag or commit of kam** the guide, the
  specification, the examples, the changelog and the reference are taken from. The site changes
  when that line does.
- `koloq-build`: the Koloq build the site is made with.
- `tests/run_checks.sh`: the gate (the cases of the program, the build, the links).
- `.github/workflows/pages.yml`: the gate, then the publication on GitHub Pages.

```sh
tests/run_checks.sh            # PASSED, with Koloq on PATH
KAM_SRC=/path/to/kam tests/run_checks.sh   # a local checkout instead of a fetch
build.sh [OUT]                 # the site in target/site
```

Licensed under MIT OR Apache-2.0, as kam.
