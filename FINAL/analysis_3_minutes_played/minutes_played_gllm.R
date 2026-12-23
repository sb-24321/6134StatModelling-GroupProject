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

options(na.action = "na.fail")

# 3. Preliminary Analysis
players$position <- factor(
  players$position,
  levels = c("GK", "DEF", "MID", "FWD"),
  labels = c("Goalkeeper", "Defender", "Midfielder", "Forward")
)

players$training_load <- factor(
  players$training_load,
  levels = sort(unique(players$training_load))
)

players$injury_status <- factor(
  players$injured,
  levels = c(0, 1),
  labels = c("Has not injured", "Has been Injured")
)

max_minutes <- ceiling(
  max(players$minutes_played, na.rm = TRUE) * 1.15 / 100
) * 100


plot_average <- function(variable, title, x_label) {

  averages <- aggregate(
    players$minutes_played,
    by = list(category = players[[variable]]),
    FUN = mean,
    na.rm = TRUE
  )

  positions <- barplot(
    averages$x,
    names.arg = averages$category,
    main = title,
    xlab = x_label,
    ylab = "Average Minutes Played",
    col = "steelblue",
    ylim = c(0, max_minutes),
    las = 1,
    cex.names = 0.8
  )

  text(
    x = positions,
    y = averages$x,
    labels = round(averages$x),
    pos = 3,
    cex = 0.8
  )
}

png(
  filename = "./FINAL/analysis_3_minutes_played/model_diagnostics.png",
  width = 2400,
  height = 3000,
  res = 300
)

layout(matrix(c(
  1, 2,
  3, 4,
  5, 6,
  7, 7
), nrow = 4, byrow = TRUE))

par(
  oma = c(1, 1, 3, 1),
  mar = c(4, 4, 3, 1)
)

plot_average(
  "position",
  "Minutes by Position",
  "Playing Position"
)


plot_average(
  "training_load",
  "Minutes by Training Load",
  "Training Load"
)


age_data <- aggregate(
  minutes_played ~ age,
  data = players,
  FUN = mean
)

plot(
  age_data$age,
  age_data$minutes_played,
  type = "b",
  pch = 19,
  col = "steelblue",
  main = "Minutes by Age",
  xlab = "Age",
  ylab = "Average Minutes Played",
  ylim = c(0, max_minutes)
)


plot_average(
  "prev_injuries",
  "Minutes by Previous Injuries",
  "Number of Previous Injuries"
)


plot(
  players$bmi,
  players$minutes_played,
  pch = 19,
  col = "grey40",
  cex = 0.6,
  main = "Minutes by BMI",
  xlab = "BMI",
  ylab = "Minutes Played",
  ylim = c(0, max_minutes)
)

lines(
  lowess(
    players$bmi,
    players$minutes_played
  ),
  col = "steelblue",
  lwd = 2
)


plot_average(
  "injury_status",
  "Minutes by Injury Status",
  "Injury Status"
)


team_data <- aggregate(
  minutes_played ~ team,
  data = players,
  FUN = mean
)

team_data <- team_data[
  order(team_data$minutes_played),
]

par(mar = c(4, 10, 3, 2))

team_positions <- barplot(
  team_data$minutes_played,
  names.arg = team_data$team,
  horiz = TRUE,
  col = "steelblue",
  main = "Minutes by Team",
  xlab = "Average Minutes Played",
  xlim = c(0, max_minutes),
  las = 1,
  cex.names = 0.65
)

text(
  x = team_data$minutes_played,
  y = team_positions,
  labels = round(team_data$minutes_played),
  pos = 4,
  cex = 0.6
)

mtext(
  "Factors Associated with Minutes Played",
  outer = TRUE,
  side = 3,
  line = 1,
  cex = 1.5,
  font = 2
)

dev.off()


# 4. Fit saturated model with all interactions
m_full <- lmer(
  minutes_played ~ training_load * age * position +
    (1 | team),
  data = players,
  REML = FALSE
)

cat("\n===== SATURATED MODEL =====\n")
print(summary(m_full))

# 5. All-subsets regression
model_selection <- dredge(
  m_full,
  rank = "AICc",
  fixed = c("training_load", "age", "position"),
  trace = TRUE
)

# 6. Display model selection results
cat("\n===== ALL-SUBSETS MODEL SELECTION =====\n")
print(model_selection)

# Display the 10 best models
cat("\n===== TOP 10 MODELS =====\n")
print(head(model_selection, 10))

# 7. Extract best model
best_model_ml <- get.models(
  model_selection,
  subset = 1
)[[1]]

cat("\n===== BEST MODEL (ML) =====\n")
print(summary(best_model_ml))

# 8. Identify competitive models (Delta AICc < 2)
competitive_models <- get.models(
  model_selection,
  subset = delta < 2
)

cat("\n===== NUMBER OF COMPETITIVE MODELS =====\n")
print(length(competitive_models))

# 9. Model averaging (if multiple competitive models)
if (length(competitive_models) > 1) {
  
  averaged_model <- model.avg(competitive_models)
  
  cat("\n===== MODEL AVERAGING =====\n")
  print(summary(averaged_model))
  
}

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

# 10. Refit selected model using REML
# Extract selected fixed-effect formula
final_formula <- formula(best_model_ml)

m_final <- lmer(
  final_formula,
  data = players,
  REML = TRUE
)

print("\n### TESTING MODEL WITHOUT AGE ###\n")

model_without_age <- lmer(
  minutes_played ~ position + training_load + (1 | team),
  data = players,
  REML = FALSE
)

# Compare AIC and BIC
print(AIC(m_final, model_without_age))
print(BIC(m_final, model_without_age))

# Likelihood ratio test
print(anova(model_without_age, m_final))

# View model summaries
print(summary(model_without_age))

print("\n### FINSHED TESING MODEL WITHOUT AGE ###\n")

m_final <- model_without_age

cat("\n===== FINAL MODEL (REML) =====\n")
print(summary(m_final))

# 11. Confidence intervals
cat("\n===== 95% CONFIDENCE INTERVALS =====\n")
print(confint(m_final, method = "Wald"))

# 12. Intraclass correlation coefficient
cat("\n===== ICC =====\n")
print(icc(m_final))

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

# Create output directory
dir.create(
  "./FINAL/analysis_3_minutes_played",
  recursive = TRUE,
  showWarnings = FALSE
)

cat("\n===== MODEL DIAGNOSTICS =====\n")
# 16. Save diagnostic plots
png(
  filename = "./FINAL/analysis_3_minutes_played/model_diagnostics.png",
  width = 2500,
  height = 2500,
  res = 300
)

print(check_model(m_final))

dev.off()

