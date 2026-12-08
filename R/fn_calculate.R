#' Score units from the downloaded inputs (calculate module)
#'
#' The calculations for unit ranking. Using the data acquired by
#' \code{\link{rank_download}} and the prediciton surfaces, it computes every
#' \code{RankIndex} term, samples the raster terms at the unit centroids, and
#' combines them with \code{\link{rank_index}}. It reads the files the download
#' module wrote, making it fast to re-run while tuning weights.
#'
#' Terms are computed only when their inputs are supplied. Omit \code{records}
#' to drop \strong{S}. Omit \code{network} and \code{origin} to drop \strong{A}
#' and \strong{C}. \strong{Dg} and \strong{Dr} need only known populations
#' (\code{occ}, or the presences in \code{surveyed}) and \code{suitability}.
#'
#' \strong{Surveyed units.} Supply \code{surveyed}, one \pkg{sf} of
#' ground-truthed points with a logical flag column (\code{occ_col}; \code{TRUE}
#' = presence, \code{FALSE} = confirmed absence), to take already-visited units
#' out of the competition. The presences are filtered out of it as the sources
#' for \strong{Dg} and \strong{Dr} (so one object serves both purposes), and
#' every unit the points fall in is marked \code{"present"} (any presence) or
#' \code{"absent"}. Surveyed units then:
#' \itemize{
#' \item contribute no area to \strong{C} (they stay in the routing graph, but
#'   a block that is already surveyed is no new survey area to assemble a day
#'   around);
#' \item are left out of \code{\link{rank_index}}, so the term rescaling and
#'   the ranking are over the remaining \emph{candidates} only and
#'   \code{rank} runs 1..N without gaps. Their \code{index} and \code{rank}
#'   are \code{NA}; their term columns are rescaled against the candidates'
#'   range (clamped to \eqn{[0,1]}) so they can still be inspected.
#' }
#' If every unit is surveyed there is nothing to rank: a warning is given and
#' every term, \code{index} and \code{rank} value is \code{NA}.
#'
#' \strong{Uncertainty in P.} Supply \code{lower}, the output of
#' \code{\link{suitability_lower}}, to enter \strong{P} as a lower confidence
#' bound on suitability rather than the prediction itself, so that an
#' uncertain unit scores below an equally suitable but certain one. \strong{P}
#' is then the mean of the cell bounds over each unit (the cell value for point
#' units), replaces \code{prob_col}, and keeps \strong{P}'s weight. Dg and Dr
#' still use \code{suitability}, so the penalty enters one term only. The
#' \code{estimate} layer of \code{lower} must reproduce \code{suitability} (on
#' the same grid, within 1e-4 in at least 99\% of sampled cells); a mismatch is
#' an error, as it usually means a calibrated surface was paired with an
#' uncalibrated SE, or the two came from different models.
#'
#' @param patches \pkg{sf} units to score (polygons or points). They must carry
#'   \code{area_col} for \strong{C}.
#' @param occ Known-population points (\pkg{sf} or \code{SpatVector}). They are
#'   the sources for \strong{Dg} and \strong{Dr}. May be \code{NULL} when
#'   \code{surveyed} is given, in which case its presences are used. If both are
#'   given, \code{occ} is used for the sources and \code{surveyed} only sets the
#'   unit status.
#' @param suitability Habitat-suitability \code{SpatRaster} (or path). It is the
#'   template for the raster terms and, inverted, the dispersal resistance.
#' @param records GBIF \pkg{sf} with \code{speciesKey} (and
#'   \code{basisOfRecord}) for \strong{S}. \code{NULL} skips it.
#' @param network,origin OSM road/trail \pkg{sf} and the trip origin for
#'   \strong{A} and \strong{C}. \code{NULL} skips them.
#' @param dem Optional elevation \code{SpatRaster} for the accessibility
#'   off-trail hop.
#' @param resistance Optional precomputed friction \code{SpatRaster} for
#'   \strong{Dr}. \code{NULL} builds one from inverted suitability
#'   (\code{\link{build_resistance}}).
#' @param agg Integer factor to coarsen \code{suitability} by before the raster
#'   terms (default \code{10}). The ranking is sampled at centroids, so fine
#'   resolution is wasted here.
#' @param area_col Unit-area column (acres) used by \strong{C} (default
#'   \code{"acres"}).
#' @param prob_col Unit column holding the model suitability to enter as a term
#'   \code{P} (default \code{"prob_mean"}). A more-suitable unit is likelier
#'   real habitat. \code{NULL} omits it.
#' @param sigma,target_area,k,w_habitat,speeds Term parameters passed through to
#'   \code{\link{survey_surface}} / \code{\link{complementarity}} /
#'   \code{\link{accessibility}} / \code{\link{build_resistance}}.
#' @param cores Fork workers for \strong{C}'s per-unit distance loop (default
#'   \code{1}). Passed to \code{\link{complementarity}}.
#' @param cap_q Upper quantile at which \strong{C}'s raw assembly cost is
#'   clamped before the global rescale (default \code{0.95}). It is passed to
#'   \code{\link{complementarity}}. \code{NULL} disables the cap. See
#'   \code{\link{complementarity}} for why the tail is clamped.
#' @param cluster_eps_km If set, compute \strong{A} and \strong{C} per spatial
#'   cluster (bbox) rather than on one domain-wide graph. Units within this
#'   distance (km) share a cluster (\code{\link{cluster_patches}}). Each cluster
#'   is routed on its own small graph, with all roads (for the drive-in) plus
#'   only that cluster's trails. \code{NULL} (default) uses a single graph. The
#'   per-cluster split reduces runtime when units are scattered. Raw travel
#'   times are rescaled once, globally, so clusters stay comparable.
#'   Cross-cluster co-visitation is negligible at this separation.
#' @param cluster_buffer_m Buffer (m) around each cluster's bbox when selecting
#'   its local trails (default \code{1500}).
#' @param weights Per-term multipliers for \code{\link{rank_index}} (default
#'   equal).
#' @param surveyed Optional \pkg{sf} of ground-truthed points (see Details),
#'   with the flag column \code{occ_col}. \code{NULL} (default) ranks every
#'   unit and adds no \code{status} column.
#' @param occ_col Name of the logical (or 0/1) presence flag in \code{surveyed}
#'   (default \code{"occ"}). Points with \code{NA} are ignored.
#' @param lower Optional two-layer \code{SpatRaster} (or path) from
#'   \code{\link{suitability_lower}}. When given, \strong{P} is its unit-mean
#'   lower bound and \code{prob_col} is ignored (see Details). \code{NULL}
#'   (default) uses \code{prob_col}.
#' @return \code{patches} with the rescaled term columns, \code{index} and
#'   \code{rank} appended (an \pkg{sf}). When \code{surveyed} is given, a
#'   \code{status} column (\code{"present"}, \code{"absent"},
#'   \code{"candidate"}) is added after the original columns, and surveyed
#'   units have \code{NA} \code{index} and \code{rank}. The term weights used
#'   are on attribute \code{weights}, as from \code{\link{rank_index}}. When
#'   \code{lower} is given, a \code{prob_lower} column (the unit-mean bound,
#'   before rescaling) is added after the original columns, and the bound's
#'   level is on attribute \code{P_level} (\code{NA} if \code{lower} carries no
#'   level).
#' @seealso \code{\link{rank_download}}, \code{\link{rank_index}}
#' @examples
#' \dontrun{
#' # inputs acquired by the download module
#' inputs <- rank_download(patches, office, crs = 32613)
#' scored <- rank_calculate(
#' patches = patches,
#' occ = known_populations,
#' suitability = suitability_rast,
#' records = inputs$records,
#' network = inputs$network,
#' origin = inputs$origin
#' )
#' head(scored[order(scored$rank), ])
#'
#' # penalise uncertain units: P from a lower bound on the raw vote fraction,
#' # calibrated to match the (Platt-corrected) suitability surface
#' lo <- suitability_lower(raw_vote_rast, raw_se_rast, level = 0.8,
#' transform = platt)
#' scored_lo <- rank_calculate(
#' patches = patches,
#' occ = known_populations,
#' suitability = suitability_rast,
#' lower = lo
#' )
#' attr(scored_lo, "P_level")
#' }
#' @export
rank_calculate <- function(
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
) {
  patches <- sf::st_as_sf(patches)

  # Surveyed points: one object gives both the Dg/Dr sources (presences) and
  # the per-unit status (present / absent / candidate).
  status <- NULL
  if (!is.null(surveyed)) {
    surveyed <- sf::st_as_sf(surveyed)
    if (!occ_col %in% names(surveyed)) {
      stop("`surveyed` needs a presence flag column named '", occ_col, "'")
    }
    flag <- as.logical(surveyed[[occ_col]])
    surveyed <- sf::st_transform(surveyed[!is.na(flag), ], sf::st_crs(patches))
    flag <- flag[!is.na(flag)]
    hit <- function(pts) {
      if (!nrow(pts)) {
        return(rep(FALSE, nrow(patches)))
      }
      lengths(sf::st_intersects(patches, pts)) > 0
    }
    is_pres <- hit(surveyed[flag, ])
    is_abs <- hit(surveyed[!flag, ])
    status <- ifelse(is_pres, "present", ifelse(is_abs, "absent", "candidate"))
    if (is.null(occ) && any(flag)) {
      occ <- surveyed[flag, ]
    }
  }
  if (is.null(occ)) {
    stop("supply known populations via `occ` or presences in `surveyed`")
  }
  cand <- if (is.null(status)) {
    rep(TRUE, nrow(patches))
  } else {
    status == "candidate"
  }
  if (!any(cand)) {
    warning("every unit is surveyed: nothing left to rank")
  }
  suit <- if (inherits(suitability, "SpatRaster")) {
    suitability
  } else {
    terra::rast(suitability)
  }
  # P as a lower bound (checked against suitability before the costly terms)
  p_lower <- if (is.null(lower)) NULL else .lower_term(lower, suit, patches)
  tmpl <- if (agg > 1) {
    terra::aggregate(suit, agg, fun = "mean", na.rm = TRUE)
  } else {
    suit
  }
  cen <- terra::centroids(terra::vect(patches))
  samp <- function(r) terra::extract(r, cen)[, 2]

  terms <- list()

  # Dg: geographic distance to nearest known population.
  terms$Dg <- samp(geo_distance(occ, tmpl, invert = TRUE))

  # Dr: resistance distance over inverted-suitability friction.
  fric <- if (is.null(resistance)) {
    build_resistance(tmpl, habitat = (1 - tmpl), w_habitat = w_habitat)
  } else {
    terra::resample(
      if (inherits(resistance, "SpatRaster")) {
        resistance
      } else {
        terra::rast(resistance)
      },
      tmpl
    )
  }
  terms$Dr <- samp(cost_distance(fric, occ, template = tmpl, invert = TRUE))

  # S: survey intensity (if records supplied). Evaluate the gridless field
  # directly
  # at the centroids (no full-raster render); negative intensity so rank_index's
  # rescale makes well-surveyed low and unsurveyed high.
  if (!is.null(records)) {
    records <- sf::st_transform(sf::st_as_sf(records), sf::st_crs(tmpl))
    rc <- sf::st_coordinates(records)[, 1:2, drop = FALSE]
    bas <- if ("basisOfRecord" %in% names(records)) {
      records$basisOfRecord
    } else {
      NULL
    }
    fld <- survey_field(
      rc,
      records$speciesKey,
      sigma = sigma,
      basis = bas,
      domain = terra::ext(tmpl)
    )
    terms$S <- -eval_survey(fld, terra::crds(cen))
  }

  # A, C: accessibility and complementarity over the network (if supplied).
  # Processed per spatial cluster (bbox) when cluster_eps_km is set: each
  # cluster gets
  # its own small graph (all roads for the drive-in + only that bbox's trails),
  # so the
  # work scales with cluster size, not the whole domain. Raw hours are collected
  # and
  # rescaled once, globally (by rank_index), so bboxes stay comparable.
  if (!is.null(network) && !is.null(origin)) {
    n <- nrow(patches)
    # a surveyed unit is no new survey area to assemble a day around
    areas <- patches[[area_col]]
    areas[!cand] <- 0
    acc_hr <- rep(NA_real_, n)
    asm_hr <- rep(NA_real_, n)
    # Each block returns its indices and the two hour vectors; the caller writes
    # them back (no superassignment into the enclosing scope).
    run_block <- function(idx, net_b) {
      ab <- accessibility(
        net_b,
        patches[idx, ],
        origins = origin,
        dem = dem,
        k = k,
        speeds = speeds
      )
      asm <- complementarity(
        ab$net,
        ab$patch_nodes,
        areas = areas[idx],
        target_area = target_area,
        cap_q = cap_q,
        cores = cores
      )$assemble_hr
      list(idx = idx, acc = ab$patches$access_hr, asm = asm)
    }
    blocks <- if (is.null(cluster_eps_km)) {
      list(run_block(seq_len(n), network))
    } else {
      cl <- cluster_patches(patches, eps_km = cluster_eps_km)$cluster
      roads <- network[!is.na(network$class) & network$class == "road", ]
      trails <- network[!is.na(network$class) & network$class == "trail", ]
      lapply(unique(cl), function(gid) {
        idx <- which(cl == gid)
        bb <- sf::st_buffer(
          sf::st_as_sfc(sf::st_bbox(patches[idx, ])),
          cluster_buffer_m
        )
        tl <- trails[lengths(sf::st_intersects(trails, bb)) > 0, ]
        run_block(idx, rbind(roads, tl)) # all roads (drive-in) + local trails
      })
    }
    for (b in blocks) {
      acc_hr[b$idx] <- b$acc
      asm_hr[b$idx] <- b$asm
    }
    terms$A <- -acc_hr # rank_index rescales: low hr -> high
    terms$C <- -asm_hr
  }

  # P: model suitability of the patch itself (likelier real habitat), or its
  # lower bound when `lower` is given.
  if (!is.null(p_lower)) {
    terms$P <- p_lower$p
    patches$prob_lower <- p_lower$p
  } else if (!is.null(prob_col) && prob_col %in% names(patches)) {
    terms$P <- patches[[prob_col]]
  }
  # attributes go on the final sf: data.frame() drops those of its inputs
  finish <- function(out, w) {
    attr(out, "weights") <- w
    if (!is.null(p_lower)) {
      attr(out, "P_level") <- p_lower$level
    }
    out
  }

  if (is.null(status)) {
    scored <- do.call(rank_index, c(terms, list(weights = weights)))
    return(finish(sf::st_sf(
      data.frame(sf::st_drop_geometry(patches), scored, check.names = FALSE),
      geometry = sf::st_geometry(patches)
    ), attr(scored, "weights")))
  }

  # Rank the candidates only, so the rescaling and the ranks are over the real
  # pool; surveyed units keep rescaled terms (against the candidates' range) but
  # have no index or rank.
  if (!any(cand)) {
    # nothing to rank: keep the columns and the weights, with every value NA
    scored <- do.call(rank_index, c(terms, list(weights = weights)))
    full <- scored
    full[] <- lapply(full, function(x) x[rep(NA_integer_, length(x))])
  } else {
    scored <- do.call(
      rank_index,
      c(lapply(terms, function(x) x[cand]), list(weights = weights))
    )
    full <- scored[rep(NA_integer_, nrow(patches)), , drop = FALSE]
    rownames(full) <- NULL
    full[cand, ] <- scored
    for (nm in names(terms)) {
      full[[nm]][!cand] <- .rescale_to(terms[[nm]][!cand], terms[[nm]][cand])
    }
  }
  finish(sf::st_sf(
    data.frame(
      sf::st_drop_geometry(patches),
      status = status,
      full,
      check.names = FALSE
    ),
    geometry = sf::st_geometry(patches)
  ), attr(scored, "weights"))
}

# Min-max rescale x against the range of a reference vector, clamped to [0, 1]
# (a constant reference -> 0, as in .rescale01_vec()).
.rescale_to <- function(x, ref) {
  rng <- range(ref, na.rm = TRUE)
  if (!is.finite(rng[2]) || rng[2] <= rng[1]) {
    return(x * 0)
  }
  pmin(pmax((x - rng[1]) / (rng[2] - rng[1]), 0), 1)
}
