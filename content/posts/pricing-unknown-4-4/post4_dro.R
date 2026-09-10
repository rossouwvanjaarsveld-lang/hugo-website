# Post 4: Wasserstein DRO buffer sizing.
#
# Consumes posts 1-3 through post4_inputs.R. The bank-month outflow panel is
# the only synthetic object; swap load_panel() for the real pooled BA 900 series.
#
# Sign convention: xi > 0 is an OUTFLOW. Everything is a fraction of deposits.
# Get this backwards and the CVaR silently becomes a measure of inflows.

suppressMessages({
  library(ggplot2); library(dplyr); library(tidyr); library(scales); library(patchwork)
})
source("post4_inputs.R")
S <- load_series(); validate_series(S)
set.seed(20260622)

BG<-"#1b1b1d"; PANEL<-"#202024"; FG<-"#d8d8dc"; GRID<-"#37373c"
ACCENT<-"#48b9c7"; ACCENT2<-"#e0a458"; WARN<-"#d65f5f"; MUTE<-"#8a8a90"
theme_slate <- function() theme_minimal(base_size = 13) + theme(
  plot.background=element_rect(fill=BG,colour=NA), panel.background=element_rect(fill=PANEL,colour=NA),
  panel.grid=element_line(colour=GRID,linewidth=.3), panel.grid.minor=element_blank(),
  text=element_text(colour=FG), axis.text=element_text(colour=FG),
  plot.title=element_text(colour=FG,face="bold",size=14),
  plot.subtitle=element_text(colour=FG,size=9.5),
  legend.position="top", legend.background=element_rect(fill=PANEL,colour=NA),
  legend.key=element_rect(fill=PANEL,colour=NA))


# Book to LCR buckets ---------------------------------------------------------
# Composition and betas are real. The two lines below are not: BA 900 carries no
# stable/less-stable tag (that lives in BA 325) so the retail split and the term
# 30-day fraction are judgement. They move NCO_reg materially, so sensitivity-
# test them before quoting the number anywhere that matters.
retail_frac <- c(operational=.55, notice=.45, savings=.95, term=.50)
term_30d    <- 0.14

w   <- S$w / sum(S$w)
ins <- S$codi_by_value
RW  <- c(stable_retail=.05, less_stable_retail=.10,
         wholesale_oper=.25, wholesale_nonop=.40, term_within30=.10)

BT <- do.call(rbind, c(
  lapply(c("operational","notice","savings"), function(k) {
    r <- w[[k]]*retail_frac[[k]]; nr <- w[[k]]*(1-retail_frac[[k]])
    # only operational money earns the operational weight; notice is non-op
    wh <- if (k == "operational") "wholesale_oper" else "wholesale_nonop"
    rbind(data.frame(cat=k, bucket="stable_retail",      amt=r*ins),
          data.frame(cat=k, bucket="less_stable_retail", amt=r*(1-ins)),
          data.frame(cat=k, bucket=wh,                   amt=nr))
  }),
  list(data.frame(cat="term", bucket="term_within30", amt=w[["term"]]*term_30d),
       data.frame(cat="term", bucket="excluded",      amt=w[["term"]]*(1-term_30d)))))

BT$rw  <- ifelse(BT$bucket == "excluded", 0, RW[BT$bucket])
BT$nco <- BT$amt * BT$rw
NCO_reg <- sum(BT$nco)
uninsured_share <- 1 - ins


# The outflow panel -----------------------------------------------------------
# Synthetic, but calibrated to post 1 rather than invented: balances are
# permanent so flows are near-white, BA100 growth becomes an inflow drift, and
# between-bank variance is tiny. Category vols are ordered to match the runoff
# weights, which means the tail attribution is circular. Don't read it as a
# finding.
CATS <- names(w)
N_BANKS <- 5L
N_MONTHS <- 96L
drift_m <- -S$growth_ann / 12
sd_c   <- c(operational=.0055, notice=.0085, savings=.0045, term=.010)
load_c <- c(operational=.60,   notice=1.10,  savings=.35,   term=1.30)
re_sd  <- c(operational=.0013, notice=.0020, savings=.0010, term=.0022)

load_panel <- function() {
  # Real version: data.frame(bank, month, <one col per category>) of monthly net
  # outflow rates over opening stock, pooled across the majors.
  u <- matrix(rnorm(N_BANKS*length(CATS), 0, rep(re_sd, each=N_BANKS)), nrow=N_BANKS)
  rows <- vector("list", N_BANKS*N_MONTHS); k <- 1
  for (b in 1:N_BANKS) for (t in 1:N_MONTHS) {
    r <- runif(1)
    stress <- if (r < .015) rgamma(1, 2.0, scale=.020)
              else if (r < .10) rgamma(1, 1.3, scale=.013)
              else 0
    rows[[k]] <- c(bank=b, month=t,
                   setNames(drift_m + u[b,] + rnorm(length(CATS), 0, sd_c) + load_c*stress, CATS))
    k <- k + 1
  }
  as.data.frame(do.call(rbind, rows))
}

set.seed(20260622)   # seed here so call order upstream cannot change the panel
panel <- load_panel()
contrib <- sweep(as.matrix(panel[CATS]), 2, w, `*`)
panel$xi <- rowSums(contrib)
xi <- panel$xi; bank <- panel$bank


# Pooling ---------------------------------------------------------------------
# Balanced one-way ANOVA, method of moments. Bank effects come out as nuisance
# parameters. With five groups sigma_u is barely identified, so treat the ICC as
# indicative and don't put a standard error on it without bootstrapping.
grand <- mean(xi)
bank_means <- tapply(xi, bank, mean)
n <- N_MONTHS
MSB <- n * sum((bank_means - grand)^2) / (N_BANKS - 1)
MSW <- sum(sapply(1:N_BANKS, \(b) sum((xi[bank==b] - bank_means[b])^2))) / (N_BANKS*(n-1))
sigma_e <- sqrt(MSW)
sigma_u <- sqrt(max((MSB - MSW)/n, 0))   # MoM can go negative; clamp at zero
ICC <- sigma_u^2 / (sigma_u^2 + sigma_e^2)

# Predictive for an unobserved bank. Convolution by resampling rather than a
# normal draw, so the stress tail survives.
u_hat <- as.numeric(bank_means - grand)
resid <- unlist(lapply(1:N_BANKS, \(b) xi[bank==b] - bank_means[b]))
M <- 1000000L   # alpha=0.975 leaves only M/40 tail draws; 2e5 was too few
marg <- grand + sample(u_hat, M, TRUE) + sample(resid, M, TRUE)


# Buffer and anchors ----------------------------------------------------------
cvar <- function(x, a) { v <- quantile(x, a); mean(x[x >= v]) }
CVAR <- cvar(marg, ALPHA)   # ALPHA from post4_inputs.R
VAR  <- as.numeric(quantile(marg, ALPHA))

# Worst-case CVaR over a W1 ball is NOT empirical + eps. Rockafellar-Uryasev
# puts (1-alpha) in the denominator of the integrand, so the Lipschitz constant
# of the loss is 1/(1-alpha) = 40 here, and Esfahani-Kuhn gives
#     sup_Q CVaR_a^Q(xi - B) = CVaR_a(xi) + eps/(1-alpha).
# Drop the 1/(1-alpha) and every radius comes out 40x too small. Buffer
# LEVELS are unaffected either way; only the radius scale moves.
LEV    <- 1/(1-ALPHA)
B_star <- function(eps) CVAR + eps*LEV
eps_of <- function(B)   pmax((B - CVAR)/LEV, 0)

# Statistical radius by bootstrap, not a concentration bound with a fudged
# constant. For two equal-size 1-D empiricals, W1 = mean|sort(x)-sort(y)|.
w1 <- function(x,y) mean(abs(sort(x) - sort(y)))
set.seed(20260622)
eps_stat <- as.numeric(quantile(
  replicate(400, w1(xi, sample(xi, length(xi), replace=TRUE))), 0.95))

eps_reg  <- eps_of(NCO_reg)

# Runnable base. NOT uninsured_share: ~34% of the book is term money sitting
# beyond 30 days and it cannot leave inside the LCR window whether CODI insures
# it or not. Earlier drafts used the 77% figure and overstated the run anchor
# by nearly a third.
RUNNABLE_BUCKETS <- c("less_stable_retail","wholesale_oper","wholesale_nonop","term_within30")
runnable <- sum(BT$amt[BT$bucket %in% RUNNABLE_BUCKETS])

B_run       <- max(KAPPA_REF*runnable, CVAR)
eps_run_ref <- eps_of(B_run)

# What the sector actually holds, and the run severity that implies.
B_obs <- SECTOR_LCR * NCO_reg
implied_kappa <- B_obs / runnable

# The same three buffers expressed as LCR ratios, which is the unit a treasurer
# actually thinks in. LCR = HQLA / NCO, so dividing any buffer by NCO gives the
# ratio that buffer corresponds to. Minimum is 100% by definition.
LCR_min <- 1.00
LCR_run <- B_run / NCO_reg        # the run anchor, as an LCR
LCR_obs <- SECTOR_LCR             # what the sector actually runs


# Bridge ----------------------------------------------------------------------
# all_iea not core_iea here: LCR outflows are computed on the whole deposit base
# including NCDs and repo, which is where the flighty money lives. Post 3 used
# core because the hedge only touches NMDs. Pre-tax throughout.
to_nim <- S$all_iea
to_roe <- to_nim * S$leverage

drag_dep_bps <- function(B) SPREAD * B * 1e4
drag_nim_bps <- function(B) drag_dep_bps(B) * to_nim
drag_roe_bps <- function(B) drag_dep_bps(B) * to_roe
marginal_cost_roe <- drag_roe_bps(0.01)


if (!interactive()) {
  cat(sprintf("series inputs: %s\n", S$source))
  cat(sprintf("composition  : oper %.1f%% / notice %.1f%% / savings %.1f%% / term %.1f%%\n",
              100*w[1], 100*w[2], 100*w[3], 100*w[4]))
  cat(sprintf("CODI insured %.0f%% by value\n", 100*ins))
  cat(sprintf("regulatory NCO %.2f%%\n", 100*NCO_reg))
  cat(sprintf("sigma_u %.3f%%  sigma_e %.3f%%  ICC %.1f%%\n",
              100*sigma_u, 100*sigma_e, 100*ICC))
  cat(sprintf("VaR %.2f%%  CVaR %.2f%%\n", 100*VAR, 100*CVAR))
  cat(sprintf("runnable (uninsured, <=30d) %.1f%%\n", 100*runnable))
  cat(sprintf("eps: stat %.2f%%  reg %.2f%%  run %.2f%%\n",
              100*eps_stat, 100*eps_reg, 100*eps_run_ref))
  cat(sprintf("buffers: LCR %.1f%%  run %.1f%%  sector-observed %.1f%%\n",
              100*NCO_reg, 100*B_run, 100*B_obs))
  cat(sprintf("implied kappa from observed surplus: %.0f%%\n", 100*implied_kappa))
  cat(sprintf("carry at reg %.0f bps ROE, at run %.0f bps ROE, marginal %.0f bps/pt\n",
              drag_roe_bps(NCO_reg), drag_roe_bps(B_run), marginal_cost_roe))
}

# Consistency guards. These run on every render; a silent drift fails here
# rather than reaching the published post.
stopifnot(
  "buffer/radius inversion is self-consistent" =
    abs(B_star(eps_reg) - NCO_reg) < 1e-9 && abs(B_star(eps_run_ref) - B_run) < 1e-9,
  "run buffer is kappa times the runnable base" =
    abs(B_run - KAPPA_REF*runnable) < 1e-9,
  "runnable base excludes termed money"        = runnable < (1 - ins),
  "bucket weights partition the book"          = abs(sum(BT$amt) - 1) < 1e-9,
  "NCO is the weighted sum of buckets"         = abs(NCO_reg - sum(BT$amt*BT$rw)) < 1e-12,
  "anchors are ordered as published"           = CVAR < NCO_reg && NCO_reg < B_run && B_run < B_obs,
  "run radius exceeds the LCR radius"          = eps_run_ref > eps_reg,
  "VaR below CVaR"                             = VAR < CVAR,
  "CVaR leverage is 1/(1-alpha)"               = abs(LEV - 40) < 1e-9
)
