## ----include = FALSE----------------------------------------------------------
knitr::opts_chunk$set(
  collapse = TRUE, comment = "",
  fig.align = "center", fig.width = 7.5, fig.height = 4.6, dpi = 120
)

have <- all(vapply(c("caret", "CAST", "terra", "sf", "ggplot2"),
                   requireNamespace, logical(1), quietly = TRUE))
knitr::opts_chunk$set(eval = have)

## ----setup, message = FALSE, warning = FALSE----------------------------------
library(lsed)
library(terra) ## raster surfaces
library(CAST) ## spatial CV / AOA
library(caret) ## modelling
library(sf) ## vector geometries
library(ggplot2) ## plotting
set.seed(1) ## reproducibility

## ----landscape----------------------------------------------------------------
nx <- ny <- 80; P <- 12; K <- 5

# create sample raster template
r0 <- rast( 
  nrows = ny, ncols = nx, 
  xmin = 0, xmax = 1, 
  ymin = 0, ymax = 1,
  # projected CRS, so CV can use planar distance
  crs = "EPSG:3035" 
  ) 
xy <- xyFromCell(r0, 1:ncell(r0))

## make up some predictors. 
smooth_field <- function(x, y, nh = 4, mf = 1.6) {
  v <- numeric(length(x))
  for (k in 1:nh)
    v <- v + rnorm(1) * sin(
      2 * pi * (runif(1, -mf, mf) * x +
        runif(1, -mf, mf) * y) + 
        runif(1, 0, 2 * pi)
      )
  as.numeric(scale(v))
}
L <- sapply(1:P, function(j) smooth_field(xy[, 1], xy[, 2]))

# create raster surface. 
env <- rast(r0, nlyr = P)
values(env) <- L
names(env) <- sprintf("v%02d", 1:P)

# true niche: depends on v01-v03 only
pres    <- rbinom(nrow(L), 1,
                  plogis(-3.0 + 1.8 * L[, 1] - 1.4 * L[, 2] + 1.0 * L[, 3]
                         - 0.7 * L[, 1] * L[, 2]))

# TRUE landscape prevalence
pi_land <- mean(pres) 
vars    <- names(env)[1:K]

# sample data from a simulated clustered survey
#  to make training data
n_tr <- 500; rad <- 0.22
sx <- pmin(pmax(0.5 + rnorm(n_tr, 0, rad), 0), 1)
sy <- pmin(pmax(0.5 + rnorm(n_tr, 0, rad), 0), 1)
tr_cells <- cellFromXY(env, cbind(sx, sy))

train <- as.data.frame(L[tr_cells, 1:K])
names(train) <- vars

train$pa <- factor(
  ifelse(pres[tr_cells] == 1, "pres", "abs"),
  levels = c("abs", "pres")
  ) # caret needs the outcome as a factor

round(pi_land, 3)

## ----eval-set-----------------------------------------------------------------
pool <- setdiff(1:ncell(env), tr_cells)
pp   <- pool[pres[pool] == 1]
pa   <- pool[pres[pool] == 0]
ev_cells <- c(pp, sample(pa, 3 * length(pp))) # ~1:3 presence:absence
eval <- as.data.frame(L[ev_cells, 1:K]); names(eval) <- vars
y    <- pres[ev_cells]
round(mean(y), 3) # enriched design prevalence

## ----fit, message = FALSE, warning = FALSE------------------------------------
# spatial folds: train-to-test distances matched to the prediction geography
tr_pts <- st_as_sf(
  data.frame(
    x = xy[tr_cells, 1], 
    y = xy[tr_cells, 2]
    ),
  coords = c("x", "y"), 
  crs = "EPSG:3035"
  )

# spatial folds: create spatial CV folds // these used for
# obtaining the AOA
folds  <- knndm(tpoints = tr_pts, modeldomain = env, k = 5)

## fit a model using caret
m <- train( 
  x = train[vars], y = train$pa,
  method = "glm", family = "binomial",
  trControl = trainControl(
    method = "cv",
    index = folds$indx_train,
    indexOut = folds$indx_test,
    savePredictions = "final", 
    classProbs = TRUE
    )
  )

## predict the model onto the held out test data
## giving us the prredicted probalities to go along 
## with the known preseence/ absences.
## note that caret produces a two column prediction (pres, abs)
# we only need the 'pres' column to score it. 
prob <- predict(m, eval, type = "prob")[, "pres"] 

# AOA from CAST, referenced on the TRAINING PRESENCES only
pres_rows <- train$pa == "pres"
aoa_r  <- aoa(
  newdata = env[[vars]], 
  train = train[pres_rows, vars], 
  verbose = FALSE
  )
di <- terra::extract(aoa_r$DI, xy[ev_cells, ])[, 1]
in_aoa <- di <= aoa_r$parameters$threshold # keep interpolation points only

## ----honest-------------------------------------------------------------------
truth <- y[in_aoa]
pred  <- prob[in_aoa]
pi0   <- mean(truth) # in-AOA (design) prevalence

## ----reported-----------------------------------------------------------------
pr_auc(truth, pred) # PR-AUC at the sample (design) prevalence

## ----summary-route------------------------------------------------------------
reported <- pr_auc(truth, pred) # the reported scalar, at its design prevalence
pt <- seq(0.001, 0.25, by = 0.002) # threshold probabilities

rec <- ap_scalar_to_prev(reported, pi0 = pi0, pi_target = pi_land)
rec[c("mu", "implied_roc_auc", "ap_target")]

nb_sum <- nb_binormal(rec$mu, pi_land, pt)

# plausibility band: map an assumed +/- 0.04 spread in the reported PR-AUC
# through to the curve (one-sided lower, the decision-relevant edge).
band_sum <- nb_binormal_band(reported, pi_land, pt, spread = 0.04, pi0 = pi0)

## ----pointwise-route----------------------------------------------------------
cox_calibration(truth, pred) # intercept, slope

pred_rc <- recalibrate_to_prevalence(pred, pi0, pi_land)

nb_pt <- nb_exact(truth, pred_rc, pi_land, pt)

# bootstrap band: one-sided lower 80% (the decision-relevant downside).
# RNGkind + seed make the parallel resampling reproducible.
RNGkind("L'Ecuyer-CMRG"); set.seed(1)
ci_pt <- nb_exact_ci(truth, pred_rc, pi_land, pt,
                     B = 999, level = 0.8, cores = 2)

nb_all <- nb_treat_all(pi_land, pt) # treat-none is identically 0

## ----figure, fig.cap = "Decision curve for the fitted SDM at the landscape prevalence, by both routes, with the survey-all / survey-none references. The shaded bands are the one-sided lower limits: the 80% bootstrap band (per-point) and the +/- 0.04 PR-AUC plausibility band (summary)."----
df <- rbind(
  data.frame(
    pt = pt, nb = nb_pt,  lo = ci_pt$lower,
    strat = "SDM per-point (raw data)"),
  data.frame(
    pt = pt, nb = nb_sum, lo = band_sum$lower,
    strat = "SDM summary (reported PR-AUC)"),
  data.frame(
    pt = pt, nb = nb_all, lo = NA,
    strat = "Survey all"),
  data.frame(
    pt = pt, nb = 0, lo = NA,
    strat = "Survey none")
)

ggplot(df, aes(pt, nb, colour = strat)) +
  geom_ribbon(data = subset(df, !is.na(lo)),
              aes(ymin = lo, ymax = nb, fill = strat),
              colour = NA, alpha = 0.15, show.legend = FALSE) +
  geom_line(linewidth = 0.9) +
  coord_cartesian(ylim = c(-0.02, pi_land * 1.1)) +
  scale_x_continuous(labels = scales::percent) +
  labs(
    x = expression(Threshold ~ probability ~ p[t]), 
    y = "Net benefit",
    colour = NULL,
    title = sprintf(
      "Two routes to the decision curve at %.0f%% landscape prevalence",
      100 * pi_land
      )
    ) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "top")

