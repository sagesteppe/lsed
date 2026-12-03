# Render the field to a raster view

Evaluates \\S(x)\\ at the cell centres of a template, tile by tile. This
is a *view* of the continuous model at a chosen resolution, not the
model itself. Call it again at a different resolution for a different
view.

## Usage

``` r
survey_raster(
  field,
  template = NULL,
  res = NULL,
  rescale = c("quantile", "max", "none"),
  q = 0.95,
  invert = FALSE,
  filename = "",
  ...
)
```

## Arguments

- field:

  A `survey_field`.

- template:

  A terra `SpatRaster` whose geometry/CRS to match, or an `SpatExtent`.
  It is required alongside `res` when no template raster is given.

- res:

  Cell size in map units when building from an extent (ignored if
  `template` is a `SpatRaster`).

- rescale:

  One of `"quantile"`, `"max"` or `"none"`, used to bring the view onto
  \\\[0, 1\]\\. `"quantile"` (the default) divides by the `q` quantile,
  clamped to 1. `"max"` divides by the max, but it is hostage to a
  single survey hotspot, which flattens all other structure. `"none"`
  applies no rescaling.

- q:

  Upper quantile for `rescale = "quantile"` (default `0.95`). About the
  top 5 percent of the surface saturates to 1. This gives the sparsity
  surface its fullest dynamic range without one hotspot owning the
  scale.

- invert:

  If `TRUE`, return survey *sparsity* \\1 - \tilde S\\ (requires a
  `rescale` other than `"none"`). This is the form the `RankIndex`
  consumes.

- filename:

  Optional output path (written via
  [`terra::writeRaster`](https://rspatial.github.io/terra/reference/writeRaster.html)).

- ...:

  Passed to
  [`terra::writeRaster`](https://rspatial.github.io/terra/reference/writeRaster.html).

## Value

A single-layer `SpatRaster`.
