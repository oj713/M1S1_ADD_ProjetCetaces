source("scripts_finals/setup.R")

#############################################
# SECTION C. Choix du meilleur variable de profondeur
#############################################

cetaces <- get_cetaces() |>
  mutate(profondeur_log = log(profondeur_m),
         secteur = factor(secteur, levels = c("Plaine abyssale", "Talus", "Canyon", "Plateau")))
cetaces_p <- cetaces |> filter(presence)

# correlation between depth & coastal distance
cor(cetaces$profondeur_m, cetaces$distance_cote_km)

# Suite of models to test best depth variable
vars_bathy <- list(Profondeur = "profondeur_m", 
                   ProfondeurLog = "profondeur_log",
                   Secteur = "secteur", 
                   DistanceCote = "distance_cote_km")

m_full <- MASS::glm.nb( nb_groupes_observes ~ offset(log(effort_km)) + etat_mer_beaufort +
    espece_dominante*( secteur + profondeur_m + distance_cote_km ),
    data = cetaces_p )

m_proflogdist <- 
  MASS::glm.nb( nb_groupes_observes ~ offset(log(effort_km)) + etat_mer_beaufort +
                  espece_dominante*( profondeur_log + distance_cote_km ),
                data = cetaces_p ) |> step(trace = F)

m_suite <- vars_bathy |> lapply(
  \(v) MASS::glm.nb(nb_groupes_observes ~ offset(log(effort_km)) + etat_mer_beaufort + espece_dominante*get(v), 
                    data = cetaces_p) |>
    step(trace = F)) |>
  c(list(
    "All" = m_full,
    "log(Prof) + Dist" = m_proflogdist
  ))

# Table of chosen depth variable + AIC
m_suite |> 
  lapply(AIC) |> 
  stack() |> 
  select("Model" = ind, "AIC" = values) |>
  arrange(AIC)

# Best model is "Secteur"
m_suite$Secteur |> summary()

# Test if there's a significant difference from "All"
# no significant difference thus we keep the simpler model
anova(m_suite$Secteur, m_suite$All, test = "Chisq") # Verify usage conditions
library(DHARMa)

sim_res <- DHARMa::simulateResiduals(
  fittedModel = m_suite$Secteur,
  n = 1000
)
# Verify usage conditions -- normal plot() function on raw model is not appropriate
# qq plot verifies that our residuals follow the negative binomial distribution
# non-horizontal quantile residuals could be indicative of missing variables, we still have explicative variables to examine
plot(sim_res)

###### Do effectively same thing for presence/absence

m_full <- glm(presence ~ 
                log(effort_km) + etat_mer_beaufort + secteur + profondeur_m + distance_cote_km,
              family = "binomial", data = cetaces )

m_proflogdist <- glm(presence ~ 
                       log(effort_km) + etat_mer_beaufort + profondeur_log + distance_cote_km,
                     family = "binomial", data = cetaces )

m_suite <- vars_bathy |> lapply(
  \(v) glm(presence ~ log(effort_km) + etat_mer_beaufort + get(v), 
            family = "binomial", data = cetaces) |>
    step(trace = F)) |>
  c(list(
    "All" = m_full,
    "log(Prof) + Dist" = m_proflogdist
  ))

# Table of chosen depth variable + AIC
m_suite |> 
  lapply(AIC) |> 
  stack() |> 
  select("Model" = ind, "AIC" = values) |>
  arrange(AIC)

# Best model is "Secteur"
m_suite$Secteur |> summary()
anova(m_suite$Secteur, m_suite$All, test = "Chisq")
