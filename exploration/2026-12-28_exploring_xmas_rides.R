library(DBI)
library(tidyverse)
library(leaflet)

source(here::here("db", "db.R"))
source(here::here("dashboard_functions.R"))

con <- connect_db()

xmas_activities_sql <- dbGetQuery(
  conn = con,
  "SELECT *
    FROM cycling_platform_silver.activities a 
    WHERE MONTH(a.start_date_local) = 12 
    AND DAY(a.start_date_local) = 25"
)

xmas_streams_sql <- dbGetQuery(
  conn = con,
  str_glue(
    "SELECT *
    FROM cycling_platform_silver.activity_streams s
    WHERE s.activity_id IN ({str_flatten_comma(xmas_activities_sql$activity_id)})"
  )
)


draw_map(xmas_streams_sql)
