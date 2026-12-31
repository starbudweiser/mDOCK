# mDOCK : cadrage

État au 31/12/2026 : direction validée (Dock d'Apple conservé ; Tiroirs, Quartiers et Arc ; Flat Mat aux arrondis resserrés : 10, 7 et 6 points ; Tiroirs par défaut pour les gros dossiers). Version 1.0.2 publiée. Gradins et Parcours ne sont pas retenus.

## But

Ouvrir un gros dossier d'applis depuis le Dock et trouver la bonne sans lire 70 noms. Le dossier « Applications Personnelles » compte 70 applis, dont 56 commencent par « m » : l'ordre alphabétique n'y aide pas.

Appli macOS native en Swift (AppKit et SwiftUI), résidente. L'idée vient de [Docky](https://github.com/josejuanqm/docky), publié sous GPL-3.0 : mDOCK n'en reprend ni code ni image.

## Vues proposées

Mesures faites dans la maquette, avec les lancements réels comptés par macOS. Le trajet est la distance moyenne entre l'icône du Dock et l'appli visée.

| Vue | Principe | Panneau | Trajet |
| --- | --- | --- | --- |
| Aujourd'hui | grille alphabétique d'Apple | 1185 × 1066 | 540 px |
| Quartiers | tout visible, un bloc par thème | 1064 × 620 | 380 px |
| Tiroirs | thèmes à gauche, applis décrites à droite | 724 × 502 | 610 px |
| Arc | thèmes en demi-cercle, applis derrière | 700 × 352 | 310 px |
| Gradins | les plus ouvertes, plus grandes et plus proches | 1106 × 542 | 380 px |
| Parcours | une tâche, puis les applis dans l'ordre | 1052 × 558 | non mesuré |

Dans toutes les vues : recherche par nom ou par usage, et un fichier glissé sur le dossier n'éclaire que les applis capables de l'ouvrir. Un petit dossier garde une simple grille.

## Effets sHADEX retenus

Sept effets, tous sans calcul au repos, joués une fois, sur la position et l'opacité seulement : bouton en panneau, cascade, pastille glissante, encre de sélection, focus contextuel (recherche et fichier glissé uniquement), réordonnement souple, repère de nouveauté.

Écartés pour leur coût : effets WebGL ou Metal (lentille, eau, brume, aurore), flous et particules.

Dans l'appli, ils passent par Core Animation, qui les confie au système.

## Critères d'acceptation

Mesures du 31/12/2026, macOS 27.3, Dock en bas.

| Critère | Mesuré |
| --- | --- |
| Processeur au repos | 0,0 % : 0,00 s consommée en 55 s |
| Mémoire | 13 Mo au départ, 33 Mo panneau ouvert, 28 Mo après 30 ouvertures, sans hausse |
| Ouverture | 26 à 63 ms pour préparer le panneau, 104 à 151 ms entre l'appui (40 ms compris) et la fenêtre à l'écran |
| Interactions | 28 gestes joués par `--selftest`, un clic, un appui long et un fichier glissé joués sur le vrai Dock |

Dock déplacé pour de vrai (`dev/tools/dock_cote.swift`, vrais clics, Dock et pointeur rendus ensuite) :

| Dock | Panneau visible après l'appui | Dans l'écran, reste ouvert, se ferme au second clic |
| --- | --- | --- |
| à gauche | 158 ms | oui |
| à droite, second écran vertical | 106 à 113 ms | oui |
| masqué, en bas | 110 ms | oui |
| masqué, à gauche | 104 ms | oui |

Pas encore vérifié en conditions réelles : Dock masqué à droite (le geste simulé ne le fait pas sortir du bord ; le placement est couvert par `--selftest`), Dock au-dessus d'une appli en plein écran.

Fluidité (`dev/tools/fluidite.swift` : images réellement affichées pendant les 250 premières ms de chaque animation, Mac occupé par d'autres sessions) :

| Écran | Témoin (rectangle animé) | mDOCK |
| --- | --- | --- |
| BenQ, 60 Hz | 98 % | 100 %, sauf le premier passage en Quartiers : 96 %, un écart de 50 ms |
| Legion, 240 Hz | 70 à 85 % | ouverture, tiroirs, vues, fermeture : 71 à 82 % ; recherche : 66 à 72 % |

À 240 Hz, l'écart médian est de 4,17 ms, le plus long de 8 à 21 ms. Le témoin perd presque autant d'images : la limite vient surtout du système et de la capture, pas de mDOCK. Les masques arrondis des éléments ont été retirés ; seule la recherche y a gagné (de 62 à 70 % environ).

Objectifs de départ :

- Processeur : 0,0 % au repos pendant 5 minutes, panneau fermé, et 0 minuterie active.
- Mémoire : 80 Mo au plus panneau fermé, 120 Mo au plus après 50 ouvertures, sans hausse continue.
- Ouverture : première image du panneau en moins de 100 ms après le clic.
- Fluidité : aucune image perdue pendant les animations, à 60 Hz et à 240 Hz.
- Icônes gardées en mémoire à la taille affichée seulement, et relâchées si le système manque de mémoire.
- Panneau ouvert sur l'écran où l'on clique, jamais coupé, y compris sur l'écran vertical de 1080 px de large.
- Aucun nom d'appli coupé, dans les 4 langues et avec le texte à 150 %.
- « Réduire les animations » coupe tous les déplacements.
- Quitter mDOCK, ou un plantage, laisse le Dock d'Apple dans son état d'origine.

## Déjà couvert par d'autres applis

Le sélecteur de fenêtres de Docky existe dans mTAB et le lanceur circulaire dans mPIE. mDOCK ne les refait pas.
