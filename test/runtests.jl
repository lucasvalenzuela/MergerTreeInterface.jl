using MergerTreeInterface
using Test
using Aqua
using ExplicitImports
using JET

@testset "MergerTreeInterface.jl" begin
    @testset "Code quality" begin
        Aqua.test_all(MergerTreeInterface)
        @test check_no_stale_explicit_imports(MergerTreeInterface) === nothing
        @test check_no_self_qualified_accesses(MergerTreeInterface) === nothing
        if JET.JET_AVAILABLE
            JET.test_package(MergerTreeInterface; target_modules=(MergerTreeInterface,))
        end
    end

    # Write your tests here.
end
