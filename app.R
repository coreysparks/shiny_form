library(shiny)
library(googlesheets4)
library(googledrive)
library(bslib)
library(shinyjs)

# Configure Google authentication
# Set to non-interactive mode for Shiny
gs4_deauth()  # Start deauthorized
drive_deauth()  # Start deauthorized

# Then authenticate - this needs to happen before the app starts
# For interactive use, uncomment these lines and run them in your R console first:
# gs4_auth(cache = ".secrets", email = TRUE)
# drive_auth(cache = ".secrets", email = TRUE)

# Once authenticated, the app will use cached credentials
options(
  gargle_oauth_cache = ".secrets",
  gargle_oauth_email = TRUE,
  googledrive_quiet = TRUE  # Suppress googledrive messages
)

# Try to use cached credentials
gs4_auth(
  cache = ".secrets",
  email = TRUE,
  scopes = c(
    "https://www.googleapis.com/auth/spreadsheets",
    "https://www.googleapis.com/auth/drive"
  )
)
drive_auth(token = gs4_token())  # Use the same token for Drive

# Coleridge brand colors
ci_colors <- c(
  "primaryPurple"   = "#191e3f",
  "secondaryPurple" = "#4c2a9d",
  "purple3"         = "#4c4a9d",
  "green"           = "#05d350",
  "dkgreen"         = "#036a49",
  "brown"           = "#6a4903",
  "white"           = "#FFFFFF"
)

# UI Definition
ui <- page_sidebar(
  title = "Training Class Application Form",
  theme = bs_theme(
    preset = "bootstrap",
    primary = ci_colors["secondaryPurple"],
    secondary = ci_colors["green"],
    success = ci_colors["green"],
    bg = ci_colors["white"],
    fg = ci_colors["primaryPurple"]
  ),

  # Initialize shinyjs
  shinyjs::useShinyjs(),

  sidebar = sidebar(
    width = 300,
    # Logo at top
    div(
      style = "text-align: center; margin-bottom: 20px;",
      img(src = "coleridge_sc.png", width = "100%", style = "max-width: 250px;")
    ),
    h4("Instructions", style = paste0("color: ", ci_colors["primaryPurple"])),
    p("Please complete all fields to apply for the training class."),
    p("All fields marked with * are required."),
    hr(),
    p("Your resume will be saved and a link will be stored in the spreadsheet.")
  ),

  card(
    card_header("Applicant Information"),
    card_body(
      textInput(
        "name",
        "Full Name *",
        placeholder = "Enter your full name"
      ),
      textInput(
        "email",
        "Email Address *",
        placeholder = "your.email@example.com"
      ),
      textAreaInput(
        "statement",
        "Personal Statement *",
        placeholder = "Tell us why you want to join this training class...",
        rows = 6,
        width = "100%"
      ),
      fileInput(
        "resume",
        "Upload Resume (PDF, DOC, DOCX) *",
        accept = c(".pdf", ".doc", ".docx"),
        buttonLabel = "Browse...",
        placeholder = "No file selected"
      ),
      hr(),
      actionButton(
        "submit",
        "Submit Application",
        class = "btn-primary",
        width = "100%"
      ),
      br(), br(),
      uiOutput("submission_status")
    )
  )
)

# Server Logic
server <- function(input, output, session) {

  # Reactive value to track submission status
  submission_message <- reactiveVal("")

  # Handle form submission
  observeEvent(input$submit, {
    # Validate inputs
    if (input$name == "" || input$email == "" || input$statement == "" || is.null(input$resume)) {
      submission_message(tags$div(
        class = "alert alert-danger",
        role = "alert",
        strong("Error: "), "Please fill in all required fields and upload a resume."
      ))
      return()
    }

    # Email validation
    if (!grepl("^[^@]+@[^@]+\\.[^@]+$", input$email)) {
      submission_message(tags$div(
        class = "alert alert-danger",
        role = "alert",
        strong("Error: "), "Please enter a valid email address."
      ))
      return()
    }

    # Show processing message
    submission_message(tags$div(
      class = "alert alert-info",
      role = "alert",
      "Processing your application... Please wait."
    ))

    tryCatch({
      # Upload resume to Google Drive
      resume_file <- input$resume
      timestamp <- format(Sys.time(), "%Y%m%d_%H%M%S")
      drive_filename <- paste0(timestamp, "_", gsub(" ", "_", input$name), "_", basename(resume_file$name))

      uploaded_file <- tryCatch({
        drive_upload(
          media = resume_file$datapath,
          path = drive_filename
        )
      }, error = function(e) {
        stop(paste("Failed to upload file to Google Drive:", e$message))
      })

      # Make the file accessible (adjust permissions as needed)
      # This makes it viewable by anyone with the link
      # Note: Sharing may fail depending on Google Workspace settings
      # Files will still be accessible to the account owner

      # Get the shareable link
      resume_link <- tryCatch({
        file_id <- as.character(uploaded_file$id)
        paste0("https://drive.google.com/file/d/", file_id, "/view")
      }, error = function(e) {
        stop(paste("Failed to get file link:", e$message))
      })

      # Prepare data for Google Sheets
      submission_data <- data.frame(
        Timestamp = as.character(format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
        Name = as.character(input$name),
        Email = as.character(input$email),
        Statement = as.character(input$statement),
        Resume_Link = as.character(resume_link),
        stringsAsFactors = FALSE
      )

      # Write to Google Sheet
      sheet_id <- Sys.getenv("GOOGLE_SHEET_ID")

      if (sheet_id == "") {
        stop("Google Sheet ID not configured. Please set GOOGLE_SHEET_ID environment variable.")
      }

      # Append data to the sheet
      tryCatch({
        sheet_append(
          ss = sheet_id,
          data = submission_data,
          sheet = 1
        )
      }, error = function(e) {
        stop(paste("Failed to write to Google Sheet:", e$message))
      })

      # Show success message
      submission_message(tags$div(
        class = "alert alert-success",
        role = "alert",
        strong("Success! "), "Your application has been submitted successfully."
      ))

      # Reset form fields
      updateTextInput(session, "name", value = "")
      updateTextInput(session, "email", value = "")
      updateTextAreaInput(session, "statement", value = "")

      # Reset file input by updating it with NULL
      # This is a workaround since fileInput doesn't have a direct reset
      shinyjs::reset("resume")

    }, error = function(e) {
      submission_message(tags$div(
        class = "alert alert-danger",
        role = "alert",
        strong("Error: "), paste("Failed to submit application:", e$message)
      ))
    })
  })

  # Display submission status
  output$submission_status <- renderUI({
    submission_message()
  })
}

# Run the application
shinyApp(ui = ui, server = server)
