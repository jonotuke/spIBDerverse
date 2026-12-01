# get_connected_graph

get_connected_graph

## Usage

``` r
get_connected_graph(g)
```

## Arguments

- g:

  igraph object

## Value

igraph object

## Examples

``` r
g <- igraph::sample_gnp(10, 0.5)
get_connected_graph(g)
#> IGRAPH 8615e0c U--- 10 26 -- Erdos-Renyi (gnp) graph
#> + attr: name (g/c), type (g/c), loops (g/l), p (g/n)
#> + edges from 8615e0c:
#>  [1] 1-- 3 2-- 3 1-- 4 2-- 4 2-- 5 4-- 5 3-- 6 4-- 6 1-- 7 5-- 7 6-- 7 3-- 8
#> [13] 5-- 8 1-- 9 2-- 9 4-- 9 5-- 9 7-- 9 8-- 9 2--10 3--10 4--10 5--10 6--10
#> [25] 7--10 9--10
```
