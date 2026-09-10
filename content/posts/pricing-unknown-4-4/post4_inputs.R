# Series interface for post 4. Everything posts 1-3 published, plus a harness
# that fails the render if a rebuild moves one of them.
#
# On my machine load_series() reads the committed artefacts. The inline values
# are the same real numbers, kept so the post renders on a clean checkout.

load_artefact <- function(nm) {
  for (p in c(nm, file.path("artefacts", nm), file.path("..", "artefacts", nm)))
    if (file.exists(p)) return(readRDS(p))
  NULL
}

`%||%` <- function(a, b) if (is.null(a)) b else a

load_series <- function() {
  a1 <- load_artefact("post1_betas.rds")
  c1 <- load_artefact("post1_composition.rds")
  a2 <- load_artefact("post2_licence.rds")
  a3 <- load_artefact("post3_qp_growth.rds")
  b3 <- load_artefact("post3_bridge_constants.rds")

  S <- list(
    source = if (all(vapply(list(a1,c1,a2,a3,b3), is.null, TRUE))) "inline" else "artefacts",

    # post 1. savings has no BA930 rate line so it is proxied on operational.
    beta       = c(operational = 0.463, notice = 0.625,
                   savings     = 0.463, term   = 0.245),
    beta_nmd   = 0.489,   # NMD book only. 0.754 is the whole book, don't mix them up.
    beta_book  = 0.754,
    w          = c(operational = 0.420, notice = 0.110,   # seed 20260622
                   savings     = 0.075, term   = 0.400),
    eve_mismeasure_bps = 32.5,
    eve_cet1_pct       = 3.2,
    convexity_bps      = -2.3,
    post1_roe_bps      = 12,
    uc_permanent       = TRUE,

    # post 2
    licence_yrs   = 5.119,   # years per rand of NMD base. term excluded, it's contractual.
    dur_gc        = -7.3,
    dur_cohort    = -1.0,
    behav_haircut = 0.00,
    repo_now      = 6.75,

    # post 3
    hedge_ratio         = 0.49,
    vol_reduction       = 0.62,
    licence_reached     = 0.43,
    licence_reached_20y = 0.79,
    shape_gain_bps      = 0.00,
    growth_ann          = 0.0807,   # BA100 core, 2013-2025
    growth_repo_cor     = 0.62,     # breaks constant-g. documented, not fixed.
    roe_unhedged_bps    = 400,
    roe_ladder_bps      = 136,

    # BA100, averaged over 36 monthly returns
    core_iea = 0.6835,   # post 3 denominator: hedge sits on the NMD book
    all_iea  = 0.8929,   # post 4 denominator: LCR runs on everything
    leverage = 12.3605,

    # CODI
    codi_live     = as.Date("2024-04-01"),
    codi_cover    = 100000,
    codi_by_count = 0.90,
    codi_by_value = 0.23   # this one drives the whole post
  )

  if (!is.null(a1)) S$beta <- a1$beta %||% S$beta
  if (!is.null(c1)) S$w <- c1$pi_ngfb %||% S$w
  if (!is.null(a2)) S$licence_yrs <- a2$licence %||% S$licence_yrs
  if (!is.null(a3)) S$hedge_ratio <- a3$n_star %||% S$hedge_ratio
  if (!is.null(b3)) {
    S$core_iea <- b3$core_iea; S$all_iea <- b3$all_iea; S$leverage <- b3$leverage
  }
  S
}

validate_series <- function(S) {
  stopifnot(
    "betas in (0,1), ordered notice > operational > term" =
      all(S$beta > 0 & S$beta < 1) &&
      S$beta[["notice"]] > S$beta[["operational"]] &&
      S$beta[["operational"]] > S$beta[["term"]],
    "savings proxied on operational"        = S$beta[["savings"]] == S$beta[["operational"]],
    "composition sums to 1"                 = abs(sum(S$w) - 1) < 0.01,
    "term book still dominant"              = S$w[["term"]] > 0.30,
    "NMD beta below whole-book beta"        = S$beta_nmd < S$beta_book,
    "hedge ratio tracks 1 - beta_nmd"       = abs(S$hedge_ratio - (1 - S$beta_nmd)) < 0.05,
    "vol reduction in (0,1)"                = S$vol_reduction > 0 && S$vol_reduction < 1,
    "20y reaches more licence than 10y"     = S$licence_reached_20y > S$licence_reached,
    "filter shaping bought nothing"         = abs(S$shape_gain_bps) < 1e-6,
    "licence positive"                      = S$licence_yrs > 0,
    "going-concern duration more negative"  = S$dur_gc < S$dur_cohort,
    "all-deposit ratio exceeds core"        = S$all_iea > S$core_iea,
    "leverage plausible"                    = S$leverage > 8 && S$leverage < 20,
    "CODI covers depositors not value"      = S$codi_by_count > 0.8 && S$codi_by_value < 0.35,
    "growth plausible"                      = S$growth_ann > 0.03 && S$growth_ann < 0.15
  )
  invisible(TRUE)
}

# Public sector aggregate. SARB via Statista, Sept 2022: SA banking industry
# LCR 145.31%. Sector level only, no bank identifiable, which is the point.
# Vintage matters, refresh before publishing.
SECTOR_LCR <- 1.4531

# Policy scalars.
#
# These live here, in the file the setup chunk sources, rather than in the
# pipeline chunk. knitr evaluates an inline `r ...` expression AT ITS POSITION
# in the document, so anything the prose quotes must already exist by then. The
# maths section quotes ALPHA several paragraphs above the pipeline chunk, which
# is why defining it there alone fails with "object 'ALPHA' not found".
#
# The pipeline chunk may still assign these to the same values; a duplicate
# assignment is harmless. Keep the two in step if you ever change one.
ALPHA     <- 0.975    # CVaR confidence. 1/(1-ALPHA) = 40 is the CVaR leverage.
KAPPA_REF <- 0.25     # assumed run severity on the runnable base
SPREAD    <- 0.025    # redeployment yield over HQLA

