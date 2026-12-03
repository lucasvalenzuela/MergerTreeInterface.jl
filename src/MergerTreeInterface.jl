module MergerTreeInterface

include("nodes.jl")
include("relations.jl")
include("iterators.jl")
include("columntree.jl")
include("testinterface.jl")

function __init__()
    Base.Experimental.register_error_hint(MethodError) do io, exc, _, _
        exc.f === test_interface &&
            isnothing(Base.get_extension(MergerTreeInterface, :MergerTreeInterfaceTestExt)) &&
            print(io, "\ntest_interface is defined when Test is loaded, e.g., with `using Test`.")
    end
end

export first_progenitor,
    descendant,
    next_progenitor_sibling,
    get_tree,
    first_halo_in_fof,
    next_halo_in_fof,
    first_progenitor_sibling,
    prev_progenitor_sibling,
    prev_halo_in_fof,
    first_progenitors,
    first_progenitors_and_self,
    descendants,
    descendants_and_self,
    direct_progenitors,
    progenitor_siblings,
    halos_in_fof,
    nodes_in_tree,
    main_branch,
    read_tree,
    ColumnTree

public AbstractMergerTreeNode, ColumnNode, RELATION_COLUMNS, test_interface

end
