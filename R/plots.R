# Preset charts. Each one answers one question, prints its statistics on the
# figure, and returns a ggplot whose `$data` holds the table behind it.

.epibib_need_ggplot <- function() {
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    stop("EpiBibR charts need the ggplot2 package: install.packages(\"ggplot2\")",
         call. = FALSE)
  }
}

# Palette (validated reference instance): one blue for single series, the
# blue ramp for magnitude, neutral inks for text.
.epibib_col <- list(
  blue = "#2a78d6", blue_light = "#9ec5f4",
  ramp = c("#cde2fb", "#9ec5f4", "#6da7ec", "#3987e5", "#256abf", "#184f95", "#0d366b"),
  ink = "#0b0b0b", ink2 = "#52514e", muted = "#898781",
  grid = "#e1e0d9", axis = "#c3c2b7", surface = "#fcfcfb"
)

#' The EpiBibR chart theme
#'
#' @description The ggplot2 theme used by the EpiBibR charts: light surface,
#'   hairline grid, recessive axes.
#'
#' @param base_size Base font size.
#' @return A ggplot2 theme.
#' @export
theme_epibib <- function(base_size = 11) {
  .epibib_need_ggplot()
  pal <- .epibib_col
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = pal$surface, colour = NA),
      panel.grid.major = ggplot2::element_line(colour = pal$grid, linewidth = 0.3),
      panel.grid.minor = ggplot2::element_blank(),
      axis.line.x = ggplot2::element_line(colour = pal$axis, linewidth = 0.4),
      axis.text = ggplot2::element_text(colour = pal$ink2),
      axis.title = ggplot2::element_text(colour = pal$ink2),
      plot.title = ggplot2::element_text(colour = pal$ink, face = "bold"),
      plot.subtitle = ggplot2::element_text(colour = pal$ink2, margin = ggplot2::margin(b = 10)),
      plot.caption = ggplot2::element_text(colour = pal$muted, size = base_size * 0.75, hjust = 0),
      plot.caption.position = "plot", plot.title.position = "plot",
      legend.position = "bottom", legend.title = ggplot2::element_text(colour = pal$ink2),
      plot.margin = ggplot2::margin(12, 16, 10, 12)
    )
}

.fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)

# Splits ";"-separated fields into one row per value.
.epibib_explode <- function(data, col) {
  vals <- strsplit(data[[col]], ";", fixed = TRUE)
  n <- lengths(vals)
  data.frame(row = rep(seq_len(nrow(data)), n), PY = rep(data$PY, n),
             value = trimws(unlist(vals)), stringsAsFactors = FALSE)
}

# ---- growth ------------------------------------------------------------------

#' Research output per year
#'
#' @description How fast is coronavirus research growing? Plots the number of
#'   references per publication year (log scale), marks the SARS (2003), MERS
#'   (2012) and COVID-19 (2020) outbreaks, and reports the peak year, the
#'   COVID-19 jump and the latest change.
#'
#' @param data Optional data frame from an EpiBibR function (e.g. the result of
#'   a search). By default, all references are counted from the data index,
#'   without downloading them.
#' @param from First year shown.
#'
#' @return A ggplot; its \code{$data} is the table of counts per year.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_plot_growth()
#' EpiBib_plot_growth(EpiBib_title("vaccin", years = "all"))
#' }
EpiBib_plot_growth <- function(data = NULL, from = 1960) {
  .epibib_need_ggplot()
  if (is.null(data)) {
    m <- .epibib_manifest()
    counts <- data.frame(year = m$year, n = m$records)
  } else {
    tab <- table(data$PY)
    counts <- data.frame(year = as.integer(names(tab)), n = as.integer(tab))
  }
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  counts <- counts[counts$year >= from & counts$year <= this_year, ]
  if (!nrow(counts)) stop("No references to plot.", call. = FALSE)
  counts$partial <- counts$year == this_year

  full <- counts[!counts$partial, ]
  peak <- full[which.max(full$n), ]
  n_of <- function(y) { v <- counts$n[counts$year == y]; if (length(v)) v else NA }
  stats <- c(
    sprintf("%s references, %d-%d", .fmt(sum(counts$n)), min(counts$year), max(counts$year)),
    sprintf("peak %d (%s)", peak$year, .fmt(peak$n))
  )
  if (!is.na(n_of(2019)) && !is.na(n_of(2020))) {
    stats <- c(stats, sprintf("2020 vs 2019: x%.0f", n_of(2020) / n_of(2019)))
  }
  if (nrow(full) >= 2) {
    last <- full[nrow(full), ]; prev <- full[nrow(full) - 1, ]
    stats <- c(stats, sprintf("%d vs %d: %+.0f%%", last$year, prev$year,
                              100 * (last$n / prev$n - 1)))
  }

  events <- data.frame(year = c(2003, 2012, 2020), label = c("SARS", "MERS", "COVID-19"))
  events <- events[events$year >= min(counts$year), ]
  pal <- .epibib_col
  ggplot2::ggplot(counts, ggplot2::aes(.data$year, .data$n)) +
    ggplot2::geom_vline(data = events, ggplot2::aes(xintercept = .data$year),
                        colour = pal$axis, linetype = "dashed", linewidth = 0.4) +
    ggplot2::geom_text(data = events, ggplot2::aes(x = .data$year, y = Inf, label = .data$label),
                       inherit.aes = FALSE, vjust = 1.5, hjust = 1.1, size = 3.2, colour = pal$ink2) +
    ggplot2::geom_line(colour = pal$blue, linewidth = 0.7) +
    ggplot2::geom_point(ggplot2::aes(fill = .data$partial), shape = 21, size = 2,
                        colour = pal$blue, show.legend = FALSE) +
    ggplot2::scale_fill_manual(values = c(`FALSE` = pal$blue, `TRUE` = pal$surface)) +
    ggplot2::scale_y_log10(labels = function(x) .fmt(x)) +
    ggplot2::labs(
      title = "Coronavirus research output per year",
      subtitle = paste(stats, collapse = "  \u00b7  "),
      x = NULL, y = "References (log scale)",
      caption = paste0(if (any(counts$partial)) sprintf("Open point: %d, year to date. ", this_year),
                       .epibib_caption())
    ) +
    theme_epibib()
}

# ---- countries ---------------------------------------------------------------

#' Research output by first author's country
#'
#' @description Which countries produce coronavirus research? Ranks countries by
#'   the number of references whose first author is based there, with each
#'   country's share and its 95\% confidence interval (Wilson), the share of
#'   references with a known country, and the concentration of output
#'   (Herfindahl-Hirschman index).
#'
#' @param data Data frame from an EpiBibR function. Defaults to all years.
#' @param top Number of countries shown.
#'
#' @return A ggplot; its \code{$data} is the country table.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_plot_countries(EpiBib_references(years = 2020:2022))
#' }
EpiBib_plot_countries <- function(data = EpiBib_references(years = "all"), top = 15) {
  .epibib_need_ggplot()
  known <- data$AU_CO[!is.na(data$AU_CO)]
  if (!length(known)) stop("No references with a known country.", call. = FALSE)
  tab <- sort(table(known), decreasing = TRUE)
  n <- length(known)
  share <- as.numeric(tab) / n
  z <- 1.96
  lo <- (share + z^2 / (2 * n) - z * sqrt(share * (1 - share) / n + z^2 / (4 * n^2))) / (1 + z^2 / n)
  hi <- (share + z^2 / (2 * n) + z * sqrt(share * (1 - share) / n + z^2 / (4 * n^2))) / (1 + z^2 / n)
  all_tab <- data.frame(country = names(tab), n = as.integer(tab), share = share,
                        ci_low = lo, ci_high = hi, stringsAsFactors = FALSE)
  hhi <- sum((100 * share)^2)
  tab <- utils::head(all_tab, top)
  tab$country <- factor(tab$country, levels = rev(tab$country))
  tab$label <- sprintf("%s  (%.1f%%)", .fmt(tab$n), 100 * tab$share)

  pal <- .epibib_col
  ggplot2::ggplot(tab, ggplot2::aes(.data$share, .data$country)) +
    ggplot2::geom_col(fill = pal$blue, width = 0.7) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$ci_low, xmax = .data$ci_high),
                           width = 0.25, orientation = "y", colour = pal$ink2, linewidth = 0.3) +
    ggplot2::geom_text(ggplot2::aes(x = .data$ci_high, label = .data$label),
                       hjust = -0.1, size = 3.1, colour = pal$ink2) +
    ggplot2::scale_x_continuous(labels = function(x) paste0(100 * x, "%"),
                                expand = ggplot2::expansion(mult = c(0, 0.3))) +
    ggplot2::labs(
      title = "Coronavirus research by first author's country",
      subtitle = sprintf(
        "Country identified for %.0f%% of %s references  \u00b7  top %d = %.0f%% of output  \u00b7  HHI = %.0f",
        100 * n / nrow(data), .fmt(nrow(data)), nrow(tab), 100 * sum(tab$share), hhi),
      x = "Share of references with a known country (95% CI)", y = NULL,
      caption = .epibib_caption()
    ) +
    theme_epibib() +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank(),
                   axis.line.x = ggplot2::element_blank())
}

# ---- topics ------------------------------------------------------------------

# MeSH check tags and terms that restate the search query; they appear in most
# records and say nothing about the topic.
.epibib_mesh_generic <- c(
  "HUMANS", "ANIMALS", "MALE", "FEMALE", "ADULT", "MIDDLE AGED", "AGED",
  "AGED, 80 AND OVER", "ADOLESCENT", "YOUNG ADULT", "CHILD", "CHILD, PRESCHOOL",
  "INFANT", "INFANT, NEWBORN", "PREGNANCY", "MICE", "RATS", "RETROSPECTIVE STUDIES",
  "PROSPECTIVE STUDIES", "CROSS-SECTIONAL STUDIES", "SURVEYS AND QUESTIONNAIRES",
  "COVID-19", "SARS-COV-2", "CORONAVIRUS INFECTIONS", "PANDEMICS", "BETACORONAVIRUS",
  "PNEUMONIA, VIRAL", "CORONAVIRUS", "SEVERE ACUTE RESPIRATORY SYNDROME",
  "SARS VIRUS", "MIDDLE EAST RESPIRATORY SYNDROME CORONAVIRUS", "CORONAVIRIDAE",
  "CORONAVIRUS 229E, HUMAN", "CORONAVIRUS OC43, HUMAN"
)

#' MeSH topics by year
#'
#' @description What is coronavirus research about, and how does it shift? A
#'   heatmap of the most frequent MeSH terms by publication year, as the share
#'   of that year's indexed references, with each term's linear trend in
#'   percentage points per year. Check tags (e.g. HUMANS, ADULT) and terms that
#'   restate the search (e.g. COVID-19, SARS-COV-2) are left out.
#'
#' @param data Data frame from an EpiBibR function. Defaults to 2020 onwards.
#' @param top Number of MeSH terms shown.
#' @param min_records Years with fewer MeSH-indexed references are left out.
#'
#' @return A ggplot; its \code{$data} is the term-by-year table.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_plot_topics(EpiBib_references(years = 2020:2025))
#' }
EpiBib_plot_topics <- function(
    data = EpiBib_references(years = 2020:as.integer(format(Sys.Date(), "%Y"))),
    top = 20, min_records = 100) {
  .epibib_need_ggplot()
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  data <- data[!is.na(data$MESH), c("PY", "MESH")]
  per_year <- table(data$PY)
  keep_years <- as.integer(names(per_year)[per_year >= min_records])
  data <- data[data$PY %in% keep_years, ]
  if (!nrow(data)) stop("Not enough MeSH-indexed references to plot.", call. = FALSE)
  long <- unique(.epibib_explode(data, "MESH"))
  long <- long[!long$value %in% .epibib_mesh_generic, ]
  terms <- names(utils::head(sort(table(long$value), decreasing = TRUE), top))
  long <- long[long$value %in% terms, ]

  grid <- expand.grid(term = terms, year = sort(keep_years), stringsAsFactors = FALSE)
  hits <- table(factor(long$value, terms), factor(long$PY, sort(keep_years)))
  grid$n <- as.integer(hits[cbind(grid$term, as.character(grid$year))])
  grid$share <- 100 * grid$n / as.integer(per_year[as.character(grid$year)])

  slope <- vapply(terms, function(t) {
    g <- grid[grid$term == t, ]
    if (nrow(g) < 3) return(NA_real_)
    unname(stats::coef(stats::lm(share ~ year, data = g))[2])
  }, numeric(1))
  slope_txt <- sprintf("%+.1f", round(slope, 1) + 0)  # + 0 turns -0 into 0
  slope_txt[slope_txt == "+0.0"] <- "0.0"
  lab <- ifelse(is.na(slope), terms, sprintf("%s  (%s pp/yr)", terms, slope_txt))
  order <- terms[order(slope, decreasing = FALSE, na.last = FALSE)]
  grid$term_label <- factor(lab[match(grid$term, terms)], levels = lab[match(order, terms)])
  grid$slope <- slope[grid$term]

  pal <- .epibib_col
  ggplot2::ggplot(grid, ggplot2::aes(factor(.data$year), .data$term_label, fill = .data$share)) +
    ggplot2::geom_tile(colour = pal$surface, linewidth = 0.6) +
    ggplot2::scale_fill_gradientn(colours = pal$ramp, name = "Share of the year's references (%)",
                                  guide = ggplot2::guide_colourbar(barwidth = 12, barheight = 0.5)) +
    ggplot2::labs(
      title = "Coronavirus research topics over time (MeSH)",
      subtitle = sprintf(
        "Top %d MeSH terms among %s indexed references, %d-%d  \u00b7  sorted by linear trend (percentage points per year)",
        length(terms), .fmt(nrow(data)), min(keep_years), max(keep_years)),
      x = NULL, y = NULL,
      caption = paste0(if (this_year %in% keep_years) sprintf("%d: year to date. ", this_year),
                       .epibib_caption())
    ) +
    theme_epibib() +
    ggplot2::theme(panel.grid.major = ggplot2::element_blank(), axis.line.x = ggplot2::element_blank())
}

# ---- journals ----------------------------------------------------------------

#' Top journals in coronavirus research
#'
#' @description Where is coronavirus research published? Ranks journals by
#'   number of references and reports how concentrated publication is: the
#'   number of journals, the share of the top journals and how many journals
#'   publish half of all references.
#'
#' @param data Data frame from an EpiBibR function. Defaults to 2020 onwards.
#' @param top Number of journals shown.
#'
#' @return A ggplot; its \code{$data} is the journal table.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_plot_journals(EpiBib_references(years = 2020:2022))
#' }
EpiBib_plot_journals <- function(
    data = EpiBib_references(years = 2020:as.integer(format(Sys.Date(), "%Y"))),
    top = 15) {
  .epibib_need_ggplot()
  so <- data$SO[!is.na(data$SO) & nzchar(data$SO)]
  if (!length(so)) stop("No references with a journal.", call. = FALSE)
  tab <- sort(table(so), decreasing = TRUE)
  share <- as.numeric(tab) / length(so)
  half <- which(cumsum(share) >= 0.5)[1]
  out <- data.frame(journal = names(tab), n = as.integer(tab), share = share,
                    stringsAsFactors = FALSE)
  tab <- utils::head(out, top)
  # Long journal titles are shortened for the axis; the full title is in $data.
  short <- ifelse(nchar(tab$journal) > 45, paste0(substr(tab$journal, 1, 43), "\u2026"), tab$journal)
  tab$label_axis <- factor(short, levels = rev(unique(short)))
  tab$label <- sprintf("%s  (%.1f%%)", .fmt(tab$n), 100 * tab$share)
  pal <- .epibib_col
  ggplot2::ggplot(tab, ggplot2::aes(.data$n, .data$label_axis)) +
    ggplot2::geom_col(fill = pal$blue, width = 0.7) +
    ggplot2::geom_text(ggplot2::aes(label = .data$label), hjust = -0.1, size = 3.1,
                       colour = pal$ink2) +
    ggplot2::scale_x_continuous(labels = .fmt,
                                expand = ggplot2::expansion(mult = c(0, 0.25))) +
    ggplot2::labs(
      title = "Where coronavirus research is published",
      subtitle = sprintf(
        "%s journals  \u00b7  top %d = %.1f%% of references  \u00b7  half of all references in %s journals",
        .fmt(nrow(out)), nrow(tab), 100 * sum(tab$share), .fmt(half)),
      x = "References", y = NULL, caption = .epibib_caption()
    ) +
    theme_epibib() +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank(),
                   axis.line.x = ggplot2::element_blank())
}

# ---- country trends ------------------------------------------------------------

#' Country shares of coronavirus research over time
#'
#' @description How does each country's weight in coronavirus research change?
#'   Plots, for the leading countries, their share of each year's references
#'   with a known first-author country, and reports the largest gain and loss
#'   between the first and the last full year.
#'
#' @param data Data frame from an EpiBibR function. Defaults to 2003 onwards.
#' @param countries Countries to show (as in \code{AU_CO}, e.g.
#'   \code{c("USA", "CHINA")}). By default, the five largest producers.
#' @param min_records Years with fewer references with a known country are left
#'   out.
#'
#' @return A ggplot; its \code{$data} is the country-by-year table.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_plot_country_trends(EpiBib_references(years = 2010:2025))
#' }
EpiBib_plot_country_trends <- function(
    data = EpiBib_references(years = 2003:as.integer(format(Sys.Date(), "%Y"))),
    countries = NULL, min_records = 300) {
  .epibib_need_ggplot()
  d <- data[!is.na(data$AU_CO) & !is.na(data$PY), c("PY", "AU_CO")]
  totals <- table(d$PY)
  keep_years <- as.integer(names(totals)[totals >= min_records])
  d <- d[d$PY %in% keep_years, ]
  if (!nrow(d)) stop("Not enough references with a known country.", call. = FALSE)
  if (is.null(countries)) {
    countries <- names(utils::head(sort(table(d$AU_CO), decreasing = TRUE), 5))
  }
  countries <- toupper(countries)
  if (length(countries) > 8) stop("Show at most 8 countries.", call. = FALSE)
  grid <- expand.grid(year = sort(keep_years), country = countries, stringsAsFactors = FALSE)
  counts <- table(factor(d$PY, levels = sort(keep_years)), factor(d$AU_CO, levels = countries))
  grid$n <- as.integer(counts[cbind(as.character(grid$year), grid$country)])
  grid$total <- as.integer(totals[as.character(grid$year)])
  grid$share <- grid$n / grid$total
  grid$country <- factor(grid$country, levels = countries)

  this_year <- as.integer(format(Sys.Date(), "%Y"))
  full_years <- setdiff(sort(keep_years), this_year)
  first <- min(full_years); last <- max(full_years)
  delta <- sapply(countries, function(cn) {
    100 * (grid$share[grid$country == cn & grid$year == last] -
           grid$share[grid$country == cn & grid$year == first])
  })
  up <- which.max(delta); down <- which.min(delta)
  stats <- sprintf("%d-%d: largest gain %s (%+.1f pp), largest loss %s (%+.1f pp)",
                   first, last, countries[up], delta[up], countries[down], delta[down])

  slots <- c("#2a78d6", "#eb6834", "#1baf7a", "#eda100", "#e87ba4", "#008300",
             "#6250d6", "#e34948")[seq_along(countries)]
  # End labels, spaced so that they do not overlap.
  ends <- grid[grid$year == max(grid$year), ]
  ends <- ends[order(ends$share), ]
  gap <- 0.045 * max(grid$share, na.rm = TRUE)
  ends$y <- ends$share
  for (i in seq_len(nrow(ends))[-1]) ends$y[i] <- max(ends$y[i], ends$y[i - 1] + gap)
  pal <- .epibib_col
  ggplot2::ggplot(grid, ggplot2::aes(.data$year, .data$share, colour = .data$country)) +
    ggplot2::geom_line(linewidth = 0.7) +
    ggplot2::geom_point(size = 1.4) +
    ggplot2::geom_text(data = ends, ggplot2::aes(y = .data$y, label = .data$country),
                       hjust = 0, nudge_x = 0.4, size = 3.1, colour = pal$ink2,
                       show.legend = FALSE) +
    ggplot2::coord_cartesian(clip = "off") +
    ggplot2::scale_colour_manual(values = stats::setNames(slots, countries), name = NULL) +
    ggplot2::scale_y_continuous(labels = function(x) paste0(100 * x, "%")) +
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.02, 0.02))) +
    ggplot2::labs(
      title = "Country shares of coronavirus research",
      subtitle = stats,
      x = NULL, y = "Share of the year's references (known country)",
      caption = paste0(if (this_year %in% keep_years) sprintf("%d: year to date. ", this_year),
                       sprintf("Years with fewer than %s references with a known country are left out.\n",
                               .fmt(min_records)), .epibib_caption())
    ) +
    theme_epibib() +
    ggplot2::theme(plot.margin = ggplot2::margin(12, 110, 10, 12))
}
