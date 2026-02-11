###############################################################################
# 02_pca_analysis.R
# Principal Component Analysis for Dimension Reduction
#
# Reduces the high-dimensional box-score space to a smaller set of orthogonal
# components. This addresses multicollinearity (e.g., PPG and Usage Rate are
# correlated) and strips away statistical "noise" from confounding variables
# like coaching system or team chemistry.
###############################################################################

library(tidyverse)

# ---------------------------------------------------------------------------
# 1. Load prepared data
# ---------------------------------------------------------------------------

nba_scaled <- read_csv("data/nba_players_prepared.csv", show_col_types = FALSE)

z_cols <- nba_scaled %>%
  select(starts_with("z_")) %>%
  names()

# ---------------------------------------------------------------------------
# 2. Run PCA on standardized features
# ---------------------------------------------------------------------------

pca_matrix <- nba_scaled %>%
  select(all_of(z_cols)) %>%
  as.matrix()

pca_result <- prcomp(pca_matrix, center = FALSE, scale. = FALSE)
# Data is already z-scored, so no additional centering/scaling needed.

# ---------------------------------------------------------------------------
# 3. Variance Explained
#    We want enough PCs to capture >= 80% of total variance while cutting
#    the noise dimensions.
# ---------------------------------------------------------------------------

variance_explained <- tibble(
  PC = paste0("PC", seq_along(pca_result$sdev)),
  eigenvalue        = pca_result$sdev^2,
  pct_variance      = round(eigenvalue / sum(eigenvalue) * 100, 2),
  cumulative_pct    = round(cumsum(pct_variance), 2)
)

cat("Variance Explained by Principal Components:\n")
print(variance_explained, n = Inf)

# Kaiser criterion: retain PCs with eigenvalue > 1
n_retain_kaiser <- sum(variance_explained$eigenvalue > 1)

# 80% cumulative threshold
n_retain_80 <- which(variance_explained$cumulative_pct >= 80)[1]

n_components <- max(n_retain_kaiser, n_retain_80)
cat(sprintf(
  "\nRetaining %d components (Kaiser: %d, 80%% threshold: %d)\n",
  n_components, n_retain_kaiser, n_retain_80
))

# ---------------------------------------------------------------------------
# 4. Interpret Loadings
#    Loadings show which original stats contribute most to each PC.
# ---------------------------------------------------------------------------

loadings <- as_tibble(pca_result$rotation[, 1:n_components], rownames = "feature") %>%
  mutate(feature = str_remove(feature, "^z_"))

cat("\nTop loadings per retained component:\n")
for (pc in paste0("PC", seq_len(n_components))) {
  top <- loadings %>%
    arrange(desc(abs(!!sym(pc)))) %>%
    slice_head(n = 5) %>%
    select(feature, loading = !!sym(pc))
  cat(sprintf("\n  %s:\n", pc))
  print(top, n = 5)
}

# ---------------------------------------------------------------------------
# 5. Attach PC scores to the dataset
# ---------------------------------------------------------------------------

pc_scores <- as_tibble(pca_result$x[, 1:n_components])

nba_with_pca <- bind_cols(nba_scaled, pc_scores)

write_csv(nba_with_pca, "data/nba_players_with_pca.csv")
write_csv(variance_explained, "output/pca_variance_explained.csv")
write_csv(loadings, "output/pca_loadings.csv")

cat("\nPCA complete. Scores appended to data/nba_players_with_pca.csv\n")
