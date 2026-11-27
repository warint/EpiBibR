# Load the references for selected years

Retrieves the bibliographic data frame for the selected years.

## Usage

``` r
EpiBib_references(years = NULL, refresh = FALSE)
```

## Arguments

- years:

  Publication years to use: `NULL` (the default) for the current year,
  `"all"` for every year, or a vector such as `2020:2022`. See
  [`EpiBib_years`](https://warint.github.io/EpiBibR/reference/EpiBib_years.md)
  for what is available.

- refresh:

  If `TRUE`, download the data again even if a cached copy exists.

## Value

The bibliographic data frame.

## Examples

``` r
# \donttest{
EpiBib_data <- EpiBib_references()
EpiBib_2020 <- EpiBib_references(years = 2020)
# }
```
