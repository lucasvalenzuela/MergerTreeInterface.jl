"""
Minimal implementation of the merger tree interface for the tests and the doctests.

`mocknodes()` returns the nodes of a tree with 11 halos: halo 1 has the progenitors 2, 3, and 4, halo 2 the
progenitors 5, 6, and 7, halo 3 the progenitors 8 and 9, halo 5 the progenitor 10, and halo 10 the progenitor
11. The FoF groups are (1), (2, 3), (4), (5, 6, 7), (8, 9), (10), and (11), each starting with its first halo.

The keyword argument `defect` of `mocknodes` breaks one part of the implementation, for the tests of
`test_interface`:
- `:no_first_progenitor`: `first_progenitor` returns `nothing`.
- `:no_siblings`: `next_progenitor_sibling` returns `nothing`.
- `:sibling_cycle`: the next progenitor sibling of the last progenitor of a halo is its first progenitor.
- `:other_tree`: the descendants of halos 5 and higher belong to another tree.
- `:always_equal`: `==` is `true` for all nodes.
- `:descendant_cycle`: the descendant of halo 1 is halo 11, whose first progenitor is halo 1.
- `:root_sibling`: the next progenitor sibling of halo 1, which has no descendant, is halo 4.
- `:no_prev`: `prev_progenitor_sibling` and `prev_halo_in_fof` return `nothing`.
- `:short_branch`: `main_branch` returns only the node.
- `:tree_branch`: `nodes_in_tree` returns the main branch of the halo.
- `:fof_self`: `first_halo_in_fof` returns the node itself.
- `:fof_cycle`: the next halo in the FoF group of the last halo of a group is the first halo of the group.
- `:fof_break`: `next_halo_in_fof` returns `nothing`.
"""
module MockTrees

using MergerTreeInterface: MergerTreeInterface, AbstractMergerTreeNode, main_branch

export MockNode, mocknodes

struct MockTree
    descendant::Vector{Int}  # 0 for none
    progenitors::Vector{Vector{Int}}
    first_in_fof::Vector{Int}
    next_in_fof::Vector{Int}  # 0 for none
    defect::Symbol
end

struct MockNode <: AbstractMergerTreeNode
    tree::MockTree
    index::Int
end

Base.show(io::IO, node::MockNode) = print(io, "MockNode ", node.index)

Base.:(==)(a::MockNode, b::MockNode) = a.tree.defect === :always_equal || a === b
# Equal nodes have equal hashes, also with the defect `:always_equal`, so that sets of nodes do not depend on the
# addresses of the trees.
Base.hash(node::MockNode, h::UInt) =
    node.tree.defect === :always_equal ? hash(MockNode, h) : hash(node.index, hash(objectid(node.tree), h))

_node(node::MockNode, index) = index == 0 ? nothing : MockNode(node.tree, index)

function MergerTreeInterface.first_progenitor(node::MockNode)
    progs = node.tree.progenitors[node.index]
    node.tree.defect === :descendant_cycle && node.index == 11 && return _node(node, 1)
    return _node(node, isempty(progs) || node.tree.defect === :no_first_progenitor ? 0 : progs[1])
end

function MergerTreeInterface.descendant(node::MockNode)
    desc = node.tree.descendant[node.index]
    node.tree.defect === :descendant_cycle && node.index == 1 && return _node(node, 11)
    if node.tree.defect === :other_tree && node.index >= 5 && desc != 0
        tree = node.tree
        return MockNode(
            MockTree(tree.descendant, tree.progenitors, tree.first_in_fof, tree.next_in_fof, :none),
            desc,
        )
    end
    return _node(node, desc)
end

function MergerTreeInterface.next_progenitor_sibling(node::MockNode)
    desc = node.tree.descendant[node.index]
    node.tree.defect === :root_sibling && node.index == 1 && return _node(node, 4)
    (desc == 0 || node.tree.defect === :no_siblings) && return nothing
    siblings = node.tree.progenitors[desc]
    k = findfirst(==(node.index), siblings)
    k < length(siblings) && return _node(node, siblings[k + 1])
    return node.tree.defect === :sibling_cycle ? _node(node, siblings[1]) : nothing
end

MergerTreeInterface.get_tree(node::MockNode) = node.tree

function MergerTreeInterface.prev_progenitor_sibling(node::MockNode)
    node.tree.defect === :no_prev && return nothing
    return invoke(MergerTreeInterface.prev_progenitor_sibling, Tuple{AbstractMergerTreeNode}, node)
end

function MergerTreeInterface.first_halo_in_fof(node::MockNode)
    node.tree.defect === :fof_self && return node
    return MockNode(node.tree, node.tree.first_in_fof[node.index])
end

function MergerTreeInterface.next_halo_in_fof(node::MockNode)
    node.tree.defect === :fof_break && return nothing
    next = node.tree.next_in_fof[node.index]
    node.tree.defect === :fof_cycle && next == 0 && return _node(node, node.tree.first_in_fof[node.index])
    return _node(node, next)
end

function MergerTreeInterface.prev_halo_in_fof(node::MockNode)
    node.tree.defect === :no_prev && return nothing
    return invoke(MergerTreeInterface.prev_halo_in_fof, Tuple{AbstractMergerTreeNode}, node)
end

function MergerTreeInterface.main_branch(node::MockNode)
    node.tree.defect === :short_branch && return [node]
    return invoke(MergerTreeInterface.main_branch, Tuple{AbstractMergerTreeNode}, node)
end

function MergerTreeInterface.nodes_in_tree(node::MockNode)
    node.tree.defect === :tree_branch && return main_branch(node)
    return invoke(MergerTreeInterface.nodes_in_tree, Tuple{AbstractMergerTreeNode}, node)
end

function mocknodes(; defect::Symbol=:none)
    tree = MockTree(
        [0, 1, 1, 1, 2, 2, 2, 3, 3, 5, 10],
        [[2, 3, 4], [5, 6, 7], [8, 9], Int[], [10], Int[], Int[], Int[], Int[], [11], Int[]],
        [1, 2, 2, 4, 5, 5, 5, 8, 8, 10, 11],
        [0, 3, 0, 0, 6, 7, 0, 9, 0, 0, 0],
        defect,
    )
    return [MockNode(tree, i) for i in eachindex(tree.descendant)]
end

end
