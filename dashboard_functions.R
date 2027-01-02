# Define values -----------------------------------------------------------

# Peaks units / conversions
peaks_units <- tibble::tribble(
  ~metric_name      , ~display_name , ~multiplier , ~units  ,
  "cadence_rpm"     , "cadence"     , 1           , "rpm"   ,
  "watts"           , "power"       , 1           , "W"     ,
  "heartrate_bpm"   , "heart rate"  , 1           , "bpm"   ,
  "velocity_smooth" , "speed"       , 2.23694     , "mph"   ,
  "distance"        , "distance"    , 0.000621371 , "miles"
)

# Functions

# Canonical Navigation Instrument colours used inside Plotly's serialized
# layout, where CSS custom properties are not available.
PLOTLY_CANVAS_DARK <- "#1C303B"
PLOTLY_MIDNIGHT <- "#172630"
PLOTLY_IVORY_INK <- "#F1EFE7"
PLOTLY_MUTED_INK <- "#B5C6CC"
PLOTLY_GRID_LINE <- "#435965"
PLOTLY_AXIS_LINE <- "#8BA9B7"
PLOTLY_COPPER <- "#D18B58"
PLOTLY_SURVEY_BLUE <- "#8BA9B7"
HISTORICAL_ROUTE_WEIGHT <- 2.5
HISTORICAL_ROUTE_OPACITY <- 0.62
HISTORICAL_ROUTE_COLOR <- "#B1C2CB"

apply_navigation_instrument_plotly <- function(plot) {
  layout_axis_names <- unique(c(
    names(plot$x$layout),
    unlist(
      lapply(plot$x$layoutAttrs, names),
      use.names = FALSE
    )
  ))
  axis_names <- unique(c(
    "xaxis",
    "yaxis",
    grep("^[xy]axis[0-9]+$", layout_axis_names, value = TRUE)
  ))
  axis_style <- list(
    gridcolor = PLOTLY_GRID_LINE,
    gridwidth = 1,
    linecolor = PLOTLY_AXIS_LINE,
    tickcolor = PLOTLY_AXIS_LINE,
    tickfont = list(color = PLOTLY_MUTED_INK),
    zerolinecolor = PLOTLY_AXIS_LINE
  )
  axis_layout <- stats::setNames(
    rep(list(axis_style), length(axis_names)),
    axis_names
  )
  shared_layout <- c(
    list(
      plot_bgcolor = PLOTLY_CANVAS_DARK,
      paper_bgcolor = PLOTLY_CANVAS_DARK,
      font = list(
        family = "Avenir Next, Avenir, Segoe UI, sans-serif",
        color = PLOTLY_IVORY_INK
      ),
      legend = list(
        bgcolor = "rgba(23, 38, 48, 0.94)",
        bordercolor = PLOTLY_GRID_LINE,
        font = list(
          family = "Avenir Next, Avenir, Segoe UI, sans-serif",
          color = PLOTLY_IVORY_INK
        )
      ),
      hoverlabel = list(
        bgcolor = PLOTLY_MIDNIGHT,
        bordercolor = PLOTLY_SURVEY_BLUE,
        font = list(
          family = "Avenir Next, Avenir, Segoe UI, sans-serif",
          color = PLOTLY_IVORY_INK
        )
      )
    ),
    axis_layout
  )

  do.call(plotly::layout, c(list(p = plot), shared_layout))
}

apply_responsive_summary_plotly <- function(plot, angle_duration_ticks = FALSE) {
  angle_ticks <- if (isTRUE(angle_duration_ticks)) "true" else "false"

  htmlwidgets::onRender(
    plot,
    sprintf(
      "
      function(el, x) {
        var angleDurationTicks = %s;
        var durationAxis = angleDurationTicks ? {
          tickmode: el.layout.xaxis.tickmode,
          tickvals: (el.layout.xaxis.tickvals || []).slice(),
          ticktext: (el.layout.xaxis.ticktext || []).slice()
        } : null;
        var compactTickIndices = [0, 2, 5, 7, 9];

        function applyResponsiveSummaryLayout() {
          var width = el.getBoundingClientRect().width;
          if (!width) return;

          var compact = width <= 767;
          if (el.__ptgCompactSummaryLayout === compact) return;
          el.__ptgCompactSummaryLayout = compact;

          var update = {};

          if (angleDurationTicks) {
            update['xaxis.tickangle'] = compact ? -45 : 0;
            update['margin.b'] = compact ? 92 : 80;
            update['xaxis.tickmode'] = durationAxis.tickmode;
            update['xaxis.tickvals'] = compact ?
              compactTickIndices.map(function(index) {
                return durationAxis.tickvals[index];
              }) : durationAxis.tickvals;
            update['xaxis.ticktext'] = compact ?
              compactTickIndices.map(function(index) {
                return durationAxis.ticktext[index];
              }) : durationAxis.ticktext;
          }

          Plotly.relayout(el, update);
        }

        window.requestAnimationFrame(applyResponsiveSummaryLayout);
        if (window.ResizeObserver) {
          new ResizeObserver(applyResponsiveSummaryLayout).observe(el);
        } else {
          window.addEventListener('resize', applyResponsiveSummaryLayout);
        }
      }
      ",
      angle_ticks
    )
  )
}

carto_basemap_api_key <- function() {
  api_key <- Sys.getenv("CARTO_BASEMAP_API_KEY", unset = "")

  if (!nzchar(api_key)) {
    stop(
      paste(
        "CARTO raster basemaps require CARTO_BASEMAP_API_KEY.",
        "Configure it in the runtime environment before rendering the dashboard."
      ),
      call. = FALSE
    )
  }

  api_key
}

carto_basemap_tile_url <- function(style) {
  supported_styles <- c(
    positron = "light_all",
    dark_matter = "rastertiles/dark_all",
    voyager_labels_under = "rastertiles/voyager_labels_under"
  )

  if (!style %in% names(supported_styles)) {
    stop("Unsupported CARTO basemap style: ", style, call. = FALSE)
  }

  paste0(
    "https://{s}.basemaps.cartocdn.com/",
    unname(supported_styles[[style]]),
    "/{z}/{x}/{y}.png?key=",
    utils::URLencode(carto_basemap_api_key(), reserved = TRUE)
  )
}

# Shared by the published dashboard's dark maps only.
add_dashboard_dark_basemap <- function(map) {
  maptiler_key <- trimws(Sys.getenv("CYCLING_ANALYTICS_MAPTILER_KEY"))
  tiles <- if (nzchar(maptiler_key)) {
    list(
      url = paste0(
        "https://api.maptiler.com/maps/streets-v4-dark/256/{z}/{x}/{y}.png?key=",
        utils::URLencode(maptiler_key, reserved = TRUE)
      ),
      attribution = paste(
        '<a href="https://www.maptiler.com/" class="analytics-maptiler-logo" aria-label="MapTiler"></a>',
        '&copy; <a href="https://www.maptiler.com/copyright/">MapTiler</a>',
        '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a>'
      )
    )
  } else {
    list(
      url = carto_basemap_tile_url("dark_matter"),
      attribution = paste(
        '&copy; <a href="https://openstreetmap.org">OpenStreetMap</a> contributors',
        '&copy; <a href="https://cartodb.com/attributions">CartoDB</a>'
      )
    )
  }
  map <- leaflet::addTiles(map, tiles$url, attribution = tiles$attribution)
  if (!nzchar(maptiler_key)) return(map)

  # Leaflet can rebuild attribution markup as layers change. Observe only
  # the controls, not the tile pane, and never serialize an image tag.
  htmlwidgets::onRender(map, "
    function(el) {
      var controls = el.querySelector('.leaflet-control-container');
      if (el.analyticsMapTilerObserver) el.analyticsMapTilerObserver.disconnect();
      if (!controls) return;
      function addLogo() {
        var link = controls.querySelector('.leaflet-control-attribution .analytics-maptiler-logo');
        if (!link || link.querySelector('img')) return;
        var logo = el.ownerDocument.createElement('img');
        logo.src = 'https://api.maptiler.com/resources/logo.svg';
        logo.alt = 'MapTiler';
        logo.width = 62;
        link.appendChild(logo);
      }
      addLogo();
      el.analyticsMapTilerObserver = new MutationObserver(addLogo);
      el.analyticsMapTilerObserver.observe(controls, {childList: true, subtree: true});
    }
  ")
}

# Activity-grain input for summaries and statistics. Stream availability must
# not determine whether an activity contributes to activity-level analytics.
get_activities <- function(
  con,
  earliest_date = as.Date(sprintf("%d-01-01", year(Sys.Date()) - 1))
) {
  DBI::dbGetQuery(
    conn = con,
    "SELECT
      activity_id,
      sport_type,
      start_datetime_local,
      start_date_local,
      distance_metres,
      moving_time_seconds,
      elevation_gain_metres,
      energy_kilojoules
    FROM cycling_platform_silver.activities
    WHERE sport_type IN ('Ride', 'VirtualRide')
      AND start_date_local >= ?
    ORDER BY activity_id",
    params = list(format(as.Date(earliest_date), "%Y-%m-%d"))
  )
}

# Stream-grain input for GPS and other sample-dependent presentation.
get_activity_streams <- function(
  con,
  earliest_date = as.Date(sprintf("%d-01-01", year(Sys.Date()) - 1))
) {
  DBI::dbGetQuery(
    conn = con,
    "SELECT
      a.activity_id,
      a.sport_type,
      a.start_date_local,
      s.latitude,
      s.longitude,
      s.sample_index AS stream_order
    FROM cycling_platform_silver.activities a
    INNER JOIN cycling_platform_silver.activity_streams s
      ON a.activity_id = s.activity_id
    WHERE a.sport_type IN ('Ride', 'VirtualRide')
      AND a.start_date_local >= ?
    ORDER BY a.activity_id, s.sample_index",
    params = list(format(as.Date(earliest_date), "%Y-%m-%d"))
  )
}

# Assemble YTD stats
build_ytd_stats <- function(activities, reference_date = Sys.Date()) {
  activities |>
    select(
      activity_id,
      start_date_local,
      distance_metres,
      moving_time_seconds,
      elevation_gain_metres,
      energy_kilojoules,
    ) |>
    distinct() |>
    mutate(
      yr = year(start_date_local),
      yr_day = yday(start_date_local),
      distance_mi = distance_metres * 0.000621371,
      elevation_gain_m = elevation_gain_metres,
      is_ton = distance_mi >= 100,
      moving_time_hr = moving_time_seconds / 3600
    ) |>
    group_by(yr) |>
    arrange(start_date_local) |>
    mutate(
      ytd_distance_mi = cumsum(distance_mi),
      ytd_elevation_m = cumsum(replace_na(elevation_gain_m, 0)),
      ytd_tons = cumsum(is_ton),
      ytd_time_hr = cumsum(moving_time_hr),
      ytd_energy_kcal = cumsum(replace_na(energy_kilojoules, 0)),
      ytd_longest_ride = max(
        c(0, distance_mi[yr_day <= yday(reference_date)]),
        na.rm = T
      ),
      yr_longest_ride = max(c(0, distance_mi), na.rm = T)
    ) |>
    select(
      activity_id,
      distance_mi,
      start_date_local,
      is_ton,
      matches("^yr|^ytd")
    ) |>
    mutate(start_date_local = as.Date(start_date_local)) |>
    group_by(start_date_local, yr, yr_day) |>
    summarise(
      ytd_distance_mi = max(ytd_distance_mi),
      ytd_predicted_distance_mi = (ytd_distance_mi / yday(reference_date)) * 365,
      ytd_elevation_m = max(ytd_elevation_m),
      ytd_tons = max(ytd_tons),
      is_ton_day = any(is_ton),
      ytd_time_hr = max(ytd_time_hr),
      ytd_energy_kcal = max(ytd_energy_kcal),
      ytd_longest_ride = max(c(0, ytd_longest_ride), na.rm = T),
      yr_longest_ride = max(c(0, yr_longest_ride), na.rm = T),
      is_activity_day = TRUE,
      activity_id = activity_id[distance_mi == max(distance_mi)],
      .groups = "drop"
    ) |>
    group_by(yr) |>
    mutate(
      yr_distance_mi = max(ytd_distance_mi),
      yr_elevation_m = max(ytd_elevation_m),
      yr_tons = max(ytd_tons),
      yr_time_hr = max(ytd_time_hr),
      yr_energy_kcal = max(ytd_energy_kcal)
    ) |>
    right_join(tibble(
      start_date_local = seq.Date(
        floor_date(floor_date(reference_date, "month") - years(1), "year"),
        ceiling_date(reference_date, "year") - days(1),
        "days"
      )
    ), by = join_by(start_date_local)) |>
    mutate(
      yr = year(start_date_local),
      yr_day = yday(start_date_local),
      is_activity_day = if_else(is.na(is_activity_day), F, is_activity_day),
      is_ton_day = if_else(is.na(is_ton_day), F, is_ton_day)
    ) |>
    arrange(yr, yr_day) |>
    filter(!(yr == year(reference_date) & yr_day > yday(reference_date))) |>
    fill(-activity_id, .direction = "down") |>
    mutate(
      across(where(is.numeric), ~ replace_na(.x, 0)),
      across(where(is.logical), ~ replace_na(.x, FALSE))
    ) |> # in case no riding on first day of year.
    mutate(
      ytd_val = yr_day == yday(reference_date),
      yr_lbl = if_else(yr == year(reference_date), "ytd", "pytd")
    ) |>
    ungroup()
}

POSITION_GEOCODE_FIELDS <- c(
  "borough", "city_district", "municipality", "town", "city", "county",
  "state_district", "state", "village", "suburb", "neighbourhood", "hamlet"
)

.position_geocode_cache <- new.env(parent = emptyenv())

position_geocode_cache_key <- function(latitude, longitude) {
  sprintf("%.6f,%.6f", latitude, longitude)
}

is_optional_geocoding_failure <- function(error) {
  if (inherits(error, c("curl_error", "httr2_failure", "http_error"))) {
    return(TRUE)
  }

  grepl(
    paste(
      c(
        "Couldn't connect to server",
        "Could not resolve host",
        "Failed to connect",
        "Timeout was reached",
        "timed out",
        "HTTP [45][0-9][0-9]",
        "server returned nothing",
        "SSL connect"
      ),
      collapse = "|"
    ),
    conditionMessage(error),
    ignore.case = TRUE
  )
}

default_position_reverse_geocoder <- function(positions) {
  tidygeocoder::reverse_geocode(
    positions,
    long = longitude,
    lat = latitude,
    full_results = TRUE
  )
}

default_position_geocode_warning <- function(message, ...) {
  timestamp <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  cat(
    sprintf("[%s] Warning=Optional reverse geocoding %s\n", timestamp, message),
    file = stderr()
  )
  invisible(NULL)
}

normalise_position_geocode_result <- function(result) {
  for (field in POSITION_GEOCODE_FIELDS) {
    if (!field %in% names(result)) {
      result[[field]] <- NA_character_
    }
  }

  result |>
    mutate(
      geocode_status = if_else(
        if_any(
          all_of(POSITION_GEOCODE_FIELDS),
          ~ !is.na(.x) & nzchar(as.character(.x))
        ),
        "resolved",
        "unresolved"
      )
    ) |>
    select(all_of(POSITION_GEOCODE_FIELDS), geocode_status)
}

geocode_position_extremities <- function(
  positions,
  geocoder = getOption(
    "cycling_analytics_position_geocoder",
    default_position_reverse_geocoder
  ),
  cache = .position_geocode_cache,
  warn = default_position_geocode_warning
) {
  if (nrow(positions) == 0L) {
    return(positions)
  }

  positions <- positions |>
    mutate(
      .geocode_row = row_number(),
      .geocode_key = position_geocode_cache_key(.data$latitude, .data$longitude)
    )

  unique_locations <- positions |>
    distinct(.data$.geocode_key, .data$latitude, .data$longitude)
  uncached <- unique_locations |>
    filter(!vapply(.data$.geocode_key, exists, logical(1), envir = cache, inherits = FALSE))

  if (nrow(uncached) > 0L) {
    geocoded <- tryCatch(
      geocoder(uncached),
      error = function(error) {
        if (!is_optional_geocoding_failure(error)) {
          stop(error)
        }

        lookup_ids <- paste(uncached$.geocode_key, collapse = "; ")
        warn(
          sprintf(
            paste0(
              "Optional Nominatim reverse geocoding failed for %s: %s. ",
              "Coordinates were preserved; unknown location labels will be used."
            ),
            lookup_ids,
            conditionMessage(error)
          ),
          call. = FALSE
        )
        failed_result <- c(
          stats::setNames(
            as.list(rep(NA_character_, length(POSITION_GEOCODE_FIELDS))),
            POSITION_GEOCODE_FIELDS
          ),
          list(geocode_status = "failed")
        )
        for (key in uncached$.geocode_key) {
          assign(key, failed_result, envir = cache)
        }
        NULL
      }
    )

    if (!is.null(geocoded)) {
      if (nrow(geocoded) != nrow(uncached)) {
        stop(
          "Reverse geocoder returned an unexpected number of rows.",
          call. = FALSE
        )
      }

      normalised <- normalise_position_geocode_result(geocoded)
      for (index in seq_len(nrow(uncached))) {
        assign(
          uncached$.geocode_key[[index]],
          as.list(normalised[index, , drop = FALSE]),
          envir = cache
        )
      }
    }
  }

  enrichment <- lapply(positions$.geocode_key, function(key) {
    if (exists(key, envir = cache, inherits = FALSE)) {
      get(key, envir = cache, inherits = FALSE)
    } else {
      c(
        stats::setNames(as.list(rep(NA_character_, length(POSITION_GEOCODE_FIELDS))), POSITION_GEOCODE_FIELDS),
        list(geocode_status = "failed")
      )
    }
  }) |>
    bind_rows()

  bind_cols(
    positions |> select(-all_of(c(".geocode_row", ".geocode_key"))),
    enrichment
  )
}

get_position_extremities <- function(
  ytd_streams,
  geocoder = getOption(
    "cycling_analytics_position_geocoder",
    default_position_reverse_geocoder
  ),
  cache = .position_geocode_cache,
  warn = default_position_geocode_warning
) {
  ytd_streams <- ytd_streams |> filter(sport_type == "Ride")

  # Manage the edge case early in the year when no outside rides logged yet
  if (nrow(ytd_streams) > 0) {
    position_extremities <- ytd_streams |>
      mutate(
        extremity = case_when(
          latitude == max(latitude, na.rm = T) ~ "N",
          latitude == min(latitude, na.rm = T) ~ "S",
          longitude == max(longitude, na.rm = T) ~ "E",
          longitude == min(longitude, na.rm = T) ~ "W"
        )
      ) |>
      filter(!is.na(extremity)) |>
      geocode_position_extremities(
        geocoder = geocoder,
        cache = cache,
        warn = warn
      )
  } else {
    position_extremities <- tibble(extremity = c("N", "S", "E", "W")) |>
      mutate(
        latitude = NA,
        longitude = NA,
        hamlet = NA_character_,
        village = "No outside rides YTD",
        town = NA_character_,
        suburb = "No outside rides YTD",
        neighbourhood = NA_character_,
        city = NA_character_,
        geocode_status = "not_applicable"
      )
  }
  return(position_extremities)
}


get_ytd_values <- function(metric_to_display, ytd_stats) {
  ytd_stats |>
    filter(ytd_val) |>
    select(yr_lbl, matches("^ytd"), matches(metric_to_display), -ytd_val) |>
    pivot_longer(-yr_lbl, names_to = "metric") |>
    filter(str_detect(metric, metric_to_display)) |>
    mutate(
      value = round(value, 1),
      yr_lbl = if_else(
        str_detect(metric, "^yr_"),
        str_replace(yr_lbl, "td", "r"),
        yr_lbl
      )
    ) |>
    select(-metric) |>
    deframe()
}

get_ytd_valuebox <- function(
  metric_to_display,
  ytd_stats
) {
  vals <- get_ytd_values(
    metric_to_display,
    ytd_stats
  )

  icon_str <- case_when(
    vals["ytd"] > vals["pytd"] ~ "fa-arrow-up",
    vals["ytd"] < vals["pytd"] ~ "fa-arrow-down",
    vals["ytd"] == vals["pytd"] ~ "fa-arrows-left-right"
  )

  valueBox(
    vals["ytd"],
    icon = icon_str
  )
}

format_compact_axis_label <- function(values) {
  as.character(case_when(
    is.na(values) ~ NA_character_,
    abs(values) >= 1e6 ~ str_glue("{round(values / 1e6, 1)}M"),
    abs(values) >= 1e3 ~ str_glue("{round(values / 1e3, 0)}k"),
    TRUE ~ as.character(round(values, 0))
  ))
}

get_ytd_metric_display <- function(metric_to_plot) {
  tibble::tribble(
    ~metric            , ~label      , ~unit ,
    "ytd_distance_mi"  , "Miles"     , "mi"  ,
    "ytd_elevation_m"  , "Elevation" , "m"   ,
    "ytd_tons"         , "Tons"      , ""
  ) |>
    filter(.data$metric == metric_to_plot) |>
    slice_head(n = 1)
}

build_activity_summary <- function(activities) {
  activities |>
    select(
      activity_id,
      sport_type,
      start_datetime_local,
      start_date_local,
      distance_metres,
      moving_time_seconds,
      elevation_gain_metres,
      energy_kilojoules
    ) |>
    distinct() |>
    mutate(
      start_date_local = as.Date(start_date_local),
      distance_mi = distance_metres * 0.000621371,
      moving_time_hr = moving_time_seconds / 3600,
      elevation_gain_m = elevation_gain_metres
    )
}

select_latest_ride <- function(activities) {
  required <- c("activity_id", "sport_type", "start_datetime_local")
  if (!all(required %in% names(activities))) {
    stop(
      "Latest ride selection requires: ",
      paste(required, collapse = ", "),
      call. = FALSE
    )
  }

  activities |>
    filter(.data$sport_type == "Ride", !is.na(.data$start_datetime_local)) |>
    arrange(desc(.data$start_datetime_local), desc(.data$activity_id)) |>
    slice_head(n = 1)
}

# Operational freshness selector: newest cycling activity, with no analytical
# significance threshold. Keep separate from the Latest Ride page policy.
select_latest_cycling_activity <- function(activities) {
  required <- c("activity_id", "sport_type", "start_datetime_local")
  if (!all(required %in% names(activities))) {
    stop(
      "Latest cycling activity selection requires: ",
      paste(required, collapse = ", "),
      call. = FALSE
    )
  }

  activities |>
    filter(
      .data$sport_type %in% c("Ride", "VirtualRide"),
      !is.na(.data$start_datetime_local)
    ) |>
    arrange(desc(.data$start_datetime_local), desc(.data$activity_id)) |>
    slice_head(n = 1)
}

get_annual_distance_goal_mi <- function(ytd_stats = NULL) {
  goal_env <- Sys.getenv("ANNUAL_DISTANCE_GOAL_MI", "")
  annual_goal_mi <- if (nzchar(goal_env)) {
    suppressWarnings(as.numeric(goal_env))
  } else {
    NA_real_
  }

  if (!is.na(annual_goal_mi) && annual_goal_mi > 0) {
    return(annual_goal_mi)
  }

  if (!is.null(ytd_stats)) {
    last_year_total_mi <- ytd_stats |>
      filter(yr_lbl == "pytd", ytd_val) |>
      summarise(distance_mi = max(yr_distance_mi, na.rm = TRUE)) |>
      pull(distance_mi)

    if (!is.na(last_year_total_mi) && last_year_total_mi > 0) {
      return(last_year_total_mi)
    }
  }

  NA_real_
}

get_annual_distance_goal_label <- function(ytd_stats) {
  annual_goal_mi <- get_annual_distance_goal_mi(ytd_stats)

  if (is.na(annual_goal_mi)) {
    return("no target")
  }

  str_glue("{round(annual_goal_mi, 0)} mi target")
}

get_latest_ride_valuebox <- function(activity_summary) {
  latest_ride <- select_latest_ride(activity_summary)

  if (nrow(latest_ride) == 0) {
    return(valueBox("No rides", icon = "fa-road"))
  }

  valueBox(
    str_glue("{round(latest_ride$distance_mi, 1)} mi"),
    icon = "fa-road",
    href = str_glue(
      "https://www.strava.com/activities/{latest_ride$activity_id}"
    )
  )
}

get_goal_progress_valuebox <- function(ytd_stats) {
  annual_goal_mi <- get_annual_distance_goal_mi(ytd_stats)

  if (is.na(annual_goal_mi)) {
    return(valueBox("No goal", icon = "fa-bullseye"))
  }

  ytd_distance_mi <- get_ytd_values("distance_mi", ytd_stats)[["ytd"]]
  goal_progress <- ytd_distance_mi / annual_goal_mi

  valueBox(
    str_glue("{round(goal_progress * 100, 1)}%"),
    icon = "fa-bullseye"
  )
}

get_goal_pace_valuebox <- function(ytd_stats) {
  annual_goal_mi <- get_annual_distance_goal_mi(ytd_stats)

  if (is.na(annual_goal_mi)) {
    return(valueBox(
      "No goal",
      icon = "fa-arrows-left-right"
    ))
  }

  ytd_distance_mi <- get_ytd_values("distance_mi", ytd_stats)[["ytd"]]
  expected_distance_mi <- annual_goal_mi * (yday(Sys.Date()) / 365)
  pace_delta_mi <- ytd_distance_mi - expected_distance_mi

  icon_str <- case_when(
    pace_delta_mi > 0 ~ "fa-arrow-up",
    pace_delta_mi < 0 ~ "fa-arrow-down",
    TRUE ~ "fa-arrows-left-right"
  )

  valueBox(
    str_glue(
      "{round(abs(pace_delta_mi), 0)} mi {if_else(pace_delta_mi >= 0, 'ahead', 'behind')}"
    ),
    icon = icon_str
  )
}

get_ride_mix_valuebox <- function(activity_summary) {
  split_tbl <- activity_summary |>
    filter(year(start_date_local) == year(Sys.Date())) |>
    mutate(
      ride_type = if_else(sport_type == "VirtualRide", "indoor", "outdoor")
    ) |>
    group_by(ride_type) |>
    summarise(distance_mi = sum(distance_mi), .groups = "drop")

  if (nrow(split_tbl) == 0 || sum(split_tbl$distance_mi) == 0) {
    return(valueBox("No rides", icon = "fa-bicycle"))
  }

  outdoor_mi <- split_tbl |>
    filter(ride_type == "outdoor") |>
    pull(distance_mi) |>
    sum()

  indoor_mi <- split_tbl |>
    filter(ride_type == "indoor") |>
    pull(distance_mi) |>
    sum()

  valueBox(
    str_glue("{round(outdoor_mi, 0)} / {round(indoor_mi, 0)} mi"),
    icon = "fa-bicycle"
  )
}

format_effort_duration <- function(duration_seconds) {
  case_when(
    duration_seconds %% 60 == 0 ~ str_glue("{duration_seconds / 60} min"),
    TRUE ~ str_glue("{duration_seconds} sec")
  )
}

rolling_mean_trailing <- function(values, window = 10) {
  observed_values <- if_else(is.na(values), 0, values)
  observed_counts <- if_else(is.na(values), 0L, 1L)
  rolling_sums <- cumsum(observed_values)
  rolling_counts <- cumsum(observed_counts)
  lagged_sums <- lag(rolling_sums, window, default = 0)
  lagged_counts <- lag(rolling_counts, window, default = 0)
  window_sums <- rolling_sums - lagged_sums
  window_counts <- rolling_counts - lagged_counts

  if_else(window_counts > 0, window_sums / window_counts, NA_real_)
}

get_ytd_best_power_efforts <- function(
  con,
  durations_seconds = c(600, 1200, 1800, 3600),
  reference_date = Sys.Date()
) {
  durations_seconds <- as.integer(durations_seconds)
  durations_sql <- str_flatten_comma(durations_seconds)
  year_start <- floor_date(as.Date(reference_date), unit = "year")
  next_year_start <- year_start %m+% years(1)

  efforts <- DBI::dbGetQuery(
    conn = con,
    str_glue(
      "SELECT
        abe.activity_id,
        a.start_date_local,
        a.sport_type,
        abe.duration_seconds,
        abe.metric_name,
        abe.peak_value,
        abe.start_sample_index,
        abe.end_sample_index,
        abe.start_latitude,
        abe.start_longitude,
        abe.end_latitude,
        abe.end_longitude
      FROM cycling_platform_gold.activity_best_efforts abe
      INNER JOIN cycling_platform_silver.activities a
        ON abe.activity_id = a.activity_id
      WHERE abe.metric_name = 'watts'
        AND abe.is_record_eligible = 1
        AND abe.duration_seconds IN ({durations_sql})
        AND a.start_date_local >= ?
        AND a.start_date_local < ?"
    ),
    params = list(as.character(year_start), as.character(next_year_start))
  )

  efforts |>
    group_by(metric_name, duration_seconds) |>
    slice_max(peak_value, n = 1, with_ties = FALSE) |>
    ungroup() |>
    mutate(
      duration_label = format_effort_duration(duration_seconds),
      metric_label = "Power",
      peak_label = str_glue("{round(peak_value, 0)} W"),
      activity_url = str_glue("https://www.strava.com/activities/{activity_id}")
    ) |>
    arrange(duration_seconds)
}

get_best_effort_streams <- function(con, best_efforts) {
  if (nrow(best_efforts) == 0) {
    return(tibble())
  }

  activity_ids <- best_efforts |>
    pull(activity_id) |>
    unique()

  if (length(activity_ids) == 0) {
    return(tibble())
  }

  activity_ids_sql <- activity_ids |>
    as.numeric() |>
    format(scientific = FALSE, trim = TRUE) |>
    str_flatten_comma()

  streams <- DBI::dbGetQuery(
    conn = con,
    str_glue(
      "SELECT
        activity_id,
        sample_index AS stream_order,
        distance_metres,
        latitude,
        longitude,
        altitude_metres,
        watts
      FROM cycling_platform_silver.activity_streams
      WHERE activity_id IN ({activity_ids_sql})
      ORDER BY activity_id, sample_index"
    )
  )

  best_efforts |>
    inner_join(streams, by = "activity_id", relationship = "many-to-many") |>
    filter(
      stream_order >= start_sample_index,
      stream_order <= end_sample_index
    )
}

prepare_best_effort_stream <- function(
  best_effort_streams,
  best_efforts,
  duration_seconds
) {
  target_duration <- duration_seconds

  effort <- best_efforts |>
    filter(.data$duration_seconds == target_duration) |>
    slice_head(n = 1)

  if (nrow(effort) == 0 || nrow(best_effort_streams) == 0) {
    return(tibble())
  }

  effort_streams <- best_effort_streams |>
    filter(.data$duration_seconds == target_duration) |>
    arrange(stream_order)

  if (nrow(effort_streams) == 0) {
    return(tibble())
  }

  distance_start <- if (all(is.na(effort_streams$distance_metres))) {
    NA_real_
  } else {
    min(effort_streams$distance_metres, na.rm = TRUE)
  }

  effort_streams |>
    mutate(
      effort_distance_mi = (distance_metres - distance_start) *
        0.000621371,
      power_smooth = rolling_mean_trailing(watts, window = 10)
    )
}

get_gradient_fill_colour <- function(gradient_percent) {
  case_when(
    is.na(gradient_percent) ~ "rgba(148, 163, 184, 0.35)",
    gradient_percent < 0 ~ "rgba(96, 165, 250, 0.35)",
    gradient_percent < 3 ~ "rgba(34, 197, 94, 0.32)",
    gradient_percent < 6 ~ "rgba(250, 204, 21, 0.38)",
    gradient_percent < 9 ~ "rgba(249, 115, 22, 0.40)",
    TRUE ~ "rgba(239, 68, 68, 0.42)"
  )
}

build_elevation_gradient_blocks <- function(
  elevation_streams,
  block_metres = 1000,
  min_block_metres = 200
) {
  if (nrow(elevation_streams) < 2) {
    return(tibble())
  }

  elevation_streams |>
    filter(!is.na(distance_metres), !is.na(altitude_metres)) |>
    arrange(stream_order) |>
    mutate(
      distance_from_start_metres = distance_metres - min(distance_metres),
      gradient_block = floor(distance_from_start_metres / block_metres)
    ) |>
    group_by(gradient_block) |>
    summarise(
      block_start_mi = first(effort_distance_mi),
      block_end_mi = last(effort_distance_mi),
      block_distance_metres = last(distance_metres) - first(distance_metres),
      altitude_start_metres = first(altitude_metres),
      altitude_end_metres = last(altitude_metres),
      gradient_percent = if_else(
        block_distance_metres > 0,
        100 *
          (altitude_end_metres - altitude_start_metres) /
          block_distance_metres,
        NA_real_
      ),
      .groups = "drop"
    ) |>
    filter(block_distance_metres >= min_block_metres) |>
    mutate(
      fill_colour = get_gradient_fill_colour(gradient_percent)
    )
}

add_elevation_gradient_fills <- function(elevation_plot, elevation_streams) {
  gradient_blocks <- build_elevation_gradient_blocks(elevation_streams)

  if (nrow(gradient_blocks) == 0) {
    return(elevation_plot)
  }

  for (block_index in seq_len(nrow(gradient_blocks))) {
    block <- gradient_blocks[block_index, ]
    block_fill_colour <- as.character(block$fill_colour[[1]])
    block_stream <- elevation_streams |>
      filter(
        effort_distance_mi >= block$block_start_mi,
        effort_distance_mi <= block$block_end_mi
      ) |>
      arrange(effort_distance_mi)

    if (nrow(block_stream) < 2) {
      next
    }

    polygon_tbl <- bind_rows(
      tibble(
        effort_distance_mi = first(block_stream$effort_distance_mi),
        altitude_metres = 0
      ),
      block_stream |>
        transmute(
          effort_distance_mi,
          altitude_metres
        ),
      tibble(
        effort_distance_mi = last(block_stream$effort_distance_mi),
        altitude_metres = 0
      )
    )

    elevation_plot <- elevation_plot |>
      plotly::add_trace(
        data = polygon_tbl,
        x = ~effort_distance_mi,
        y = ~altitude_metres,
        type = "scatter",
        mode = "lines",
        fill = "toself",
        fillcolor = block_fill_colour,
        line = list(color = "rgba(0,0,0,0)", width = 0),
        hoverinfo = "skip",
        name = "",
        showlegend = FALSE
      )
  }

  elevation_plot
}

get_best_effort_valuebox <- function(best_efforts, duration_seconds) {
  target_duration <- duration_seconds

  effort <- best_efforts |>
    filter(.data$duration_seconds == target_duration) |>
    slice_head(n = 1)

  if (nrow(effort) == 0) {
    return(valueBox(
      "No effort",
      caption = str_glue("{format_effort_duration(duration_seconds)} power"),
      icon = "fa-bolt"
    ))
  }

  valueBox(
    effort$peak_label,
    caption = str_glue("{effort$duration_label} power"),
    icon = "fa-bolt",
    href = effort$activity_url
  )
}

draw_best_effort_telemetry <- function(
  best_effort_streams,
  best_efforts,
  duration_seconds
) {
  target_duration <- duration_seconds

  effort <- best_efforts |>
    filter(.data$duration_seconds == target_duration) |>
    slice_head(n = 1)

  duration_label <- format_effort_duration(duration_seconds)

  if (nrow(effort) == 0) {
    return(draw_best_effort_placeholder(
      str_glue("No {duration_label} effort yet"),
      "No matching YTD power effort was found."
    ))
  }

  effort_streams <- prepare_best_effort_stream(
    best_effort_streams,
    best_efforts,
    duration_seconds
  ) |>
    filter(!is.na(effort_distance_mi))

  power_streams <- effort_streams |>
    filter(!is.na(power_smooth))

  if (nrow(power_streams) < 2) {
    return(draw_best_effort_placeholder(
      "No power trace",
      str_glue(
        "{effort$peak_label} on {format(as.Date(effort$start_date_local), '%d %b')}"
      )
    ))
  }

  power_plot <- plotly::plot_ly(
    power_streams,
    x = ~effort_distance_mi,
    y = ~power_smooth,
    type = "scatter",
    mode = "lines",
    text = ~ str_glue(
      "{round(effort_distance_mi, 2)} mi<br>{round(power_smooth, 0)} W"
    ),
    hoverinfo = "text",
    line = list(color = PLOTLY_COPPER, width = 2)
  )

  elevation_streams <- effort_streams |>
    filter(!is.na(altitude_metres))

  if (effort$sport_type != "VirtualRide" && nrow(elevation_streams) >= 2) {
    elevation_plot <- plotly::plot_ly() |>
      add_elevation_gradient_fills(elevation_streams) |>
      plotly::add_trace(
        data = elevation_streams,
        x = ~effort_distance_mi,
        y = ~altitude_metres,
        type = "scatter",
        mode = "lines",
        text = ~ str_glue(
          "{round(effort_distance_mi, 2)} mi<br>{round(altitude_metres, 0)} m"
        ),
        hoverinfo = "text",
        line = list(color = PLOTLY_SURVEY_BLUE, width = 2),
        showlegend = FALSE
      )
    elevation_annotation <- list()
  } else {
    elevation_plot <- plotly::plot_ly(
      power_streams,
      x = ~effort_distance_mi,
      y = rep(0, nrow(power_streams)),
      type = "scatter",
      mode = "lines",
      hoverinfo = "skip",
      line = list(color = "rgba(0,0,0,0)")
    )
    elevation_annotation <- list(
      list(
        text = "No outdoor elevation profile",
        x = 0.5,
        y = 0.22,
        xref = "paper",
        yref = "paper",
        showarrow = FALSE,
        font = list(color = PLOTLY_MUTED_INK, size = 12)
      )
    )
  }

  plotly::subplot(
    power_plot,
    elevation_plot,
    nrows = 2,
    shareX = TRUE,
    titleX = TRUE,
    titleY = TRUE,
    margin = 0.03,
    heights = c(0.5, 0.5)
  ) |>
    plotly::layout(
      showlegend = FALSE,
      margin = list(l = 50, r = 15, t = 10, b = 45),
      annotations = elevation_annotation,
      xaxis = list(
        title = "",
        showline = FALSE,
        zeroline = FALSE
      ),
      xaxis2 = list(
        title = "Miles",
        showline = FALSE,
        zeroline = FALSE
      ),
      yaxis = list(
        title = "Power /W",
        showline = FALSE,
        zeroline = FALSE
      ),
      yaxis2 = list(
        title = "Elevation /m",
        rangemode = "tozero",
        showline = FALSE,
        zeroline = FALSE,
        showticklabels = nrow(elevation_streams) >= 2 &&
          effort$sport_type != "VirtualRide"
      )
    ) |>
    apply_navigation_instrument_plotly()
}

draw_best_effort_placeholder <- function(title, detail, min_height = "320px") {
  htmltools::div(
    class = "best-effort-placeholder",
    style = str_glue("min-height: {min_height};"),
    htmltools::div(
      class = "best-effort-placeholder__title",
      title
    ),
    htmltools::div(
      class = "best-effort-placeholder__detail",
      detail
    )
  )
}

draw_best_effort_detail <- function(
  best_effort_streams,
  best_efforts,
  duration_seconds
) {
  htmltools::tagList(
    htmltools::div(
      style = "height: calc(50% - 0.25rem); min-height: 300px;",
      draw_best_effort_map(best_effort_streams, best_efforts, duration_seconds)
    ),
    htmltools::div(
      style = paste(
        "height: calc(50% - 0.25rem);",
        "min-height: 300px; margin-top: 0.5rem;"
      ),
      draw_best_effort_telemetry(
        best_effort_streams,
        best_efforts,
        duration_seconds
      )
    )
  )
}

draw_best_effort_map <- function(
  best_effort_streams,
  best_efforts,
  duration_seconds
) {
  target_duration <- duration_seconds

  effort <- best_efforts |>
    filter(.data$duration_seconds == target_duration) |>
    slice_head(n = 1)

  duration_label <- format_effort_duration(duration_seconds)

  if (nrow(effort) == 0) {
    return(draw_best_effort_placeholder(
      str_glue("No {duration_label} effort yet"),
      "No matching YTD power effort was found."
    ))
  }

  if (effort$sport_type == "VirtualRide") {
    return(draw_best_effort_placeholder(
      "Virtual ride",
      str_glue(
        "{effort$peak_label} on {format(as.Date(effort$start_date_local), '%d %b')}"
      )
    ))
  }

  if (nrow(best_effort_streams) == 0) {
    return(draw_best_effort_placeholder(
      "No GPS trace",
      str_glue(
        "{effort$peak_label} on {format(as.Date(effort$start_date_local), '%d %b')}"
      )
    ))
  }

  effort_streams <- best_effort_streams |>
    filter(.data$duration_seconds == target_duration) |>
    filter(!is.na(latitude), !is.na(longitude)) |>
    arrange(stream_order)

  if (nrow(effort_streams) < 2) {
    return(draw_best_effort_placeholder(
      "No GPS trace",
      str_glue(
        "{effort$peak_label} on {format(as.Date(effort$start_date_local), '%d %b')}"
      )
    ))
  }

  start_point <- slice_head(effort_streams, n = 1)
  end_point <- slice_tail(effort_streams, n = 1)
  lat_range <- range(effort_streams$latitude, na.rm = TRUE)
  lng_range <- range(effort_streams$longitude, na.rm = TRUE)

  leaflet() |>
    add_dashboard_dark_basemap() |>
    addPolylines(
      data = effort_streams,
      lat = ~latitude,
      lng = ~longitude,
      opacity = 0.75,
      weight = 4,
      color = "#D18B58"
    ) |>
    addCircleMarkers(
      data = start_point,
      lat = ~latitude,
      lng = ~longitude,
      radius = 5,
      stroke = TRUE,
      weight = 2,
      color = "#18BC9C",
      fillColor = "#18BC9C",
      fillOpacity = 0.9,
      popup = "Start"
    ) |>
    addCircleMarkers(
      data = end_point,
      lat = ~latitude,
      lng = ~longitude,
      radius = 5,
      stroke = TRUE,
      weight = 2,
      color = "#E74C3C",
      fillColor = "#E74C3C",
      fillOpacity = 0.9,
      popup = "End"
    ) |>
    fitBounds(
      lng1 = lng_range[[1]],
      lat1 = lat_range[[1]],
      lng2 = lng_range[[2]],
      lat2 = lat_range[[2]]
    )
}

draw_rolling_activity_curve <- function(activity_summary, window_days = 28) {
  rolling_tbl <- activity_summary |>
    filter(start_date_local >= Sys.Date() - days(120 + window_days)) |>
    group_by(start_date_local) |>
    summarise(
      distance_mi = sum(distance_mi),
      moving_time_hr = sum(moving_time_hr),
      .groups = "drop"
    ) |>
    right_join(
      tibble(
        start_date_local = seq.Date(Sys.Date() - days(120), Sys.Date(), "days")
      ),
      by = "start_date_local"
    ) |>
    arrange(start_date_local) |>
    mutate(
      across(c(distance_mi, moving_time_hr), ~ replace_na(.x, 0)),
      cumulative_distance_mi = cumsum(distance_mi),
      rolling_distance_mi = cumulative_distance_mi -
        lag(cumulative_distance_mi, n = window_days, default = 0),
      in_plot_window = start_date_local >= Sys.Date() - days(120),
      hover_lbl = str_glue(
        "{start_date_local}
{window_days}d distance = {round(rolling_distance_mi, 1)} mi"
      )
    ) |>
    filter(in_plot_window)

  plotly::plot_ly(
    rolling_tbl,
    x = ~start_date_local,
    y = ~rolling_distance_mi,
    type = "scatter",
    mode = "lines",
    fill = "tozeroy",
    text = ~hover_lbl,
    hoverinfo = "text",
    line = list(color = PLOTLY_COPPER),
    fillcolor = "rgba(209, 139, 88, 0.18)"
  ) |>
    plotly::layout(
      xaxis = list(title = ""),
      yaxis = list(title = str_glue("{window_days}d miles"))
    ) |>
    apply_navigation_instrument_plotly()
}

build_weekly_training_volume <- function(
  activity_summary,
  completed_weeks = 12,
  reference_date = Sys.Date()
) {
  current_week <- floor_date(reference_date, "week", week_start = 1)
  first_week <- current_week - weeks(completed_weeks)

  activity_summary |>
    filter(start_date_local >= first_week) |>
    mutate(week_start = floor_date(start_date_local, "week", week_start = 1)) |>
    group_by(week_start) |>
    summarise(
      distance_mi = sum(replace_na(distance_mi, 0)),
      moving_time_hr = sum(replace_na(moving_time_hr, 0)),
      energy_kilojoules = sum(replace_na(energy_kilojoules, 0)),
      elevation_gain_m = sum(replace_na(elevation_gain_m, 0)),
      .groups = "drop"
    ) |>
    right_join(
      tibble(
        week_start = seq.Date(first_week, current_week, by = "week")
      ),
      by = "week_start"
    ) |>
    arrange(week_start) |>
    mutate(
      across(
        c(
          distance_mi,
          moving_time_hr,
          energy_kilojoules,
          elevation_gain_m
        ),
        ~ replace_na(.x, 0)
      ),
      is_current_week = week_start == current_week
    )
}

draw_weekly_training_volume <- function(
  activity_summary,
  metric,
  completed_weeks = 12
) {
  weekly_totals <- build_weekly_training_volume(
    activity_summary,
    completed_weeks = completed_weeks
  )

  metric_spec <- tribble(
    ~metric,             ~title,      ~unit, ~digits,
    "distance_mi",       "Distance",  "mi",        0,
    "moving_time_hr",    "Time",      "hr",        1,
    "energy_kilojoules", "Work",      "kJ",        0,
    "elevation_gain_m",  "Elevation", "m",         0
  ) |>
    filter(.data$metric == !!metric)

  if (nrow(metric_spec) == 0) {
    stop("Unknown weekly training-volume metric: ", metric, call. = FALSE)
  }

  title <- metric_spec$title[[1]]
  unit <- metric_spec$unit[[1]]
  digits <- metric_spec$digits[[1]]
  values <- weekly_totals[[metric]]

  four_week_average <- vapply(
    seq_along(values),
    function(index) {
      mean(values[seq.int(max(1, index - 3), index)])
    },
    numeric(1)
  )
  prior_four_week_average <- vapply(
    seq_along(values),
    function(index) {
      if (index == 1) {
        return(NA_real_)
      }

      mean(values[seq.int(max(1, index - 4), index - 1)])
    },
    numeric(1)
  )
  comparison <- if_else(
    is.na(prior_four_week_average) | prior_four_week_average == 0,
    "",
    str_glue(
      "<br>{if_else(values >= prior_four_week_average, '+', '')}{round(100 * (values / prior_four_week_average - 1))}% vs prior 4wk avg"
    )
  )
  week_label <- if_else(
    weekly_totals$is_current_week,
    str_glue("{format(weekly_totals$week_start, '%d %b')} (so far)"),
    str_glue(
      "{format(weekly_totals$week_start, '%d %b')}-{format(weekly_totals$week_start + days(6), '%d %b')}"
    )
  )
  hover_label <- str_glue(
    "{week_label}<br>{title}: {format(round(values, digits), big.mark = ',', nsmall = digits)} {unit}{comparison}"
  )

  plotly::plot_ly() |>
    plotly::add_bars(
      x = weekly_totals$week_start,
      y = values,
      marker = list(
        color = if_else(
          weekly_totals$is_current_week,
          "rgba(209, 139, 88, 0.78)",
          "rgba(139, 169, 183, 0.72)"
        ),
        line = list(color = PLOTLY_SURVEY_BLUE, width = 1.2)
      ),
      text = hover_label,
      textposition = "none",
      hovertemplate = "%{text}<extra></extra>",
      showlegend = FALSE
    ) |>
    plotly::add_lines(
      x = weekly_totals$week_start,
      y = four_week_average,
      name = "4-week rolling average",
      line = list(color = PLOTLY_COPPER, width = 2),
      hoverinfo = "skip",
      showlegend = TRUE
    ) |>
    plotly::layout(
      showlegend = TRUE,
      margin = list(l = 55, r = 20, t = 38, b = 45),
      hovermode = "closest",
      legend = list(
        orientation = "h",
        x = 1,
        xanchor = "right",
        y = 1.08,
        yanchor = "bottom"
      ),
      xaxis = list(
        title = "",
        tickformat = "%d %b",
        dtick = 14 * 24 * 60 * 60 * 1000
      ),
      yaxis = list(title = unit, rangemode = "tozero")
    ) |>
    apply_navigation_instrument_plotly()
}

draw_ytd_curve <- function(metric_to_plot, ytd_stats) {
  metric_display <- get_ytd_metric_display(metric_to_plot)
  metric_unit <- if (nrow(metric_display) == 0) "" else metric_display$unit[[1]]

  ytd_tbl <- ytd_stats |>
    pivot_longer(c(matches("^ytd"), -ytd_val)) |>
    filter(name == metric_to_plot) |>
    mutate(
      value_label = format_compact_axis_label(value),
      hover_lbl = str_glue(
        "{start_date_local}
                                 {value_label}{if_else(metric_unit == '', '', str_glue(' {metric_unit}'))}"
      ),
      activity_url = str_glue("https://www.strava.com/activities/{activity_id}")
    )

  year_key <- ytd_tbl |>
    distinct(yr_lbl, yr) |>
    arrange(match(yr_lbl, c("pytd", "ytd"))) |>
    mutate(colour = if_else(
      yr_lbl == "ytd",
      PLOTLY_COPPER,
      PLOTLY_SURVEY_BLUE
    ))
  year_levels <- as.character(year_key$yr)
  year_colours <- setNames(
    year_key$colour,
    year_levels
  )
  ytd_tbl <- ytd_tbl |>
    mutate(
      comparison_year = factor(as.character(yr), levels = year_levels)
    )

  ytd_curve <- ytd_tbl |>
    ggplot(aes(x = yr_day, y = value, colour = comparison_year)) +
    geom_step(alpha = 0.9) +
    theme_minimal() +
    scale_colour_manual(values = year_colours) +
    scale_y_continuous(labels = format_compact_axis_label) +
    theme(legend.position = "top", axis.text.x = element_blank()) +
    labs(x = "", y = "", colour = NULL)

  if (metric_to_plot == "ytd_tons") {
    ytd_curve <- ytd_curve +
      geom_point(
        data = ytd_tbl |> filter(is_ton_day),
        aes(text = hover_lbl, customdata = activity_url),
        size = 1
      )
  } else {
    predicted_miles <- ytd_tbl |>
      mutate(value = (value / yr_day) * 365) |>
      select(yr, yr_lbl, comparison_year, yr_day, value) |>
      group_by(yr) |>
      filter(yr_day == max(yr_day) | yr_day == 1) |>
      mutate(
        value = if_else(yr_day == 1, 0, value),
        yr_day = if_else(yr_day > 1, 365, yr_day)
      ) |>
      ungroup()

    ytd_curve <- ytd_curve +
      geom_line(data = predicted_miles, linetype = "dashed", alpha = 0.5) +
      geom_point(
        data = ytd_tbl |> filter(ytd_val),
        aes(text = hover_lbl, customdata = activity_url),
        size = 1
      )
  }

  projection_annotation <- if (metric_to_plot == "ytd_tons") {
    list()
  } else {
    list(list(
      text = "Dashed = projected",
      x = 1,
      y = 1.12,
      xref = "paper",
      yref = "paper",
      xanchor = "right",
      yanchor = "bottom",
      showarrow = FALSE,
      font = list(color = PLOTLY_MUTED_INK, size = 11)
    ))
  }

  ytd_curve <- plotly::ggplotly(ytd_curve, tooltip = "text") |>
    plotly::layout(
      showlegend = TRUE,
      margin = list(t = 42),
      legend = list(
        orientation = "h",
        x = 0,
        xanchor = "left",
        y = 1.12,
        yanchor = "bottom",
        title = list(text = "")
      ),
      annotations = projection_annotation
    ) |>
    apply_navigation_instrument_plotly() |>
    plotly::config(displayModeBar = FALSE)

  # Render custom JS
  ytd_curve <- ytd_curve |>
    htmlwidgets::onRender(
      "
       function(el, x) {
       
         el.on('plotly_click', function(data) {
           // retrieve url from the customdata field passed to ggplot
           var url = data.points[0].customdata;
           // open this url in the same window
           window.open(url, \"_blank\");
         });
       
       }"
    )

  return(ytd_curve)
}


get_coord_valuebox <- function(pos_needed, position_extremities) {
  positions <- position_extremities |>
    filter(extremity == pos_needed) |>
    mutate(
      city_name = case_when(
        !is.na(hamlet) ~ hamlet,
        !is.na(village) ~ village,
        !is.na(town) ~ town,
        !is.na(neighbourhood) ~ neighbourhood,
        !is.na(suburb) ~ suburb,
        !is.na(city) ~ city,
        TRUE ~ "Unknown location"
      )
    ) |>
    slice_head(n = 1)

  if (pos_needed == "N") {
    icon_str <- "fa-arrow-up"
  }

  if (pos_needed == "S") {
    icon_str <- "fa-arrow-down"
  }

  if (pos_needed == "E") {
    icon_str <- "fa-arrow-right"
  }

  if (pos_needed == "W") {
    icon_str <- "fa-arrow-left"
  }

  link_str <- str_glue(
    "https://www.google.com/maps/place/{positions$latitude}N+{if_else(positions$longitude>0,str_c(positions$longitude,\"E\"),str_c(0 - positions$longitude,\"W\"))}"
  )
  vb <- valueBox(
    positions$city_name,
    icon = icon_str,
    href = link_str
  )
  return(vb)
}

add_track <- function(
  leaflet_obj,
  position_tbl,
  lat_lng_names = c("latitude", "longitude"),
  track_colour = HISTORICAL_ROUTE_COLOR,
  track_weight = HISTORICAL_ROUTE_WEIGHT,
  track_opacity = HISTORICAL_ROUTE_OPACITY
) {
  latitude <- position_tbl[[lat_lng_names[1]]]
  longitude <- position_tbl[[lat_lng_names[2]]]

  leaflet_obj <- leaflet::addPolylines(
    map = leaflet_obj,
    lat = latitude,
    lng = longitude,
    opacity = track_opacity,
    weight = track_weight,
    color = track_colour
  )

  return(leaflet_obj)
}

draw_map <- function(streams_tbl, activities = NULL) {
  if ("sport_type" %in% names(streams_tbl)) {
    streams_tbl <- streams_tbl |>
      filter(sport_type == "Ride")
  }

  if ("stream_order" %in% names(streams_tbl)) {
    streams_tbl <- streams_tbl |>
      arrange(activity_id, stream_order)
  } else {
    streams_tbl <- streams_tbl |>
      arrange(activity_id)
  }

  map <- leaflet() |>
    add_dashboard_dark_basemap()
  tracks <- split(streams_tbl, streams_tbl$activity_id)

  # Rank only drawable tracks, not the significant ride on the Latest Ride tab.
  drawable <- vapply(tracks, function(track) {
    sum(is.finite(track$latitude) & is.finite(track$longitude)) >= 2L
  }, logical(1))
  latest <- character()
  if (!is.null(activities) && any(drawable)) {
    latest <- activities |>
      filter(as.character(activity_id) %in% names(tracks)[drawable],
             !is.na(start_datetime_local)) |>
      arrange(desc(start_datetime_local), desc(activity_id)) |>
      slice_head(n = 1L) |>
      pull(activity_id) |>
      as.character()
  }

  # Add the winning polyline once, last, so it stays above overlapping routes.
  for (id in setdiff(names(tracks), latest)) {
    map <- add_track(map, tracks[[id]])
  }
  if (length(latest)) {
    map <- add_track(
      map, tracks[[latest]],
      track_colour = TBR_LATEST_ROUTE_COLOR,
      track_weight = TBR_LATEST_ROUTE_WEIGHT,
      track_opacity = TBR_LATEST_ROUTE_OPACITY
    )
  }

  return(map)
}


draw_critical_metric_curve <- function(metric_to_plot, con) {
  if (!metric_to_plot %in% peaks_units$display_name) {
    stop(str_glue(
      "Invalid metric supplied; allowed values are '{str_flatten(peaks_units$display_name, collapse = \"', '\")}'"
    ))
  }

  units <- peaks_units |> filter(display_name == metric_to_plot)

  # Get all time peaks
  # Calculate best ever, best last year, best this year
  query <- "
        SELECT
          abe.activity_id,
          a.start_date_local,
          a.sport_type,
          abe.metric_name,
          abe.peak_value,
          abe.duration_seconds,
          'All time' as peak_period
        FROM
          cycling_platform_gold.activity_best_efforts abe
        INNER JOIN
          cycling_platform_silver.activities a
        ON abe.activity_id = a.activity_id
        WHERE abe.is_record_eligible = 1
        AND metric_name = ?
          "

  peaks_all_time <- DBI::dbGetQuery(
    conn = con,
    query,
    params = list(units$metric_name)
  )

  peaks_last_year <- peaks_all_time |>
    filter(year(start_date_local) == year(Sys.Date() - years(1))) |>
    mutate(peak_period = "Last year")

  peaks_cur_year <- peaks_all_time |>
    filter(year(start_date_local) == year(Sys.Date())) |>
    mutate(peak_period = "Current year")

  best_peaks <- bind_rows(peaks_all_time, peaks_last_year, peaks_cur_year) |>
    filter(!(sport_type == "VirtualRide" & metric_name == "velocity_smooth")) |> # exclude speed metrics from virtual rides
    group_by(peak_period, metric_name, duration_seconds) |>
    slice_max(peak_value, n = 3, with_ties = F) |>
    mutate(
      rank = rank(-peak_value),
      peak_value = peak_value * local(units$multiplier)
    ) |>
    left_join(peaks_units, by = "metric_name") |>
    mutate(
      duration_seconds_fct = if_else(
        duration_seconds < 60,
        str_c(duration_seconds, 's'),
        str_c(duration_seconds / 60, 'min')
      ),
      duration_seconds_fct = factor(duration_seconds_fct),
      duration_seconds_fct = fct_reorder(
        duration_seconds_fct,
        duration_seconds
      ),
      activity_url = str_glue(
        "https://www.strava.com/activities/{activity_id}"
      ),
      hover_lbl = str_glue(
        "Best {duration_seconds_fct} {display_name} - {peak_period}
                              {round(peak_value, digits = 1)}{units}"
      )
    )

  peaks_plot <- best_peaks %>%
    filter(display_name == metric_to_plot, rank == 1) %>%
    ggplot(aes(
      x = duration_seconds_fct,
      y = peak_value,
      colour = peak_period,
      fill = peak_period,
      group = peak_period
    )) +
    geom_point(aes(text = hover_lbl, customdata = activity_url)) +
    geom_area(position = "identity", alpha = 0.2) +
    scale_colour_manual(values = c(
      "All time" = PLOTLY_SURVEY_BLUE,
      "Current year" = PLOTLY_COPPER,
      "Last year" = PLOTLY_MUTED_INK
    )) +
    scale_fill_manual(values = c(
      "All time" = PLOTLY_SURVEY_BLUE,
      "Current year" = PLOTLY_COPPER,
      "Last year" = PLOTLY_MUTED_INK
    )) +
    theme_minimal() +
    theme(legend.position = "top") +
    labs(
      x = "",
      y = str_glue("{str_to_title(metric_to_plot)} /{local(units$units)}\n"),
      colour = NULL,
      fill = NULL
    )

  peaks_plot <- plotly::ggplotly(peaks_plot, tooltip = "text") |>
    plotly::layout(
      showlegend = TRUE,
      margin = list(t = 42),
      legend = list(
        orientation = "h",
        x = 0,
        xanchor = "left",
        y = 1.12,
        yanchor = "bottom",
        title = list(text = "")
      )
    ) |>
    apply_navigation_instrument_plotly() |>
    apply_responsive_summary_plotly(angle_duration_ticks = TRUE) |>
    plotly::config(displayModeBar = FALSE)

  # Render custom JS
  peaks_plot <- peaks_plot %>%
    htmlwidgets::onRender(
      "
       function(el, x) {
       
         el.on('plotly_click', function(data) {
           // retrieve url from the customdata field passed to ggplot
           var url = data.points[0].customdata;
           // open this url in the same window
           window.open(url, \"_blank\");
         });
       
       }"
    )

  return(peaks_plot)
}
