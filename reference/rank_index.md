# Combine the RankIndex terms into a priority score

Assembles the ranking \\\text{Rank}(x) = \sum_k w_k T_k(x) / \sum_k
w_k\\ from whichever terms you supply. The terms \\T_k\\ can be `P`,
`Dg`, `Dr`, `S`, `A` and `C`, and the weights \\w_k\\ default to 1. Each
term is a per-unit vector, with units in the same order. The result is a
data.frame of the rescaled components plus the combined `index` and its
`rank`.

## Usage

``` r
rank_index(..., weights = NULL, rescale = TRUE)
```

## Arguments

- ...:

  Named per-unit term vectors, e.g.
  `P = p, Dg = dg, Dr = dr, S = s, A = a, C = c`, all of equal length. A
  single named list or data.frame may be passed instead.

- weights:

  Optional named numeric of per-term multipliers. Names must match the
  supplied terms. Partial is fine, and unlisted terms get `1`.

- rescale:

  Min-max each term to \\\[0,1\]\\ first (default `TRUE`).

## Value

A data.frame with one column per (rescaled) term, an `index` column (the
weighted-mean priority on \\\[0,1\]\\) and an integer `rank` (1 =
highest priority). The weights used are on attribute `weights`.

## Details

- **Rescaled.** Every input is min-max rescaled to \\\[0,1\]\\ so terms
  on different native scales are comparable before combining. The term
  functions already emit \\\[0,1\]\\ and are oriented high = higher
  priority, and this step only guarantees it. Set `rescale = FALSE` to
  trust the inputs as-is.

- **Weighted.** `weights` gives a per-term multiplier. Unnamed terms
  default to `1` (all equal). The index is the **weighted mean** over
  the terms present for a unit, so it stays in \\\[0,1\]\\ and is
  comparable however many terms are included.

- **Skippable.** Only the terms you pass are used. Drop `S` (or any
  other) simply by not supplying it.

- **NA-safe.** A unit missing one term is scored on its remaining terms,
  because the weighted mean renormalises per row. A unit missing *every*
  term is `NA`.
