# Combine the RankIndex terms into a priority score

Assembles the ranking \\\text{Rank}(x) = \sum_k w_k T_k(x) / \sum_k
w_k\\ from whichever terms you supply. The terms \\T_k\\ can be `P`,
`Dg`, `Dr`, `S`, `A` and `C`, and the weights \\w_k\\ default to 1. Each
term is a per-unit vector, with units in the same order. The result is a
data.frame of the rescaled components plus the combined `index` and its
`rank`.
[`rank_calculate`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
builds all of them and calls this function, so most users never call it
directly.

## Usage

``` r
rank_index(..., weights = NULL, rescale = TRUE)
```

## Arguments

- ...:

  Named per-unit term vectors, e.g.
  `P = p, Dg = dg, Dr = dr, S = s, A = a, C = c`, all of equal length. A
  named list or data.frame may be passed unnamed instead, alone or
  alongside further named vectors (e.g.
  `rank_index(terms_df, Hab = h)`); its columns become terms. Terms are
  not limited to the six above: any named numeric vector is scored and
  weighted the same way, so a hand-made term (e.g.
  `Hab = habitat_score`) can be added. Orient it so higher means higher
  priority (negate it if not). `index`, `rank`, `weights` and `rescale`
  cannot be used as term names.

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

- **P**:

  Predicted suitability, the unit mean from
  [`survey_units`](https://sagesteppe.github.io/lsed/reference/survey_units.md),
  or its lower confidence bound from
  [`suitability_lower`](https://sagesteppe.github.io/lsed/reference/suitability_lower.md).

- **Dg**:

  Geographic distance to the nearest known population,
  [`geo_distance`](https://sagesteppe.github.io/lsed/reference/geo_distance.md).

- **Dr**:

  Resistance distance to the nearest known population,
  [`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md)
  over
  [`build_resistance`](https://sagesteppe.github.io/lsed/reference/build_resistance.md).

- **S**:

  Survey effort, inverted so less-surveyed units score higher,
  [`survey_surface`](https://sagesteppe.github.io/lsed/reference/survey_surface.md).

- **A**:

  Accessibility from the road and trail network,
  [`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md).

- **C**:

  Complementarity, the travel cost of gathering a day's worth of
  neighbouring unit area, inverted so well-connected units score higher,
  [`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md).

&nbsp;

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

## Examples

``` r
set.seed(1)
P  <- runif(6) # model suitability
Dg <- runif(6) # geographic-distance term
A  <- runif(6) # accessibility term
rank_index(P = P, Dg = Dg, A = A) # equal-weight combined priority
#>            P        Dg         A     index rank
#> 1 0.09033885 1.0000000 0.4983842 0.5295744    3
#> 2 0.24123953 0.6784675 0.0000000 0.3065690    5
#> 3 0.52534727 0.6425811 0.6346433 0.6008572    2
#> 4 1.00000000 0.0000000 0.1868955 0.3956318    4
#> 5 0.00000000 0.1633142 0.5487224 0.2373455    6
#> 6 0.98610369 0.1299942 1.0000000 0.7053660    1

# up-weight accessibility; a unit missing a term is scored on the rest
Dg[2] <- NA
rank_index(P = P, Dg = Dg, A = A, weights = c(A = 2))
#>            P        Dg         A      index rank
#> 1 0.09033885 1.0000000 0.4983842 0.52177683    3
#> 2 0.24123953        NA 0.0000000 0.08041318    6
#> 3 0.52534727 0.6425811 0.6346433 0.60930374    2
#> 4 1.00000000 0.0000000 0.1868955 0.34344775    4
#> 5 0.00000000 0.1633142 0.5487224 0.31518976    5
#> 6 0.98610369 0.1299942 1.0000000 0.77902448    1

# add a hand-made term: here a habitat-condition score, where 1 is pristine
# and 5 is degraded. Low is better, so negate it before passing it in.
cond <- c(1, 4, 2, 5, 3, 1)
rank_index(P = P, Dg = Dg, A = A, Hab = -cond, weights = c(Hab = 1.5))
#>            P        Dg         A  Hab     index rank
#> 1 0.09033885 1.0000000 0.4983842 1.00 0.6863829    2
#> 2 0.24123953        NA 0.0000000 0.25 0.1760684    6
#> 3 0.52534727 0.6425811 0.6346433 0.75 0.6505715    3
#> 4 1.00000000 0.0000000 0.1868955 0.00 0.2637546    5
#> 5 0.00000000 0.1633142 0.5487224 0.50 0.3248970    4
#> 6 0.98610369 0.1299942 1.0000000 1.00 0.8035773    1
```
