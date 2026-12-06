#' Combine the RankIndex terms into a priority score
#'
#' Assembles the ranking \eqn{\text{Rank}(x) = \sum_k w_k T_k(x) / \sum_k w_k} from
#' whichever terms you supply. The terms \eqn{T_k} can be \code{P}, \code{Dg},
#' \code{Dr}, \code{S}, \code{A} and \code{C}, and the weights \eqn{w_k} default to 1.
#' Each term is a per-unit vector, with units in the same order. The result is a
#' data.frame of the rescaled components plus the combined \code{index} and its
#' \code{rank}.
#'
#' \itemize{
#'   \item \strong{Rescaled.} Every input is min-max rescaled to \eqn{[0,1]} so terms on
#'     different native scales are comparable before combining. The term functions
#'     already emit \eqn{[0,1]} and are oriented high = higher priority, and this step
#'     only guarantees it. Set \code{rescale = FALSE} to trust the inputs as-is.
#'   \item \strong{Weighted.} \code{weights} gives a per-term multiplier. Unnamed terms
#'     default to \code{1} (all equal). The index is the \strong{weighted mean} over the
#'     terms present for a unit, so it stays in \eqn{[0,1]} and is comparable however
#'     many terms are included.
#'   \item \strong{Skippable.} Only the terms you pass are used. Drop \code{S} (or any
#'     other) simply by not supplying it.
#'   \item \strong{NA-safe.} A unit missing one term is scored on its remaining terms,
#'     because the weighted mean renormalises per row. A unit missing \emph{every} term
#'     is \code{NA}.
#' }
#'
#' @param ... Named per-unit term vectors, e.g.
#'   \code{P = p, Dg = dg, Dr = dr, S = s, A = a, C = c}, all of equal length. A single
#'   named list or data.frame may be passed instead.
#' @param weights Optional named numeric of per-term multipliers. Names must match the
#'   supplied terms. Partial is fine, and unlisted terms get \code{1}.
#' @param rescale Min-max each term to \eqn{[0,1]} first (default \code{TRUE}).
#' @return A data.frame with one column per (rescaled) term, an \code{index} column (the
#'   weighted-mean priority on \eqn{[0,1]}) and an integer \code{rank} (1 = highest
#'   priority). The weights used are on attribute \code{weights}.
#' @examples
#' set.seed(1)
#' P  <- runif(6) # model suitability
#' Dg <- runif(6) # geographic-distance term
#' A  <- runif(6) # accessibility term
#' rank_index(P = P, Dg = Dg, A = A) # equal-weight combined priority
#'
#' # up-weight accessibility; a unit missing a term is scored on the rest
#' Dg[2] <- NA
#' rank_index(P = P, Dg = Dg, A = A, weights = c(A = 2))
#' @export
rank_index <- function(..., weights = NULL, rescale = TRUE) {
  terms <- list(...)
  if (
    length(terms) == 1L &&
      is.null(names(terms)) &&
      (is.data.frame(terms[[1]]) || is.list(terms[[1]]))
  ) {
    terms <- as.list(terms[[1]])
  }

  nm <- names(terms)
  if (!length(terms) || is.null(nm) || any(!nzchar(nm))) {
    stop("supply at least one *named* term vector (e.g. Dg = ..., A = ...)")
  }
  if (length(unique(lengths(terms))) != 1L) {
    stop(
      "all terms must have the same length (one value per patch, same order)"
    )
  }

  M <- vapply(terms, as.numeric, numeric(length(terms[[1]])))
  if (!is.matrix(M)) {
    M <- matrix(M, ncol = length(terms), dimnames = list(NULL, nm))
  }
  if (rescale) {
    M[] <- apply(M, 2, .rescale01_vec) # [] keeps the matrix shape for a single patch
  }

  w <- stats::setNames(rep(1, ncol(M)), nm)
  if (!is.null(weights)) {
    bad <- setdiff(names(weights), nm)
    if (length(bad)) {
      stop("weights for terms not supplied: ", paste(bad, collapse = ", "))
    }
    w[names(weights)] <- as.numeric(weights)
  }

  # Weighted mean over the terms present per patch (renormalise where some are NA).
  W <- matrix(w, nrow(M), ncol(M), byrow = TRUE)
  W[is.na(M)] <- NA
  den <- rowSums(W, na.rm = TRUE)
  index <- rowSums(W * M, na.rm = TRUE) / den
  index[den == 0] <- NA_real_

  out <- data.frame(
    M,
    index = index,
    rank = rank(-index, ties.method = "min", na.last = "keep"),
    check.names = FALSE
  )
  attr(out, "weights") <- w
  out
}

# Min-max rescale a numeric vector to [0, 1], NA-safe, optionally complemented. A
# constant (or all-NA) vector -> 0: as a ranking term that is neutral (contributes
# nothing); as an inverted surface it is likewise flat. Shared by rank_index() and the
# network accessibility/complementarity terms.
.rescale01_vec <- function(x, invert = FALSE) {
  rng <- range(x, na.rm = TRUE)
  out <- if (is.finite(rng[2]) && rng[2] > rng[1]) {
    (x - rng[1]) / (rng[2] - rng[1])
  } else {
    x * 0
  }
  if (invert) {
    out <- 1 - out
  }
  out
}
