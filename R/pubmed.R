# Live queries to PubMed (NCBI E-utilities). Abstracts may be protected by
# publisher copyright, so EpiBibR does not redistribute them: they are searched
# and retrieved directly from PubMed by the user.

.pubmed_query <- paste(
  '"COVID-19" OR Coronavirus OR "Corona virus" OR "2019-nCoV" OR "SARS-CoV"',
  'OR "MERS-CoV" OR "Severe Acute Respiratory Syndrome"',
  'OR "Middle East Respiratory Syndrome"'
)

.pubmed_post <- function(endpoint, params) {
  params$tool <- "EpiBibR"
  key <- Sys.getenv("NCBI_API_KEY")
  if (nzchar(key)) params$api_key <- key
  gap <- if (nzchar(key)) 0.11 else 0.35
  body <- paste(names(params), vapply(params, curl::curl_escape, ""),
                sep = "=", collapse = "&")
  url <- paste0("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/", endpoint)
  for (attempt in 1:5) {
    wait <- gap - (as.numeric(Sys.time()) - .epibib_env$last_call %||% 0)
    if (wait > 0) Sys.sleep(wait)
    .epibib_env$last_call <- as.numeric(Sys.time())
    h <- curl::new_handle(postfields = body, timeout = 120)
    res <- tryCatch(curl::curl_fetch_memory(url, handle = h), error = function(e) NULL)
    if (!is.null(res) && res$status_code == 200) {
      txt <- rawToChar(res$content)
      Encoding(txt) <- "UTF-8"
      return(txt)
    }
    Sys.sleep(2^attempt)
  }
  stop("PubMed did not respond. Check your internet connection and try again.",
       call. = FALSE)
}

`%||%` <- function(x, y) if (is.null(x)) y else x

# PubMed IDs matching `term` within the EpiBibR query, split by date so that
# each request stays under PubMed's 10,000-result limit.
.pubmed_ids <- function(term, from, to) {
  search <- function(from, to, count_only) {
    txt <- .pubmed_post("esearch.fcgi", list(
      db = "pubmed", term = sprintf("(%s) AND (%s)", .pubmed_query, term),
      datetype = "pdat", mindate = format(from, "%Y/%m/%d"),
      maxdate = format(to, "%Y/%m/%d"), retmax = if (count_only) 0 else 9999
    ))
    doc <- xml2::read_xml(txt)
    if (count_only) {
      return(as.integer(xml2::xml_text(xml2::xml_find_first(doc, "/eSearchResult/Count"))))
    }
    xml2::xml_text(xml2::xml_find_all(doc, "/eSearchResult/IdList/Id"))
  }
  n <- search(from, to, TRUE)
  if (n == 0) return(character())
  if (n <= 9999) return(search(from, to, FALSE))
  if (from == to) {
    warning("More than 9,999 matches on ", from, "; only the first 9,999 are used.",
            call. = FALSE)
    return(search(from, to, FALSE))
  }
  mid <- from + floor(as.numeric(to - from) / 2)
  c(.pubmed_ids(term, from, mid), .pubmed_ids(term, mid + 1, to))
}

#' Search titles and abstracts live on PubMed
#'
#' @description Searches references by keywords in the title or abstract. The
#'   search runs live on PubMed (field \code{[tiab]}), because abstracts are not
#'   redistributed with EpiBibR (they may be protected by publisher copyright).
#'   Use \code{\link{EpiBib_add_abstracts}} to retrieve the abstract texts.
#'
#' @param abstract Keyword(s) in the title or abstract, in PubMed syntax, e.g.
#'   \code{"vaccine"} or \code{"long covid"}.
#' @inheritParams EpiBib_references
#'
#' @return Data frame with the matching references.
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_abstract("vaccine hesitancy", years = 2021)
#' }
EpiBib_abstract <- function(abstract, years = NULL) {
  data <- .epibib_data(years)
  if (missing(abstract) || is.null(abstract) || !nrow(data)) return(data)
  rng <- range(data$PY)
  # pdat also matches online-first dates, so search one year either side and
  # keep the references of the selected years.
  ids <- .pubmed_ids(sprintf("%s[tiab]", abstract),
                     as.Date(sprintf("%d-01-01", rng[1] - 1)),
                     as.Date(sprintf("%d-12-31", rng[2] + 1)))
  data[data$ID %in% as.integer(ids), , drop = FALSE]
}

#' Add abstracts from PubMed to references
#'
#' @description Adds the abstracts (column \code{AB}) to a set of references by
#'   retrieving them live from PubMed. Abstracts may be protected by
#'   copyright: use them for your own research and do not redistribute them.
#'
#' @param data A data frame returned by an EpiBibR function.
#'
#' @return \code{data} with an \code{AB} column (upper case, as the other
#'   columns; \code{NA} when PubMed has no abstract).
#' @export
#'
#' @examples
#' \donttest{
#' df <- EpiBib_add_abstracts(EpiBib_author("Colson", years = 2020))
#' }
EpiBib_add_abstracts <- function(data) {
  ids <- unique(data$ID)
  if (length(ids) > 5000) {
    message("EpiBibR: retrieving ", length(ids), " abstracts from PubMed; this ",
            "takes about ", ceiling(length(ids) / 200 * 0.6 / 60), " minutes.")
  }
  batches <- split(ids, ceiling(seq_along(ids) / 200))
  ab <- unlist(lapply(batches, function(b) {
    doc <- xml2::read_xml(.pubmed_post("efetch.fcgi", list(
      db = "pubmed", retmode = "xml", id = paste(b, collapse = ",")
    )), options = c("NOBLANKS", "HUGE"))
    art <- xml2::xml_find_all(doc, "//PubmedArticle")
    pmid <- xml2::xml_text(xml2::xml_find_first(art, "./MedlineCitation/PMID"))
    txt <- vapply(art, function(a) {
      v <- xml2::xml_text(xml2::xml_find_all(a, "./MedlineCitation/Article/Abstract/AbstractText"))
      if (length(v)) toupper(paste(v, collapse = " ")) else NA_character_
    }, character(1))
    stats::setNames(txt, pmid)
  }), use.names = TRUE)
  names(ab) <- sub("^[0-9]+\\.", "", names(ab))
  data$AB <- unname(ab[as.character(data$ID)])
  data
}
