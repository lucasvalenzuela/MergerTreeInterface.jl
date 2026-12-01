using MergerTreeInterface
using MergerTreeInterface: AbstractMergerTreeNode
using Test
using Aqua
using ExplicitImports
using JET

include("mocktree.jl")
using .MockTrees: MockNode, mocknodes

# test set that collects the results of nested test sets without reporting failures
struct CollectingTestSet <: Test.AbstractTestSet
    description::String
    results::Vector{Any}
end
CollectingTestSet(description; kwargs...) = CollectingTestSet(description, [])
Test.record(ts::CollectingTestSet, result) = (push!(ts.results, result); result)
function Test.finish(ts::CollectingTestSet)
    Test.get_testset_depth() > 0 &&
        Test.get_testset() isa CollectingTestSet &&
        Test.record(Test.get_testset(), ts)
    return ts
end
# paths of the test sets below `ts`, such as "MergerTreeInterface/Types", that directly hold failed or
# erroring tests
function failing_testsets(ts::CollectingTestSet, path=String[])
    names = String[]
    for r in ts.results
        r isa CollectingTestSet && append!(names, failing_testsets(r, [path; r.description]))
        r isa Union{Test.Fail,Test.Error} && push!(names, join(path, "/"))
    end
    return unique!(names)
end

@testset "MergerTreeInterface.jl" begin
    @testset "Code quality" begin
        ext = Base.get_extension(MergerTreeInterface, :MergerTreeInterfaceTestExt)
        Aqua.test_all(MergerTreeInterface)
        @test check_no_stale_explicit_imports(MergerTreeInterface) === nothing
        @test check_no_self_qualified_accesses(MergerTreeInterface) === nothing
        @test check_no_stale_explicit_imports(ext) === nothing
        @test check_no_self_qualified_accesses(ext) === nothing
        if JET.JET_AVAILABLE
            JET.test_package(MergerTreeInterface; target_modules=(MergerTreeInterface,))
            # the package analysis does not include the extensions
            JET.test_package(ext; target_modules=(ext,))
        end
    end

    nodes = mocknodes()

    @testset "Required functions" begin
        @test MockNode <: AbstractMergerTreeNode
        @test first_progenitor(nodes[2]) == nodes[5]
        @test descendant(nodes[5]) == nodes[2]
        @test next_progenitor_sibling(nodes[2]) == nodes[3]
        @test get_tree(nodes[5]) === get_tree(nodes[1])
        @test first_halo_in_fof(nodes[3]) == nodes[2]
        @test next_halo_in_fof(nodes[2]) == nodes[3]
        @test (n -> n.index).(nodes[3]) == 3
    end

    @testset "Sibling functions" begin
        @test isnothing(first_progenitor_sibling(nodes[1]))
        @test first_progenitor_sibling(nodes[2]) == nodes[2]
        @test first_progenitor_sibling(nodes[4]) == nodes[2]
        @test isnothing(prev_progenitor_sibling(nodes[1]))
        @test isnothing(prev_progenitor_sibling(nodes[2]))
        @test prev_progenitor_sibling(nodes[4]) == nodes[3]
        @test isnothing(prev_halo_in_fof(nodes[2]))
        @test prev_halo_in_fof(nodes[3]) == nodes[2]
        @test prev_halo_in_fof(nodes[7]) == nodes[6]
    end

    @testset "Iterators" begin
        indices(itr) = [node.index for node in itr]
        @test indices(first_progenitors(nodes[1])) == [2, 5, 10, 11]
        @test indices(first_progenitors(nodes[11])) == []
        @test indices(first_progenitors_and_self(nodes[1])) == [1, 2, 5, 10, 11]
        @test indices(descendants(nodes[11])) == [10, 5, 2, 1]
        @test indices(descendants(nodes[1])) == []
        @test indices(descendants_and_self(nodes[11])) == [11, 10, 5, 2, 1]
        @test indices(direct_progenitors(nodes[2])) == [5, 6, 7]
        @test indices(direct_progenitors(nodes[4])) == []
        @test indices(progenitor_siblings(nodes[2])) == [3, 4]
        @test indices(progenitor_siblings(nodes[1])) == []
        @test indices(halos_in_fof(nodes[6])) == [5, 6, 7]
        @test indices(halos_in_fof(nodes[1])) == [1]
        # depth first from the root, the first progenitor of each halo before its siblings
        @test indices(nodes_in_tree(nodes[6])) == [1, 2, 5, 10, 11, 6, 7, 3, 8, 9, 4]
        @test all(n -> nodes_in_tree(n) == nodes_in_tree(nodes[1]), nodes)
        @test Base.infer_return_type(nodes_in_tree, (MockNode,)) == Vector{MockNode}

        @test collect(main_branch(nodes[10])) == nodes[[11, 10, 5, 2, 1]]
        @test collect(main_branch(nodes[6])) == nodes[[6, 2, 1]]
        @test collect(main_branch(nodes[1])) == nodes[[11, 10, 5, 2, 1]]
        @test collect(main_branch(nodes[4])) == nodes[[4, 1]]
        @test eltype(Base.infer_return_type(main_branch, (MockNode,))) == MockNode

        for (f, name) in [
            (first_progenitors, "first_progenitors"),
            (first_progenitors_and_self, "first_progenitors_and_self"),
            (descendants, "descendants"),
            (descendants_and_self, "descendants_and_self"),
            (direct_progenitors, "direct_progenitors"),
            (progenitor_siblings, "progenitor_siblings"),
            (halos_in_fof, "halos_in_fof"),
        ]
            @test sprint(show, f(nodes[3])) == "$name(MockNode 3)"
            I = Base.infer_return_type(f, (MockNode,))
            @test isconcretetype(I)
            @test eltype(I) == MockNode
            @test Base.infer_return_type(iterate, (I,)) <: Union{Nothing,Tuple{MockNode,MockNode}}
            @test Base.infer_return_type(iterate, (I, MockNode)) == Union{Nothing,Tuple{MockNode,MockNode}}
        end

        # the iteration does not allocate, also for a node type that holds references; coverage adds
        # allocations
        if Base.JLOptions().code_coverage == 0
            count_nodes(itr) = sum(_ -> 1, itr; init=0)
            for f in (
                first_progenitors,
                first_progenitors_and_self,
                descendants,
                descendants_and_self,
                direct_progenitors,
                progenitor_siblings,
                halos_in_fof,
            )
                count_nodes(f(nodes[1]))
                @test all(n -> (@allocated count_nodes(f(n))) == 0, nodes)
            end
        end
    end

    @testset "Inconsistent trees" begin
        cases = [
            (first_progenitor_sibling, :no_first_progenitor, "the descendant of the halo has no progenitors"),
            (prev_progenitor_sibling, :no_siblings, "the halo is not a progenitor of its descendant"),
            (prev_halo_in_fof, :fof_break, "the halo is not in the FoF group of its first halo in FoF"),
        ]
        @testset "$(nameof(f))" for (f, defect, msg) in cases
            @test_throws "inconsistent merger tree at MockNode 3: $msg" f(mocknodes(; defect)[3])
        end
    end

    @testset "test_interface" begin
        @test MergerTreeInterface.test_interface(nodes) isa Test.DefaultTestSet
        @test_throws "nodes must not be empty" MergerTreeInterface.test_interface(MockNode[])
        @test_throws "maxsteps must be positive" MergerTreeInterface.test_interface(nodes; maxsteps=0)
        MergerTreeInterface.test_interface(nodes[[1, 3, 11]])
        MergerTreeInterface.test_interface(nodes; fof=false)

        # the defects of the mock implementation make the respective parts of the tests fail
        for (defect, failing) in [
            (:no_first_progenitor, ["MergerTreeInterface/Descendants", "MergerTreeInterface/Nodes in tree"]),
            (:no_siblings, ["MergerTreeInterface/Descendants", "MergerTreeInterface/Nodes in tree"]),
            (
                :sibling_cycle,
                [
                    "MergerTreeInterface/Equality",
                    "MergerTreeInterface/Nodes in tree",
                    "MergerTreeInterface/Progenitors",
                    "MergerTreeInterface/Descendants",
                ],
            ),
            (
                :other_tree,
                [
                    "MergerTreeInterface/Trees",
                    "MergerTreeInterface/Nodes in tree",
                    "MergerTreeInterface/Progenitors",
                    "MergerTreeInterface/Descendants",
                ],
            ),
            (:fof_self, ["MergerTreeInterface/FoF groups"]),
            (
                :always_equal,
                [
                    "MergerTreeInterface/Equality",
                    "MergerTreeInterface/Descendants",
                    "MergerTreeInterface/FoF groups",
                ],
            ),
            (
                :descendant_cycle,
                [
                    "MergerTreeInterface/Progenitors",
                    "MergerTreeInterface/Nodes in tree",
                    "MergerTreeInterface/Descendants",
                    "MergerTreeInterface/Main branch",
                ],
            ),
            (:short_branch, ["MergerTreeInterface/Main branch"]),
            (:tree_branch, ["MergerTreeInterface/Nodes in tree"]),
            (:root_sibling, ["MergerTreeInterface/Descendants"]),
            (:no_prev, ["MergerTreeInterface/Descendants", "MergerTreeInterface/FoF groups"]),
            (:fof_cycle, ["MergerTreeInterface/Equality", "MergerTreeInterface/FoF groups"]),
            (:fof_break, ["MergerTreeInterface/FoF groups"]),
        ]
            ts = @testset CollectingTestSet "collect" begin
                MergerTreeInterface.test_interface(mocknodes(; defect); maxsteps=100)
            end
            @test sort(failing_testsets(ts)) == sort(failing)
        end

        # the main branch of halo 1, 1 -> 2 -> 5 -> 10 -> 11, takes 4 steps
        for (maxsteps, failing) in
            [(4, []), (3, ["MergerTreeInterface/Progenitors", "MergerTreeInterface/Main branch"])]
            ts = @testset CollectingTestSet "collect" begin
                MergerTreeInterface.test_interface(nodes[[1]]; maxsteps)
            end
            @test sort(failing_testsets(ts)) == sort(failing)
        end

        # the derived functions are tested only if they are specialized, as the mock does for some of them
        ext = Base.get_extension(MergerTreeInterface, :MergerTreeInterfaceTestExt)
        @test ext._specialized(prev_progenitor_sibling, MockNode)
        @test ext._specialized(main_branch, MockNode)
        @test ext._specialized(nodes_in_tree, MockNode)
        @test !ext._specialized(first_progenitor_sibling, MockNode)

        # without FoF groups, the FoF defects are not tested
        ts = @testset CollectingTestSet "collect" begin
            MergerTreeInterface.test_interface(mocknodes(; defect=:fof_cycle); fof=false, maxsteps=100)
        end
        @test isempty(failing_testsets(ts))

        # the hint on loading Test is only shown without Test
        hint = "test_interface is defined when Test is loaded"
        err = try
            MergerTreeInterface.test_interface(1, 2)
        catch e
            e
        end
        @test err isa MethodError
        @test !contains(sprint(showerror, err), hint)
        code = "using MergerTreeInterface; MergerTreeInterface.test_interface(1)"
        out = IOBuffer()
        cmd = `$(Base.julia_cmd()) --startup-file=no --project=$(Base.active_project()) -e $code`
        @test !success(pipeline(cmd; stdout=devnull, stderr=out))
        @test contains(String(take!(out)), hint)
    end
end
