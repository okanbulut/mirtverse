# Scoring direction of the Need for Cognition items

A named vector with one value per item of
[nfc](https://www.okanbulut.com/mirtverse/reference/nfc.md): `1` for
items worded in the direction of high Need for Cognition and `-1` for
items worded in the opposite direction, which must be reversed before
scoring.

## Usage

``` r
nfc_key
```

## Format

A named numeric vector of length 16.

## See also

[nfc](https://www.okanbulut.com/mirtverse/reference/nfc.md)

## Examples

``` r
names(nfc_key)[nfc_key == -1]
#>  [1] "nfc04" "nfc06" "nfc07" "nfc08" "nfc09" "nfc10" "nfc11" "nfc12" "nfc15"
#> [10] "nfc16"
```
