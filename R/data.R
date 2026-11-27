# Data access: lazy download from GitHub Releases, cached on disk and in memory.

.epibib_env <- new.env(parent = emptyenv())

.epibib_default_url <- paste0(
  "https://github.com/CIRANO-Research-Center/EpiBibR/releases/download/",
  "data-v1/covid19_pubmed.csv.gz"
)

# The download URL can be overridden with options(EpiBibR.data_url = "...").
.epibib_url <- function() {
  getOption("EpiBibR.data_url", .epibib_default_url)
}

.epibib_cache_file <- function() {
  file.path(tools::R_user_dir("EpiBibR", which = "cache"), "covid19_pubmed.csv.gz")
}

.epibib_download <- function(dest) {
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(fileext = ".csv.gz", tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)
  url <- .epibib_url()
  message("EpiBibR: downloading bibliographic data from ", url)
  tryCatch(
    curl::curl_download(url, tmp, quiet = TRUE),
    error = function(e) {
      stop(
        "EpiBibR could not download its data from ", url, "\n",
        "Reason: ", conditionMessage(e), "\n",
        "Check your internet connection and try again.",
        call. = FALSE
      )
    }
  )
  file.rename(tmp, dest)
  invisible(dest)
}

# Returns the bibliographic data frame, downloading it on first use.
.epibib_data <- function(refresh = FALSE) {
  if (!refresh && !is.null(.epibib_env$data)) {
    return(.epibib_env$data)
  }
  cache <- .epibib_cache_file()
  if (refresh || !file.exists(cache)) {
    .epibib_download(cache)
  }
  data <- utils::read.csv(cache, stringsAsFactors = FALSE, encoding = "UTF-8")
  .epibib_env$data <- data
  data
}

#' EpiBib_clear_cache
#'
#' @description Deletes the EpiBibR data cached on disk and in memory. The
#'   data will be downloaded again the next time a function needs it.
#'
#' @return Invisibly, the path of the deleted cache file.
#' @export
#'
#' @examples
#' \dontrun{
#' EpiBib_clear_cache()
#' }
EpiBib_clear_cache <- function() {
  cache <- .epibib_cache_file()
  if (file.exists(cache)) unlink(cache)
  .epibib_env$data <- NULL
  invisible(cache)
}
