###############################################################################
# 06_visualizations.R
# Data Visualization Suite (ggplot2)
#
# Generates publication-quality plots showing:
#   1. PCA variance explained (scree plot)
#   2. Player index vs. team success (DWS)
#   3. Usage rate diminishing returns
#   4. Cluster scatter in PC space
#   5. Roster strategy comparison
#   6. Monte Carlo trade outcome distribution
###############################################################################

library(tidyverse)

# Custom theme for consistent styling
theme_nba <- function() {
  theme_minimal(base_size = 13) +
    theme(
      plot.title    = element_text(face = "bold", size = 15),
      plot.subtitle = element_text(color = "grey40", size = 11),
      legend.position = "bottom",
      panel.grid.minor = element_blank()
    )
}

# ---------------------------------------------------------------------------
# 1. PCA Scree Plot
# ---------------------------------------------------------------------------

pca_var <- read_csv("output/pca_variance_explained.csv", show_col_types = FALSE)

p1 <- ggplot(pca_var, aes(x = fct_inorder(PC), y = pct_variance)) +
  geom_col(fill = "#2C5F8A", alpha = 0.85) +
  geom_line(aes(y = cumulative_pct, group = 1), color = "#D94F3D", linewidth = 1) +
  geom_point(aes(y = cumulative_pct), color = "#D94F3D", size = 2.5) +
  geom_hline(yintercept = 80, linetype = "dashed", color = "grey50") +
  annotate("text", x = nrow(pca_var) - 1, y = 82, label = "80% threshold",
           color = "grey50", size = 3.5) +
  scale_y_continuous(
    name = "% Variance Explained",
    sec.axis = sec_axis(~ ., name = "Cumulative %")
  ) +
  labs(
    title = "PCA Scree Plot",
    subtitle = "Bars = individual variance; line = cumulative",
    x = "Principal Component"
  ) +
  theme_nba() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

ggsave("output/plot_pca_scree.png", p1, width = 10, height = 6, dpi = 150)

# ---------------------------------------------------------------------------
# 2. Player Index vs DWS (core relationship)
# ---------------------------------------------------------------------------

nba_clustered <- read_csv("data/nba_players_clustered.csv", show_col_types = FALSE)

p2 <- ggplot(nba_clustered, aes(x = player_index, y = dws, color = position)) +
  geom_point(alpha = 0.6, size = 2) +
  geom_smooth(method = "lm", se = TRUE, color = "black", linetype = "dashed",
              linewidth = 0.8) +
  scale_color_manual(values = c(Guard = "#1B9E77", Wing = "#D95F02", Big = "#7570B3")) +
  labs(
    title = "Player Index vs. Defensive Win Shares",
    subtitle = "Higher index should correlate with greater defensive contribution",
    x = "Player Index (composite score)",
    y = "Defensive Win Shares (DWS)",
    color = "Position"
  ) +
  theme_nba()

ggsave("output/plot_index_vs_dws.png", p2, width = 10, height = 7, dpi = 150)

# ---------------------------------------------------------------------------
# 3. Usage Rate Diminishing Returns
# ---------------------------------------------------------------------------

diminishing <- read_csv("output/diminishing_returns.csv", show_col_types = FALSE)

p3 <- ggplot(diminishing, aes(x = usage_tier, y = dws_per_usg)) +
  geom_col(fill = "#2C5F8A", alpha = 0.85, width = 0.7) +
  geom_text(aes(label = sprintf("%.3f", dws_per_usg)), vjust = -0.5, size = 4) +
  labs(
    title = "Diminishing Returns: Defensive Win Shares per Usage Rate",
    subtitle = "Higher usage does not proportionally translate to more winning",
    x = "Usage Rate Tier",
    y = "DWS / Usage Rate"
  ) +
  theme_nba()

ggsave("output/plot_diminishing_returns.png", p3, width = 10, height = 6, dpi = 150)

# ---------------------------------------------------------------------------
# 4. Player Clusters in PCA Space
# ---------------------------------------------------------------------------

nba_pca <- read_csv("data/nba_players_with_pca.csv", show_col_types = FALSE)

# Merge cluster labels
nba_pca <- nba_pca %>%
  left_join(
    nba_clustered %>% select(player_id, cluster),
    by = "player_id"
  )

p4 <- ggplot(nba_pca, aes(x = PC1, y = PC2, color = factor(cluster))) +
  geom_point(alpha = 0.6, size = 2) +
  stat_ellipse(level = 0.68, linewidth = 0.8) +
  scale_color_brewer(palette = "Set2") +
  labs(
    title = "Player Clusters in Principal Component Space",
    subtitle = "PC1 captures overall talent; PC2 differentiates play style",
    x = "PC1 (overall ability)",
    y = "PC2 (style axis)",
    color = "Cluster"
  ) +
  theme_nba()

ggsave("output/plot_clusters_pca.png", p4, width = 10, height = 7, dpi = 150)

# ---------------------------------------------------------------------------
# 5. Roster Strategy Comparison (radar-style bar chart)
# ---------------------------------------------------------------------------

roster_comp <- read_csv("output/roster_strategy_comparison.csv", show_col_types = FALSE)

roster_long <- roster_comp %>%
  select(strategy, total_dws, mean_usage, cluster_diversity, mean_index) %>%
  pivot_longer(-strategy, names_to = "metric", values_to = "value")

p5 <- ggplot(roster_long, aes(x = metric, y = value, fill = strategy)) +
  geom_col(position = position_dodge(width = 0.8), alpha = 0.85, width = 0.7) +
  scale_fill_brewer(palette = "Set1") +
  facet_wrap(~ metric, scales = "free", ncol = 2) +
  labs(
    title = "Roster Construction Strategy Comparison",
    subtitle = "Efficient rosters vs. superteam stacking across key metrics",
    x = NULL, y = "Value", fill = "Strategy"
  ) +
  theme_nba() +
  theme(axis.text.x = element_blank())

ggsave("output/plot_roster_strategies.png", p5, width = 12, height = 8, dpi = 150)

# ---------------------------------------------------------------------------
# 6. Monte Carlo Trade Outcome Distribution
# ---------------------------------------------------------------------------

trade <- read_csv("output/monte_carlo_trade_results.csv", show_col_types = FALSE)

p6 <- ggplot(trade, aes(x = dws_change)) +
  geom_histogram(bins = 60, fill = "#2C5F8A", alpha = 0.8, color = "white") +
  geom_vline(xintercept = 0, color = "#D94F3D", linewidth = 1, linetype = "dashed") +
  geom_vline(xintercept = mean(trade$dws_change), color = "#1B9E77",
             linewidth = 1) +
  annotate("text", x = mean(trade$dws_change) + 0.3, y = Inf,
           label = sprintf("Mean: %+.1f", mean(trade$dws_change)),
           vjust = 2, color = "#1B9E77", fontface = "bold") +
  labs(
    title = "Monte Carlo Trade Simulation: DWS Impact",
    subtitle = "Distribution of team DWS change after acquiring a 28 PPG / 32% USG star",
    x = "Change in Team DWS",
    y = "Frequency (out of 5000 simulations)"
  ) +
  theme_nba()

ggsave("output/plot_trade_simulation.png", p6, width = 10, height = 6, dpi = 150)

# ---------------------------------------------------------------------------
# 7. Heatmap: LASSO Coefficients
# ---------------------------------------------------------------------------

lasso_coefs <- read_csv("output/lasso_coefficients.csv", show_col_types = FALSE)

p7 <- ggplot(lasso_coefs, aes(x = fct_reorder(feature, abs(coefficient)),
                                y = coefficient,
                                fill = coefficient > 0)) +
  geom_col(alpha = 0.85, width = 0.7) +
  coord_flip() +
  scale_fill_manual(values = c("TRUE" = "#2C5F8A", "FALSE" = "#D94F3D"),
                    labels = c("Negative", "Positive")) +
  labs(
    title = "LASSO Feature Selection: Coefficients Predicting DWS",
    subtitle = "Zero coefficients = features eliminated as noise by L1 regularization",
    x = "Feature",
    y = "LASSO Coefficient",
    fill = "Direction"
  ) +
  theme_nba()

ggsave("output/plot_lasso_coefficients.png", p7, width = 10, height = 6, dpi = 150)

cat("All visualizations saved to output/\n")
