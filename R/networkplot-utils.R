# HELPERS ----
keep_selected <- function(current, choices) {
  if (isTRUE(current %in% choices)) current else unname(choices[1])
}

network_vars <- function(net, ...) {
  list(
    all_vars = get_node_attributes(net, ...),
    cat_vars = get_node_attributes(net, "cat", ...),
    edge_vars = igraph::edge_attr_names(net),
    num_vars = get_node_attributes(net, "num", ...),
    label_vars = get_node_attributes(net, "all", trim_levels = FALSE, ...)
  )
}

# A typed "\n" in a text box arrives as a backslash followed by "n";
# turn it into a real newline so ggplot2 breaks the legend title there.
as_newline <- function(x) {
  if (is.null(x)) x else gsub("\\n", "\n", x, fixed = TRUE)
}

# Settings shared by plot_network() and plot_staticmap().
network_plot_args <- function(input) {
  args <- list(
    lat = input$lat,
    long = input$lon,
    connected = input$connected,
    edge = input$edge,
    edge_legend = input$edge_legend,
    edge_trans = input$edge_trans,
    edge_label = input$edge_label,
    label = input$label,
    label_size = input$label_size,
    label_filter = input$label_filter,
    label_inc = input$label_inc,
    label_exc = input$label_exc,
    label_col = input$label_col,
    fill = input$fill,
    fill_label = input$fill_label,
    shape = input$shape,
    shape_label = input$shape_label,
    size = input$size,
    size_label = input$size_label,
    fill_legend = input$fill_legend,
    outline_legend = input$outline_legend,
    shape_legend = input$shape_legend,
    size_legend = input$size_legend,
    alpha_legend = input$alpha_legend,
    node_size = input$node_size,
    fill_pal = input$fill_pal,
    outline_col = input$outline_col,
    outline_label = input$outline_label,
    col_pal = input$col_pal,
    outline_width = input$outline_width,
    alpha = input$alpha,
    alpha_label = input$alpha_label,
    jitter = input$jitter
  )

  title_args <- c(
    "edge_label",
    "fill_label",
    "outline_label",
    "shape_label",
    "size_label",
    "alpha_label"
  )
  args[title_args] <- lapply(args[title_args], as_newline)
  args
}

# UI ----
# Text box for a legend title; `what` names the legend, e.g. "fill".
legend_title_input <- function(id, what) {
  shiny::textInput(
    id,
    label = stringr::str_glue("{stringr::str_to_sentence(what)} legend title"),
    value = "",
    placeholder = stringr::str_glue("Defaults to the {what} variable name")
  ) |>
    hover_tooltip(
      stringr::str_glue(
        "Text shown as the title of the {what} legend. ",
        "Leave blank to use the variable name."
      )
    )
}

# Checkbox to switch a legend on / off; `what` names the legend, e.g. "fill".
legend_show_input <- function(id, what) {
  shiny::checkboxInput(
    id,
    label = stringr::str_glue("Show {what} legend"),
    value = TRUE
  )
}

var_select <- function(id, label, vars) {
  shiny::selectInput(
    id,
    label = label,
    choices = c("none", vars),
    selected = "none"
  )
}

network_ui <- function(
  id,
  all_vars,
  cat_vars,
  edge_vars,
  num_vars,
  label_vars,
  first_panel = c("Nodes", "Location"),
  open = FALSE,
  show_layout = TRUE
) {
  ns <- shiny::NS(id)
  first_panel <- match.arg(first_panel)

  panels <- list(
    # NODES ----
    Nodes = bslib::accordion_panel(
      "Nodes",
      icon = shiny::icon("circle"),
      shiny::checkboxInput(
        ns("internals"),
        label = "Include centrality and clustering as variables",
        value = TRUE
      ),
      # Not needed when the nodes are placed by lat/lon (static map)
      if (show_layout) {
        shiny::selectInput(
          ns("layout"),
          label = "Node layout",
          choices = c(
            "Nicely" = "nicely",
            "Circle" = "circle",
            "Sphere" = "sphere",
            "Davidson-Harel" = "dh",
            "Fruchterman-Reingold" = "fr",
            "Kamada-Kawai" = "kk",
            "multidimensional scaling" = "mds"
          ),
          selected = "nicely"
        )
      },
      shiny::hr(),
      var_select(ns("fill"), "Node fill variable", all_vars),
      shiny::selectInput(
        ns("fill_pal"),
        label = "Fill palette",
        choices = "default"
      ),
      legend_title_input(ns("fill_label"), "fill"),
      legend_show_input(ns("fill_legend"), "fill"),
      shiny::hr(),
      var_select(
        ns("outline_col"),
        "Node outline colour variable",
        all_vars
      ),
      shiny::selectInput(
        ns("col_pal"),
        label = "Outline colour palette",
        choices = "default"
      ),
      legend_title_input(ns("outline_label"), "outline colour"),
      legend_show_input(ns("outline_legend"), "outline colour"),
      shiny::numericInput(
        ns("outline_width"),
        "Node outline width",
        min = 1,
        max = 5,
        value = 1,
        step = 1
      ),
      shiny::hr(),
      var_select(ns("shape"), "Node shape variable", cat_vars),
      legend_title_input(ns("shape_label"), "shape"),
      legend_show_input(ns("shape_legend"), "shape"),
      shiny::hr(),
      var_select(ns("size"), "Node size variable", all_vars),
      legend_title_input(ns("size_label"), "size"),
      legend_show_input(ns("size_legend"), "size"),
      shinyWidgets::numericRangeInput(
        ns("node_size"),
        "Lower and upper node size",
        step = 1,
        value = c(1, 20)
      ),
      shiny::hr(),
      var_select(ns("alpha"), "Node alpha variable", num_vars),
      legend_title_input(ns("alpha_label"), "alpha"),
      legend_show_input(ns("alpha_legend"), "alpha"),
      shiny::hr(),
      shiny::radioButtons(
        ns("connected"),
        label = "Unconnected node visualisation",
        choices = c("Show", "Grey out", "Hide"),
        selected = "Show"
      ) |>
        hover_tooltip(
          "How to treat the unconnected nodes in the network plot."
        )
    ),

    # EDGES ----
    Edges = bslib::accordion_panel(
      "Edges",
      icon = shiny::icon("arrows-left-right"),
      var_select(ns("edge"), "Edge variable", edge_vars),
      legend_title_input(ns("edge_label"), "edge"),
      shiny::checkboxInput(
        ns("edge_legend"),
        label = "Add edge legend",
        value = TRUE
      ),
      shiny::selectInput(
        ns("edge_trans"),
        label = "Edge Transformation",
        choices = c(
          "None" = "identity",
          "Log2" = "log2",
          "Log10" = "log10",
          "Ln" = "log",
          "1/x" = "reciprocal",
          "Sqrt" = "sqrt",
          "Arcsin-sqrt" = "asn"
        ),
        selected = "identity"
      ) |>
        hover_tooltip(
          "Method to scale the edge values and legend. 
          Either None, log2, log10, ln, 1/x, sqrt, z-score or a arcsin transformation."
        )
    ),

    # LABELS ----
    Labels = bslib::accordion_panel(
      "Labels",
      icon = shiny::icon("tag"),
      var_select(ns("label"), "Label text variable", label_vars),
      shiny::numericInput(
        ns("label_size"),
        "Label size",
        min = 1,
        max = 20,
        value = 4
      ),

      var_select(
        ns("label_filter"),
        "Label filter variable",
        label_vars
      ) |>
        hover_tooltip("Variable used to filter label text"),
      shiny::textInput(ns("label_inc"), "Label inclusion string"),
      shiny::textInput(ns("label_exc"), "Label exclusion string"),
      shiny::radioButtons(
        ns("label_col"),
        label = "Label colour",
        choices = c("black", "white", "adaptive"),
        selected = "black"
      )
    ),

    # LOCATION ----
    Location = bslib::accordion_panel(
      "Location",
      icon = shiny::icon("location-dot"),
      var_select(ns("lat"), "Latitude variable", all_vars),
      var_select(ns("lon"), "Longitude variable", all_vars),
      shinyWidgets::numericRangeInput(
        ns("jitter"),
        "Node position jitter",
        value = c(0, 0),
        separator = "x|y",
        min = 0
      ) |>
        hover_tooltip(paste(
          "Moves each node by a small random amount (in degrees) so that",
          "nodes sharing the same location don't sit on top of each other."
        ))
    )
  )

  # Put the chosen panel first, keep the rest in their original order
  panel_order <- c(first_panel, setdiff(names(panels), first_panel))

  rlang::exec(
    bslib::accordion,
    !!!unname(panels[panel_order]),
    open = open,
    multiple = TRUE
  )
}

# SERVER ----

# Keeps the network_ui() choices in sync with the current network, and the
# palette choices in sync with the type of the chosen fill / outline column.
# `choices` is an optional function of the network returning a named list of
# choices that override the defaults (see staticmapServer()).
network_ui_server <- function(input, session, r, choices = NULL) {
  palettes <- get_palettes()

  attr_type <- function(var) {
    net <- r$full_network()
    if (is.null(net) || is.null(var) || var == "none") {
      return(NA_character_)
    }
    if (is.numeric(igraph::vertex_attr(net, var))) "continuous" else "discrete"
  }

  pal_choices <- function(type) {
    if (is.na(type)) {
      return("default")
    }
    c(
      "default",
      palettes |>
        dplyr::filter(type == !!type) |>
        dplyr::pull(name) |>
        sort()
    )
  }

  update_choices <- function(id, choices) {
    shiny::updateSelectInput(
      session,
      id,
      choices = choices,
      selected = keep_selected(input[[id]], choices)
    )
  }

  link_palette <- function(var_id, pal_id) {
    type <- shiny::reactive(attr_type(input[[var_id]]))
    shiny::observeEvent(type(), update_choices(pal_id, pal_choices(type())))
    type
  }

  # Attribute choices for a new network
  shiny::observeEvent(list(r$full_network(), input$internals), {
    net <- r$full_network()
    shiny::req(net)

    vars <- lapply(
      network_vars(net, inc_internals = input$internals),
      function(x) c("none", x)
    )

    new_choices <- list(
      fill = vars$all_vars,
      outline_col = vars$all_vars,
      label = vars$label_vars,
      label_filter = vars$label_vars,
      lat = vars$all_vars,
      lon = vars$all_vars,
      shape = vars$cat_vars,
      size = vars$all_vars,
      alpha = vars$num_vars,
      edge = vars$edge_vars
    )
    if (is.function(choices)) {
      new_choices <- utils::modifyList(new_choices, choices(net))
    }

    new_choices <- lapply(new_choices, pretty_choices)
    for (nm in names(new_choices)) {
      update_choices(nm, new_choices[[nm]])
    }
  })

  invisible(list(
    fill_type = link_palette("fill", "fill_pal"),
    col_type = link_palette("outline_col", "col_pal")
  ))
}
network_app_values <- function(net) {
  shiny::reactiveValues(
    network = shiny::reactive(net),
    full_network = shiny::reactive(net),
    export = shiny::reactive(plot_default_image())
  )
}
palette_chooser <- function(
  id,
  label = "Palette",
  type = c("num", "cat"),
  palettes = get_palettes()
) {
  type <- match.arg(type)
  pal_type <- c(num = "continuous", cat = "discrete")[[type]]
  choices <- c(
    "default",
    palettes |>
      dplyr::filter(.data$type == pal_type) |>
      dplyr::pull("name") |>
      sort()
  )

  shiny::selectInput(
    id,
    label = label,
    choices = choices,
    selected = "default"
  )
}
