###############################################################################
# run_all.R
# Master script — runs the full NBA analytics pipeline in order.
#
# Usage:  Rscript run_all.R          (from the nba-analytics/ directory)
#    or:  source("R/run_all.R")      (from an R session in nba-analytics/)
###############################################################################

# Ensure working directory is nba-analytics/
if (!file.exists("R/01_data_preparation.R")) {
  stop("Please run this script from the nba-analytics/ directory.")
}

# Create output directories if needed
dir.create("data", showWarnings = FALSE)
dir.create("output", showWarnings = FALSE)

cat("=== NBA Strategy & Roster Construction Analytics ===\n\n")

scripts <- c(
  "R/01_data_preparation.R",
  "R/02_pca_analysis.R",
  "R/03_lasso_model.R",
  "R/04_player_index.R",
  "R/05_superteam_analysis.R",
  "R/06_visualizations.R"
)

for (script in scripts) {
  cat(sprintf("\n--- Running %s ---\n", script))
  source(script)
  cat(sprintf("--- Done: %s ---\n", script))
}

cat("\n=== Pipeline complete. ===\n")
cat("Data files:   data/\n")
cat("Model output: output/\n")
cat("Plots:        output/plot_*.png\n")
