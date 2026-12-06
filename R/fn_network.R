#' Accessibility (A) and complementarity (C) on a road/trail network graph
#'
#' A vector-first engine for the operational terms. Travel runs
#' \strong{on the linestrings}, which are roads and trails as a weighted
#' \pkg{igraph}, with each edge timed by its class speed. Only the
#' \strong{last hop} from the network to a unit centroid drops to an off-trail
#' Tobler cost. This sidesteps the resolution trap of a friction raster, where
#' at 800 m a road is one fat cell. Because the units become graph nodes, the
#' same network answers \strong{C} (\code{\link{complementarity}}) for free.
#'
#' \strong{Model.} Roads are the drive-to origins, reachable at zero walking
#' cost. From there a crew walks trails (\code{trail_speed}) and finally cuts
#' cross-country to the centroid at a slope-dependent Tobler speed.
#' Accessibility of a unit is the least-cost path origin -> network -> hop, in
#' hours.
#'
#' \strong{Noding.} OSM ways share vertex coordinates at junctions, so the graph
#' is built by snapping segment endpoints to a \code{snap}-metre grid. This is
#' correct for OSM topology. For arbitrary linework that crosses without shared
#' vertices, pre-node it (e.g. \code{sf::st_node}) before calling.
#'
#' @name network
NULL

#' Default per-\code{highway} travel speeds (km/h)
#'
#' Keyed on the OSM \code{highway} tag. An unlisted value falls back to the
#' road/trail class speed. Edit or pass your own to \code{\link{build_network}}
#' / \code{\link{accessibility}}. Drive classes are fast, and foot classes are
#' ~walking.
#' @export
osm_speeds <- c(
  motorway = 90,
  trunk = 80,
  primary = 70,
  secondary = 55,
  tertiary = 45,
  unclassified = 35,
  residential = 30,
  service = 20,
  living_street = 15,
  track = 15,
  road = 30,
  path = 4,
  footway = 4,
  bridleway = 4,
  cycleway = 10,
  steps = 2
)

# ---------------------------------------------------------------------------
# Network construction
# ---------------------------------------------------------------------------

#' Contract an OSM network to junction-to-junction edges
#'
#' Collapses raw OSM lines into one edge per junction-to-junction run, for
#' calculation speed. It uses \pkg{sfnetworks}. The lines are subdivided at
#' interior junctions, and then \code{to_spatial_smooth} drops degree-2 nodes.
#' This happens only within a single \code{require_equal} class, so
#' motorway/primary/secondary/path boundaries survive and can carry different
#' speeds later. The contraction is distance-preserving, because a smoothed
#' edge's length is the sum of the run it replaces.
#'
#' @param lines Road/trail \pkg{sf} lines with a \code{highway} (and
#'   \code{class}) column, e.g. from \code{\link{osm_access}}.
#' @param require_equal Edge attribute that must match for two edges to be
#'   smoothed together (default \code{"highway"}, so edges are never merged
#'   across road classes).
#' @return The contracted \pkg{sf} lines (one feature per junction-to-junction
#'   run), with \code{highway}/\code{class} preserved. Write this to disk and
#'   feed it to \code{\link{accessibility}}.
#' @examples
#' \dontrun{
#' # roads + trails pulled from OSM, collapsed to junction-to-junction edges
#' lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
#' edges <- contract_network(lines)
#' }
#' @export
contract_network <- function(lines, require_equal = "highway") {
  net <- sfnetworks::as_sfnetwork(lines, directed = FALSE)
  net <- tidygraph::convert(
    net,
    sfnetworks::to_spatial_subdivision,
    .clean = TRUE
  )
  net <- suppressWarnings(
    tidygraph::convert(
      net,
      sfnetworks::to_spatial_smooth,
      require_equal = require_equal,
      .clean = TRUE
    )
  )
  e <- sf::st_as_sf(net, "edges")
  # drop sfnetwork node indices
  e[, setdiff(names(e), c("from", "to")), drop = FALSE]
}

#' Build a travel-time graph from road/trail linestrings
#'
#' @param lines \pkg{sf} LINESTRINGs in a projected CRS (metres), with a
#'   \code{class} column ("road"/"trail"). \code{\link{osm_access}} output fits
#'   directly.
#' @param road_speed,trail_speed Fallback class speeds in km/h (defaults 30, 4)
#'   for a \code{highway} tag not listed in \code{speeds}.
#' @param speeds Named per-\code{highway} speed lookup in km/h (default
#'   \code{\link{osm_speeds}}). Each contracted edge is single-\code{highway},
#'   so one speed applies. Edge weight is \code{length / speed}. Change
#'   \code{speeds} and rebuild (cheap) to re-time without re-pulling or
#'   re-contracting.
#' @param snap Tight grid (metres) that segment endpoints snap to when forming
#'   nodes (default 1). This is within-class noding, so parallel
#'   switchbacks/lanes are not fused.
#' @param connect Liberal tolerance (metres, default 50) for bridging a
#'   \strong{stub end} of one class to the nearest node of the \emph{other}
#'   class. This closes trailhead gaps where a trail dead-ends near a road (or a
#'   road near a trail) without a shared OSM node. Set \code{0} to disable. Only
#'   degree-1 ends are bridged, so it never fuses same-class features.
#' @return A list. \code{graph} is an undirected \pkg{igraph} with edge
#'   \code{weight} in hours, edge \code{class} (road, trail or connect) and
#'   vertex coords \code{x}/\code{y}. \code{nodes} is a data.frame of node
#'   \code{name}, \code{x} and \code{y}.
#' @examples
#' \dontrun{
#' lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
#' net <- build_network(lines) # undirected igraph, edge weights in hours
#' }
#' @keywords internal
#' @export
build_network <- function(
  lines,
  road_speed = 30,
  trail_speed = 4,
  snap = 1,
  connect = 50,
  speeds = osm_speeds
) {
  lines <- sf::st_as_sf(lines)

  # Node via sfnetworks so junction topology is exact (shared endpoints, no
  # floating-point splits). The input is a contracted, junction-to-junction
  # network
  # (\code{\link{contract_network}} / \code{\link{osm_network_for}}).
  net <- sfnetworks::as_sfnetwork(lines, directed = FALSE)
  nsf <- sf::st_as_sf(net, "nodes")
  esf <- sf::st_as_sf(net, "edges")
  nc <- sf::st_coordinates(nsf)
  nodes <- data.frame(
    name = as.character(seq_len(nrow(nsf))),
    x = nc[, 1],
    y = nc[, 2],
    stringsAsFactors = FALSE
  )
  rownames(nodes) <- nodes$name

  cls <- if (!is.null(esf$class)) {
    as.character(esf$class)
  } else {
    rep("trail", nrow(esf))
  }
  hw <- if (!is.null(esf$highway)) {
    as.character(esf$highway)
  } else {
    rep(NA_character_, nrow(esf))
  }
  spd <- unname(speeds[hw]) # per-highway lookup
  fb <- ifelse(cls == "road", road_speed, trail_speed) # class fallback
  spd[is.na(spd)] <- fb[is.na(spd)]
  len <- as.numeric(sf::st_length(esf))
  edges <- data.frame(
    from = as.character(esf$from),
    to = as.character(esf$to),
    class = cls,
    highway = hw,
    len = len,
    speed = spd,
    weight = (len / 1000) / spd,
    stringsAsFactors = FALSE
  )
  edges$geometry <- sf::st_geometry(esf)
  edges <- edges[
    edges$from != edges$to & is.finite(edges$weight) & edges$weight > 0,
    ,
    drop = FALSE
  ]

  ge <- edges[, c("from", "to", "weight", "class")]

  # --- class-aware bridging of stub ends (trailhead gaps) ---
  if (connect > 0) {
    deg <- table(c(edges$from, edges$to))
    stubs <- names(deg)[deg == 1]
    road_nodes <- unique(c(
      edges$from[edges$class == "road"],
      edges$to[edges$class == "road"]
    ))
    trail_nodes <- unique(c(
      edges$from[edges$class == "trail"],
      edges$to[edges$class == "trail"]
    ))

    bridge <- function(src_cand, dst_names) {
      src <- intersect(stubs, src_cand)
      if (!length(src) || !length(dst_names)) {
        return(NULL)
      }
      s_sf <- sf::st_as_sf(
        nodes[src, ],
        coords = c("x", "y"),
        crs = sf::st_crs(lines)
      )
      d_sf <- sf::st_as_sf(
        nodes[dst_names, ],
        coords = c("x", "y"),
        crs = sf::st_crs(lines)
      )
      idx <- sf::st_nearest_feature(s_sf, d_sf)
      gap <- as.numeric(sf::st_distance(s_sf, d_sf[idx, ], by_element = TRUE))
      j <- dst_names[idx]
      keep <- gap <= connect & src != j
      if (!any(keep)) {
        return(NULL)
      }
      data.frame(
        from = src[keep],
        to = j[keep],
        weight = (gap[keep] / 1000) / trail_speed,
        class = "connect",
        stringsAsFactors = FALSE
      )
    }
    br <- rbind(
      bridge(trail_nodes, road_nodes),
      bridge(road_nodes, trail_nodes)
    )
    if (!is.null(br) && nrow(br)) {
      dk <- paste(pmin(br$from, br$to), pmax(br$from, br$to), sep = "|")
      ge <- rbind(ge, br[!duplicated(dk), , drop = FALSE])
    }
  }

  g <- igraph::graph_from_data_frame(ge, directed = FALSE, vertices = nodes)
  list(graph = g, nodes = nodes, edges = edges)
}

# ---------------------------------------------------------------------------
# Accessibility, the A term
# ---------------------------------------------------------------------------

#' Accessibility of units over the network (A)
#'
#' Finds the travel time from the \strong{origin} (field office / trailhead) to
#' each survey unit. The route drives the roads, walks the trails, then
#' transitions to the raster for a Tobler rate to the unit centroid. Each unit
#' is joined to its \code{k} nearest \strong{origin-reachable} nodes and takes
#' the cheapest total route. A unit beside an isolated trail fragment therefore
#' bushwhacks to the usable network, at a finite cost, instead of coming back
#' \code{NA}. It can also enter via a connected trail it passes rather than a
#' dead-end stub. The function returns the units with a rescaled score
#' \emph{and} the augmented graph (with units as nodes), so
#' \code{\link{complementarity}} runs on the same structure.
#'
#' @param lines Road/trail \pkg{sf} lines (see \code{\link{build_network}}).
#' @param patches \pkg{sf} points or polygons. Polygons are reduced to
#'   centroids.
#' @param dem Optional elevation \code{SpatRaster} (same CRS) for the Tobler hop
#'   slope. Without it the hop uses \code{offtrail_speed} on the flat.
#' @param origins Trip start as \pkg{sf} point(s), typically the
#'   \strong{field office}. It is snapped free to the nearest road, after which
#'   road driving accrues time (often the dominant cost). \code{NULL} (default)
#'   treats every road node as a zero-cost origin, which gives the "distance
#'   from the road network" and ignores the drive.
#' @param k Nearest origin-reachable nodes each unit may enter through (default
#'   \code{3}). The route uses whichever minimises drive/walk + hop.
#' @param road_speed,trail_speed,snap,connect,speeds Passed to
#'   \code{\link{build_network}}. \code{speeds} is the per-\code{highway} km/h
#'   lookup (default \code{\link{osm_speeds}}), and \code{connect} bridges
#'   trailhead gaps.
#' @param offtrail_speed Unpenalised flat-ground off-trail speed in km/h when
#'   \code{dem} is absent (default \code{5}, ~Tobler on the level).
#' @param offtrail_penalty Multiplier on the off-trail hop speed (default
#'   \code{0.5}). Cross-country travel through brush/talus is slower than the
#'   slope-only Tobler ideal, so this keeps trails faster than bushwhacking.
#'   \code{1} removes the penalty.
#' @param invert If \code{TRUE} (default), the returned \code{A} is
#'   \eqn{1 - \tilde t} (accessible = high), the index form. Raw hours are kept
#'   in \code{access_hr}.
#' @return A list. \code{patches} holds the input units plus \code{access_hr}
#'   and \code{A}. \code{net} is the augmented \code{build_network} list.
#'   \code{patch_nodes} holds the unit vertex names, for reuse by
#'   \code{\link{complementarity}}.
#' @examples
#' \dontrun{
#' lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
#' units <- sf::st_as_sf(
#' data.frame(lon = c(-105.55, -105.50), lat = c(39.05, 39.10)),
#' coords = c("lon", "lat"), crs = 4326
#' )
#' office <- sf::st_as_sf(
#' data.frame(lon = -105.52, lat = 39.02),
#' coords = c("lon", "lat"), crs = 4326
#' )
#' acc <- accessibility(lines, units, origins = office)
#' acc$patches[, c("access_hr", "A")]
#' }
#' @export
accessibility <- function(
  lines,
  patches,
  dem = NULL,
  origins = NULL,
  k = 3,
  road_speed = 30,
  trail_speed = 4,
  snap = 1,
  connect = 50,
  speeds = osm_speeds,
  offtrail_speed = 5,
  offtrail_penalty = 0.5,
  invert = TRUE
) {
  net <- build_network(lines, road_speed, trail_speed, snap, connect, speeds)
  g <- net$graph
  nodes <- net$nodes
  node_pts <- sf::st_as_sf(nodes, coords = c("x", "y"), crs = sf::st_crs(lines))

  # origins: field-office points snapped to nearest ROAD node (free), else all
  # roads.
  road_names <- unique(as.vector(igraph::ends(
    g,
    igraph::E(g)[igraph::E(g)$class == "road"],
    names = TRUE
  )))
  if (!length(road_names)) {
    road_names <- nodes$name
  } # no roads -> any node
  if (is.null(origins)) {
    onames <- road_names
  } else {
    origins <- sf::st_transform(origins, sf::st_crs(lines))
    road_pts <- sf::st_as_sf(
      nodes[road_names, ],
      coords = c("x", "y"),
      crs = sf::st_crs(lines)
    )
    onames <- unique(road_names[sf::st_nearest_feature(origins, road_pts)])
  }

  # Cost origin -> every network node once; the reachable set is the usable
  # network.
  d0 <- apply(
    igraph::distances(g, v = onames, weights = igraph::E(g)$weight),
    2,
    min
  )
  reach <- names(d0)[is.finite(d0)]
  if (!length(reach)) {
    stop("no network nodes are reachable from the origin(s)")
  }
  reach_xy <- as.matrix(nodes[reach, c("x", "y")])

  # patch centroids
  patches <- sf::st_transform(patches, sf::st_crs(lines))
  cen <- if (all(sf::st_geometry_type(patches) %in% c("POINT", "MULTIPOINT"))) {
    sf::st_geometry(patches)
  } else {
    sf::st_centroid(sf::st_geometry(patches))
  }
  pc <- sf::st_coordinates(cen)[, 1:2, drop = FALSE]

  # Edge table from the network (exact sfnetworks node ids, no coordinate
  # re-keying).
  edges <- net$edges
  egeo <- sf::st_sfc(edges$geometry, crs = sf::st_crs(lines))
  espd <- edges$speed # per-edge km/h

  # Usable edges: at least one endpoint reachable from the origin, and with
  # no self-loop (from != to).
  usable <- which(
    (edges$from %in% reach | edges$to %in% reach) & edges$from != edges$to
  )
  if (!length(usable)) {
    stop("no network edge is reachable from the origin(s)")
  }

  # Connect each patch to the nearest point on its nearest usable edge, then to
  # that
  # edge's two endpoints by the along-edge offset, so the entry is the real
  # nearest
  # point on a trail, not a distant junction (contraction must not cost us
  # accuracy).
  nn <- usable[sf::st_nearest_feature(
    sf::st_as_sf(cen),
    sf::st_sf(geometry = egeo[usable])
  )]
  seg <- sf::st_nearest_points(cen, egeo[nn], by_element = TRUE) # patch -> proj
  hop_m <- as.numeric(sf::st_length(seg))
  proj <- sf::st_cast(seg, "POINT")[seq(2, 2 * length(nn), by = 2)]
  proj_xy <- sf::st_coordinates(proj)[, 1:2, drop = FALSE]
  off_a <- vapply(
    seq_along(nn),
    function(i) {
      as.numeric(sf::st_line_project(egeo[nn[i]], proj[i]))
    },
    numeric(1)
  ) # metres A->proj
  off_a <- pmin(pmax(off_a, 0), edges$len[nn])
  off_b <- edges$len[nn] - off_a

  hop_hr <- hop_m /
    1000 /
    .hop_speed(pc, proj_xy, hop_m, dem, offtrail_speed, offtrail_penalty)
  # patch -> endpoint A (hop + along-edge)
  w_a <- hop_hr + (off_a / 1000) / espd[nn]
  w_b <- hop_hr + (off_b / 1000) / espd[nn]
  n_a <- edges$from[nn]
  n_b <- edges$to[nn]
  vn <- igraph::V(g)$name # endpoints that survived build_network
  ok_a <- n_a %in% vn
  ok_b <- n_b %in% vn
  d_a <- d0[n_a]
  d_b <- d0[n_b]
  d_a[is.na(d_a) | !ok_a] <- Inf
  d_b[is.na(d_b) | !ok_b] <- Inf
  # origin -to> junction -to> along -to> hop
  acc <- pmin(d_a + w_a, d_b + w_b)
  acc[!is.finite(acc)] <- NA

  # Patches as nodes, each wired to its edge's (existing) endpoints for
  # complementarity.
  pnames <- paste0("patch_", seq_len(nrow(pc)))
  g <- igraph::add_vertices(
    g,
    nrow(pc),
    name = pnames,
    x = pc[, 1],
    y = pc[, 2]
  )
  if (any(ok_a)) {
    g <- igraph::add_edges(
      g,
      as.vector(rbind(pnames[ok_a], n_a[ok_a])),
      weight = w_a[ok_a],
      class = "offtrail"
    )
  }
  if (any(ok_b)) {
    g <- igraph::add_edges(
      g,
      as.vector(rbind(pnames[ok_b], n_b[ok_b])),
      weight = w_b[ok_b],
      class = "offtrail"
    )
  }

  patches$access_hr <- acc
  patches$A <- .rescale01_vec(acc, invert)
  list(
    patches = patches,
    net = list(
      graph = g,
      nodes = rbind(nodes, data.frame(name = pnames, x = pc[, 1], y = pc[, 2]))
    ),
    patch_nodes = pnames
  )
}

# ---------------------------------------------------------------------------
# Complementarity, the C term
# ---------------------------------------------------------------------------

#' Complementarity of units: can a day's work be assembled nearby? (C)
#'
#' An isolation penalty, scaled by \strong{area} rather than count so a knot of
#' fragments does not out-rank a real unit. For each unit, walk outward over the
#' network (cheapest travel first), accumulating neighbouring unit
#' \emph{acreage} until a \code{target_area} day's worth is gathered. The travel
#' cost that bundle required is the isolation measure. The score is inverted so
#' well-connected units are high and isolated ones are penalised. It makes no
#' day-length assumption, only a surveyable unit area target; i.e. daily total
#' area to survey.
#'
#' Run on the augmented graph returned by \code{\link{accessibility}} (units are
#' already nodes there).
#'
#' @param net The \code{net} element from \code{\link{accessibility}} (its
#'   \code{graph} holds the unit nodes).
#' @param patch_nodes The \code{patch_nodes} from \code{\link{accessibility}},
#'   aligned to \code{areas}.
#' @param areas Numeric unit areas (acres), one per \code{patch_nodes} in order.
#' @param target_area A day's worth of unit area to assemble, in acres (default
#'   \code{50}). It is loose, being the saturation scale and not a hard quota.
#' @param cap_q Upper quantile (on \eqn{(0, 1]}) at which the raw assembly cost
#'   is clamped before rescaling (default \code{0.95}). The isolation cost has a
#'   long right tail. A lone fragment can range far, and unreachable units are
#'   \code{Inf}. A single outlier otherwise stretches the min-max rescale and
#'   flattens the gradient among the units that actually differ. Costs above the
#'   \code{cap_q} quantile of the \emph{finite} costs (and every \code{Inf}) are
#'   set to that quantile, so all such units count as equally, maximally
#'   isolated. The cap is applied to \code{assemble_hr} itself, so it also
#'   carries through when the raw hours are rescaled downstream (e.g. by
#'   \code{\link{rank_index}} in \code{\link{rank_calculate}}). \code{NULL}
#'   disables the cap, and then \code{Inf} falls back to the worst finite cost,
#'   as before.
#' @param cores Fork workers for the per-unit distance loop (default \code{1}).
#'   The loop is the cost, so \code{cores} gives a near-linear speed-up. This
#'   works on Unix only and falls back to serial on Windows.
#' @param invert If \code{TRUE} (default), return the flipped score
#'   \eqn{1 - \tilde c} (well-connected = high), the index form. Raw assembly
#'   cost is kept in \code{assemble_hr}.
#' @return A data.frame with \code{patch_node}, \code{assemble_hr} and \code{C}
#'   on \eqn{[0, 1]}, in \code{patch_nodes} order. \code{assemble_hr} is the
#'   travel hours to gather \code{target_area}, clamped at the \code{cap_q}
#'   quantile. Units that never total it take that capped worst value.
#' @seealso \code{\link{accessibility}}
#' @examples
#' \dontrun{
#' acc <- accessibility(lines, units, origins = office)
#' complementarity(
#' net = acc$net,
#' patch_nodes = acc$patch_nodes,
#' areas = c(40, 60) # unit areas in acres
#' )
#' }
#' @export
complementarity <- function(
  net,
  patch_nodes,
  areas,
  target_area = 50,
  cap_q = 0.95,
  cores = 1,
  invert = TRUE
) {
  stopifnot(
    length(areas) == length(patch_nodes),
    is.null(cap_q) || (length(cap_q) == 1L && cap_q > 0 && cap_q <= 1)
  )
  g <- net$graph
  w <- igraph::E(g)$weight
  n <- length(patch_nodes)

  # Reach to assemble target_area of nearest patches from patch i (self first).
  reach_one <- function(i) {
    d <- as.vector(igraph::distances(
      g,
      v = patch_nodes[i],
      to = patch_nodes,
      weights = w
    ))
    ord <- order(d)
    hit <- which(cumsum(areas[ord]) >= target_area)[1]
    if (is.na(hit)) Inf else d[ord[hit]]
  }
  # Embarrassingly parallel over patches; fork shares the graph copy-on-write.
  cost <- if (cores > 1) {
    unlist(
      parallel::mclapply(seq_len(n), reach_one, mc.cores = cores),
      use.names = FALSE
    )
  } else {
    vapply(seq_len(n), reach_one, numeric(1))
  }
  fin <- is.finite(cost)
  # Clamp the long right tail (and Inf) at the cap_q quantile of the finite
  # costs, so one
  # far-ranging/unreachable patch cannot stretch the rescale and flatten
  # everyone else.
  if (!is.null(cap_q) && any(fin)) {
    cap <- stats::quantile(cost[fin], cap_q, names = FALSE)
    cost[cost > cap] <- cap # finite outliers and Inf alike -> cap
    fin <- is.finite(cost) # Inf is now finite (== cap)
  }
  # no cap: Inf -> worst finite
  cost[!fin] <- if (any(fin)) max(cost[fin]) else 1

  data.frame(
    patch_node = patch_nodes,
    assemble_hr = cost,
    C = .rescale01_vec(cost, invert),
    stringsAsFactors = FALSE
  )
}

# ---------------------------------------------------------------------------
# internal
# ---------------------------------------------------------------------------

# Off-trail Tobler speed (km/h) for each hop, times the off-trail penalty. With
# a DEM,
# slope = |dz| / run from the centroid to its network node; without, a flat
# offtrail_speed. The penalty makes bushwhacking slower than the slope-only
# ideal.
.hop_speed <- function(pc, node_xy, run, dem, offtrail_speed, penalty = 0.5) {
  if (is.null(dem) || !inherits(dem, "SpatRaster")) {
    return(rep(offtrail_speed * penalty, nrow(pc)))
  }
  z1 <- terra::extract(dem, pc)[, 1]
  z2 <- terra::extract(dem, as.matrix(node_xy))[, 1]
  slope <- ifelse(run > 0, abs(z2 - z1) / run, 0)
  spd <- 6 * exp(-3.5 * abs(slope + 0.05)) # Tobler km/h
  spd[!is.finite(spd) | spd <= 0] <- offtrail_speed
  spd * penalty
}
