"""
    MergerTreeInterface.test_interface(nodes; fof::Bool=true, maxsteps::Integer=10^6)

Tests that the merger tree nodes `nodes` implement the interface of MergerTreeInterface, for use in the test
suites of implementations.

The method is defined when the standard library Test is loaded, e.g., with `using Test`.

The tests run in a `@testset`. For every node of `nodes`, which should include nodes with and without
progenitors, descendants, and progenitor siblings, they check that
- the nodes are of the same concrete subtype of
  [`MergerTreeInterface.AbstractMergerTreeNode`](@ref), equal to themselves, and that the related nodes
  returned by [`first_progenitor`](@ref), [`descendant`](@ref), and [`next_progenitor_sibling`](@ref) are
  inferred as of that type or `nothing`, and are not equal to the node,
- the related nodes belong to the same tree by [`get_tree`](@ref),
- the descendant of every progenitor of the halo, from its first progenitor on through the next progenitor
  siblings, is the halo,
- the halo is among the progenitors of its descendant, and the first of these is its first progenitor sibling,
- the next progenitor sibling has the same descendant as the halo, and a halo without a descendant has none,
- the chains of first progenitors and of descendants end.

With `fof=true`, they also check for every node that
- [`first_halo_in_fof`](@ref) and [`next_halo_in_fof`](@ref) are inferred as of the type of the node or
  `nothing`, and the next halo in the group is not equal to the node,
- the first halo in the FoF group of the halo is its own first halo in the group, and
- the halo is among the halos of the FoF group of its first halo, from that one on through the next halos in
  the group, which all have the same first halo.

Chains of nodes that do not end after `maxsteps` steps count as failures.

Each part of the interface is tested in its own `@testset`. A failed test reports the nodes for which a check
failed.

# Examples
```jldoctest; filter = r"(Test Summary:[\\s\\S]*)?"
julia> using Test

julia> MergerTreeInterface.test_interface(nodes);
Test Summary:
```
"""
function test_interface end
