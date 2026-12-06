# Geometric k-means cap on a cell set

Split a set of cells into `ceil(n / capn)` compact pieces of roughly
`capn` cells, by k-means on cell (col, row) positions. As in
`EqualAreaSample()` from safeHavens
(<https://sagesteppe.github.io/safeHavens/>), the k-means centres are
fitted on a bounded subsample of the cells, and every cell is then
assigned to its nearest centre (a Voronoi partition). This keeps the
cost near-linear in the number of cells rather than running k-means on
all of them, and avoids refitting with larger `k`. Piece sizes are
therefore approximately, not strictly, bounded by `capn`. Sets under the
cap pass through as a single piece.

## Usage

``` r
kcap(gc, capn, nc, max_pts = 2000L)
```

## Arguments

- gc:

  Integer vector of global (1-based) cell indices.

- capn:

  Target maximum piece size in cells.

- nc:

  Number of columns in the parent raster (to recover col/row from `gc`).

- max_pts:

  Maximum number of cells used to fit the k-means centres.

## Value

Integer cluster label per cell (all `1L` when `n <= capn`).
