# Exécuter depuis projet_session. Toutes les valeurs sont en milliers de USD.
library(dplyr)
library(ggplot2)

# Lire les codes comme texte pour garder les zéros initiaux.
lire <- function(fichier) {
  read.csv(fichier, colClasses = "character") |>
    mutate(valeur = as.numeric(gsub(",", "", value_1000usd)),
           annee = as.integer(year))
}
achats <- lire("data/imports.csv") |>
  mutate(kilos = as.numeric(gsub(",", "", kg)))
ventes <- lire("data/exports.csv") |>
  filter(reporter != "European Union") # éviter le double compte du bloc

# Un seul total et un seul fournisseur étudié par produit et année.
stopifnot(nrow(achats) == 58, all(achats$kilos > 0),
          !anyDuplicated(achats[c("hs6","year","partner")]))
monde <- achats |> filter(partner == "World") |>
  select(hs6, annee, marche = valeur, volume = kilos)
flux <- achats |> filter(partner != "World") |>
  select(hs6, annee, origine = partner, destination = reporter, bilateral = valeur, kilos)

# Les extraits de classement vont du premier jusqu'au fournisseur étudié inclus.
rangs <- ventes |> group_by(hs6) |>
  mutate(rang = min_rank(desc(valeur))) |>
  filter(reporter == if_else(hs6 == "071340", "Canada", "Madagascar")) |>
  ungroup() |> select(hs6, annee, rang, exportations = valeur)
noms <- c("090500"="Vanille", "090700"="Girofle", "090411"="Poivre",
          "180100"="Cacao", "071340"="Lentilles")
resultats <- flux |>
  inner_join(monde, by = c("hs6","annee"), relationship = "one-to-one") |>
  left_join(rangs, by = c("hs6","annee")) |>
  mutate(produit = noms[hs6], part = 100 * bilateral / marche,
         part_kg = 100 * kilos / volume) |>
  arrange(hs6, annee) |> group_by(hs6) |>
  mutate(variation = 100 * (marche / lag(marche) - 1),
         variation_kg = 100 * (volume / lag(volume) - 1)) |> ungroup()
stopifnot(nrow(resultats) == 29, all(resultats$part >= 0 & resultats$part <= 100),
          all(resultats$part_kg <= 100), sum(!is.na(resultats$rang)) == 5)
write.csv(resultats, "data/resultats.csv", row.names = FALSE, fileEncoding = "UTF-8")

# Chaque produit a son propre axe vertical. Les points indiquent les observations.
serie <- filter(resultats, destination == "Canada")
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

# Même base de comparaison pour la valeur et le poids.
fin <- filter(serie, annee == 2024)
comparaison <- bind_rows(
  transmute(fin, produit, mesure="Valeur", evolution=variation),
  transmute(fin, produit, mesure="Poids", evolution=variation_kg))
g2 <- ggplot(comparaison, aes(produit, evolution, fill=mesure)) +
  geom_col(position="dodge", width=.68) + geom_hline(yintercept=0) +
  scale_fill_manual(values=c(Poids="#a45029", Valeur="#14645d")) +
  labs(title="Les achats canadiens, en dollars et en kilos",
       subtitle="Variation de 2023 à 2024, toutes origines confondues (%)",
       x=NULL, y=NULL, fill=NULL, caption="Source : WITS / UN Comtrade. Dollars américains courants.") +
  style + theme(legend.position="bottom")
ggsave("images/achats.png", g2, width=9, height=4.8, dpi=150, bg="white")
