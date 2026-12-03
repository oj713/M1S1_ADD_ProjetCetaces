cetaces <- read.csv("Cetaces_Transects.csv", sep= ";", dec=".", skip=1)

plouf <- cetaces

plouf$nb_groupes_observes_pondere = plouf$nb_groupes_observes / plouf$effort_km
plouf$nb_groupes_observes_pondere
as.character(plouf$etat_mer_beaufort)

library(ggplot2)

Whale_ploting_1 <- ggplot(data=plouf)+
  geom_violin(aes(x=etat_mer_beaufort,group = etat_mer_beaufort,y=nb_groupes_observes,fill = etat_mer_beaufort))+
  theme_minimal()
Whale_ploting_1

Whale_ploting_2 <- ggplot(data=plouf)+
  geom_violin(aes(x=etat_mer_beaufort,group = etat_mer_beaufort,y=nb_groupes_observes_pondere,fill = etat_mer_beaufort))+
  theme_minimal()
Whale_ploting_2

