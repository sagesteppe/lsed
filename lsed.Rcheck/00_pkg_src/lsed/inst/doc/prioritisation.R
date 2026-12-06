## ----include = FALSE----------------------------------------------------------
knitr::opts_chunk$set(
  collapse = TRUE, comment = "",
  fig.align = "center", fig.width = 7.5, fig.height = 4.6, dpi = 120
)

# The toy landscape below needs these; the acquisition section (GBIF / OSM) is
# shown but never evaluated, so no account or network call happens at build time.
have <- all(vapply(c("terra", "sf", "sfnetworks", "igraph"),
                   requireNamespace, logical(1), quietly = TRUE))
knitr::opts_chunk$set(eval = have)

## ----setup, message = FALSE, warning = FALSE----------------------------------
library(lsed)
library(terra) ## raster surfaces
library(sf)    ## vector geometries
set.seed(1)    ## reproducibility

## ----toy-landscape------------------------------------------------------------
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

## ----network------------------------------------------------------------------
# a minimal road + trail network and a field-office origin
network <- sf::st_sf(
  class = c("road", "trail"), highway = c("primary", "path"),
  geometry = sf::st_sfc(
    sf::st_linestring(rbind(c(0, 0), c(1000, 0))),
    sf::st_linestring(rbind(c(0, 0), c(900, 900))), crs = crs))
origin <- sf::st_sf(geometry = sf::st_sfc(sf::st_point(c(0, 0)), crs = crs))

## ----rank-calculate-----------------------------------------------------------
ranked <- rank_calculate(
  patches, occ = occ, suitability = suitability,
  network = network, origin = origin,
  agg = 1, area_col = "acres", prob_col = "prob_mean")

sf::st_drop_geometry(ranked)

## ----terms, eval = FALSE------------------------------------------------------
# # Dg: geographic distance (near = high)
# dg <- geo_distance(occ, suitability, invert = TRUE)
# 
# # Dr: resistance distance over an inverted-suitability friction
# fric <- build_resistance(suitability, habitat = 1 - suitability)
# dr   <- cost_distance(fric, occ, template = suitability, invert = TRUE)
# 
# # A / C: travel on the network, patches become graph nodes
# acc  <- accessibility(network, patches, origins = origin)
# comp <- complementarity(acc$net, acc$patch_nodes, areas = patches$acres)

## ----rank-index---------------------------------------------------------------
rank_index(
  Dg = c(0.1, 0.4, 0.8, 0.5),
  A  = c(0.9, 0.6, 0.2, 0.7),
  weights = c(A = 2)        # accessibility counts double
)

## ----acquisition, eval = FALSE------------------------------------------------
# inputs <- rank_download(
#   patches, origin = c(-105.3, 40.0),   # lon/lat field office
#   taxon_key = 7707728,                 # Tracheophyta
#   gbif_path = "data/gbif_records.gpkg",
#   osm_path  = "data/osm_network.gpkg")
# 
# ranked <- rank_calculate(
#   patches, occ = occ, suitability = suitability,
#   records = inputs$records, network = inputs$network, origin = inputs$origin)

