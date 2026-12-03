```@meta
CurrentModule = MergerTreeInterface
DocTestSetup = Main.DOCTEST_SETUP
```

# MergerTreeInterface

[`MergerTreeInterface`](https://github.com/lucasvalenzuela/MergerTreeInterface.jl) defines the interface for
traversing merger trees of cosmological simulations. Packages that read merger trees implement a few functions
for the nodes of their trees, and MergerTreeInterface provides the traversal functions and iterators for all
of them.

A **node** refers to a halo of a merger tree. The traversal functions take a node and return the node of a
related halo, or `nothing` if there is none. A halo is not necessarily identified in every snapshot, so
related halos can be more than one snapshot apart.


## Installation

This package is available through the public registry
[CosmoAnalysisRegistry](https://github.com/lucasvalenzuela/CosmoAnalysisRegistry). Add the registry once per
Julia installation, together with the General registry, which provides the dependencies:
```julia
using Pkg
Pkg.Registry.add("General")
Pkg.Registry.add(url="https://github.com/lucasvalenzuela/CosmoAnalysisRegistry")
```

The package requires Julia 1.12 or newer and can then be installed with:
```julia
Pkg.add("MergerTreeInterface")
```


## Usage

The examples use the nodes `nodes` of a small merger tree of the test suite, in which halo 1 has the
progenitors 2, 3, and 4, halo 2 the progenitors 5, 6, and 7, halo 3 the progenitors 8 and 9, halo 5 the
progenitor 10, and halo 10 the progenitor 11. The friends-of-friends (FoF) groups are (1), (2, 3), (4),
(5, 6, 7), (8, 9), (10), and (11), each starting with its first halo. The field `index` of these nodes is the
number of their halo:

```jldoctest
julia> using MergerTreeInterface

julia> first_progenitor(nodes[2]) == nodes[5]
true

julia> [prog.index for prog in first_progenitors_and_self(nodes[1])]
5-element Vector{Int64}:
  1
  2
  5
 10
 11

julia> [prog.index for prog in direct_progenitors(nodes[2])]
3-element Vector{Int64}:
 5
 6
 7
```

The functions and iterators are:
- [`first_progenitor`](@ref), [`descendant`](@ref): the first or main progenitor and the descendant
- [`first_progenitor_sibling`](@ref), [`next_progenitor_sibling`](@ref), [`prev_progenitor_sibling`](@ref):
  the main progenitor of the descendant, and the next and previous progenitors of the descendant in the order
  given by the tree
- [`first_halo_in_fof`](@ref), [`next_halo_in_fof`](@ref), [`prev_halo_in_fof`](@ref): the main subhalo of the
  friends-of-friends (FoF) group, and the next and previous halos of the group in the order given by the tree
- [`first_progenitors`](@ref), [`first_progenitors_and_self`](@ref): the main progenitors, back in time
- [`descendants`](@ref), [`descendants_and_self`](@ref): the descendants, forward in time
- [`direct_progenitors`](@ref): all progenitors of the halo
- [`progenitor_siblings`](@ref): the progenitors of the descendant that follow the halo
- [`halos_in_fof`](@ref): all halos of the FoF group
- [`nodes_in_tree`](@ref): all halos of the merger tree of the halo
- [`main_branch`](@ref): the main progenitors, the halo, and the descendants, from the earliest to the latest
- [`get_tree`](@ref): the tree of the node


## Implementing the interface

A package that reads merger trees defines a subtype of
[`AbstractMergerTreeNode`](@ref MergerTreeInterface.AbstractMergerTreeNode) for the nodes of its trees and
implements the following methods for it. The other functions are defined in terms of these, and the subtype
may specialize them, e.g., if the tree stores the relations.

| Method                                                    | Notes                                     |
|:----------------------------------------------------------|:------------------------------------------|
| [`first_progenitor(node)`](@ref first_progenitor)         | node or `nothing`                         |
| [`descendant(node)`](@ref descendant)                     | node or `nothing`                         |
| [`next_progenitor_sibling(node)`](@ref next_progenitor_sibling) | node or `nothing`                   |
| [`get_tree(node)`](@ref get_tree)                         |                                           |
| `==`, [`hash`](@extref Base.hash)                         | if `===` does not identify the nodes of the same halo |
| [`first_halo_in_fof(node)`](@ref first_halo_in_fof)       | node; for trees with FoF groups           |
| [`next_halo_in_fof(node)`](@ref next_halo_in_fof)         | node or `nothing`; for trees with FoF groups |

The methods return nodes of the same type as the node they are called for, so that the traversal is type
stable. The trees that [`get_tree`](@ref) returns for nodes of the same tree are equal by `==`.

[`MergerTreeInterface.test_interface`](@ref) tests an implementation, e.g., in the test suite of the package,
with MergerTreeInterface among the dependencies of the tests:

```julia
using MyTreeReader
using MergerTreeInterface
using Test

@testset "MyTreeReader" begin
    nodes = ...  # nodes of a tree, including some with and without progenitors and descendants
    MergerTreeInterface.test_interface(nodes)  # fof=false for trees without FoF groups
end
```

Implementations whose trees hold further halos than those connected through descendants and progenitors, or
that store the halos of a tree, specialize [`nodes_in_tree`](@ref).


## Column trees

A [`ColumnTree`](@ref) stores the data of the halos in columns, i.e., vectors with one entry per halo, and its
nodes implement the interface. A tree can hold only some relations and properties of the halos, e.g., those read
from files, and is traversed through the relations it holds. With a literal name, the properties of the nodes
are inferred as precisely as the columns:

```jldoctest
julia> tree = ColumnTree(; descendant=[0, 1, 2], mvir=[10.0, 6.0, 2.0]);

julia> [halo.mvir for halo in descendants_and_self(tree[3])]
3-element Vector{Float64}:
  2.0
  6.0
 10.0
```


## Reference

```@autodocs
Modules = [MergerTreeInterface]
Filter = t -> t ∉ (MergerTreeInterface.AbstractMergerTreeNode, MergerTreeInterface.ColumnNode, MergerTreeInterface.RELATION_COLUMNS, MergerTreeInterface.test_interface)
```


## Developer documentation

The following names are public, but not exported.

```@docs
MergerTreeInterface.AbstractMergerTreeNode
MergerTreeInterface.ColumnNode
MergerTreeInterface.RELATION_COLUMNS
MergerTreeInterface.test_interface
```
