utils::globalVariables(
  c("df", "null")
)
#' Get pairwise differences for a categorical predictor in
#' an ergm model
#'
#' @param ergm_model fitted ermg model
#' @param term_string pred to perform pairwise on
#' @param max_cells limit on number of comparisons
#'
#' @returns pairwise tibble
#'
#' @export
#' @examples
#' ergms <- fit_ergms(example_network, "site", "nodemix")
#' ergm_pairwise(ergms[[1]], "site")
ergm_pairwise <- function(
  ergm_model,
  term_string,
  max_cells = 50
) {
  ergm_coefs <- stats::coef(object = ergm_model)
  ergm_vcov <- stats::vcov(object = ergm_model)
  ergm_network <- ergm_model$network

  checkmate::assert_numeric(ergm_coefs)

  if (
    !term_string %in%
      network::list.vertex.attributes(
        x = ergm_network
      )
  ) {
    rlang::abort(
      "term_string is not a vertex attribute of the network."
    )
  }

  target_cols <- base::grep(
    pattern = term_string,
    x = base::names(x = ergm_coefs),
    value = TRUE,
    fixed = TRUE
  )

  if (base::length(x = target_cols) == 0) {
    rlang::abort(
      "No coefficient names contain term_string."
    )
  }

  mple <- ergm::ergmMPLE(
    formula = ergm_model$formula,
    output = "dyadlist"
  )
  change_stats <- mple$predictor[, base::names(x = ergm_coefs), drop = FALSE]
  target_stats <- change_stats[, target_cols, drop = FALSE]

  vertex_values <- network::get.vertex.attribute(
    x = ergm_network,
    attrname = term_string
  )
  value_levels <- base::levels(x = base::as.factor(x = vertex_values))
  first_index <- base::match(
    x = vertex_values[mple$predictor[, "tail"]],
    table = value_levels
  )
  second_index <- base::match(
    x = vertex_values[mple$predictor[, "head"]],
    table = value_levels
  )

  if (!network::is.directed(x = ergm_network)) {
    lower_index <- base::pmin(first_index, second_index)
    second_index <- base::pmax(first_index, second_index)
    first_index <- lower_index
  }

  pair_order <- (first_index - 1) *
    base::length(x = value_levels) +
    second_index
  pair_labels <- base::paste(
    value_levels[first_index],
    value_levels[second_index],
    sep = "."
  )
  is_match <- first_index == second_index

  finite_coefs <- base::is.finite(x = ergm_coefs)

  if (!base::all(finite_coefs)) {
    dropped_cols <- base::names(x = ergm_coefs)[!finite_coefs]
    dropped_dyads <- base::rowSums(
      x = change_stats[, dropped_cols, drop = FALSE] != 0
    ) >
      0
    dropped_target <- base::rowSums(
      x = target_stats[,
        base::intersect(x = target_cols, y = dropped_cols),
        drop = FALSE
      ] !=
        0
    ) >
      0
    dropped_levels <- base::unique(
      x = pair_labels[dropped_target][base::order(pair_order[dropped_target])]
    )
    dropped_other <- base::setdiff(x = dropped_cols, y = target_cols)

    if (base::length(x = dropped_levels) > 0) {
      rlang::inform(base::paste0(
        "Left out, as the model has no finite estimate for them: ",
        base::paste(dropped_levels, collapse = ", ")
      ))
    }
    if (base::length(x = dropped_other) > 0) {
      rlang::inform(base::paste0(
        "Pairs involving these other terms were also left out: ",
        base::paste(dropped_other, collapse = ", ")
      ))
    }

    ergm_coefs <- ergm_coefs[finite_coefs]
    ergm_vcov <- ergm_vcov[finite_coefs, finite_coefs, drop = FALSE]
    target_cols <- base::setdiff(x = target_cols, y = dropped_cols)
    change_stats <- change_stats[!dropped_dyads, finite_coefs, drop = FALSE]
    target_stats <- target_stats[!dropped_dyads, target_cols, drop = FALSE]
    pair_order <- pair_order[!dropped_dyads]
    pair_labels <- pair_labels[!dropped_dyads]
    is_match <- is_match[!dropped_dyads]

    if (base::length(x = target_cols) == 0) {
      rlang::abort(
        "No finite coefficients remain for term_string."
      )
    }
  }

  cell_keys <- base::apply(
    X = target_stats,
    MARGIN = 1,
    FUN = base::paste,
    collapse = "_"
  )
  cell_ids <- base::match(x = cell_keys, table = base::unique(x = cell_keys))
  cells <- base::order(base::tapply(
    X = pair_order,
    INDEX = cell_ids,
    FUN = base::min
  ))

  if (base::length(x = cells) > max_cells) {
    rlang::abort(
      "Too many distinct dyad types, the term may be continuous or dyad-dependent."
    )
  }

  label_cell <- function(
    cell
  ) {
    in_cell <- cell_ids == cell
    cell_pairs <- base::unique(
      x = pair_labels[in_cell][base::order(pair_order[in_cell])]
    )
    if (base::length(x = cell_pairs) == 1) {
      base::return(cell_pairs)
    }
    if (base::all(is_match[in_cell])) {
      base::return("Match")
    }
    if (!base::any(is_match[in_cell])) {
      base::return("No Match")
    }
    base::paste(cell_pairs, collapse = ", ")
  }

  cell_labels <- base::vapply(
    X = cells,
    FUN = label_cell,
    FUN.VALUE = base::character(length = 1)
  )

  label_order <- base::order(cell_labels == "No Match")
  cells <- cells[label_order]
  cell_labels <- cell_labels[label_order]
  cell_stats <- target_stats[
    base::match(x = cells, table = cell_ids),
    ,
    drop = FALSE
  ]

  linfct_matrix <- base::matrix(
    data = base::colMeans(x = change_stats),
    nrow = base::length(x = cells),
    ncol = base::length(x = ergm_coefs),
    byrow = TRUE,
    dimnames = base::list(cell_labels, base::names(x = ergm_coefs))
  )
  linfct_matrix[, target_cols] <- cell_stats

  ergm_grid <- emmeans::emmobj(
    bhat = ergm_coefs,
    V = ergm_vcov,
    levels = stats::setNames(
      object = base::list(cell_labels),
      nm = term_string
    ),
    linfct = linfct_matrix,
    df = Inf,
    tran = "logit"
  )

  tab <- graphics::pairs(
    x = ergm_grid,
    type = "response",
    adjust = "tukey"
  ) |>
    tibble::as_tibble()
  tab |>
    dplyr::mutate(sign = add_stars(p.value)) |>
    dplyr::select(-null, -df)
}
get_pairwise_gt <- function(tab) {
  tab |>
    gt::gt() |>
    gt::fmt_number() |>
    gt::fmt_scientific(p.value) |>
    gt::tab_style_body(
      columns = p.value,
      style = gt::cell_fill(color = "lightblue"),
      fn = function(x) x <= 0.05
    ) |>
    gt::cols_label(
      contrast = "Contrast levels",
      odds.ratio = "Odds Ratio",
      z.ratio = "Ratio of Z-scores",
      p.value = "P-value",
      sign = ""
    )
}

if (sys.nframe() == 5) {
  ergms <- fit_ergms(example_network, "site", "nodemix")
  ergm_pairwise(ergms[[1]], "site") |> get_pairwise_gt() |> print()
}
