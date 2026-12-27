source("scripts_finals/setup.R")

# Récupère le jeu de données
cetaces <- get_cetaces()

# Regarder la structure du dataframe
glimpse(cetaces)

###### Section B.1 ######## 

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

# GLM B1.1
res_b11_nolog <- glm(presence ~ effort_km * etat_mer_beaufort, family = binomial, data = cetaces) |>
  step(trace = FALSE)
# AIC de la version avec l'effort d'échantillonnage sans transformation
summary(res_b11_nolog)$aic

res_b11 <- glm(presence ~ log(effort_km) * etat_mer_beaufort, family = binomial, data = cetaces) |>
  step(trace = FALSE)

# AIC de la version avec le logarithme d'échantillonage a un meilleur AIC 
summary(res_b11)
# test n'a pas de valeur p
anova(res_b11, res_b11_nolog, test = "Chisq")

coef(res_b11)

# Confusion matrix, pour la précision
predicted_cetaces_from_res_b11 <- predict(res_b11, cetaces, type="response")
confusionMatrix(cetaces$presence |> factor(), 
                (predicted_cetaces_from_res_b11 >= 0.5) |> factor())

# GLM B1.2
cetaces_p <- filter(cetaces, presence)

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

res_b12_poisson <- glm(nb_groupes_observes ~ (log(effort_km) + etat_mer_beaufort + taille_groupe_moyenne)*espece_dominante, 
                       data = cetaces_p, family = poisson(link = "log"))

# La distribution est-elle surdispersée ?
deviance(res_b12_poisson) / df.residual(res_b12_poisson)

# La distribution étant surdispersée, nous remplaçons la distribution poisson avec une distribution binomiale negative
res_b12_all <- MASS::glm.nb(nb_groupes_observes ~ (log(effort_km) + etat_mer_beaufort + taille_groupe_moyenne)*espece_dominante, 
                    data = cetaces_p) |>
  step(trace = TRUE)

# Le modèle conserve toute variable (sans intéraction), bien que le p-value pour taille_groupe_moyenne soit supérieur à 0.05
summary(res_b12_all)

# On enlève manuellement la taille moyenne des groupes et teste si le modèle diffère significativement du res_b12_all
res_b12 <- MASS::glm.nb(nb_groupes_observes ~ log(effort_km) + etat_mer_beaufort + espece_dominante, data = cetaces_p)
# p-value > 0.05, pas de différence
anova(res_b12_all, res_b12, test="Chisq")

# Figure B.2.2.
plottable <- with(cetaces_p,
                  expand.grid(effort_km = seq(from = min(effort_km), to=max(effort_km), length.out=100),
                              espece_dominante = unique(espece_dominante),
                              etat_mer_beaufort=unique(etat_mer_beaufort)))
preds <- predict(res_b12, plottable, type = "response")
plottable <- plottable |> mutate(pred = preds, across(etat_mer_beaufort, as.numeric))
ggplot(plottable, aes(x = effort_km, y = pred, col = etat_mer_beaufort,
                      group = etat_mer_beaufort)) +
  geom_line() + theme_bw() + 
  facet_wrap(~espece_dominante) + 
  scale_color_viridis(direction = -1) + 
  labs(x = "Effort d'échantillonage", y = "Nombre de groupes observés estimé", col = "État de Mer")


