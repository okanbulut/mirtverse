#' Need for Cognition: A 16-item rating scale with three criteria
#'
#' Answers of 1,209 adults in Germany to the German 16-item Need for
#' Cognition (NFC) scale (Bless et al., 1994), with three criterion measures:
#' Self-control, effortful control and action orientation. Need for
#' Cognition is the tendency to engage in and enjoy effortful thinking. The
#' data come from Grass et al. (2019), who shared them in an open repository;
#' this subset is the one used in the classical test theory examples of the
#' EDPY 507 course at the University of Alberta.
#'
#' Items are answered on a 7-point scale from 1 (strongly disagree) to 7
#' (strongly agree) and are stored as given: Ten items are worded in the
#' opposite direction and are **not** reversed. [nfc_key] marks them with
#' `-1`; pass it to [ctt_data()] as `reverse`.
#'
#' @format A data frame with 1,209 rows (one per person) and 23 columns:
#' \describe{
#'   \item{`id`}{Participant id.}
#'   \item{`age`}{Age in years.}
#'   \item{`sex`}{Factor: `Female` or `Male` (3 missing).}
#'   \item{`education`}{Factor: Highest school qualification, `Lower
#'     secondary`, `Secondary`, `Abitur` (university entrance qualification)
#'     or `Other`.}
#'   \item{`nfc01`}{NFC item 1, 1 to 7.}
#'   \item{`nfc02`}{NFC item 2, 1 to 7.}
#'   \item{`nfc03`}{NFC item 3, 1 to 7.}
#'   \item{`nfc04`}{NFC item 4, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc05`}{NFC item 5, 1 to 7.}
#'   \item{`nfc06`}{NFC item 6, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc07`}{NFC item 7, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc08`}{NFC item 8, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc09`}{NFC item 9, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc10`}{NFC item 10, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc11`}{NFC item 11, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc12`}{NFC item 12, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc13`}{NFC item 13, 1 to 7.}
#'   \item{`nfc14`}{NFC item 14, 1 to 7.}
#'   \item{`nfc15`}{NFC item 15, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`nfc16`}{NFC item 16, 1 to 7, worded against the trait (reverse before scoring).}
#'   \item{`action_orientation`}{Action orientation score (Kuhl, 1994).}
#'   \item{`effortful_control`}{Effortful control score (Wiltink et al.,
#'     2006).}
#'   \item{`self_control`}{Self-control score (Bertrams & Dickhäuser, 2009).}
#' }
#' @source Grass, J., Krieger, F., Paulus, P., Greiff, S., Strobel, A., &
#'   Strobel, A. (2019). Data and materials for "Thinking in action: Need for
#'   Cognition predicts self-control together with action orientation".
#'   Open Science Framework, <https://osf.io/wn8xm/>. The script is
#'   `data-raw/nfc.R` in the package's GitHub repository.
#' @references Grass, J., Krieger, F., Paulus, P., Greiff, S., Strobel, A.,
#'   & Strobel, A. (2019). Thinking in action: Need for Cognition predicts
#'   self-control together with action orientation. *PLOS ONE, 14*(8),
#'   e0220282. \doi{10.1371/journal.pone.0220282}
#'
#'   Bless, H., Wänke, M., Bohner, G., Fellhauer, R. F., & Schwarz, N.
#'   (1994). Need for Cognition: Eine Skala zur Erfassung von Engagement und
#'   Freude bei Denkaufgaben. *Zeitschrift für Sozialpsychologie, 25*,
#'   147-154.
#' @seealso [ctt_data()], [launch_ctt()]
#' @examples
#' x <- ctt_data(nfc, items = sprintf("nfc%02d", 1:16), reverse = nfc_key,
#'               criteria = c("action_orientation", "effortful_control", "self_control"),
#'               groups = "sex")
#' ctt_reliability(x)
"nfc"

#' Scoring direction of the Need for Cognition items
#'
#' A named vector with one value per item of [nfc]: `1` for items worded in
#' the direction of high Need for Cognition and `-1` for items worded in the
#' opposite direction, which must be reversed before scoring.
#'
#' @format A named numeric vector of length 16.
#' @seealso [nfc]
#' @examples
#' names(nfc_key)[nfc_key == -1]
"nfc_key"
