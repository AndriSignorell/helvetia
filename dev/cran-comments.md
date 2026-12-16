## Submission

This is the first submission of 'helvetia'. It supersedes my CRAN
package 'bfsMaps'; once 'helvetia' is on CRAN, I will ask for 'bfsMaps'
to be archived.

## Test environments

* win-builder, R-devel (2026-12-14 r91093 ucrt), Windows Server 2022 x64

## R CMD check results

0 errors | 0 warnings | 1 note

* checking CRAN incoming feasibility ... NOTE

  New submission.

  Possibly misspelled words in DESCRIPTION: 'Segi' is a proper name
  (Segi world standard population); 'historicised' and 'historicisable'
  are British English (Language: en-GB) and mean "kept with its full
  history by reference date".

## Examples

Examples that download data from the web services of the Swiss Federal
Statistical Office, swisstopo or the Federal Office of Public Health are
wrapped in \donttest{} and run only if curl::has_internet() is TRUE
(roxygen @examplesIf). Without network access the download functions
stop with an informative error. Clicking points with locator() in
locate() is run only in interactive sessions. There is no \dontrun{}.

Downloaded data are cached in tools::R_user_dir("helvetia", "cache");
cacheList() and cacheClear() list and remove the cached files.
