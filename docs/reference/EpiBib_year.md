# Load the references of given years

Retrieves all references published in the given year(s).

## Usage

``` r
EpiBib_year(year = NULL)
```

## Arguments

- year:

  One or more years, e.g. `2020` or `2020:2022`. Defaults to the current
  year.

## Value

Data frame with the references from the selected year(s).

## Examples

``` r
# \donttest{
df <- EpiBib_year(2003)
# }
```
