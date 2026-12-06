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
  occ,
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
  weights = NULL
)
```

## Arguments

- patches:

  sf units to score (polygons or points). They must carry `area_col` for
  **C**.

- occ:

  Known-population points (sf or `SpatVector`). They are the sources for
  **Dg** and **Dr**.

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

## Value

`patches` with the rescaled term columns, `index` and `rank` appended
(an sf).

## Details

Terms are computed only when their inputs are supplied. Omit `records`
to drop **S**. Omit `network` and `origin` to drop **A** and **C**.
**Dg** and **Dr** need only `occ` and `suitability`.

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
} # }
```
