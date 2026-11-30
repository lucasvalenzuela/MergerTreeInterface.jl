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

# for trees with friends-of-friends (FoF) groups
MergerTreeInterface.first_halo_in_fof(node::MyNode) = ...       # node
MergerTreeInterface.next_halo_in_fof(node::MyNode) = ...        # node or nothing
```

Nodes are compared with `==`. If `===` does not identify the nodes of the same halo, the node type also
implements `==` and `hash`.

`MergerTreeInterface.test_interface` tests the implementation, e.g., in the test suite of the package:

```julia
using Test
MergerTreeInterface.test_interface(nodes)  # fof=false for trees without FoF groups
```

The traversal functions and iterators then work for its nodes:

```julia
for prog in first_progenitors(node)
    # the main progenitors of the halo, back in time
end
```
