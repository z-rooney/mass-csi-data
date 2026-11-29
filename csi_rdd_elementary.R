# Exploratory RDD: effect of CSI support on Title I elementary schools (MA)
# Data: elementary_rdd_2025.csv (one row per Title I elementary school)
# This file originally generated using Claude AI, modified during usage for learning purposes


# Key columns
#   run        = 2025 continuous accountability score minus the CSI cutoff
#                (cutoff = bottom 5% of all Title I non-high schools; negative = CSI side)
#   csi_2025   = 1 if school was CSI in 2025
#   tgt_2025   = 2025 annual criterion-referenced target %  (baseline / placebo)
#   tgt_2026   = 2026 annual criterion-referenced target %  (main outcome)
#   index_2026, pctile_2026 = 2026 normative measures (note: blend in 2024-25 data)


# Load necessary libraries first
# Install once, but load every session
library(rdrobust)
library(rddensity)


# Assigns CSV file to variable data (choose whatever variable you want)
# Second parameter specifies that the org column is characters not numbers
data <-read.csv("elementary_rdd_2025.csv", colClasses = c(org = "character"))


# rdrobust treats the side ABOVE the cutoff as "treated"
# CSI schools are BELOW, so flip the sign so CSI = right of 0 
# This is why there's a negative in front of data$run
data$x <- -data$run  # assigns the run column with reversed sign to a new column called x
data$gain <- data$tgt_2026 - data$tgt_2025 # assigns difference between 2026 and 2025 targets to new column gain
#
#
# ---- 1. Is the cutoff sharp? ----
# The table this generates should show every CSI school (15) on one side
table(below_cutoff = data$run < 0, csi = data$csi_2025)
#
#
# ---- 2. How do the plots look? ----
# You're looking for whether there's a visible jump at the cutoff (0)
# But also, you're comparing the first plot to the second ("placebo") plot

# Try changing p (polynomial order) - this changes restrictions on line
## If p = 1 then it is a linear best fit, if it is p = 2 it can be parablic, etc.
# Try adding a parameter for nbins = c(left, right), 
## left and right can be different numerical values
## for example nbins = c(25, 5),

rdplot(data$tgt_2026, data$x, c = 0, 
       p = 1,
       x.label = "Distance from CSI cutoff (CSI to the right)",
       y.label = "2026 annual target %",
       title = "True Cutoff")
# tested p = 2, gap still present although it switches to non-CSI above CSI
# tested nbins changes, no major impact

rdplot(data$tgt_2025, data$x, c = 0, 
       p = 1,
       x.label = "Distance from CSI cutoff (CSI to the right)",
       y.label = "2025 annual target %",
       title = "Placebo")
# tested with p=2, gap still present and very odd looking with parabola on CSI side


# ---- 3. Estimates ----
# Default: local linear, triangular kernel, data-driven bandwidth.
# Report the "Robust" row (bias-corrected CI and p-value).
summary(rdrobust(data$tgt_2026, data$x, c = 0))
summary(rdrobust(data$tgt_2025, data$x, c = 0))   # placebo
summary(rdrobust(data$gain,     data$x, c = 0))   # change score


# ---- 4. Sensitivity: does the answer depend on the bandwidth? ----
# With ~15 CSI schools, expect wide intervals. Edit the bandwidths to taste.
for (h in c(4, 6, 8, 10)) {
  r <- rdrobust(data$tgt_2026, data$x, c = 0, h = h)
  cat("h =", h, " est =", round(r$coef[1], 2),
      " robust p =", round(r$pv[3], 3),
      " N left/right =", r$N_h, "\n")
}


# ---- 5. Density check around the cutoff ----
# Interpret with care: based on the data, the cutoff seems to be 
# a rank among ALL Title I non-high schools, so the elementary subset 
# can look lumpy at the line for mechanical reasons.
summary(rddensity(X = data$x, c = 0))
