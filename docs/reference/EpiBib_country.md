# Search references by the first author's country

Searches references by the country of the first author's affiliation,
e.g. `"CANADA"`, `"USA"` or `"UNITED KINGDOM"`.

## Usage

``` r
EpiBib_country(country = NULL, years = NULL)
```

## Arguments

- country:

  The name of the country.

- years:

  Publication years to use: `NULL` (the default) for the current year,
  `"all"` for every year, or a vector such as `2020:2022`. See
  [`EpiBib_years`](https://warint.github.io/EpiBibR/reference/EpiBib_years.md)
  for what is available.

## Value

Data frame with the references from the selected country.

## Examples

``` r
# \donttest{
df <- EpiBib_country("Canada")
df <- EpiBib_country("china", years = 2020:2021)
# }
```
