library('tidyverse') 

# Load the matches dataset ===============================================================

matches <- read.csv('./data/ashford_matches.csv')

# Plot different quantities ==============================================================
# Colour the home and away data differently to see the difference.

plot <- ggplot2::ggplot(data=matches) +
  ggplot2::geom_point(mapping = aes(x=opponent_rank, y=goals_scored, color=home_away)) +
  ggplot2::facet_wrap(~ home_away, nrow=2)
ggplot2::ggsave(plot=plot, filename='rank_against_scored.png', path='./outputs/week_2/plots/matches')

plot <- ggplot2::ggplot(data=matches) +
  ggplot2::geom_point(mapping = aes(x=opponent_rank, y=goals_conceded, color=home_away)) +
  ggplot2::facet_wrap(~ home_away, nrow=2)
ggplot2::ggsave(plot=plot, filename='rank_against_conceded.png', path='./outputs/week_2/plots/matches')

# See how position number
plot <- ggplot2::ggplot(data = matches) +
  ggplot2::geom_bar(mapping = aes(goals_conceded, fill=home_away))+
  ggplot2::labs(x = "Goals Conceded", y = "Count")
ggplot2::ggsave(plot, filename = 'bar_conceded.png', path = './outputs/week_2/plots/matches')

# See how position number
plot <- ggplot2::ggplot(data = matches) +
  ggplot2::geom_bar(mapping = aes(goals_scored, fill=home_away)) +
  ggplot2::labs(x = "Goals Scored", y = "Count")
ggplot2::ggsave(plot, filename = 'bar_scored.png', path = './outputs/week_2/plots/matches')

