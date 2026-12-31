# mDOCK : architecture

Swift natif, macOS 14 ou plus, sans dépendance. Panneau en AppKit et Core Animation, fenêtre de réglages en SwiftUI. Identifiant `fr.stephan.mdock`, version de dev `fr.stephan.mdock.dev`. Appli de barre des menus.

## Modules (`Sources/`)

| Fichier | Rôle |
|---|---|
| `Access.swift` | Autorisation : volet de macOS 27.3, accès complet exigé (un accès « certaines apps » ne laisse passer aucun clic), marche à suivre avec les libellés du système. |
| `DockWatcher.swift` | Lit les dossiers du Dock par l'accessibilité et intercepte le clic, sur son propre fil. |
| `Panel.swift` | Place, ouvre et ferme le panneau ; lance les applis. |
| `Board.swift` | Contenu du panneau : en-tête, Tiroirs, Quartiers, Arc, Grille, recherche, clavier, glisser. |
| `Cells.swift` | Tuile, ligne, thème, petits boutons. |
| `Look.swift` | Couleurs, mesures et textes de la maquette. |
| `Motion.swift` | Les sept effets de sHADEX, en Core Animation. |
| `Catalog.swift` | Contenu d'un dossier, alias suivis, icônes réduites. |
| `Themes.swift` | Thèmes, rangement proposé, disposition des quartiers. |
| `Config.swift`, `Model.swift` | Réglages en JSON, état partagé. |
| `App.swift`, `Views.swift`, `Presence.swift`, `Controls.swift` | Fenêtre, réglages, icône de la barre des menus. Repris de mHAZE. |
| `SelfTest.swift` | `--selftest`, `--capture`, `--open`. |

`Resources/applis.json` : thème et description des applis publiques du toolkit, écrit par `dev/tools/gen_applis.py`.

## Le clic

1. Un écouteur reçoit chaque appui du bouton gauche. Loin des bords de l'écran, il le laisse passer aussitôt.
2. Près d'un bord, il demande au Dock ce qui se trouve sous le pointeur (0,2 ms, délai limité à 150 ms).
3. Si c'est un dossier géré, l'appui est retenu. Relâché, il ouvre le panneau. Déplacé de plus de 5 points ou tenu plus de 0,45 s, il est rendu au Dock.

mDOCK arrêté, même brutalement, l'écouteur disparaît avec lui et le Dock répond normalement.

## Constats sous macOS 27.3

- Les versions 32 et 256 pixels d'une icône peuvent être habillées autrement que la 128 (cadre sombre, fond noir) : mDOCK part toujours de la 128.
- Un appui prolongé sur un dossier du Dock ouvre la grille d'Apple, avec ou sans mDOCK.
- Le panneau prend le clavier sans activer mDOCK : l'appli au premier plan ne change pas.

## Essais sur le vrai Dock

`dev/tools/clic_dock.swift` et `dev/tools/glisse_fichier.swift` attendent 12 s d'inactivité avant de bouger le pointeur.
