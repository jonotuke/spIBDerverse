#' cluster input
#' @noRd
clusteringInput <- function(id, all_vars) {
  clustering_vars <- internal_df() |>
    dplyr::filter(type == "clustering")

  shiny::tagList(
    bslib::accordion(
      open = NULL,
      bslib::accordion_panel(
        "Variable(s) selection",
        shiny::selectInput(
          shiny::NS(id, "cluster"),
          "Clustering algorithm",
          choices = stats::setNames(
            clustering_vars$name,
            clustering_vars$full_name
          ),
          selected = ".louvain"
        ),
        shiny::selectInput(
          shiny::NS(id, "pred"),
          "Variable(s) of interest",
          choices = c("none", all_vars)
        )
      ),
      bslib::accordion_panel(
        "Frequency matrix plot",
        icon = shiny::icon("table-cells"),
        shiny::numericInput(
          shiny::NS(id, "n_levels"),
          "Maximum matrix width (levels)",
          value = 10,
          min = 3,
          max = 30,
          step = 1
        ),
        shiny::numericInput(
          shiny::NS(id, "font"),
          "Font size",
          min = 5,
          max = 30,
          value = 20,
          step = 1
        ),
        palette_chooser(
          shiny::NS(id, "fill_pal"),
          "Fill palette",
          type = "cat"
        ),
        shiny::checkboxInput(
          shiny::NS(id, "no_dis"),
          "Remove cluster of disconnected nodes"
        )
      )
    )
  )
}
#' cluster output
#' @noRd
clusteringOutput <- function(id) {
  shiny::tagList(
    DT::dataTableOutput(
      shiny::NS(id, "tab")
    ),
    shiny::uiOutput(
      shiny::NS(id, "freq_plot")
    ),
    shiny::uiOutput(
      shiny::NS(id, "tree")
    ),
    shiny::uiOutput(
      shiny::NS(id, "ca")
    )
  )
}
#' cluster server
#' @noRd
clusteringServer <- function(id, r) {
  shiny::moduleServer(id, function(input, output, session) {
    cluster_df <- shiny::reactive({
      get_clustering_measures(r$network(), input$pred, input$cluster)
    })
    output$tab <- DT::renderDataTable({
      df <- cluster_df()
      digits <- input$digits
      if (is.null(digits) || is.na(digits) || digits < 0) {
        digits <- 0
      }
      num_cols <- df |>
        dplyr::select(dplyr::where(is.double)) |>
        names()
      tab <- DT::datatable(df)
      if (length(num_cols) > 0) {
        tab <- DT::formatRound(tab, columns = num_cols, digits = digits)
      }
      tab
    })
    output$freq_plot <- shiny::renderUI({
      shiny::req(input$pred, input$pred != "none")
      shiny::tagList(
        shiny::h3("Clusters versus predictor"),
        shiny::plotOutput(
          shiny::NS(id, "conf_mat")
        ),
        shiny::actionButton(shiny::NS(id, "save_conf"), "Set as export plot")
      )
    })
    output$tree <- shiny::renderUI({
      shiny::req(input$pred, input$pred != "none")
      shiny::tagList(
        shiny::h3("Tree plot"),
        shiny::plotOutput(
          shiny::NS(id, "tree_plot")
        ),
        shiny::actionButton(
          shiny::NS(id, "save_tree_plot"),
          "Set as export plot"
        )
      )
    })
    output$ca <- shiny::renderUI({
      shiny::req(ca_plot())
      shiny::tagList(
        shiny::h3("Correspondence Analysis plot"),
        shiny::plotOutput(shiny::NS(id, "ca_plot")),
        shiny::actionButton(
          shiny::NS(id, "save_ca_plot"),
          "Set as export plot"
        )
      )
    })
    output$conf_mat <- shiny::renderPlot({
      conf_mat()
    })
    conf_mat <- shiny::reactive({
      shiny::req(input$pred != "none")
      tryCatch(
        plot_clustering_confusion(
          g = r$network(),
          pred = input$pred,
          cluster = input$cluster,
          n_levels = input$n_levels,
          base_size = input$font,
          fill_pal = input$fill_pal,
          no_dis = input$no_dis
        ),
        error = function(w) {
          shiny::validate(shiny::need(FALSE, conditionMessage(w)))
        },
        warning = function(e) {
          shiny::validate(shiny::need(FALSE, conditionMessage(e)))
        }
      )
    })

    output$tree_plot <- shiny::renderPlot({
      tree_plot()
    })

    tree_plot <- shiny::reactive({
      shiny::req(input$pred != "none")
      tryCatch(
        plot_cluster_hc(
          g = r$network(),
          pred = input$pred,
          cluster = input$cluster,
          no_dis = input$no_dis
        ),
        error = function(e) {
          shiny::validate(shiny::need(FALSE, conditionMessage(e)))
        }
      )
    })

    output$ca_plot <- shiny::renderPlot({
      ca_plot()
    })
    ca_plot <- shiny::reactive({
      shiny::req(input$pred != "none")
      tryCatch(
        plot_ca_clusters(
          g = r$network(),
          pred = input$pred,
          cluster = input$cluster,
          no_dis = input$no_dis
        ),
        error = function(e) {
          shiny::validate(shiny::need(FALSE, conditionMessage(e)))
        }
      )
    })

    # EXPORT FIGS ----
    shiny::observeEvent(input$save_tree_plot, {
      r$export <- tree_plot
    })
    shiny::observeEvent(input$save_conf, {
      r$export <- conf_mat
    })
    shiny::observeEvent(input$save_ca_plot, {
      r$export <- ca_plot
    })

    shiny::observeEvent(r$full_network(), {
      shiny::updateSelectInput(
        session,
        "pred",
        choices = c(
          "none",
          get_node_attributes(
            r$full_network(),
            "all"
          )
        )
      )
    })
  })
}
#' cluster app
#' @noRd
clusteringApp <- function(network_input) {
  cat_var <- get_node_attributes(
    network_input,
    "all",
  )
  ui <- shiny::fluidPage(
    theme = bslib::bs_theme(version = 5),
    clusteringInput("cluster", cat_var),
    clusteringOutput("cluster")
  )
  server <- function(input, output, session) {
    r <- shiny::reactiveValues()

    r$network <- shiny::reactive(network_input)
    r$full_network <- shiny::reactive(network_input)
    clusteringServer("cluster", r = r)
  }
  shiny::shinyApp(ui, server)
}

if (sys.nframe() == 5) {
  clusteringApp(example_network) |> print()
}
