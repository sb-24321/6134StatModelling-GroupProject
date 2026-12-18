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

# Earlier final model (before the age x training load interaction was found).
# The results from here down to Edson's section use this model and are kept as a record.
# The final model with the interaction, used in the report, is further down this script.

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

## 1. Injury rates by each characteristic ---------------------------------
# Rate with a Wilson 95% interval, which behaves better than +/- 1.96 se
# in small groups
rate_table <- function(group) {
  s <- tapply(players$injured, group, sum)
  n <- tapply(players$injured, group, length)
  ci <- t(mapply(function(s, n) prop.test(s, n, correct = FALSE)$conf.int, s, n))
  data.frame(players = as.vector(n), injured = as.vector(s),
             rate = round(100 * as.vector(s / n), 1),
             lower = round(100 * ci[, 1], 1), upper = round(100 * ci[, 2], 1),
             row.names = names(n))
}
players$age_band <- cut(players$age, c(16, 22, 25, 28, 36),
                        labels = c("17-22", "23-25", "26-28", "29-36"))
players$bmi_band <- cut(players$bmi, c(0, 22, 23, 24, 25, 30), right = FALSE)

rate_table(players$position)
rate_table(players$training_load)
rate_table(players$prev_injuries)
rate_table(players$age_band)
rate_table(players$bmi_band)
chisq.test(table(players$position, players$injured))

## 2. Predictors together -------------------------------------------------
num <- c("age", "minutes_played", "training_load", "prev_injuries", "bmi")
round(cor(players[, num]), 2)
tapply(players$minutes_played, players$position, mean)

# One pair together: age and training load
high <- players$training_load >= 4
low_rates  <- with(players[!high, ], tapply(injured, age_band, mean))
high_rates <- with(players[high, ],  tapply(injured, age_band, mean))
rbind("load 1-3" = low_rates, "load 4-5" = high_rates)

# Minutes played: compare groups, then check the totals are possible.
# 46 matches x 11 players x 90 minutes = 45,540 per club
tapply(players$minutes_played, players$injured, mean)
t.test(minutes_played ~ injured, data = players)
range(tapply(players$minutes_played, players$team, sum))

## 3. Exploratory figure --------------------------------------------------
ci_for <- function(d) {
  s <- tapply(d$injured, d$age_band, sum)
  n <- tapply(d$injured, d$age_band, length)
  t(mapply(function(s, n) prop.test(s, n, correct = FALSE)$conf.int, s, n))
}
lo_ci <- ci_for(players[!high, ])
hi_ci <- ci_for(players[high, ])

png(file.path(out_dir, "figure_exploratory.png"), width = 1800, height = 1100, res = 220)
par(mar = c(4.2, 4.5, 2.5, 1), las = 1, bty = "l")
x <- 1:4
plot(NA, xlim = c(0.8, 4.2), ylim = c(0, 0.65), xaxt = "n", xlab = "Age (years)",
     ylab = "Proportion injured",
     main = "Observed injury rate by age and training load", cex.main = 0.95)
axis(1, at = x, labels = levels(players$age_band))
segments(x - 0.04, lo_ci[, 1], x - 0.04, lo_ci[, 2], col = "grey50")
segments(x + 0.04, hi_ci[, 1], x + 0.04, hi_ci[, 2], col = "#2a78d6")
lines(x - 0.04, low_rates, type = "b", pch = 17, lwd = 2, lty = 2, col = "grey40")
lines(x + 0.04, high_rates, type = "b", pch = 19, lwd = 2, col = "#2a78d6")
legend("topleft", c("Training load 4-5", "Training load 1-3"), pch = c(19, 17),
       lty = c(1, 2), lwd = 2, col = c("#2a78d6", "grey40"), bty = "n")
dev.off()

## 4. check_model() -------------------------------------------------------
# Diagnostics for a logistic regression fitted with glm() to 0/1 data.
#   fit    : the fitted glm
#   data   : the data frame it was fitted to
#   g      : number of Hosmer-Lemeshow groups
#   bins   : number of bins in the binned residual plot
#   n_drop : how many of the most influential players to leave out in the refit
#   file   : name of a png for the plots (NULL draws them on screen)
check_model <- function(fit, data = players, g = 10, bins = 20, n_drop = 5, file = NULL) {
  if (!inherits(fit, "glm")) stop("check_model() needs a glm, not a glmer fit")
  y    <- fit$y
  phat <- round(fitted(fit), 10)         # rounding keeps tied players together
  n    <- length(y)
  
  # Hosmer-Lemeshow: observed against expected injuries in groups of similar risk
  hl <- function(g) {
    grp <- cut(phat, unique(quantile(phat, 0:g / g)), include.lowest = TRUE)
    tab <- data.frame(n = as.vector(tapply(y, grp, length)),
                      observed = as.vector(tapply(y, grp, sum)),
                      expected = as.vector(tapply(phat, grp, sum)))
    x2 <- with(tab, sum((observed - expected)^2 / (expected * (1 - expected / n))))
    df <- nrow(tab) - 2
    list(table = round(tab, 1),
         test = c(groups = g, X2 = x2, df = df, p = pchisq(x2, df, lower.tail = FALSE)))
  }
  
  # Binned residuals: about 95% of bins should lie within 2 standard errors of 0
  bin <- ceiling(bins * rank(phat, ties.method = "first") / n)
  bx  <- tapply(phat, bin, mean)
  br  <- tapply(y - phat, bin, mean)
  bse <- 2 * sqrt(tapply(phat * (1 - phat), bin, sum)) / tapply(y, bin, length)
  
  # Cook's distance, then refit without the n_drop most influential players
  cook  <- cooks.distance(fit)
  top   <- order(cook, decreasing = TRUE)[seq_len(n_drop)]
  refit <- update(fit, data = data[-top, ])
  before <- summary(fit)$coefficients
  after  <- summary(refit)$coefficients
  
  if (!is.null(file)) png(file, width = 2000, height = 950, res = 200)
  old <- par(mfrow = c(1, 2), las = 1)
  plot(bx, br, pch = 19, ylim = range(br, -bse, bse), xlab = "Mean predicted risk",
       ylab = "Mean residual", main = "Binned residuals")
  abline(h = 0)
  lines(bx, bse, lty = 2)
  lines(bx, -bse, lty = 2)
  plot(cook, type = "h", xlab = "Player", ylab = "Cook's distance", main = "Influence")
  par(old)
  if (!is.null(file)) dev.off()
  
  list(hl_table = hl(g)$table,
       hl_test = hl(g)$test,
       hl_sensitivity = t(sapply(c(6, 8:12), function(k) hl(k)$test)),
       bins_outside = c(outside = sum(abs(br) > bse), total = length(br)),
       max_cook = max(cook),
       influential = cbind(data[top, ], cook = cook[top], risk = phat[top]),
       refit = round(cbind(OR = exp(before[, 1]), p = before[, 4],
                           OR_refit = exp(after[, 1]), p_refit = after[, 4]), 4))
}

## 5. Diagnostics on the full model --------------------------------------
check_model(m_full, file = file.path(out_dir, "diagnostics_full.png"))

# Why the deviance test is not used: this looks like an excellent fit, but the
# chi-squared reference does not apply to ungrouped 0/1 data
c(deviance = deviance(m_full), df = df.residual(m_full))

## 6. Diagnostics on the final model -------------------------------------
check_model(m_final, file = file.path(out_dir, "diagnostics_final.png"))

## 7. Age x training load interaction ------------------------------------
# Suggested by the exploratory figure and not yet tested above
m_int3 <- update(m_full, . ~ . + age5:training_load)
anova(m_full, m_int3, test = "Chisq")

m_final_int <- update(m_final, . ~ . + age5:training_load)
anova(m_final, m_final_int, test = "Chisq")
AIC(m_final, m_final_int)
check_model(m_final_int, file = file.path(out_dir, "diagnostics_interaction.png"))

## 8. Final model with the age x training load interaction ----------------
# Centred at age 25 and load 3, so the main effects are meaningful:
#   age_c  : age effect per 5 years for a player on load 3
#   load_c : load effect per level for a 25-year-old
players$age_c  <- (players$age - 25) / 5
players$load_c <- players$training_load - 3

m_int <- glm(injured ~ age_c * load_c + prev_injuries, family = binomial, data = players)
summary(m_int)
anova(update(m_int, . ~ . - age_c:load_c), m_int, test = "Chisq")
drop1(m_int, test = "Chisq")

# Nothing else needs adding back once the interaction is in
anova(m_int, update(m_int, . ~ . + position), test = "Chisq")
anova(m_int, update(m_int, . ~ . + bmi), test = "Chisq")
anova(m_int, update(m_int, . ~ . + mins1000), test = "Chisq")
anova(m_int, update(m_int, . ~ . + load_c:prev_injuries), test = "Chisq")
anova(m_int, update(m_int, . ~ . + age_c:prev_injuries), test = "Chisq")

# Club random effect (still zero variance)
m_glmm_int <- glmer(injured ~ age_c * load_c + prev_injuries + (1 | team),
                    family = binomial, data = players)
VarCorr(m_glmm_int)

# Odds ratios with profile likelihood intervals
or_int <- round(exp(cbind(OR = coef(m_int), confint(m_int))), 2)
or_int
write.csv(or_int, file.path(out_dir, "odds_ratios_interaction.csv"))

# Age odds ratio at each training load, and load odds ratio at ages 20, 25, 30
b <- coef(m_int); V <- vcov(m_int)
cond_or <- function(main, at) {
  est <- b[main] + at * b["age_c:load_c"]
  se  <- sqrt(V[main, main] + at^2 * V["age_c:load_c", "age_c:load_c"] +
                2 * at * V[main, "age_c:load_c"])
  round(exp(c(OR = est, lower = est - 1.96 * se, upper = est + 1.96 * se)), 2)
}
age_by_load <- t(sapply(-2:2, function(l) cond_or("age_c", l)))
rownames(age_by_load) <- paste("load", 1:5)
load_by_age <- t(sapply(c(-1, 0, 1), function(a) cond_or("load_c", a)))
rownames(load_by_age) <- paste("age", c(20, 25, 30))
age_by_load; load_by_age
write.csv(rbind(age_by_load, load_by_age), file.path(out_dir, "conditional_odds_ratios.csv"))

# How many players sit in each age x load cell (load 1 is sparse)
table(load = players$training_load, age = players$age_band)

# Fitted probabilities for example players
ex <- data.frame(
  description   = c("Young, low load, no previous injuries", "Average player",
                    "Older, low load, no previous injuries", "Young, high load, no previous injuries",
                    "Older, high load, two previous injuries"),
  age = c(22, 25, 30, 22, 30), training_load = c(1, 3, 2, 4, 4), prev_injuries = c(0, 1, 0, 0, 2))
ex$age_c <- (ex$age - 25) / 5
ex$load_c <- ex$training_load - 3
pr <- predict(m_int, ex, type = "link", se.fit = TRUE)
ex$prob  <- round(100 * plogis(pr$fit), 1)
ex$lower <- round(100 * plogis(pr$fit - 1.96 * pr$se.fit), 1)
ex$upper <- round(100 * plogis(pr$fit + 1.96 * pr$se.fit), 1)
ex
write.csv(ex, file.path(out_dir, "fitted_probabilities_interaction.csv"), row.names = FALSE)

# Players in the data matching each example (checks we are not extrapolating)
with(players, c(young_low  = sum(age <= 22 & training_load <= 1 & prev_injuries == 0),
                old_low    = sum(age >= 30 & training_load <= 2 & prev_injuries == 0),
                young_high = sum(age <= 22 & training_load >= 4 & prev_injuries == 0),
                old_high   = sum(age >= 30 & training_load >= 4 & prev_injuries >= 2)))

# Diagnostics on the new final model
check_model(m_int, file = file.path(out_dir, "diagnostics_final_interaction.png"))











