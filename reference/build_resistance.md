# Build an isotropic resistance (friction) surface

Borrowed from safeHavens (<https://sagesteppe.github.io/safeHavens/>)
`buildResistanceSurface()` (terra-only). It sums weighted, optional
layers into a per-cell cost of movement. The layers are water features,
terrain ruggedness, habitat and any extras. Feed the result to
[`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md)
for **Dr**.

## Usage

``` r
build_resistance(
  base_raster,
  resistance_surface = NULL,
  oceans = NULL,
  lakes = NULL,
  rivers = NULL,
  tri = NULL,
  habitat = NULL,
  w_ocean = 100,
  w_lakes = 50,
  w_rivers = 20,
  w_tri = 1,
  w_habitat = 1,
  addtl_r = NULL,
  addtl_w = NULL
)
```

## Arguments

- base_raster:

  `SpatRaster` giving template geometry/resolution.

- resistance_surface:

  Optional precomputed resistance. If given, the builder arguments are
  ignored, and its geometry must match `base_raster`.

- oceans, lakes, rivers:

  Binary (0/1) `SpatRaster`s of water features.

- tri:

  Continuous terrain-ruggedness `SpatRaster` (z-scored internally).

- habitat:

  Continuous `SpatRaster` whose *high* values raise cost. For a
  dispersal surface, pass inverted suitability (e.g. `1 - suitability`)
  so movement through good habitat is cheap.

- w_ocean, w_lakes, w_rivers, w_tri, w_habitat:

  Weights applied to each layer.

- addtl_r:

  Extra `SpatRaster` stack. `addtl_w` holds their weights, with the same
  length as `terra::nlyr(addtl_r)`.

- addtl_w:

  See `addtl_r`.

## Value

An integer `SpatRaster` of movement cost (minimum 1).

## Examples

``` r
# \donttest{
template <- terra::rast(
  nrows = 20, ncols = 20, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
set.seed(1)
suit <- terra::setValues(template, runif(terra::ncell(template)))
tri  <- terra::setValues(template, runif(terra::ncell(template), 0, 50))
# inverted suitability -> movement through good habitat is cheap
res <- build_resistance(template, habitat = 1 - suit, tri = tri)
# }
```
