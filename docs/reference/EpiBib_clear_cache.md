# Delete the cached data

Deletes the EpiBibR data cached on disk and in memory. The data will be
downloaded again the next time a function needs it.

## Usage

``` r
EpiBib_clear_cache()
```

## Value

Invisibly, the path of the deleted cache folder.

## Examples

``` r
if (FALSE) { # \dontrun{
EpiBib_clear_cache()
} # }
```
