###############################################################################
# 03_lasso_model.R
# LASSO Regression with Cross-Validation
#
# Uses L1-regularized regression to:
#   (a) Select which features genuinely predict winning contribution (DWS as
#       proxy), shrinking irrelevant or noisy coefficients to exactly zero.
#   (b) Prevent overfitting via 10-fold cross-validation for lambda selection.
#
# This complements PCA: PCA finds latent structure; LASSO selects features
# that have actual predictive power for the target variable.
###############################################################################

library(tidyverse)
library(glmnet)    # LASSO / Elastic Net implementation

# ---------------------------------------------------------------------------
# 1. Load data
# ---------------------------------------------------------------------------

nba <- read_csv("data/nba_players_prepared.csv", show_col_types = FALSE)

# Predictor columns (raw, not z-scored — glmnet standardizes internally)
predictor_cols <- c(
  "ppg", "rpg", "apg", "spg", "bpg", "topg",
  "fg_pct", "ft_pct", "three_pct",
  "usage_rate",
  "scoring_efficiency", "ast_to_ratio", "stocks", "availability"
)

# Target: Defensive Win Shares — proxy for winning contribution
target <- "dws"

X <- nba %>% select(all_of(predictor_cols)) %>% as.matrix()
y <- nba[[target]]

# ---------------------------------------------------------------------------
# 2. Train/test split (75/25)
# ---------------------------------------------------------------------------

set.seed(123)
train_idx <- sample(seq_len(nrow(nba)), size = floor(0.75 * nrow(nba)))
X_train <- X[train_idx, ]
y_train <- y[train_idx]
X_test  <- X[-train_idx, ]
y_test  <- y[-train_idx]

# ---------------------------------------------------------------------------
# 3. LASSO with 10-fold Cross-Validation
#    alpha = 1 gives pure L1 (LASSO); alpha = 0.5 would be elastic net.
# ---------------------------------------------------------------------------

set.seed(456)
cv_lasso <- cv.glmnet(
  x      = X_train,
  y      = y_train,
  alpha  = 1,        # L1 penalty
  nfolds = 10,
  type.measure = "mse"
)

cat("LASSO Cross-Validation Results:\n")
cat(sprintf("  lambda.min (lowest CV error): %.5f\n", cv_lasso$lambda.min))
cat(sprintf("  lambda.1se (most regularized within 1 SE): %.5f\n", cv_lasso$lambda.1se))

# ---------------------------------------------------------------------------
# 4. Extract coefficients at lambda.1se (more parsimonious model)
# ---------------------------------------------------------------------------

lasso_coefs <- coef(cv_lasso, s = "lambda.1se")
coef_df <- tibble(
  feature     = rownames(lasso_coefs),
  coefficient = as.numeric(lasso_coefs)
) %>%
  filter(feature != "(Intercept)") %>%
  arrange(desc(abs(coefficient)))

cat("\nLASSO Coefficients (lambda.1se):\n")
cat("  Non-zero features (selected by LASSO):\n")
print(filter(coef_df, coefficient != 0), n = Inf)

n_selected <- sum(coef_df$coefficient != 0)
n_dropped  <- sum(coef_df$coefficient == 0)
cat(sprintf("\n  Selected: %d / %d features (dropped %d as noise)\n",
            n_selected, nrow(coef_df), n_dropped))

# ---------------------------------------------------------------------------
# 5. Evaluate on held-out test set
# ---------------------------------------------------------------------------

y_pred_min <- predict(cv_lasso, newx = X_test, s = "lambda.min")
y_pred_1se <- predict(cv_lasso, newx = X_test, s = "lambda.1se")

rmse <- function(actual, predicted) sqrt(mean((actual - predicted)^2))
rsq  <- function(actual, predicted) 1 - sum((actual - predicted)^2) / sum((actual - mean(actual))^2)

results <- tibble(
  model       = c("lambda.min", "lambda.1se"),
  RMSE        = c(rmse(y_test, y_pred_min), rmse(y_test, y_pred_1se)),
  R_squared   = c(rsq(y_test, y_pred_min), rsq(y_test, y_pred_1se))
)

cat("\nTest Set Performance:\n")
print(results)

# ---------------------------------------------------------------------------
# 6. Elastic Net comparison (alpha = 0.5)
#    Combines L1 (sparsity) + L2 (grouping correlated features).
# ---------------------------------------------------------------------------

set.seed(456)
cv_enet <- cv.glmnet(
  x      = X_train,
  y      = y_train,
  alpha  = 0.5,
  nfolds = 10,
  type.measure = "mse"
)

y_pred_enet <- predict(cv_enet, newx = X_test, s = "lambda.1se")

results <- results %>%
  add_row(
    model     = "elastic_net_0.5",
    RMSE      = rmse(y_test, y_pred_enet),
    R_squared = rsq(y_test, y_pred_enet)
  )

cat("\nFull Model Comparison:\n")
print(results)

# ---------------------------------------------------------------------------
# 7. Save outputs
# ---------------------------------------------------------------------------

write_csv(coef_df, "output/lasso_coefficients.csv")
write_csv(results, "output/model_comparison.csv")

# Save the fitted model for reuse
saveRDS(cv_lasso, "output/cv_lasso_model.rds")

cat("\nLASSO modeling complete.\n")
