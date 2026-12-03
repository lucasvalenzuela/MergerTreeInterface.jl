using MergerTreeInterface
using MergerTreeInterface: AbstractMergerTreeNode
using Test
using Aqua
using ExplicitImports
using JET
using OffsetArrays: OffsetVector
using MergerTreeInterface: ColumnNode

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
        # read_tree has methods only in the packages that read merger trees
        @test isempty(methods(read_tree))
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

    @testset "ColumnTree" begin
        position(n) = isnothing(n) ? 0 : n.index
        relation(f) = [position(f(n)) for n in nodes]
        tree = ColumnTree(;
            first_progenitor=relation(first_progenitor),
            descendant=Int32.(relation(descendant)),
            next_progenitor_sibling=relation(next_progenitor_sibling),
            first_halo_in_fof=relation(first_halo_in_fof),
            next_halo_in_fof=relation(next_halo_in_fof),
            mvir=[10.0 * n.index for n in nodes],
        )
        N = ColumnNode{typeof(tree)}
        cnodes = collect(tree)
        @test cnodes isa Vector{N}
        @test length(tree) == 11 && keys(tree) == 1:11 && (firstindex(tree), lastindex(tree)) == (1, 11)
        @test [n.index for n in cnodes] == 1:11
        MergerTreeInterface.test_interface(cnodes)

        # the relations are those of the tree of the columns
        for f in (
            first_progenitor,
            descendant,
            next_progenitor_sibling,
            first_halo_in_fof,
            next_halo_in_fof,
            first_progenitor_sibling,
            prev_progenitor_sibling,
            prev_halo_in_fof,
        )
            @test [position(f(n)) for n in cnodes] == [position(f(n)) for n in nodes]
        end
        @test [n.index for n in nodes_in_tree(cnodes[6])] == [n.index for n in nodes_in_tree(nodes[6])]
        @test [h.mvir for h in first_progenitors_and_self(tree[1])] == [10.0, 20.0, 50.0, 100.0, 110.0]

        # the properties of the tree are its columns, and those of a node its entries of the columns
        @test tree.mvir === tree.columns.mvir
        @test cnodes[3].mvir == 30.0 && cnodes[3].descendant === Int32(1)
        @test cnodes[3].tree === tree && cnodes[3].index == 3
        @test propertynames(tree) == (:columns, keys(tree.columns)...)
        @test propertynames(cnodes[3]) == (:tree, :index, keys(tree.columns)...)
        @test Base.infer_return_type(n -> n.mvir, (N,)) === Float64
        @test Base.infer_return_type(n -> n.descendant, (N,)) === Int32
        @test Base.infer_return_type(t -> t.mvir, (typeof(tree),)) === Vector{Float64}
        @test_throws FieldError cnodes[3].rvir
        @test_throws FieldError cnodes[3].columns

        @test_throws BoundsError tree[0]
        @test_throws BoundsError tree[12]
        @test sprint(show, tree) == "ColumnTree with 11 nodes"
        @test repr(MIME("text/plain"), tree) ==
              "ColumnTree with 11 nodes\n first_progenitor descendant next_progenitor_sibling first_halo_in_fof " *
              "next_halo_in_fof mvir"
        @test repr(MIME("text/plain"), ColumnTree(; mvir=[1.0])) == "ColumnTree with 1 node\n mvir"
        @test sprint(show, cnodes[3]) == "ColumnNode 3"
        @test Base.broadcastable(tree)[] === tree

        # nodes are equal if their trees hold the same column vectors
        @test ColumnTree(tree.columns)[3] == cnodes[3]
        @test hash(ColumnTree(tree.columns)[3]) == hash(cnodes[3])
        @test ColumnTree(map(copy, tree.columns))[3] != cnodes[3]

        # a tree with only some relations is traversed through these
        part = ColumnTree(; descendant=tree.descendant, mvir=tree.mvir)
        @test [h.mvir for h in descendants_and_self(part[11])] == [110.0, 100.0, 50.0, 20.0, 10.0]
        @test Base.infer_return_type(descendant, (eltype(part),)) == Union{Nothing,eltype(part)}
        for f in (first_progenitor, next_progenitor_sibling, first_halo_in_fof, next_halo_in_fof)
            @test_throws "the merger tree has no column $(nameof(f))" f(part[1])
        end
        @test_throws "the merger tree has no column first_progenitor" collect(first_progenitors(part[1]))
        # relations outside of the tree
        @test_throws BoundsError descendant(ColumnTree(; descendant=[0, 3])[2])
        @test_throws BoundsError first_halo_in_fof(ColumnTree(; first_halo_in_fof=[0])[1])

        # a tree of nodes, with the relation columns built from the relations of the nodes
        fromnodes = ColumnTree(nodes, (; mvir=tree.mvir); relations=MergerTreeInterface.RELATION_COLUMNS)
        @test fromnodes.columns == tree.columns
        MergerTreeInterface.test_interface(collect(fromnodes))
        @test keys(ColumnTree(nodes).columns) == (:first_progenitor, :descendant, :next_progenitor_sibling)
        # the rows are those of the nodes in their order
        order = [11, 1, 5, 2, 10, 3, 4, 6, 7, 8, 9]
        reordered = ColumnTree(nodes[order], (; number=order))
        @test [n.number for n in first_progenitors_and_self(reordered[2])] == [1, 2, 5, 10, 11]
        @test_throws "mvir is not a relation; the relations are first_progenitor, descendant, " *
                     "next_progenitor_sibling, first_halo_in_fof, next_halo_in_fof" ColumnTree(
            nodes;
            relations=(:mvir,),
        )
        @test_throws "the column descendant has the name of a relation; request it with `relations`" ColumnTree(
            nodes,
            (; descendant=zeros(Int, 11)),
        )
        @test_throws "inconsistent merger tree at MockNode 2: its first_progenitor is not among the nodes; if the " *
                     "nodes are those of nodes_in_tree" ColumnTree(nodes[1:3])
        @test_throws ArgumentError ColumnTree(OffsetVector(nodes, -1))

        # invalid columns
        @test_throws "a ColumnTree needs at least one column" ColumnTree()
        for name in (:columns, :tree, :index)
            @test_throws "a column cannot be named $name" ColumnTree(; mvir=[1.0], (name => [1],)...)
        end
        @test_throws "column mvir is not a vector: Float64" ColumnTree(; mvir=1.0)
        @test_throws "column rvir has length 2, but column mvir has length 1" ColumnTree(;
            mvir=[1.0],
            rvir=[1.0, 2.0],
        )
        @test_throws ArgumentError ColumnTree(; mvir=OffsetVector([1.0, 2.0], -1))
        @test_throws "relation column descendant has to have integer elements, not Float64" ColumnTree(;
            descendant=[0.0],
        )
        # columns can be any one-based vectors
        vtree = ColumnTree(; descendant=view([9, 0, 1], 2:3), mvir=1:2)
        @test descendant(vtree[2]) == vtree[1] && vtree[2].mvir == 2

        # the traversal does not allocate; coverage adds allocations
        if Base.JLOptions().code_coverage == 0
            count_nodes(itr) = sum(_ -> 1, itr; init=0)
            sum_mvir(itr) = sum(h -> h.mvir, itr; init=0.0)
            count_nodes(first_progenitors_and_self(tree[1]))
            sum_mvir(first_progenitors_and_self(tree[1]))
            @test (@allocated count_nodes(first_progenitors_and_self(tree[1]))) == 0
            @test (@allocated sum_mvir(first_progenitors_and_self(tree[1]))) == 0
            @test (@allocated count_nodes(halos_in_fof(tree[6]))) == 0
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
                    "MergerTreeInterface/Nodes in tree",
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
