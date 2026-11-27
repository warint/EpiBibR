#!/usr/bin/env Rscript
# Builds the EpiBibR data files from PubMed (NCBI E-utilities).
#
# Data: Courtesy of the U.S. National Library of Medicine. Citation data only:
# abstracts are not included because they may be protected by copyright.
#
# Output (in --out):
#   pubmed_<YEAR>.rds   one data frame per publication year (bibliometrix-style columns)
#   manifest.csv        year, records, file, md5, size, updated
#
# Usage:
#   Rscript data-raw/build_data.R                 # rebuild previous + current year (and later)
#   Rscript data-raw/build_data.R --full          # rebuild every year
#   Rscript data-raw/build_data.R --from 2003 --to 2003/12/31 --out /tmp/x   # test slice
#
# Set NCBI_API_KEY in the environment to raise the rate limit from 3 to 10 requests/s.
# Requires: curl, xml2, data.table.

suppressPackageStartupMessages({
  library(curl)
  library(xml2)
  library(data.table)
})

# ---- arguments ---------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
arg_value <- function(name, default) {
  i <- match(name, args)
  if (is.na(i)) default else args[i + 1]
}
full      <- "--full" %in% args
this_year <- as.integer(format(Sys.Date(), "%Y"))
from_year <- if (full) 1800L else as.integer(arg_value("--from", this_year - 1L))
to_date   <- arg_value("--to", "3000/12/31")
out_dir   <- arg_value("--out", "data-build")
release_base <- arg_value(
  "--release",
  "https://github.com/CIRANO-Research-Center/EpiBibR/releases/download/data/"
)

work_dir <- file.path(out_dir, "work")
dir.create(work_dir, recursive = TRUE, showWarnings = FALSE)

QUERY <- paste(
  '"COVID-19" OR Coronavirus OR "Corona virus" OR "2019-nCoV" OR "SARS-CoV"',
  'OR "MERS-CoV" OR "Severe Acute Respiratory Syndrome"',
  'OR "Middle East Respiratory Syndrome"'
)
EUTILS   <- "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"
API_KEY  <- Sys.getenv("NCBI_API_KEY")
MIN_GAP  <- if (nzchar(API_KEY)) 0.11 else 0.35   # seconds between requests
BATCH    <- 400L                                   # records per efetch
ESEARCH_MAX <- 9999L                               # PubMed esearch hard limit

log_msg <- function(...) cat(format(Sys.time(), "%H:%M:%S"), ..., "\n")

# ---- HTTP with rate limiting and retries -------------------------------------

.last_call <- 0
eutils_post <- function(endpoint, params) {
  params$tool <- "EpiBibR"
  if (nzchar(API_KEY)) params$api_key <- API_KEY
  body <- paste(names(params), vapply(params, curl_escape, ""), sep = "=", collapse = "&")
  for (attempt in 1:6) {
    wait <- MIN_GAP - (as.numeric(Sys.time()) - .last_call)
    if (wait > 0) Sys.sleep(wait)
    .last_call <<- as.numeric(Sys.time())
    h <- new_handle(postfields = body, timeout = 300, connecttimeout = 30)
    res <- tryCatch(curl_fetch_memory(paste0(EUTILS, endpoint), handle = h),
                    error = function(e) NULL)
    if (!is.null(res) && res$status_code == 200) {
      txt <- rawToChar(res$content)
      Encoding(txt) <- "UTF-8"
      # NCBI sometimes returns 200 with an error payload
      if (!grepl("<ERROR>|\"error\"", substr(txt, 1, 2000))) return(txt)
    }
    Sys.sleep(min(60, 2^attempt))
  }
  stop("E-utilities request failed after retries: ", endpoint)
}

# ---- search: split date ranges until each holds < 10k records ----------------

# `day`: restrict to one publication day and split by Entrez date instead
# (datetype = "edat"). Needed because records that only carry a publication
# year are all indexed on 1 January, which can exceed the 10k limit.
esearch <- function(from, to, count_only = FALSE, datetype = "pdat", day = NULL) {
  term <- if (is.null(day)) QUERY else
    sprintf("(%s) AND %s[pdat]", QUERY, format(day, "%Y/%m/%d"))
  txt <- eutils_post("esearch.fcgi", list(
    db = "pubmed", term = term, datetype = datetype,
    mindate = format(from, "%Y/%m/%d"), maxdate = format(to, "%Y/%m/%d"),
    retmax = if (count_only) 0 else ESEARCH_MAX
  ))
  doc <- read_xml(txt)
  if (count_only) return(as.integer(xml_text(xml_find_first(doc, "/eSearchResult/Count"))))
  xml_text(xml_find_all(doc, "/eSearchResult/IdList/Id"))
}

collect_ids <- function(from, to, datetype = "pdat", day = NULL) {
  n <- esearch(from, to, count_only = TRUE, datetype = datetype, day = day)
  if (n == 0) return(character())
  if (n <= ESEARCH_MAX) return(esearch(from, to, datetype = datetype, day = day))
  if (from == to) {
    if (is.null(day)) {
      log_msg(n, "records on", format(from), "- splitting by Entrez date")
      return(collect_ids(as.Date("1800-01-01"), as.Date("3000-12-31"), "edat", from))
    }
    warning("More than ", ESEARCH_MAX, " records on ", from, "; keeping the first ", ESEARCH_MAX)
    return(esearch(from, to, datetype = datetype, day = day))
  }
  mid <- from + floor(as.numeric(to - from) / 2)
  c(collect_ids(from, mid, datetype, day), collect_ids(mid + 1, to, datetype, day))
}

# ---- parsing -----------------------------------------------------------------

COUNTRIES <- local({
  # pattern = canonical name; aliases map to the canonical name
  canon <- c(
    "AFGHANISTAN", "ALBANIA", "ALGERIA", "ANDORRA", "ANGOLA", "ARGENTINA", "ARMENIA",
    "AUSTRALIA", "AUSTRIA", "AZERBAIJAN", "BAHAMAS", "BAHRAIN", "BANGLADESH", "BARBADOS",
    "BELARUS", "BELGIUM", "BELIZE", "BENIN", "BHUTAN", "BOLIVIA", "BOSNIA AND HERZEGOVINA",
    "BOTSWANA", "BRAZIL", "BRUNEI", "BULGARIA", "BURKINA FASO", "BURUNDI", "CAMBODIA",
    "CAMEROON", "CANADA", "CAPE VERDE", "CENTRAL AFRICAN REPUBLIC", "CHAD", "CHILE", "CHINA",
    "COLOMBIA", "COMOROS", "CONGO", "COSTA RICA", "CROATIA", "CUBA", "CYPRUS",
    "CZECH REPUBLIC", "DENMARK", "DJIBOUTI", "DOMINICA", "DOMINICAN REPUBLIC", "ECUADOR",
    "EGYPT", "EL SALVADOR", "EQUATORIAL GUINEA", "ERITREA", "ESTONIA", "ESWATINI", "ETHIOPIA",
    "FIJI", "FINLAND", "FRANCE", "GABON", "GAMBIA", "GEORGIA", "GERMANY", "GHANA", "GREECE",
    "GRENADA", "GUATEMALA", "GUINEA", "GUINEA-BISSAU", "GUYANA", "HAITI", "HONDURAS",
    "HONG KONG", "HUNGARY", "ICELAND", "INDIA", "INDONESIA", "IRAN", "IRAQ", "IRELAND",
    "ISRAEL", "ITALY", "IVORY COAST", "JAMAICA", "JAPAN", "JORDAN", "KAZAKHSTAN", "KENYA",
    "KOSOVO", "KUWAIT", "KYRGYZSTAN", "LAOS", "LATVIA", "LEBANON", "LESOTHO", "LIBERIA",
    "LIBYA", "LIECHTENSTEIN", "LITHUANIA", "LUXEMBOURG", "MACAU", "MADAGASCAR", "MALAWI",
    "MALAYSIA", "MALDIVES", "MALI", "MALTA", "MAURITANIA", "MAURITIUS", "MEXICO", "MOLDOVA",
    "MONACO", "MONGOLIA", "MONTENEGRO", "MOROCCO", "MOZAMBIQUE", "MYANMAR", "NAMIBIA",
    "NEPAL", "NETHERLANDS", "NEW ZEALAND", "NICARAGUA", "NIGER", "NIGERIA", "NORTH KOREA",
    "NORTH MACEDONIA", "NORWAY", "OMAN", "PAKISTAN", "PALESTINE", "PANAMA",
    "PAPUA NEW GUINEA", "PARAGUAY", "PERU", "PHILIPPINES", "POLAND", "PORTUGAL",
    "PUERTO RICO", "QATAR", "ROMANIA", "RUSSIA", "RWANDA", "SAUDI ARABIA", "SENEGAL",
    "SERBIA", "SEYCHELLES", "SIERRA LEONE", "SINGAPORE", "SLOVAKIA", "SLOVENIA", "SOMALIA",
    "SOUTH AFRICA", "SOUTH KOREA", "SOUTH SUDAN", "SPAIN", "SRI LANKA", "SUDAN", "SURINAME",
    "SWEDEN", "SWITZERLAND", "SYRIA", "TAIWAN", "TAJIKISTAN", "TANZANIA", "THAILAND",
    "TIMOR-LESTE", "TOGO", "TRINIDAD AND TOBAGO", "TUNISIA", "TURKEY", "TURKMENISTAN",
    "UGANDA", "UKRAINE", "UNITED ARAB EMIRATES", "UNITED KINGDOM", "URUGUAY", "USA",
    "UZBEKISTAN", "VENEZUELA", "VIETNAM", "YEMEN", "ZAMBIA", "ZIMBABWE"
  )
  alias <- c(
    "UNITED STATES OF AMERICA" = "USA", "UNITED STATES" = "USA", "U\\.S\\.A\\.?" = "USA",
    "U\\.S\\." = "USA",
    "UK" = "UNITED KINGDOM", "U\\.K\\." = "UNITED KINGDOM", "ENGLAND" = "UNITED KINGDOM",
    "SCOTLAND" = "UNITED KINGDOM", "WALES" = "UNITED KINGDOM",
    "NORTHERN IRELAND" = "UNITED KINGDOM", "GREAT BRITAIN" = "UNITED KINGDOM",
    "P\\. ?R\\. CHINA" = "CHINA", "PEOPLE'S REPUBLIC OF CHINA" = "CHINA", "PRC" = "CHINA",
    "REPUBLIC OF KOREA" = "SOUTH KOREA", "KOREA" = "SOUTH KOREA",
    "DEMOCRATIC PEOPLE'S REPUBLIC OF KOREA" = "NORTH KOREA",
    "RUSSIAN FEDERATION" = "RUSSIA", "TURKIYE" = "TURKEY", "TÜRKIYE" = "TURKEY",
    "THE NETHERLANDS" = "NETHERLANDS", "HOLLAND" = "NETHERLANDS",
    "CZECHIA" = "CZECH REPUBLIC", "VIET NAM" = "VIETNAM",
    "CÔTE D'IVOIRE" = "IVORY COAST", "COTE D'IVOIRE" = "IVORY COAST",
    "DEMOCRATIC REPUBLIC OF (THE )?CONGO" = "DR CONGO", "DR CONGO" = "DR CONGO",
    "UAE" = "UNITED ARAB EMIRATES", "KINGDOM OF SAUDI ARABIA" = "SAUDI ARABIA",
    "ISLAMIC REPUBLIC OF IRAN" = "IRAN", "IRAN, ISLAMIC REPUBLIC OF" = "IRAN",
    "SWAZILAND" = "ESWATINI", "BURMA" = "MYANMAR", "MACAO" = "MACAU",
    "LAO PDR" = "LAOS", "SYRIAN ARAB REPUBLIC" = "SYRIA", "MACEDONIA" = "NORTH MACEDONIA",
    "BRASIL" = "BRAZIL", "ESPAÑA" = "SPAIN", "DEUTSCHLAND" = "GERMANY",
    "MÉXICO" = "MEXICO", "PERÚ" = "PERU", "STATE OF PALESTINE" = "PALESTINE",
    "EAST TIMOR" = "TIMOR-LESTE"
  )
  pat <- c(setNames(canon, canon), alias)
  data.frame(pattern = names(pat), country = unname(pat), stringsAsFactors = FALSE)
})

# Country of an affiliation = the country name whose match ends last
# (affiliations normally end with the country); ties go to the longer match.
affil_country <- function(aff) {
  aff <- toupper(sub("(?i)\\.?\\s*electronic address:.*$", "", aff, perl = TRUE))
  best_end <- rep(-1L, length(aff))
  best_len <- rep(-1L, length(aff))
  best     <- rep(NA_character_, length(aff))
  for (i in seq_len(nrow(COUNTRIES))) {
    m <- gregexpr(paste0("(?<![A-Z])", COUNTRIES$pattern[i], "(?![A-Z])"), aff, perl = TRUE)
    for (j in which(vapply(m, function(x) x[1] > 0, logical(1)))) {
      st  <- m[[j]]; len <- attr(m[[j]], "match.length")
      end <- max(st + len); l <- len[which.max(st + len)]
      if (end > best_end[j] || (end == best_end[j] && l > best_len[j])) {
        best_end[j] <- end; best_len[j] <- l; best[j] <- COUNTRIES$country[i]
      }
    }
  }
  # Fallback 1: US affiliations that give a state but not the country.
  miss <- is.na(best)
  best[miss & grepl(US_STATES, aff, perl = TRUE)] <- "USA"

  # Fallback 2: country-code domain of an e-mail address in the affiliation.
  miss <- is.na(best)
  tld  <- tolower(sub(".*@[^ ]*\\.([A-Z]{2})\\b.*", "\\1", aff[miss]))
  tld[!grepl("@", aff[miss])] <- NA
  best[miss] <- unname(CCTLD[tld])
  best
}

# State names anywhere, or a two-letter state code (optionally with ZIP) at the
# end of the affiliation. Georgia is left out: it is also a country.
US_STATES <- paste0(
  "(?<![A-Z])(ALABAMA|ALASKA|ARIZONA|ARKANSAS|CALIFORNIA|COLORADO|CONNECTICUT|DELAWARE|",
  "FLORIDA|HAWAII|IDAHO|ILLINOIS|INDIANA|IOWA|KANSAS|KENTUCKY|LOUISIANA|MAINE|MARYLAND|",
  "MASSACHUSETTS|MICHIGAN|MINNESOTA|MISSISSIPPI|MISSOURI|MONTANA|NEBRASKA|NEVADA|",
  "NEW HAMPSHIRE|NEW JERSEY|NEW MEXICO|NEW YORK|NORTH CAROLINA|NORTH DAKOTA|OHIO|OKLAHOMA|",
  "OREGON|PENNSYLVANIA|RHODE ISLAND|SOUTH CAROLINA|SOUTH DAKOTA|TENNESSEE|TEXAS|UTAH|",
  "VERMONT|VIRGINIA|WEST VIRGINIA|WISCONSIN|WYOMING|DISTRICT OF COLUMBIA)(?![A-Z])",
  "|, (AL|AK|AZ|AR|CA|CO|CT|DE|DC|FL|GA|HI|ID|IL|IN|IA|KS|KY|LA|ME|MD|MA|MI|MN|MS|MO|MT|",
  "NE|NV|NH|NJ|NM|NY|NC|ND|OH|OK|OR|PA|RI|SC|SD|TN|TX|UT|VT|VA|WA|WV|WI|WY)",
  "( [0-9]{5}(-[0-9]{4})?)?[.;]?\\s*$"
)

CCTLD <- c(
  ar = "ARGENTINA", at = "AUSTRIA", au = "AUSTRALIA", be = "BELGIUM", br = "BRAZIL",
  ca = "CANADA", ch = "SWITZERLAND", cl = "CHILE", cn = "CHINA", co = "COLOMBIA",
  cz = "CZECH REPUBLIC", de = "GERMANY", dk = "DENMARK", eg = "EGYPT", es = "SPAIN",
  fi = "FINLAND", fr = "FRANCE", gr = "GREECE", hk = "HONG KONG", hu = "HUNGARY",
  ie = "IRELAND", il = "ISRAEL", "in" = "INDIA", ir = "IRAN", it = "ITALY", jp = "JAPAN",
  kr = "SOUTH KOREA", mx = "MEXICO", my = "MALAYSIA", ng = "NIGERIA", nl = "NETHERLANDS",
  no = "NORWAY", nz = "NEW ZEALAND", pe = "PERU", pk = "PAKISTAN", pl = "POLAND",
  pt = "PORTUGAL", ro = "ROMANIA", ru = "RUSSIA", sa = "SAUDI ARABIA", se = "SWEDEN",
  sg = "SINGAPORE", th = "THAILAND", tr = "TURKEY", tw = "TAIWAN", uk = "UNITED KINGDOM",
  za = "SOUTH AFRICA"
)

first_text <- function(nodes, xpath) {
  out <- xml_text(xml_find_first(nodes, xpath))
  out[!nzchar(out)] <- NA_character_
  out
}

join_each <- function(nodes, fun, sep = ";") {
  vapply(nodes, function(n) {
    v <- fun(n)
    v <- v[!is.na(v) & nzchar(v)]
    if (length(v)) paste(v, collapse = sep) else NA_character_
  }, character(1))
}

parse_batch <- function(xml_txt) {
  doc <- read_xml(xml_txt, options = c("NOBLANKS", "HUGE"))
  art <- xml_find_all(doc, "/PubmedArticleSet/PubmedArticle")
  if (!length(art)) return(NULL)

  authors <- lapply(art, function(a) xml_find_all(a, "./MedlineCitation/Article/AuthorList/Author"))
  au <- vapply(authors, function(au) {
    if (!length(au)) return(NA_character_)
    nm <- ifelse(
      is.na(xml_find_first(au, "./LastName")),
      xml_text(xml_find_first(au, "./CollectiveName")),
      paste(xml_text(xml_find_first(au, "./LastName")),
            gsub("\\s|NA$", "", xml_text(xml_find_first(au, "./Initials"))))
    )
    paste(trimws(nm), collapse = ";")
  }, character(1))
  c1 <- vapply(authors, function(au) {
    if (!length(au)) return(NA_character_)
    aff <- xml_text(xml_find_first(au, "./AffiliationInfo/Affiliation"))
    if (all(is.na(aff))) NA_character_ else paste(ifelse(is.na(aff), "", aff), collapse = ";")
  }, character(1))
  rp <- vapply(authors, function(au) {
    aff <- xml_text(xml_find_all(au, "./AffiliationInfo/Affiliation"))
    if (length(aff)) aff[1] else NA_character_
  }, character(1))

  py <- first_text(art, "./MedlineCitation/Article/Journal/JournalIssue/PubDate/Year")
  md <- first_text(art, "./MedlineCitation/Article/Journal/JournalIssue/PubDate/MedlineDate")
  ad <- first_text(art, "./MedlineCitation/Article/ArticleDate/Year")
  pm <- first_text(art, "./PubmedData/History/PubMedPubDate[@PubStatus='pubmed']/Year")
  md_year <- ifelse(grepl("[0-9]{4}", md), sub("^[^0-9]*([0-9]{4}).*$", "\\1", md), NA)
  py <- ifelse(is.na(py), md_year, py)
  py <- ifelse(is.na(py), ad, py)
  py <- ifelse(is.na(py), pm, py)

  doi <- first_text(art, "./MedlineCitation/Article/ELocationID[@EIdType='doi']")
  doi2 <- first_text(art, "./PubmedData/ArticleIdList/ArticleId[@IdType='doi']")
  doi <- ifelse(is.na(doi), doi2, doi)

  pmid <- as.integer(first_text(art, "./MedlineCitation/PMID"))
  up <- function(x) toupper(x)

  data.table(
    AU    = up(au),
    TI    = up(first_text(art, "./MedlineCitation/Article/ArticleTitle")),
    # No abstracts: they may be under publisher copyright (NLM terms), so they
    # are not redistributed. EpiBib_abstract() searches them live on PubMed.
    PY    = as.integer(py),
    DT    = up(join_each(art, function(a) sort(xml_text(xml_find_all(a, "./MedlineCitation/Article/PublicationTypeList/PublicationType"))))),
    MESH  = up(join_each(art, function(a) xml_text(xml_find_all(a, "./MedlineCitation/MeshHeadingList/MeshHeading/DescriptorName")))),
    TC    = NA_integer_,
    SO    = up(first_text(art, "./MedlineCitation/Article/Journal/Title")),
    J9    = up(first_text(art, "./MedlineCitation/MedlineJournalInfo/MedlineTA")),
    JI    = up(first_text(art, "./MedlineCitation/Article/Journal/ISOAbbreviation")),
    DI    = up(doi),
    ISSN  = first_text(art, "./MedlineCitation/Article/Journal/ISSN"),
    VOL   = first_text(art, "./MedlineCitation/Article/Journal/JournalIssue/Volume"),
    ISSUE = first_text(art, "./MedlineCitation/Article/Journal/JournalIssue/Issue"),
    LT    = up(first_text(art, "./MedlineCitation/Article/Language")),
    C1    = up(c1),
    RP    = up(rp),
    ID    = pmid,
    DE    = up(join_each(art, function(a) xml_text(xml_find_all(a, "./MedlineCitation/KeywordList/Keyword")))),
    UT    = pmid,
    AU_CO = affil_country(ifelse(is.na(rp), "", rp)),
    DB    = "PUBMED"
  )
}

# ---- main --------------------------------------------------------------------

from <- as.Date(sprintf("%d-01-01", from_year))
to   <- as.Date(gsub("/", "-", to_date))

ids_file <- file.path(work_dir, sprintf("ids_%s_%s.rds", from, to))
if (file.exists(ids_file)) {
  ids <- readRDS(ids_file)
} else {
  log_msg("Searching PubMed", format(from), "to", format(to))
  ids <- sort(unique(collect_ids(from, to)))
  saveRDS(ids, ids_file)
}
log_msg(length(ids), "records to fetch")

# Resume-safe: skip records already fetched in earlier (interrupted) runs.
batch_files <- list.files(work_dir, "^batch_[0-9]+\\.rds$", full.names = TRUE)
done <- unlist(lapply(batch_files, function(f) {
  tryCatch(as.character(readRDS(f)$ID), error = function(e) {
    unlink(f)  # half-written file from an interrupted run
    character()
  })
}))
batch_files <- batch_files[file.exists(batch_files)]
todo <- setdiff(ids, done)
log_msg(length(todo), "of", length(ids), "records left to fetch")
next_no <- max(0L, as.integer(gsub("\\D", "", basename(batch_files))))
batches <- split(todo, ceiling(seq_along(todo) / BATCH))
for (b in seq_along(batches)) {
  xml_txt <- eutils_post("efetch.fcgi", list(db = "pubmed", retmode = "xml",
                                             id = paste(batches[[b]], collapse = ",")))
  next_no <- next_no + 1
  saveRDS(parse_batch(xml_txt), file.path(work_dir, sprintf("batch_%05d.rds", next_no)))
  if (b %% 25 == 0 || b == length(batches)) log_msg("fetched batch", b, "of", length(batches))
}

log_msg("Combining batches")
files <- list.files(work_dir, "^batch_[0-9]+\\.rds$", full.names = TRUE)
dt <- rbindlist(lapply(files, readRDS), use.names = TRUE)
dt <- dt[ID %in% as.integer(ids)]
dt <- unique(dt, by = "ID")
n_no_year <- sum(is.na(dt$PY))
if (n_no_year) log_msg("Dropping", n_no_year, "records without a publication year")
dt <- dt[!is.na(PY) & PY >= from_year]

manifest <- data.frame()
for (y in sort(unique(dt$PY))) {
  file <- sprintf("pubmed_%d.rds", y)
  path <- file.path(out_dir, file)
  saveRDS(as.data.frame(dt[PY == y]), path, compress = "xz")
  manifest <- rbind(manifest, data.frame(
    year = y, records = sum(dt$PY == y), file = file,
    md5 = unname(tools::md5sum(path)), size = file.size(path),
    updated = format(Sys.Date()), stringsAsFactors = FALSE
  ))
}

# Keep the rows of years that were not rebuilt from the published manifest.
if (!full) {
  old <- tryCatch(utils::read.csv(paste0(release_base, "manifest.csv"), stringsAsFactors = FALSE),
                  error = function(e) NULL)
  if (!is.null(old)) manifest <- rbind(old[old$year < from_year, ], manifest)
}
manifest <- manifest[order(manifest$year), ]
utils::write.csv(manifest, file.path(out_dir, "manifest.csv"), row.names = FALSE)
log_msg("Wrote", nrow(manifest), "years,", sum(manifest$records), "records in total")
