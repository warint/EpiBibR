# Search references by journal

Searches references by journal (full title, e.g. `"LANCET"`).

## Usage

``` r
EpiBib_source(source = NULL, years = NULL)
```

## Arguments

- source:

  The name of the source.

- years:

  Publication years to use: `NULL` (the default) for the current year,
  `"all"` for every year, or a vector such as `2020:2022`. See
  [`EpiBib_years`](https://warint.github.io/EpiBibR/reference/EpiBib_years.md)
  for what is available.

## Value

Data frame with the references from the selected source.

## Examples

``` r
# \donttest{
df <- EpiBib_source("lancet")
# }
```
