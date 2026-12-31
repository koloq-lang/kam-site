<!-- description: Install the Koloq Actor Mesh (KAM): the Koloq toolchain it is built with, the library kam as a dependency of your package, and the agent kamagent. -->

# Install KAM

KAM is a Koloq workspace: a library, `kam`, and its agent, `kamagent`. It needs nothing
but Koloq: no service to install, no cluster. The parts of tier 1 need nothing more, unless
you keep the control plane of a cluster in PostgreSQL: then the base, and a role for the
agents ([the guide, chapter 11](guide/11-control-plane.html#postgresql)).

## 1. Koloq

KAM @@VERSION@@ needs Koloq @@KOLOQ_REQUIRED@@: that is what its `koloq.toml` requires
(`[toolchain] required`). It is built and checked with the build **@@KOLOQ_BUILD@@**. Install
that build with the Koloq installer (Linux and macOS):

```sh
curl -fsSL https://koloq.org/install.sh | sh -s -- --version @@KOLOQ_BUILD@@
```

Add `--no-use` to install it beside another build without making it the default. The other
ways to install Koloq, Windows included, are on [koloq.org](@@KOLOQ@@install/).

## 2. The library, in your package

Add `kam` to the dependencies of your package, from the public repository:

```sh
koloq add kam --git @@REPOSITORY@@ \
    --tag @@TAG@@ --subdir kam
```

which writes in its `koloq.toml`:

```toml
[dependencies]
kam = { git = "@@REPOSITORY@@", tag = "@@TAG@@", subdir = "kam" }
```

Then `import kam` in your code: `kam.version()` gives `@@VERSION@@`.

## 3. The agent

The first program that opens the bus of a session starts the agent, `kamagent`: the program
named by `KAM_AGENT` (a `.kqx`, or a command), else `kamagent.kqx` beside the program, else
`kamagent` on the `PATH`. Build it from the repository:

```sh
git clone --branch @@RELEASE@@ @@REPOSITORY@@ kam
cd kam
koloq build
export KAM_AGENT="$PWD/target/debug/kamagent.kqx"
```

The same build gives the examples: `target/debug/session.kqx` is the example of two programs
on the bus of a session, which the [examples](examples/index.html) describe.

## Check it

In the clone:

```sh
koloq run -p kamagent -- --version    # kamagent @@VERSION@@
```

Next: [the guide](guide/index.html), from your first actor on the bus.
