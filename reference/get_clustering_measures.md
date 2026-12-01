# get clustering measures

get clustering measures

## Usage

``` r
get_clustering_measures(g, pred = "none", cluster = ".louvain")
```

## Arguments

- g:

  igraph object with clustering

- pred:

  pred to stratify on. If "none" returns clustering for all nodes

- cluster:

  clustering measure

## Value

table of clustering

## See also

[`plot_clustering_confusion()`](https://jonotuke.github.io/spIBDerverse/reference/plot_clustering_confusion.md)
for a heatmap of the categorical-predictor table.

## Examples

``` r
get_clustering_measures(example_network)
#> # A tibble: 40 × 12
#>    genetic_sex site    lat  long Louvain `Weighted Louvain` Leiden
#>    <chr>       <chr> <dbl> <dbl> <chr>   <chr>              <chr> 
#>  1 F           A     -34.9  139. L1      Lw1                Lei1  
#>  2 M           A     -34.9  139. L1      Lw2                Lei1  
#>  3 M           A     -34.9  139. L2      Lw2                Lei2  
#>  4 F           B     -34.9  139. L3      Lw1                Lei3  
#>  5 F           A     -34.9  139. L4      Lw3                Lei3  
#>  6 F           C     -34.8  139. L2      Lw4                Lei2  
#>  7 M           C     -34.8  139. L2      Lw4                Lei2  
#>  8 M           A     -34.9  139. L1      Lw1                Lei1  
#>  9 M           C     -34.8  139. L2      Lw5                Lei2  
#> 10 M           B     -34.9  139. L1      Lw5                Lei1  
#> # ℹ 30 more rows
#> # ℹ 5 more variables: `Weighted Leiden` <chr>, `Leading eigenvalue` <chr>,
#> #   `Weighted leading eigenvalue` <chr>, `Label propagation` <chr>,
#> #   `Weighted label propagation` <chr>
```
