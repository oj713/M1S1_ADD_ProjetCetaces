suppressPackageStartupMessages({
  library(ggplot2)
  library(tidyverse)
  library(viridis)
  library(ggpubr)
  library(rstatix)
  library(DescTools)
  library(caret) # confusion matrix
})

#' Récupère le jeu de données avec les transformations standardisées
#' @return df, observations simulées des cétacés
get_cetaces <- function() {
  read.table("jeux_de_donnees/Cetaces_Transects.csv", header = TRUE, sep = ";", dec = ".", comment.char = "#") |>
    filter(etat_mer_beaufort < 5) |>
    mutate(across(c(secteur, saison, etat_mer_beaufort), as.factor), 
           presence = presence == 1)
}

#' Récupère que les données avec l'observation d'un cétacé
#' @return df, observations simulées des cétacés avec presence = TRUE
get_cetaces_presence <- function() {
  get_cetaces() |> filter(presence)
}
