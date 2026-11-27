# Search references by keywords in the title

Searches references by keywords in the title.

## Usage

``` r
EpiBib_title(title = NULL, years = NULL)
```

## Arguments

- title:

  Keyword in the title.

- years:

  Publication years to use: `NULL` (the default) for the current year,
  `"all"` for every year, or a vector such as `2020:2022`. See
  [`EpiBib_years`](https://warint.github.io/EpiBibR/reference/EpiBib_years.md)
  for what is available.

## Value

Data frame with the references whose title contains the keyword.

## Examples

``` r
# \donttest{
df <- EpiBib_title("pandemic")
df <- EpiBib_title("long covid", years = 2021:2023)
# }
```
