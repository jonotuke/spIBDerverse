#' ergm input
#' @noRd
ergmInput <- function(id, all_vars, g) {
  shiny::tagList(
    bslib::accordion(
      bslib::accordion_panel(
        "Variable selection",
        shiny::checkboxGroupInput(
          shiny::NS(id, "preds"),
          "Predictors variable(s)",
          choices = all_vars
        ) |>
          hover_tooltip(
            htmltools::HTML(
              "Select the predictors to include in the model. 
          For each variable you can choose which level of complexity 
          to include. If a categorical value has only two levels, 
          then nodematch(diff) and nodemix are equivalent, and nodemix 
          is removed.
      <br><br>
        Quantitative: nodecov (sum of values) or absdiff (absolute 
      difference in values
      <br><br>
        Categorical: nodematch (do the variables match or not), 
      nodematch(diff) (do the variables match or not, and if so, 
      which level is it) or nodemix (the combination of levels).
      <br><br>
        See https://doi.org/10.1093/genetics/iyag053 for full details."
            )
          ),
        shiny::uiOutput(
          shiny::NS(id, "pred_types")
        ),
        shiny::actionButton(
          shiny::NS(id, "fit_models"),
          "Fit models",
          icon = shiny::icon("arrows-rotate"),
          class = "btn-primary"
        )
      ),
      bslib::accordion_panel(
        "Model selection",

        shiny::radioButtons(
          shiny::NS(id, "measure"),
          label = "Measure",
          choices = c(
            "AIC",
            "BIC"
          ),
          selected = "BIC"
        ) |>
          hover_tooltip(
            "Use AIC or BIC for model selection. We suggest BIC 
        based on a simulation study."
          ),
        shiny::checkboxInput(
          shiny::NS(id, "top_n"),
          label = "Show top n models"
        ),
        shiny::numericInput(
          shiny::NS(id, "n"),
          label = "Number of models",
          value = 5
        ),
        shiny::numericInput(
          shiny::NS(id, "text_size"),
          label = "Text size",
          min = 5,
          value = 8
        ),
        shiny::sliderInput(
          shiny::NS(id, "text_angle"),
          label = "Text angle",
          min = 0,
          max = 90,
          value = 90,
          step = 15
        ) |>
          hover_tooltip(
            "Change the angle at which the x-axis model names appear. 
        Useful when long names make the model selection plot too small."
          ),
        shiny::checkboxInput(
          shiny::NS(id, "abbr"),
          label = "Abbreviate models"
        ) |>
          hover_tooltip(
            "Shorten the model names on the model selection plot."
          )
      ),
      bslib::accordion_panel(
        "Model output",
        shiny::radioButtons(
          shiny::NS(id, "ergm_coef"),
          label = "Estimate to show in plot",
          choices = c(
            "Variable effect measure" = "theta",
            "Change in log odds" = "phi"
          ),
          selected = "phi"
        ) |>
          hover_tooltip(
            "Report model coefficients as just coefficients, or with the 
        fold change effect of the variable."
          ),
        palette_chooser(
          shiny::NS(id, "pal"),
          type = "cat"
        ),
        shiny::checkboxInput(
          shiny::NS(id, "ergm_trim"),
          label = "Remove infinite estimates from plot",
          value = TRUE
        )
      )
    ),
  )
}
#' ergm output
#' @noRd
ergmOutput <- function(id) {
  shiny::tagList(
    shiny::uiOutput(
      shiny::NS(id, "bic")
    ),
    shiny::uiOutput(
      shiny::NS(id, "coef")
    )

    # shiny::verbatimTextOutput(
    #   shiny::NS(id, "debug")
    # )
  )
}
#' ergm server
#' @noRd
ergmServer <- function(id, r) {
  shiny::moduleServer(id, function(input, output, session) {
    ergm <- shiny::reactive({
      shiny::withProgress(message = "Fitting models", value = 0, {
        withCallingHandlers(
          fit_ergms(
            r$network(),
            input$preds,
            pred_type_vec(),
            refs = nodemix_levels(),
            progress = function(i, n, model) {
              shiny::incProgress(
                1 / n,
                detail = sprintf("%d of %d", i, n)
              )
            }
          ),
          ergm_missing_nodes_warning = function(w) {
            shiny::showNotification(
              conditionMessage(w),
              type = "warning",
              duration = 10
            )
            invokeRestart("muffleWarning")
          }
        )
      })
    }) |>
      shiny::bindEvent(input$fit_models)
    r$ergm <- shiny::reactive({
      shiny::req(selected_rows_data())
      ergm()[[selected_rows_data()]]
    })
    output$ergm_aic_tab <- DT::renderDataTable({
      DT::datatable(ergm_bic()) |>
        DT::formatRound(
          columns = c('AIC', 'BIC'),
          digits = 2
        )
    })
    ergm_bic <- shiny::reactive({
      get_ergm_bic(
        ergm()
      )
    })
    selected_rows_data <- shiny::reactive({
      s <- input$ergm_aic_tab_rows_selected
      if (length(s)) {
        # the table shows shortened names (levels2 removed), but ergm() is
        # named with the full formulas, so map back before looking models up
        ergm_bic()[s, , drop = FALSE] |>
          dplyr::pull(Model) |>
          ergm_model_lookup(ergms = ergm())
      }
    })
    output$bic <- shiny::renderUI({
      shiny::req(ergm())
      shiny::tagList(
        shiny::h4("ERGMs"),
        shiny::plotOutput(
          shiny::NS(id, "ergm_aic_plot"),
          height = "600px"
        ),
        shiny::actionButton(
          shiny::NS(id, "bic_save"),
          "Set as export plot"
        ),
        DT::dataTableOutput(
          shiny::NS(id, "ergm_aic_tab")
        )
      )
    })
    output$coef <- shiny::renderUI({
      shiny::req(selected_rows_data())
      shiny::tagList(
        shiny::h4("ERGMs coefficients"),
        shiny::plotOutput(
          shiny::NS(id, "ergm_coef_plot")
        ),
        shiny::uiOutput(
          shiny::NS(id, "coef_save_ui")
        ),
        shiny::h4("Coefficients table"),
        gt::gt_output({
          shiny::NS(id, "ergm_coef_tab")
        })
      )
    })
    bic_plot <- shiny::reactive({
      plot_ergm_bic(
        ergm(),
        text_size = input$text_size,
        text_angle = input$text_angle,
        abbr = input$abbr,
        measure = input$measure,
        top_n = input$top_n,
        n = input$n
      )
    })
    output$ergm_aic_plot <- shiny::renderPlot({
      bic_plot()
    })
    coef_plot <- shiny::reactive({
      plot_ergm_coef(
        ergm(),
        type = input$ergm_coef,
        trim = input$ergm_trim,
        models = selected_rows_data(),
        pal = input$pal
      )
    })
    output$ergm_coef_plot <- shiny::renderPlot({
      coef_plot()
    })
    output$coef_save_ui <- shiny::renderUI({
      p <- tryCatch(coef_plot(), error = function(e) NULL)
      shiny::req(p)
      shiny::actionButton(
        session$ns("coef_save"),
        "Set as export plot"
      )
    })
    output$ergm_coef_tab <- gt::render_gt({
      shiny::req(selected_rows_data())
      tab_ergm_coef(
        ergm(),
        models = selected_rows_data()
      ) |>
        get_ergm_coef_gt()
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateCheckboxGroupInput(
        session,
        "preds",
        choices = get_node_attributes(r$full_network())
      )
    })
    shiny::observeEvent(input$bic_save, {
      r$export <- shiny::reactive(
        bic_plot()
      )
    })
    shiny::observeEvent(input$coef_save, {
      r$export <- shiny::reactive(
        coef_plot()
      )
    })
    output$pred_types <- shiny::renderUI({
      purrr::map(
        input$preds,
        \(x) {
          make_ergm_ui(
            x,
            r$network(),
            x,
            id,
            selected = shiny::isolate(input[[x]]),
            selected_levels = shiny::isolate(
              input[[nodemix_levels_id(x)]]
            )
          )
        }
      )
    })
    pred_type_vec <- shiny::reactive({
      purrr::map_chr(
        input$preds,
        \(x) stringr::str_c(input[[x]], collapse = "|")
      )
    })
    nodemix_levels <- shiny::reactive({
      purrr::map(
        purrr::set_names(input$preds),
        \(x) {
          if ("nodemix" %in% input[[x]]) {
            input[[nodemix_levels_id(x)]]
          }
        }
      )
    })
    # output$debug <- shiny::renderPrint({
    #   if (length(input$preds) == 0) {
    #     cat("No predictors selected\n")
    #     return(invisible())
    #   }
    #   print(input$preds)
    #   print(pred_type_vec())
    #   print(nodemix_levels())
    #   print(ergm())
    # })
  })
}
#' id of the nodemix level picker for a predictor
#' @noRd
nodemix_levels_id <- function(pred) {
  paste0(pred, "_nodemix_ref")
}
#' ergm ui
#' @noRd
make_ergm_ui <- function(
  pred,
  g,
  label,
  id,
  selected = NULL,
  selected_levels = NULL
) {
  if (!is.null(pred)) {
    type <- class(igraph::vertex_attr(g, pred))
  } else {
    type <- "non selected"
  }
  if (type == "numeric") {
    choices <- c("nodecov", "absdiff")
  } else if (type == "character") {
    var_levels <- levels(factor(igraph::vertex_attr(g, pred)))
    if (length(var_levels) <= 2) {
      choices <- c("nodematch", "nodematch(diff)")
    } else {
      choices <- c("nodematch", "nodematch(diff)", "nodemix")
    }
  } else {
    return(NULL)
  }
  # keep the previous selection if there is one (and it is still valid),
  # otherwise (newly added predictor) select every option
  selected <- intersect(selected, choices)
  if (length(selected) == 0) {
    selected <- choices
  }
  type_id <- shiny::NS(id, label)
  type_input <- shiny::checkboxGroupInput(
    type_id,
    label = pred,
    choices = choices,
    selected = selected
  )
  if (!"nodemix" %in% choices) {
    return(type_input)
  }
  # level picker for nodemix, only visible while nodemix is ticked.
  # A checkboxGroupInput's JS value is an array (or null if nothing ticked).
  shiny::tagList(
    type_input,
    shiny::conditionalPanel(
      condition = sprintf(
        "input['%1$s'] && input['%1$s'].indexOf('nodemix') !== -1",
        type_id
      ),
      shiny::selectizeInput(
        shiny::NS(id, nodemix_levels_id(label)),
        label = paste(pred, "baseline comparison level"),
        choices = var_levels,
        selected = intersect(selected_levels, var_levels),
        multiple = TRUE,
        options = list(
          maxItems = 2,
          placeholder = "Choose two levels"
        )
      ) |>
        hover_tooltip(
          "Choose one or two levels. Choosing one 
      level defines that as a repeated level (A = A/A), 
      choosing two levels define the combination (A B = A/B)."
        )
    )
  )
}
#' ergm app
#' @noRd
ergmApp <- function(network_input) {
  all_vars <- get_node_attributes(network_input)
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
  r$ergm <- shiny::reactive({
    NULL
  })

  ui <- shiny::fluidPage(
    theme = bslib::bs_theme(version = 5),
    ergmInput("ergm", all_vars, network_input),
    shiny::verbatimTextOutput(outputId = "debug"),
    ergmOutput("ergm"),
    shiny::plotOutput("export")
  )

  server <- function(input, output, session) {
    network <- shiny::reactive(network_input)
    ergmServer("ergm", r = r)
    output$export <- shiny::renderPlot({
      r$export()
    })
  }
  shiny::shinyApp(ui, server)
}

if (sys.nframe() == 5) {
  ergmApp(example_network_8) |> print()
}
