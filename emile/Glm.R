cetaces <- read.csv("Cetaces_Transects.csv", sep= ";", dec=".", skip=1)

cobaye <- cetaces[,1:13]

library(ggplot2)
gg <- ggplot(cetaces, aes(x=nb_groupes_observes))
gg <- gg + geom_histogram(binwidth=1, colour="black", 
                          aes(y=..density.., fill=..count..))
gg <- gg + scale_fill_gradient("Count", low="#DCDCDC", high="#7C7C7C") + 
  labs(x="Diversité",title="Distribution variable d'intérêt")
gg
#==============modèle linéaire général============#

Big_regression <- lm(nb_groupes_observes ~ effort_km * profondeur_m * distance_cote_km * sst_c * chlorophylle_mgm3, data = cobaye)
anova(Big_regression)
#significatifs : effort_km, profondeur, distance_cote, sst, chloro, profondeur:distance, effort_km:chloro, profondeur:distance:chloro, effort:profondeur:distance:chloro

Big_regression_mieux <- lm(nb_groupes_observes ~ effort_km + profondeur_m + distance_cote_km + sst_c + chlorophylle_mgm3 + profondeur_m:distance_cote_km + effort_km:chlorophylle_mgm3, data = cobaye)
anova(Big_regression_mieux)

anova(Big_regression,Big_regression_mieux)

s2 <- summary(Big_regression_mieux); c2 <- coef(Big_regression_mieux)

par(mfrow = c(2, 2))
plot(Big_regression_mieux)
par(mfrow = c(1, 1))

#mon y est pas continue => non respect des conditions d'applications

#==============modèle linéaire généralisé============#

#1) étude des variables explicative

summary(cobaye[,c(1:13)])

plot(cobaye[,c(5,7,8,9,10,11)])

Big_poisson_regression <- glm(nb_groupes_observes ~ secteur * saison * effort_km * profondeur_m * distance_cote_km * sst_c * chlorophylle_mgm3, data = cobaye, family = poisson)
anova(Big_poisson_regression)

Big_Poisson_regression_mieux <- glm(nb_groupes_observes ~ effort_km + profondeur_m + distance_cote_km + sst_c + chlorophylle_mgm3 + profondeur_m:distance_cote_km + effort_km:chlorophylle_mgm3, data = cobaye)

#===========binomiale négative============#

library(DescTools) 
res <- MASS::glm.nb(nb_groupes_observes ~ effort_km, data = cetaces |> filter(presence)) 