module MergerTreeInterfaceTestExt

using MergerTreeInterface:
    MergerTreeInterface,
    AbstractMergerTreeNode,
    descendant,
    first_halo_in_fof,
    first_progenitor,
    first_progenitor_sibling,
    get_tree,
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
            @test isconcretetype(N)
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
            # the halo is among the progenitors of its descendant, the first of which is its first sibling
            @test _failing(nodes) do n
                desc = descendant(n)
                isnothing(desc) && return isnothing(first_progenitor_sibling(n))
                progs = _chain(N, first_progenitor(desc), next_progenitor_sibling, maxsteps)
                !isnothing(progs) && any(==(n), progs) && first_progenitor_sibling(n) == first(progs)
            end == N[]
            # the next progenitor sibling has the same descendant, and halos without one have no siblings
            @test _failing(nodes) do n
                sibling = next_progenitor_sibling(n)
                desc = descendant(n)
                isnothing(sibling) || (!isnothing(desc) && descendant(sibling) == desc)
            end == N[]
            @test _failing(n -> !isnothing(_chain(N, n, descendant, maxsteps)), nodes) == N[]
            # the previous progenitor sibling is the one before the halo among the progenitors of its descendant
            @test _failing(nodes) do n
                desc = descendant(n)
                isnothing(desc) && return isnothing(prev_progenitor_sibling(n))
                progs = _chain(N, first_progenitor(desc), next_progenitor_sibling, maxsteps)
                isnothing(progs) && return false
                i = findfirst(==(n), progs)
                !isnothing(i) && prev_progenitor_sibling(n) == (i == 1 ? nothing : progs[i - 1])
            end == N[]
        end

        @testset "Main branch" begin
            @test eltype(Base.infer_return_type(main_branch, (N,))) == N
            # the first progenitors from the earliest on, the node, and the descendants
            @test _failing(nodes) do n
                progs = _chain(N, n, first_progenitor, maxsteps)
                descs = _chain(N, descendant(n), descendant, maxsteps)
                !isnothing(progs) &&
                    !isnothing(descs) &&
                    collect(main_branch(n)) == [reverse!(progs); descs]
            end == N[]
        end

        if fof
            @testset "FoF groups" begin
                @test _failing(nodes) do n
                    head = first_halo_in_fof(n)
                    first_halo_in_fof(head) == head || return false
                    group = _chain(N, head, next_halo_in_fof, maxsteps)
                    !isnothing(group) && any(==(n), group) && all(m -> first_halo_in_fof(m) == head, group)
                end == N[]
                # the previous halo in the group is the one before the halo
                @test _failing(nodes) do n
                    group = _chain(N, first_halo_in_fof(n), next_halo_in_fof, maxsteps)
                    isnothing(group) && return false
                    i = findfirst(==(n), group)
                    !isnothing(i) && prev_halo_in_fof(n) == (i == 1 ? nothing : group[i - 1])
                end == N[]
            end
        end
    end
end

# The nodes of `nodes` for which `f` is false.
_failing(f, nodes) = [n for n in nodes if !f(n)]

_same_tree(::Nothing, node) = true
# `===` first: `==` of trees can compare all their halos
function _same_tree(related, node)
    tree = get_tree(node)
    related_tree = get_tree(related)
    return related_tree === tree || related_tree == tree
end

# The nodes of type `N` from `start` on through `next` until it returns `nothing`, or `nothing` if they do not
# end within `maxsteps` steps.
function _chain(::Type{N}, start, next, maxsteps) where {N}
    nodes = N[]
    node = start
    while !isnothing(node)
        length(nodes) >= maxsteps && return nothing
        push!(nodes, node)
        node = next(node)
    end
    return nodes
end

end
