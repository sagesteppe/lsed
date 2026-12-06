# ROC-AUC via the rank (Mann-Whitney) identity

Area under the ROC curve computed from the rank-sum of the positive
scores, equivalent to the probability that a random presence outscores a
random absence. Prevalence-invariant, so no case weighting is needed.

## Usage

``` r
roc_auc(truth, prob)
```

## Arguments

- truth:

  Outcomes coded 1 (presence) / 0 (absence).

- prob:

  Predicted probabilities or scores, same length as `truth`.

## Value

Scalar ROC-AUC, or `NA_real_` if a class is absent.

## Note

ROC-AUC is a discrimination *diagnostic*. It is the probability a random
presence outscores a random absence, not a decision-curve reconstruction
anchor. On species-distribution models it is easily inflated by easy,
far-from-suitable absences that the model rejects for free, so a curve
rebuilt from it can oversell and disappoint on ground-truthing. To
reconstruct a prevalence-corrected decision curve, anchor on a PR-AUC
([`pr_auc`](https://sagesteppe.github.io/lsed/reference/pr_auc.md)) and
pass it to
[`ap_scalar_to_prev`](https://sagesteppe.github.io/lsed/reference/ap_scalar_to_prev.md)
or
[`nb_binormal_band`](https://sagesteppe.github.io/lsed/reference/nb_binormal_band.md).

## See also

[`pr_auc`](https://sagesteppe.github.io/lsed/reference/pr_auc.md) (the
precision diagnostic),
[`ap_scalar_to_prev`](https://sagesteppe.github.io/lsed/reference/ap_scalar_to_prev.md),
[`nb_binormal_band`](https://sagesteppe.github.io/lsed/reference/nb_binormal_band.md).

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
roc_auc(truth, prob)
#> [1] 0.8961039
```
