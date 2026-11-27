#' Prepare references for bibliometrix
#'
#' @description Adapts a data frame of EpiBibR references to the conventions
#'   of the \pkg{bibliometrix} package. In bibliometrix, the \code{ID} column
#'   holds keywords (for PubMed, the MeSH terms), while EpiBibR stores the
#'   PubMed ID there. This function:
#'   \itemize{
#'     \item moves the PubMed ID to a \code{PMID} column (it is also in
#'       \code{UT});
#'     \item puts the MeSH terms in \code{ID}, optionally without the check
#'       tags (e.g. HUMANS, FEMALE) and the terms that restate the search
#'       (e.g. COVID-19, SARS-COV-2), which appear in most records and hide
#'       the topics;
#'     \item adds the short reference label \code{SR} ("FIRST AUTHOR, YEAR,
#'       JOURNAL") that bibliometrix uses to name documents.
#'   }
#'
#' @param data Data frame from an EpiBibR function.
#' @param drop_generic If \code{TRUE} (the default), leave the check tags and
#'   the search terms out of \code{ID}.
#' @param drop_terms Other MeSH terms to leave out of \code{ID}.
#'
#' @return \code{data}, ready for bibliometrix functions such as
#'   \code{biblioAnalysis()}, \code{biblioNetwork()} or \code{thematicMap()}.
#' @export
#'
#' @examples
#' \donttest{
#' M <- EpiBib_to_bibliometrix(EpiBib_title("long covid", years = 2021))
#' head(M$ID)
#' }
EpiBib_to_bibliometrix <- function(data, drop_generic = TRUE, drop_terms = NULL) {
  if ("PMID" %in% names(data)) return(data)
  drop <- toupper(c(if (drop_generic) .epibib_mesh_generic, drop_terms))
  data$PMID <- data$ID
  data$ID <- vapply(strsplit(ifelse(is.na(data$MESH), "", data$MESH), ";", fixed = TRUE),
                    function(v) {
                      v <- setdiff(trimws(v), c(drop, ""))
                      if (length(v)) paste(v, collapse = ";") else NA_character_
                    }, character(1))
  first_au <- sub(";.*", "", data$AU)
  sr <- paste(first_au, data$PY, data$J9, sep = ", ")
  data$SR <- make.unique(sr, sep = "-")
  data$SR_FULL <- sr
  data
}
