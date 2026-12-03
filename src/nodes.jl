"""
    abstract type AbstractMergerTreeNode end

Abstract type of the nodes of a merger tree, each of which refers to a halo of the tree.

A subtype implements [`first_progenitor`](@ref), [`descendant`](@ref), [`next_progenitor_sibling`](@ref),
and [`get_tree`](@ref), and for trees with friends-of-friends (FoF) groups also [`first_halo_in_fof`](@ref)
and [`next_halo_in_fof`](@ref). The other functions of the interface are defined in terms of these.

Nodes are compared with `==`, which is true for nodes of the same halo. If `===` does not identify the nodes
of the same halo, e.g., because a node holds a mutable object other than its tree, the subtype also implements
`==` and, consistent with it, [`hash`](@extref Base.hash).

This type is not exported; it is accessible as `MergerTreeInterface.AbstractMergerTreeNode`.
"""
abstract type AbstractMergerTreeNode end

Base.broadcastable(node::AbstractMergerTreeNode) = Ref(node)

"""
    first_progenitor(node) -> Union{typeof(node),Nothing}

Returns the node of the first progenitor of the halo, which is its main progenitor, or `nothing` if it has
none.

Merger tree nodes implement this function.

# Examples
```jldoctest
julia> first_progenitor(nodes[2]) == nodes[5]
true

julia> isnothing(first_progenitor(nodes[4]))
true
```
"""
function first_progenitor end

"""
    descendant(node) -> Union{typeof(node),Nothing}

Returns the node of the descendant of the halo, or `nothing` if it has none.

Merger tree nodes implement this function.

# Examples
```jldoctest
julia> descendant(nodes[5]) == nodes[2]
true

julia> isnothing(descendant(nodes[1]))
true
```
"""
function descendant end

"""
    next_progenitor_sibling(node) -> Union{typeof(node),Nothing}

Returns the node of the next progenitor sibling of the halo, or `nothing` if there is none.

The next progenitor sibling is the next halo with the same descendant, in the order of the progenitors given
by the tree, which is not necessarily an order by mass. A halo without a descendant has no progenitor
siblings.

Merger tree nodes implement this function.

# Examples
```jldoctest
julia> next_progenitor_sibling(nodes[2]) == nodes[3]
true

julia> isnothing(next_progenitor_sibling(nodes[4]))
true
```
"""
function next_progenitor_sibling end

"""
    get_tree(node)

Returns the merger tree that the node belongs to.

Merger tree nodes implement this function. The related nodes that the traversal functions return belong to the
same tree, i.e., their trees are equal by `==`.

# Examples
```jldoctest
julia> get_tree(nodes[5]) == get_tree(nodes[1])
true
```
"""
function get_tree end

"""
    first_halo_in_fof(node) -> typeof(node)

Returns the node of the first halo in the friends-of-friends (FoF) group of the halo, which is the main
subhalo of the group. For the main subhalo, it is the node itself.

Merger tree nodes of trees with FoF groups implement this function.

# Examples
```jldoctest
julia> first_halo_in_fof(nodes[3]) == nodes[2]
true

julia> first_halo_in_fof(nodes[2]) == nodes[2]
true
```
"""
function first_halo_in_fof end

"""
    next_halo_in_fof(node) -> Union{typeof(node),Nothing}

Returns the node of the next halo in the friends-of-friends (FoF) group of the halo, or `nothing` if there is
none.

The next halo is the next subhalo of the group, in the order of the subhalos given by the tree.

Merger tree nodes of trees with FoF groups implement this function.

# Examples
```jldoctest
julia> next_halo_in_fof(nodes[2]) == nodes[3]
true

julia> isnothing(next_halo_in_fof(nodes[3]))
true
```
"""
function next_halo_in_fof end

"""
    read_tree(T, args...; kwargs...)

Reads a merger tree, e.g., from the files of a merger tree or from a simulation.

MergerTreeInterface defines no methods for this function. Packages that read merger trees add methods to it, so
that these packages can be loaded together. Each method dispatches on a type of its package, e.g., the type of
the returned tree as the first argument for reading a file of a given format, `read_tree(MyTree, file)`, so
that the methods of different packages do not overwrite each other.
"""
function read_tree end
