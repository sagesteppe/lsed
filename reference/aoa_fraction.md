# Majority-rule area-of-applicability fraction per region

Fraction of each region's cells that are in-domain. Domain membership
comes from either the dissimilarity index (`di <= aoa_thresh`) or a
binary AOA mask (`mask == 1`; `0` is out-of-domain, not in-domain). It
is used with a 0.5 cut for a majority IN/OUT tag.

## Usage

``` r
aoa_fraction(di = NULL, id_rast, aoa_thresh = 1, mask = NULL)
```

## Arguments

- di:

  A `SpatRaster` of the AOA dissimilarity index. Ignored if `mask` is
  given.

- id_rast:

  A `SpatRaster` of integer region ids.

- aoa_thresh:

  In-domain threshold (DI normalised to 1 by default).

- mask:

  Optional binary `SpatRaster` (1 = in the AOA, 0 = out). Takes
  precedence over `di`.

## Value

A data.frame `id, frac_in_aoa`.
