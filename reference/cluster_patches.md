# Cluster units into spatial groups

Groups unit centroids that lie within `eps_km` of one another (a
within-distance graph, connected components). This way OSM can be
fetched only where units actually are, rather than across the empty
country between them.

## Usage

``` r
cluster_patches(patches, eps_km = 5, crs = NULL)
```

## Arguments

- patches:

  sf points or polygons.

- eps_km:

  Join distance in km. Units within this of each other share a cluster
  (default `5`).

- crs:

  Planar CRS (metres) for the distance test. Defaults to the units' CRS.

## Value

The unit centroids as sf points with a `cluster` id column.

## Examples

``` r
# \donttest{
pts <- sf::st_as_sf(
  data.frame(
    lon = c(-105.55, -105.54, -105.20),
    lat = c(39.05, 39.06, 39.30)
  ),
  coords = c("lon", "lat"), crs = 4326
)
# the two nearby points share a cluster; the far one is its own
cluster_patches(pts, eps_km = 5, crs = 32613)
#> Simple feature collection with 3 features and 1 field
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: 452407.9 ymin: 4322469 xmax: 482755 ymax: 4350088
#> Projected CRS: WGS 84 / UTM zone 13N
#>                          x cluster
#> 1 POINT (452407.9 4322469)       1
#> 2 POINT (453279.8 4323574)       1
#> 3   POINT (482755 4350088)       2
# }
```
