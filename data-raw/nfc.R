# Need for Cognition (NFC) data for the CTT functions and launch_ctt().
# Source: Grass et al. (2019), data shared at https://osf.io/wn8xm/. The
# subset in nfc_data.csv (NFC items, demographics, three criterion scores)
# is the one used on the EDPY 507 course page
# (https://www.okanbulut.com/edpy507/ctt.html).
nfc <- read.csv("data-raw/nfc_data.csv", stringsAsFactors = FALSE)
nfc$sex <- factor(nfc$sex, levels = c("Female", "Male"))
nfc$education <- factor(nfc$education,
                        levels = c("Lower secondary", "Secondary", "Abitur", "Other"))
nfc_key <- stats::setNames(c(1, 1, 1, -1, 1, -1, -1, -1, -1, -1, -1, -1, 1, 1, -1, -1),
                           sprintf("nfc%02d", 1:16))
save(nfc, file = "data/nfc.rda", compress = "xz")
save(nfc_key, file = "data/nfc_key.rda", compress = "xz")
