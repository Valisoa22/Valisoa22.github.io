# Ouvrir le dossier projet_session. Exécuter les instructions dans l'ordre.
# Les montants sont en milliers de dollars US et les quantités en kg.
# Le symbole |> transmet le tableau à l'instruction qui suit.
library(dplyr)
library(ggplot2)

# 1. Importer les tableaux WITS en conservant les zéros des codes SH.
achats <- read.csv("data/imports.csv", colClasses = "character")
ventes <- read.csv("data/exports.csv", colClasses = "character")

# 2. Retirer les virgules de milliers avant de convertir en nombres.
# Exemple : "4,875.17" devient 4875.17.
achats <- achats |>
  mutate(annee = as.integer(year),
         valeur = as.numeric(gsub(",", "", value_1000usd)),
         kilos = as.numeric(gsub(",", "", kg)))

# Les pays de l'Union européenne figurent déjà séparément.
ventes <- ventes |>
  filter(reporter != "European Union") |>
  mutate(annee = as.integer(year),
         valeur = as.numeric(gsub(",", "", value_1000usd)))

# stopifnot interrompt le calcul si une condition n'est pas satisfaite.
stopifnot(nrow(achats) == 58)
stopifnot(all(achats$kilos > 0), all(achats$valeur > 0))
stopifnot(all(nchar(achats$hs6) == 6), all(ventes$annee == 2024))
stopifnot(!anyDuplicated(achats[c("hs6", "year", "partner")]))

# 3. Distinguer le total toutes origines du montant acheté au partenaire.
monde <- achats |>
  filter(partner == "World") |>
  select(hs6, annee, marche = valeur, volume = kilos)

flux <- achats |>
  filter(partner != "World") |>
  select(hs6, annee, origine = partner, destination = reporter,
         bilateral = valeur, kilos)

# 4. Attribuer le rang 1 à la valeur la plus élevée dans chaque produit.
# Classer tous les déclarants de l'extrait AVANT de choisir le fournisseur.
classement <- ventes |>
  group_by(hs6) |>
  mutate(rang = min_rank(desc(valeur))) |>
  ungroup()

# Les lentilles viennent du Canada, les quatre autres produits de Madagascar.
rangs <- classement |>
  filter((hs6 == "071340" & reporter == "Canada") |
         (hs6 != "071340" & reporter == "Madagascar")) |>
  select(hs6, annee, rang, exportations = valeur)

# 5. Une destination par produit permet de joindre sur le code et l'année.
# inner_join associe chaque flux à son total. left_join conserve aussi les
# années antérieures à 2024, pour lesquelles le rang est inconnu (NA).
resultats <- inner_join(flux, monde, by = c("hs6", "annee"))
resultats <- left_join(resultats, rangs, by = c("hs6", "annee"))
stopifnot(nrow(resultats) == 29)
stopifnot(!anyDuplicated(resultats[c("hs6", "annee")]))

# 6. Calculer les deux parts avec le même pays importateur.
noms <- c("090500" = "Vanille", "090700" = "Girofle", "090411" = "Poivre",
          "180100" = "Cacao", "071340" = "Lentilles")
resultats <- resultats |>
  mutate(produit = noms[hs6],
         part = 100 * bilateral / marche,
         part_kg = 100 * kilos / volume)

# 7. lag donne l'observation précédente dans le même groupe.
# Le tri est indispensable. Une première année sans comparaison donne NA.
resultats <- resultats |>
  arrange(hs6, annee) |>
  group_by(hs6) |>
  mutate(variation = 100 * (marche / lag(marche) - 1),
         variation_kg = 100 * (volume / lag(volume) - 1)) |>
  ungroup()

stopifnot(all(resultats$part >= 0 & resultats$part <= 100))
stopifnot(all(resultats$part_kg >= 0 & resultats$part_kg <= 100))
stopifnot(sum(is.na(resultats$variation)) == 5)
stopifnot(sum(!is.na(resultats$rang)) == 5)
write.csv(resultats, "data/resultats.csv", row.names = FALSE, fileEncoding = "UTF-8")

# 8. Chaque produit a son propre axe vertical. Les points indiquent les observations.
serie <- filter(resultats, destination == "Canada")
# Ce bloc règle uniquement la présentation des deux figures.
style <- theme_minimal(base_size = 13) +
  theme(panel.grid.minor = element_blank(), plot.title = element_text(face="bold"),
        strip.text = element_text(face="bold"), plot.caption = element_text(hjust=0))
g1 <- ggplot(serie, aes(annee, part)) +
  geom_line(colour="#12665e", linewidth=1) +
  geom_point(colour="#994522", size=2.4) +
  facet_wrap(~produit, scales="free_y") +
  scale_x_continuous(breaks=c(2018,2020,2022,2024)) +
  labs(title="Part de Madagascar dans les achats canadiens",
       subtitle="En % de la valeur importée par produit. Les échelles verticales diffèrent.",
       x=NULL, y=NULL, caption="Source : WITS / UN Comtrade, 2018 à 2024.") + style
ggsave("images/parts.png", g1, width=9, height=5.6, dpi=150, bg="white")

# 9. Même base de comparaison pour la valeur et le poids.
fin <- filter(serie, annee == 2024)
# transmute conserve seulement les colonnes indiquées.
dollars <- transmute(fin, produit, mesure = "Valeur", evolution = variation)
poids <- transmute(fin, produit, mesure = "Poids", evolution = variation_kg)
comparaison <- bind_rows(dollars, poids)
g2 <- ggplot(comparaison, aes(produit, evolution, fill=mesure)) +
  geom_col(position="dodge", width=.68) + geom_hline(yintercept=0) +
  scale_fill_manual(values=c(Poids="#a45029", Valeur="#14645d")) +
  labs(title="Les achats canadiens, en dollars et en kilos",
       subtitle="Variation de 2023 à 2024, toutes origines confondues (%)",
       x=NULL, y=NULL, fill=NULL, caption="Source : WITS / UN Comtrade. Dollars américains courants.") +
  style + theme(legend.position="bottom")
ggsave("images/achats.png", g2, width=9, height=4.8, dpi=150, bg="white")

# 10. Vérifier les trois hypothèses descriptives pour 2024.
# H1 : comparer la plus petite part du premier groupe à la plus grande du second.
premiers <- filter(fin, rang <= 5)
autres_rangs <- filter(fin, rang > 5)
stopifnot(nrow(premiers) > 0, nrow(autres_rangs) > 0)
h1 <- min(premiers$part) > max(autres_rangs$part)

# H2 : 20 000 milliers de dollars correspondent à 20 millions.
# Le second filtre permet de voir si le choix des seuils change la réponse.
marches <- select(fin, produit, marche, part)
h2 <- filter(marches, marche > 20000, part < 1)
h2_strict <- filter(marches, marche > 50000, part < 0.1)

# H3 : dans le sens inverse, vérifier simultanément le rang et la part.
lentilles <- filter(resultats, produit == "Lentilles", annee == 2024)
h3 <- lentilles$rang <= 5 & lentilles$part >= 10

# 11. Girofle : comparer les kilos importés par origine entre 2023 et 2024.
girofle <- read.csv("data/girofle.csv") |>
  mutate(kg = as.numeric(gsub(",", "", kg)))
stopifnot(nrow(girofle) == 8, !anyDuplicated(girofle[c("year", "partner")]))

# Mettre les deux années côte à côte pour une même origine.
avant <- filter(girofle, year == 2023) |> select(partner, debut = kg)
apres <- filter(girofle, year == 2024) |> select(partner, fin_kg = kg)
ecarts <- inner_join(avant, apres, by = "partner") |>
  mutate(difference = fin_kg - debut)
stopifnot(nrow(ecarts) == 4)

total <- filter(ecarts, partner == "World")
pays <- filter(ecarts, partner != "World")
stopifnot(nrow(total) == 1, total$difference > 0)

# Déduire le reste des origines en retirant les trois pays du total.
autres <- data.frame(partner = "Autres origines",
                     debut = total$debut - sum(pays$debut),
                     fin_kg = total$fin_kg - sum(pays$fin_kg),
                     difference = total$difference - sum(pays$difference))

# Diviser la hausse de chaque origine par la hausse nette du Canada.
contributions <- bind_rows(pays, autres) |>
  mutate(contribution = 100 * difference / total$difference,
         partner = case_when(partner == "Indonesia" ~ "Indonésie",
                             partner == "India" ~ "Inde",
                             TRUE ~ partner))

# 12. Comparer les quantités avec l'autre extrait WITS.
controle <- filter(serie, produit == "Girofle", annee >= 2023)
mdg <- filter(pays, partner == "Madagascar")
stopifnot(nrow(controle) == 2, nrow(mdg) == 1)
stopifnot(all(controle$volume == c(total$debut, total$fin_kg)))
stopifnot(all(controle$kilos == c(mdg$debut, mdg$fin_kg)))
# Tolérer seulement l'imprécision numérique des décimales.
stopifnot(abs(sum(contributions$contribution) - 100) < 0.00001)
