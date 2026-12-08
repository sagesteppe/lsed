# Score units from the downloaded inputs (calculate module)

The calculations for unit ranking. Using the data acquired by
[`rank_download`](https://sagesteppe.github.io/lsed/reference/rank_download.md)
and the prediciton surfaces, it computes every `RankIndex` term, samples
the raster terms at the unit centroids, and combines them with
[`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md).
It reads the files the download module wrote, making it fast to re-run
while tuning weights.

## Usage

``` r
rank_calculate(
  patches,
  occ = NULL,
  suitability,
  records = NULL,
  network = NULL,
  origin = NULL,
  dem = NULL,
  resistance = NULL,
  agg = 10,
  area_col = "acres",
  prob_col = "prob_mean",
  sigma = 100,
  target_area = 50,
  cap_q = 0.95,
  k = 3,
  w_habitat = 5,
  cores = 1,
  speeds = osm_speeds,
  cluster_eps_km = NULL,
  cluster_buffer_m = 1500,
  weights = NULL,
  surveyed = NULL,
  occ_col = "occ",
  lower = NULL
)
```

## Arguments

- patches:

  sf units to score (polygons or points). They must carry `area_col` for
  **C**.

- occ:

  Known-population points (sf or `SpatVector`). They are the sources for
  **Dg** and **Dr**. May be `NULL` when `surveyed` is given, in which
  case its presences are used. If both are given, `occ` is used for the
  sources and `surveyed` only sets the unit status.

- suitability:

  Habitat-suitability `SpatRaster` (or path). It is the template for the
  raster terms and, inverted, the dispersal resistance.

- records:

  GBIF sf with `speciesKey` (and `basisOfRecord`) for **S**. `NULL`
  skips it.

- network, origin:

  OSM road/trail sf and the trip origin for **A** and **C**. `NULL`
  skips them.

- dem:

  Optional elevation `SpatRaster` for the accessibility off-trail hop.

- resistance:

  Optional precomputed friction `SpatRaster` for **Dr**. `NULL` builds
  one from inverted suitability
  ([`build_resistance`](https://sagesteppe.github.io/lsed/reference/build_resistance.md)).

- agg:

  Integer factor to coarsen `suitability` by before the raster terms
  (default `10`). The ranking is sampled at centroids, so fine
  resolution is wasted here.

- area_col:

  Unit-area column (acres) used by **C** (default `"acres"`).

- prob_col:

  Unit column holding the model suitability to enter as a term `P`
  (default `"prob_mean"`). A more-suitable unit is likelier real
  habitat. `NULL` omits it.

- sigma, target_area, k, w_habitat, speeds:

  Term parameters passed through to
  [`survey_surface`](https://sagesteppe.github.io/lsed/reference/survey_surface.md)
  /
  [`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md)
  /
  [`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md)
  /
  [`build_resistance`](https://sagesteppe.github.io/lsed/reference/build_resistance.md).

- cap_q:

  Upper quantile at which **C**'s raw assembly cost is clamped before
  the global rescale (default `0.95`). It is passed to
  [`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md).
  `NULL` disables the cap. See
  [`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md)
  for why the tail is clamped.

- cores:

  Fork workers for **C**'s per-unit distance loop (default `1`). Passed
  to
  [`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md).

- cluster_eps_km:

  If set, compute **A** and **C** per spatial cluster (bbox) rather than
  on one domain-wide graph. Units within this distance (km) share a
  cluster
  ([`cluster_patches`](https://sagesteppe.github.io/lsed/reference/cluster_patches.md)).
  Each cluster is routed on its own small graph, with all roads (for the
  drive-in) plus only that cluster's trails. `NULL` (default) uses a
  single graph. The per-cluster split reduces runtime when units are
  scattered. Raw travel times are rescaled once, globally, so clusters
  stay comparable. Cross-cluster co-visitation is negligible at this
  separation.

- cluster_buffer_m:

  Buffer (m) around each cluster's bbox when selecting its local trails
  (default `1500`).

- weights:

  Per-term multipliers for
  [`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md)
  (default equal).

- surveyed:

  Optional sf of ground-truthed points (see Details), with the flag
  column `occ_col`. `NULL` (default) ranks every unit and adds no
  `status` column.

- occ_col:

  Name of the logical (or 0/1) presence flag in `surveyed` (default
  `"occ"`). Points with `NA` are ignored.

- lower:

  Optional two-layer `SpatRaster` (or path) from
  [`suitability_lower`](https://sagesteppe.github.io/lsed/reference/suitability_lower.md).
  When given, **P** is its unit-mean lower bound and `prob_col` is
  ignored (see Details). `NULL` (default) uses `prob_col`.

## Value

`patches` with the rescaled term columns, `index` and `rank` appended
(an sf). When `surveyed` is given, a `status` column (`"present"`,
`"absent"`, `"candidate"`) is added after the original columns, and
surveyed units have `NA` `index` and `rank`. The term weights used are
on attribute `weights`, as from
[`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md).
When `lower` is given, a `prob_lower` column (the unit-mean bound,
before rescaling) is added after the original columns, and the bound's
level is on attribute `P_level` (`NA` if `lower` carries no level).

## Details

Terms are computed only when their inputs are supplied. Omit `records`
to drop **S**. Omit `network` and `origin` to drop **A** and **C**.
**Dg** and **Dr** need only known populations (`occ`, or the presences
in `surveyed`) and `suitability`.

**Surveyed units.** Supply `surveyed`, one sf of ground-truthed points
with a logical flag column (`occ_col`; `TRUE` = presence, `FALSE` =
confirmed absence), to take already-visited units out of the
competition. The presences are filtered out of it as the sources for
**Dg** and **Dr** (so one object serves both purposes), and every unit
the points fall in is marked `"present"` (any presence) or `"absent"`.
Surveyed units then:

- contribute no area to **C** (they stay in the routing graph, but a
  block that is already surveyed is no new survey area to assemble a day
  around);

- are left out of
  [`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md),
  so the term rescaling and the ranking are over the remaining
  *candidates* only and `rank` runs 1..N without gaps. Their `index` and
  `rank` are `NA`; their term columns are rescaled against the
  candidates' range (clamped to \\\[0,1\]\\) so they can still be
  inspected.

If every unit is surveyed there is nothing to rank: a warning is given
and every term, `index` and `rank` value is `NA`.

**Uncertainty in P.** Supply `lower`, the output of
[`suitability_lower`](https://sagesteppe.github.io/lsed/reference/suitability_lower.md),
to enter **P** as a lower confidence bound on suitability rather than
the prediction itself, so that an uncertain unit scores below an equally
suitable but certain one. **P** is then the mean of the cell bounds over
each unit (the cell value for point units), replaces `prob_col`, and
keeps **P**'s weight. Dg and Dr still use `suitability`, so the penalty
enters one term only. The `estimate` layer of `lower` must reproduce
`suitability` (on the same grid, within 1e-4 in at least 99% of sampled
cells); a mismatch is an error, as it usually means a calibrated surface
was paired with an uncalibrated SE, or the two came from different
models.

## See also

[`rank_download`](https://sagesteppe.github.io/lsed/reference/rank_download.md),
[`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# inputs acquired by the download module
inputs <- rank_download(patches, office, crs = 32613)
scored <- rank_calculate(
patches = patches,
occ = known_populations,
suitability = suitability_rast,
records = inputs$records,
network = inputs$network,
origin = inputs$origin
)
head(scored[order(scored$rank), ])

# penalise uncertain units: P from a lower bound on the raw vote fraction,
# calibrated to match the (Platt-corrected) suitability surface
lo <- suitability_lower(raw_vote_rast, raw_se_rast, level = 0.8,
transform = platt)
scored_lo <- rank_calculate(
patches = patches,
occ = known_populations,
suitability = suitability_rast,
lower = lo
)
attr(scored_lo, "P_level")
} # }
```
