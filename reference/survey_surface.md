# Build the survey-intensity surface in one call

Used to calculate the `S` term. It weights the records
([`survey_weights`](https://sagesteppe.github.io/lsed/reference/survey_weights.md)),
assembles the continuous field
([`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md))
and renders it to a raster view
([`survey_raster`](https://sagesteppe.github.io/lsed/reference/survey_raster.md)).
The field is built once and never pre-binned. The raster is only a view
at the resolution of `template`/`res`.

## Usage

``` r
survey_surface(
  coords,
  species,
  template = NULL,
  res = NULL,
  sigma = 100,
  domain = NULL,
  min_records = 5,
  p = 0.95,
  damp = 1,
  trunc = 4,
  record_type = NULL,
  plot_types = "Plot",
  plot_weight = 1,
  basis = NULL,
  basis_weights = c(PRESERVED_SPECIMEN = 1.5),
  origin = NULL,
  rescale = c("quantile", "max", "none"),
  q = 0.95,
  invert = FALSE,
  weights = NULL,
  filename = "",
  ...
)
```

## Arguments

- coords:

  Two-column matrix/data.frame of record coordinates (metres, in the
  domain's planar CRS).

- species:

  Vector of species labels, one per record.

- template:

  A terra `SpatRaster` (geometry/CRS matched) or a `SpatExtent`. With an
  extent, give `res`.

- res:

  Cell size in map units when `template` is an extent.

- sigma:

  Kernel bandwidth \\\sigma\\ in metres (default `100`).

- domain:

  Study-domain polygon for the p95-box correction (sf / `SpatVector` /
  `SpatExtent`). It defaults to `template`'s extent when `NULL` and a
  raster/extent is given.

- min_records, p, damp, trunc:

  Passed to
  [`survey_weights`](https://sagesteppe.github.io/lsed/reference/survey_weights.md)
  /
  [`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md).

- record_type, plot_types, plot_weight:

  Plot-vs-opportunistic handling, passed to
  [`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md).
  If `record_type` is `NULL` but `origin` is given, it is derived with
  [`guess_record_type`](https://sagesteppe.github.io/lsed/reference/guess_record_type.md).

- basis, basis_weights:

  Per-record `basisOfRecord` and its weight multipliers, passed to
  [`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md)
  (the default weights herbarium specimens 1.5x over observations).

- origin:

  Optional dataset/origin labels (one per record). Used only to infer
  `record_type` when that is not supplied.

- rescale, q:

  Bring the view onto \\\[0, 1\]\\ (defaults `"quantile"`, `0.95`). See
  [`survey_raster`](https://sagesteppe.github.io/lsed/reference/survey_raster.md).

- invert:

  If `TRUE`, return survey *sparsity* \\1 - \tilde S\\, the form the
  `RankIndex` consumes (well-surveyed ground scores low). The default
  `FALSE` returns the intensity surface \\S\\ itself.

- weights:

  Optional precomputed per-species weights (skips
  [`survey_weights`](https://sagesteppe.github.io/lsed/reference/survey_weights.md)).
  See
  [`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md).

- filename:

  Optional output path. `...` passes to
  [`terra::writeRaster`](https://rspatial.github.io/terra/reference/writeRaster.html).

- ...:

  Further arguments passed to
  [`terra::writeRaster`](https://rspatial.github.io/terra/reference/writeRaster.html)
  (via
  [`survey_raster`](https://sagesteppe.github.io/lsed/reference/survey_raster.md)),
  e.g. `overwrite` or `gdal`.

## Value

A single-layer `SpatRaster` of \\S\\ (or \\1 - \tilde S\\ when
`invert = TRUE`).

## See also

[`survey_weights`](https://sagesteppe.github.io/lsed/reference/survey_weights.md)
for the per-species weights/floor,
[`guess_record_type`](https://sagesteppe.github.io/lsed/reference/guess_record_type.md)
for flagging plot datasets.

## Examples

``` r
# \donttest{
set.seed(1)
n <- 60
coords <- cbind(x = runif(n, 0, 2000), y = runif(n, 0, 2000))
species <- rep(c("sp_a", "sp_b"), each = n / 2)
template <- terra::rast(
  nrows = 40, ncols = 40, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
S <- survey_surface(coords, species, template = template, sigma = 150)
# }
```
