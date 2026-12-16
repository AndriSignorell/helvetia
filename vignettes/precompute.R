# Precompute the map vignette (needs internet). Run from the package root:
#   source("vignettes/precompute.R")
# Writes vignettes/maps.Rmd and the figures vignettes/maps-*.png, which are
# built without any download on CRAN.
local({
  old <- setwd("vignettes")
  on.exit(setwd(old))
  unlink(Sys.glob("maps-*.png"))
  knitr::knit("maps.Rmd.orig", "maps.Rmd")
})
