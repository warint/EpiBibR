# Functions from EpiBibR 0.1.0, kept so that existing code keeps working. They
# now use the PubMed data of EpiBibR 0.4.0 (see EpiBib_references()).

#' Search with several criteria (EpiBibR 0.1.0)
#'
#' @description Searches the references with several criteria at once (from
#'   EpiBibR 0.1.0). Empty arguments are ignored; with no argument, every
#'   reference is returned. The \code{EpiBib_*} functions do the same for
#'   one criterion each.
#'
#' @param author The name of an author.
#' @param year Publication year(s), e.g. \code{"2020"} or \code{2020:2021}.
#'   Empty for every year.
#' @param country Country of the first author's affiliation.
#' @param title Keyword in the title.
#' @param source Name of the journal.
#' @param abstract Keyword in the title or abstract, searched live on PubMed
#'   (see \code{\link{EpiBib_abstract}}).
#'
#' @return Data frame with the matching references.
#' @export
#'
#' @examples
#' \donttest{
#' df <- epibibr_data(author = "Colson", year = "2020")
#' }
epibibr_data <- function(author = "", year = "", country = "", title = "",
                         source = "", abstract = "") {
  given <- function(x) length(x) && !all(is.na(x)) && any(nzchar(x))
  years <- if (given(year)) as.integer(year) else "all"
  if (given(abstract)) {
    data <- EpiBib_abstract(abstract, years = years)
  } else {
    data <- .epibib_data(years)
  }
  if (given(author)) data <- .epibib_filter(data, "AU", author)
  if (given(country)) data <- .epibib_filter(data, "AU_CO", country)
  if (given(title)) data <- .epibib_filter(data, "TI", title)
  if (given(source)) data <- .epibib_filter(data, "SO", source)
  rownames(data) <- NULL
  data
}

#' Preset charts (EpiBibR 0.1.0)
#'
#' @description Preset charts from EpiBibR 0.1.0, on all years: references per
#'   year (\code{"line_1"}, now \code{\link{EpiBib_plot_growth}}), most
#'   productive authors (\code{"bar_1"}) and most productive countries
#'   (\code{"bar_2"}, now \code{\link{EpiBib_plot_countries}}).
#'
#' @param chart \code{"line_1"}, \code{"bar_1"} or \code{"bar_2"}.
#' @param title If \code{FALSE}, the chart has no title.
#'
#' @return A ggplot.
#' @export
#'
#' @examples
#' \donttest{
#' epibibr_visual(chart = "line_1")
#' }
epibibr_visual <- function(chart = "line_1", title = TRUE) {
  chart <- match.arg(chart, c("line_1", "bar_1", "bar_2"))
  p <- switch(chart,
    line_1 = EpiBib_plot_growth(),
    bar_1 = .epibib_plot_authors(EpiBib_references(years = "all")),
    bar_2 = EpiBib_plot_countries()
  )
  if (!isTRUE(title)) p <- p + ggplot2::labs(title = NULL, subtitle = NULL)
  p
}

# Most productive authors: references per author (every author of a reference
# counts it once).
.epibib_plot_authors <- function(data, top = 10) {
  .epibib_need_ggplot()
  au <- .epibib_explode(data, "AU")
  au <- au[!is.na(au$value) & nzchar(au$value), ]
  au <- unique(au[c("row", "value")])
  tab <- utils::head(sort(table(au$value), decreasing = TRUE), top)
  tab <- data.frame(author = names(tab), n = as.integer(tab), stringsAsFactors = FALSE)
  tab$author <- factor(tab$author, levels = rev(tab$author))
  pal <- .epibib_col
  ggplot2::ggplot(tab, ggplot2::aes(.data$n, .data$author)) +
    ggplot2::geom_col(fill = pal$blue, width = 0.7) +
    ggplot2::geom_text(ggplot2::aes(label = .fmt(.data$n)), hjust = -0.2,
                       size = 3.1, colour = pal$ink2) +
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0, 0.12))) +
    ggplot2::labs(
      title = "Most productive authors in coronavirus research",
      subtitle = sprintf(paste0("%s references, %d-%d  \u00b7  names as indexed by PubMed ",
                                "(surname + initials), so namesakes are counted together"),
                         .fmt(nrow(data)), min(data$PY, na.rm = TRUE),
                         max(data$PY, na.rm = TRUE)),
      x = "References", y = NULL, caption = .epibib_caption()
    ) +
    theme_epibib() +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank(),
                   axis.line.x = ggplot2::element_blank())
}
