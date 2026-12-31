<!-- description: What is new in the Koloq Actor Mesh (KAM) since 0.1.0: the first parts of tier 1, the cluster, with their guide, an example, their tests, their measures and events; and what changes on the bus of a session. -->

# What's new

Since KAM 0.1.0, which gave tier 0, **tier 1 is under way**: the cluster, a few machines that
keep one list of their members, notice the one that stops answering, and never run an actor
in two places at once. This page says what you can use of it today, where to read about it,
and what changes for the programs you already wrote. Every change, one by one, is in the
[changelog](changelog.html).

## Tier 1: the parts of a cluster

The parts of tier 1 are in the library `kam`, each a module that a program calls and tests:

| module | what it does | in the guide |
|---|---|---|
| [`kam`](api/kam/index.html) (the identities) | the authority of a cluster, the enrolment of a machine, the certificates of its nodes | [chapter 10](guide/10-tier-1-and-forming-a-cluster.html) |
| [`kam.cluster`](api/kam/cluster/index.html) | the members, their states and their heartbeats | [chapters 10](guide/10-tier-1-and-forming-a-cluster.html#the-heartbeats-and-the-times-of-a-cluster) and [12](guide/12-failures.html#a-member-that-stops-answering) |
| [`kam.spi`](api/kam/spi/index.html), [`kam.raft`](api/kam/raft/index.html), [`kam.postgres`](api/kam/postgres/index.html) | the control plane, the store every machine reads: integrated in a member, or in PostgreSQL | [chapter 11](guide/11-control-plane.html) |
| [`kam.lease`](api/kam/lease/index.html) | the lease of a node, and the assignment of an actor to a node | [chapter 12](guide/12-failures.html#the-lease-of-a-node) |
| [`kam.directory`](api/kam/directory/index.html), [`kam.anchored`](api/kam/anchored/index.html) | the names of the cluster, and the actors placed on its nodes | [chapter 12](guide/12-failures.html#what-the-program-sees) |
| [`kam.lifecycle`](api/kam/lifecycle/index.html), [`kam.drain`](api/kam/drain/index.html) | the ordered start and stop of a node, and its drain | [chapter 13](guide/13-drain.html) |
| [`kam.node`](api/kam/node/index.html) | the node of a cluster: what makes of a program a node on the bus of its cluster | [chapter 10](guide/10-tier-1-and-forming-a-cluster.html#the-bus-of-a-cluster) |

**The bus of a cluster is opened by a program that joined the cluster as a node**
([`kam.node`](api/kam/node/index.html), [chapter 10](guide/10-tier-1-and-forming-a-cluster.html#the-bus-of-a-cluster)):
`kam.open(kam.Scope.CLUSTER)` then gives it, and the program calls the actors of the other
nodes. A program that joined none is still refused, and `kamagent` does not form a cluster:
the program that forms it holds its control plane. The other modules can be called one by
one, to test what a cluster does under failures, or to drive a drain.

## Four new chapters of the guide

- [10. Tier 1: forming a cluster](guide/10-tier-1-and-forming-a-cluster.html): the words of a
  cluster, its authority, the enrolment of a machine, the list of its members, the times of
  its heartbeats.
- [11. The control plane: integrated or PostgreSQL](guide/11-control-plane.html): which one to
  choose, the writes on the revision read, the leases of the plane, PostgreSQL and its
  refusals, the suite of conformance.
- [12. The failures, and what the program sees](guide/12-failures.html): a member suspect then
  retired, a partition, the lease of a node, what an actor and its callers see.
- [13. The drain](guide/13-drain.html): the passage key by key and `prepare`, the forced end
  under a deadline, the budget of a stop and `SIGTERM`.

Each program of these chapters is built and run by the checks of the repository, as those of
the chapters of tier 0 are.

## An example: a node cut off

[cluster-failover](examples/cluster-failover.html) has two nodes and an anchored actor, the
cart of a customer. The node that holds it is cut off; once its lease is over, the cart is
made anew on the other node and the calls go on, in their order. The two nodes are simulated in
one program, on the leases, the placement and the routes of the library.

## Testing a cluster

- [`kam.testing.cluster(n)`](api/kam/testing/cluster.html) starts a cluster on one machine for
  a test: real nodes, the faults the test asks for (kill, freeze, cut and delay of a link,
  silent control plane, shifted clock), and a clock of the mesh that the test moves.
- [`kam.testing.control_plane_suite`](api/kam/testing/control_plane_suite.html) is the suite
  of conformance of a control plane: the integrated plane and PostgreSQL both pass it, and so
  must a provider of yours ([chapter 11](guide/11-control-plane.html#testing-a-provider)).
- `kam-bench local` plays two scenarios of tier 1 on a cluster of three nodes: members that
  enter by their enrolment token and beat, a token already used refused; and a frozen node,
  suspect, then retired for good ([chapter 6](guide/06-testing.html#the-bench-kam-bench-local)).
- It plays ten more, as far as this version goes: overload, the loss of a node, a partition, a
  silent control plane, the clocks, measures and health, identities and a short long run. What it
  cannot play it reports `skipped` with the reason; the two scenarios of the actor pool are
  skipped as a whole.
- `kam-bench soak` runs a cluster for long under faults drawn from a seed; its report gives
  the seed, which plays the same faults again.

## Measuring a node of tier 1

- **The measures of tier 1** are published with those of tier 0, on `/metrics`
  ([chapter 7](guide/07-observing.html#the-measures)):
  - the drains, `kam_drains_total` and `kam_drain_duration_seconds`, by
    [`kam.drain.Drain`](api/kam/drain/Drain.class/index.html);
  - the passage of a key to another node, `kam_handovers_total` and
    `kam_handover_duration_seconds`, by published name;
  - the lease of a node, `kam_lease_renewals_total` and `kam_lease_remaining_seconds`, by
    [`kam.lease.LeaseHolder`](api/kam/lease/LeaseHolder/index.html);
  - the assignments of the anchored actors, `kam_assignments`, by
    [`kam.anchored.Anchors`](api/kam/anchored/Anchors/index.html);
  - the members and the links, `kam_members` and `kam_link_saturated_total`, by
    [`kam.cluster.HeartbeatKeeper`](api/kam/cluster/HeartbeatKeeper/index.html).

  `kam_rollout_instances`, `kam_heartbeat_rtt_seconds` and `kam_link_queue_bytes` are declared
  and have no series yet.
- **The events of operation**, in [`kam.admin`](api/kam/admin/index.html): a program
  subscribes to the signals of [`kam.admin.Events`](api/kam/admin/Events.interface/index.html), such as
  `subscribe kam.admin.events().node_changed`. They say:
  - the peers that join, leave or are lost;
  - the end of the drain of the node;
  - a key whose preparation is refused;
  - an anchored actor made, or that lost its name;
  - an actor restarted.
- **The health of a node counts the start of its services**: under
  [`kam.lifecycle.Startup`](api/kam/lifecycle/Startup/index.html), a node is not ready until
  each service it starts is. `kam_node_ready` and `/readyz` say so
  ([chapter 7](guide/07-observing.html#health-livez-and-readyz)), and `kam_node_draining` is 1
  once a drain began.

These series and events move in a program that drives `kam.drain`, `kam.lease`,
`kam.anchored`, `kam.cluster` or `kam.lifecycle` itself. A node on the bus of a cluster
([`kam.node`](api/kam/node/index.html)) drives its lease and its assignments, whose series
move there; it drives no drain. [`TestCluster.measures(node)`](api/kam/testing/TestCluster/measures.html)
gives a test what a node of its cluster publishes.

## On the bus of a session

Tier 0 goes on, and gives more:

- **Names on demand are served**: a program hands the bus the factory of a name, and the
  first `get` of a key, from this program or another of the session, makes the actor
  ([chapter 3](guide/03-kinds-of-names.html)).
- **`kamctl` on the bus of the session**: `program list`, `name list`, `program stop`, their
  JSON forms, and an interactive mode ([chapter 9](guide/09-kamctl.html)).
- **The roles of a session**: `kamagent` reads them in its file, and `kam.has_role` answers by
  them, as on a wired bus.
- **The refusals carry their codes**: `KAM-E001` to `KAM-E004` for the file of the agent and
  the manifests, `KAM-E101`, `KAM-E102` and `KAM-E121` for a manifest, `KAM-E403` in the
  journal.

## When you upgrade

Some changes ask something of the programs you have:

- **Restart the programs of a session and their agent together**, all built against the same
  version of `kam`: they say more to one another than before.
- `lookup`, `resolve` and `instances` check that the actor found implements the contract asked
  for, and raise `ContractNotImplementedException` when it does not; before, the first call
  failed.
- The principal of a caller of a session is the user its process runs as, no longer read from
  `USER` or `LOGNAME`: `kam.has_role` may answer otherwise than before.
- A manifest is refused when an anchored name `"on-demand"` or `"actor-pool"` has no
  `factory`, or when another name has one.

The [changelog](changelog.html) lists them all.
