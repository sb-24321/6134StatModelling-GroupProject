# MTH6134 Group Project — Question 1: Goals Scored

**Detailed working analysis summary**

**Research question:** How do venue (home/away) and opponent rank affect the number of goals scored by Ashford?

> **Purpose of this document:** This is a detailed working record of the Question 1 analysis. It is not the final group report. It preserves the statistical methods, model-selection decisions, numerical results, interpretations, diagnostic findings and limitations so that the relevant material can later be selected and condensed for the final report.

---

## 1. Aim and research question

The aim of this analysis is to investigate how Ashford United's number of goals scored is associated with the venue of a match (home or away) and the rank of the opposing team.

The analysis considers three main questions:

1. Is opponent rank associated with the number of goals scored?
2. Is there an association between playing at home and the number of goals scored?
3. Does the relationship between opponent rank and goals scored differ between home and away matches?

We also assess whether the selected model provides an adequate description of the observed data and investigate the influence of unusual observations.

## 2. Data and exploratory analysis

### 2.1 Dataset

The analysis uses `ashford_matches.csv`, containing **46 matches** played by Ashford United during the fictional 2023/24 Midland Premier League season. Each row represents one match.

The variables used are:

| Variable | Description | Role |
|---|---|---|
| `goals_scored` | Number of goals scored by Ashford in a match | Response |
| `home_away` | Whether Ashford played at home or away | Explanatory variable |
| `opponent_rank` | Final league position of the opposing team | Explanatory variable |

There are **23 home matches and 23 away matches**. The required variables contain no missing values.

For opponent rank, **1 represents the strongest team**, with larger numerical values representing lower-ranked teams. Therefore, a positive association with opponent rank means Ashford tended to score more goals against lower-ranked opponents.

### 2.2 Distribution of goals scored

Across all 46 matches:

- Mean goals scored: **1.304**
- Variance of goals scored: **1.994**
- Matches with 0 goals: **14**
- Matches with 1 goal: **15**
- Matches with 2 goals: **11**
- Matches with 3 goals: **5**
- Matches with 8 goals: **1**

The variance exceeds the mean, which makes it important to assess whether the Poisson model's variance assumptions are reasonable.

The average number of goals scored was:

| Venue | Number of matches | Mean goals scored |
|---|---:|---:|
| Home | 23 | **1.739** |
| Away | 23 | **0.870** |

This descriptive comparison suggests that Ashford scored more goals at home. However, it does not account for differences in opponent rank, so the regression analysis is needed to assess the venue association while controlling for opponent rank.

One match stands out: Ashford scored **8 goals** in a home match against an opponent ranked 24th. This observation is investigated further in the influence and sensitivity analyses.

### 2.3 Exploratory figure

The current script produces one combined exploratory figure:

- `exploratory_analysis.png`

It contains two panels:

1. Goals scored by venue.
2. Goals scored against opponent rank.

The panels use the same goals-scored axis to make comparisons easier. The opponent-rank axis is labelled to clarify that rank 1 represents the strongest opponent.

This combined figure replaces the two separate exploratory plots used in an earlier version of the analysis.

## 3. Statistical methods

### 3.1 Choice of model

The response variable, `goals_scored`, is a non-negative count. We therefore use a **generalised linear model (GLM)** with:

- **Response distribution:** Poisson.
- **Link function:** Logarithmic.
- **Linear predictor:** Opponent rank and venue.

The Poisson model is appropriate as a starting point for modelling count data. The log link ensures that fitted expected numbers of goals are positive.

Let \(Y_i\) represent the number of goals scored by Ashford in match \(i\). The selected model is:

\[
Y_i \sim \operatorname{Poisson}(\mu_i)
\]

\[
\log(\mu_i)
=
\beta_0+\beta_1(\text{opponent rank}_i)
+\beta_2(\text{home}_i)
\]

Here, Away is the reference category for venue. The coefficient for Home therefore represents the difference between home and away matches, holding opponent rank constant.

### 3.2 Candidate models

Four candidate models were fitted to all 46 matches.

| Model | Formula | Description |
|---|---|---|
| M0 | `goals_scored ~ 1` | Intercept-only model |
| M1 | `goals_scored ~ opponent_rank` | Opponent rank only |
| M2 | `goals_scored ~ opponent_rank + home_away` | Additive effects of rank and venue |
| M3 | `goals_scored ~ opponent_rank * home_away` | Includes the rank-by-venue interaction |

The models were compared using:

- **Likelihood ratio tests (LRTs):** to assess whether adding explanatory terms significantly improved model fit.
- **Akaike's Information Criterion (AIC):** to compare relative model fit while accounting for model complexity.

A **5% significance level** was used for hypothesis testing.

The interaction model was included to investigate whether the association between opponent rank and expected goals differed according to venue.

### 3.3 Model assessment

The selected model was assessed using:

- Residual deviance relative to residual degrees of freedom.
- An approximate chi-squared goodness-of-fit test.
- Pearson dispersion.
- Residual diagnostic plots.
- Influence measures, including Cook's distance, leverage and standardised residuals.

Additional checks were conducted:

- A quasi-Poisson model was fitted to assess whether allowing the variance to be a multiple of the mean materially changed the standard errors.
- A quadratic opponent-rank term was investigated to check for possible curvature.
- A sensitivity analysis excluded Match 8 to assess how strongly the main findings depended on this observation.

These additional analyses are supplementary checks. The primary analysis remains based on all 46 matches.

## 4. Model selection and results

### 4.1 Model comparison

The AIC values for the four candidate models were:

| Model | Terms | AIC |
|---|---|---:|
| M0 | Intercept only | 144.492 |
| M1 | Opponent rank | 138.229 |
| M2 | Opponent rank + venue | **133.433** |
| M3 | Opponent rank × venue | 135.072 |

M2 had the lowest AIC and was therefore preferred among the four candidate models.

The sequential likelihood ratio tests gave the following results:

| Comparison | Change in deviance | p-value | Interpretation |
|---|---:|---:|---|
| M0 versus M1: add opponent rank | 8.263 | **0.0040** | Significant improvement |
| M1 versus M2: add venue | 6.796 | **0.0091** | Significant improvement |
| M2 versus M3: add interaction | 0.361 | 0.5479 | No significant improvement |

At the 5% significance level, adding opponent rank significantly improved the intercept-only model. Adding venue also significantly improved the model containing opponent rank.

However, adding the interaction did not significantly improve the additive model.

There is therefore insufficient evidence that the association between opponent rank and expected goals differs between home and away matches. The simpler additive model, M2, was retained.

**Selected model:**

```r
goals_scored ~ opponent_rank + home_away
```

### 4.2 Coefficient estimates and rate ratios

The selected model's estimated coefficients and exponentiated coefficients are:

| Term | Estimate | Standard error | Wald p-value | Rate ratio | 95% CI for rate ratio |
|---|---:|---:|---:|---:|---:|
| Intercept | -0.8988 | 0.3705 | 0.0153 | 0.407 | Not central to interpretation |
| Opponent rank | 0.05435 | 0.01939 | 0.0051 | **1.056** | **1.016–1.097** |
| Home (versus Away) | 0.6931 | 0.2739 | 0.0114 | **2.000** | **1.169–3.421** |

The exponentiated coefficients are rate ratios. They describe multiplicative changes in the expected number of goals, holding the other explanatory variable constant.

#### Opponent rank

The estimated rate ratio is **1.056**, with a 95% confidence interval of **1.016 to 1.097**.

For each one-place increase in the opponent's numerical rank, the expected number of goals scored by Ashford is estimated to increase by approximately **5.6%**, holding venue constant.

Since a higher numerical rank represents a lower-ranked opponent, this suggests that Ashford tended to score more goals against lower-ranked teams.

The confidence interval excludes 1, providing evidence of a positive association at the 5% level.

#### Venue

The estimated rate ratio for Home compared with Away is **2.000**, with a 95% confidence interval of **1.169 to 3.421**.

Holding opponent rank constant, the model estimates that Ashford's expected number of goals was approximately **twice as high at home as away**.

The confidence interval excludes 1, providing evidence of a positive association between playing at home and expected goals.

#### Intercept

The intercept represents the expected number of goals in an away match against an opponent with rank zero.

Since rank zero is outside the observed ranking range, the intercept is not substantively meaningful on its own and does not need emphasis in the final report.

### 4.3 Interpretation and critical consideration

Both opponent rank and venue have positive estimated associations with expected goals in the selected model.

The direction of these findings is plausible: Ashford may be expected to score more against lower-ranked opponents, while playing at home may be associated with higher scoring.

However, these results describe associations within the observed matches. They do not establish that opponent rank or venue causes a change in the number of goals scored.

The confidence intervals are also relatively wide, particularly for the home effect. This uncertainty should be considered when interpreting the estimated size of the associations.

## 5. Goodness of fit and model diagnostics

### 5.1 Goodness of fit

For the selected additive Poisson model:

| Statistic | Result |
|---|---:|
| Residual deviance | 49.785 |
| Residual degrees of freedom | 43 |
| Deviance dispersion | 1.158 |
| Pearson dispersion | 0.990 |
| Approximate chi-squared GOF p-value | 0.221 |

The approximate goodness-of-fit test gives a p-value of **0.221**. At the 5% significance level, this does not provide evidence of a lack of fit.

The Pearson dispersion statistic of **0.990** is close to 1. This provides no indication of substantial overdispersion relative to the Poisson model.

The deviance dispersion is slightly above 1, at approximately 1.158, but does not by itself indicate a serious problem.

### 5.2 Quasi-Poisson comparison

A supplementary quasi-Poisson model was fitted to investigate whether allowing the variance to be a multiple of the mean materially affected the standard errors.

The estimated quasi-Poisson dispersion was approximately **0.990**.

The standard errors were almost identical:

| Term | Poisson SE | Quasi-Poisson SE |
|---|---:|---:|
| Intercept | 0.37052 | 0.36874 |
| Opponent rank | 0.01939 | 0.01930 |
| Home | 0.27386 | 0.27254 |

This comparison suggests that the standard errors from the Poisson model were not materially understated by overdispersion.

Overall, the goodness-of-fit and dispersion checks do not identify a serious problem with retaining the Poisson specification. However, these checks cannot prove that every modelling assumption is exactly satisfied.

### 5.3 Diagnostic plots

The current script produces `model_diagnostics.png`, which contains four diagnostic panels:

- Deviance residuals against fitted values.
- Pearson residuals against fitted values.
- Cook's distance.
- Residuals against leverage.

These plots support the assessment of residual patterns and potentially influential observations.

The script also records influence measures in `influential_observations.csv`.

## 6. Influential observation: Match 8

The influence analysis identified **Match 8** as particularly influential.

In this match:

- Venue: Home.
- Goals scored: 8.
- Opponent rank: 24.
- Fitted expected goals: approximately 3.00.
- Cook's distance: approximately 0.639.
- Leverage: approximately 0.162.
- Standardised residual: approximately 3.153.

The next largest Cook's distances were substantially smaller, at approximately 0.076 for Match 31 and 0.071 for Match 34.

This indicates that Match 8 has a considerably greater influence on the fitted model than the other observations.

An influential observation is not automatically an erroneous observation. There is no evidence from the analysis alone that Match 8 should be removed.

We therefore retained all 46 matches in the primary analysis and investigated the effect of excluding Match 8 through a sensitivity analysis.

## 7. Sensitivity analysis excluding Match 8

### 7.1 Model comparison

After excluding Match 8, the four candidate models were refitted using the remaining 45 matches.

| Model | AIC after excluding Match 8 |
|---|---:|
| M0 | 124.130 |
| M1 | 123.702 |
| M2 | **122.097** |
| M3 | 124.062 |

The additive model, M2, remained the lowest-AIC model.

### 7.2 Changes in estimated effects

The estimated rate ratios changed as follows:

| Explanatory variable | All 46 matches | Excluding Match 8 | 95% CI excluding Match 8 |
|---|---:|---:|---:|
| Opponent rank | 1.056 | 1.034 | 0.993–1.077 |
| Home versus Away | 2.000 | 1.706 | 0.975–2.984 |

The directions of both estimated associations remained positive, but their estimated magnitudes decreased.

Importantly, both confidence intervals after excluding Match 8 include 1.

### 7.3 Likelihood ratio tests after exclusion

The likelihood ratio tests using the remaining 45 matches gave:

| Comparison | p-value |
|---|---:|
| Adding opponent rank | 0.1192 |
| Adding venue | 0.0576 |
| Adding the interaction | 0.8522 |

The evidence for both opponent rank and venue was weaker after excluding Match 8. The interaction remained unsupported.

### 7.4 Interpretation

The sensitivity analysis shows that Match 8 has a material influence on the estimated strength and statistical evidence of the associations.

Although both estimated effects remain positive, the confidence intervals include 1 after its exclusion. This means the evidence for the associations is not robust to removing this single observation.

This does not establish that Match 8 should be excluded. Since there is no evidence that the observation is erroneous, the primary analysis should continue to use all 46 matches.

The sensitivity analysis should nevertheless be acknowledged when discussing the reliability of the findings.

## 8. Check for curvature in opponent rank

A further check investigated whether the relationship between opponent rank and expected goals might be curved rather than linear.

The selected linear model was compared with a quadratic alternative. Opponent rank was centred before its squared term was included:

```r
goals_scored ~ opponent_rank_c + I(opponent_rank_c^2) + home_away
```

The comparison gave:

| Model | AIC |
|---|---:|
| Linear rank model | 133.433 |
| Quadratic rank model | 131.984 |

The quadratic model had a lower AIC, suggesting a somewhat improved fit.

However, the likelihood ratio test gave:

- Change in deviance: **3.449**
- p-value: **0.0633**
- Quadratic coefficient: approximately **0.00553**
- Quadratic coefficient p-value: **0.0595**

The quadratic term did not reach the 5% significance threshold.

The results are suggestive of possible curvature, but the evidence is insufficient to justify adding the extra term to the primary model.

The simpler linear specification is therefore retained for parsimony. This does not prove that the relationship is exactly linear.

## 9. Overall conclusion

Using all 46 matches, the selected additive Poisson regression model indicates that Ashford's expected goals were positively associated with opponent rank and were higher at home than away, after accounting for the other explanatory variable.

The estimated expected goals rate was approximately **5.6% higher for each one-place increase in opponent rank** and approximately **twice as high at home as away**.

The additive model was preferred to the interaction model, as there was insufficient evidence that the relationship between opponent rank and expected goals differed between home and away matches.

The goodness-of-fit and dispersion checks did not indicate a serious problem with the Poisson specification. However, Match 8 was influential, and excluding it weakened the evidence for both explanatory variables.

The main findings should therefore be interpreted with this sensitivity in mind. They represent associations in the observed matches rather than causal effects.

## 10. Limitations and points to remember

The following points should be considered when developing the final report.

1. **Small dataset:** The analysis uses only 46 matches. Estimates and statistical tests may therefore be sensitive to individual observations.

2. **Influential observation:** Match 8 has a substantial effect on the estimated associations. The primary model retains it, but the sensitivity analysis shows that the statistical evidence weakens when it is excluded.

3. **Functional form:** The quadratic comparison was close to, but did not reach, the 5% significance threshold. The linear specification is retained for simplicity, not because exact linearity has been established.

4. **Observational analysis:** The model identifies associations and cannot establish causal effects.

5. **Model assumptions:** The diagnostic checks did not identify strong evidence against the Poisson specification, but they cannot rule out every possible source of model misspecification.

6. **Uncertainty:** The confidence intervals, particularly for the home effect, should be considered when interpreting the estimated effect sizes.

7. **Scope:** The findings relate to Ashford's 46 observed matches in the simulated league. They should not be generalised beyond the available data without further evidence.

## 11. Current output files

The current revised R script saves its outputs in:

`FINAL/Analysis_1_Goals_Scored/Outputs`

The folder contains the following **14 outputs generated by the current script**:

| Output file | Purpose |
|---|---|
| `coefficient_effects.csv` | Estimated coefficients, rate ratios and confidence intervals |
| `exploratory_analysis.png` | Combined exploratory figure showing goals by venue and against opponent rank |
| `goodness_of_fit.txt` | Goodness-of-fit and dispersion results |
| `influential_observations.csv` | Five most influential observations |
| `model_comparisons.txt` | AIC and likelihood ratio tests for the four primary candidate models |
| `model_diagnostics.png` | Four-panel diagnostic figure for the selected model |
| `predicted_goals.csv` | Observed and predicted goals |
| `quadratic_rank_check.txt` | Results of the quadratic opponent-rank check |
| `quasi_poisson_summary.txt` | Supplementary quasi-Poisson model results |
| `selected_model_summary.txt` | Summary of the selected additive Poisson model |
| `sensitivity_coefficients.csv` | Coefficients after excluding Match 8 |
| `sensitivity_confidence_intervals.csv` | Confidence intervals after excluding Match 8 |
| `sensitivity_model_comparisons.txt` | Model comparisons after excluding Match 8 |
| `standard_error_comparison.csv` | Comparison of Poisson and quasi-Poisson standard errors |

### Archived outputs

Seven files from earlier versions of the analysis were moved into:

`FINAL/Analysis_1_Goals_Scored/Outputs/old_outputs_backup`

These are retained as backups rather than being permanently deleted:

- `all_influence_diagnostics.csv`
- `descriptive_statistics.txt`
- `final_model_selection.txt`
- `goals_by_venue.png`
- `goals_vs_opponent_rank.png`
- `residuals_against_opponent_rank.png`
- `sensitivity_analysis.txt`

The separate exploratory plots have been superseded by `exploratory_analysis.png`. The older selection, descriptive-statistics and sensitivity files have also been superseded by the current outputs.

The current revised R script is stored in:

`FINAL/Analysis_1_Goals_Scored/Code/Q1_Goals_Scored`

## 12. Decisions made and remaining work

### Decisions already made

- Use all 46 matches for the primary analysis.
- Use a Poisson GLM with a log link.
- Set Away as the reference category for venue.
- Retain the additive model containing opponent rank and venue.
- Do not include the rank-by-venue interaction.
- Retain the linear opponent-rank term rather than the quadratic alternative.
- Retain Match 8 in the primary analysis, but report its influence and the sensitivity results.
- Use the combined exploratory figure rather than the two separate older plots.
- Retain the current 14 outputs and archive the seven superseded files.

### Remaining work before the final group report

- Review the final report specification and ensure the Q1 contribution meets its requirements.
- Decide which results and figures are most useful for the final report.
- Prepare polished tables and concise interpretations suitable for the report's non-specialist audience.
- Ensure the Q1 findings are consistent with the other group analyses.
- Condense this detailed working document into the relevant material for the final report, taking account of the overall four-page narrative limit.

**This document remains the detailed reference for Question 1. It should not be shortened to the final report format until the group is ready to combine all three analyses.**
