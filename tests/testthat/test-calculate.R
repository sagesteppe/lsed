skip_if_not_installed("terra")
skip_if_not_installed("sf")
skip_if_not_installed("igraph")

crs <- "EPSG:3857"

mk_patch <- function(x, y, s = 60) {
  sf::st_polygon(list(rbind(
    c(x, y),
    c(x + s, y),
    c(x + s, y + s),
    c(x, y + s),
    c(x, y)
  )))
}

make_inputs <- function() {
  suit <- terra::rast(terra::ext(0, 1000, 0, 1000), resolution = 50, crs = crs)
  set.seed(1)
  terra::values(suit) <- runif(terra::ncell(suit))
  patches <- sf::st_sf(
    acres = c(10, 20, 30, 40),
    prob_mean = c(0.2, 0.4, 0.6, 0.8),
    geometry = sf::st_sfc(
      mk_patch(100, 100),
      mk_patch(300, 300),
      mk_patch(600, 600),
      mk_patch(800, 200),
      crs = crs
    )
  )
  occ <- sf::st_sf(
    geometry = sf::st_sfc(
      sf::st_point(c(150, 150)),
      sf::st_point(c(850, 850)),
      crs = crs
    )
  )
  list(suit = suit, patches = patches, occ = occ)
}

test_that("cluster_patches groups nearby centroids into components", {
  inp <- make_inputs()
  # 100 m: all four separate
  cc <- cluster_patches(inp$patches, eps_km = 0.1)
  expect_s3_class(cc, "sf")
  expect_true("cluster" %in% names(cc))
  expect_equal(nrow(cc), 4)
  expect_equal(length(unique(cc$cluster)), 4)
  # a huge eps merges everything into one cluster
  expect_equal(
    length(unique(cluster_patches(inp$patches, eps_km = 100)$cluster)),
    1
  )
})

test_that("rank_calculate assembles the offline terms (Dg, Dr, P) and ranks", {
  inp <- make_inputs()
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    suitability = inp$suit,
    agg = 1,
    prob_col = "prob_mean"
  )
  expect_s3_class(res, "sf")
  expect_equal(nrow(res), 4)
  # the three supplied terms plus the combined index and rank
  expect_true(all(c("Dg", "Dr", "P", "index", "rank") %in% names(res)))
  # no network/records -> A, C, S are absent
  expect_false(any(c("A", "C", "S") %in% names(res)))
  # rescaled terms are in [0, 1]; rank is a 1..n permutation
  expect_true(all(res$index >= 0 & res$index <= 1, na.rm = TRUE))
  expect_setequal(res$rank, 1:4)
})

test_that("rank_calculate adds the S term when records are supplied", {
  inp <- make_inputs()
  set.seed(2)
  rec <- sf::st_sf(
    speciesKey = rep(1L, 6),
    basisOfRecord = rep("PRESERVED_SPECIMEN", 6),
    geometry = sf::st_sfc(
      lapply(seq_len(6), function(i) {
        sf::st_point(c(200 + rnorm(1, 0, 20), 200 + rnorm(1, 0, 20)))
      }),
      crs = crs
    )
  )
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    suitability = inp$suit,
    records = rec,
    agg = 1,
    sigma = 100,
    prob_col = "prob_mean"
  )
  expect_true("S" %in% names(res))
  expect_equal(nrow(res), 4)
})

# a road + diagonal trail reaching the patches, with a field-office origin at
# (0, 0)
make_network <- function() {
  list(
    network = sf::st_sf(
      class = c("road", "trail"),
      highway = c("primary", "path"),
      geometry = sf::st_sfc(
        sf::st_linestring(rbind(c(0, 0), c(1000, 0))),
        sf::st_linestring(rbind(c(0, 0), c(900, 900))),
        crs = crs
      )
    ),
    origin = sf::st_sf(geometry = sf::st_sfc(sf::st_point(c(0, 0)), crs = crs))
  )
}

test_that("rank_calculate adds A and C on a single domain-wide graph", {
  skip_if_not_installed("sfnetworks")
  inp <- make_inputs()
  nw <- make_network()
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    suitability = inp$suit,
    network = nw$network,
    origin = nw$origin,
    agg = 1,
    area_col = "acres",
    prob_col = "prob_mean"
  )
  expect_true(all(c("A", "C") %in% names(res)))
  expect_equal(nrow(res), 4)
  expect_setequal(res$rank, 1:4)
})

test_that("rank_calculate routes A and C per cluster with cluster_eps_km", {
  skip_if_not_installed("sfnetworks")
  inp <- make_inputs()
  nw <- make_network()
  # a large eps folds all patches into one cluster, exercising the roads/trails
  # split,
  # bbox-buffer trail selection and the per-cluster run loop
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    suitability = inp$suit,
    network = nw$network,
    origin = nw$origin,
    agg = 1,
    cluster_eps_km = 100,
    cluster_buffer_m = 1500
  )
  expect_true(all(c("A", "C") %in% names(res)))
  expect_equal(nrow(res), 4)
})

test_that("rank_calculate resamples supplied resistance, coarsens with agg", {
  inp <- make_inputs()
  # uniform precomputed friction
  resist <- terra::setValues(terra::rast(inp$suit), 1)
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    suitability = inp$suit,
    resistance = resist,
    agg = 2,
    prob_col = "prob_mean"
  )
  # Dr came via the resample branch
  expect_true(all(c("Dg", "Dr", "P") %in% names(res)))
  expect_equal(nrow(res), 4)
})

test_that("rank_calculate reads suitability path, omits P without prob_col", {
  inp <- make_inputs()
  tf <- withr::local_tempfile(fileext = ".tif")
  terra::writeRaster(inp$suit, tf, overwrite = TRUE)
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    # path, not SpatRaster
    suitability = tf,
    agg = 1,
    prob_col = NULL
  )
  expect_s3_class(res, "sf")
  # prob_col = NULL drops P
  expect_false("P" %in% names(res))
  expect_true(all(c("Dg", "Dr", "index", "rank") %in% names(res)))
})

test_that("surveyed units are flagged, excluded from the ranking, and give the Dg/Dr sources", {
  inp <- make_inputs()
  # presence in patch 1, absence in patch 2 and a stray presence away from any patch
  sv <- sf::st_sf(
    occ = c(TRUE, FALSE, TRUE),
    geometry = sf::st_sfc(
      sf::st_point(c(130, 130)),
      sf::st_point(c(330, 330)),
      sf::st_point(c(850, 850)),
      crs = crs
    )
  )
  res <- rank_calculate(
    inp$patches,
    surveyed = sv,
    suitability = inp$suit,
    agg = 1,
    prob_col = "prob_mean"
  )
  expect_equal(res$status, c("present", "absent", "candidate", "candidate"))
  # candidates are ranked 1..2 without gaps; surveyed units carry no index/rank
  expect_setequal(res$rank[3:4], 1:2)
  expect_true(all(is.na(res$rank[1:2])) && all(is.na(res$index[1:2])))
  # terms stay populated and in [0, 1] for the surveyed units
  expect_true(all(!is.na(res$Dg)) && all(res$Dg >= 0 & res$Dg <= 1))
  # the same presences passed as `occ` give identical Dg
  ref <- rank_calculate(
    inp$patches,
    occ = sv[sv$occ, ],
    surveyed = sv,
    suitability = inp$suit,
    agg = 1,
    prob_col = "prob_mean"
  )
  expect_equal(res$Dg, ref$Dg)
  # a unit holding both a presence and an absence counts as present
  sv2 <- rbind(
    sv,
    sf::st_sf(occ = FALSE, geometry = sf::st_sfc(sf::st_point(c(140, 140)), crs = crs))
  )
  expect_equal(
    rank_calculate(inp$patches, surveyed = sv2, suitability = inp$suit, agg = 1)$status[1],
    "present"
  )
  expect_error(
    rank_calculate(inp$patches, surveyed = sv[, "geometry"], suitability = inp$suit),
    "presence flag"
  )
  expect_error(
    rank_calculate(inp$patches, suitability = inp$suit),
    "known populations"
  )
})

test_that("surveyed = NULL leaves the output unchanged (no status column)", {
  inp <- make_inputs()
  res <- rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit, agg = 1)
  expect_false("status" %in% names(res))
})

test_that("A and C still score on the network when units are surveyed", {
  skip_if_not_installed("sfnetworks")
  inp <- make_inputs()
  nw <- make_network()
  sv <- sf::st_sf(
    occ = c(TRUE, FALSE),
    geometry = sf::st_sfc(
      sf::st_point(c(130, 130)),
      sf::st_point(c(330, 330)),
      crs = crs
    )
  )
  args <- list(
    inp$patches,
    suitability = inp$suit,
    network = nw$network,
    origin = nw$origin,
    agg = 1,
    target_area = 35
  )
  res <- do.call(rank_calculate, c(args, list(surveyed = sv)))
  expect_true(all(c("A", "C") %in% names(res)))
  expect_equal(res$status, c("present", "absent", "candidate", "candidate"))
  expect_setequal(res$rank[3:4], 1:2)
  expect_true(all(is.finite(res$C)))
})

test_that("lower replaces P with the unit-mean bound and records the level", {
  inp <- make_inputs()
  se <- inp$suit * 0 + 0.05
  lo <- suitability_lower(inp$suit, se, level = 0.8)
  res <- rank_calculate(
    inp$patches,
    occ = inp$occ,
    suitability = inp$suit,
    agg = 1,
    lower = lo
  )
  ref <- terra::extract(
    lo[["lower"]], terra::vect(inp$patches),
    fun = mean, na.rm = TRUE, ID = FALSE
  )[[1]]
  expect_equal(res$prob_lower, ref)
  # P is the rescaled bound, not the rescaled prob_mean
  expect_equal(res$P, (ref - min(ref)) / diff(range(ref)))
  expect_equal(attr(res, "P_level"), 0.8)
  # Dg and Dr still use the suitability surface itself
  base <- rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit,
                         agg = 1)
  expect_equal(res$Dg, base$Dg)
  expect_equal(res$Dr, base$Dr)
  # P keeps its weight name
  expect_no_error(rank_calculate(
    inp$patches, occ = inp$occ, suitability = inp$suit, agg = 1,
    lower = lo, weights = c(P = 2)
  ))
})

test_that("lower = NULL adds no prob_lower column and no P_level", {
  inp <- make_inputs()
  res <- rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit,
                        agg = 1)
  expect_false("prob_lower" %in% names(res))
  expect_null(attr(res, "P_level"))
})

test_that("a lower raster that does not reproduce suitability is an error", {
  inp <- make_inputs()
  se <- inp$suit * 0 + 0.05
  platt <- function(p) plogis(-0.05 + 0.69 * qlogis(clamp(p)))
  # built from the raw surface but ranked against a calibrated one
  lo <- suitability_lower(inp$suit, se)
  expect_error(
    rank_calculate(inp$patches, occ = inp$occ,
                   suitability = terra::app(inp$suit, platt), agg = 1,
                   lower = lo),
    "does not reproduce"
  )
  # the same calibration given as transform passes
  lo_cal <- suitability_lower(inp$suit, se, transform = platt)
  expect_no_error(rank_calculate(
    inp$patches, occ = inp$occ, suitability = terra::app(inp$suit, platt),
    agg = 1, lower = lo_cal
  ))
  expect_error(
    rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit,
                   agg = 1, lower = inp$suit),
    "two-layer"
  )
})

test_that("lower from a path keeps its level; points and surveyed work", {
  inp <- make_inputs()
  lo <- suitability_lower(inp$suit, inp$suit * 0 + 0.05, level = 0.9)
  tf <- withr::local_tempfile(fileext = ".tif")
  terra::writeRaster(lo, tf, overwrite = TRUE)
  sv <- sf::st_sf(
    occ = c(TRUE, FALSE),
    geometry = sf::st_sfc(
      sf::st_point(c(130, 130)),
      sf::st_point(c(330, 330)),
      crs = crs
    )
  )
  res <- rank_calculate(inp$patches, surveyed = sv, suitability = inp$suit,
                        agg = 1, lower = tf)
  expect_equal(attr(res, "P_level"), 0.9)
  expect_setequal(res$rank[3:4], 1:2)
  expect_true(all(!is.na(res$prob_lower)))
  pts <- sf::st_sf(
    acres = 1:3,
    geometry = sf::st_sfc(
      sf::st_point(c(125, 125)),
      sf::st_point(c(525, 525)),
      sf::st_point(c(825, 225)),
      crs = crs
    )
  )
  rp <- rank_calculate(pts, occ = inp$occ, suitability = inp$suit, agg = 1,
                       lower = lo)
  expect_equal(
    rp$prob_lower,
    terra::extract(lo[["lower"]], terra::vect(pts), ID = FALSE)[[1]]
  )
})

# presence in patch 1 and absence in patch 2 (patches 3 and 4 stay candidates)
make_surveyed <- function(flag = c(TRUE, FALSE), col = "occ") {
  sv <- sf::st_sf(
    geometry = sf::st_sfc(
      sf::st_point(c(130, 130)),
      sf::st_point(c(330, 330)),
      crs = crs
    )
  )
  sv[[col]] <- flag
  sv
}

test_that("the weights used are on the result, with and without surveyed", {
  inp <- make_inputs()
  res <- rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit,
                        agg = 1)
  expect_equal(attr(res, "weights"), c(Dg = 1, Dr = 1, P = 1))
  res_w <- rank_calculate(inp$patches, surveyed = make_surveyed(),
                          suitability = inp$suit, agg = 1,
                          weights = c(P = 2))
  expect_equal(attr(res_w, "weights"), c(Dg = 1, Dr = 1, P = 2))
})

test_that("candidates rank exactly as if the surveyed units were absent", {
  inp <- make_inputs()
  sv <- make_surveyed()
  res <- rank_calculate(inp$patches, surveyed = sv, suitability = inp$suit,
                        agg = 1)
  # Dg, Dr and P of a unit do not depend on the other units, so ranking the
  # two candidates alone must reproduce their terms, index and rank
  alone <- rank_calculate(inp$patches[3:4, ], occ = sv[sv$occ, ],
                          suitability = inp$suit, agg = 1)
  cols <- c("Dg", "Dr", "P", "index", "rank")
  expect_equal(
    sf::st_drop_geometry(res)[3:4, cols],
    sf::st_drop_geometry(alone)[, cols],
    ignore_attr = TRUE
  )
})

test_that("surveyed units' terms are rescaled against the candidates' range", {
  inp <- make_inputs()
  res <- rank_calculate(inp$patches, surveyed = make_surveyed(),
                        suitability = inp$suit, agg = 1)
  # P is the raw prob_mean, so its expected rescaling is known exactly
  p <- inp$patches$prob_mean
  expect_equal(res$P[1:2], lsed:::.rescale_to(p[1:2], p[3:4]))
  expect_true(all(res$Dg >= 0 & res$Dg <= 1))
})

test_that(".rescale_to clamps to [0, 1] and maps a constant reference to 0", {
  expect_equal(lsed:::.rescale_to(c(0, 5, 10, 20), c(5, 15)),
               c(0, 0, 0.5, 1))
  expect_equal(lsed:::.rescale_to(c(1, 2), c(3, 3)), c(0, 0))
})

test_that("occ_col names the flag; 0/1 flags work and NA flags are ignored", {
  inp <- make_inputs()
  sv <- make_surveyed(flag = c(1, 0), col = "found")
  sv <- rbind(sv, sf::st_sf(
    found = NA,
    geometry = sf::st_sfc(sf::st_point(c(630, 630)), crs = crs)
  ))
  res <- rank_calculate(inp$patches, surveyed = sv, occ_col = "found",
                        suitability = inp$suit, agg = 1)
  # the NA point in patch 3 leaves it a candidate
  expect_equal(res$status, c("present", "absent", "candidate", "candidate"))
  expect_error(
    rank_calculate(inp$patches, surveyed = sv, suitability = inp$suit),
    "presence flag column named 'occ'"
  )
})

test_that("surveyed points in another CRS are transformed to the units'", {
  inp <- make_inputs()
  ll <- sf::st_transform(make_surveyed(), 4326)
  res <- rank_calculate(inp$patches, surveyed = ll, suitability = inp$suit,
                        agg = 1)
  ref <- rank_calculate(inp$patches, surveyed = make_surveyed(),
                        suitability = inp$suit, agg = 1)
  expect_equal(res$status, ref$status)
  expect_equal(res$Dg, ref$Dg, tolerance = 1e-6)
})

test_that("occ sets the sources when given; surveyed then only sets status", {
  inp <- make_inputs()
  only_abs <- make_surveyed(flag = c(FALSE, FALSE))
  # no presences anywhere: a clear error, not a terra one
  expect_error(
    rank_calculate(inp$patches, surveyed = only_abs, suitability = inp$suit),
    "presences in `surveyed`"
  )
  # with occ, absences alone still set the status
  res <- rank_calculate(inp$patches, occ = inp$occ, surveyed = only_abs,
                        suitability = inp$suit, agg = 1)
  expect_equal(res$status, c("absent", "absent", "candidate", "candidate"))
  # and occ, not the surveyed presence, is the Dg source (three candidates, so
  # the rescaled Dg is not forced to 0 and 1)
  sv1 <- make_surveyed()[1, ]
  res_occ <- rank_calculate(inp$patches, occ = inp$occ, surveyed = sv1,
                            suitability = inp$suit, agg = 1)
  from_occ <- rank_calculate(inp$patches[2:4, ], occ = inp$occ,
                             suitability = inp$suit, agg = 1)
  from_sv <- rank_calculate(inp$patches[2:4, ], occ = sv1,
                            suitability = inp$suit, agg = 1)
  expect_equal(res_occ$Dg[2:4], from_occ$Dg)
  expect_false(isTRUE(all.equal(from_occ$Dg, from_sv$Dg)))
})

test_that("every unit surveyed: a warning and all-NA terms, index and rank", {
  inp <- make_inputs()
  sv <- sf::st_sf(
    occ = c(TRUE, FALSE, FALSE, FALSE),
    geometry = sf::st_sfc(
      sf::st_point(c(130, 130)),
      sf::st_point(c(330, 330)),
      sf::st_point(c(630, 630)),
      sf::st_point(c(830, 230)),
      crs = crs
    )
  )
  expect_warning(
    res <- rank_calculate(inp$patches, surveyed = sv, suitability = inp$suit,
                          agg = 1),
    "nothing left to rank"
  )
  expect_equal(res$status, c("present", "absent", "absent", "absent"))
  for (nm in c("Dg", "Dr", "P", "index", "rank")) {
    expect_true(all(is.na(res[[nm]])), info = nm)
  }
  expect_type(res$rank, "integer")
  expect_equal(attr(res, "weights"), c(Dg = 1, Dr = 1, P = 1))
})

test_that("surveyed units add no area to C", {
  skip_if_not_installed("sfnetworks")
  inp <- make_inputs()
  nw <- make_network()
  seen <- new.env()
  local_mocked_bindings(
    complementarity = function(net, patch_nodes, areas, ...) {
      seen$areas <- areas
      list(assemble_hr = rep(1, length(areas)))
    }
  )
  rank_calculate(inp$patches, surveyed = make_surveyed(),
                 suitability = inp$suit, network = nw$network,
                 origin = nw$origin, agg = 1)
  expect_equal(seen$areas, c(0, 0, 30, 40))
})

test_that("lower: the agreement check samples large rasters and checks grids", {
  inp <- make_inputs()
  # 200 x 200 cells (> 1e4) on the same 1 km domain
  fine <- terra::rast(terra::ext(0, 1000, 0, 1000), resolution = 5, crs = crs)
  set.seed(3)
  terra::values(fine) <- runif(terra::ncell(fine))
  lo <- suitability_lower(fine, fine * 0 + 0.05)
  expect_gt(terra::ncell(fine), 1e4)
  res <- rank_calculate(inp$patches, occ = inp$occ, suitability = fine,
                        agg = 1, lower = lo)
  expect_true(all(is.finite(res$prob_lower)))
  # a lower raster on another grid
  expect_error(
    rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit,
                   agg = 1, lower = lo),
    "same grid"
  )
  # no cell where both the surface and the estimate are present
  empty <- c(inp$suit * NA, inp$suit * NA)
  names(empty) <- c("estimate", "lower")
  expect_error(
    rank_calculate(inp$patches, occ = inp$occ, suitability = inp$suit,
                   agg = 1, lower = empty),
    "share no non-missing cells"
  )
})
