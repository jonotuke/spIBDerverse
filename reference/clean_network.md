# Clean network

Removes all nodes with NAs for a given attribute so can fit ERGM models

## Usage

``` r
clean_network(g, col)
```

## Arguments

- g:

  IBD igraph obj

- col:

  node attribute

## Value

cleaned IBD igraph obj

## Examples

``` r
clean_network(example_network_3, "site")
#> IGRAPH c82d930 UN-- 37 85 -- 
#> + attr: genetic_sex (v/c), site (v/c), name (v/c), .degree (v/n),
#> | .closeness (v/n), .betweenness (v/n), .eigencentrality (v/n),
#> | .louvain (v/c), .louvain_weighted (v/c), .leiden (v/c),
#> | .leiden_weighted (v/c), .eigen (v/c), .eigen_weighted (v/c),
#> | .label_prop (v/c), .label_prop_weighted (v/c), lat (v/n), long (v/n),
#> | .crawl (v/c), wij (e/n), edge_type (e/c)
#> + edges from c82d930 (vertex names):
#>  [1] 1--8  1--23 1--34 2--14 2--30 2--32 2--38 3--14 3--25 3--29 3--40 4--15
#> [13] 4--30 4--31 4--34 4--40 5--16 5--33 6--7  6--25 6--26 6--27 7--9  7--25
#> [25] 7--26 8--14 8--22 8--23 8--32 8--40 9--25 9--27
#> + ... omitted several edges
```
