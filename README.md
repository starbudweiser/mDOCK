# mDOCK

Opens the folders of your Dock sorted by theme.

🇬🇧 English · 🇫🇷 [Français](#français)

## About

mDOCK is made by Starbudweiser & Claude Code (Anthropic). Part of the **DESKTOP MAC TOOLKIT**. MIT License, © 2026 Starbudweiser. Provided as is, without warranty. "About mDOCK" is in the menu bar icon menu.

The idea comes from [Docky](https://github.com/josejuanqm/docky). mDOCK is not affiliated with its author and contains none of its code or images.

## What it does

![Drawers view: themes on the left, apps and what they do on the right](docs/img/drawers-en.png)

Apple's Dock stays in place. When you click a folder of apps in it, mDOCK opens its own panel instead of the alphabetical grid.

- **Drawers**: themes on the left, apps on the right with what each one is for. Used for folders with more than 24 apps.
- **Blocks**: every app at once, one block per theme.
- **Arc**: themes in a half circle around the Dock, apps behind them. Needs a Dock at the bottom of the screen.
- **Grid**: a plain grid for small folders, with subfolders you can enter. Folders come first, then apps, then files by type.

Type to search by name or by use: "silence" finds the app that removes silences. Hold a file over a Dock folder and only the apps that can open it stay lit.

mDOCK suggests a theme for each app from its category and the files it opens. Drag an app onto another theme to move it, or right-click it to move it, describe it or create a theme. Drag themes to reorder them.

Press ⌥⌘A anywhere to get **every app on your Mac**, sorted by theme, with search.

## Install

mDOCK needs macOS 14 or later. Download `mDOCK.zip` from the [latest release](https://github.com/starbudweiser/mDOCK/releases/latest), unzip it and move mDOCK to your Applications folder. The app is signed and notarized by Apple.

At first launch it asks for a permission, which lets it find the folders in the Dock and answer your click. It reads neither your windows nor what you type elsewhere.

- macOS 27.3 or later: System Settings › Privacy & Security › System & App Protection Override. Click +, choose mDOCK under "Recently Requested", then "Override System Protections". macOS has no access limited to the Dock, so it asks for full control of the Mac and shows red warnings. "Choose Apps" is not enough.
- Earlier versions: turn mDOCK on in the window that macOS opens.

## Good to know

- A click with ⌥, ⌘, ⌃ or ⇧, a long press or a right-click keep Apple's own behavior.
- Folders that macOS protects (Downloads, Documents, iCloud Drive, external disks) stay with Apple's Dock until you choose a view for them.
- Quit mDOCK and the Dock works as before. mDOCK never changes its settings.
- mDOCK checks GitHub once a day and installs new versions by itself. Turn this off in Settings, or use "Check for updates" in the menu bar icon menu.
- Settings are in `~/Library/Application Support/mDOCK`.

The [user guide](docs/USER_GUIDE_EN.md) has the details. PDF, in French and English: [overview](docs/mDOCK-presentation-FR-EN.pdf), [guide](docs/mDOCK-guide-FR-EN.pdf).

## Build

```bash
./build_app.sh
```

`DEV=1 ./build_app.sh` builds a separate development edition in `dev/work/build`. `mDOCK --selftest` runs the tests.

## Français

mDOCK ouvre les dossiers du Dock rangés par thème. Le Dock d'Apple reste en place ; un clic sur un dossier d'applis ouvre le panneau de mDOCK à la place de la grille alphabétique.

- **Tiroirs** : les thèmes à gauche, les applis à droite avec ce qu'elles font. C'est la vue des dossiers de plus de 24 applis.
- **Quartiers** : toutes les applis d'un coup, un bloc par thème.
- **Arc** : les thèmes en demi-cercle autour du Dock, les applis derrière. Il faut un Dock en bas de l'écran.
- **Grille** : une simple grille pour les petits dossiers, sous-dossiers compris. Les dossiers viennent d'abord, puis les applis, puis les fichiers par type.

Tapez un nom ou un usage pour chercher. Tenez un fichier au-dessus d'un dossier du Dock : seules les applis capables de l'ouvrir restent éclairées.

Pour l'installer, téléchargez `mDOCK.zip` dans la [dernière version](https://github.com/starbudweiser/mDOCK/releases/latest) et placez mDOCK dans le dossier Applications. Il se met ensuite à jour seul, sauf si vous le coupez dans les réglages.

Le guide complet est dans [docs/GUIDE_UTILISATEUR.md](docs/GUIDE_UTILISATEUR.md). En PDF : [présentation](docs/mDOCK-presentation-FR-EN.pdf) et [guide](docs/mDOCK-guide-FR-EN.pdf).

⌥⌘A, où que vous soyez, affiche **toutes les applis du Mac** rangées par thème, avec la recherche.

## Support / Soutenir

mDOCK is free. If it is useful to you, you can support the project (optional): [GitHub Sponsors](https://github.com/sponsors/starbudweiser). / mDOCK est gratuit ; s'il vous est utile, vous pouvez soutenir le projet (facultatif).
