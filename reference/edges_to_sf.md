# edges to sf

edges to sf

## Usage

``` r
edges_to_sf(graph, lat = "lat", lon = "long")
```

## Arguments

- graph:

  igraph obj

- lat:

  lat attribute

- lon:

  long attribute

## Value

sf edge object

## Examples

``` r
edges_to_sf(example_network)
#> Simple feature collection with 102 features and 4 fields
#> Geometry type: LINESTRING
#> Dimension:     XY
#> Bounding box:  xmin: 138.5885 ymin: -34.92731 xmax: 138.6235 ymax: -34.80475
#> CRS:           NA
#> First 10 features:
#>    from to       wij edge_type                       geometry
#> 1     1  8 0.7950972         A LINESTRING (138.6018 -34.92...
#> 2     1 23 0.3773861         A LINESTRING (138.6018 -34.92...
#> 3     1 34 0.8931674         A LINESTRING (138.6018 -34.92...
#> 4     2 14 0.4023918         A LINESTRING (138.6025 -34.92...
#> 5     2 30 0.7422079         C LINESTRING (138.6025 -34.92...
#> 6     2 32 0.3574451         A LINESTRING (138.6025 -34.92...
#> 7     2 36 0.3582959         C LINESTRING (138.6025 -34.92...
#> 8     2 38 0.1332810         A LINESTRING (138.6025 -34.92...
#> 9     3 12 0.1275488         C LINESTRING (138.6013 -34.91...
#> 10    3 14 0.1636614         C LINESTRING (138.6013 -34.91...
```
