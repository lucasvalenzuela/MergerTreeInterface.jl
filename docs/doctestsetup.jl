# Setup of the doctests, included by docs/make.jl and by the doctests in CI, so that both run with the same
# setup. The doctests use the nodes of the mock merger tree of the test suite, which implements the interface
# for a tree with 11 halos.
using Documenter: DocMeta
using MergerTreeInterface

const DOCTEST_SETUP = quote
    using MergerTreeInterface
    Base.include(@__MODULE__, joinpath(pkgdir(MergerTreeInterface), "test", "mocktree.jl"))
    using .MockTrees: mocknodes
    nodes = mocknodes()
end

DocMeta.setdocmeta!(MergerTreeInterface, :DocTestSetup, DOCTEST_SETUP; recursive=true)
