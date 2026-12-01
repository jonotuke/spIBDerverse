#' centrality input
#' @noRd
centralityInput <- function(id, cat_vars) {
  shiny::tagList(
    shiny::checkboxGroupInput(
      shiny::NS(id, "centrality"),
      "Measure(s) to analyse",
      choices = c(
        "Degree" = ".degree",
        "Closeness" = ".closeness",
        "Betweenness" = ".betweenness",
        "Eigencentrality" = ".eigencentrality"
      ),
      selected = ".degree"
    ),
    shiny::checkboxGroupInput(
      shiny::NS(id, "preds"),
      "Variable(s) of interest",
      choices = cat_vars
    ),
    shiny::numericInput(
      shiny::NS(id, "places"),
      label = "Decimal places",
      min = 0,
      max = 10,
      step = 1,
      value = 2
    ),

    palette_chooser(
      id = shiny::NS(id, "pal"),
      label = "Palette",
      type = "cat"
    ),
    shiny::checkboxInput(
      shiny::NS(id, "rotate"),
      "Rotate x-axis labels"
    ),
    shiny::checkboxInput(
      shiny::NS(id, "log"),
      "Log-transform y-axis"
    ),
    shiny::actionButton(
      shiny::NS(id, "run_sim"),
      "Run permutation test",
      icon = shiny::icon("arrows-rotate"),
      class = "btn-primary"
    )
  )
}
#' centrality output
#' @noRd
centralityOutput <- function(id) {
  shiny::tagList(
    DT::dataTableOutput(
      shiny::NS(id, "tab")
    ),
    shiny::downloadButton(
      shiny::NS(id, "down"),
      "Download table"
    ),
    shiny::plotOutput(
      shiny::NS(id, "hist")
    ),

    shiny::actionButton(
      shiny::NS(id, "save"),
      "Set as export plot"
    ),
    shiny::uiOutput(
      shiny::NS(id, "kw_test")
    ),
    shiny::uiOutput(
      shiny::NS(id, "dunn_test")
    ),
  )
}
#' centrality server
#' @noRd
centralityServer <- function(id, r) {
  shiny::moduleServer(id, function(input, output, session) {
    central_df <- shiny::reactive({
      get_centrality_measures(r$network(), input$preds)
    })
    output$tab <- DT::renderDataTable({
      DT::datatable({
        central_df()
      }) |>
        DT::formatRound(
          c(
            ".degree",
            ".closeness",
            ".betweenness",
            ".eigencentrality"
          ),
          input$places
        )
    })
    output$down <- shiny::downloadHandler(
      filename = function() {
        paste0(lubridate::today(), "-centrality.tsv")
      },
      content = function(file) {
        readr::write_tsv(
          central_df(),
          file
        )
      }
    )
    output$hist <- shiny::renderPlot({
      p()
    })
    p <- shiny::reactive({
      validate_try(
        plot_centrality(
          r$network(),
          centrality = input$centrality,
          preds = input$preds,
          rotate = input$rotate,
          pal = input$pal,
          log_trans = input$log
        )
      )
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateCheckboxGroupInput(
        session,
        "preds",
        choices = c(
          get_node_attributes(r$full_network(), "cat")
        )
      )
    })
    shiny::observeEvent(input$save, {
      r$export <- shiny::reactive(
        p()
      )
    })
    centrality_test <- shiny::reactive({
      shiny::req(input$preds)
      test_centralities(
        r$network(),
        centrality = input$centrality,
        preds = input$preds
      )
    })
    output$dunn_test <- shiny::renderUI({
      shiny::req(input$preds)
      tbl <- centrality_test() |>
        get_dunn_gt()

      shiny::tagList(
        shiny::h3("Pairwise comparison based on Dunn test statistic"),
        tbl
      )
    }) |>
      shiny::bindEvent(input$run_sim)
    output$kw_test <- shiny::renderUI({
      shiny::req(input$preds)
      tbl <- centrality_test() |>
        get_kw_gt()

      shiny::tagList(
        shiny::h3("Pairwise comparison based on Kruskal-Wallis test statistic"),
        tbl
      )
    }) |>
      shiny::bindEvent(input$run_sim)
  })
}
#' centrality app
#' @noRd
centralityApp <- function(network_input) {
  cat_var <- get_node_attributes(network_input, "cat")
  ui <- shiny::fluidPage(
    centralityInput("central", cat_var),
    centralityOutput("central")
  )
  server <- function(input, output, session) {
    r <- shiny::reactiveValues()

    r$network <- shiny::reactive(network_input)
    r$full_network <- shiny::reactive(network_input)
    centralityServer("central", r = r)
  }
  shiny::shinyApp(ui, server)
}

if (sys.nframe() == 5) {
  centralityApp(example_network) |> print()
}
