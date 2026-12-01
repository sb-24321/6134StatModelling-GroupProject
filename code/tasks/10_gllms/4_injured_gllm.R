
library(lme4)
library(performance)

players <- read.csv("./data/league_players.csv")
m1 <- glmer(injured ~ age + minutes_played + training_load + prev_injuries + bmi + position + (1 | team),
            data = players, family = binomial)

print(summary(m1))
print(confint(m1, method = "Wald"))   # 95% confidence intervals for fixed effects
print(icc(m1))                        # share of variance lying between teams
print(check_model(m1))                # residual and random-effect diagnostics

