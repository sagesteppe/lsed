# Normalised average precision (nAP)

Rescales average precision (PR-AUC) so that it can be compared across
evaluation sets with different prevalences. A no-skill classifier has
average precision equal to the prevalence `pi`, so the raw value moves
with prevalence. `nAP = (ap - pi) / (1 - pi)` puts the no-skill baseline
at 0 and a perfect ranking at 1. Values below 0 are worse than random.

## Usage

``` r
nap(ap, pi)
```

## Arguments

- ap:

  Average precision (PR-AUC), e.g. from
  [`pr_auc`](https://sagesteppe.github.io/lsed/reference/pr_auc.md).
  Vectorised.

- pi:

  Prevalence `ap` was measured at, in (0, 1). Recycled against `ap`.

## Value

Numeric vector of nAP values, the length of the longer input.

## Details

`pi` must be the prevalence `ap` was measured at: the evaluation set's
observed prevalence for field data, or `1 / (1 + ratio)` for a hold-out
built with `ratio` pseudo-absences per presence.

## See also

[`pr_auc`](https://sagesteppe.github.io/lsed/reference/pr_auc.md),
[`ap_pointwise`](https://sagesteppe.github.io/lsed/reference/ap_pointwise.md).

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
nap(pr_auc(truth, prob), pi = mean(truth))
#> [1] 0.798111
# hold-outs built at 1:1, 1:5 and 1:10 presence:pseudo-absence ratios
nap(c(0.80, 0.55, 0.40), pi = 1 / (1 + c(1, 5, 10)))
#> [1] 0.60 0.46 0.34
```
