# MTH6134 Group Project, Question 2: Player injuries
# Which player characteristics are associated with injury?
# Response: injured (binary), modelled with logistic regression
# Model selection: backward elimination by likelihood ratio test at the 5% level

library(lme4)

# Load data
players <- read.csv("data/league_players.csv")

# Check  data
str(players)
mean(players$injured)
table(players$position)

players$position <- factor(players$position, levels = c("DEF", "GK", "MID", "FWD"))
players$team     <- factor(players$team)

# Rescaled variables so odds ratios are sensible units
players$age5     <- players$age / 5
players$mins1000 <- players$minutes_played / 1000

# Training load as a factor, used to test linear vs factor
players$load_f   <- factor(players$training_load)

# Full model
m_full <- glm(injured ~ position + age5 + mins1000 + training_load +
                prev_injuries + bmi,
              family = binomial, data = players)
summary(m_full)

# Training load: linear vs factor
m_full_f <- glm(injured ~ position + age5 + mins1000 + load_f +
                  prev_injuries + bmi,
                family = binomial, data = players)
anova(m_full, m_full_f, test = "Chisq")


# Interaction: training load and previous injuries
m_int1 <- glm(injured ~ position + age5 + mins1000 + training_load * prev_injuries + bmi,
              family = binomial, data = players)
anova(m_full, m_int1, test = "Chisq")

# Interaction: age and previous injuries
m_int2 <- glm(injured ~ position + age5 * prev_injuries + mins1000 + training_load + bmi,
              family = binomial, data = players)
anova(m_full, m_int2, test = "Chisq")

# Backward elimination by likelihood ratio test
drop1(m_full, test = "Chisq")

# Step 1: remove minutes played
m1 <- update(m_full, . ~ . - mins1000)
drop1(m1, test = "Chisq")

# Step 2: remove BMI
m2 <- update(m1, . ~ . - bmi)
drop1(m2, test = "Chisq")

# Step 3: remove position
m3 <- update(m2, . ~ . - position)
drop1(m3, test = "Chisq")


# Final model from backward elimination
m_final <- m3

# Club random effect
m_glmm <- glmer(injured ~ age5 + training_load + prev_injuries + (1 | team),
                family = binomial, data = players)
summary(m_glmm)

# LRT for the club effect, p-value halved because the variance is on the boundary
lrt_club <- as.numeric(2 * (logLik(m_glmm) - logLik(m_final)))
lrt_club
0.5 * pchisq(lrt_club, df = 1, lower.tail = FALSE)


# Odds ratios with 95% profile likelihood confidence intervals
or_table <- exp(cbind(OR = coef(m_final), confint(m_final)))
round(or_table, 2)


# Output folder
out_dir <- "FINAL/analysis_2_player_characteristics/outputs"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Save odds ratio table
write.csv(round(or_table, 2), file.path(out_dir, "odds_ratios.csv"))


# Odds ratio plot saved as an image
or_plot <- or_table[-1, ]
labels <- c("Age (per 5 years)", "Training load (per level)", "Previous injuries (per injury)")
or_text <- sprintf("%.2f (%.2f, %.2f)", or_plot[, 1], or_plot[, 2], or_plot[, 3])

png(file.path(out_dir, "odds_ratio_plot.png"), width = 1800, height = 800, res = 200)
par(mar = c(5, 14, 2, 9))
plot(or_plot[, 1], 1:3, log = "x", xlim = c(0.9, 2.5), ylim = c(0.5, 3.5), pch = 19,
     yaxt = "n", ylab = "", xlab = "Odds ratio of injury (95% CI, log scale)")
segments(or_plot[, 2], 1:3, or_plot[, 3], 1:3, lwd = 2)
abline(v = 1, lty = 2)
axis(2, at = 1:3, labels = labels, las = 1)
mtext(or_text, side = 4, at = 1:3, las = 1, line = 0.5)
dev.off()


# Fitted probabilities for example players
examples <- data.frame(
  description   = c("Young, low load, no previous injuries",
                    "Average player",
                    "Older, high load, two previous injuries"),
  age           = c(22, round(mean(players$age)), 30),
  training_load = c(1, 3, 4),
  prev_injuries = c(0, 1, 2)
)
examples$age5 <- examples$age / 5

pred <- predict(m_final, newdata = examples, type = "link", se.fit = TRUE)
examples$prob  <- plogis(pred$fit)
examples$lower <- plogis(pred$fit - 1.96 * pred$se.fit)
examples$upper <- plogis(pred$fit + 1.96 * pred$se.fit)
examples[, c("prob", "lower", "upper")] <- round(100 * examples[, c("prob", "lower", "upper")], 1)
examples

write.csv(examples, file.path(out_dir, "fitted_probabilities.csv"), row.names = FALSE)

# Check how many players match the high risk example, to make sure it is not extrapolating
sum(players$age >= 30 & players$training_load >= 4 & players$prev_injuries >= 2)











