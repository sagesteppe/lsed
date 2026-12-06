# Reported precision-recall AUC (average precision) at the sample prevalence

Average precision computed at the evaluation sample's native prevalence.
This is the ordinary (unweighted) PR-AUC a model reports from its
evaluation set. It is the precision-side sibling of the
prevalence-invariant
[`roc_auc`](https://sagesteppe.github.io/lsed/reference/roc_auc.md). It
equals
[`ap_pointwise`](https://sagesteppe.github.io/lsed/reference/ap_pointwise.md)
evaluated at `pi = mean(truth == 1)`, where the prevalence weights
become uniform. To re-price average precision to a different target
prevalence, use
[`ap_pointwise`](https://sagesteppe.github.io/lsed/reference/ap_pointwise.md)
directly.

## Usage

``` r
pr_auc(truth, prob)
```

## Arguments

- truth:

  Outcomes coded 1 (presence) / 0 (absence).

- prob:

  Predicted probabilities or scores, same length as `truth`.

## Value

Scalar average precision at the sample prevalence, or `NA_real_` if a
class is absent.

## Note

Unlike
[`roc_auc`](https://sagesteppe.github.io/lsed/reference/roc_auc.md),
average precision does not count true negatives, so easy absences do not
inflate it directly. This is why it is the recommended anchor for curve
reconstruction. Easy absences can still matter once precision is
re-priced to a fixed prevalence, because they change the weight carried
by false positives. This function is still a per-sample *diagnostic*. To
rebuild a prevalence-corrected decision curve, pass the reported value
and the prevalence it was measured at to
[`ap_scalar_to_prev`](https://sagesteppe.github.io/lsed/reference/ap_scalar_to_prev.md)
or
[`nb_binormal_band`](https://sagesteppe.github.io/lsed/reference/nb_binormal_band.md).

## See also

[`roc_auc`](https://sagesteppe.github.io/lsed/reference/roc_auc.md) (the
discrimination diagnostic),
[`ap_pointwise`](https://sagesteppe.github.io/lsed/reference/ap_pointwise.md)
(re-price to a target prevalence),
[`ap_scalar_to_prev`](https://sagesteppe.github.io/lsed/reference/ap_scalar_to_prev.md),
[`nb_binormal_band`](https://sagesteppe.github.io/lsed/reference/nb_binormal_band.md).

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
pr_auc(truth, prob)   # average precision at the sample's own prevalence
#> [1] 0.8766234
```
