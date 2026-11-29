# Exploratory RDD: effect of CSI support on Title I elementary schools (MA)
# Data: elementary_rdd_2025.csv (one row per Title I elementary school)
#
# Key columns
#   run        = 2025 continuous accountability score minus the CSI cutoff
#                (cutoff = bottom 5% of all Title I non-high schools; negative = CSI side)
#   csi_2025   = 1 if school was CSI in 2025
#   tgt_2025   = 2025 annual criterion-referenced target %  (baseline / placebo)
#   tgt_2026   = 2026 annual criterion-referenced target %  (main outcome)
#   index_2026, pctile_2026 = 2026 normative measures (note: blend in 2024-25 data)
#
# NOTE: written to match the Python first look; not yet run in R. Check each step.

# install.packages(c("rdrobust", "rddensity", "rdd", "ggplot2"))   # first time only
library(rdrobust)
library(rddensity)
library(ggplot2)

d <- read.csv("elementary_rdd_2025.csv", colClasses = c(org = "character"))

# rdrobust treats the side ABOVE the cutoff as "treated".
# CSI schools are BELOW, so flip the sign so CSI = right of 0.
d$x <- -d$run
d$gain <- d$tgt_2026 - d$tgt_2025

# ---- 1. Is it sharp? (should show every CSI school on one side) ----
table(below_cutoff = d$run < 0, csi = d$csi_2025)

# ---- 2. Pictures first ----
# Try changing p (polynomial order) and nbins; look for a visible jump at 0.
rdplot(d$tgt_2026, d$x, c = 0, p = 1,
       x.label = "Distance from CSI cutoff (CSI to the right)",
       y.label = "2026 annual target %")

rdplot(d$tgt_2025, d$x, c = 0, p = 1,
       y.label = "2025 annual target % (placebo: no jump expected)")

# ---- 3. Estimates ----
# Default: local linear, triangular kernel, data-driven bandwidth.
# Report the "Robust" row (bias-corrected CI and p-value).
summary(rdrobust(d$tgt_2026, d$x, c = 0))
summary(rdrobust(d$tgt_2025, d$x, c = 0))   # placebo
summary(rdrobust(d$gain,     d$x, c = 0))   # change score

# ---- 4. Sensitivity: does the answer depend on the bandwidth? ----
# With ~15 CSI schools, expect wide intervals. Edit the bandwidths to taste.
for (h in c(4, 6, 8, 10)) {
  r <- rdrobust(d$tgt_2026, d$x, c = 0, h = h)
  cat("h =", h, " est =", round(r$coef[1], 2),
      " robust p =", round(r$pv[3], 3),
      " N left/right =", r$N_h, "\n")
}

# ---- 5. Density check around the cutoff ----
# Interpret with care: the cutoff is a rank among ALL Title I non-high schools,
# so the elementary subset can look lumpy at the line for mechanical reasons.
summary(rddensity(X = d$x, c = 0))
