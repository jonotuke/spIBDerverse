ringbauerInput <- function(id, cat_vars) {
  shiny::tagList(
    shiny::selectInput(
      shiny::NS(id, "grp"),
      label = "Matrix variable",
      choices = c("none", cat_vars),
      selected = "none"
    ),
    bslib::accordion(
      open = FALSE,
      bslib::accordion_panel(
        "Matrix",
        value = "matrix",
        icon = shiny::icon("table-cells"),
        shiny::numericInput(
          shiny::NS(id, "font_size"),
          label = "Font size",
          step = 1,
          value = 5
        ) |>
          hover_tooltip(
            "Change font size for axis labels and cell counts (matrix plot)."
          ),
        shiny::checkboxInput(
          shiny::NS(id, "addSize"),
          label = "Add group size label",
          value = FALSE
        ) |>
          hover_tooltip(
            "Add the sample size to the axis labels (matrix plot)."
          ),
        shiny::checkboxInput(
          shiny::NS(id, "addPercent"),
          label = "Add percent label",
          value = FALSE
        ) |>
          hover_tooltip(
            "Add the percentages to the cell counts (matrix plot)."
          )
      ),
      bslib::accordion_panel(
        "Connectivity plot",
        value = "connectivity",
        icon = shiny::icon("diagram-project"),
        shiny::selectizeInput(
          shiny::NS(id, "refs"),
          label = "Choose level combination",
          choices = NULL,
          multiple = TRUE,
          options = list(
            maxItems = 2,
            placeholder = "Choose two levels"
          )
        ) |>
          hover_tooltip(
            "Choose one or two levels. Choosing one level defines 
            that as a repeated level (A = A/A), choosing two levels 
            define the combination (A B = A/B)."
          ),
        shiny::checkboxInput(
          shiny::NS(id, "ci"),
          "Add CI intervals",
          value = TRUE
        ),
        palette_chooser(shiny::NS(id, "pal"), type = "cat")
      )
    )
  )
}
ringbauerOutput <- function(id) {
  shiny::tagList(
    shiny::h1("Matrix plot"),
    shiny::plotOutput(
      shiny::NS(id, "ringbauer_plot"),
      height = "800px"
    ),
    shiny::actionButton(
      shiny::NS(id, "ringbauer_save"),
      "Set as export plot"
    ),
    shiny::h1("Connectivity plot"),
    shiny::plotOutput(
      shiny::NS(id, "homophily_plot")
    ),
    shiny::actionButton(
      shiny::NS(id, "homophily_save"),
      "Set as export plot"
    ),
  )
}
ringbauerServer <- function(id, r) {
  shiny::moduleServer(id, function(input, output, session) {
    RM <- shiny::reactive({
      shiny::req(input$grp != "none")
      get_ringbauer_measures(
        r$network(),
        input$grp,
        refs = input$refs
      )
    })
    var_levels <- shiny::reactive({
      shiny::req(input$grp != "none")
      igraph::vertex_attr(r$network(), input$grp) |> unique()
    })
    output$ringbauer_plot <- shiny::renderPlot({
      ringbauer_p()
    })
    ringbauer_p <- shiny::reactive({
      RM() |>
        plot_ringbauer(
          addSize = input$addSize,
          addPercent = input$addPercent,
          label_size = input$font_size
        )
      # grDevices::recordPlot()
    })
    output$homophily_plot <- shiny::renderPlot({
      homophily_p()
    })
    homophily_p <- shiny::reactive({
      RM() |>
        plot_homophily(
          ci = input$ci,
          show_sign = TRUE,
          pal = input$pal
        )
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateSelectInput(
        session,
        "grp",
        choices = c(
          "none",
          get_node_attributes(r$full_network(), "cat")
        )
      )
    })
    shiny::observeEvent(input$grp, {
      shiny::updateSelectInput(
        session,
        "refs",
        choices = var_levels()
      )
    })
    shiny::observeEvent(input$homophily_save, {
      r$export <- shiny::reactive(
        homophily_p()
      )
    })
    shiny::observeEvent(input$ringbauer_save, {
      r$export <- shiny::reactive(
        ringbauer_p()
      )
    })
  })
}
ringbauerApp <- function(network_input) {
  cat_vars <- get_node_attributes(network_input, "cat")
  r <- shiny::reactiveValues()
  r$network <- shiny::reactive({
    network_input
  })
  r$full_network <- shiny::reactive({
    network_input
  })
  r$export <- shiny::reactive({
    plot_default_image()
  })

  ui <- bslib::page_fluid(
    ringbauerInput("ringbauer", cat_vars),
    ringbauerOutput("ringbauer"),
    shiny::plotOutput("debug")
  )
  server <- function(input, output, session) {
    ringbauerServer("ringbauer", r = r)
    output$debug <- shiny::renderPlot({
      r$export()
    })
  }
  shiny::shinyApp(ui, server)
}

if (sys.nframe() == 5) {
  ringbauerApp(example_network) |> print()
}
