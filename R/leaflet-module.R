leafletInput <- function(id, all_vars) {
  shiny::tagList(
    bslib::accordion(
      bslib::accordion_panel(
        "Latitude/longitude",
        icon = shiny::icon("location-dot"),
        shiny::selectInput(
          shiny::NS(id, "lat"),
          label = "Latitude variable",
          choices = c("none", all_vars),
          selected = "none"
        ),
        shiny::selectInput(
          shiny::NS(id, "lon"),
          label = "Longitude variable",
          choices = c("none", all_vars),
          selected = "none"
        )
      ),
      bslib::accordion_panel(
        "Nodes",
        icon = shiny::icon("circle"),
        shiny::selectInput(
          shiny::NS(id, "leaflet_col"),
          label = "Node colour variable",
          choices = c("none", all_vars),
          selected = "none"
        ),
        shiny::checkboxGroupInput(
          shiny::NS(id, "label"),
          label = "Node label variable",
          choices = all_vars
        ),
        shiny::checkboxInput(
          shiny::NS(id, "keep_names"),
          label = "Keep names in label",
          value = TRUE
        )
      ),
      bslib::accordion_panel(
        "Background",
        icon = shiny::icon("map"),
        shiny::selectInput(
          shiny::NS(id, "tile"),
          "Background map",
          choices = c(
            "Default",
            "Terrain",
            "Background"
          ),
          selected = "Default"
        )
      )
    )
  )
}
leafletOutput <- function(id) {
  shiny::tagList(
    leaflet::leafletOutput(
      shiny::NS(id, "map"),
      height = "800px"
    )
  )
}
leafletServer <- function(id, r) {
  shiny::moduleServer(id, function(input, output, session) {
    output$map <- leaflet::renderLeaflet({
      shiny::validate(
        shiny::need(
          input$lat != "none" & input$lon != "none",
          "Choose latitude and longitude attributes to draw the map."
        )
      )
      if (input$lat != "none" & input$lon != "none") {
        plot_leaflet(
          r$network(),
          input$lat,
          input$lon,
          input$leaflet_col,
          input$tile,
          label = input$label,
          keep_names = input$keep_names
        )
      }
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateSelectInput(
        session,
        "lat",
        choices = c("none", get_node_attributes(r$full_network()))
      )
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateSelectInput(
        session,
        "lon",
        choices = c("none", get_node_attributes(r$full_network()))
      )
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateSelectInput(
        session,
        "leaflet_col",
        choices = c(
          "none",
          get_node_attributes(r$full_network())
        )
      )
    })
    shiny::observeEvent(r$full_network(), {
      shiny::updateCheckboxGroupInput(
        session,
        "label",
        choices = get_node_attributes(r$full_network())
      )
    })
  })
}
leafletApp <- function(network_input) {
  all_vars <- get_node_attributes(network_input)
  r <- shiny::reactiveValues()
  r$full_network <- shiny::reactive({
    network_input
  })
  r$network <- shiny::reactive({
    network_input
  })
  ui <- shiny::fluidPage(
    leafletInput("leaflet", all_vars),
    leafletOutput("leaflet")
  )
  server <- function(input, output, session) {
    network <- shiny::reactive(network_input)
    x <- leafletServer(
      "leaflet",
      r = r
    )
  }
  shiny::shinyApp(ui, server)
}
