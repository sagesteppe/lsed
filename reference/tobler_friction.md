# Tobler walking-cost friction for accessibility (A)

An isotropic friction from Tobler's hiking function. Walking speed is
\\W = 6\\e^{-3.5\\\|S + 0.05\|}\\ km/h on slope \\S\\ (rise/run), so
cost per unit distance is \\1/W\\. The function is symmetric (it uses
\\\|S\|\\), which suits access because a visit is a round trip. Feed it
to
[`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md)
from roads/trails.

## Usage

``` r
tobler_friction(dem)
```

## Arguments

- dem:

  Elevation `SpatRaster` (projected, metres).

## Value

A `SpatRaster` of relative travel cost (higher = slower going).

## Examples

``` r
# \donttest{
dem <- terra::rast(
  nrows = 30, ncols = 30, xmin = 0, xmax = 3000, ymin = 0, ymax = 3000,
  crs = "EPSG:32613"
)
set.seed(1)
terra::values(dem) <- 1000 + 200 * runif(terra::ncell(dem))
fric <- tobler_friction(dem) # 1 / Tobler walking speed
# }
```
