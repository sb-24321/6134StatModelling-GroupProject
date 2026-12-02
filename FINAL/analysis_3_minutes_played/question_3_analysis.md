## Methods

A linear mixed-effects model was used to investigate whether training load is associated
with the number of minutes played in a season after accounting for age, playing position
and team membership. We chose this approach since the players are grouped into teams, 
meaning that their observations may not be independent.

## Model and Diagnostics

To find the model, we first built the saturated model which included all possible interactions.
To select which variables we will be using we used a likelihood ratio test (LRT) at the 5% level.
In the end, we removed all interactions as were left with:

To find the model, we performed all-subset regression to fit all potential models and then
we ranked by AIC. The model below is the model with the lowest AIC:

$$
MinutesPlayed_{ij} = \beta_0 + \beta_1 TrainingLoad_{ij} + \beta_2 Age_{ij} + \beta_3 Position_{ij} + u_j + \epsilon_{ij}
$$

where i represents the individual player, j represents the team, u_j represents the 
team-level random intercept and \epsilon_{ij} represents the residual error.

Using this model, we performed the diagnostics to assess whether the assumptions of the
mixed-effects model were satisfied. These included examining the residuals distribution,
checking for potential heteroscedasiticity, assessing linearlity and evaluation the 
distribution of the random effects. As seen in Figure 1, we find that there is no evidence
of lack of fit.

[ Figure 1 is the model_diagnostics.png ] 

## Results

From the model, we find that training load is positively associated with minutes played over
the season. In particular, we find that every point increase in training load is associated
with 114 more minutes played over the season, given that we hold the other variables constant.

We should note that even though age is included in the model with the best AIC, it is not 
significantly associated with minutes played (p = 0.855), but is retained in the model to
account for any potential influence of age on playing time.

Looking at plying position, we find that this variable has a more substantial association
on minutes played. When compared to defenders, as this is our reference group, we see that
goalkeepers play ~580 more minutes whereas midfielders and forwards play \~320 and \~620 
less minutes respectively.

Finally, if we look at our random element, we have a low intraclass correlation (ICC) 
coefficent of 0.02 which suggests that the differences in teams is explained by a small
proportion of the overall varience.


## Conclusions and Implications

To summarise, we can conclude that that players undertaking a higher training load do tend
to play more minutes. We also see that the amount of minutes played is also influenced 
significantly by playing position.

