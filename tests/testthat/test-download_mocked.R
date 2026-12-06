skip_if_not_installed("sf")
skip_if_not_installed("rgbif")
skip_if_not_installed("httr2")

# Offline coverage of the network-bound download functions: GBIF (rgbif) and
# Overpass (httr2) are mocked, so only our own logic runs.

pts4326 <- function() {
  sf::st_as_sf(
    data.frame(lon = c(-105.55, -105.54, -105.20), lat = c(39.05, 39.06, 39.30)),
    coords = c("lon", "lat"),
    crs = 4326
  )
}

line_sf <- function(ids, highway = "primary", cls = "road") {
  sf::st_sf(
    osm_id = ids,
    highway = highway,
    class = cls,
    geometry = sf::st_sfc(
      lapply(seq_along(ids), function(k) {
        sf::st_linestring(rbind(c(-105.5, 39 + k / 100), c(-105.4, 39 + k / 100)))
      }),
      crs = 4326
    )
  )
}

overpass_json <- function(ids = 1, highway = "primary") {
  els <- lapply(ids, function(i) {
    list(
      type = "way",
      id = i,
      tags = list(highway = highway),
      geometry = list(list(lon = 0.1, lat = 0.1 * i), list(lon = 0.2, lat = 0.1))
    )
  })
  jsonlite::toJSON(
    list(osm3s = list(timestamp_osm_base = "T0"), elements = els),
    auto_unbox = TRUE
  )
}

# --- rank_download -------------------------------------------------------------

test_that("rank_download requests GBIF, pulls OSM, then retrieves, in order", {
  calls <- character()
  recs <- structure(pts4326(), doi = "10.15468/xyz")
  local_mocked_bindings(
    gbif_request = function(...) {
      calls <<- c(calls, "request")
      "KEY"
    },
    osm_network_for = function(patches, origin, crs, ...) {
      calls <<- c(calls, "osm")
      list(network = "NET", origin = "ORG", clusters = "CL")
    },
    gbif_retrieve = function(key, path, crs) {
      calls <<- c(calls, "retrieve")
      expect_equal(key, "KEY")
      recs
    }
  )
  expect_message(
    out <- rank_download(pts4326(), c(-105.5, 39), crs = 32613),
    "Fetching OSM"
  )
  expect_equal(calls, c("request", "osm", "retrieve"))
  expect_equal(out$network, "NET")
  expect_equal(out$origin, "ORG")
  expect_equal(out$clusters, "CL")
  expect_equal(out$doi, "10.15468/xyz")
})

test_that("rank_download defaults the working CRS to the patches' CRS", {
  seen <- NULL
  local_mocked_bindings(
    gbif_request = function(...) "K",
    osm_network_for = function(patches, origin, crs, ...) {
      seen <<- crs
      list(network = NULL, origin = NULL, clusters = NULL)
    },
    gbif_retrieve = function(key, path, crs) structure(pts4326(), doi = NA)
  )
  suppressMessages(rank_download(pts4326(), c(0, 0)))
  expect_equal(seen, sf::st_crs(4326))
})

# --- gbif_records --------------------------------------------------------------

test_that("gbif_records(count_only) sums the per-basis counts", {
  seen <- list()
  local_mocked_bindings(
    occ_search = function(...) {
      a <- list(...)
      seen[[length(seen) + 1]] <<- a
      list(meta = list(count = 5))
    },
    .package = "rgbif"
  )
  n <- gbif_records(
    c(0, 0, 1, 1),
    count_only = TRUE,
    year_from = 2000,
    coord_uncertainty_max = 100
  )
  expect_equal(n, 10L)
  expect_length(seen, 2L)
  expect_match(seen[[1]]$year, "^2000,")
  expect_equal(seen[[1]]$coordinateUncertaintyInMeters, "0,100")
})

test_that("gbif_records(count_only) copes with no filters and NULL counts", {
  seen <- NULL
  local_mocked_bindings(
    occ_search = function(...) {
      seen <<- list(...)
      list(meta = list())
    },
    .package = "rgbif"
  )
  n <- gbif_records(
    c(0, 0, 1, 1),
    count_only = TRUE,
    year_from = NA,
    basis = "PRESERVED_SPECIMEN"
  )
  expect_equal(n, 0L)
  expect_null(seen$year)
  expect_null(seen$coordinateUncertaintyInMeters)
})

test_that("gbif_records resolves the output CRS: explicit, source, default", {
  got <- list()
  local_mocked_bindings(
    gbif_request = function(...) "K",
    gbif_retrieve = function(key, path, download_dir, crs, poll) {
      got[[length(got) + 1]] <<- crs
      "done"
    }
  )
  expect_equal(gbif_records(c(0, 0, 1, 1), crs = 32613, user = "u"), "done")
  gbif_records(pts4326(), user = "u") # source CRS carried
  gbif_records(c(0, 0, 1, 1), user = "u") # numeric: lon/lat default
  expect_equal(got[[1]], sf::st_crs(32613))
  expect_equal(got[[2]], sf::st_crs(4326))
  expect_equal(got[[3]], sf::st_crs(4326))
})

# --- gbif_request --------------------------------------------------------------

test_that("gbif_request builds the predicate list and returns the key", {
  captured <- NULL
  local_mocked_bindings(
    occ_download = function(...) {
      captured <<- list(...)
      "0001-KEY"
    },
    .package = "rgbif"
  )
  expect_message(
    key <- gbif_request(
      c(0, 0, 1, 1),
      year_from = 2000,
      coord_uncertainty_max = 50,
      user = "u",
      pwd = "p",
      email = "e@x.org"
    ),
    "0001-KEY"
  )
  expect_equal(key, "0001-KEY")
  expect_equal(captured$user, "u")
  expect_equal(captured$format, "SIMPLE_CSV")
  # taxon, coord, basis, within, year, uncertainty
  expect_length(Filter(function(x) inherits(x, "occ_predicate") ||
    inherits(x, "occ_predicate_list"), captured), 6L)
})

test_that("gbif_request omits the optional year and uncertainty predicates", {
  captured <- NULL
  local_mocked_bindings(
    occ_download = function(...) {
      captured <<- list(...)
      "K"
    },
    .package = "rgbif"
  )
  suppressMessages(gbif_request(
    c(0, 0, 1, 1),
    year_from = NA,
    user = "u",
    pwd = "p",
    email = "e"
  ))
  n_pred <- sum(vapply(
    captured,
    function(x) inherits(x, c("occ_predicate", "occ_predicate_list")),
    logical(1)
  ))
  expect_equal(n_pred, 4L)
})

# --- gbif_retrieve -------------------------------------------------------------

mock_gbif_download <- function(occ) {
  local_mocked_bindings(
    occ_download_wait = function(...) invisible(NULL),
    occ_download_get = function(key, path, overwrite) file.path(path, "x.zip"),
    occ_download_import = function(zf) occ,
    .package = "rgbif",
    .env = parent.frame()
  )
}

test_that("gbif_retrieve writes a GeoPackage and carries path + DOI", {
  occ <- data.frame(
    decimalLongitude = c(-105.5, -105.4),
    decimalLatitude = c(39.1, 39.2),
    speciesKey = c(1, 2),
    species = c("a", "b")
  )
  mock_gbif_download(occ)
  dir <- withr::local_tempdir()
  key <- structure("K", doi = "10.15468/abc")
  p <- file.path(dir, "sub", "recs.gpkg")
  expect_message(
    res <- gbif_retrieve(key, path = p, crs = 32613),
    "DOI: 10.15468/abc"
  )
  expect_true(file.exists(p))
  expect_equal(nrow(res), 2L)
  expect_equal(attr(res, "doi"), "10.15468/abc")
  expect_equal(attr(res, "path"), p)
  expect_equal(sf::st_crs(res), sf::st_crs(32613))
})

test_that("gbif_retrieve defaults to the working directory and tolerates no DOI", {
  occ <- data.frame(
    decimalLongitude = 10,
    decimalLatitude = 40,
    speciesKey = 1
  )
  mock_gbif_download(occ)
  withr::local_dir(withr::local_tempdir())
  res <- suppressMessages(gbif_retrieve("plain-key"))
  expect_true(file.exists("gbif_records.gpkg"))
  expect_true(is.na(attr(res, "doi")))
  expect_equal(sf::st_crs(res), sf::st_crs(4326))
})

# --- cluster_patches -----------------------------------------------------------

test_that("cluster_patches groups nearby points and separates distant ones", {
  cl <- cluster_patches(pts4326(), eps_km = 5, crs = 32613)
  expect_equal(nrow(cl), 3L)
  expect_equal(cl$cluster[1], cl$cluster[2])
  expect_false(cl$cluster[3] == cl$cluster[1])
  expect_equal(sf::st_crs(cl), sf::st_crs(32613))
  # no crs -> uses input CRS (works on polygons too)
  poly <- sf::st_buffer(sf::st_transform(pts4326(), 32613), 100)
  expect_equal(length(unique(cluster_patches(poly, 5)$cluster)), 2L)
})

# --- osm_access (Overpass mocked) ----------------------------------------------

mock_overpass <- function(body_fn, env = parent.frame()) {
  httr2::local_mocked_responses(
    function(req) {
      httr2::response(
        status_code = 200,
        headers = list(`Content-Type` = "application/json"),
        body = charToRaw(as.character(body_fn(req)))
      )
    },
    env = env
  )
}

test_that("osm_access fetches, writes, caches tiles and reprojects", {
  n_req <- 0L
  mock_overpass(function(req) {
    n_req <<- n_req + 1L
    overpass_json(ids = n_req)
  })
  dir <- withr::local_tempdir()
  p <- file.path(dir, "net.gpkg")
  expect_message(
    net <- osm_access(
      c(0, 0, 1, 1),
      crs = 32631,
      trails = character(0),
      roads = "primary",
      path = p,
      tiles = 2L,
      pause = 0.01,
      contact = "me@example.org"
    ),
    "osm_access: "
  )
  expect_equal(n_req, 4L)
  expect_equal(nrow(net), 4L)
  expect_true(file.exists(p))
  expect_equal(attr(net, "timestamp"), "T0")
  expect_equal(sf::st_crs(net), sf::st_crs(32631))
  expect_length(list.files(file.path(dir, "net_tiles")), 4L)

  # re-run: every tile is read from the cache, no requests
  net2 <- suppressMessages(osm_access(
    c(0, 0, 1, 1),
    roads = "primary",
    trails = character(0),
    path = p,
    tiles = 2L
  ))
  expect_equal(n_req, 4L)
  expect_equal(nrow(net2), 4L)

  # overwrite = TRUE refetches
  suppressMessages(osm_access(
    c(0, 0, 1, 1),
    roads = "primary",
    trails = character(0),
    path = p,
    tiles = 2L,
    overwrite = TRUE,
    pause = 0.01
  ))
  expect_equal(n_req, 8L)
})

test_that("osm_access dedupes ways shared across tile seams", {
  mock_overpass(function(req) overpass_json(ids = 7))
  dir <- withr::local_tempdir()
  net <- suppressMessages(osm_access(
    c(0, 0, 1, 1),
    roads = "primary",
    trails = character(0),
    path = file.path(dir, "n.gpkg"),
    tiles = 2L,
    pause = 0.01
  ))
  expect_equal(nrow(net), 1L)
})

test_that("osm_access warns on an empty result and defaults path to getwd", {
  mock_overpass(function(req) {
    '{"osm3s":{"timestamp_osm_base":"T1"},"elements":[]}'
  })
  withr::local_dir(withr::local_tempdir())
  warns <- character()
  net <- withCallingHandlers(
    suppressMessages(osm_access(
      pts4326(),
      roads = "primary",
      trails = character(0),
      pause = 0.01
    )),
    warning = function(w) {
      warns <<- c(warns, conditionMessage(w))
      invokeRestart("muffleWarning") # sf's empty-bbox min/max noise included
    }
  )
  expect_true(any(grepl("no highways", warns)))
  expect_equal(nrow(net), 0L)
  expect_true(file.exists("osm_access.gpkg"))
})

test_that("osm_access skips tiles fully inside the exclude geometry", {
  n_req <- 0L
  mock_overpass(function(req) {
    n_req <<- n_req + 1L
    overpass_json(ids = n_req)
  })
  dir <- withr::local_tempdir()
  excl <- sf::st_as_sfc(sf::st_bbox(
    c(xmin = -0.1, ymin = -0.1, xmax = 0.6, ymax = 1.1),
    crs = 4326
  ))
  net <- suppressMessages(osm_access(
    c(0, 0, 1, 1),
    roads = "primary",
    trails = character(0),
    path = file.path(dir, "n.gpkg"),
    tiles = 2L,
    exclude = excl,
    pause = 0.01
  ))
  # left column (2 of 4 tiles) excluded
  expect_equal(n_req, 2L)
  expect_equal(nrow(net), 2L)
})

# --- osm_network_for -----------------------------------------------------------

test_that("osm_network_for merges cluster + connective pulls (numeric origin)", {
  calls <- list()
  local_mocked_bindings(
    osm_access = function(bbox, ...) {
      a <- list(...)
      calls[[length(calls) + 1]] <<- a
      k <- length(calls)
      out <- sf::st_transform(line_sf(paste0("w", k, "_", 1:2)), a$crs)
      structure(out, path = a$path)
    },
    contract_network = function(net) net
  )
  dir <- withr::local_tempdir()
  p <- file.path(dir, "net.gpkg")
  pts <- sf::st_transform(pts4326(), 32613)
  expect_message(
    res <- osm_network_for(pts, c(-105.52, 39.02), path = p),
    "osm_network_for: .*contracted"
  )
  # 2 clusters + 1 connective pull
  expect_length(calls, 3L)
  expect_equal(calls[[3]]$trails, character(0))
  expect_false(is.null(calls[[3]]$exclude))
  expect_equal(nrow(res$network), 6L)
  expect_equal(res$clusters$cluster, c(1, 1, 2))
  expect_equal(sf::st_crs(res$origin), sf::st_crs(32613))
  expect_equal(attr(res, "path"), p)
  expect_true(file.exists(p))
})

test_that("osm_network_for accepts an sf origin, explicit tiles, no contraction", {
  calls <- list()
  contracted <- FALSE
  local_mocked_bindings(
    osm_access = function(bbox, ...) {
      a <- list(...)
      calls[[length(calls) + 1]] <<- a
      sf::st_transform(line_sf("same"), a$crs)
    },
    contract_network = function(net) {
      contracted <<- TRUE
      net
    }
  )
  dir <- withr::local_tempdir()
  org <- sf::st_as_sf(sf::st_sfc(sf::st_point(c(-105.52, 39.02)), crs = 4326))
  res <- suppressMessages(osm_network_for(
    pts4326(),
    org,
    crs = 32613,
    tiles_connect = 3L,
    contract = FALSE,
    path = file.path(dir, "n.gpkg"),
    local_tile_km = 1
  ))
  expect_false(contracted)
  expect_equal(calls[[length(calls)]]$tiles, 3L)
  # every pull returned the same osm_id -> deduped to one
  expect_equal(nrow(res$network), 1L)
  expect_equal(sf::st_crs(res$origin), sf::st_crs(32613))
  # a finer local tile size splits the cluster boxes
  expect_gt(calls[[1]]$tiles, 1L)
})

test_that("osm_network_for defaults path/cache to the working directory", {
  local_mocked_bindings(
    osm_access = function(bbox, ...) {
      sf::st_transform(line_sf("a"), list(...)$crs)
    },
    contract_network = function(net) net
  )
  withr::local_dir(withr::local_tempdir())
  res <- suppressMessages(osm_network_for(
    sf::st_transform(pts4326(), 32613),
    c(-105.5, 39)
  ))
  expect_true(file.exists("osm_network_for.gpkg"))
  expect_true(dir.exists("osm_network_for_cache"))
  expect_equal(attr(res, "path"), file.path(getwd(), "osm_network_for.gpkg"))
})
