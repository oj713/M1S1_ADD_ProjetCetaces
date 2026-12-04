cetaces <- read.csv("Cetaces_Transects.csv", sep= ";", dec=".", skip=1)

cobaye <- cetaces[,5:13]

#=============Test de la normalité===============#

shapiro.test(cobaye$effort_km)
#p-value = 1.39e-12 => normale

shapiro.test(cobaye$etat_mer_beaufort)
#p-value = 6.138e-14 => normale

shapiro.test(cobaye$profondeur_m)
#p-value < 2.2e-16 => normale

shapiro.test(cobaye$distance_cote_km)
#p-value = 3.041e-11 => normale

shapiro.test(cobaye$sst_c)
#p-value < 2.2e-16 => normale

shapiro.test(cobaye$chlorophylle_mgm3)
#p-value < 2.2e-16 => normale

shapiro.test(cobaye$nb_groupes_observes)
#p-value < 2.2e-16 => normale

shapiro.test(cobaye$taille_groupe_moyenne)
#p-value < 2.2e-16 => normale