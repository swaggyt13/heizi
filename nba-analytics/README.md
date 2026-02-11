# NBA Strategy & Roster Construction Analytics

Predictive modeling framework for evaluating NBA drafting and trading strategies by identifying hidden patterns in player performance that correlate with winning.

## Project Structure

```
nba-analytics/
├── R/
│   ├── 01_data_preparation.R   # Synthetic data generation & feature engineering
│   ├── 02_pca_analysis.R       # Principal Component Analysis (dimension reduction)
│   ├── 03_lasso_model.R        # LASSO regression with cross-validation
│   ├── 04_player_index.R       # Weighted player index (tunable offense/defense)
│   ├── 05_superteam_analysis.R # K-Means clustering, roster comparison, Monte Carlo
│   ├── 06_visualizations.R     # ggplot2 visualization suite
│   └── run_all.R               # Master pipeline script
├── data/                        # Generated datasets (created at runtime)
└── output/                      # Model outputs, CSVs, and plots (created at runtime)
```

## Requirements

R >= 4.0 with the following packages:

```r
install.packages(c("tidyverse", "glmnet"))
```

`tidyverse` provides `dplyr`, `ggplot2`, `readr`, `tidyr`, `purrr`, `stringr`, and `forcats`.
`glmnet` provides LASSO and Elastic Net regularized regression.

## Quick Start

```bash
cd nba-analytics
Rscript R/run_all.R
```

Or run scripts individually in order (01 through 06).

## Pipeline Overview

### 01 — Data Preparation
Generates a synthetic dataset of ~460 NBA players with correlated box-score statistics. Adds engineered features (scoring efficiency, assist-to-turnover ratio, stocks, availability). Standardizes all numeric features to z-scores for PCA and regularization.

**To use real data:** Replace the `generate_nba_data()` call with `read_csv("data/nba_players.csv")` and ensure matching column names.

### 02 — PCA (Dimension Reduction)
Runs Principal Component Analysis on the standardized feature set. Retains components using both the Kaiser criterion (eigenvalue > 1) and the 80% cumulative variance threshold. Interprets loadings to reveal latent structure (e.g., PC1 as overall talent, PC2 as play style).

### 03 — LASSO Regression
Trains an L1-regularized model predicting Defensive Win Shares from box-score stats. Uses 10-fold cross-validation to select the regularization parameter lambda. Shrinks noisy/redundant features to zero, providing automatic feature selection. Compares LASSO vs. Elastic Net performance on a held-out test set.

### 04 — Player Index
Computes a composite "Success Index" per player using a tunable weight vector across five components: offense, defense, efficiency, playmaking, and availability. Includes sensitivity analysis across balanced/offense-heavy/defense-heavy profiles and a value-over-replacement metric (index per salary tier).

### 05 — Superteam Analysis
- **K-Means Clustering**: Groups players into archetypes to disentangle individual skill from system effects.
- **Roster Construction**: Compares rosters built by different strategies (index, PPG, DWS, value) to quantify diminishing returns in the superteam model.
- **Monte Carlo Trade Simulation** (5000 iterations): Models the probabilistic impact of acquiring a high-usage star on team DWS, including usage compression effects on existing players.

### 06 — Visualizations
Generates 7 plots saved as PNGs:
- PCA scree plot (variance explained)
- Player index vs. DWS scatter
- Usage rate diminishing returns bar chart
- Player clusters in PC space
- Roster strategy comparison (faceted)
- Monte Carlo trade outcome histogram
- LASSO coefficient bar chart

## Customization

**Adjusting index weights:**
```r
# In 04_player_index.R, pass custom weights:
calculate_player_index(nba, weights = list(
  offense = 0.40, defense = 0.30, efficiency = 0.15,
  playmaking = 0.10, availability = 0.05
))
```

**Simulating a different trade:**
```r
# In 05_superteam_analysis.R, change the incoming player profile:
star_profile <- list(ppg = 25, usage_rate = 28, dws = 5.0)
```

**Switching to real data:**
Place a CSV at `data/nba_players.csv` with columns: `ppg`, `rpg`, `apg`, `spg`, `bpg`, `topg`, `fg_pct`, `ft_pct`, `three_pct`, `usage_rate`, `dws`, `games`, `salary_tier`, `position`. Then modify `01_data_preparation.R` to import it.
