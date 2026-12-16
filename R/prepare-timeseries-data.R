## Build the time series datasets in data/ from the teaching originals -------
##
## Sources are the files used by the Stata course in
##   OneDrive/Teaching/Time Series Econometrics/Datasets
## copied here so the book builds from data/ alone. Every series is public
## macroeconomic or financial data (FRED, MoSPI, RBI, NSE, Yahoo Finance);
## nothing here is confidential, so unlike data/raw/ for the survey data this
## directory is published with the book.
##
## Run with:  Rscript R/prepare-timeseries-data.R

SRC <- "/Users/kedarkulkarni/Documents"
OUT <- "data"
src <- function(f) file.path(SRC, f)

## Stata's date(x, "DMY") on these files; R needs the format spelled out.
dmy <- function(x) as.Date(x, format = "%d/%m/%Y")
## Quarter beginning, as a "1960 Q1" style label plus a numeric index.
qlab <- function(d) paste0(format(d, "%Y"), " Q", (as.integer(format(d, "%m")) - 1) %/% 3 + 1)

## 1. India, annual real GDP index ------------------------------------------
d <- read.csv(src("India GDP.csv"), check.names = TRUE)
names(d) <- c("year", "gdp")
write.csv(d, file.path(OUT, "india-gdp-annual.csv"), row.names = FALSE)

## 2. India, annual GDP on four different base years ------------------------
## Used for the structural break chapter: the 2011-12 series is the long one.
d <- read.csv(src("IndiaGDP-Allbaseyears.csv"), check.names = FALSE)
names(d) <- c("year", "gdp_1112", "gdp_9900", "gdp_0405", "gdppc_1112")
d$year <- trimws(d$year)
## "1950-51" -> 1950, so the series can be used as a numeric time index.
d$year_start <- as.integer(substr(d$year, 1, 4))
d <- d[, c("year", "year_start", "gdp_1112", "gdppc_1112", "gdp_9900", "gdp_0405")]
write.csv(d, file.path(OUT, "india-gdp-baseyears.csv"), row.names = FALSE)

## 3. India, quarterly real GDP (FRED NAEXKP01INQ652S) ----------------------
d <- read.csv(src("India-Quarterly GDP.csv"))
names(d) <- c("date", "gdp")
d <- d[!is.na(d$gdp) & d$date != "", ]
d$date <- as.Date(d$date)                     # already YYYY-MM-DD here
d$quarter <- qlab(d$date)
write.csv(d[, c("date", "quarter", "gdp")],
          file.path(OUT, "india-gdp-quarterly.csv"), row.names = FALSE)

## 4. India, monthly CPI inflation and the RBI repo rate ---------------------
d <- read.csv(src("India - inflationcpi.csv"))
names(d) <- c("date", "cpi", "repo")
d$date <- dmy(d$date)
d <- d[order(d$date), ]
write.csv(d, file.path(OUT, "india-cpi-repo.csv"), row.names = FALSE)

## 5. Monthly sales, three years --------------------------------------------
## "1-01" is year 1 month 1; keep the label and add a 1..36 index.
d <- read.csv(src("sales.csv"))
names(d) <- c("month", "sales")
d$t <- seq_len(nrow(d))
write.csv(d[, c("t", "month", "sales")],
          file.path(OUT, "monthly-sales.csv"), row.names = FALSE)

## 6. Rice yield and monthly temperature -------------------------------------
## The source file carries a UTF-8 BOM, which read.csv turns into the column
## name "X...year". Read it as UTF-8-BOM so the first column is "year".
d <- read.csv(src("Agri_climate.csv"), fileEncoding = "UTF-8-BOM")
names(d)[1] <- "year"
write.csv(d, file.path(OUT, "agri-climate.csv"), row.names = FALSE)

## 7. Apple daily closing price ----------------------------------------------
## 10,014 trading days is more than a chapter needs and makes the book slow to
## build; 2015 onwards is plenty to show a random walk in a price and
## stationarity in its returns.
d <- read.csv(src("Apple Stock.csv"), check.names = TRUE)
names(d) <- c("date", "open", "high", "low", "close", "adj_close", "volume")
d$date <- dmy(d$date)
d <- d[order(d$date), ]
d <- d[d$date >= as.Date("2015-01-01"), c("date", "close", "adj_close", "volume")]
write.csv(d, file.path(OUT, "apple-stock.csv"), row.names = FALSE)

## 8. US quarterly inflation and unemployment, 1960-2000 ---------------------
## Inflation is 100*(ln P_t - ln P_{t-1}) on the GDP chain-type price index;
## unemployment is the quarterly mean of the monthly rate, exactly as the
## Stata original did it.
p <- read.csv(src("GDPCTPI.csv")); names(p) <- c("date", "price")
p$date <- dmy(p$date); p <- p[order(p$date), ]
p$quarter <- qlab(p$date)
p$inflation <- c(NA, 100 * diff(log(p$price)))

u <- read.csv(src("UNRATE.csv")); names(u) <- c("date", "unrate")
u$date <- dmy(u$date)
u$quarter <- qlab(u$date)
u <- aggregate(unrate ~ quarter, data = u, FUN = mean)

d <- merge(p[, c("date", "quarter", "price", "inflation")], u, by = "quarter")
d <- d[order(d$date), ]
write.csv(d, file.path(OUT, "us-phillips-curve.csv"), row.names = FALSE)

## 9. Savings and income, 1970-1995 ------------------------------------------
d <- read.csv(src("savings_income_1970_1995.csv"))
names(d) <- c("year", "savings", "income")
d <- d[!is.na(d$year), ]
write.csv(d, file.path(OUT, "savings-income.csv"), row.names = FALSE)

## 10. US nominal GDP, consumption and the price level ------------------------
## The Stata original deflated by A191RI1Q225SBEA, which is the PERCENT CHANGE
## in the GDP deflator, not its level -- it runs from -1.6 to 12.3, so dividing
## nominal GDP by it does not give real GDP. We deflate by the GDP chain-type
## price index (GDPCTPI) instead, which is a level, and keep the percent-change
## series under its own name so the mistake cannot be repeated by accident.
d <- as.data.frame(haven::read_dta(file.path(SRC, "GDPCONS.dta")))
d <- data.frame(
  date            = as.Date(d$date),
  gdp_nominal     = as.numeric(d$gdp),
  pce_nominal     = as.numeric(d$pce),
  deflator_growth = as.numeric(d$a191ri1q225sbea)
)
d$quarter <- qlab(d$date)
d <- merge(d, p[, c("quarter", "price")], by = "quarter", all.x = TRUE)
d <- d[order(d$date), ]
write.csv(d[, c("date", "quarter", "gdp_nominal", "pce_nominal",
                "price", "deflator_growth")],
          file.path(OUT, "us-gdp-consumption.csv"), row.names = FALSE)

## 11. US money, prices and output (quantity theory) -------------------------
d <- as.data.frame(haven::read_dta(file.path(SRC, "mvpy.dta")))
d <- data.frame(
  date = as.Date(d$date),
  gdp  = as.numeric(d$gdpc1),      # real GDP, chained 2017 dollars
  cpi  = as.numeric(d$cpiaucsl),   # CPI, all urban consumers
  m2   = as.numeric(d$m2sl)        # M2 money stock
)
d$quarter <- qlab(d$date)
d <- d[order(d$date), ]
write.csv(d[, c("date", "quarter", "gdp", "cpi", "m2")],
          file.path(OUT, "us-money-prices-output.csv"), row.names = FALSE)

cat("Wrote:\n")
for (f in c("india-gdp-annual", "india-gdp-baseyears", "india-gdp-quarterly",
            "india-cpi-repo", "monthly-sales", "agri-climate", "apple-stock",
            "us-phillips-curve", "savings-income", "us-gdp-consumption",
            "us-money-prices-output")) {
  x <- read.csv(file.path(OUT, paste0(f, ".csv")))
  cat(sprintf("  %-26s %5d rows x %2d cols\n", paste0(f, ".csv"), nrow(x), ncol(x)))
}
