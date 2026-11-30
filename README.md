# MergerTreeInterface

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://lucasvalenzuela.github.io/MergerTreeInterface.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://lucasvalenzuela.github.io/MergerTreeInterface.jl/dev/)
[![Build Status](https://github.com/lucasvalenzuela/MergerTreeInterface.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/lucasvalenzuela/MergerTreeInterface.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/lucasvalenzuela/MergerTreeInterface.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/lucasvalenzuela/MergerTreeInterface.jl)
[![Aqua](https://raw.githubusercontent.com/JuliaTesting/Aqua.jl/master/badge.svg)](https://github.com/JuliaTesting/Aqua.jl)

Defines the interface for traversing merger trees of cosmological simulations: packages that read merger trees
implement a few functions for their nodes, and MergerTreeInterface provides the traversal functions and iterators
for all of them.

## Installation

This package is available through the public registry
[CosmoAnalysisRegistry](https://github.com/lucasvalenzuela/CosmoAnalysisRegistry). Add the registry
once per Julia installation, together with the General registry, which provides the dependencies:
```julia
using Pkg
Pkg.Registry.add("General")
Pkg.Registry.add(url="https://github.com/lucasvalenzuela/CosmoAnalysisRegistry")
```

The package requires Julia 1.12 or newer and can then be installed with:
```julia
Pkg.add("MergerTreeInterface")
```

## Usage

A package that reads merger trees defines a node type and implements the required functions:

```julia
using MergerTreeInterface
using MergerTreeInterface: AbstractMergerTreeNode

struct MyNode <: AbstractMergerTreeNode
    # e.g., a reference to the tree and the index of the halo in it
end

MergerTreeInterface.first_progenitor(node::MyNode) = ...        # node or nothing
MergerTreeInterface.descendant(node::MyNode) = ...              # node or nothing
MergerTreeInterface.next_progenitor_sibling(node::MyNode) = ... # node or nothing
MergerTreeInterface.get_tree(node::MyNode) = ...
```

The traversal functions and iterators then work for its nodes:

```julia
for prog in first_progenitors(node)
    # the main progenitors of the halo, back in time
end
```
