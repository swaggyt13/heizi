###############################################################################
# 04_player_index.R
# Weighted Player Index Calculator
#
# Creates a modular, tunable "Success Index" for each player. The index
# blends offensive output and defensive impact (DWS) using adjustable
# weights. This allows front offices to shift emphasis depending on
# roster needs — e.g., prioritize defense for a team that already has
# elite scoring.
###############################################################################

library(tidyverse)

# ---------------------------------------------------------------------------
# 1. Load data
# ---------------------------------------------------------------------------

nba <- read_csv("data/nba_players_prepared.csv", show_col_types = FALSE)

# ---------------------------------------------------------------------------
# 2. Modular Index Function
#    Accepts a weight vector so analysts can tune the formula without
#    touching the rest of the pipeline.
# ---------------------------------------------------------------------------

#' Calculate a weighted player index
#'
#' @param data A data frame with the required stat columns.
#' @param weights Named list of weights for each component.
#'   Components: offense, defense, efficiency, playmaking, availability.
#'   Weights are normalized to sum to 1 internally.
#' @return The input data frame with a `player_index` column appended.
calculate_player_index <- function(
  data,
  weights = list(
    offense     = 0.30,
    defense     = 0.25,
    efficiency  = 0.20,
    playmaking  = 0.15,
    availability = 0.10
  )
) {
  # Normalize weights so they always sum to 1
  w <- unlist(weights)
  w <- w / sum(w)

  # Helper: min-max scale to [0, 100]
  rescale01 <- function(x) {
    rng <- range(x, na.rm = TRUE)
    if (rng[2] == rng[1]) return(rep(50, length(x)))
    (x - rng[1]) / (rng[2] - rng[1]) * 100
  }

  data %>%
    mutate(
      # Sub-indices (each on 0-100 scale)
      off_score  = rescale01(ppg + rpg * 0.3),
      def_score  = rescale01(dws + stocks),
      eff_score  = rescale01(scoring_efficiency + fg_pct * 20),
      play_score = rescale01(apg + ast_to_ratio),
      avail_score = rescale01(availability),

      # Composite index
      player_index = round(
        w["offense"]      * off_score  +
        w["defense"]      * def_score  +
        w["efficiency"]   * eff_score  +
        w["playmaking"]   * play_score +
        w["availability"] * avail_score,
        2
      )
    )
}

# ---------------------------------------------------------------------------
# 3. Compute default index
# ---------------------------------------------------------------------------

nba_indexed <- calculate_player_index(nba)

cat("Player Index Summary:\n")
print(summary(nba_indexed$player_index))

# Top 20 players by default index
cat("\nTop 20 Players (default weights):\n")
nba_indexed %>%
  arrange(desc(player_index)) %>%
  select(player_id, position, ppg, rpg, apg, dws, usage_rate,
         player_index) %>%
  slice_head(n = 20) %>%
  print(n = 20)

# ---------------------------------------------------------------------------
# 4. Sensitivity Analysis: How does shifting weights change rankings?
#    Compare "balanced", "offense-heavy", and "defense-heavy" profiles.
# ---------------------------------------------------------------------------

profiles <- list(
  balanced = list(offense=0.30, defense=0.25, efficiency=0.20, playmaking=0.15, availability=0.10),
  offense_heavy = list(offense=0.50, defense=0.10, efficiency=0.25, playmaking=0.10, availability=0.05),
  defense_heavy = list(offense=0.15, defense=0.45, efficiency=0.15, playmaking=0.10, availability=0.15)
)

ranked_lists <- map_dfr(names(profiles), function(profile_name) {
  calculate_player_index(nba, weights = profiles[[profile_name]]) %>%
    arrange(desc(player_index)) %>%
    mutate(rank = row_number(), profile = profile_name) %>%
    select(player_id, position, ppg, dws, usage_rate, player_index, rank, profile)
})

# Show how the top 10 shifts across profiles
cat("\nRank Comparison — Top 10 per Profile:\n")
ranked_lists %>%
  filter(rank <= 10) %>%
  select(profile, rank, player_id, ppg, dws, player_index) %>%
  pivot_wider(
    names_from = profile,
    values_from = c(player_index, rank),
    names_glue = "{profile}_{.value}"
  ) %>%
  print(n = 10)

# ---------------------------------------------------------------------------
# 5. Value-over-replacement: index per salary tier
# ---------------------------------------------------------------------------

nba_indexed <- nba_indexed %>%
  mutate(value_score = round(player_index / salary_tier, 2))

cat("\nBest Value Players (index / salary tier):\n")
nba_indexed %>%
  arrange(desc(value_score)) %>%
  select(player_id, position, ppg, dws, salary_tier, player_index, value_score) %>%
  slice_head(n = 15) %>%
  print(n = 15)

# ---------------------------------------------------------------------------
# 6. Save
# ---------------------------------------------------------------------------

write_csv(nba_indexed, "data/nba_players_indexed.csv")
write_csv(ranked_lists, "output/index_sensitivity_profiles.csv")

cat("\nPlayer indexing complete.\n")
