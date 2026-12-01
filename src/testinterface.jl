"""
    MergerTreeInterface.test_interface(nodes; fof::Bool=true, maxsteps::Integer=10^6)

Tests that the merger tree nodes `nodes` implement the interface of MergerTreeInterface, for use in the test
suites of implementations.

The method is defined when the standard library Test is loaded, e.g., with `using Test`.

The tests run in a [`@testset`](@extref Test.@testset). For every node of `nodes`, which should include nodes
with and without progenitors, descendants, and progenitor siblings, they check that
- the nodes are of the same concrete subtype of
  [`MergerTreeInterface.AbstractMergerTreeNode`](@ref), equal to themselves, and that the related nodes
  returned by [`first_progenitor`](@ref), [`descendant`](@ref), [`next_progenitor_sibling`](@ref),
  [`first_progenitor_sibling`](@ref), and [`prev_progenitor_sibling`](@ref) are inferred as of that type or
  `nothing`, and those of the first three are not equal to the node,
- the related nodes belong to the same tree by [`get_tree`](@ref),
- the descendant of every progenitor of the halo, from its first progenitor on through the next progenitor
  siblings, is the halo,
- the halo is among the progenitors of its descendant, the first of these is its first progenitor sibling, and
  the one before it is its previous progenitor sibling by [`prev_progenitor_sibling`](@ref)*,
- the next progenitor sibling has the same descendant as the halo, and a halo without a descendant has none,
- the chains of first progenitors and of descendants end,
- [`main_branch`](@ref)* returns the nodes of the first progenitors from the earliest on, the node, and the
  descendants, as a collection with elements of the type of the node,
- [`nodes_in_tree`](@ref)* returns each halo of the tree once, including the halos connected to the halo
  through descendants and progenitors, as a collection with elements of the type of the node, the relations of these halos (including the FoF relations with `fof=true`)
  are halos of the same tree, and the halos of the tree among `nodes` have the same halos in their tree.

With `fof=true`, the default, for trees with friends-of-friends (FoF) groups, they also check
for every node that
- [`first_halo_in_fof`](@ref) is inferred as of the type of the node, and [`next_halo_in_fof`](@ref) and
  [`prev_halo_in_fof`](@ref) as of that type or `nothing`, and the next halo in the group is not equal to the
  node,
- the first halo in the FoF group of the halo is its own first halo in the group, and
- the halo is among the halos of the FoF group of its first halo, from that one on through the next halos in
  the group, which all have the same first halo, and the one before it is its previous halo in the group by
  [`prev_halo_in_fof`](@ref)*.

The checks marked with * run only if the node type specializes the function; the default methods are tested by
MergerTreeInterface itself. Each list of progenitors of a descendant and each FoF group is built only once, so
that large groups can be tested with all their nodes.

Chains of nodes that do not end after `maxsteps` steps count as failures.

Each part of the interface is tested in its own `@testset`, within one `@testset` that is returned. As for any
`@testset` that is not within another one, failed tests make it throw an error instead. A failed test reports
the nodes for which a check failed.

# Examples
```jldoctest; filter = r"(Test Summary:[\\s\\S]*)?"
julia> using Test

julia> MergerTreeInterface.test_interface(nodes);
Test Summary:
```
"""
function test_interface end
