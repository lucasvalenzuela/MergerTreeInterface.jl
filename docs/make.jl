using MergerTreeInterface
using Documenter
using DocumenterInterLinks

include("doctestsetup.jl")

links = InterLinks("Julia" => "https://docs.julialang.org/en/v1/")

makedocs(;
    modules=[MergerTreeInterface],
    plugins=[links],
    authors="Lucas Valenzuela",
    sitename="MergerTreeInterface.jl",
    format=Documenter.HTML(;
        canonical="https://lucasvalenzuela.github.io/MergerTreeInterface.jl",
        edit_link="main",
        assets=String[],
    ),
    pages=["Home" => "index.md"],
)

deploydocs(; repo="github.com/lucasvalenzuela/MergerTreeInterface.jl", devbranch="main")
