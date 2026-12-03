"""
    MergerTreeInterface.RELATION_COLUMNS

The names of the relation columns of a [`ColumnTree`](@ref), which are the names of the functions that return
the relations: `(:first_progenitor, :descendant, :next_progenitor_sibling, :first_halo_in_fof, :next_halo_in_fof)`.
"""
const RELATION_COLUMNS =
    (:first_progenitor, :descendant, :next_progenitor_sibling, :first_halo_in_fof, :next_halo_in_fof)

# Names that are fields of the tree or of its nodes and therefore cannot be columns.
const RESERVED_COLUMNS = (:columns, :tree, :index)

"""
    ColumnTree(columns::NamedTuple)
    ColumnTree(; name1=column1, name2=column2, ...)

Merger tree whose halo data are stored in columns, i.e., in vectors with one entry per halo, such as the
relations of the halos and their properties. A tree can hold only the columns that are needed, e.g., the
descendants and two properties of the halos.

`tree[i]` returns the [`ColumnNode`](@ref MergerTreeInterface.ColumnNode) of the `i`th halo, which implements
the merger tree interface, and iterating over the tree gives the nodes of all halos. The properties of the tree
are its columns, e.g., `tree.mvir`, and the properties of a node are its entries of the columns, e.g.,
`node.mvir`. With a literal name, both are inferred as precisely as the columns.

The columns named `first_progenitor`, `descendant`, `next_progenitor_sibling`, `first_halo_in_fof`, and
`next_halo_in_fof` hold the relations of the halos, i.e., the indices of the related halos, or 0 if there is
none; `first_halo_in_fof` has no such default. The function of the same name throws an `ArgumentError` for a
tree without the column, so that a tree with only some of the relations can be traversed only through these.
The default [`nodes_in_tree`](@ref) requires `first_progenitor`, `descendant`, and `next_progenitor_sibling`.

The columns have to be vectors with one-based indices and the same length, the relation columns have to have
integer elements, and no column can be named `columns`, `tree`, or `index`.

# Examples
```jldoctest
julia> tree = ColumnTree(;
           descendant=[0, 1, 1, 2],
           first_progenitor=[2, 4, 0, 0],
           next_progenitor_sibling=[0, 3, 0, 0],
           mvir=[10.0, 6.0, 3.0, 5.0],
       )
ColumnTree with 4 nodes
 descendant first_progenitor next_progenitor_sibling mvir

julia> [halo.mvir for halo in first_progenitors_and_self(tree[1])]
3-element Vector{Float64}:
 10.0
  6.0
  5.0

julia> tree.mvir
4-element Vector{Float64}:
 10.0
  6.0
  3.0
  5.0

julia> first_halo_in_fof(tree[1])
ERROR: ArgumentError: the merger tree has no column first_halo_in_fof
[...]
```
"""
struct ColumnTree{C<:NamedTuple}
    columns::C

    function ColumnTree{C}(columns) where {C<:NamedTuple}
        tree = new{C}(columns)
        _check_columns(getfield(tree, :columns))
        return tree
    end
end

ColumnTree(columns::NamedTuple) = ColumnTree{typeof(columns)}(columns)
ColumnTree(; kwargs...) = ColumnTree(NamedTuple(kwargs))

function _check_columns(columns::NamedTuple)
    isempty(columns) && throw(ArgumentError("a ColumnTree needs at least one column"))
    for (name, column) in pairs(columns)
        name in RESERVED_COLUMNS && throw(ArgumentError("a column cannot be named $name"))
        column isa AbstractVector || throw(ArgumentError("column $name is not a vector: $(typeof(column))"))
        Base.require_one_based_indexing(column)
        length(column) == length(first(columns)) || throw(
            DimensionMismatch(
                "column $name has length $(length(column)), but column $(first(keys(columns))) has " *
                "length $(length(first(columns)))",
            ),
        )
        name in RELATION_COLUMNS &&
            !(eltype(column) <: Integer) &&
            throw(ArgumentError("relation column $name has to have integer elements, not $(eltype(column))"))
    end
    return nothing
end

"""
    ColumnTree(nodes::AbstractVector{<:AbstractMergerTreeNode}, columns::NamedTuple=(;); relations=(:first_progenitor, :descendant, :next_progenitor_sibling))

Returns a [`ColumnTree`](@ref) whose rows are the nodes `nodes` of a merger tree, in this order, with the relation
columns `relations` and the further columns `columns`, which hold one entry per node, e.g., properties of the
halos.

The relation columns hold the rows of the nodes that the relation functions of the same names return for the
nodes, so all related nodes have to be among `nodes`, e.g., the nodes of [`nodes_in_tree`](@ref). `relations` is
a tuple of names among [`MergerTreeInterface.RELATION_COLUMNS`](@ref), which `columns` cannot have.

# Examples
```jldoctest
julia> treenodes = nodes_in_tree(nodes[1]);

julia> tree = ColumnTree(treenodes, (; number=[n.index for n in treenodes]))
ColumnTree with 11 nodes
 first_progenitor descendant next_progenitor_sibling number

julia> [halo.number for halo in first_progenitors_and_self(tree[1])]
5-element Vector{Int64}:
  1
  2
  5
 10
 11
```
"""
function ColumnTree(
    nodes::AbstractVector{<:AbstractMergerTreeNode},
    columns::NamedTuple=(;);
    relations=(:first_progenitor, :descendant, :next_progenitor_sibling),
)
    Base.require_one_based_indexing(nodes)
    for name in relations
        name in RELATION_COLUMNS ||
            throw(ArgumentError("$name is not a relation; the relations are $(join(RELATION_COLUMNS, ", "))"))
    end
    for name in keys(columns)
        name in RELATION_COLUMNS &&
            throw(ArgumentError("the column $name has the name of a relation; request it with `relations`"))
    end
    rows = Dict(node => i for (i, node) in pairs(nodes))
    relationcolumns =
        map(name -> _relation_rows(name, getfield(@__MODULE__, name), nodes, rows), Tuple(relations))
    return ColumnTree(merge(NamedTuple{Tuple(relations)}(relationcolumns), columns))
end

# The rows of the nodes related to each node by `f` among `rows`, or 0 for none.
function _relation_rows(name, f, nodes, rows)
    return map(nodes) do node
        related = f(node)
        isnothing(related) && return 0
        return get(rows, related) do
            throw(
                ErrorException(
                    "inconsistent merger tree at $(repr(node)): its $name is not among the nodes; if the nodes are " *
                    "those of nodes_in_tree, its method may have to be specialized, e.g., for a tree whose halos " *
                    "are connected by their friends-of-friends groups",
                ),
            )
        end
    end
end

@inline Base.getproperty(tree::ColumnTree, name::Symbol) =
    name === :columns ? getfield(tree, :columns) : getfield(getfield(tree, :columns), name)
Base.propertynames(tree::ColumnTree) = (:columns, keys(getfield(tree, :columns))...)

Base.length(tree::ColumnTree) = length(first(getfield(tree, :columns)))
Base.keys(tree::ColumnTree) = Base.OneTo(length(tree))
Base.firstindex(::ColumnTree) = 1
Base.lastindex(tree::ColumnTree) = length(tree)
Base.eltype(::Type{T}) where {T<:ColumnTree} = ColumnNode{T}
Base.iterate(tree::ColumnTree, i::Int=1) = i > length(tree) ? nothing : (ColumnNode(tree, i), i + 1)
Base.broadcastable(tree::ColumnTree) = Ref(tree)

function Base.getindex(tree::ColumnTree, i::Integer)
    checkbounds(Bool, keys(tree), i) || throw(BoundsError(tree, i))
    return ColumnNode(tree, Int(i))
end

function Base.show(io::IO, tree::ColumnTree)
    n = length(tree)
    print(io, "ColumnTree with ", n, n == 1 ? " node" : " nodes")
    return nothing
end

function Base.show(io::IO, ::MIME"text/plain", tree::ColumnTree)
    show(io, tree)
    print(io, "\n ")
    join(io, keys(getfield(tree, :columns)), " ")
    return nothing
end

"""
    struct ColumnNode{T<:ColumnTree} <: MergerTreeInterface.AbstractMergerTreeNode
        tree::T
        index::Int
    end

Node of the halo with index `index` in the [`ColumnTree`](@ref) `tree`, as returned by `tree[index]`.

The properties of the node are the entries of the columns of the tree, e.g., `node.mvir`, besides its fields
`tree` and `index`. Two nodes are equal if their trees are identical, i.e., hold the same column vectors, and
their indices are equal.

This type is not exported; it is accessible as `MergerTreeInterface.ColumnNode`.
"""
struct ColumnNode{T<:ColumnTree} <: AbstractMergerTreeNode
    tree::T
    index::Int
end

@inline function Base.getproperty(node::ColumnNode, name::Symbol)
    name === :tree && return getfield(node, :tree)
    name === :index && return getfield(node, :index)
    return getfield(getfield(getfield(node, :tree), :columns), name)[getfield(node, :index)]
end
Base.propertynames(node::ColumnNode) = (:tree, :index, keys(getfield(getfield(node, :tree), :columns))...)

# Equal nodes have equal indices, so the hash leaves out the tree, which would be hashed as a whole.
Base.hash(node::ColumnNode, h::UInt) = hash(getfield(node, :index), h ⊻ _COLUMN_NODE_SEED)
const _COLUMN_NODE_SEED = 0x9e3c1d7a52b04f68 % UInt

Base.show(io::IO, node::ColumnNode) = print(io, "ColumnNode ", getfield(node, :index))

get_tree(node::ColumnNode) = getfield(node, :tree)

# The relation column `R`, which the tree has to have; the check is resolved from the type of the columns.
@inline function _relation_column(node::ColumnNode, ::Val{R}) where {R}
    columns = getfield(getfield(node, :tree), :columns)
    hasfield(typeof(columns), R) || throw(ArgumentError("the merger tree has no column $R"))
    return getfield(columns, R)
end

# The node of the halo in the relation column `R`, or `nothing` for 0.
function _related(node::ColumnNode, relation::Val)
    i = _relation_column(node, relation)[getfield(node, :index)]
    return iszero(i) ? nothing : getfield(node, :tree)[i]
end

first_progenitor(node::ColumnNode) = _related(node, Val(:first_progenitor))
descendant(node::ColumnNode) = _related(node, Val(:descendant))
next_progenitor_sibling(node::ColumnNode) = _related(node, Val(:next_progenitor_sibling))
next_halo_in_fof(node::ColumnNode) = _related(node, Val(:next_halo_in_fof))
first_halo_in_fof(node::ColumnNode) =
    getfield(node, :tree)[_relation_column(node, Val(:first_halo_in_fof))[getfield(node, :index)]]
