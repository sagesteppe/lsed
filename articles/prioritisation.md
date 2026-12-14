# Prioritising sites for survey (RankIndex)

`lsed` turns a species-distribution prediction into an operational
survey plan. Given candidate patches (mapped survey units, or any
polygons/points) it scores each one with a **RankIndex**, a weighted
mean of rescaled terms, so a land manager can more quickly prioritise
survey work.

\\\mathrm{Rank}(x) = D_g + D_r + S + A + C \\(+\\P)\\

| Term | Meaning | Function |
|----|----|----|
| **Dg** | geographic distance to a known population | [`geo_distance()`](https://sagesteppe.github.io/lsed/reference/geo_distance.md) |
| **Dr** | resistance (cost) distance over a friction surface | [`build_resistance()`](https://sagesteppe.github.io/lsed/reference/build_resistance.md), [`cost_distance()`](https://sagesteppe.github.io/lsed/reference/cost_distance.md) |
| **S** | survey intensity (effort already spent nearby) | [`survey_surface()`](https://sagesteppe.github.io/lsed/reference/survey_surface.md) |
| **A** | accessibility: travel time from the field office | [`accessibility()`](https://sagesteppe.github.io/lsed/reference/accessibility.md) |
| **C** | complementarity: can a day’s work be assembled nearby | [`complementarity()`](https://sagesteppe.github.io/lsed/reference/complementarity.md) |
| **P** | the patch’s own predicted suitability | from SDM outputs |

Each term is rescaled from `[0, 1]`, and oriented, then combined by
[`rank_index()`](https://sagesteppe.github.io/lsed/reference/rank_index.md)
so higher scores are the *higher priority* sites.  
You can compute the terms yourself, or let
[`rank_calculate()`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
assemble all of them from a handful of inputs.

DCA provides a framework for considering the utility of a statistical
model in decision making. However, it does not offer full guidance on
*how* to go about implementing a model across the landscape. Here we
formalise a framework for prioritising site visits and ground truthing,
based on biogeography, landscale ecology, and operational
considerations.

``` r

library(lsed)
library(terra) ## raster surfaces
library(sf)    ## vector geometries
set.seed(1)    ## reproducibility
```

## A toy landscape

We fabricate the inputs a real run would read from disk: a predicted
suitability surface, a few candidate patches (with an area column for
**C** and a suitability column for **P**), and the known populations
that anchor **Dg** / **Dr**.

``` r

crs <- "EPSG:3857"
mk <- function(x, y, s = 60) {
  sf::st_polygon(list(rbind(c(x, y), c(x + s, y), c(x + s, y + s),
                            c(x, y + s), c(x, y))))
}

suitability <- terra::rast(terra::ext(0, 1000, 0, 1000), resolution = 50, crs = crs)
terra::values(suitability) <- runif(terra::ncell(suitability))

patches <- sf::st_sf(
  acres     = c(10, 20, 30, 40),
  prob_mean = c(0.2, 0.4, 0.6, 0.8),
  geometry  = sf::st_sfc(mk(100, 100), mk(300, 300), mk(600, 600), mk(800, 200),
                         crs = crs))

occ <- sf::st_sf(geometry = sf::st_sfc(sf::st_point(c(150, 150)),
                                       sf::st_point(c(850, 850)), crs = crs))
```

Models predict on pixels. Crews run on patches. Using the `patches`
function we define reasonably sized patches for survey work. It has
multiple tunable parameters; with delta and max area giving the largest
effects. These can be swapped for other units you utilise for decisions.

## The one-call route: `rank_calculate()`

[`rank_calculate()`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
computes every term it has the inputs for and combines them. Supply only
`patches`, `occ` and `suitability` and you get **Dg**, **Dr** and **P**;
add a road/trail `network` and an `origin` for **A** / **C**; add
`records` for **S**.

``` r

# a minimal road + trail network and a field-office origin
network <- sf::st_sf(
  class = c("road", "trail"), highway = c("primary", "path"),
  geometry = sf::st_sfc(
    sf::st_linestring(rbind(c(0, 0), c(1000, 0))),
    sf::st_linestring(rbind(c(0, 0), c(900, 900))), crs = crs))
origin <- sf::st_sf(geometry = sf::st_sfc(sf::st_point(c(0, 0)), crs = crs))
```

``` r
ranked <- rank_calculate(
  patches, occ = occ, suitability = suitability,
  network = network, origin = origin,
  agg = 1, area_col = "acres", prob_col = "prob_mean")

sf::st_drop_geometry(ranked)
  acres prob_mean        Dg        Dr         A         C         P     index
1    10       0.2 1.0000000 1.0000000 1.0000000 1.0000000 0.0000000 0.8000000
2    20       0.4 0.6405422 0.6375938 0.6000000 0.4789095 0.3333333 0.5380758
3    30       0.6 0.5207229 0.5931203 0.0000000 0.0000000 0.6666667 0.3561020
4    40       0.8 0.0000000 0.0000000 0.6724953 1.0000000 1.0000000 0.5344991
  rank
1    1
2    2
3    4
4    3
```

### Penalising uncertain predictions in P

By default **P** is the unit’s mean predicted suitability. That treats
two units with the same prediction as equal, even when the model is
confident about one and unsure about the other. If your model also gives
a standard error (SE) for each cell (e.g. `ranger`’s
`predict(type = "se")`, the SD across bootstrap or ensemble members, or
a GLM/GAM `se.fit`),
[`suitability_lower()`](https://sagesteppe.github.io/lsed/reference/suitability_lower.md)
turns the prediction and SE into a one-sided lower confidence bound,
cell by cell. Pass that to
[`rank_calculate()`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
as `lower` and **P** becomes the unit mean of the bound, so the less
certain unit scores lower.

``` r
# a toy SE: uncertainty grows from west to east
se <- terra::init(suitability, "x") / 1000 * 0.15

lo <- suitability_lower(suitability, se, level = 0.8)  # 20th percentile
lo
class       : SpatRaster
size        : 20, 20, 2  (nrow, ncol, nlyr)
resolution  : 50, 50  (x, y)
extent      : 0, 1000, 0, 1000  (xmin, xmax, ymin, ymax)
coord. ref. : WGS 84 / Pseudo-Mercator (EPSG:3857)
source(s)   : memory
names       : estimate, lower
min values  : 0.013078,     0
max values  : 0.996077,     1

# unit means of the prediction and of its lower bound
p <- terra::extract(lo, terra::vect(patches), fun = mean, ID = FALSE)
p$rank_estimate <- rank(-p$estimate)
p$rank_lower    <- rank(-p$lower)
round(p, 3)
  estimate lower rank_estimate rank_lower
1    0.542 0.526             1          1
2    0.064 0.023             4          3
3    0.329 0.247             2          2
4    0.083 0.002             3          4
```

Units 2 and 4 swap places. Unit 4’s prediction is slightly higher, but
it sits in the uncertain east, so its bound falls below unit 2’s. To
rank on the bound, pass it to
[`rank_calculate()`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
as `lower`:

``` r
ranked_lo <- rank_calculate(
  patches, occ = occ, suitability = suitability,
  network = network, origin = origin, lower = lo,
  agg = 1, area_col = "acres")

sf::st_drop_geometry(ranked_lo)
  acres prob_mean  prob_lower        Dg        Dr         A         C
1    10       0.2 0.526348919 1.0000000 1.0000000 1.0000000 1.0000000
2    20       0.4 0.023387468 0.6405422 0.6375938 0.6000000 0.4789095
3    30       0.6 0.247046623 0.5207229 0.5931203 0.0000000 0.0000000
4    40       0.8 0.001647191 0.0000000 0.0000000 0.6724953 1.0000000
           P     index rank
1 1.00000000 1.0000000    1
2 0.04143359 0.4796958    2
3 0.46769320 0.3163073    4
4 0.00000000 0.3344991    3
```

Some practical points:

- **Only P changes.** **Dg** and **Dr** still use `suitability`, so the
  uncertainty penalty counts once, not three times. **P** keeps its
  weight.
- **Bound per cell, then average.** Errors in neighbouring cells are
  strongly correlated. Averaging the cell bounds keeps the penalty from
  shrinking as units get larger.
- **Match the prediction and the SE.** If the surface you rank on is
  calibrated (Platt, isotonic, a prevalence shift), give
  [`suitability_lower()`](https://sagesteppe.github.io/lsed/reference/suitability_lower.md)
  the *uncalibrated* prediction and SE, and pass the calibration as
  `transform`.
  [`rank_calculate()`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
  checks that the bound’s `estimate` layer reproduces `suitability` and
  stops if it doesn’t. A mismatch usually means a calibrated surface was
  paired with an uncalibrated SE, or the two came from different models.
- **Link-scale models.** For a GLM or GAM, pass the linear predictor and
  its link-scale SE with `scale = "link"`. The bound is taken on the
  link scale and then mapped back with `plogis` (or your own
  `transform`).
- **`level` is nominal.** An SE usually captures only part of the
  uncertainty (e.g. a forest’s resampling variability, not
  model-structure error). Compare levels within one surface, not across
  models.

## The terms one at a time

When you want to inspect or re-weight a single term, build it directly.
Each returns a surface (sample it at the patch centroids) or a per-patch
vector.

``` r

# Dg: geographic distance (near = high)
dg <- geo_distance(occ, suitability, invert = TRUE)

# Dr: resistance distance over an inverted-suitability friction
fric <- build_resistance(suitability, habitat = 1 - suitability)
dr   <- cost_distance(fric, occ, template = suitability, invert = TRUE)

# A / C: travel on the network, patches become graph nodes
acc  <- accessibility(network, patches, origins = origin)
comp <- complementarity(acc$net, acc$patch_nodes, areas = patches$acres)
```

## Combining and re-weighting

[`rank_index()`](https://sagesteppe.github.io/lsed/reference/rank_index.md)
takes named per-patch term vectors (equal length, same order) and
returns the rescaled columns plus `index` and `rank`. Pass `weights` to
emphasise a term.

``` r
rank_index(
  Dg = c(0.1, 0.4, 0.8, 0.5),
  A  = c(0.9, 0.6, 0.2, 0.7),
  weights = c(A = 2)        # accessibility counts double
)
         Dg         A     index rank
1 0.0000000 1.0000000 0.6666667    1
2 0.4285714 0.5714286 0.5238095    3
3 1.0000000 0.0000000 0.3333333    4
4 0.5714286 0.7142857 0.6666667    1
```

### Adding your own term

[`rank_index()`](https://sagesteppe.github.io/lsed/reference/rank_index.md)
isn’t limited to the six built-in terms. Any named numeric vector, one
value per unit in the same order, is rescaled, weighted and combined the
same way. That makes it easy to add local knowledge the package can’t
compute, such as a habitat-condition score from a site assessment,
land-tenure priority, or an expert’s ranking.

The one rule is orientation: **higher must mean higher priority**. If
your score runs the other way, negate it before you pass it in
(rescaling flips nothing for you).

Here we take the terms
[`rank_calculate()`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
already computed and add a habitat-condition score, where 1 is pristine
and 5 is degraded:

``` r
terms <- sf::st_drop_geometry(ranked)[, c("Dg", "Dr", "A", "C", "P")]
condition <- c(1, 4, 2, 5)   # 1 = pristine, 5 = degraded

rank_index(
  terms,                                  # the built-in terms, as a data.frame
  Hab = -condition,                       # negated: pristine is high priority
  weights = c(Hab = 1.5)
)
         Dg        Dr         A         C         P  Hab     index rank
1 1.0000000 1.0000000 1.0000000 1.0000000 0.0000000 1.00 0.8461538    1
2 0.6405422 0.6375938 0.6000000 0.4789095 0.3333333 0.25 0.4715968    2
3 0.5207229 0.5931203 0.0000000 0.0000000 0.6666667 0.75 0.4470015    3
4 0.0000000 0.0000000 0.6724953 1.0000000 1.0000000 0.00 0.4111531    4
```

Avoid naming a term `index` or `rank` (they’re output columns), or
`weights` or `rescale` (R will take them as those arguments).

## Acquiring the inputs (GBIF + OSM)

In practice the records and road+trail network come from external APIs.
[`rank_download()`](https://sagesteppe.github.io/lsed/reference/rank_download.md)
requests the GBIF bulk download, fetches the OSM network while GBIF
prepares it, then collects the finished GBIF archive. These need a GBIF
account and a network connection, so they are shown but not run here.

``` r

inputs <- rank_download(
  patches, origin = c(-105.3, 40.0),   # lon/lat field office
  taxon_key = 7707728,                 # Tracheophyta
  gbif_path = "data/gbif_records.gpkg",
  osm_path  = "data/osm_network.gpkg")

ranked <- rank_calculate(
  patches, occ = occ, suitability = suitability,
  records = inputs$records, network = inputs$network, origin = inputs$origin)
```

Calculating the survey intensity term requires a GBIF account, and is
accessed via rgbif. See
[here](https://docs.ropensci.org/rgbif/articles/rgbif.html) for details
on setting up a gbif account (it’s about a five minute process).

Our OSM access function is hand rolled in this package. We endeavoured
to make it as light on their server as possible. Please carefully
consider your landscape, and needs before download.

By default we persist all OSM data to disk. Please do not delete it and
re-download (reduce, reuse, recyle).

## See also

- [`vignette("lsed")`](https://sagesteppe.github.io/lsed/articles/lsed.md)
  for the prevalence-corrected evaluation (DCA) side of the package.
