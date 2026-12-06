# Resistance / accessibility distance by isotropic cost distance (Dr, A)

Accumulated least-cost distance from `sources` over a `friction` surface
([`costDist`](https://rspatial.github.io/terra/reference/costDist.html)),
rescaled to \\\[0, 1\]\\. Sources are burned into the friction as
zero-cost targets. With `tile = TRUE` the work is split into buffered
regions around source clusters
([`cluster_region_extents`](https://sagesteppe.github.io/lsed/reference/cluster_region_extents.md))
and mosaicked by minimum cost, keeping large domains in memory. The
buffer and the min-mosaic absorb tile-edge effects.

## Usage

``` r
cost_distance(
  friction,
  sources,
  template = friction,
  tile = FALSE,
  k = 2,
  buffer_m = 3000,
  max_cells = NULL,
  seed = 1,
  invert = FALSE
)
```

## Arguments

- friction:

  Movement-cost `SpatRaster` (e.g.
  [`build_resistance`](https://sagesteppe.github.io/lsed/reference/build_resistance.md)
  or
  [`tobler_friction`](https://sagesteppe.github.io/lsed/reference/tobler_friction.md)).
  Values must be positive.

- sources:

  Source features (sf or `SpatVector`). Use occupied populations for
  **Dr** and the road/trail network for **A**.

- template:

  Output grid (defaults to `friction`).

- tile:

  Split into buffered regions around source clusters (default `FALSE`).

- k, buffer_m, max_cells, seed:

  Tiling controls, passed to
  [`cluster_region_extents`](https://sagesteppe.github.io/lsed/reference/cluster_region_extents.md)
  (`res_m` is taken from `friction`).

- invert:

  If `TRUE`, return \\1 - \tilde d\\ (near/accessible = high).

## Value

A single-layer `SpatRaster` on \\\[0, 1\]\\.

## Examples

``` r
# \donttest{
template <- terra::rast(
  nrows = 20, ncols = 20, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
set.seed(1)
friction <- terra::setValues(template, runif(terra::ncell(template), 1, 10))
pops <- sf::st_as_sf(
  data.frame(x = c(500, 1500), y = c(500, 1500)),
  coords = c("x", "y"), crs = 32613
)
Dr <- cost_distance(friction, pops, invert = TRUE) # accessible = high
# }
```
