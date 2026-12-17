utils::globalVariables(c(".data", "application_area_de", "culture_de", "leaf_culture_de"))
#' Resolve culture specifications to their lowest hierarchical level
#'
#' Resolves culture levels in a dataset to their lowest hierarchical level (leaf
#' nodes) using a parent-child relationship dataset derived from a culture tree
#' using the German culture names. Only German culture names are supported. If
#' no match is found, the function assigns `NA` to the `leaf_culture_de` column.
#' If `correct_culture_names` is set to `TRUE`, the function corrects variations
#' in the naming of aggregated culture groups with "allg.".
#'
#' @importFrom utils hasName
#' @importFrom stringr str_detect str_replace
#' @importFrom rlang sym :=
#' @importFrom dplyr case_when mutate
#' @importFrom lubridate year
#' @param dataset A data frame or tibble containing the data to be processed. It
#'   should include a column that represents the culture information to be
#'   resolved.
#' @param srppp An [srppp_dm] object. From this object the relations from each
#'   culture to the leaf cultures (lowest level in the hierarchical tree) are
#'   used, which are stored as attribute `culture_leaf_df` of the culture tree,
#'   which is itself stored as an attribute of the object.
#'   If this is set to NULL and [srppphist] is installed, the mappings from 
#'   [srppphist::srppp_culture_leaf_mappings] are used, with the information
#'   on the year to use either stemming from the `year` argument, or, if that
#'   is set to 'auto' (default), from the columns 'year' or 'date' in the 
#'   `dataset` argument.
#' @param year The year to assume for the mapping of cultures to leaf cultures.
#'   See the argument `srppp` for details. If set to 'auto', and no 'year'
#'   or 'date' column is present in the `dataset`, the latest year covered in 
#'   `srppphist` is used.
#' @param culture_column (Optional) A character string specifying the column in
#'   the dataset that contains the culture information to be resolved. Defaults
#'   to `"culture_de"`.
#' @param correct_culture_names If this argument is set to `TRUE`, the following
#'   corrections will be applied: In the `culture_tree`, and consequently in the
#'   `culture_leaf_df`, there are variations in the naming of aggregated culture
#'   groups with "allg.". For example, both "Obstbau allg." and "allg. Obstbau"
#'   exist. The information about the leaf nodes is only available in one of
#'   these terms. Therefore, the information from the term containing the leaf
#'   nodes is transferred to the corresponding "allg. ..." term.
#' @param application_area_column (Optional). A character string specifing the
#'   name of the column in dataset containing application area information.
#'   Default is "application_area_de".
#' @param resolve_culture_allg If this argument is set to `TRUE`, the culture
#'   "allg." is resolved to their lowest hierarchical level. The information on
#'   the application area is additionally used to resolve the culture "allg." to
#'   the lowest hierarchical level. For example if the culture "allg." is used
#'   in the application area "Obstbau", only the leaf cultures of the culture
#'   "Obstbau" are used to resolve the culture "allg.". If the application area
#'   is not found in the culture tree, all leaf cultures are used to resolve the
#'   culture "allg.".
#'
#' @return
#' A data frame or tibble with the same structure as the input
#' `dataset`, but with an additional column `"leaf_culture_de"` that contains
#' the resolved leaf culture levels. For cultures, that are not defined
#' in the register, the leaf culture is set to `NA`.
#'
#' @details The `resolve_cultures` function processes the input dataset as
#' follows
#'
#' **Leaf Node Resolution**: The cultures in the specified column of the dataset are resolved to their
#' lowest hierarchical level (leaf nodes) based on the `culture_leaf_df`
#' mapping.
#'
#' The result is an expanded dataset that includes an additional column
#' (`leaf_culture_de`) containing the resolved cultures at their lowest level.
#'
#' @export
#' @examples
#' example_dataset_1 <- data.frame(
#'   substance_de = c("Spirotetramat", "Spirotetramat", "Spirotetramat", "Spirotetramat"),
#'   pNbr = c(7839, 7839, 7839, 7839),
#'   use_nr = c(5, 7, 18, 22),
#'   application_area_de = c("Obstbau", "Obstbau", "Obstbau", "Obstbau"),
#'   culture_de = c("Birne", "Kirsche", "Steinobst", "Kernobst"),
#'     pest_de = c("Birnblattsauger", "Kirschenfliege", "Blattläuse (Röhrenläuse)", "Spinnmilben"))
#'
#' # Same as above, but with culture name "Kirschen" instead of "Kirsche"
#' example_dataset_2 <- data.frame(
#'   substance_de = c("Spirotetramat", "Spirotetramat", "Spirotetramat", "Spirotetramat"),
#'   pNbr = c(7839, 7839, 7839, 7839),
#'   use_nr = c(5, 7, 18, 22),
#'   application_area_de = c("Obstbau", "Obstbau", "Obstbau", "Obstbau"),
#'   culture_de = c("Birne", "Kirschen", "Steinobst", "Kernobst"),
#'   pest_de = c("Birnblattsauger", "Kirschenfliege", "Blattläuse (Röhrenläuse)", "Spinnmilben"))
#'
#' if (requireNamespace("srppphist")) {
#'   # If we do not specify the 'srppp' argument, the mapping from the current year is used
#'   resolve_cultures(example_dataset_1)
#'  
#'   # For the modified dataset, we get NA for the leaf culture of "Kirschen"
#'   resolve_cultures(example_dataset_2)
#' }
#'
#' \donttest{
#' library(srppp)
#' sr <- try(srppp_dm())
#'
#' if (inherits(sr, "try-error")) {
#'   sr <- system.file("testdata/Daten_Pflanzenschutzmittelverzeichnis_2024-12-16.zip",
#'       package = "srppp") |>
#'     srppp_xml_get_from_path(from = "2024-12-16") |>
#'     srppp_dm()
#' }
#'
#' # Example showing how cereals "Getreide" are resolved
#' example_dataset_3 <- data.frame(
#'   substance_de = "Pirimicarb",
#'   pNbr = 2210,
#'   use_nr = 3,
#'   application_area_de = "Feldbau",
#'   culture_de = "Getreide",
#'   pest_de = "Blattläuse (Röhrenläuse)")
#'
#' resolve_cultures(example_dataset_3, sr)
#'
#' # Example resolving ornamental plants ("Zierpflanzen")
#' example_dataset_4 <- data.frame(
#'  substance_de = "Metaldehyd",
#'  pNbr = 6142L,
#'  use_nr = 1L,
#'  application_area_de = "Zierpflanzen",
#'  culture_de = "Zierpflanzen allg.", 
#'  pest_de = "Ackerschnecken/Deroceras Arten")
#'
#' resolve_cultures(example_dataset_4, sr)
#'
#' # Illustrate the resolution of the culture "allg."
#' example_dataset_5 <- data.frame(
#'   substance_de = c("Kupfer (als Oxychlorid)", "Metaldehyd", "Metaldehyd", "Schwefel"),
#'   pNbr = c(585, 1090, 1090, 38),
#'   use_nr = c(12, 4, 4, 1),
#'   application_area_de = c("Weinbau", "Obstbau", "Obstbau", "Beerenbau"),
#'   culture_de = c("allg.", "allg.", "allg.", "Brombeere"),
#'   pest_de = c("Graufäule (Botrytis cinerea)", "Wegschnecken/Arion Arten",
#'     "Wegschnecken/Arion Arten", "Gallmilben"))
#'
#' resolve_cultures(example_dataset_5, sr, resolve_culture_allg = FALSE)
#' resolve_cultures(example_dataset_5, sr)
#' if (requireNamespace("srppphist")) {
#'   # We can specify an earlier version of the register, but loading srppp_list is slow
#'   resolve_cultures(example_dataset_5, srppphist::srppp_list[["2014"]])
#'   # We can also simply give the year as an argument or include it in the dataset
#'   resolve_cultures(example_dataset_5, year = 2014)
#' }
#'
#' # Illustrate the resolution of "Obstbau allg.", which does not have children in
#' # the XML files, but which should have children, because Obstbau allg. is
#' # not a leaf culture.
#' example_dataset_6 <- data.frame(
#'   substance_de = c("Schwefel"),
#'   pNbr = c(3561),
#'   use_nr = c(4),
#'   application_area_de = c("Obstbau"),
#'   culture_de = c("Obstbau allg."),
#'   pest_de = c("Wühl- oder Schermaus") )
#'
#' resolve_cultures(example_dataset_6, sr,
#'   correct_culture_names = FALSE)
#' resolve_cultures(example_dataset_6, sr,
#'   correct_culture_names = TRUE)
#' }
resolve_cultures <- function(dataset, srppp = NULL, year = "auto",
  culture_column = "culture_de", application_area_column = "application_area_de",
  correct_culture_names = TRUE, resolve_culture_allg = TRUE)
{
  if ("was_allg" %in% names(dataset)) {
    cli::cli_abort("{.var was_allg} is a reserved temporary column name used by {.fn resolve_cultures}; please rename it in {.arg dataset} before calling.")
  }

  if ("leaf_culture_de" %in% names(dataset)) {
    cli::cli_abort("{.var leaf_culture_de} is a reserved column name used by {.fn resolve_cultures}; please rename it in {.arg dataset} before calling.")
  }

  if (is.null(srppp)) {
    culture_leaf_df <- srppphist::srppp_culture_leaf_mappings
    join_by_year <- TRUE

    # Set the year as described in the documentation of arguments 'srppp' and 'year'
    if (identical(year, "auto")) {
      if (!hasName(dataset, "year")) {
        if (!hasName(dataset, "date")) dataset["year"] <- max(lubridate::year(srppphist::srppp_xml_dates))
        else dataset["year"] <- lubridate::year(dataset[["date"]])
      }
    } else {
      dataset["year"] <- year
    }

  } else {
    # We take the mapping from the argument srppp, not from srppphist, so we
    # do not need the year
    culture_leaf_df <- attr(attr(srppp, "culture_tree"), "culture_leaf_df")
    join_by_year <- FALSE
  }

  corrected_cultures <- FALSE

  if (correct_culture_names) {
        culture_leaf_df <- culture_leaf_df |>
      mutate(culture_de = case_when(
        str_detect(culture_de, "allg\\.") ~ str_replace(culture_de, "(.*) allg\\.", "allg. \\1"),
        TRUE ~ culture_de
      ) |> trimws())

    # Store original culture names
    original_cultures <- dataset[[culture_column]]

    # Reorganization of culture names
    dataset <- dataset |>
      mutate(!!sym(culture_column) := case_when(
        str_detect(!!sym(culture_column), "allg\\.") ~ str_replace(!!sym(culture_column), "(.*) allg\\.", "allg. \\1"),
        TRUE ~ !!sym(culture_column)
      ) |> trimws())

    # Check if any cultures were corrected
    corrected_cultures <- any(original_cultures != dataset[[culture_column]])

    if (corrected_cultures) {
      # Add new column with corrected names
      dataset[[paste0(culture_column, "_corrected")]] <- dataset[[culture_column]]
      # Restore original names in the main column
      dataset[[culture_column]] <- original_cultures

      dataset <- dataset |>
      mutate(!!sym(culture_column) := !!sym(paste0(culture_column, "_corrected"))) |>
        select(-all_of(paste0(culture_column, "_corrected")))
    }
  }

  # Index of rows with "allg." in the culture column
  allg_rows <- dataset[[culture_column]] == "allg."

  # Save whether the original culture value is exactly "allg." (temporary helper column)
  dataset[["was_allg"]] <- dataset[[culture_column]] == "allg."

  if (resolve_culture_allg & any(allg_rows)) {

    if (join_by_year) {
      join_spec_allg <- c("application_area_de", "year")
      names(join_spec_allg) <- c(application_area_column, "year")

      # The mapping from application area to leaf cultures per year is prepared in srppphist
      app_area_leaf_mapping <- srppphist::srppp_app_area_leaf_mappings
    } else {
      join_spec_allg <- "application_area_de"
      names(join_spec_allg) <- application_area_column

      # We prepare the mapping from application area to leaf cultures here
      app_area_leaf_mapping <- culture_leaf_df |> 
        filter(grepl("^allg\\.", culture_de)) |>
        mutate(application_area_de = gsub("^allg\\. ", "", culture_de)) |>
        select(application_area_de, leaf_culture_de)
    }

    allg_data_resolved <- dataset[allg_rows, ] |>
      left_join(app_area_leaf_mapping, by = join_spec_allg, relationship = "many-to-many")

    allg_data_resolved[culture_column] <- allg_data_resolved["leaf_culture_de"]

    allg_data_resolved["leaf_culture_de"] <- NULL

    # Replace "allg." rows in the original dataset with expanded rows
    dataset <- dataset[!allg_rows, ]
    dataset <- rbind(dataset, allg_data_resolved)
  }

  if (join_by_year) {
    join_spec_final <- c("culture_de", "year")
    names(join_spec_final) <- c(culture_column, "year")
  } else {
    join_spec_final <- "culture_de"
    names(join_spec_final) <- culture_column
  }

  expanded_data <- dataset |>
    left_join(culture_leaf_df, by = join_spec_final, relationship = "many-to-many") |>
    mutate(
      !!sym(culture_column) := if_else(
        .data[["was_allg"]],
        "allg.",
        .data[[culture_column]]
      )
    ) |>
    select(-all_of("was_allg"))

  return(expanded_data)
}
