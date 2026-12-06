# Cluster sources into buffered, cell-capped regions for tiled cost distance

Builds `k` kmeans clusters of the source points. It then recursively
bisects any cluster whose bounding-box+buffer exceeds `max_cells`, and
returns one `SpatExtent` per leaf. `seed` fixes the kmeans so splits are
reproducible.

## Usage

``` r
cluster_region_extents(
  pts,
  k = 2,
  buffer_m = 3000,
  max_cells = NULL,
  res_m = NULL,
  seed = 1
)
```

## Arguments

- pts:

  sf points.

- k:

  Initial kmeans clusters.

- buffer_m:

  Buffer (metres) added around each cluster's bbox.

- max_cells:

  Cap on a leaf's cropped-extent cell count. `NULL` disables recursion,
  giving exactly `k` clusters.

- res_m:

  Raster resolution (metres/cell). Required when `max_cells` is set.

- seed:

  Kmeans seed. `NULL` leaves the RNG untouched.

## Value

A list of `SpatExtent`.

## Examples

``` r
# \donttest{
set.seed(1)
pts <- sf::st_as_sf(
  data.frame(x = runif(20, 0, 5000), y = runif(20, 0, 5000)),
  coords = c("x", "y"), crs = 32613
)
cluster_region_extents(pts, k = 2, buffer_m = 500) # one SpatExtent per cluster
#> [[1]]
#> SpatExtent : -191.06864766217768, 4349.2070999927819, 431.08800705522299, 5173.5261555295438 (xmin, xmax, ymin, ymax)
#> 
#> [[2]]
#> SpatExtent : 2803.9889624342322, 5459.530474152416, -433.04833420552313, 2556.3721482176334 (xmin, xmax, ymin, ymax)
#> 
# }
```
