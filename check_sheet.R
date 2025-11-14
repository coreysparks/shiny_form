# Script to check and fix Google Sheet structure
library(googlesheets4)
library(googledrive)

# Authenticate
gs4_auth(
  cache = ".secrets",
  email = TRUE,
  scopes = c(
    "https://www.googleapis.com/auth/spreadsheets",
    "https://www.googleapis.com/auth/drive"
  )
)
drive_auth(token = gs4_token())

# Get the sheet ID
sheet_id <- Sys.getenv("GOOGLE_SHEET_ID")

if (sheet_id == "") {
  stop("GOOGLE_SHEET_ID not set in .Renviron")
}

cat("=== Checking Google Sheet ===\n\n")

# Get sheet info
sheet_info <- gs4_get(sheet_id)
cat("Sheet name:", sheet_info$name, "\n")
cat("Number of sheets:", length(sheet_info$sheets), "\n\n")

# Read the first sheet to see its structure
cat("Reading first sheet...\n")
data <- tryCatch(
  {
    range_read(sheet_id, sheet = 1, n_max = 5)
  },
  error = function(e) {
    cat("Error reading sheet:", e$message, "\n")
    NULL
  }
)

if (!is.null(data)) {
  cat("\nCurrent columns in sheet:\n")
  print(names(data))
  cat("\nFirst few rows:\n")
  print(data)

  # Check if it has the right columns
  expected_cols <- c("Timestamp", "Name", "Email", "Statement", "Resume_Link")

  cat("\n\nExpected columns:\n")
  print(expected_cols)

  if (!all(expected_cols %in% names(data))) {
    cat("\n!!! MISMATCH DETECTED !!!\n")
    cat(
      "Your sheet is missing some expected columns or has different names.\n\n"
    )
    cat("Would you like to:\n")
    cat("1. Manually fix the headers in your Google Sheet, OR\n")
    cat("2. Create a new sheet with the correct headers\n\n")
    cat("Option 2: Run this command to create a properly formatted sheet:\n")
    cat(
      "  sheet_write(data.frame(Timestamp=character(), Name=character(), Email=character(), Statement=character(), Resume_Link=character()), ss=sheet_id, sheet=1)\n"
    )
  } else {
    cat("\n✓ Sheet structure looks good!\n")
  }
}

cat("\n\n=== Testing data append ===\n")

# Test appending data
test_data <- data.frame(
  Timestamp = format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
  Name = "Test Name",
  Email = "test@example.com",
  Statement = "Test statement",
  Resume_Link = "https://example.com/resume.pdf",
  stringsAsFactors = FALSE
)

cat("\nData to append:\n")
print(test_data)

cat("\nAttempting to append...\n")
tryCatch(
  {
    sheet_append(ss = sheet_id, data = test_data, sheet = 1)
    cat("✓ Success! Test row added to your sheet.\n")
  },
  error = function(e) {
    cat("!!! Error !!!\n")
    cat("Error message:", e$message, "\n")
  }
)
