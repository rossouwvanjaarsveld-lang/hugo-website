# Figures for post 4. Needs post4_dro.R in scope.
if (!exists("CVAR")) source("post4_dro.R")

# 1. the series spine. residual axis is illustrative, not fitted.
spine <- data.frame(
  post = factor(c("Post 1","Post 2","Post 3","Post 4"), levels=paste("Post",1:4)),
  x    = 1:4,
  headline = c("Balances are permanent.\nGradual rate-chasing is inert.",
               "So the risk duration cannot\nprice is the discrete run.",
               "The hedge reaches 79% of the\nlicence. Value risk remains.",
               "Price the run you cannot\nobserve. That is the radius."),
  residual = c(0.72, 0.46, 0.21, 0.00))
p1 <- ggplot(spine, aes(x, residual)) +
  geom_step(direction="hv", colour=ACCENT, linewidth=1.1) +
  geom_point(size=3.4, colour=ACCENT) +
  geom_text(aes(label=headline, hjust=c(0,0,0,1)), colour=FG, size=3.0,
            lineheight=.95, nudge_y=.115, nudge_x=c(.06,.06,.06,-.06)) +
  geom_text(aes(label=post), vjust=2.4, colour=ACCENT2, size=3.4, fontface="bold") +
  scale_x_continuous(breaks=1:4, labels=NULL, limits=c(.6,4.3)) +
  scale_y_continuous(labels=percent, limits=c(-.08,1.0)) +
  labs(title="The series spine: each post removed a channel until only the run was left",
       subtitle="Vertical axis: share of the deposit rate risk still unexplained after each post",
       x=NULL, y="unexplained risk") +
  theme_slate() + theme(axis.text.x=element_blank())
ggsave("p4_fig1_spine.png", p1, width=9.4, height=4.6, dpi=140, bg=BG)

# 2. the ball. purely conceptual, no data touched.
xg <- seq(-4,10,length.out=500)
demp <- dnorm(xg,-0.7,1.4); dworst <- .72*dnorm(xg,-0.7,1.4)+.28*dnorm(xg,5.2,1.6)
dd <- rbind(data.frame(x=xg,d=demp,who="your history  (P-hat)"),
            data.frame(x=xg,d=dworst,who="a worst case in the ball  (Q*)"))
pA <- ggplot(dd, aes(x,d,fill=who,colour=who)) +
  geom_area(position="identity", alpha=.30, linewidth=.9) +
  annotate("curve", x=.4,xend=4.6,y=.20,yend=.075,curvature=-.34,
           arrow=arrow(length=unit(.18,"cm")), colour=FG, linewidth=.5) +
  annotate("curve", x=-.4,xend=6.1,y=.13,yend=.045,curvature=-.30,
           arrow=arrow(length=unit(.18,"cm")), colour=FG, linewidth=.5) +
  annotate("text", x=3.4,y=.245, label="shovel mass into the tail —\npay by the distance moved",
           colour=FG, size=3, lineheight=.95) +
  scale_fill_manual(values=c(ACCENT,MUTE)) + scale_colour_manual(values=c(ACCENT,MUTE)) +
  scale_x_continuous(labels=percent_format(scale=1,suffix="%")) +
  labs(title="A \u00b7 Reshaping the pile (optimal transport)",
       x="monthly net outflow", y="probability mass") +
  theme_slate() + theme(legend.title=element_blank(), axis.text.y=element_blank(),
                        legend.text=element_text(size=8.5))
th <- seq(0,2*pi,length.out=200); circ <- data.frame(x=cos(th), y=sin(th))
.rng <- .Random.seed          # decorative only; restore the stream afterwards
set.seed(1); dots <- data.frame(a=runif(12,0,2*pi), r=sqrt(runif(12))*.9)
.Random.seed <- .rng
dots$x <- dots$r*cos(dots$a); dots$y <- dots$r*sin(dots$a)
ang <- 25*pi/180; qx <- cos(ang); qy <- sin(ang)
pB <- ggplot() +
  geom_polygon(data=circ, aes(x,y), fill=ACCENT, alpha=.06, colour=ACCENT, linewidth=.7) +
  geom_point(data=dots, aes(x,y), colour=FG, alpha=.22, size=1.2) +
  geom_segment(aes(x=0,y=0,xend=qx,yend=qy), colour=ACCENT2,
               arrow=arrow(length=unit(.2,"cm")), linewidth=.8) +
  annotate("text", x=qx*.5,y=qy*.5+.13, label="epsilon", parse=TRUE, colour=ACCENT2, size=4.5) +
  geom_point(aes(0,0), colour=ACCENT, size=3.2) +
  annotate("text", x=0,y=-.17, label="P-hat\nyour history", colour=ACCENT, size=3, vjust=1, lineheight=.9) +
  geom_point(aes(-.45,.5), colour=FG, size=2.4) +
  annotate("text", x=-.45,y=.5, label="P\ntruth (unknown)", colour=FG, size=3, vjust=-.4, lineheight=.9) +
  geom_point(aes(qx,qy), colour=WARN, size=2.8) +
  annotate("text", x=qx+.05,y=qy+.02, label="Q*\nthe run", colour=WARN, size=3, hjust=0, vjust=.4, lineheight=.9) +
  annotate("segment", x=-1.05,xend=1.05,y=-1.32,yend=-1.32, colour=FG, alpha=.5,
           arrow=arrow(length=unit(.18,"cm"))) +
  annotate("text", x=0,y=-1.5, label="direction of worse outflows / higher loss",
           colour=FG, alpha=.7, size=2.9) +
  coord_equal(xlim=c(-1.55,1.7), ylim=c(-1.62,1.35), clip="off") +
  labs(title="B \u00b7 ...within a budget (the ball)",
       subtitle="every distribution reachable for \u2264 \u03b5 of shovelling") +
  theme_void() + theme(plot.background=element_rect(fill=BG,colour=NA),
    plot.title=element_text(colour=FG,face="bold",size=12,hjust=0),
    plot.subtitle=element_text(colour=FG,size=8.5,hjust=0), plot.margin=margin(6,10,6,6))
ggsave("p4_fig2_wasserstein.png", (pA|pB)+plot_layout(widths=c(1.08,1)),
       width=10, height=4.4, dpi=140, bg=BG)

# 3. net vs gross. illustrative numbers, the point is the shape.
ng <- data.frame(
  what=factor(c("Gross inflows","Gross outflows","Net change\n(all BA 900 shows)"),
              levels=c("Gross inflows","Gross outflows","Net change\n(all BA 900 shows)")),
  val=c(9,-8,1), fill=c(ACCENT,WARN,ACCENT2))
p3 <- ggplot(ng, aes(what,val,fill=fill)) +
  geom_col(width=.6, alpha=.9) + geom_hline(yintercept=0, colour=FG, linewidth=.4) +
  geom_text(aes(label=sprintf("%+d%%",val), vjust=ifelse(val>=0,-0.5,1.4)), colour=FG, size=4) +
  scale_fill_identity() +
  annotate("text", x=2,y=-10.7, colour=WARN, size=3, label="the 30-day run you must size for") +
  annotate("text", x=3,y=1, vjust=-2.6, colour=ACCENT2, size=3,
           label="the only thing the public series reveals") +
  coord_cartesian(ylim=c(-11.5,4)) +
  labs(title="Why net flows hide the run: BA 900 is net, not gross",
       subtitle="The same limit that made Post 1's competition test a null and Post 2's behavioural haircut zero",
       x=NULL, y="% of deposit base in the month") +
  theme_slate()
ggsave("p4_fig3_netgross.png", p3, width=8.6, height=4.6, dpi=140, bg=BG)

# 4. book to buckets.
lab <- c(stable_retail="Stable retail (CODI-insured)", less_stable_retail="Less-stable retail (uninsured)",
         wholesale_oper="Wholesale operational", wholesale_nonop="Wholesale non-operational",
         term_within30="Term maturing \u226430d", excluded="Term beyond 30d (LCR-invisible)")
B4 <- BT |> group_by(bucket) |> summarise(amt=sum(amt), nco=sum(nco), .groups="drop") |>
  mutate(bucket=factor(lab[bucket], levels=rev(lab))) |>
  pivot_longer(c(amt,nco), names_to="kind", values_to="v") |>
  mutate(kind=factor(ifelse(kind=="amt","share of deposit book","contribution to 30-day outflow"),
                     levels=c("share of deposit book","contribution to 30-day outflow")))
p4 <- ggplot(B4, aes(bucket, v, fill=kind)) +
  geom_col(position="dodge", width=.72, alpha=.92) +
  coord_flip() + scale_y_continuous(labels=percent) +
  scale_fill_manual(values=c(MUTE, WARN)) +
  labs(title="NGFB's real book, mapped to the LCR buckets",
       subtitle=sprintf("Composition is Post 1's canonical draw. Term is %.0f%% of the book \u2014 and %.0f%% of that never enters the 30-day test.",
                        100*w[["term"]], 100*(1-term_30d)),
       x=NULL, y=NULL, fill=NULL) +
  theme_slate() + theme(legend.position="top")
ggsave("p4_fig4_buckets.png", p4, width=10.2, height=4.8, dpi=140, bg=BG)

# 5. pooled marginal. per-bank curves are plotted faint here and must be
#    dropped entirely before this goes anywhere public.
xmax <- as.numeric(quantile(marg,.999))
p5 <- ggplot() +
  geom_density(data=panel, aes(xi, group=bank), colour=FG, alpha=.18, linewidth=.4) +
  geom_density(data=data.frame(marg), aes(marg), colour=ACCENT, linewidth=1.1) +
  geom_vline(xintercept=VAR, colour=ACCENT2, linetype="dashed") +
  geom_vline(xintercept=CVAR, colour=WARN, linetype="dashed") +
  annotate("text", x=VAR, y=Inf, label=sprintf(" VaR=%.1f%%",100*VAR), colour=ACCENT2,
           hjust=0, vjust=1.6, size=3.4) +
  annotate("text", x=CVAR, y=Inf, label=sprintf(" CVaR=%.1f%%",100*CVAR), colour=WARN,
           hjust=0, vjust=1.6, size=3.4) +
  coord_cartesian(xlim=c(min(marg), xmax)) + scale_x_continuous(labels=percent) +
  labs(title="Pooled marginal outflow distribution (random-effects predictive)",
       subtitle=sprintf("Grey = 5 pooled banks (suppressed in publication). ICC = %.1f%%, echoing Post 1's near-zero between-bank behavioural variance.",
                        100*ICC),
       x="Monthly net outflow rate (fraction of deposits, + = outflow)", y="density") +
  theme_slate()
ggsave("p4_fig5_marginal.png", p5, width=9.4, height=4.8, dpi=140, bg=BG)

# 6. the four anchors. this is the one that matters.
eps <- seq(0, .0030, length.out=500); d6 <- data.frame(eps, B=B_star(eps))
eps_obs <- eps_of(B_obs)
anch <- data.frame(
  eps=c(eps_reg, eps_stat, eps_run_ref, eps_obs),
  B  =c(NCO_reg, B_star(eps_stat), B_run, B_obs),
  lab=c(sprintf("LCR requirement\n\u03b5=%.2f%%", 100*eps_reg),
        sprintf("sampling error alone\n\u03b5=%.2f%%", 100*eps_stat),
        sprintf("run on 25%% of the\nrunnable base\n\u03b5=%.2f%%", 100*eps_run_ref),
        sprintf("what the sector holds\n(%.0f%% LCR)  \u03b5=%.2f%%", 100*SECTOR_LCR, 100*eps_obs)),
  col=c(ACCENT2, MUTE, WARN, "#7fc7a0"),
  ly =c(0.045, 0.078, 0.112, 0.150))      # staggered label heights, fixed column
p6 <- ggplot(d6, aes(eps,B)) +
  geom_line(colour=ACCENT, linewidth=1.2) +
  geom_segment(data=anch, aes(x=eps,xend=eps,y=.02,yend=B,colour=col), linetype="dotted") +
  geom_point(data=anch, aes(eps,B,colour=col), size=3.4) +
  geom_segment(data=anch, aes(x=eps,xend=.00305,y=B,yend=ly,colour=col),
               linewidth=.35, alpha=.55) +
  geom_text(data=anch, aes(.00315,ly,label=lab,colour=col), hjust=0,
            size=3.0, lineheight=.95, vjust=0.5) +
  scale_colour_identity() +
  scale_x_continuous(labels=percent_format(accuracy=.01), limits=c(0,.0052)) +
  scale_y_continuous(labels=percent, limits=c(.02,.185),
    sec.axis=sec_axis(~drag_roe_bps(.), name="buffer carry (bps of pre-tax ROE)")) +
  labs(title="How paranoid is each answer, on one scale",
       subtitle="Only the vertical positions are robust. The sampling anchor moves with the synthetic panel; the other three are arithmetic.",
       x=expression("Wasserstein radius "*epsilon*" (fraction of deposits)"),
       y=expression("required HQLA buffer "*B^"*")) +
  theme_slate()
ggsave("p4_fig6_anchors.png", p6, width=10.2, height=5.2, dpi=140, bg=BG)

# 7. the dial. breach curve is in-sample, see WDW.
epsd <- seq(0,.0030,length.out=400)
breach <- sapply(B_star(epsd), \(b) mean(marg>b))*100
roe <- drag_roe_bps(B_star(epsd)); sf <- max(breach)/max(roe)
d7 <- data.frame(epsd, breach, roe_s=roe*sf)
p7 <- ggplot(d7, aes(epsd)) +
  geom_vline(xintercept=eps_reg, colour=ACCENT2, alpha=.5) +
  geom_vline(xintercept=eps_run_ref, colour=WARN, alpha=.5) +
  geom_line(aes(y=breach), colour=WARN, linewidth=1.1) +
  geom_line(aes(y=roe_s), colour=ACCENT, linewidth=1.1) +
  annotate("text", x=eps_reg, y=max(breach), label=" LCR", colour=ACCENT2, size=3, hjust=0) +
  annotate("text", x=eps_run_ref, y=max(breach), label=" run", colour=WARN, size=3, hjust=0) +
  scale_x_continuous(labels=percent_format(accuracy=.01)) +
  scale_y_continuous(name="breach probability (%)",
    sec.axis=sec_axis(~./sf, name="buffer carry (bps of pre-tax ROE)")) +
  labs(title="The ALCO dial: paranoia bought (red), ROE foregone (teal)",
       subtitle=sprintf("One extra point of buffer costs %.0f bps of pre-tax ROE \u2014 the marginal cost Post 2 deferred to this post",
                        marginal_cost_roe),
       x=expression("Wasserstein radius "*epsilon)) +
  theme_slate() + theme(axis.title.y.left=element_text(colour=WARN),
                        axis.title.y.right=element_text(colour=ACCENT))
ggsave("p4_fig7_dial.png", p7, width=9.4, height=4.8, dpi=140, bg=BG)

# 8. the bridge. deliberately not a waterfall: these four bars are different
#    quantities and summing them would be nonsense.
brg <- data.frame(
  post = factor(rep(paste("Post",1:4), c(1,1,2,2)), levels=paste("Post",1:4)),
  item = c("Dynamic betas vs annual-review incumbent",
           "Franchise licence unhedged (value at risk)",
           "Unhedged NII volatility",
           "10y caterpillar at 49% \u2014 volatility remaining",
           "Buffer carry at the LCR radius",
           "Buffer carry at the run radius"),
  val  = c(S$post1_roe_bps,
           S$eve_cet1_pct*100,
           S$roe_unhedged_bps,
           S$roe_ladder_bps,
           drag_roe_bps(NCO_reg),
           drag_roe_bps(CVAR+eps_run_ref)),
  unit = c("income gained","capital at risk","earnings volatility","earnings volatility",
           "carry paid","carry paid"))
p8 <- ggplot(brg, aes(reorder(item,val), val, fill=unit)) +
  geom_col(width=.68, alpha=.92) +
  geom_text(aes(label=sprintf("%.0f", val)), hjust=-.18, colour=FG, size=3.4) +
  coord_flip(clip="off") +
  scale_fill_manual(values=c("income gained"=ACCENT, "capital at risk"=ACCENT2,
                             "earnings volatility"=MUTE, "carry paid"=WARN)) +
  scale_y_continuous(limits=c(0, max(brg$val)*1.15)) +
  labs(title="The series in one currency \u2014 and why it does not add up",
       subtitle="All in bps of pre-tax ROE, but four different quantities. Only same-coloured bars are comparable.",
       x=NULL, y="bps of pre-tax ROE", fill=NULL) +
  theme_slate() + theme(plot.margin=margin(8,34,8,8), legend.position="top",
                        plot.title=element_text(size=13))
ggsave("p4_fig8_bridge.png", p8, width=10.4, height=5.0, dpi=140, bg=BG)



# 9. funding mix. does terming out actually pay once you charge the premium?
RUNNABLE_B <- c("less_stable_retail","wholesale_oper","wholesale_nonop","term_within30")
avail_nonop <- sum(BT$amt[BT$bucket=="wholesale_nonop"])
mix_state <- function(shift_pts) {
  s <- min(shift_pts/100, avail_nonop)
  b <- BT
  b$amt[b$bucket=="wholesale_nonop"] <- b$amt[b$bucket=="wholesale_nonop"]*(1 - s/avail_nonop)
  b <- rbind(b, data.frame(cat="termed", bucket="excluded", amt=s, rw=0, nco=0))
  b$nco <- b$amt*b$rw
  rn <- sum(b$amt[b$bucket %in% RUNNABLE_B])
  list(shift=100*s, B_lcr=sum(b$nco), B_run=max(KAPPA_REF*rn, CVAR))
}
mix_base <- mix_state(0)
mix_row <- function(sp, tp) {
  m <- mix_state(sp)
  sav <- (mix_base$B_lcr - m$B_lcr)*SPREAD*1e4*S$all_iea*S$leverage
  cst <- (m$shift/100)*tp*S$all_iea*S$leverage*1e4
  data.frame(shift=m$shift, B_lcr=m$B_lcr, B_run=m$B_run, net=sav-cst)
}
g9 <- do.call(rbind, lapply(seq(0,100*avail_nonop,length.out=60), function(sp)
  do.call(rbind, lapply(c(60,80,100,120), function(tb){r<-mix_row(sp,tb/1e4); r$tp<-sprintf("%d bps",tb); r}))))
g9$tp <- factor(g9$tp, levels=c("60 bps","80 bps","100 bps","120 bps"))
p9 <- ggplot(g9, aes(shift, net, colour=tp)) +
  geom_hline(yintercept=0, colour=FG, alpha=.5) + geom_line(linewidth=1.05) +
  scale_colour_manual(values=c("60 bps"=ACCENT,"80 bps"="#7fc7a0","100 bps"=ACCENT2,"120 bps"=WARN)) +
  scale_x_continuous(labels=function(x) paste0(x,"%")) +
  labs(title="Terming out uninsured wholesale: does it pay?",
       subtitle="Net of the term premium. Breakeven is 100bp; pay more than that and the trade destroys value.",
       x="points of the deposit book termed beyond 30 days",
       y="net P&L (bps of pre-tax ROE)", colour="term premium") +
  theme_slate()
ggsave("p4_fig9_fundingmix.png", p9, width=9.4, height=4.8, dpi=140, bg=BG)

# 10. the gap widens. LCR relief (40% weight) outruns run relief (25% severity).
g10 <- do.call(rbind, lapply(seq(0,100*avail_nonop,length.out=60), function(sp){
  m <- mix_state(sp); data.frame(shift=m$shift, v=c(m$B_lcr,m$B_run),
    what=c("LCR requirement","Run-anchored buffer")) }))
p10 <- ggplot(g10, aes(shift, v, colour=what)) + geom_line(linewidth=1.1) +
  scale_colour_manual(values=c("LCR requirement"=ACCENT2,"Run-anchored buffer"=WARN)) +
  scale_y_continuous(labels=percent, limits=c(0,.16)) +
  scale_x_continuous(labels=function(x) paste0(x,"%")) +
  labs(title="Terming out improves the ratio faster than it improves the bank",
       subtitle="Non-op wholesale carries a 40% LCR weight but only 25% run severity, so the gap between them widens.",
       x="points of the deposit book termed beyond 30 days",
       y="required buffer (% of deposits)", colour=NULL) +
  theme_slate()
ggsave("p4_fig10_gap.png", p10, width=9.4, height=4.8, dpi=140, bg=BG)

# 11. what the sector's voluntary surplus is buying
ks <- seq(0.05,0.45,length.out=200)
d11 <- data.frame(k=ks, need=pmax(ks*runnable, CVAR))
p11 <- ggplot(d11, aes(k, need)) +
  geom_ribbon(data=subset(d11,need<=B_obs), aes(ymin=need,ymax=B_obs), fill=ACCENT, alpha=.13) +
  geom_ribbon(data=subset(d11,need>B_obs), aes(ymin=B_obs,ymax=need), fill=WARN, alpha=.15) +
  geom_line(linewidth=1.15, colour=FG) +
  geom_hline(yintercept=B_obs, colour="#7fc7a0", linewidth=1.05) +
  geom_hline(yintercept=NCO_reg, colour=ACCENT2, linewidth=1.05, linetype="dashed") +
  annotate("text", x=.06,y=B_obs, hjust=0, vjust=-0.6, colour="#7fc7a0", size=3.2,
           label=sprintf("held at %.0f%% LCR = %.1f%% of deposits", 100*SECTOR_LCR, 100*B_obs)) +
  annotate("text", x=.06,y=NCO_reg, hjust=0, vjust=-0.6, colour=ACCENT2, size=3.2,
           label=sprintf("100%% LCR minimum = %.1f%%", 100*NCO_reg)) +
  annotate("point", x=implied_kappa, y=B_obs, colour="#7fc7a0", size=3.2) +
  annotate("text", x=implied_kappa, y=B_obs, hjust=0, vjust=1.9, colour="#7fc7a0", size=3.2,
           label=sprintf("  cover runs out at %.0f%%", 100*implied_kappa)) +
  annotate("text", x=.43,y=max(d11$need), hjust=1, vjust=1, colour=FG, size=3.2, lineheight=.95,
           label="buffer the run\nwould require") +
  scale_x_continuous(labels=percent) + scale_y_continuous(labels=percent) +
  labs(title="What the sector's voluntary LCR surplus is actually buying",
       subtitle=sprintf("The surplus is priced insurance against a run. It covers everything up to %.0f%% and no further.",
                        100*implied_kappa),
       x="run severity: share of the runnable base that leaves in 30 days",
       y="buffer required (% of deposits)") +
  theme_slate()
ggsave("p4_fig11_surplus.png", p11, width=9.4, height=5.0, dpi=140, bg=BG)

cat("figures written\n")
