###############################################################################
# 05_superteam_analysis.R
# "Superteam" Analysis & Monte Carlo Trade Simulation
#
# Two core analyses:
#   (A) Compare "statistically efficient" rosters against the "Superteam"
#       model to surface diminishing returns on stacking high-usage players.
#   (B) Monte Carlo simulation of trade scenarios — answers the question:
#       "What happens to team DWS when you add a high-usage star?"
###############################################################################

library(tidyverse)

# ---------------------------------------------------------------------------
# 1. Load indexed player data
# ---------------------------------------------------------------------------

nba <- read_csv("data/nba_players_indexed.csv", show_col_types = FALSE)

# ---------------------------------------------------------------------------
# 2. K-Means Clustering
#    Cluster players into archetypes to separate "system" effects from
#    individual skill. Players in the same cluster have similar statistical
#    profiles regardless of team context.
# ---------------------------------------------------------------------------

cluster_features <- c("ppg", "rpg", "apg", "dws", "usage_rate", "stocks",
                       "scoring_efficiency", "ast_to_ratio")

cluster_matrix <- nba %>%
  select(all_of(cluster_features)) %>%
  scale() %>%
  as.matrix()

set.seed(789)

# Determine optimal k via within-cluster sum of squares (elbow method)
wss <- map_dbl(2:10, function(k) {
  kmeans(cluster_matrix, centers = k, nstart = 25, iter.max = 50)$tot.withinss
})

# Simple elbow heuristic: largest drop in WSS
wss_deltas <- -diff(wss)
optimal_k <- which.max(wss_deltas) + 1  # +1 because diff shortens by 1
cat(sprintf("Optimal K (elbow heuristic): %d\n", optimal_k))

km_fit <- kmeans(cluster_matrix, centers = optimal_k, nstart = 25, iter.max = 50)

nba <- nba %>%
  mutate(cluster = factor(km_fit$cluster))

# Cluster profiles
cat("\nCluster Profiles (means):\n")
nba %>%
  group_by(cluster) %>%
  summarise(
    n       = n(),
    ppg     = round(mean(ppg), 1),
    rpg     = round(mean(rpg), 1),
    apg     = round(mean(apg), 1),
    dws     = round(mean(dws), 1),
    usg     = round(mean(usage_rate), 1),
    index   = round(mean(player_index), 1),
    .groups = "drop"
  ) %>%
  print()

# ---------------------------------------------------------------------------
# 3. Roster Construction: Efficient vs. Superteam
# ---------------------------------------------------------------------------

#' Assemble a roster by picking the top N players by a given metric.
#' Returns aggregated team stats.
build_roster <- function(data, metric, n = 12) {
  roster <- data %>%
    arrange(desc(!!sym(metric))) %>%
    slice_head(n = n)

  tibble(
    strategy       = metric,
    roster_size    = n,
    total_index    = sum(roster$player_index),
    mean_index     = round(mean(roster$player_index), 2),
    total_dws      = round(sum(roster$dws), 1),
    mean_usage     = round(mean(roster$usage_rate), 1),
    usage_variance = round(var(roster$usage_rate), 2),
    salary_cost    = sum(roster$salary_tier),
    cluster_diversity = n_distinct(roster$cluster)
  )
}

strategies <- c("player_index", "ppg", "dws", "value_score", "usage_rate")
roster_comparison <- map_dfr(strategies, ~ build_roster(nba, .x))

cat("\nRoster Strategy Comparison (top-12 rosters):\n")
print(roster_comparison)

# Key insight: high-usage rosters have higher usage_variance (ball-sharing
# conflict) and often lower total DWS despite higher PPG.

# ---------------------------------------------------------------------------
# 4. Diminishing Returns Analysis
#    For each usage-rate tier, measure the marginal DWS contribution.
# ---------------------------------------------------------------------------

nba <- nba %>%
  mutate(usage_tier = cut(usage_rate,
    breaks = c(0, 15, 20, 25, 30, 40),
    labels = c("Low (10-15)", "Below Avg (15-20)", "Average (20-25)",
               "High (25-30)", "Elite (30+)")
  ))

diminishing <- nba %>%
  group_by(usage_tier) %>%
  summarise(
    n          = n(),
    mean_ppg   = round(mean(ppg), 1),
    mean_dws   = round(mean(dws), 1),
    dws_per_usg = round(mean(dws) / mean(usage_rate), 3),
    mean_index = round(mean(player_index), 1),
    .groups    = "drop"
  )

cat("\nDiminishing Returns — DWS per Usage Rate by Tier:\n")
print(diminishing)

# ---------------------------------------------------------------------------
# 5. Monte Carlo Trade Simulation
#    Simulate adding a high-usage player to a "baseline" roster and
#    measure the distribution of outcomes on total team DWS.
#
#    This answers: "If we trade for a star, how does it affect our defense?"
# ---------------------------------------------------------------------------

#' Simulate a trade scenario
#'
#' @param data Full player pool.
#' @param baseline_ids Player IDs on the current roster.
#' @param incoming_profile Named list: ppg, usage_rate, dws of incoming player.
#' @param n_sims Number of Monte Carlo iterations.
#' @return Tibble with pre/post trade DWS distributions.
simulate_trade <- function(data, baseline_ids, incoming_profile, n_sims = 5000) {
  baseline <- data %>% filter(player_id %in% baseline_ids)
  baseline_dws <- sum(baseline$dws)

  # The incoming player's DWS has uncertainty — model as normal distribution
  # centered on the profile value with some variance.
  incoming_dws_samples <- rnorm(n_sims,
    mean = incoming_profile$dws,
    sd   = incoming_profile$dws * 0.15  # 15% coefficient of variation
  )

  # When a high-usage player arrives, existing players' usage drops.
  # Model a "usage compression" factor on their DWS.
  usage_delta <- incoming_profile$usage_rate - mean(baseline$usage_rate)
  compression <- pmax(0.80, 1 - usage_delta * 0.005)  # 0.5% DWS hit per usage point

  # The dropped player is the one with the lowest index
  drop_player <- baseline %>%
    arrange(player_index) %>%
    slice_head(n = 1)

  post_trade_dws <- map_dbl(seq_len(n_sims), function(i) {
    remaining_dws <- (baseline_dws - drop_player$dws) * compression
    remaining_dws + incoming_dws_samples[i] + rnorm(1, 0, 0.3)  # noise
  })

  tibble(
    sim          = seq_len(n_sims),
    pre_dws      = baseline_dws,
    post_dws     = round(post_trade_dws, 2),
    dws_change   = round(post_trade_dws - baseline_dws, 2)
  )
}

# Build a "league-average" baseline roster (12 players near median index)
median_idx <- median(nba$player_index)
baseline_roster <- nba %>%
  mutate(dist_to_median = abs(player_index - median_idx)) %>%
  arrange(dist_to_median) %>%
  slice_head(n = 12)

cat(sprintf("\nBaseline Roster DWS: %.1f\n", sum(baseline_roster$dws)))

# Simulate acquiring a high-usage star
star_profile <- list(ppg = 28, usage_rate = 32, dws = 4.5)

set.seed(2024)
trade_results <- simulate_trade(
  data             = nba,
  baseline_ids     = baseline_roster$player_id,
  incoming_profile = star_profile,
  n_sims           = 5000
)

cat("\nMonte Carlo Trade Simulation (5000 iterations):\n")
cat(sprintf("  Incoming player: %.0f PPG, %.0f%% USG, %.1f DWS\n",
            star_profile$ppg, star_profile$usage_rate, star_profile$dws))
cat(sprintf("  Pre-trade team DWS:  %.1f\n", trade_results$pre_dws[1]))
cat(sprintf("  Post-trade DWS mean: %.1f\n", mean(trade_results$post_dws)))
cat(sprintf("  Post-trade DWS sd:   %.2f\n", sd(trade_results$post_dws)))
cat(sprintf("  P(DWS improves):     %.1f%%\n",
            mean(trade_results$dws_change > 0) * 100))
cat(sprintf("  P(DWS drops > 2):    %.1f%%\n",
            mean(trade_results$dws_change < -2) * 100))

# ---------------------------------------------------------------------------
# 6. Save outputs
# ---------------------------------------------------------------------------

write_csv(nba, "data/nba_players_clustered.csv")
write_csv(roster_comparison, "output/roster_strategy_comparison.csv")
write_csv(diminishing, "output/diminishing_returns.csv")
write_csv(trade_results, "output/monte_carlo_trade_results.csv")

cat("\nSuperteam analysis complete.\n")
