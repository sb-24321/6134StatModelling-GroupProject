# ============================================================
# MTH6134 GROUP PROJECT
# QUESTION 1: GOALS SCORED BY ASHFORD
# ============================================================
#
# Research question:
# How do venue (home/away) and opponent rank affect the
# number of goals scored by Ashford United?
#
# Response: Goals scored (count data)
# Distribution: Poisson
# Link function: Log
# Primary analysis: All 46 matches
# Model selection: Sequential likelihood ratio tests
# Significance level: 5%
# Supporting comparison: AIC
# Sensitivity analysis: Investigating Match 8
#
# Interpretation:
# Opponent rank 1 = strongest team.
# A larger rank number indicates a lower-ranked opponent.
#
# Important:
# Results describe associations, not causal effects.
# ============================================================


# ============================================================
# 1. SET UP AND LOAD DATA
# ============================================================

# The script should be run from the main project directory.

out_dir <- "FINAL/Analysis_1_Goals_Scored/Outputs"

dir.create(
  out_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

# Load dataset
matches <- read.csv("data/ashford_matches.csv")

# Inspect dataset
str(matches)
summary(matches)


# ============================================================
# 2. DATA CHECKS AND PREPARATION
# ============================================================

# Check required variables
required_vars <- c(
  "goals_scored",
  "home_away",
  "opponent_rank"
)

if (!all(required_vars %in% names(matches))) {
  stop("Required variables are missing from the dataset.")
}

# Check number of observations
if (nrow(matches) != 46) {
  stop("The dataset should contain exactly 46 matches.")
}

# Check missing values in analysis variables
missing_values <- colSums(is.na(matches[required_vars]))
print(missing_values)

if (any(missing_values > 0)) {
  stop("Missing values detected in the required variables.")
}

# Check goals scored are numeric
if (!is.numeric(matches$goals_scored)) {
  stop("Goals scored must be numeric.")
}

# Check goals scored are finite, non-negative integers
if (any(!is.finite(matches$goals_scored)) ||
    any(matches$goals_scored < 0) ||
    any(matches$goals_scored != floor(matches$goals_scored))) {
  stop("Goals scored must be finite, non-negative whole numbers.")
}

# Check opponent rank is numeric and finite
if (!is.numeric(matches$opponent_rank) ||
    any(!is.finite(matches$opponent_rank))) {
  stop("Opponent rank must contain valid numeric values.")
}

# Check venue categories
if (!all(unique(matches$home_away) %in% c("Away", "Home"))) {
  stop("Unexpected venue categories detected.")
}

# Set Away as the reference category
matches$home_away <- factor(
  matches$home_away,
  levels = c("Away", "Home")
)

# Check that both venues are represented
venue_counts <- table(matches$home_away)
print(venue_counts)

if (any(venue_counts == 0)) {
  stop("Both home and away matches must be represented.")
}

# Check categories and variable summaries
summary(matches$opponent_rank)
summary(matches$goals_scored)


# ============================================================
# 3. EXPLORATORY DATA ANALYSIS
# ============================================================

# Overall mean and variance of goals scored
mean_goals <- mean(matches$goals_scored)
variance_goals <- var(matches$goals_scored)

cat("Mean goals scored:", mean_goals, "\n")
cat("Variance of goals scored:", variance_goals, "\n")

# Frequency distribution of goals scored
goal_frequency <- table(matches$goals_scored)
print(goal_frequency)

# Summary of goals by venue
venue_summary <- aggregate(
  goals_scored ~ home_away,
  data = matches,
  FUN = function(x) c(
    mean = mean(x),
    variance = var(x)
  )
)

print(venue_summary)

# Combined exploratory figure.
# Both panels use the same goals-scored axis to aid comparison.

png(
  filename = file.path(out_dir, "exploratory_analysis.png"),
  width = 1800,
  height = 850,
  res = 180
)

old_par <- par(no.readonly = TRUE)

par(
  mfrow = c(1, 2),
  mar = c(5.5, 5.5, 4, 2),
  cex.main = 1.15,
  cex.lab = 1.1,
  cex.axis = 1.0,
  las = 1
)

common_ylim <- c(
  0,
  max(matches$goals_scored) + 1
)

# Colours used to distinguish home and away matches
venue_colours <- c(
  "Away" = "#0072B2",
  "Home" = "#D55E00"
)

# Panel 1: Goals scored by venue
boxplot(
  goals_scored ~ home_away,
  data = matches,
  ylim = common_ylim,
  xlab = "Venue",
  ylab = "Goals scored",
  main = "Goals scored by venue",
  col = c("#0072B2", "#D55E00"),
  border = "grey30",
  cex.main = 1.15,
  cex.lab = 1.1,
  cex.axis = 1.0
)

# Panel 2: Goals scored against opponent rank
# Different colours distinguish home and away matches.
# Small horizontal jitter helps distinguish overlapping observations.

set.seed(123)

jittered_rank <- jitter(
  matches$opponent_rank,
  amount = 0.12
)

plot(
  jittered_rank,
  matches$goals_scored,
  type = "n",
  xlim = c(0.5, 24.5),
  ylim = common_ylim,
  xaxt = "n",
  xlab = "Opponent rank (1 = strongest)",
  ylab = "Goals scored",
  main = "Goals scored by opponent rank",
  cex.main = 1.15,
  cex.lab = 1.1,
  cex.axis = 1.0
)

axis(
  1,
  at = seq(1, 21, by = 4),
  cex.axis = 1.0
)

points(
  jittered_rank,
  matches$goals_scored,
  pch = 19,
  col = venue_colours[as.character(matches$home_away)],
  cex = 1.1
)

legend(
  "topleft",
  legend = c("Away", "Home"),
  col = venue_colours[c("Away", "Home")],
  pch = 19,
  bty = "n",
  cex = 1.0
)

par(old_par)
dev.off()


# Save descriptive statistics
capture.output(
  list(
    Mean_Goals = mean_goals,
    Variance_Goals = variance_goals,
    Goal_Frequency = goal_frequency,
    Venue_Summary = venue_summary
  ),
  file = file.path(out_dir, "descriptive_statistics.txt")
)


# ============================================================
# 4. FIT CANDIDATE POISSON REGRESSION MODELS
# ============================================================

# A Poisson generalised linear model is used because the
# response variable is a count of goals.
#
# Distribution: Y_i ~ Poisson(mu_i)
# Link: log(mu_i)
#
# Model 0:
# log(mu_i) = beta_0
#
# Model 1:
# log(mu_i) = beta_0 + beta_1 * opponent_rank
#
# Model 2:
# log(mu_i) = beta_0 + beta_1 * opponent_rank
#             + beta_2 * home_away
#
# Model 3:
# log(mu_i) = beta_0 + beta_1 * opponent_rank
#             + beta_2 * home_away
#             + beta_3 * opponent_rank:home_away
#
# Away is the reference category for venue.

# Model 0: Intercept only
model0 <- glm(
  goals_scored ~ 1,
  family = poisson(link = "log"),
  data = matches
)

# Model 1: Opponent rank
model1 <- glm(
  goals_scored ~ opponent_rank,
  family = poisson(link = "log"),
  data = matches
)

# Model 2: Opponent rank and venue (additive model)
model2 <- glm(
  goals_scored ~ opponent_rank + home_away,
  family = poisson(link = "log"),
  data = matches
)

# Model 3: Opponent rank, venue and their interaction
model3 <- glm(
  goals_scored ~ opponent_rank * home_away,
  family = poisson(link = "log"),
  data = matches
)


# ============================================================
# 5. MODEL SELECTION AND COMPARISON
# ============================================================

# Primary model-selection strategy:
# Sequential likelihood ratio tests (LRTs).
#
# Significance level: 5%.
#
# 1. Test whether opponent rank improves the intercept-only model.
# 2. Test whether venue improves the model containing rank.
# 3. Test whether the interaction improves the additive model.
#
# AIC is also reported as supporting evidence.
# Lower AIC indicates a better balance of fit and complexity.

alpha <- 0.05

# AIC comparison
aic_results <- AIC(
  model0,
  model1,
  model2,
  model3
)

print(aic_results)

# Sequential likelihood ratio tests
lrt_01 <- anova(
  model0,
  model1,
  test = "Chisq"
)

lrt_12 <- anova(
  model1,
  model2,
  test = "Chisq"
)

lrt_23 <- anova(
  model2,
  model3,
  test = "Chisq"
)

print(lrt_01)
print(lrt_12)
print(lrt_23)

# Extract LRT p-values
p_rank <- lrt_01$`Pr(>Chi)`[2]
p_venue <- lrt_12$`Pr(>Chi)`[2]
p_interaction <- lrt_23$`Pr(>Chi)`[2]

cat("\nMODEL SELECTION AT THE 5% LEVEL\n")

cat(
  "Adding opponent rank: p =",
  p_rank,
  "\n"
)

cat(
  "Adding venue: p =",
  p_venue,
  "\n"
)

cat(
  "Adding interaction: p =",
  p_interaction,
  "\n"
)

# Save model comparison results
capture.output(
  list(
    Significance_Level = alpha,
    AIC_Comparison = aic_results,
    LRT_M0_vs_M1 = lrt_01,
    LRT_M1_vs_M2 = lrt_12,
    LRT_M2_vs_M3 = lrt_23
  ),
  file = file.path(out_dir, "model_comparisons.txt")
)

# The additive model is retained because:
# - Opponent rank improves the intercept-only model.
# - Venue improves the model containing opponent rank.
# - The interaction does not significantly improve the additive model.
#
# The AIC comparison provides supporting evidence for this choice.

selected_model <- model2


# ============================================================
# 6. INTERPRETATION OF THE SELECTED MODEL
# ============================================================

selected_summary <- summary(selected_model)
print(selected_summary)

# Exponentiated coefficients (rate ratios)
rate_ratios <- exp(coef(selected_model))
print(rate_ratios)

# 95% Wald confidence intervals for rate ratios
rate_ratio_ci <- exp(confint.default(selected_model))
print(rate_ratio_ci)

# Combine estimates, standard errors, p-values and confidence intervals
coefficient_table <- selected_summary$coefficients

effects_table <- data.frame(
  Term = rownames(coefficient_table),
  Estimate = coefficient_table[, "Estimate"],
  Standard_Error = coefficient_table[, "Std. Error"],
  Wald_p_value = coefficient_table[, "Pr(>|z|)"],
  Rate_Ratio = as.numeric(rate_ratios),
  Lower_95_CI = rate_ratio_ci[, 1],
  Upper_95_CI = rate_ratio_ci[, 2]
)

print(effects_table)

write.csv(
  effects_table,
  file = file.path(out_dir, "coefficient_effects.csv"),
  row.names = FALSE
)

# Interpretation guide:
#
# Opponent rank:
# The rate ratio represents the multiplicative change in expected
# goals for a one-place increase in the opponent's numerical rank,
# holding venue constant.
#
# Since rank 1 is the strongest team, a one-place increase means
# facing an opponent ranked one position lower in the league.
#
# Venue:
# The home rate ratio compares expected goals at home with expected
# goals away, holding opponent rank constant.
#
# These are associations, not causal effects.
#
# Note:
# The Wald p-values above test individual coefficients.
# The LRT p-values in Section 5 compare nested models.
# They are different statistical tests and need not be identical.


# ============================================================
# 7. GOODNESS OF FIT AND DISPERSION
# ============================================================

# Residual deviance and degrees of freedom
residual_deviance <- deviance(selected_model)
residual_df <- df.residual(selected_model)

# Deviance-based dispersion estimate
deviance_dispersion <- residual_deviance / residual_df

# Approximate goodness-of-fit p-value
gof_p_value <- pchisq(
  residual_deviance,
  df = residual_df,
  lower.tail = FALSE
)

# Pearson dispersion estimate
pearson_dispersion <- sum(
  residuals(selected_model, type = "pearson")^2
) / residual_df

cat("Residual deviance:", residual_deviance, "\n")
cat("Residual degrees of freedom:", residual_df, "\n")
cat("Deviance dispersion:", deviance_dispersion, "\n")
cat("Pearson dispersion:", pearson_dispersion, "\n")
cat("Approximate GOF p-value:", gof_p_value, "\n")

# Save goodness-of-fit results
capture.output(
  list(
    Residual_Deviance = residual_deviance,
    Residual_DF = residual_df,
    Deviance_Dispersion = deviance_dispersion,
    Pearson_Dispersion = pearson_dispersion,
    Approximate_GOF_P_Value = gof_p_value
  ),
  file = file.path(out_dir, "goodness_of_fit.txt")
)

# Values near 1 for the dispersion estimates are consistent with
# the Poisson mean-variance assumption.
#
# The approximate chi-squared goodness-of-fit test is interpreted
# alongside the residual diagnostics, not in isolation.


# ============================================================
# 8. QUASI-POISSON SUPPLEMENTARY CHECK
# ============================================================

# Fit a quasi-Poisson model to allow for possible overdispersion.
# This is a supplementary check, not the primary model.

quasi_model <- glm(
  goals_scored ~ opponent_rank + home_away,
  family = quasipoisson(link = "log"),
  data = matches
)

quasi_summary <- summary(quasi_model)
print(quasi_summary)

# Compare coefficient standard errors
poisson_comparison <- selected_summary$coefficients
quasi_comparison <- quasi_summary$coefficients

standard_error_comparison <- data.frame(
  Term = rownames(poisson_comparison),
  Poisson_SE = poisson_comparison[, "Std. Error"],
  Quasi_Poisson_SE = quasi_comparison[, "Std. Error"]
)

print(standard_error_comparison)

write.csv(
  standard_error_comparison,
  file = file.path(out_dir, "standard_error_comparison.csv"),
  row.names = FALSE
)

capture.output(
  quasi_summary,
  file = file.path(out_dir, "quasi_poisson_summary.txt")
)


# ============================================================
# 9. PREDICTED GOALS
# ============================================================

# Predicted expected number of goals for each match
matches$predicted_goals <- predict(
  selected_model,
  type = "response"
)

# Save actual and predicted goals
predictions <- data.frame(
  Match = seq_len(nrow(matches)),
  Actual_Goals = matches$goals_scored,
  Predicted_Goals = matches$predicted_goals,
  Venue = matches$home_away,
  Opponent_Rank = matches$opponent_rank
)

write.csv(
  predictions,
  file = file.path(out_dir, "predicted_goals.csv"),
  row.names = FALSE
)


# ============================================================
# 10. MODEL DIAGNOSTICS
# ============================================================

# Examine:
# - Deviance residuals against fitted values.
# - Pearson residuals against fitted values.
# - Cook's distance for influential observations.
# - Residuals against opponent rank.
#
# For a Poisson GLM, residuals are not expected to be normally
# distributed in the same way as in a normal linear regression.
# The diagnostic plots are therefore used to look for unusual
# observations and systematic patterns, rather than to demand
# normally distributed residuals.

png(
  filename = file.path(out_dir, "model_diagnostics.png"),
  width = 1200,
  height = 1000
)

old_par <- par(no.readonly = TRUE)
par(mfrow = c(2, 2))

# Deviance residuals against fitted values
plot(
  fitted(selected_model),
  residuals(selected_model, type = "deviance"),
  xlab = "Fitted expected goals",
  ylab = "Deviance residuals",
  main = "Deviance residuals vs fitted",
  pch = 19
)

abline(h = 0, lty = 2)

# Pearson residuals against fitted values
plot(
  fitted(selected_model),
  residuals(selected_model, type = "pearson"),
  xlab = "Fitted expected goals",
  ylab = "Pearson residuals",
  main = "Pearson residuals vs fitted",
  pch = 19
)

abline(h = 0, lty = 2)

# Cook's distance
plot(
  cooks.distance(selected_model),
  type = "h",
  xlab = "Match",
  ylab = "Cook's distance",
  main = "Influence by match"
)

# Residuals against leverage
plot(
  selected_model,
  which = 5
)

par(old_par)
dev.off()

# Normal Q-Q plot of deviance residuals
# Used as an additional diagnostic check.
# Poisson regression does not require normally distributed residuals.

png(
  filename = file.path(out_dir, "qq_diagnostic.png"),
  width = 800,
  height = 700
)

old_par <- par(no.readonly = TRUE)

plot(
  selected_model,
  which = 2,
  main = "Normal Q-Q plot of deviance residuals"
)

par(old_par)
dev.off()

# Pearson residuals against opponent rank
png(
  filename = file.path(
    out_dir,
    "residuals_against_opponent_rank.png"
  ),
  width = 1000,
  height = 650
)

plot(
  matches$opponent_rank,
  residuals(selected_model, type = "pearson"),
  xlab = "Opponent rank",
  ylab = "Pearson residuals",
  main = "Residuals against opponent rank",
  pch = 19
)

abline(h = 0, lty = 2)

lines(
  lowess(
    matches$opponent_rank,
    residuals(selected_model, type = "pearson")
  ),
  lwd = 2
)

dev.off()


# ============================================================
# 11. IDENTIFY INFLUENTIAL OBSERVATIONS
# ============================================================

diagnostics <- data.frame(
  Match = seq_len(nrow(matches)),
  Goals_Scored = matches$goals_scored,
  Opponent_Rank = matches$opponent_rank,
  Venue = matches$home_away,
  Cooks_Distance = cooks.distance(selected_model),
  Leverage = hatvalues(selected_model),
  Standardised_Residual = rstandard(selected_model)
)

# Identify the five observations with the largest Cook's distances
top_influential <- diagnostics[
  order(diagnostics$Cooks_Distance, decreasing = TRUE),
][1:5, ]

print(top_influential)

write.csv(
  diagnostics,
  file = file.path(out_dir, "all_influence_diagnostics.csv"),
  row.names = FALSE
)

write.csv(
  top_influential,
  file = file.path(out_dir, "influential_observations.csv"),
  row.names = FALSE
)


# ============================================================
# 12. SENSITIVITY ANALYSIS: INVESTIGATE MATCH 8
# ============================================================

# Match 8 is investigated because the diagnostic analysis
# identified it as particularly influential.
#
# It is retained in the primary analysis unless there is
# independent evidence that the observation is erroneous.

match_8 <- matches[8, ]
print(match_8)

# Fit the selected additive model using all 46 matches
model_full <- glm(
  goals_scored ~ opponent_rank + home_away,
  family = poisson(link = "log"),
  data = matches
)

# Temporarily exclude Match 8
matches_without_8 <- matches[-8, ]

# Refit the same model using the remaining 45 matches
model_without_8 <- glm(
  goals_scored ~ opponent_rank + home_away,
  family = poisson(link = "log"),
  data = matches_without_8
)

# Compare coefficient estimates
sensitivity_coefficients <- data.frame(
  Term = names(coef(model_full)),
  Full_Model = coef(model_full),
  Without_Match_8 = coef(model_without_8)
)

sensitivity_coefficients$Difference <-
  sensitivity_coefficients$Without_Match_8 -
  sensitivity_coefficients$Full_Model

print(sensitivity_coefficients)

write.csv(
  sensitivity_coefficients,
  file = file.path(out_dir, "sensitivity_coefficients.csv"),
  row.names = FALSE
)

# Compare rate ratios
full_rate_ratios <- exp(coef(model_full))
reduced_rate_ratios <- exp(coef(model_without_8))

# Compare 95% Wald confidence intervals
full_ci <- exp(confint.default(model_full))
reduced_ci <- exp(confint.default(model_without_8))

sensitivity_intervals <- data.frame(
  Term = names(full_rate_ratios),
  Full_Rate_Ratio = as.numeric(full_rate_ratios),
  Full_Lower_95_CI = full_ci[, 1],
  Full_Upper_95_CI = full_ci[, 2],
  Without_Match_8_Rate_Ratio = as.numeric(reduced_rate_ratios),
  Reduced_Lower_95_CI = reduced_ci[, 1],
  Reduced_Upper_95_CI = reduced_ci[, 2]
)

print(sensitivity_intervals)

write.csv(
  sensitivity_intervals,
  file = file.path(out_dir, "sensitivity_confidence_intervals.csv"),
  row.names = FALSE
)

# Save the reduced-model summary
capture.output(
  list(
    Match_8 = match_8,
    Full_Model = summary(model_full),
    Model_Without_Match_8 = summary(model_without_8),
    Sensitivity_Confidence_Intervals = sensitivity_intervals
  ),
  file = file.path(out_dir, "sensitivity_analysis.txt")
)


# ============================================================
# 13. MODEL SELECTION SENSITIVITY: WITHOUT MATCH 8
# ============================================================

# Repeat the candidate-model comparison using the 45 matches
# remaining after excluding Match 8.
#
# This checks whether the preferred model structure changes.

# Model 0: Intercept only
model0_no8 <- glm(
  goals_scored ~ 1,
  family = poisson(link = "log"),
  data = matches_without_8
)

# Model 1: Opponent rank
model1_no8 <- glm(
  goals_scored ~ opponent_rank,
  family = poisson(link = "log"),
  data = matches_without_8
)

# Model 2: Opponent rank and venue
model2_no8 <- glm(
  goals_scored ~ opponent_rank + home_away,
  family = poisson(link = "log"),
  data = matches_without_8
)

# Model 3: Interaction
model3_no8 <- glm(
  goals_scored ~ opponent_rank * home_away,
  family = poisson(link = "log"),
  data = matches_without_8
)

# AIC comparison using the same 45 observations
aic_no8 <- AIC(
  model0_no8,
  model1_no8,
  model2_no8,
  model3_no8
)

print(aic_no8)

# Sequential likelihood ratio tests
lrt_01_no8 <- anova(
  model0_no8,
  model1_no8,
  test = "Chisq"
)

lrt_12_no8 <- anova(
  model1_no8,
  model2_no8,
  test = "Chisq"
)

lrt_23_no8 <- anova(
  model2_no8,
  model3_no8,
  test = "Chisq"
)

print(lrt_01_no8)
print(lrt_12_no8)
print(lrt_23_no8)

# Goodness of fit for the reduced additive model
deviance_no8 <- deviance(model2_no8)
df_no8 <- df.residual(model2_no8)

gof_no8 <- pchisq(
  deviance_no8,
  df = df_no8,
  lower.tail = FALSE
)

cat("Reduced model residual deviance:", deviance_no8, "\n")
cat("Reduced model residual degrees of freedom:", df_no8, "\n")
cat("Reduced model GOF p-value:", gof_no8, "\n")

# Save reduced-sample model comparisons
capture.output(
  list(
    AIC_Comparison = aic_no8,
    LRT_M0_vs_M1 = lrt_01_no8,
    LRT_M1_vs_M2 = lrt_12_no8,
    LRT_M2_vs_M3 = lrt_23_no8,
    Reduced_Model_Summary = summary(model2_no8),
    Residual_Deviance = deviance_no8,
    Residual_DF = df_no8,
    GOF_P_Value = gof_no8
  ),
  file = file.path(out_dir, "sensitivity_model_comparisons.txt")
)


# ============================================================
# 14. CHECK FOR A POSSIBLE QUADRATIC RANK RELATIONSHIP
# ============================================================

# The primary model assumes a linear relationship between
# opponent rank and the log of expected goals.
#
# A quadratic term is tested to investigate possible curvature.
# Opponent rank is centred to make the polynomial model easier
# to interpret and reduce correlation between the linear and
# squared terms.

matches$opponent_rank_c <-
  matches$opponent_rank - mean(matches$opponent_rank)

# Linear rank model
model_linear <- glm(
  goals_scored ~ opponent_rank_c + home_away,
  family = poisson(link = "log"),
  data = matches
)

# Quadratic rank model
model_quadratic <- glm(
  goals_scored ~ opponent_rank_c +
    I(opponent_rank_c^2) + home_away,
  family = poisson(link = "log"),
  data = matches
)

# Compare AIC
aic_quadratic <- AIC(
  model_linear,
  model_quadratic
)

print(aic_quadratic)

# Likelihood ratio test
lrt_quadratic <- anova(
  model_linear,
  model_quadratic,
  test = "Chisq"
)

print(lrt_quadratic)

# Inspect quadratic model coefficients
quadratic_summary <- summary(model_quadratic)
print(quadratic_summary)

# Save quadratic comparison
capture.output(
  list(
    AIC_Comparison = aic_quadratic,
    Likelihood_Ratio_Test = lrt_quadratic,
    Quadratic_Model_Summary = quadratic_summary
  ),
  file = file.path(out_dir, "quadratic_rank_check.txt")
)

# The quadratic model is treated as a supplementary check.
# The simpler linear specification remains the primary model
# unless the evidence supports the additional complexity.
#
# A non-significant quadratic term does not prove that the
# relationship is exactly linear.


# ============================================================
# 15. SAVE FINAL MODEL RESULTS
# ============================================================

capture.output(
  selected_summary,
  file = file.path(out_dir, "selected_model_summary.txt")
)

capture.output(
  list(
    Residual_Deviance = residual_deviance,
    Residual_DF = residual_df,
    Deviance_Dispersion = deviance_dispersion,
    Pearson_Dispersion = pearson_dispersion,
    GOF_P_Value = gof_p_value
  ),
  file = file.path(out_dir, "goodness_of_fit.txt")
)

# Save a concise record of the primary model-selection results
capture.output(
  list(
    Significance_Level = alpha,
    Selected_Model = "Poisson: goals_scored ~ opponent_rank + home_away",
    Rank_LRT_p_value = p_rank,
    Venue_LRT_p_value = p_venue,
    Interaction_LRT_p_value = p_interaction,
    AIC_Comparison = aic_results
  ),
  file = file.path(out_dir, "final_model_selection.txt")
)


# ============================================================
# END OF QUESTION 1 ANALYSIS
# ============================================================

cat("\nQuestion 1 analysis completed successfully.\n")
cat("Primary model: Additive Poisson regression (Model 2).\n")
cat("Primary dataset: All 46 matches.\n")
cat("Model selection: Sequential likelihood ratio tests at 5%.\n")
cat("AIC: Supporting model comparison.\n")
cat("Outputs saved in:", out_dir, "\n")