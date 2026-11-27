# MeSH topics by year

What is coronavirus research about, and how does it shift? A heatmap of
the most frequent MeSH terms by publication year, as the share of that
year's indexed references, with each term's linear trend in percentage
points per year. Check tags (e.g. HUMANS, ADULT) and terms that restate
the search (e.g. COVID-19, SARS-COV-2) are left out.

## Usage

``` r
EpiBib_plot_topics(
  data = EpiBib_references(years = 2020:as.integer(format(Sys.Date(), "%Y"))),
  top = 20,
  min_records = 100
)
```

## Arguments

- data:

  Data frame from an EpiBibR function. Defaults to 2020 onwards.

- top:

  Number of MeSH terms shown.

- min_records:

  Years with fewer MeSH-indexed references are left out.

## Value

A ggplot; its `$data` is the term-by-year table.

## Examples

``` r
# \donttest{
EpiBib_plot_topics(EpiBib_references(years = 2020:2025))

# }
```
