library('tidyverse')

players <- read.csv('./data/league_players.csv')

path <- "./outputs/week_2/plots/players"

# Plot various quantities against each other =============================================

# Get a sense of the average league playtime.
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_histogram(mapping = aes(minutes_played), binwidth = 100)
ggplot2::ggsave(plot, 
                filename = 'league_minutes_played.png', 
                path = path)

# See how teams utilise their players.
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_histogram(mapping = aes(minutes_played), binwidth = 450) +
  ggplot2::facet_wrap(~ team, nrow=6)
ggplot2::ggsave(plot, 
                filename = 'team_minutes_played.png', 
                path = path)

# See how each team utilise their players.
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_histogram(mapping = aes(minutes_played), binwidth = 450) +
  ggplot2::facet_wrap(~ team, nrow=6)
ggplot2::ggsave(plot, 
                filename = 'team_minutes_played.png', 
                path = path)

# See how teams utilise their players.
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_jitter(mapping = aes(y = minutes_played, x = training_load, colour=team))
ggplot2::ggsave(plot, 
                filename = 'load_against_minutes_gb_team.png', 
                path = path)

# See how teams exert their players.
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_jitter(mapping = aes(y = minutes_played, x = training_load, colour=position))
ggplot2::ggsave(plot, 
                filename = 'load_against_minutes_gb_position.png', 
                path = path)

# See how position number
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_bar(mapping = aes(position,fill=team))
ggplot2::ggsave(plot, 
                filename = 'bar_position.png', 
                path = path)

# See how teams workload number
plot <- ggplot2::ggplot(data = players) +
  ggplot2::geom_bar(mapping = aes(training_load, fill=team))
ggplot2::ggsave(plot, 
                filename = 'training_load.png', 
                path = path)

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
  "outputs/week_2/plots/players/minutes_played_analysis.png",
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

