#' Write the citation for a methods section
#'
#' @description Returns a sentence, ready to paste into the methods section of
#'   a paper, that credits PubMed and cites the two articles on EpiBibR:
#'   \itemize{
#'     \item Warin, T. (2020). Global Research on Coronaviruses: An R Package.
#'       \emph{Journal of Medical Internet Research}, 22(8), e19615.
#'     \item Warin, T. (2021). Global Research on Coronaviruses: Metadata-Based
#'       Analysis for Public Health Policies. \emph{JMIR Medical Informatics},
#'       9(11), e31510.
#'   }
#'   Given the data you analysed, the sentence also gives the number of
#'   references, the years they cover and the date of the EpiBibR data.
#'
#'   In R Markdown or Quarto, write the sentence inline
#'   (\code{`r EpiBib_cite(data, bib = "references.bib", markdown = TRUE)`}):
#'   it updates with your data, and the two articles are added to your
#'   reference list.
#'
#' @param data Optional data frame from an EpiBibR function: the references
#'   you analysed.
#' @param bib Optional path to a BibTeX file. The two articles are added to
#'   it (keys \code{warin2020} and \code{warin2021}) unless they are already
#'   there; the file is created if needed. Nothing else in the file is changed.
#' @param markdown If \code{TRUE}, cite the articles with Pandoc citation keys
#'   (\code{[@warin2020; @warin2021]}), which R Markdown and Quarto turn into
#'   citations in your reference style. Use with \code{bib}.
#'
#' @return The sentence, as a character string.
#' @export
#'
#' @examples
#' EpiBib_cite()
#' \donttest{
#' EpiBib_cite(EpiBib_title("long covid", years = 2021))
#' }
EpiBib_cite <- function(data = NULL, bib = NULL, markdown = FALSE) {
  refs <- if (markdown) "[@warin2020; @warin2021]" else "(Warin, 2020, 2021)"
  version <- as.character(utils::packageVersion("EpiBibR"))
  text <- paste0(
    "Bibliographic data were retrieved from PubMed, courtesy of the U.S. ",
    "National Library of Medicine, with the EpiBibR R package, version ",
    version, " ", refs, "."
  )
  if (!is.null(data)) {
    years <- suppressWarnings(as.integer(data$PY))
    years <- years[!is.na(years)]
    m <- tryCatch(.epibib_manifest(), error = function(e) NULL)
    as_of <- if (!is.null(m) && length(years)) {
      max(m$updated[m$year %in% years])
    } else if (!is.null(m)) max(m$updated)
    span <- if (!length(years)) ""
            else if (min(years) == max(years)) paste0(" published in ", min(years))
            else paste0(" published from ", min(years), " to ", max(years))
    text <- paste0(
      text, " The analysis covers ", format(nrow(data), big.mark = ","),
      " references", span,
      if (length(as_of) && !is.na(as_of)) paste0(" (EpiBibR data as of ", as_of, ")"),
      "."
    )
  }
  if (!is.null(bib)) .epibib_write_bib(bib)
  structure(text, class = c("epibib_cite", "character"))
}

#' @export
print.epibib_cite <- function(x, ...) {
  cat(strwrap(unclass(x)), sep = "\n")
  invisible(x)
}

# Adds the two articles to a BibTeX file, skipping keys already present.
.epibib_write_bib <- function(path) {
  entries <- utils::readCitationFile(
    system.file("CITATION", package = "EpiBibR"),
    meta = list(Encoding = "UTF-8")
  )
  keys <- vapply(unclass(entries), function(e) {
    k <- attr(e, "key")
    if (is.null(k)) "" else k
  }, character(1))
  entries <- entries[keys %in% c("warin2020", "warin2021")]
  existing <- if (file.exists(path)) readLines(path, warn = FALSE) else character()
  new <- vapply(unclass(entries), function(e) attr(e, "key"), character(1))
  new <- new[!vapply(new, function(k) {
    any(grepl(paste0("^\\s*@\\w+\\s*\\{\\s*", k, "\\s*,"), existing))
  }, logical(1))]
  if (length(new)) {
    keep <- entries[vapply(unclass(entries), function(e) attr(e, "key") %in% new,
                           logical(1))]
    out <- unlist(lapply(seq_along(keep), function(i) c(sub("\\s+$", "", as.character(utils::toBibtex(keep[i]))), "")))
    cat(c(if (length(existing)) "", out), file = path, sep = "\n", append = TRUE)
  }
  invisible(path)
}
