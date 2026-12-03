module MergerTreeInterfaceTestExt

using MergerTreeInterface:
    MergerTreeInterface,
    AbstractMergerTreeNode,
    descendant,
    first_halo_in_fof,
    first_progenitor,
    first_progenitor_sibling,
    get_tree,
    nodes_in_tree,
    main_branch,
    next_halo_in_fof,
    next_progenitor_sibling,
    prev_halo_in_fof,
    prev_progenitor_sibling
using Test: @test, @testset

function MergerTreeInterface.test_interface(nodes; fof::Bool=true, maxsteps::Integer=10^6)
    isempty(nodes) && throw(ArgumentError("nodes must not be empty"))
    maxsteps > 0 || throw(ArgumentError("maxsteps must be positive"))
    N = typeof(first(nodes))
    return @testset "MergerTreeInterface" begin
        relations =
            fof ?
            (first_progenitor, descendant, next_progenitor_sibling, first_halo_in_fof, next_halo_in_fof) :
            (first_progenitor, descendant, next_progenitor_sibling)

        @testset "Types" begin
            @test N <: AbstractMergerTreeNode
            @test _failing(n -> typeof(n) == N, nodes) == N[]
            for f in (
                first_progenitor,
                descendant,
                next_progenitor_sibling,
                first_progenitor_sibling,
                prev_progenitor_sibling,
            )
                @test Base.infer_return_type(f, (N,)) <: Union{Nothing,N}
            end
            if fof
                @test Base.infer_return_type(first_halo_in_fof, (N,)) <: N
                @test Base.infer_return_type(next_halo_in_fof, (N,)) <: Union{Nothing,N}
                @test Base.infer_return_type(prev_halo_in_fof, (N,)) <: Union{Nothing,N}
            end
        end

        @testset "Equality" begin
            @test _failing(n -> n == n, nodes) == N[]
            # the related halos are other halos
            others =
                fof ? (first_progenitor, descendant, next_progenitor_sibling, next_halo_in_fof) : relations
            @test _failing(n -> all(f -> f(n) != n, others), nodes) == N[]
        end

        @testset "Trees" begin
            @test _failing(n -> all(f -> _same_tree(f(n), n), relations), nodes) == N[]
        end

        @testset "Progenitors" begin
            # the descendant of every progenitor is the halo
            @test _failing(nodes) do n
                progs = _chain(N, first_progenitor(n), next_progenitor_sibling, maxsteps)
                !isnothing(progs) && all(p -> descendant(p) == n, progs)
            end == N[]
            @test _failing(n -> !isnothing(_chain(N, n, first_progenitor, maxsteps)), nodes) == N[]
        end

        @testset "Descendants" begin
            sibling_chains = _chains(N, next_progenitor_sibling, maxsteps)
            # the progenitors of the descendant, or `nothing` if there is none or they are not a chain
            function progenitors_of_descendant(n)
                desc = descendant(n)
                first = isnothing(desc) ? nothing : first_progenitor(desc)
                return isnothing(first) ? nothing : sibling_chains(first)
            end

            # the halo is among the progenitors of its descendant, the first of which is its first sibling
            @test _failing(nodes) do n
                isnothing(descendant(n)) && return isnothing(first_progenitor_sibling(n))
                progs = progenitors_of_descendant(n)
                !isnothing(progs) &&
                    !isnothing(_position(progs, n)) &&
                    first_progenitor_sibling(n) == first(progs.nodes)
            end == N[]
            # the next progenitor sibling has the same descendant, and halos without one have no siblings
            @test _failing(nodes) do n
                sibling = next_progenitor_sibling(n)
                desc = descendant(n)
                isnothing(sibling) || (!isnothing(desc) && descendant(sibling) == desc)
            end == N[]
            @test _failing(n -> !isnothing(_chain(N, n, descendant, maxsteps)), nodes) == N[]
            # the previous sibling is the one before the halo among the progenitors of its descendant
            if _specialized(prev_progenitor_sibling, N)
                @test _failing(nodes) do n
                    isnothing(descendant(n)) && return isnothing(prev_progenitor_sibling(n))
                    progs = progenitors_of_descendant(n)
                    i = isnothing(progs) ? nothing : _position(progs, n)
                    isnothing(i) && return false
                    # a walk through the siblings from a wrong first sibling may not end
                    first_progenitor_sibling(n) == first(progs.nodes) || return false
                    prev_progenitor_sibling(n) == (i == 1 ? nothing : progs.nodes[i - 1])
                end == N[]
            end
        end

        if _specialized(main_branch, N)
            @testset "Main branch" begin
                # the first progenitors from the earliest on, the node, and the descendants, all of type N
                @test _failing(nodes) do n
                    progs = _chain(N, n, first_progenitor, maxsteps)
                    descs = _chain(N, descendant(n), descendant, maxsteps)
                    (isnothing(progs) || isnothing(descs)) && return false
                    branch = main_branch(n)
                    eltype(branch) == N && collect(branch) == [reverse!(progs); descs]
                end == N[]
            end
        end

        if _specialized(nodes_in_tree, N)
            @testset "Nodes in tree" begin
                # The nodes in the tree of the first tested node of each tree are collected into a set, with which the
                # nodes in the tree of the other tested nodes of that tree are compared in one pass, so that the tests
                # take little more than one pass over the nodes in the tree per tested node. nodes_in_tree is called
                # only for nodes with finitely many connected nodes.
                trees = @NamedTuple{connected::Set{N}, treenodes::Set{N}, list::Vector{N}}[]
                failing, failing_relations, failing_trees = N[], N[], N[]
                for n in nodes
                    i = findfirst(t -> n in t.treenodes, trees)
                    if isnothing(i)
                        connected = _connected_nodes(N, n, maxsteps)
                        isnothing(connected) && (push!(failing, n); continue)
                        treenodes = nodes_in_tree(n)
                        set = Set{N}(treenodes)
                        # each node in the tree once, of the type of the node, including the node and the nodes
                        # connected to it
                        eltype(treenodes) == N &&
                        length(set) == length(treenodes) &&
                        n in set &&
                        all(in(set), connected) || push!(failing, n)
                        # the related nodes of the nodes in the tree are in the tree
                        all(m -> all(f -> (r=f(m); isnothing(r) || r in set), relations), set) ||
                            push!(failing_relations, n)
                        push!(trees, (; connected, treenodes=set, list=collect(N, treenodes)))
                    else
                        tree = trees[i]
                        # the nodes connected to the node are in the tree, which they are if the node is connected
                        # to the first node of the tree
                        if !(n in tree.connected)
                            connected = _connected_nodes(N, n, maxsteps)
                            (isnothing(connected) || !all(in(tree.treenodes), connected)) &&
                                (push!(failing, n); continue)
                        end
                        # the nodes in the tree of the node are those of the tree, in the same order as for the first
                        # node or as many and all in it
                        treenodes = nodes_in_tree(n)
                        eltype(treenodes) == N &&
                        length(treenodes) == length(tree.treenodes) &&
                        (_same_order(treenodes, tree.list) || all(in(tree.treenodes), treenodes)) ||
                            push!(failing_trees, n)
                    end
                end
                @test failing == N[]
                @test failing_relations == N[]
                @test failing_trees == N[]
            end
        end

        if fof
            @testset "FoF groups" begin
                # the halos from the first halo of the group on, which all have that first halo
                groups = _chains(N, next_halo_in_fof, maxsteps) do head, group
                    first_halo_in_fof(head) == head && all(m -> first_halo_in_fof(m) == head, group)
                end
                @test _failing(nodes) do n
                    group = groups(first_halo_in_fof(n))
                    !isnothing(group) && !isnothing(_position(group, n))
                end == N[]
                # the previous halo in the group is the one before the halo
                if _specialized(prev_halo_in_fof, N)
                    @test _failing(nodes) do n
                        group = groups(first_halo_in_fof(n))
                        i = isnothing(group) ? nothing : _position(group, n)
                        !isnothing(i) && prev_halo_in_fof(n) == (i == 1 ? nothing : group.nodes[i - 1])
                    end == N[]
                end
            end
        end
    end
end

# Whether the collection `nodes` has the nodes of the vector `list` in the same order.
_same_order(nodes, list) = all(splat(==), zip(nodes, list))

# The nodes of `nodes` for which `f` is false.
_failing(f, nodes) = [n for n in nodes if !f(n)]

_same_tree(::Nothing, node) = true
# `===` first: `==` of trees can compare all their halos
function _same_tree(related, node)
    tree = get_tree(node)
    related_tree = get_tree(related)
    return related_tree === tree || related_tree == tree
end

# Whether `f` has a method for nodes of type `N` other than the default method of MergerTreeInterface; the
# default methods are tested with the tests of MergerTreeInterface.
_specialized(f, ::Type{N}) where {N} = parentmodule(which(f, Tuple{N})) !== MergerTreeInterface

# A function that returns the chain from a node on through `next` (see `_chain`) as a named tuple of its nodes
# and their positions, or `nothing` if the chain does not end or `check(start, nodes)` is false. Each chain is
# built once, since many nodes have the same progenitors of their descendant or the same FoF group.
function _chains(check, ::Type{N}, next, maxsteps) where {N}
    cache = Dict{N,Union{Nothing,@NamedTuple{nodes::Vector{N},positions::Dict{N,Int}}}}()
    return start -> get!(cache, start) do
        nodes = _chain(N, start, next, maxsteps)
        (isnothing(nodes) || !check(start, nodes)) && return nothing
        return (; nodes, positions=Dict(m => i for (i, m) in pairs(nodes)))
    end
end
_chains(::Type{N}, next, maxsteps) where {N} = _chains((_, _) -> true, N, next, maxsteps)

# The position of `node` in `chain`, or `nothing` if it is not in it. The search through the nodes finds nodes
# whose `hash` does not agree with `==`.
_position(chain, node) = get(() -> findfirst(==(node), chain.nodes), chain.positions, node)

# The set of the nodes connected to `node` through descendants and progenitors, i.e., its last descendant and all
# progenitors of that one, or `nothing` if a chain does not end within `maxsteps` steps or a node is reached
# twice.
function _connected_nodes(::Type{N}, node, maxsteps) where {N}
    descs = _chain(N, node, descendant, maxsteps)
    isnothing(descs) && return nothing
    visited = Set{N}()
    stack = [last(descs)]
    while !isempty(stack)
        treenode = pop!(stack)
        treenode in visited && return nothing
        push!(visited, treenode)
        _chain!(stack, first_progenitor(treenode), next_progenitor_sibling, maxsteps) || return nothing
    end
    return visited
end

# The nodes of type `N` from `start` on through `next` until it returns `nothing`, or `nothing` if they do not
# end within `maxsteps` steps.
function _chain(::Type{N}, start, next, maxsteps) where {N}
    nodes = N[]
    return _chain!(nodes, start, next, maxsteps) ? nodes : nothing
end

# Appends the nodes from `start` on through `next` to `nodes` and returns `true`, or returns `false` if they do not
# end within `maxsteps` steps.
function _chain!(nodes, start, next, maxsteps)
    steps = 0
    node = start
    while !isnothing(node)
        steps > maxsteps && return false
        push!(nodes, node)
        steps += 1
        node = next(node)
    end
    return true
end

end
