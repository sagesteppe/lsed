# Dispersal and accessibility terms (Dg, Dr, A) by isotropic cost distance

The `RankIndex` distance terms all use one terra-native, isotropic
engine, with no gdistance or raster dependency. The engine is a friction
surface plus
[`costDist`](https://rspatial.github.io/terra/reference/costDist.html)
from a set of sources. It is tiled so large domains stay in memory.

## Details

- **Dg**, the geographic distance from a known population.
  [`geo_distance`](https://sagesteppe.github.io/lsed/reference/geo_distance.md)
  returns the straight-line
  [`distance`](https://rspatial.github.io/terra/reference/distance.html)
  to the nearest source.

- **Dr**, the resistance distance from occupied populations.
  [`build_resistance`](https://sagesteppe.github.io/lsed/reference/build_resistance.md)
  makes the friction surface and
  [`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md)
  accumulates cost over it.

- **A**, accessibility.
  [`tobler_friction`](https://sagesteppe.github.io/lsed/reference/tobler_friction.md)
  gives a walking-cost friction surface, and
  [`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md)
  accumulates it from the road/trail network.

All three return a surface rescaled to \\\[0, 1\]\\. The index rewards
*short* distance and *easy* access, so pass `invert = TRUE` to get the
\\1 - \tilde d\\ form it consumes.

[`build_resistance()`](https://sagesteppe.github.io/lsed/reference/build_resistance.md)
is lifted from safeHavens (`buildResistanceSurface`). The tiling
([`cluster_region_extents`](https://sagesteppe.github.io/lsed/reference/cluster_region_extents.md),
mosaic-by-min) is lifted from the `Ecoloradense` cost-distance script.
Both use only terra and sf, so the lift adds no further dependency.
