_throw_inconsistent_tree(node, msg) = throw(ErrorException("inconsistent merger tree at $(repr(node)): $msg"))

"""
    first_progenitor_sibling(node::AbstractMergerTreeNode) -> Union{typeof(node),Nothing}

Returns the node of the first progenitor sibling of the halo, or `nothing` if it has no descendant.

The first progenitor sibling is the main progenitor of the descendant of the halo, i.e., the main progenitor
on the branch that the halo merges into. For the main progenitor, it is the node itself.

Merger tree nodes may specialize this function, e.g., if the tree stores the relation.

# Examples
```jldoctest
julia> first_progenitor_sibling(nodes[4]) == nodes[2]
true

julia> first_progenitor_sibling(nodes[2]) == nodes[2]
true

julia> isnothing(first_progenitor_sibling(nodes[1]))
true
```
"""
function first_progenitor_sibling(node::AbstractMergerTreeNode)
    desc = descendant(node)
    isnothing(desc) && return nothing
    first = first_progenitor(desc)
    isnothing(first) && _throw_inconsistent_tree(node, "the descendant of the halo has no progenitors")
    return first
end

"""
    prev_progenitor_sibling(node::AbstractMergerTreeNode) -> Union{typeof(node),Nothing}

Returns the node of the previous progenitor sibling of the halo, or `nothing` if there is none.

The previous progenitor sibling is the previous halo with the same descendant, in the order of the progenitors
given by the tree, which is not necessarily an order by mass.

Merger tree nodes may specialize this function, e.g., if the tree stores the relation.

# Examples
```jldoctest
julia> prev_progenitor_sibling(nodes[3]) == nodes[2]
true

julia> isnothing(prev_progenitor_sibling(nodes[2]))
true
```
"""
function prev_progenitor_sibling(node::AbstractMergerTreeNode)
    sibling = first_progenitor_sibling(node)
    # separate checks, so that inference narrows `sibling` to a node also on Julia 1.14
    isnothing(sibling) && return nothing
    sibling == node && return nothing
    while true
        next = next_progenitor_sibling(sibling)
        isnothing(next) && _throw_inconsistent_tree(node, "the halo is not a progenitor of its descendant")
        next == node && return sibling
        sibling = next
    end
end

"""
    prev_halo_in_fof(node::AbstractMergerTreeNode) -> Union{typeof(node),Nothing}

Returns the node of the previous halo in the friends-of-friends (FoF) group of the halo, or `nothing` if there
is none.

The previous halo is the previous subhalo of the group, in the order of the subhalos given by the tree. The
node has to implement [`first_halo_in_fof`](@ref) and [`next_halo_in_fof`](@ref).

Merger tree nodes may specialize this function, e.g., if the tree stores the relation.

# Examples
```jldoctest
julia> prev_halo_in_fof(nodes[3]) == nodes[2]
true

julia> isnothing(prev_halo_in_fof(nodes[2]))
true
```
"""
function prev_halo_in_fof(node::AbstractMergerTreeNode)
    sibling = first_halo_in_fof(node)
    sibling == node && return nothing
    while true
        next = next_halo_in_fof(sibling)
        isnothing(next) &&
            _throw_inconsistent_tree(node, "the halo is not in the FoF group of its first halo in FoF")
        next == node && return sibling
        sibling = next
    end
end
