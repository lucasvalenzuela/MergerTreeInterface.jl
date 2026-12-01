# The iterators over the relations of a merger tree node hold that node, and are shown as the calls that
# create them.
struct FirstProgenitors{N<:AbstractMergerTreeNode}
    node::N
    self::Bool
end

struct Descendants{N<:AbstractMergerTreeNode}
    node::N
    self::Bool
end

struct DirectProgenitors{N<:AbstractMergerTreeNode}
    node::N
end

struct ProgenitorSiblings{N<:AbstractMergerTreeNode}
    node::N
end

struct HalosInFoF{N<:AbstractMergerTreeNode}
    node::N
end

const NodeIterator{N} =
    Union{FirstProgenitors{N},Descendants{N},DirectProgenitors{N},ProgenitorSiblings{N},HalosInFoF{N}}

Base.eltype(::Type{<:NodeIterator{N}}) where {N} = N
Base.IteratorSize(::Type{<:NodeIterator}) = Base.SizeUnknown()

# The first node of the iterator, and the node that follows `node`.
_first_node(S::FirstProgenitors) = S.self ? S.node : first_progenitor(S.node)
_first_node(S::Descendants) = S.self ? S.node : descendant(S.node)
_first_node(S::DirectProgenitors) = first_progenitor(S.node)
_first_node(S::ProgenitorSiblings) = next_progenitor_sibling(S.node)
_first_node(S::HalosInFoF) = first_halo_in_fof(S.node)
_next_node(::FirstProgenitors, node) = first_progenitor(node)
_next_node(::Descendants, node) = descendant(node)
_next_node(::Union{DirectProgenitors,ProgenitorSiblings}, node) = next_progenitor_sibling(node)
_next_node(::HalosInFoF, node) = next_halo_in_fof(node)

# The state is the current node, of the concrete type N: a state of type Union{Nothing,N} is allocated on the
# heap for node types that hold references, when iterate is not inlined.
function Base.iterate(S::NodeIterator)
    node = _first_node(S)
    return isnothing(node) ? nothing : (node, node)
end
function Base.iterate(S::NodeIterator, node)
    next = _next_node(S, node)
    return isnothing(next) ? nothing : (next, next)
end

_function_name(S::FirstProgenitors) = S.self ? "first_progenitors_and_self" : "first_progenitors"
_function_name(S::Descendants) = S.self ? "descendants_and_self" : "descendants"
_function_name(::DirectProgenitors) = "direct_progenitors"
_function_name(::ProgenitorSiblings) = "progenitor_siblings"
_function_name(::HalosInFoF) = "halos_in_fof"

function Base.show(io::IO, S::NodeIterator)
    print(io, _function_name(S), "(")
    show(io, S.node)
    print(io, ")")
    return nothing
end

"""
    first_progenitors(node::AbstractMergerTreeNode)

Returns an iterator over the nodes of the main progenitors of the halo, back in time, i.e., over its first
progenitor, the first progenitor of that one, and so on.

Also see [`first_progenitors_and_self`](@ref).

# Examples
```jldoctest
julia> first_progenitors(nodes[1])
first_progenitors(MockNode 1)

julia> [prog.index for prog in first_progenitors(nodes[1])]
4-element Vector{Int64}:
  2
  5
 10
 11
```
"""
first_progenitors(node::AbstractMergerTreeNode) = FirstProgenitors(node, false)

"""
    first_progenitors_and_self(node::AbstractMergerTreeNode)

Returns an iterator over the node and the nodes of the main progenitors of the halo, back in time.

Also see [`first_progenitors`](@ref).

# Examples
```jldoctest
julia> [prog.index for prog in first_progenitors_and_self(nodes[1])]
5-element Vector{Int64}:
  1
  2
  5
 10
 11
```
"""
first_progenitors_and_self(node::AbstractMergerTreeNode) = FirstProgenitors(node, true)

"""
    descendants(node::AbstractMergerTreeNode)

Returns an iterator over the nodes of the descendants of the halo, forward in time, i.e., over its descendant,
the descendant of that one, and so on.

Also see [`descendants_and_self`](@ref).

# Examples
```jldoctest
julia> [desc.index for desc in descendants(nodes[11])]
4-element Vector{Int64}:
 10
  5
  2
  1
```
"""
descendants(node::AbstractMergerTreeNode) = Descendants(node, false)

"""
    descendants_and_self(node::AbstractMergerTreeNode)

Returns an iterator over the node and the nodes of the descendants of the halo, forward in time.

Also see [`descendants`](@ref).

# Examples
```jldoctest
julia> [desc.index for desc in descendants_and_self(nodes[11])]
5-element Vector{Int64}:
 11
 10
  5
  2
  1
```
"""
descendants_and_self(node::AbstractMergerTreeNode) = Descendants(node, true)

"""
    direct_progenitors(node::AbstractMergerTreeNode)

Returns an iterator over the nodes of all progenitors of the halo, starting with its main progenitor and
continuing in the order of the progenitors given by the tree.

Also see [`progenitor_siblings`](@ref).

# Examples
```jldoctest
julia> [prog.index for prog in direct_progenitors(nodes[2])]
3-element Vector{Int64}:
 5
 6
 7
```
"""
direct_progenitors(node::AbstractMergerTreeNode) = DirectProgenitors(node)

"""
    progenitor_siblings(node::AbstractMergerTreeNode)

Returns an iterator over the nodes of the progenitor siblings that follow the halo in the order of the
progenitors given by the tree, i.e., over the halos with the same descendant from its next progenitor sibling
on.

Also see [`direct_progenitors`](@ref).

# Examples
```jldoctest
julia> [sib.index for sib in progenitor_siblings(nodes[5])]
2-element Vector{Int64}:
 6
 7
```
"""
progenitor_siblings(node::AbstractMergerTreeNode) = ProgenitorSiblings(node)

"""
    halos_in_fof(node::AbstractMergerTreeNode)

Returns an iterator over the nodes of all halos in the friends-of-friends (FoF) group of the halo, starting
with the first halo of the group and continuing in the order of the subhalos given by the tree.

The node has to implement [`first_halo_in_fof`](@ref) and [`next_halo_in_fof`](@ref).

# Examples
```jldoctest
julia> [halo.index for halo in halos_in_fof(nodes[6])]
3-element Vector{Int64}:
 5
 6
 7
```
"""
halos_in_fof(node::AbstractMergerTreeNode) = HalosInFoF(node)

"""
    main_branch(node::AbstractMergerTreeNode)

Returns the nodes of the main progenitors of the halo, the node, and the nodes of its descendants, from the
earliest to the latest in time.

The default implementation is not lazy, unlike [`first_progenitors`](@ref) and [`descendants`](@ref): it
traverses the whole branch of the merger tree when it is called and returns a `Vector`. Merger tree nodes may
specialize this function, e.g., if the tree stores the branches, and return another collection of the nodes,
whose element type is the type of the node.

For a halo that is not the first progenitor of its descendant, the nodes after it are on the main branch of
the halo it merges into.

# Examples
```jldoctest
julia> [node.index for node in main_branch(nodes[10])]
5-element Vector{Int64}:
 11
 10
  5
  2
  1

julia> [node.index for node in main_branch(nodes[6])]
3-element Vector{Int64}:
 6
 2
 1
```
"""
function main_branch(node::AbstractMergerTreeNode)
    branch = reverse!(collect(first_progenitors_and_self(node)))
    for desc in descendants(node)
        push!(branch, desc)
    end
    return branch
end

"""
    nodes_in_tree(node::AbstractMergerTreeNode)

Returns the nodes of all halos of the merger tree that the halo belongs to, including the node itself, as a
collection whose element type is the type of the node.

The default implementation returns a `Vector` of the halos that are connected to the halo through descendants
and progenitors: the root of the tree, i.e., the last descendant of the halo, and all its progenitors, depth
first, with the first progenitor of each halo before its progenitor siblings. The main branch of each halo is
thus contiguous. Merger tree nodes specialize this function if a tree holds further halos, e.g., several roots
in the same friends-of-friends group, or if the tree stores its halos, and may return the halos in another
order.

# Examples
```jldoctest
julia> [treenode.index for treenode in nodes_in_tree(nodes[6])]
11-element Vector{Int64}:
  1
  2
  5
 10
 11
  6
  7
  3
  8
  9
  4
```
"""
function nodes_in_tree(node::AbstractMergerTreeNode)
    root = node
    for desc in descendants(node)
        root = desc
    end
    treenodes = typeof(node)[]
    stack = [root]
    while !isempty(stack)
        treenode = pop!(stack)
        push!(treenodes, treenode)
        # the progenitors are pushed in reverse so that the first progenitor is visited first
        nstack = length(stack)
        for prog in direct_progenitors(treenode)
            push!(stack, prog)
        end
        reverse!(stack, nstack + 1, length(stack))
    end
    return treenodes
end
