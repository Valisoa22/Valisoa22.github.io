# Du girofle aux lentilles

Étude exploratoire pour POL-6078, Université Laval, 11 décembre 2026. [Lire le rapport](https://valisoa22.github.io/projet_session/projet.html).

## Reproduire le calcul

Télécharger le dépôt, décompresser le ZIP et ouvrir le dossier `projet_session` dans Positron. Vérifier avec `getwd()` que le dossier courant contient `data` et `code`. Les chemins sont relatifs à ce dossier. Installer une seule fois les bibliothèques manquantes avec la première ligne, puis exécuter les suivantes dans R.

```r
install.packages(c("dplyr", "ggplot2", "knitr", "rmarkdown"))
source("code/analyse.R", encoding = "UTF-8")
print(resultats, n = 29)
filter(resultats, produit == "Girofle", annee >= 2023)
```

Pour recréer le rapport, installer Quarto puis lancer dans le terminal du même dossier.

```sh
quarto render projet.qmd --to html
```

Le rendu exécute de nouveau le script. Il remplace le CSV de résultats et les deux figures. Les extraits originaux restent intacts. Les commentaires et le texte du rapport sont statiques. Si les données changent, revoir les interprétations et les contrôles d’effectif. Le HTML contient les figures et se lit hors ligne. Les références Web nécessitent une connexion.

Environnement de production sous Windows 11 avec R 4.6.1, dplyr 1.2.1, ggplot2 4.0.3, knitr 1.52, rmarkdown 2.32 et Quarto 1.11.9. La typographie peut varier selon le système.

## Retrouver les observations

Source : Banque mondiale, WITS, UN Comtrade. Tableaux publics consultés le 11 décembre 2026. Chaque URL est inscrite sur les lignes correspondantes. Les fichiers bruts sont des extraits des tableaux HTML, avec les champs utiles et des en-têtes harmonisés. Ils ne constituent pas une copie intégrale de la base. L’extraction Web précède l’exécution du script R.

1. Ouvrir l’URL de la ligne dans `data/imports.csv`. Vérifier le déclarant, le produit SH 1988/92, l’année et le partenaire. Relever la valeur en milliers de dollars US et la quantité en kg pour World puis pour le partenaire. Il y a 29 tableaux, chacun avec deux observations retenues.
2. Dans `data/exports.csv`, cinq classements annuels donnent les exportations vers le monde en 2024. Les 41 lignes vont du premier déclarant jusqu’au fournisseur étudié, inclus. Écarter European Union pour ne pas classer le bloc en même temps que ses membres. Le rang est conditionnel aux déclarations disponibles. Ne jamais additionner cet extrait pour obtenir le commerce mondial.
3. Conserver les codes de six chiffres en texte, surtout 071340 et les épices. Les virgules dans les montants bruts séparent les milliers. Dans `data/resultats.csv`, le point indique les décimales. NA signale un indicateur non calculé, par exemple la variation au premier millésime ou un rang avant 2024.

## Lire le script pas à pas

Ouvrir `code/analyse.R` et avancer dans l’ordre des 12 étapes. Exécuter chaque instruction complète. Quand une ligne se termine par `|>` ou par `+`, inclure les lignes suivantes jusqu’à la fin de l’instruction. Pour examiner un résultat intermédiaire, saisir son nom dans la console.

- **Étapes 1 à 3.** Comparer `head(achats)`, `head(monde)` et `head(flux)`. Le total mondial inclut déjà le fournisseur étudié. Additionner le total et le fournisseur compterait deux fois les mêmes achats.
- **Étapes 4 et 5.** Examiner `filter(classement, hs6 == "090700")`. Filtrer Madagascar avant de calculer les rangs le placerait artificiellement premier. Vérifier ensuite que `nrow(resultats)` donne 29.
- **Étapes 6 et 7.** Comparer les colonnes `part` et `variation`. La première divise un flux par le marché de la même année. La seconde compare le marché à celui de l’année précédente. La première année de chaque série n’a pas de variation calculable.
- **Étapes 8 et 9.** Afficher `g1` puis `g2`. Les commandes de présentation comme `theme` ne modifient pas les valeurs. La fonction `ggsave` enregistre les figures.
- **Étape 10.** Examiner `premiers`, `autres_rangs`, `h2` et `h2_strict`. Les deux filtres de H2 montrent l’effet du choix des seuils.
- **Étapes 11 et 12.** Examiner `ecarts` et `contributions`. La ligne World sert de dénominateur. Elle ne compte pas parmi les pays. Les instructions `stopifnot` restent silencieuses si les contrôles réussissent.

| Instruction | Fonction dans l’étude | Vérification |
| --- | --- | --- |
| read.csv et gsub | Lire du texte puis retirer les virgules de milliers | 4,875.17 devient 4875.17 |
| filter et select | Isoler le total mondial et le flux du partenaire | 29 lignes dans chaque table |
| group_by et min_rank | Classer les exportateurs pour chaque produit | Deuxième rang pour le girofle |
| inner_join | Associer le même produit et la même année | 29 lignes après jointure |
| left_join | Ajouter les rangs de 2024 en gardant l’historique | 5 rangs renseignés |
| mutate, arrange et lag | Calculer les parts et comparer à l’année précédente dans le même groupe | 24 variations par mesure |
| ggplot et facet_wrap | Suivre chaque produit à sa propre échelle | Comparer les nombres inscrits sur les axes |
| bind_rows et geom_col | Placer le poids et la valeur sur une même échelle de variation | Vérifier les deux barres du cacao |

**Exercice de contrôle.** Pour le girofle, calculer 100 × 701,29 / 4 875,17. Le résultat vaut 14,3849 %. Refaire le calcul avec 686,52 et 3 457,53 pour 2023. La différence vaut environ −5,47 points de pourcentage. Le montant bilatéral augmente malgré cette perte de part. Le dénominateur a augmenté plus vite.

**Tester les seuils.** Après exécution du script, comparer ces deux sélections. Le marché est exprimé en milliers de dollars et la part en pourcentage.

```r
filter(fin, marche > 20000, part < 1) |> select(produit, marche, part)
filter(fin, marche > 50000, part < 0.1) |> select(produit, marche, part)
```

La première sélection retient le cacao et le poivre, la seconde uniquement le cacao. La faiblesse du flux ne prouve ni un manque d’offre ni une possibilité de profit. Il faudrait connaître les coûts, les contrats et les exigences des acheteurs.

## Décomposer la hausse du girofle

Le fichier `data/girofle.csv` reprend le poids total et celui des trois premières origines en valeur de 2023 pour les deux années. Les lignes World et Madagascar servent aussi de contrôle croisé avec `imports.csv`. Le script déduit les autres origines par soustraction. La somme des contributions avant arrondi doit être de 100 %.

```r
print(contributions)
print(h1)
print(h2)
print(h2_strict)
print(h3)
```

Pour Madagascar, la hausse de 2 695 kg se divise par 144 937 kg pour mesurer sa contribution à la croissance nette. La part en volume utilise les niveaux de 2024, soit 73 079 kg divisés par 511 204 kg. Le premier calcul donne 1,86 % et le second 14,30 %. Les deux répondent à des questions différentes.

## Formats

Les graphiques se trouvent dans `images`. La capture `projet.png` sert d’aperçu sur le site. Les références bibliographiques sont dans `references.bib`. La déclaration d’assistance par IA se trouve à la fin de la discussion. Pour le CV, rendre `cv/cv.qmd` en HTML puis imprimer au format lettre en PDF sans en-têtes du navigateur et exporter la première page en PNG.
