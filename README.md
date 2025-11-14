# Training Class Application Form

A Shiny application for collecting training class applications with Google Sheets integration.

## Features

- Collects applicant information (name, email, personal statement)
- Accepts resume uploads (PDF, DOC, DOCX)
- Stores resumes in Google Drive
- Saves application data to Google Sheets
- Form validation and user feedback
- Clean, modern UI using Bootstrap

## Prerequisites

- R (version 4.0 or higher)
- Google account with access to Google Sheets and Google Drive
- The following R packages:
  - shiny
  - googlesheets4
  - googledrive
  - bslib

## Setup Instructions

### 1. Install Required Packages

```r
install.packages(c("shiny", "googlesheets4", "googledrive", "bslib"))
```

Or use renv to restore the project environment:

```r
renv::restore()
```

### 2. Create a Google Sheet

1. Go to [Google Sheets](https://sheets.google.com)
2. Create a new spreadsheet
3. Add headers in the first row: `Timestamp`, `Name`, `Email`, `Statement`, `Resume_Link`
4. Copy the Sheet ID from the URL (the long string between `/d/` and `/edit`)
   - Example: `https://docs.google.com/spreadsheets/d/YOUR_SHEET_ID_HERE/edit`

### 3. Configure Environment Variables

1. Copy `.Renviron.example` to `.Renviron`:
   ```
   cp .Renviron.example .Renviron
   ```

2. Edit `.Renviron` and replace `YOUR_SHEET_ID_HERE` with your actual Google Sheet ID

### 4. Set Up Google Authentication

**IMPORTANT:** You must authenticate BEFORE running the Shiny app.

Run the setup script in your R console:

```r
source("setup_auth.R")
```

This will:
1. Open a browser window for Google sign-in
2. Prompt you to grant permissions for Google Sheets and Google Drive
3. Cache your credentials in the `.secrets` folder

**Important:** The `.secrets` folder contains sensitive authentication tokens. Never commit this to version control (it's already in `.gitignore`).

If you get authentication errors later, delete the `.secrets` folder and run `setup_auth.R` again.

### 5. Run the Application

```r
shiny::runApp()
```

Or in RStudio, open `app.R` and click "Run App".

## How It Works

1. **User fills out the form** with their name, email, statement, and uploads a resume
2. **Validation** ensures all fields are complete and email format is correct
3. **Resume upload** saves the file to your Google Drive with a timestamped filename
4. **Data submission** appends the application data to your Google Sheet
5. **Confirmation** displays success or error messages to the user

## File Structure

```
shiny_form/
├── app.R                  # Main Shiny application
├── .Renviron             # Environment variables (create from .Renviron.example)
├── .Renviron.example     # Template for environment variables
├── .gitignore            # Git ignore rules
├── README.md             # This file
└── .secrets/             # Google auth cache (auto-created, not in git)
```

## Customization

### Changing Form Fields

Edit the UI section in `app.R` to add or modify fields. Update the `submission_data` data frame in the server section to match.

### Adjusting Resume Permissions

By default, resumes are shared with "anyone with the link". To change this, modify the `drive_share()` call in `app.R`:

```r
# Make private (only you can access)
# Remove or comment out the drive_share() line

# Share with specific people
drive_share(uploaded_file, role = "reader", type = "user", emailAddress = "someone@example.com")
```

### Styling

The app uses Bootstrap theming via `bslib`. Modify the theme in the `page_sidebar()` function:

```r
theme = bs_theme(preset = "minty")  # Try: "cosmo", "flatly", "sandstone", etc.
```

## Troubleshooting

**"Google Sheet ID not configured" error:**
- Make sure you created `.Renviron` from `.Renviron.example`
- Verify the `GOOGLE_SHEET_ID` is set correctly
- Restart your R session after editing `.Renviron`

**Authentication errors:**
- Delete the `.secrets` folder and re-authenticate
- Make sure you're using a Google account with access to the Sheet

**File upload errors:**
- Check that the file is PDF, DOC, or DOCX format
- Verify you have write permissions to Google Drive

## Security Notes

- Never commit `.Renviron` or `.secrets/` to version control
- Consider implementing rate limiting for production use
- Review Google Drive/Sheets sharing permissions regularly
- Validate and sanitize all user inputs before processing

## License

This project is open source and available for educational purposes.
