# ============================================================
# ALL-SUBSETS REGRESSION: MIXED-EFFECTS MODEL
# Outcome: Minutes played
# Predictors: Training load, age, position
# Random effect: Team
# ============================================================

# 1. Load packages
library(lme4)
library(lmerTest)
library(performance)
library(MuMIn)

# 2. Load and prepare data
players <- read.csv("./data/league_players.csv")

players$position <- factor(players$position)
players$team <- factor(players$team)

# Ensure all candidate models use the same observations
# CHANGED: only drop rows with missing values in the columns the model uses
players <- na.omit(players[, c("minutes_played", "training_load",
                               "age", "position", "team")])

options(na.action = "na.fail")

# 3. Fit saturated model with all interactions
m_full <- lmer(
  minutes_played ~ training_load * age * position +
    (1 | team),
  data = players,
  REML = FALSE
)

cat("\n===== SATURATED MODEL =====\n")
print(summary(m_full))

# 4. All-subsets regression
# CHANGED: training load, age and position are retained in every model,
# because the research question requires adjusting for them.
# Selection is only over the interaction terms.
# CHANGED: subset rules removed. dredge() already makes sure interactions
# are only included with their lower-order terms, and the old rules
# wrongly stopped position being included without age.

model_selection <- dredge(
  m_full,
  rank = "AICc",
  fixed = c("training_load", "age", "position"),
  trace = TRUE
)

# 5. Display model selection results
cat("\n===== ALL-SUBSETS MODEL SELECTION =====\n")
print(model_selection)

# Display the 10 best models
cat("\n===== TOP 10 MODELS =====\n")
print(head(model_selection, 10))

# 6. Extract best model
best_model_ml <- get.models(
  model_selection,
  subset = 1
)[[1]]

cat("\n===== BEST MODEL (ML) =====\n")
print(summary(best_model_ml))

# 7. Identify competitive models (Delta AICc < 2)
competitive_models <- get.models(
  model_selection,
  subset = delta < 2
)

cat("\n===== NUMBER OF COMPETITIVE MODELS =====\n")
print(length(competitive_models))

# 8. Model averaging (if multiple competitive models)
if (length(competitive_models) > 1) {
  
  averaged_model <- model.avg(competitive_models)
  
  cat("\n===== MODEL AVERAGING =====\n")
  print(summary(averaged_model))
  
}

# ADDED: overall likelihood-ratio test for position (ML fits)
m_with_pos <- lmer(
  minutes_played ~ training_load + age + position + (1 | team),
  data = players,
  REML = FALSE
)

m_no_pos <- lmer(
  minutes_played ~ training_load + age + (1 | team),
  data = players,
  REML = FALSE
)

cat("\n===== OVERALL TEST OF POSITION =====\n")
print(anova(m_no_pos, m_with_pos))

# 9. Refit selected model using REML
# Extract selected fixed-effect formula
final_formula <- formula(best_model_ml)

m_final <- lmer(
  final_formula,
  data = players,
  REML = TRUE
)

cat("\n===== FINAL MODEL (REML) =====\n")
print(summary(m_final))

# 10. Confidence intervals
cat("\n===== 95% CONFIDENCE INTERVALS =====\n")
print(confint(m_final, method = "Wald"))

# 11. Intraclass correlation coefficient
cat("\n===== ICC =====\n")
print(icc(m_final))

# 12. Model diagnostics
cat("\n===== MODEL DIAGNOSTICS =====\n")
print(check_model(m_final))

# 13. Final model fit statistics
cat("\n===== FINAL MODEL AIC =====\n")
print(AIC(m_final))

cat("\n===== FINAL MODEL BIC =====\n")
print(BIC(m_final))

# 14. Random effects
cat("\n===== RANDOM EFFECTS =====\n")
print(VarCorr(m_final))

# 15. Final selected formula
cat("\n===== FINAL MODEL FORMULA =====\n")
print(formula(m_final))

# Create output directory if needed
dir.create(
  "./FINAL/analysis_3_minutes_played",
  recursive = TRUE,
  showWarnings = FALSE
)

# Save diagnostic plots
png(
  filename = "./FINAL/analysis_3_minutes_played/model_diagnostics.png",
  width = 3000,
  height = 3000,
  res = 300
)

tryCatch(
  print(check_model(m_final)),
  finally = de
)


