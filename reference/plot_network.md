# Plot a network

Plot a network

## Usage

``` r
plot_network(
  g,
  seed = 2026,
  connected = "Show",
  layout = "nicely",
  lat = "none",
  long = "none",
  jitter = c(0, 0),
  edge = "none",
  edge_legend = TRUE,
  edge_trans = "identity",
  edge_label = NULL,
  label = "none",
  label_filter = "none",
  label_size = 4,
  label_inc = "",
  label_exc = "",
  label_col = "black",
  fill = "none",
  fill_label = NULL,
  fill_legend = TRUE,
  shape = "none",
  shape_label = NULL,
  shape_legend = TRUE,
  size = "none",
  size_label = NULL,
  size_legend = TRUE,
  outline_col = "none",
  outline_label = NULL,
  outline_legend = TRUE,
  alpha = "none",
  alpha_label = NULL,
  alpha_legend = TRUE,
  node_size = c(2, 10),
  fill_pal = "default",
  col_pal = "default",
  outline_width = 1,
  legend_size = 4,
  legend_stroke = 1,
  convert_nas = TRUE
)
```

## Arguments

- g:

  An igraph network.

- seed:

  Random seed used for the node layout.

- connected:

  How to treat unconnected (isolated) nodes: "Show" leaves them as they
  are, "Hide" removes them from the plot, and "Grey out" draws them (and
  their labels) with an alpha of 0.1. The layout is always computed on
  the full network, so the other nodes don't move.

- layout:

  node layout

- lat, long:

  Vertex attributes holding latitude and longitude. Supply both to use a
  geographic layout, or neither for a force-directed layout.

- jitter:

  Maximum random shift (in degrees) applied to each node's longitude and
  latitude, so nodes in the same place don't overlap. Only used with a
  geographic layout (`lat`/`long` supplied); ignored otherwise.
  Reproducible via `seed`.

- edge:

  Edge attribute mapped to line width (numeric) or line type (anything
  else).

- edge_legend:

  Show the edge legend?

- edge_trans:

  Transformation applied to a numeric `edge` mapping.

- edge_label:

  Title for the edge legend. Defaults to the name of the `edge`
  attribute.

- label:

  Vertex attribute used for node labels.

- label_filter:

  Vertex attribute that `label_inc` / `label_exc` are matched against.
  Defaults to `label`.

- label_size:

  Label text size.

- label_inc:

  Regular expression; only labels matching it are shown.

- label_exc:

  Regular expression; labels matching it are hidden.

- label_col:

  Label colour: `"adaptive"` picks black or white per node for contrast
  against its fill (black when `fill` isn't mapped), or any fixed colour
  such as `"black"` or `"white"`. The adaptive choice uses APCA
  contrast, adapted from the internal `ideal_fgnd_color()` function in
  the gt package (Iannone et al., <https://github.com/rstudio/gt>, MIT
  licence).

- fill:

  Vertex attribute mapped to node fill.

- fill_label, outline_label, shape_label, size_label, alpha_label:

  Legend labels

- fill_legend, outline_legend, shape_legend, size_legend, alpha_legend:

  Show the legend for that aesthetic? Ignored when it isn't mapped.

- shape:

  Vertex attribute mapped to node shape.

- size:

  Vertex attribute mapped to node size.

- outline_col:

  Vertex attribute mapped to node outline colour

- alpha:

  Vertex attribute to use for mapping for node alpha

- node_size:

  Upper and lower node size

- fill_pal:

  Fill palette name.

- col_pal:

  Colour palette name.

- outline_width:

  width of node outline

- legend_size:

  Fixed size of the node symbols in the legend keys, regardless of
  `node_size` or any `size` mapping.

- legend_stroke:

  Fixed outline width of the node symbols in the legend keys, regardless
  of `outline_width`.

- convert_nas:

  boolean to convert missing nodes attr from NA to unknown

## Value

A ggplot object.

## Examples

``` r
plot_network(example_network)
```
