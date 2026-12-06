# Plausibility band for a binormal net-benefit curve from PR-AUC uncertainty

The summary route
([`nb_binormal`](https://sagesteppe.github.io/lsed/reference/nb_binormal.md))
anchors an entire decision curve to a single reported PR-AUC. That value
is almost always a point estimate with no stated uncertainty. This
function propagates a plausible *spread* in that PR-AUC into a band on
the net-benefit curve. It extends
[`ap_scalar_to_prev`](https://sagesteppe.github.io/lsed/reference/ap_scalar_to_prev.md)
from a point reconstruction to an interval one.

## Usage

``` r
nb_binormal_band(
  pr_auc,
  pi,
  pt,
  spread,
  side = c("lower", "both"),
  pi0 = pi,
  grid = 3000
)
```

## Arguments

- pr_auc:

  Reported PR-AUC (average precision) at the evaluation prevalence, a
  single value.

- pi:

  Target landscape prevalence in (0, 1).

- pt:

  Numeric vector of threshold probabilities.

- spread:

  Half-width of the plausible PR-AUC range, in PR-AUC units (e.g. `0.04`
  for +/- 0.04). Calibrate from replicate-model spread.

- side:

  `"lower"` (default) for a one-sided lower band, or `"both"` for lower
  and upper edges.

- pi0:

  Evaluation prevalence the PR-AUC was measured at. Defaults to `pi`.

- grid:

  Integration grid passed to
  [`ap_binormal`](https://sagesteppe.github.io/lsed/reference/ap_binormal.md)
  when inverting the PR-AUC.

## Value

A data frame with one row per `pt`. Its columns are `pt`, the central
curve `nb`, and `lower` (plus `upper` when `side = "both"`). The fitted
separations are attached as attribute `"mu"`, named `central`, `lower`,
and `upper` when two-sided.

## Details

The perturbation is anchored on the PR-AUC scale, not on `mu` directly.
A fixed shift in `mu` has no stable meaning across taxa or prevalences.
A spread in PR-AUC is what replicate train/evaluation partitions
actually show. The reported PR-AUC and its `spread`-perturbed endpoints
are each converted to a binormal separation by inverting
[`ap_binormal`](https://sagesteppe.github.io/lsed/reference/ap_binormal.md)
at the evaluation prevalence `pi0`. They are then read off
[`nb_binormal`](https://sagesteppe.github.io/lsed/reference/nb_binormal.md)
at the target prevalence. Because `nb_binormal` is monotone increasing
in `mu`, the PR-AUC endpoints map straight to the band edges.

This is a *plausibility* band (a sensitivity analysis over an assumed
PR-AUC spread), not a confidence interval. See
[`nb_exact_ci`](https://sagesteppe.github.io/lsed/reference/nb_exact_ci.md)
for the model-free sampling band when raw predictions are available.

Only a *lower* band is returned by default, matching
[`nb_exact_ci`](https://sagesteppe.github.io/lsed/reference/nb_exact_ci.md).
In decision-curve analysis the decision-relevant uncertainty is the
downside, meaning whether the model could be worse than a default
strategy. Use `side = "both"` for upper and lower edges.

## See also

[`nb_binormal`](https://sagesteppe.github.io/lsed/reference/nb_binormal.md),
[`nb_exact_ci`](https://sagesteppe.github.io/lsed/reference/nb_exact_ci.md),
[`ap_scalar_to_prev`](https://sagesteppe.github.io/lsed/reference/ap_scalar_to_prev.md)

## Examples

``` r
# band from a reported PR-AUC of 0.60 +/- 0.04, measured and re-priced to 5%
nb_binormal_band(pr_auc = 0.60, pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2),
                 spread = 0.04)
#>     pt         nb      lower
#> 1 0.02 0.04171648 0.04105535
#> 2 0.05 0.03597719 0.03480245
#> 3 0.10 0.03028396 0.02868121
#> 4 0.20 0.02346903 0.02152161
```
