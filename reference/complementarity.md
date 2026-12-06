# Complementarity of units: can a day's work be assembled nearby? (C)

An isolation penalty, scaled by **area** rather than count so a knot of
fragments does not out-rank a real unit. For each unit, walk outward
over the network (cheapest travel first), accumulating neighbouring unit
*acreage* until a `target_area` day's worth is gathered. The travel cost
that bundle required is the isolation measure. The score is inverted so
well-connected units are high and isolated ones are penalised. It makes
no day-length assumption, only a surveyable unit area target; i.e. daily
total area to survey.

## Usage

``` r
complementarity(
  net,
  patch_nodes,
  areas,
  target_area = 50,
  cap_q = 0.95,
  cores = 1,
  invert = TRUE
)
```

## Arguments

- net:

  The `net` element from
  [`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md)
  (its `graph` holds the unit nodes).

- patch_nodes:

  The `patch_nodes` from
  [`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md),
  aligned to `areas`.

- areas:

  Numeric unit areas (acres), one per `patch_nodes` in order.

- target_area:

  A day's worth of unit area to assemble, in acres (default `50`). It is
  loose, being the saturation scale and not a hard quota.

- cap_q:

  Upper quantile (on \\(0, 1\]\\) at which the raw assembly cost is
  clamped before rescaling (default `0.95`). The isolation cost has a
  long right tail. A lone fragment can range far, and unreachable units
  are `Inf`. A single outlier otherwise stretches the min-max rescale
  and flattens the gradient among the units that actually differ. Costs
  above the `cap_q` quantile of the *finite* costs (and every `Inf`) are
  set to that quantile, so all such units count as equally, maximally
  isolated. The cap is applied to `assemble_hr` itself, so it also
  carries through when the raw hours are rescaled downstream (e.g. by
  [`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md)
  in
  [`rank_calculate`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)).
  `NULL` disables the cap, and then `Inf` falls back to the worst finite
  cost, as before.

- cores:

  Fork workers for the per-unit distance loop (default `1`). The loop is
  the cost, so `cores` gives a near-linear speed-up. This works on Unix
  only and falls back to serial on Windows.

- invert:

  If `TRUE` (default), return the flipped score \\1 - \tilde c\\
  (well-connected = high), the index form. Raw assembly cost is kept in
  `assemble_hr`.

## Value

A data.frame with `patch_node`, `assemble_hr` and `C` on \\\[0, 1\]\\,
in `patch_nodes` order. `assemble_hr` is the travel hours to gather
`target_area`, clamped at the `cap_q` quantile. Units that never total
it take that capped worst value.

## Details

Run on the augmented graph returned by
[`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md)
(units are already nodes there).

## See also

[`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md)

## Examples

``` r
if (FALSE) { # \dontrun{
acc <- accessibility(lines, units, origins = office)
complementarity(
  net = acc$net,
  patch_nodes = acc$patch_nodes,
  areas = c(40, 60) # unit areas in acres
)
} # }
```
