utils::globalVariables(
  c("displ", "cty")
)

# How many of `units` make up one inch. Pixels depend on the resolution (PPI).
units_per_inch <- function(units, res) {
  switch(
    units,
    "in" = 1,
    "cm" = 2.54,
    "mm" = 25.4,
    "px" = res,
    stop("Unknown units: ", units)
  )
}

# Convert a length between units ("in", "cm", "mm", "px").
convert_length <- function(x, from, to, res) {
  x / units_per_inch(from, res) * units_per_inch(to, res)
}

# Display settings per unit: rounding precision and input step size.
unit_digits <- c("in" = 2, "cm" = 1, "mm" = 0, "px" = 0)
unit_step <- c("in" = 1, "cm" = 1, "mm" = 10, "px" = 100)

exportplotInput <- function(id) {
  shiny::tagList(
    shiny::numericInput(
      inputId = shiny::NS(id, "fig_width"),
      label = "Figure width (in)",
      min = 6,
      max = 20,
      step = 1,
      value = 6
    ),
    shiny::numericInput(
      inputId = shiny::NS(id, "fig_height"),
      label = "Figure height (in)",
      min = 6,
      max = 20,
      step = 1,
      value = 6
    ),
    shiny::selectInput(
      shiny::NS(id, "units"),
      label = "Units",
      choices = c("in", "cm", "mm", "px")
    ),
    shiny::sliderInput(
      shiny::NS(id, "res"),
      label = "Figure resolution (PPI)",
      min = 100,
      max = 600,
      step = 100,
      value = 300
    ),
    shiny::radioButtons(
      inputId = shiny::NS(id, "fig_ext"),
      label = "Export file type",
      choices = c(
        "PDF" = 'pdf',
        "PNG" = 'png',
        "JPEG" = 'jpeg'
      )
    ),
    shiny::textInput(
      shiny::NS(id, "filename"),
      label = "File name",
      value = "network.pdf"
    ),
    shiny::downloadButton(
      shiny::NS(id, "down"),
      "Save plot"
    )
  )
}
exportplotOutput <- function(id) {
  shiny::tagList(
    shiny::plotOutput(
      shiny::NS(id, "plot"),
      height = "800px"
    )
  )
}
exportplotServer <- function(id, r) {
  shiny::moduleServer(id, function(input, output, session) {
    output$down <- shiny::downloadHandler(
      filename = function() {
        input$filename
      },
      content = function(file) {
        # Work in inches internally, whatever units the user picked
        width_in <- convert_length(
          input$fig_width,
          input$units,
          "in",
          input$res
        )
        height_in <- convert_length(
          input$fig_height,
          input$units,
          "in",
          input$res
        )

        if ("recordedplot" %in% class(r$export())) {
          if (input$fig_ext == "pdf") {
            grDevices::pdf(
              file,
              width = width_in,
              height = height_in
            )
          } else if (input$fig_ext == "png") {
            grDevices::png(
              file,
              width = round(width_in * input$res),
              height = round(height_in * input$res),
              res = input$res
            )
          } else {
            grDevices::jpeg(
              file,
              width = round(width_in * input$res),
              height = round(height_in * input$res),
              res = input$res
            )
          }
          r$export() |> print()
          grDevices::dev.off()
        } else {
          ggplot2::ggsave(
            file,
            r$export(),
            width = width_in,
            height = height_in,
            units = "in",
            dpi = input$res
          )
        }
      }
    )

    # When the units change, relabel the width/height inputs and convert
    # their values (and min/max/step) from the previous units to the new ones.
    prev_units <- shiny::reactiveVal("in")
    shiny::observeEvent(
      input$units,
      {
        from <- prev_units()
        to <- input$units
        if (identical(from, to)) {
          return()
        }

        res <- input$res
        digits <- unit_digits[[to]]
        to_new <- function(x, from_units) {
          round(convert_length(x, from_units, to, res), digits)
        }

        for (dim in c("width", "height")) {
          id <- paste0("fig_", dim)
          old_value <- input[[id]]
          shiny::updateNumericInput(
            session = session,
            inputId = id,
            label = sprintf("Figure %s (%s)", dim, to),
            value = if (is.numeric(old_value) && !is.na(old_value)) {
              to_new(old_value, from)
            },
            # Original limits are 6-20 inches
            min = to_new(6, "in"),
            max = to_new(20, "in"),
            step = unit_step[[to]]
          )
        }
        prev_units(to)
      },
      ignoreInit = TRUE
    )
    output$plot <- shiny::renderPlot({
      r$export()
    })
    shiny::observe({
      selected_value <- input$fig_ext
      shiny::updateTextInput(
        session = session,
        inputId = "filename",
        value = paste0(
          lubridate::today(),
          "-network.",
          selected_value
        )
      )
    })
  })
}
exportplotApp <- function(p) {
  ui <- shiny::fluidPage(
    exportplotInput("export_mpg"),
    exportplotOutput("export_mpg"),
  )

  server <- function(input, output, session) {
    r <- shiny::reactiveValues(
      export = shiny::reactive({
        p
      })
    )
    exportplotServer("export_mpg", r)
  }
  shiny::shinyApp(ui, server)
}

if (sys.nframe() == 5) {
  p1 <-
    ggplot2::mpg |>
    ggplot2::ggplot(ggplot2::aes(displ, cty)) +
    ggplot2::geom_point()

  exportplotApp(p1) |> print()
}
