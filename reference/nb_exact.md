# Net benefit of thresholded predictions at a target prevalence

Decision-curve net benefit of treating (surveying) every unit whose
predicted probability is at least the threshold `pt`. The units are
case-weighted to a target landscape prevalence with
[`reweight`](https://sagesteppe.github.io/lsed/reference/reweight.md).
The net benefit is \$\$NB(p_t) = TP_w - FP_w \cdot \frac{p_t}{1 -
p_t},\$\$ where \\TP_w\\ and \\FP_w\\ are the prevalence-weighted true-
and false-positive fractions. This is the calibration-*dependent*
(per-point) route. It thresholds the probabilities as given.

## Usage

``` r
nb_exact(truth, prob, pi, pt)
```

## Arguments

- truth:

  Outcomes coded 1 (presence) / 0 (absence).

- prob:

  Predicted probabilities, same length as `truth`.

- pi:

  Target landscape prevalence in (0, 1).

- pt:

  Numeric vector of threshold probabilities.

## Value

Numeric vector of net benefit, one per element of `pt`.

## See also

[`nb_binormal`](https://sagesteppe.github.io/lsed/reference/nb_binormal.md)
(best-achievable from an ROC),
[`nb_treat_all`](https://sagesteppe.github.io/lsed/reference/nb_treat_all.md)
(the treat-all reference).

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
nb_exact(truth, prob, pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2))
#> [1]  0.03061224  0.00000000 -0.05555556 -0.12272727
```
