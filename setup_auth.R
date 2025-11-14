# Setup Script for Google Authentication
# Run this script ONCE before running the Shiny app for the first time
# This will authenticate with Google and cache the credentials

library(googlesheets4)
library(googledrive)

cat("=== Google Authentication Setup ===\n\n")
cat("This script will authenticate with Google and cache your credentials.\n")
cat("A browser window will open for you to sign in.\n\n")

# Create .secrets directory if it doesn't exist
if (!dir.exists(".secrets")) {
  dir.create(".secrets")
  cat("Created .secrets directory\n")
}

# Authenticate with Google Sheets
cat("\n1. Authenticating with Google Sheets...\n")
gs4_auth(
  cache = ".secrets",
  email = TRUE,
  scopes = c(
    "https://www.googleapis.com/auth/spreadsheets",
    "https://www.googleapis.com/auth/drive"
  )
)

# Authenticate with Google Drive using the same token
cat("\n2. Authenticating with Google Drive...\n")
drive_auth(token = gs4_token())

# Test the connection
cat("\n3. Testing connection...\n")
tryCatch(
  {
    # Try to list some files to verify Drive access
    files <- drive_find(n_max = 1)
    cat("   Google Drive: Connected successfully!\n")

    # Check if GOOGLE_SHEET_ID is set
    sheet_id <- Sys.getenv("GOOGLE_SHEET_ID")
    if (sheet_id != "") {
      # Try to read the sheet
      tryCatch({
        sheet_info <- gs4_get(sheet_id)
        cat("   Google Sheets: Connected successfully!\n")
        cat("   Sheet name:", sheet_info$name, "\n")

        # Try to append a test row to verify write permissions
        test_data <- data.frame(
          Test = "Authentication test - you can delete this row",
          stringsAsFactors = FALSE
        )
        sheet_append(ss = sheet_id, data = test_data, sheet = 1)
        cat("   Write permissions: Verified!\n")

      }, error = function(e) {
        cat("\n   WARNING: Could not access or write to the Google Sheet!\n")
        cat("   Error:", e$message, "\n")
        cat("\n   Please check:\n")
        cat("   1. The GOOGLE_SHEET_ID in .Renviron is correct\n")
        cat("   2. The Google account you authenticated with has EDIT access to this sheet\n")
        cat("   3. The sheet exists and is not deleted\n")
        cat("\n   Sheet ID from .Renviron:", sheet_id, "\n")
      })
    } else {
      cat(
        "   Google Sheets: Authentication successful, but GOOGLE_SHEET_ID not set in .Renviron\n"
      )
      cat("\n   NEXT STEPS:\n")
      cat("   1. Create a Google Sheet with headers: Timestamp, Name, Email, Statement, Resume_Link\n")
      cat("   2. Copy the Sheet ID from the URL\n")
      cat("   3. Add it to .Renviron as: GOOGLE_SHEET_ID=your_sheet_id_here\n")
      cat("   4. Restart R and run this script again\n")
    }

    cat("\n=== Setup Complete! ===\n")
    cat("You can now run your Shiny app with: shiny::runApp()\n\n")
  },
  error = function(e) {
    cat("\n!!! Error during setup !!!\n")
    cat("Error message:", e$message, "\n")
    cat("\nPlease check:\n")
    cat("1. You granted all requested permissions\n")
    cat("2. Your Google account has access to Drive and Sheets\n")
    cat("3. Try running this script again\n")
  }
)
