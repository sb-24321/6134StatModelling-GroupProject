## Methods

A linear mixed-effects model was fitted to investigate whether training load is associated
with the number of minutes played in a season after accounting for age, playing position
and team membership. We chose this approach since the players are grouped into teams, 
meaning that their observations may not be independent. The data contain 620 players from
24 teams.

## Model and Diagnostics

Age, position and training load were included in all candidate models, as required by the
research question. To find the model, we used all-subsets selection ranked by AICc to 
assess whether interaction terms improved the fit. The model with the lowest AICc was:

$$
MinutesPlayed_{ij} = \beta_0 + \beta_1 TrainingLoad_{ij} + \beta_2 Age_{ij} + \beta_3 GK_{ij} + \beta_4 MID_{ij} + \beta_5 FWD_{ij} + u_j + \epsilon_{ij}
$$

where i is the player, j is the team, GK, MID and FWD are indicator variables for 
position (defenders are the reference group), $u_j \sim N(0, \sigma_u^2)$ is the 
team-level random intercept and $\epsilon_{ij} \sim N(0, \sigma^2)$ is the residual error,
with $u_j$ and $\epsilon_{ij}$ independent.

Using this model, we performed diagnostics to assess whether the assumptions of the
mixed-effects model were satisfied. These included examining the distribution of the
residuals, checking for potential heteroscedasticity, assessing linearity and evaluating
the distribution of the random effects. As seen in Figure 1, the assumptions appear 
reasonably satisfied, although the residual variance slightly decreases at high fitted 
values, likely due to the cap on minutes played from the season length.

[ Figure 1 is the model_diagnostics.png ] 

## Results

From the model, we find that training load is positively associated with minutes played over
the season. In particular, we find that every point increase 
in training load is associated with 141 more minutes played (95% CI: 93 to 189; p < 0.001) 
over the season, given that we hold the other variables constant.

We should note that age is not significantly associated with minutes played (p = 0.855), but
is retained in the model. This is because the research question requires adjusting for age.

Playing position also has a strong overall association with minutes played (likelihood-ratio
test: χ² = 175.7, df = 3, p < 0.001). When compared to defenders, as this is our reference 
group, we see that goalkeepers play approximately 580 more minutes (95% CI: 409 to 751) 
whereas midfielders and forwards play approximately 322 (95% CI: 206 to 437) and 621 
(95% CI: 491 to 750) fewer minutes respectively.

Finally, the between-team standard deviation (85 minutes) is small compared to the residual
standard deviation (599 minutes). The adjusted intraclass correlation coefficient (ICC) of
0.02 indicates that only around 2% of the residual variance in minutes played is attributable
to differences between teams.


## Conclusions and Implications

To summarise, we can conclude that a higher training load is associated with playing more 
minutes, after accounting for age, position and team. We can see that the amount of 
minutes played is also significantly associated with playing position. However, as the data
are observational, these results do not necessarily imply causation. 


