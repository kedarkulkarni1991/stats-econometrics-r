# Build the series: a landing page at the root, plus four volumes in vol1/ ..
# vol4/, each its own bookdown project rendering into docs/volN/.
#
# Needs R with: bookdown, rmarkdown, knitr, ggplot2, BSDA
#
# pandoc is required too. If it is not on your PATH we fall back to the copy
# bundled inside RStudio, which is why this works on a Mac with RStudio
# installed and nothing else. On CI pandoc is on the PATH, so the fallback is
# skipped and this same file works there unchanged.

RSTUDIO_PANDOC_MAC := /Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/aarch64
ifeq ($(shell command -v pandoc 2>/dev/null),)
  ifneq ($(wildcard $(RSTUDIO_PANDOC_MAC)/pandoc),)
    export RSTUDIO_PANDOC := $(RSTUDIO_PANDOC_MAC)
  endif
endif

VOLUMES := vol1 vol2 vol3 vol4

.PHONY: book home volumes $(VOLUMES) serve data check clean

## Render the landing page and all four volumes into docs/
book: home volumes

## The landing page must be built before the volumes: it is what writes
## docs/css/style.css, which every volume page links to as ../css/style.css.
home:
	Rscript -e 'bookdown::render_book("index.Rmd", "bookdown::gitbook")'
	@touch docs/.nojekyll

volumes: $(VOLUMES)

$(VOLUMES): home
	cd $@ && Rscript -e 'bookdown::render_book("index.Rmd", "bookdown::gitbook")'

## Live preview of one volume: make serve VOL=vol2
VOL ?= vol2
serve:
	cd $(VOL) && Rscript -e 'bookdown::serve_book(dir = ".", output_dir = "../docs/$(VOL)", preview = TRUE)'

## Rebuild data/ from data/raw/, and regenerate the simulated wage dataset
data:
	Rscript R/prepare-data.R
	@Rscript R/make-wages-synthetic.R

## Fail if identifying student data has crept back in. Run before publishing.
check:
	@Rscript R/check-privacy.R

clean:
	rm -rf docs _bookdown_files *_files *.knit.md *.utf8.md
	rm -rf $(addsuffix /_bookdown_files,$(VOLUMES)) $(addsuffix /*_files,$(VOLUMES))

## Render one volume's PDF edition: make pdf VOL=vol2
pdf:
	cd $(VOL) && Rscript -e 'bookdown::render_book("index.Rmd", "bookdown::pdf_book")'
