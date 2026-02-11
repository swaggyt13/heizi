###############################################################################
# 01_data_preparation.R
# NBA Strategy & Roster Construction Analytics
#
# Generates a synthetic NBA dataset (~450 players) with realistic statistical
# distributions and prepares it for modeling. In production, replace the
# generation block with a CSV import of real data.
###############################################################################

library(tidyverse)

# ---------------------------------------------------------------------------
# 1. Synthetic Data Generation
#    Simulates ~450 NBA players with correlated box-score statistics.
#    Replace this section with read_csv("data/nba_players.csv") for real data.
# ---------------------------------------------------------------------------
set.seed(42)

n_players <- 460

generate_nba_data <- function(n) {
  # Latent ability drives correlated stats
  talent <- rnorm(n, mean = 0, sd = 1)

  # Position archetype (1 = guard, 2 = wing, 3 = big)
  position <- sample(1:3, n, replace = TRUE, prob = c(0.40, 0.30, 0.30))

  tibble(
    player_id   = seq_len(n),
    position    = factor(position, labels = c("Guard", "Wing", "Big")),

    # Basic box score stats (per-game)
    ppg         = pmax(2, round(15 + 6 * talent + rnorm(n, 0, 3), 1)),
    rpg         = pmax(0.5, round(
      ifelse(position == 3, 8, ifelse(position == 2, 5, 3)) +
        2 * talent + rnorm(n, 0, 1.5), 1)),
    apg         = pmax(0.2, round(
      ifelse(position == 1, 5, ifelse(position == 2, 3, 1.5)) +
        1.5 * talent + rnorm(n, 0, 1.2), 1)),
    spg         = pmax(0.1, round(1.0 + 0.4 * talent + rnorm(n, 0, 0.3), 1)),
    bpg         = pmax(0.0, round(
      ifelse(position == 3, 1.2, 0.3) + 0.3 * talent + rnorm(n, 0, 0.3), 1)),
    topg        = pmax(0.3, round(2.0 + 0.8 * talent + rnorm(n, 0, 0.6), 1)),
    fg_pct      = pmin(0.65, pmax(0.35, round(0.46 + 0.03 * talent + rnorm(n, 0, 0.03), 3))),
    ft_pct      = pmin(0.98, pmax(0.45, round(0.76 + 0.04 * talent + rnorm(n, 0, 0.05), 3))),
    three_pct   = pmin(0.48, pmax(0.20, round(
      ifelse(position == 3, 0.32, 0.36) + 0.02 * talent + rnorm(n, 0, 0.04), 3))),

    # Advanced metrics
    usage_rate  = pmin(38, pmax(10, round(20 + 5 * talent + rnorm(n, 0, 3), 1))),
    dws         = pmax(0, round(2.0 + 1.2 * talent + rnorm(n, 0, 0.8), 1)),

    # Games played (availability signal)
    games       = pmin(82, pmax(20, round(65 + rnorm(n, 0, 12)))),

    # Salary tier (1-4, loosely correlated with talent)
    salary_tier = pmin(4, pmax(1, round(2.5 + talent + rnorm(n, 0, 0.5)))),

    # Hidden latent talent (not used in modeling — kept for validation)
    .talent     = round(talent, 4)
  )
}

nba_raw <- generate_nba_data(n_players)

# ---------------------------------------------------------------------------
# 2. Feature Engineering
# ---------------------------------------------------------------------------

nba <- nba_raw %>%
  mutate(
    # Efficiency: points per field-goal attempt proxy
    scoring_efficiency = round(ppg * fg_pct, 2),

    # Assist-to-turnover ratio
    ast_to_ratio = round(apg / pmax(topg, 0.5), 2),

    # Stocks (steals + blocks) — defensive activity
    stocks = round(spg + bpg, 1),

    # Availability factor (fraction of season played)
    availability = round(games / 82, 3)
  )

# ---------------------------------------------------------------------------
# 3. Standardize Numeric Features (z-scores)
#    PCA and regularization both benefit from centered/scaled inputs.
# ---------------------------------------------------------------------------

feature_cols <- c(
  "ppg", "rpg", "apg", "spg", "bpg", "topg",
  "fg_pct", "ft_pct", "three_pct",
  "usage_rate", "dws",
  "scoring_efficiency", "ast_to_ratio", "stocks", "availability"
)

nba_scaled <- nba %>%
  mutate(across(all_of(feature_cols), scale, .names = "z_{.col}"))

# Flatten the single-column matrices that scale() produces
nba_scaled <- nba_scaled %>%
  mutate(across(starts_with("z_"), as.numeric))

# ---------------------------------------------------------------------------
# 4. Save prepared data
# ---------------------------------------------------------------------------

write_csv(nba,        "data/nba_players_raw.csv")
write_csv(nba_scaled, "data/nba_players_prepared.csv")

cat("Data preparation complete.\n")
cat(sprintf("  Players: %d\n", nrow(nba)))
cat(sprintf("  Raw features: %d\n", length(feature_cols)))
cat(sprintf("  Output: data/nba_players_raw.csv, data/nba_players_prepared.csv\n"))
