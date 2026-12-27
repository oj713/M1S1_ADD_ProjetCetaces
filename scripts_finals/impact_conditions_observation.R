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
anova(res_b11, res_b11_nolog, test = "Chisq")

coef(res_b11)

# Confusion matrix
predicted_cetaces_from_res_b11 <- predict(res_b11, cetaces, type="response")
confusionMatrix(cetaces$presence |> factor(), 
                (predicted_cetaces_from_res_b11 >= 0.5) |> factor())
