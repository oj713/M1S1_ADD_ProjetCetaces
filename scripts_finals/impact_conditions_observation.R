source("scripts_finals/setup.R")

#############################################
# SECTION B. Impacts des conditions d’observation
#############################################

# Récupère le jeu de données
cetaces <- get_cetaces()
cetaces_p <- cetaces |> filter(presence)

# Regarder la structure du dataframe
glimpse(cetaces)

###### Section B.0 ########

# Modèle qui test la décision d'utiliser un offset
res_b0_presence <- glm(presence ~ log(effort_km), data = cetaces, family = binomial)
res_b0_nbgroupes <- MASS::glm.nb(nb_groupes_observes ~ log(effort_km), data = cetaces)

# Coefs très proche à 1
summary(res_b0_presence)
summary(res_b0_nbgroupes)

###### Section B.1. ######## 
# L’observation d’un cétacé dépend-t-elle des conditions d’observation ?

# Figure B.1.1
presence_vs_effort <- 
  ggplot(cetaces, aes(x = presence, y = effort_km, fill = presence, group = presence)) + 
  geom_boxplot() + theme(legend.position = "none") + theme_bw() +
  labs(x = "Cétacé observé", y = "Effort d'échantillonnage (km)", fill = "Cétacé Observé")

etatdemer_vs_effort <- ggplot(cetaces, aes(x = etat_mer_beaufort, fill = presence)) + 
  geom_bar(position = "fill") + theme_bw() +
  scale_y_continuous(labels = scales::percent) +
  labs(y = "Pourcentage d'observations", x = "État de Mer (Échelle Beaufort)", fill = "Cétacé Observé")

ggarrange(etatdemer_vs_effort, presence_vs_effort, 
          common.legend = TRUE, legend = "bottom")


# GLM
res_b11 <- glm(presence ~ offset(log(effort_km)) + etat_mer_beaufort, family = binomial, data = cetaces) |>
  step()

summary(res_b11)

# Calcul de la sensibilité
pred_c <- predict(res_b11, cetaces, type="response")
confusionMatrix((pred_c >= 0.5) |> factor(levels = c(FALSE, TRUE)), 
                cetaces$presence |> factor(levels = c(FALSE, TRUE)),
                positive = "TRUE")

###### Section B.2. ######## 
# Le nombre de groupes observés dépend-t-il des conditions d’observation ?

require(grid)
# Figure B.2.1. Visualiser les données
quant_plots <- list(
    "Effort d'échantillonage (km)" = "effort_km", 
    "Taille moyenne des groupes" = "taille_groupe_moyenne"
  ) |>
  imap(\(var, title) 
       ggplot(cetaces_p, aes(x = get(var), y = nb_groupes_observes, col = espece_dominante)) +
         geom_point(alpha = 0.7) + theme_bw() + theme(legend.position = "none") + labs(x = title, y = NULL, col = NULL))
  
common_legend <- get_legend(quant_plots[[1]] + theme(legend.position = "bottom"))

ggarrange(plotlist = c(
    ggplot(cetaces_p, aes(x = etat_mer_beaufort, y = nb_groupes_observes, group = etat_mer_beaufort)) +
        geom_boxplot() + theme_bw() + labs(x = "État de Mer", y = NULL),
    ggplot(cetaces_p, aes(x = espece_dominante, y = nb_groupes_observes, group = espece_dominante, fill = espece_dominante)) +
      geom_boxplot() + theme_bw() + labs(x = "Espèce Dominante", y = NULL) + 
      theme(legend.position = "none", axis.text.x = element_text(angle = 15, hjust = 1)),
    quant_plots
  ),
  ncol = 2, nrow = 2
) |>
  annotate_figure(left = textGrob("Nombre de groupes observés", rot = 90, vjust = 0.75, gp = gpar(cex = 1)),
                  bottom = common_legend)

nrow(cetaces_p) # 298

res_b12_poisson <- glm(nb_groupes_observes ~ offset(log(effort_km)) + (etat_mer_beaufort + taille_groupe_moyenne)*espece_dominante, 
                       data = cetaces_p, family = poisson(link = "log"))

# La distribution est-elle surdispersée ?
deviance(res_b12_poisson) / df.residual(res_b12_poisson)

# La distribution étant surdispersée, nous remplaçons la distribution poisson avec une distribution binomiale negative
res_b12_all <- MASS::glm.nb(nb_groupes_observes ~ offset(log(effort_km)) + (etat_mer_beaufort + taille_groupe_moyenne)*espece_dominante, 
                    data = cetaces_p) |>
  step(trace = TRUE)

# Le modèle conserve toute variable (sans intéraction), bien que les p-values pour taille_groupe_moyenne et état de mer soient supérieur à 0.05
summary(res_b12_all)

# On enlève manuellement ces variables et teste si le modèle diffère significativement du res_b12_all
res_b12_maxsimplified <- MASS::glm.nb(nb_groupes_observes ~ offset(log(effort_km)) + espece_dominante, 
                        data = cetaces_p)
# p-value < 0.05, différence significative (trop de simplification)
anova(res_b12_maxsimplified, res_b12_all, test="Chisq")

res_b12 <- MASS::glm.nb(nb_groupes_observes ~ offset(log(effort_km)) + espece_dominante + etat_mer_beaufort, 
                        data = cetaces_p)
# p-value > 0.05, pas de différence. On garde ce modèle.
anova(res_b12, res_b12_all, test="Chisq")

summary(res_b12)

# Verify usage conditions
library(DHARMa)

# Generate simulated residuals
sim_res <- DHARMa::simulateResiduals(
  fittedModel = res_b12,
  n = 1000
)
# Verify usage conditions -- normal plot() function on raw model is not appropriate
# qq plot verifies that our residuals follow the negative binomial distribution
# non-horizontal quantile residuals could be indicative of missing variables - good thing we're going to add environmental conditions later
plot(sim_res)


# Figure B.2.2.
plottable <- with(cetaces_p,
                  expand.grid(effort_km = seq(from = 0, to=max(effort_km), length.out=100),
                              espece_dominante = unique(espece_dominante),
                              etat_mer_beaufort=unique(etat_mer_beaufort)))
preds <- predict(res_b12, plottable, type = "response")
plottable <- plottable |> mutate(pred = preds)
ggplot(plottable, aes(x = effort_km, y = pred, col = etat_mer_beaufort)) +
  # Observation data
  geom_point(data = cetaces_p,  aes(y = nb_groupes_observes, size = "Observations"), alpha = 0.3) +
  # Prediction data
  geom_line(aes(linewidth = "Prédictions")) + theme_bw() + 
  # Separate plots by species
  facet_wrap(~espece_dominante) + 
  scale_color_manual(values = c("red", "goldenrod1", "green2", "blue", "purple")) +
  labs(x = "Effort d'échantillonage (km)", 
       y = "Nombre de groupes observés", 
       col = "État de Mer",
       size = "Type de données",
       linewidth = "Type de données") +
  # Hacky solution for line vs. shape legend
  scale_size_manual(values = c("Observations" = 1.5, "Prédictions" = 1.5), limits = c("Observations", "Prédictions")) +
  scale_linewidth_manual(values = c("Observations" = .5, "Prédictions" = .5), limits = c("Observations", "Prédictions")) +
  # Also replacing default icons for color legend
  guides(color = 
           guide_legend(order = 1, override.aes = list( shape = 15, linetype = 0, alpha = 1, cex = 3)),
         size = 
           guide_legend(override.aes = list(linetype = c("blank", "solid"), shape = c(16, NA), alpha = 1)))
  


