pkgname <- "lsed"
source(file.path(R.home("share"), "R", "examples-header.R"))
options(warn = 1)
base::assign(".ExTimings", "lsed-Ex.timings", pos = 'CheckExEnv')
base::cat("name\tuser\tsystem\telapsed\n", file=base::get(".ExTimings", pos = 'CheckExEnv'))
base::assign(".format_ptime",
function(x) {
  if(!is.na(x[4L])) x[1L] <- x[1L] + x[4L]
  if(!is.na(x[5L])) x[2L] <- x[2L] + x[5L]
  options(OutDec = '.')
  format(x[1L:3L], digits = 7L)
},
pos = 'CheckExEnv')

### * </HEADER>
library('lsed')

base::assign(".oldSearch", base::search(), pos = 'CheckExEnv')
base::assign(".old_wd", base::getwd(), pos = 'CheckExEnv')
cleanEx()
nameEx("accessibility")
### * accessibility

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: accessibility
### Title: Accessibility of units over the network (A)
### Aliases: accessibility

### ** Examples

## Not run: 
##D lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
##D units <- sf::st_as_sf(
##D   data.frame(lon = c(-105.55, -105.50), lat = c(39.05, 39.10)),
##D   coords = c("lon", "lat"), crs = 4326
##D )
##D office <- sf::st_as_sf(
##D   data.frame(lon = -105.52, lat = 39.02),
##D   coords = c("lon", "lat"), crs = 4326
##D )
##D acc <- accessibility(lines, units, origins = office)
##D acc$patches[, c("access_hr", "A")]
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("accessibility", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("ap_binormal")
### * ap_binormal

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: ap_binormal
### Title: Average precision of an equal-variance binormal ROC at a
###   prevalence
### Aliases: ap_binormal

### ** Examples

# average precision implied by a binormal ROC (separation mu = 1.5) at 5% prevalence
ap_binormal(mu = 1.5, pi = 0.05)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("ap_binormal", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("ap_pointwise")
### * ap_pointwise

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: ap_pointwise
### Title: Exact per-point average precision (PR-AUC) at a target
###   prevalence
### Aliases: ap_pointwise

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
# average precision re-priced to a 5% landscape prevalence
ap_pointwise(truth, prob, pi = 0.05)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("ap_pointwise", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("ap_scalar_to_prev")
### * ap_scalar_to_prev

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: ap_scalar_to_prev
### Title: Correct a scalar PR-AUC from its design prevalence to a target
###   prevalence
### Aliases: ap_scalar_to_prev

### ** Examples

# re-price a reported PR-AUC of 0.60 (measured at 40% prevalence) to 5%
ap_scalar_to_prev(pr_auc = 0.60, pi0 = 0.40, pi_target = 0.05)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("ap_scalar_to_prev", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("build_network")
### * build_network

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: build_network
### Title: Build a travel-time graph from road/trail linestrings
### Aliases: build_network
### Keywords: internal

### ** Examples

## Not run: 
##D lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
##D net <- build_network(lines) # undirected igraph, edge weights in hours
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("build_network", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("build_resistance")
### * build_resistance

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: build_resistance
### Title: Build an isotropic resistance (friction) surface
### Aliases: build_resistance

### ** Examples

## No test: 
template <- terra::rast(
  nrows = 20, ncols = 20, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
set.seed(1)
suit <- terra::setValues(template, runif(terra::ncell(template)))
tri  <- terra::setValues(template, runif(terra::ncell(template), 0, 50))
# inverted suitability -> movement through good habitat is cheap
res <- build_resistance(template, habitat = 1 - suit, tri = tri)
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("build_resistance", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("clamp")
### * clamp

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: clamp
### Title: Clamp probabilities away from 0 and 1
### Aliases: clamp

### ** Examples

clamp(c(0, 0.5, 1))   # the 0 and 1 are nudged inside (0, 1)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("clamp", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("cluster_patches")
### * cluster_patches

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: cluster_patches
### Title: Cluster units into spatial groups
### Aliases: cluster_patches

### ** Examples

## No test: 
pts <- sf::st_as_sf(
  data.frame(
    lon = c(-105.55, -105.54, -105.20),
    lat = c(39.05, 39.06, 39.30)
  ),
  coords = c("lon", "lat"), crs = 4326
)
# the two nearby points share a cluster; the far one is its own
cluster_patches(pts, eps_km = 5, crs = 32613)
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("cluster_patches", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("cluster_region_extents")
### * cluster_region_extents

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: cluster_region_extents
### Title: Cluster sources into buffered, cell-capped regions for tiled
###   cost distance
### Aliases: cluster_region_extents
### Keywords: internal

### ** Examples

## No test: 
set.seed(1)
pts <- sf::st_as_sf(
  data.frame(x = runif(20, 0, 5000), y = runif(20, 0, 5000)),
  coords = c("x", "y"), crs = 32613
)
cluster_region_extents(pts, k = 2, buffer_m = 500) # one SpatExtent per cluster
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("cluster_region_extents", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("complementarity")
### * complementarity

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: complementarity
### Title: Complementarity of units: can a day's work be assembled nearby?
###   (C)
### Aliases: complementarity

### ** Examples

## Not run: 
##D acc <- accessibility(lines, units, origins = office)
##D complementarity(
##D   net = acc$net,
##D   patch_nodes = acc$patch_nodes,
##D   areas = c(40, 60) # unit areas in acres
##D )
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("complementarity", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("contract_network")
### * contract_network

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: contract_network
### Title: Contract an OSM network to junction-to-junction edges
### Aliases: contract_network

### ** Examples

## Not run: 
##D # roads + trails pulled from OSM, collapsed to junction-to-junction edges
##D lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
##D edges <- contract_network(lines)
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("contract_network", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("cost_distance")
### * cost_distance

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: cost_distance
### Title: Resistance / accessibility distance by isotropic cost distance
###   (Dr, A)
### Aliases: cost_distance

### ** Examples

## No test: 
template <- terra::rast(
  nrows = 20, ncols = 20, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
set.seed(1)
friction <- terra::setValues(template, runif(terra::ncell(template), 1, 10))
pops <- sf::st_as_sf(
  data.frame(x = c(500, 1500), y = c(500, 1500)),
  coords = c("x", "y"), crs = 32613
)
Dr <- cost_distance(friction, pops, invert = TRUE) # accessible = high
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("cost_distance", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("cox_calibration")
### * cox_calibration

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: cox_calibration
### Title: Cox calibration intercept and slope on evaluation set
###   predictions
### Aliases: cox_calibration

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
cox_calibration(truth, prob)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("cox_calibration", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("gbif_records")
### * gbif_records

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: gbif_records
### Title: Fetch target-group occurrence records from GBIF for the
###   survey-intensity term
### Aliases: gbif_records

### ** Examples

## Not run: 
##D # lon/lat bounding box (xmin, ymin, xmax, ymax) over the Colorado Front Range
##D bb <- c(-105.6, 39.0, -105.4, 39.2)
##D 
##D # cheap preview: filtered record count, no GBIF account needed
##D gbif_records(bb, count_only = TRUE)
##D 
##D # full pull (needs GBIF_USER / GBIF_PWD / GBIF_EMAIL) to an sf of points
##D recs <- gbif_records(bb, year_from = 2000, crs = 32613)
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("gbif_records", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("gbif_request")
### * gbif_request

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: gbif_request
### Title: Request a GBIF download (non-blocking), stage 1 of 2
### Aliases: gbif_request

### ** Examples

## Not run: 
##D bb <- c(-105.6, 39.0, -105.4, 39.2)
##D key <- gbif_request(bb, year_from = 2000) # non-blocking; returns a job key
##D recs <- gbif_retrieve(key, crs = 32613) # stage 2: wait + download
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("gbif_request", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("gbif_retrieve")
### * gbif_retrieve

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: gbif_retrieve
### Title: Retrieve a requested GBIF download, stage 2 of 2
### Aliases: gbif_retrieve

### ** Examples

## Not run: 
##D key <- gbif_request(c(-105.6, 39.0, -105.4, 39.2))
##D recs <- gbif_retrieve(key, path = tempfile(fileext = ".gpkg"), crs = 32613)
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("gbif_retrieve", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("geo_distance")
### * geo_distance

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: geo_distance
### Title: Geographic distance from known populations (Dg)
### Aliases: geo_distance

### ** Examples

## No test: 
template <- terra::rast(
  nrows = 20, ncols = 20, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
pops <- sf::st_as_sf(
  data.frame(x = c(500, 1500), y = c(500, 1500)),
  coords = c("x", "y"), crs = 32613
)
Dg <- geo_distance(pops, template, invert = TRUE) # near a population = high
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("geo_distance", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("guess_record_type")
### * guess_record_type

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: guess_record_type
### Title: Guess record type from a dataset / origin column
### Aliases: guess_record_type

### ** Examples

origin <- c(
  "FIA plot network", "iNaturalist casual grade",
  "NEON vegetation structure", "herbarium specimen", NA
)
guess_record_type(origin) # "Plot" / "Opportunistic" (NA stays NA)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("guess_record_type", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("nb_binormal")
### * nb_binormal

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: nb_binormal
### Title: Best-achievable net benefit from an equal-variance binormal ROC
### Aliases: nb_binormal

### ** Examples

# best-achievable net benefit of a binormal ROC (mu = 1.5) at 5% prevalence
nb_binormal(mu = 1.5, pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("nb_binormal", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("nb_binormal_band")
### * nb_binormal_band

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: nb_binormal_band
### Title: Plausibility band for a binormal net-benefit curve from PR-AUC
###   uncertainty
### Aliases: nb_binormal_band

### ** Examples

# band from a reported PR-AUC of 0.60 +/- 0.04, measured and re-priced to 5%
nb_binormal_band(pr_auc = 0.60, pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2),
                 spread = 0.04)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("nb_binormal_band", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("nb_exact")
### * nb_exact

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: nb_exact
### Title: Net benefit of thresholded predictions at a target prevalence
### Aliases: nb_exact

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
nb_exact(truth, prob, pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("nb_exact", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("nb_exact_ci")
### * nb_exact_ci

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: nb_exact_ci
### Title: Bootstrap confidence band for the exact net-benefit curve
### Aliases: nb_exact_ci

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
nb_exact_ci(truth, prob, pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2), B = 199)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("nb_exact_ci", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("nb_treat_all")
### * nb_treat_all

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: nb_treat_all
### Title: Net benefit of the treat-all reference strategy
### Aliases: nb_treat_all

### ** Examples

nb_treat_all(pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("nb_treat_all", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("osm_access")
### * osm_access

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: osm_access
### Title: Fetch the OSM access network (roads + trails) for a domain
### Aliases: osm_access

### ** Examples

## Not run: 
##D # roads + trails for a small lon/lat bbox, reprojected to UTM 13N
##D net <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
##D table(net$class)
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("osm_access", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("osm_network_for")
### * osm_network_for

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: osm_network_for
### Title: Fetch an OSM network scoped to unit clusters, connected to an
###   origin
### Aliases: osm_network_for

### ** Examples

## Not run: 
##D pts <- sf::st_as_sf(
##D   data.frame(lon = c(-105.55, -105.50), lat = c(39.05, 39.10)),
##D   coords = c("lon", "lat"), crs = 4326
##D )
##D office <- c(-105.52, 39.02) # trip origin (lon, lat)
##D net <- osm_network_for(pts, office, crs = 32613)
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("osm_network_for", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("point_residuals")
### * point_residuals

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: point_residuals
### Title: Signed residuals between observed occurrence and predicted
###   suitability
### Aliases: point_residuals

### ** Examples

set.seed(1)
pts <- sf::st_as_sf(
  data.frame(
    lon = runif(20, -105.6, -105.5), lat = runif(20, 39.0, 39.1),
    observed = rbinom(20, 1, 0.3), p = runif(20)
  ),
  coords = c("lon", "lat"), crs = 4326
)
# `predicted` here is a column; it can also be a SpatRaster or a numeric vector
head(point_residuals(pts, observed = "observed", predicted = "p"))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("point_residuals", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("pr_auc")
### * pr_auc

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: pr_auc
### Title: Reported precision-recall AUC (average precision) at the sample
###   prevalence
### Aliases: pr_auc

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
pr_auc(truth, prob)   # average precision at the sample's own prevalence



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("pr_auc", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("pr_curve_binormal")
### * pr_curve_binormal

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: pr_curve_binormal
### Title: Reconstructed precision-recall curve from a binormal ROC at a
###   prevalence
### Aliases: pr_curve_binormal

### ** Examples

head(pr_curve_binormal(mu = 1.5, pi = 0.05))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("pr_curve_binormal", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("pr_curve_exact")
### * pr_curve_exact

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: pr_curve_exact
### Title: Exact precision-recall curve at a target prevalence
### Aliases: pr_curve_exact

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
head(pr_curve_exact(truth, prob, pi = 0.05))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("pr_curve_exact", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("rank_calculate")
### * rank_calculate

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: rank_calculate
### Title: Score units from the downloaded inputs (calculate module)
### Aliases: rank_calculate

### ** Examples

## Not run: 
##D # inputs acquired by the download module
##D inputs <- rank_download(patches, office, crs = 32613)
##D scored <- rank_calculate(
##D   patches = patches,
##D   occ = known_populations,
##D   suitability = suitability_rast,
##D   records = inputs$records,
##D   network = inputs$network,
##D   origin = inputs$origin
##D )
##D head(scored[order(scored$rank), ])
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("rank_calculate", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("rank_download")
### * rank_download

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: rank_download
### Title: Acquire every external input for the unit ranking (download
###   module)
### Aliases: rank_download

### ** Examples

## Not run: 
##D pts <- sf::st_as_sf(
##D   data.frame(lon = c(-105.55, -105.50), lat = c(39.05, 39.10)),
##D   coords = c("lon", "lat"), crs = 4326
##D )
##D office <- c(-105.52, 39.02) # trip origin (lon, lat)
##D # pulls GBIF records + the OSM network in parallel; writes both GeoPackages
##D inputs <- rank_download(pts, office, crs = 32613)
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("rank_download", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("rank_index")
### * rank_index

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: rank_index
### Title: Combine the RankIndex terms into a priority score
### Aliases: rank_index

### ** Examples

set.seed(1)
P  <- runif(6) # model suitability
Dg <- runif(6) # geographic-distance term
A  <- runif(6) # accessibility term
rank_index(P = P, Dg = Dg, A = A) # equal-weight combined priority

# up-weight accessibility; a unit missing a term is scored on the rest
Dg[2] <- NA
rank_index(P = P, Dg = Dg, A = A, weights = c(A = 2))



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("rank_index", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("recalibrate_to_prevalence")
### * recalibrate_to_prevalence

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: recalibrate_to_prevalence
### Title: Recalibrate predicted probabilities to a target prevalence
###   (logit shift)
### Aliases: recalibrate_to_prevalence

### ** Examples

prob <- c(0.2, 0.4, 0.6, 0.8)
# shift predictions made at 40% prevalence down to a 5% landscape prevalence
recalibrate_to_prevalence(prob, p_obs = 0.4, pi = 0.05)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("recalibrate_to_prevalence", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("reduce_spatial_bias")
### * reduce_spatial_bias

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: reduce_spatial_bias
### Title: Residual-kriging bias correction of a prediction raster, end to
###   end
### Aliases: reduce_spatial_bias

### ** Examples

## No test: 
# Kriging needs metric distances, so work in a planar projected CRS (UTM 13N,
# metres) rather than lon/lat. Points carry a spatially-structured residual
# (as produced by point_residuals), here on a 1 km grid.
g <- expand.grid(x = seq(0, 900, 100), y = seq(0, 900, 100))
d <- as.matrix(dist(g))
set.seed(1)
g$resid <- as.numeric(
  t(chol(exp(-d / 250) + diag(0.02, nrow(g)))) %*% rnorm(nrow(g))
)
pts <- sf::st_as_sf(g, coords = c("x", "y"), crs = 32613)

# a coarse prediction raster to correct, in the same planar CRS
pred <- terra::rast(terra::ext(0, 900, 0, 900), resolution = 150, crs = "EPSG:32613")
terra::values(pred) <- 0.5

res <- reduce_spatial_bias(pts, newdata = pred)
res$corrected
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("reduce_spatial_bias", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("reweight")
### * reweight

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: reweight
### Title: Prevalence case weights
### Aliases: reweight

### ** Examples

w <- reweight(c(1, 0, 0, 1), pi = 0.05)
sum(w)            # 1
sum(w[c(1, 0, 0, 1) == 1])  # 0.05



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("reweight", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("roc_auc")
### * roc_auc

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: roc_auc
### Title: ROC-AUC via the rank (Mann-Whitney) identity
### Aliases: roc_auc

### ** Examples

truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
roc_auc(truth, prob)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("roc_auc", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("survey_surface")
### * survey_surface

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: survey_surface
### Title: Build the survey-intensity surface in one call
### Aliases: survey_surface

### ** Examples

## No test: 
set.seed(1)
n <- 60
coords <- cbind(x = runif(n, 0, 2000), y = runif(n, 0, 2000))
species <- rep(c("sp_a", "sp_b"), each = n / 2)
template <- terra::rast(
  nrows = 40, ncols = 40, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
S <- survey_surface(coords, species, template = template, sigma = 150)
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("survey_surface", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("survey_units")
### * survey_units

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: survey_units
### Title: Delineate survey units end to end
### Aliases: survey_units

### ** Examples

## Not run: 
##D # needs the WhiteboxTools binary (whitebox::install_whitebox())
##D pr <- terra::rast("suitability.tif") # model probability surface
##D occ <- terra::vect("known_occurrences.gpkg") # occurrence points, same CRS
##D out <- survey_units(pr, occ, method = "band")
##D out$summary # one-row run summary
##D head(out$units) # per-unit attribute table
## End(Not run)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("survey_units", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("survey_weights")
### * survey_weights

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: survey_weights
### Title: Inverse-frequency species weights, corrected for domain clipping
### Aliases: survey_weights

### ** Examples

set.seed(1)
n <- 60
coords <- cbind(x = runif(n, 0, 2000), y = runif(n, 0, 2000))
species <- rep(c("sp_a", "sp_b"), each = n / 2)
survey_weights(coords, species) # per-species inverse-frequency weights



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("survey_weights", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
cleanEx()
nameEx("tobler_friction")
### * tobler_friction

flush(stderr()); flush(stdout())

base::assign(".ptime", proc.time(), pos = "CheckExEnv")
### Name: tobler_friction
### Title: Tobler walking-cost friction for accessibility (A)
### Aliases: tobler_friction

### ** Examples

## No test: 
dem <- terra::rast(
  nrows = 30, ncols = 30, xmin = 0, xmax = 3000, ymin = 0, ymax = 3000,
  crs = "EPSG:32613"
)
set.seed(1)
terra::values(dem) <- 1000 + 200 * runif(terra::ncell(dem))
fric <- tobler_friction(dem) # 1 / Tobler walking speed
## End(No test)



base::assign(".dptime", (proc.time() - get(".ptime", pos = "CheckExEnv")), pos = "CheckExEnv")
base::cat("tobler_friction", base::get(".format_ptime", pos = 'CheckExEnv')(get(".dptime", pos = "CheckExEnv")), "\n", file=base::get(".ExTimings", pos = 'CheckExEnv'), append=TRUE, sep="\t")
### * <FOOTER>
###
cleanEx()
options(digits = 7L)
base::cat("Time elapsed: ", proc.time() - base::get("ptime", pos = 'CheckExEnv'),"\n")
grDevices::dev.off()
###
### Local variables: ***
### mode: outline-minor ***
### outline-regexp: "\\(> \\)?### [*]+" ***
### End: ***
quit('no')
