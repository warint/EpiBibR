# Search functions. Each one works on the years selected with `years`:
#   NULL (default) = the current year, "all" = every year, or e.g. 2020:2022.

# Keeps the rows of `data` whose column `col` contains `pattern`.
.epibib_filter <- function(data, col, pattern) {
  if (is.null(pattern)) return(data)
  data[grepl(pattern, data[[col]], ignore.case = TRUE), , drop = FALSE]
}

#' Load the references for selected years
#'
#' @description Retrieves the bibliographic data frame for the selected years.
#'
#' @param years Publication years to use: \code{NULL} (the default) for the
#'   current year, \code{"all"} for every year, or a vector such as
#'   \code{2020:2022}. See \code{\link{EpiBib_years}} for what is available.
#' @param refresh If \code{TRUE}, download the data again even if a cached
#'   copy exists.
#'
#' @return The bibliographic data frame.
#' @export
#'
#' @examples
#' \donttest{
#' EpiBib_data <- EpiBib_references()
#' EpiBib_2020 <- EpiBib_references(years = 2020)
#' }
EpiBib_references <- function(years = NULL, refresh = FALSE) {
  .epibib_data(years = years, refresh = refresh)
}

#' Search references by author
#'
#' @description Searches references by author name.
#'
#' @param author The name of the author.
#' @inheritParams EpiBib_references
#'
#' @return Data frame with the references from the selected author.
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_author("Yang")
#' df <- EpiBib_author("Colson", years = "all")
#' }
EpiBib_author <- function(author = NULL, years = NULL) {
  .epibib_filter(.epibib_data(years), "AU", author)
}

#' Search references by the first author's country
#'
#' @description Searches references by the country of the first author's
#'   affiliation, e.g. \code{"CANADA"}, \code{"USA"} or \code{"UNITED KINGDOM"}.
#'
#' @param country The name of the country.
#' @inheritParams EpiBib_references
#'
#' @return Data frame with the references from the selected country.
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_country("Canada")
#' df <- EpiBib_country("china", years = 2020:2021)
#' }
EpiBib_country <- function(country = NULL, years = NULL) {
  .epibib_filter(.epibib_data(years), "AU_CO", country)
}

#' Search references by keywords in the title
#'
#' @description Searches references by keywords in the title.
#'
#' @param title Keyword in the title.
#' @inheritParams EpiBib_references
#'
#' @return Data frame with the references whose title contains the keyword.
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_title("pandemic")
#' df <- EpiBib_title("long covid", years = 2021:2023)
#' }
EpiBib_title <- function(title = NULL, years = NULL) {
  .epibib_filter(.epibib_data(years), "TI", title)
}

#' Load the references of given years
#'
#' @description Retrieves all references published in the given year(s).
#'
#' @param year One or more years, e.g. \code{2020} or \code{2020:2022}.
#'   Defaults to the current year.
#'
#' @return Data frame with the references from the selected year(s).
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_year(2003)
#' }
EpiBib_year <- function(year = NULL) {
  .epibib_data(years = year)
}

#' Search references by journal
#'
#' @description Searches references by journal (full title, e.g.
#'   \code{"LANCET"}).
#'
#' @param source The name of the source.
#' @inheritParams EpiBib_references
#'
#' @return Data frame with the references from the selected source.
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_source("lancet")
#' }
EpiBib_source <- function(source = NULL, years = NULL) {
  .epibib_filter(.epibib_data(years), "SO", source)
}

#' Search references by author and year
#'
#' @description Searches references by author and year.
#'
#' @param author The name of the author.
#' @param year One or more years. Defaults to the current year.
#'
#' @return Data frame with the references from the selected author and year(s).
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_AU_YE(author = "yang", year = 2020)
#' }
EpiBib_AU_YE <- function(author = NULL, year = NULL) {
  .epibib_filter(.epibib_data(years = year), "AU", author)
}
