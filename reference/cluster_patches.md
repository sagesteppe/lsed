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
