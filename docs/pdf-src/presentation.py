"""mDOCK, document « Présentation » (FR | EN)."""
from socle_pdf import *

d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Les dossiers du Dock s'ouvrent rangés par thème, avec ce que fait chaque appli.",
         "Dock folders open sorted by theme, with what each app does."))
d.toc()

P = ("Présentation", "Overview")
d.opener("1", ("Pourquoi mDOCK", "Why mDOCK"),
         ("Un dossier de 70 applis s'ouvre en grille alphabétique. Quand la plupart des noms commencent par la même lettre, il faut tous les lire.",
          "A folder of 70 apps opens as an alphabetical grid. When most names start with the same letter, you have to read them all."),
         "why.jpg", P)
d.add(title(P, ("Le Dock reste, ses dossiers changent", "The Dock stays, its folders change")) +
      shot("drawers", ("Les tiroirs : un thème à gauche, ses applis à droite avec leur usage.", "Drawers: a theme on the left, its apps on the right with what they are for.")) +
      text("mDOCK ne remplace pas le Dock d'Apple. Il répond au clic sur un dossier d'applis et ouvre son panneau à la place de la grille. Quittez mDOCK, et le Dock se comporte comme avant.",
           "mDOCK does not replace Apple's Dock. It answers the click on a folder of apps and opens its panel instead of the grid. Quit mDOCK, and the Dock behaves as before."), P)

d.add(title(P, ("Toutes les applis", "All apps")) +
      shot("all", ("⌥⌘A, depuis n'importe où.", "⌥⌘A, from anywhere.")) +
      text("Un second panneau réunit toutes les applis du Mac, rangées par thème, avec la même recherche. Le raccourci se change dans les réglages.",
           "A second panel gathers every app on the Mac, sorted by theme, with the same search. The shortcut can be changed in Settings."), P)

V = ("Les vues", "Views")
d.opener("2", ("Trois façons de voir", "Three ways to look"),
         ("Chaque dossier retient la sienne.", "Each folder remembers its own."), "views.jpg", V, right=True)
d.add(title(V, ("Quartiers", "Blocks")) +
      shot("blocks", ("Toutes les applis d'un coup, un bloc par thème.", "Every app at once, one block per theme.")), V)
d.add(title(V, ("Arc", "Arc")) +
      shot("arc", ("Les thèmes entourent l'icône du Dock, les applis se déploient derrière. Il faut un Dock en bas de l'écran.",
                   "Themes surround the Dock icon and apps unfold behind them. It needs a Dock at the bottom of the screen."), width="82%"), V)
d.add(title(V, ("Recherche et fichiers", "Search and files")) +
      shot("search", ("La recherche connaît l'usage des applis : « silence » trouve aussi celle qui retire les silences.",
                      "Search knows what apps are for: “silence” also finds the one that removes silences.")) +
      text("Tenez un fichier au-dessus d'un dossier du Dock : seules les applis capables de l'ouvrir restent éclairées. Déposez-le sur l'une d'elles.",
           "Hold a file over a Dock folder: only the apps that can open it stay lit. Drop it on one of them."), V)

B = ("En bref", "At a glance")
d.opener("3", B, ("La fiche technique, et ce que mDOCK ne fait pas.", "Technical details, and what mDOCK does not do."), "brief.jpg", B)
d.add(title(B, ("Fiche technique", "Technical details")) +
      table((["Sujet", "Détail"], ["Topic", "Detail"]),
            [(["Version", "1.1.0 · licence MIT"], ["Version", "1.1.0 · MIT license"]),
             (["Système", "macOS 14 ou plus récent"], ["System", "macOS 14 or later"]),
             (["Autorisation", "contrôle du Mac, pour repérer les dossiers du Dock et répondre au clic"], ["Permission", "control of the Mac, to find the Dock folders and answer the click"]),
             (["Mesuré sur un Mac Apple Silicon", "processeur à 0,0 % au repos, 47 Mo de mémoire au plus, panneau d'un dossier prêt en 30 à 60 ms, « Toutes les applis » en 80 à 150 ms"], ["Measured on an Apple Silicon Mac", "0.0% processor at rest, 47 MB of memory at most, folder panel ready in 30 to 60 ms, All apps in 80 to 150 ms"]),
             (["Langues", "français, anglais, espagnol, italien"], ["Languages", "French, English, Spanish, Italian"]),
             (["Lecture", "police très lisible, texte jusqu'à 150 %, interface de 90 à 150 %"], ["Reading", "highly legible font, text up to 150%, interface 90 to 150%"])]) +
      h3(("Ce que mDOCK ne fait pas", "What mDOCK does not do")) +
      bullets([("Il ne modifie aucun réglage du Dock d'Apple.", "It changes no setting of Apple's Dock."),
               ("Il ne lit pas de lui-même les dossiers que macOS protège, comme Téléchargements ou iCloud Drive.", "It does not read folders that macOS protects, such as Downloads or iCloud Drive, on its own."),
               ("Il n'envoie rien sur le réseau, sauf la recherche de mises à jour.", "It sends nothing over the network except the update check.")]), B)

L = ("Licence et soutien", "License and support")
d.chapter("4", L)
d.add(title(L, ("Libre et gratuit", "Free and open source")) +
      identity("mDOCK fait partie du DESKTOP MAC TOOLKIT.", "mDOCK is part of the DESKTOP MAC TOOLKIT.") +
      text(["mDOCK est publié sous <b>licence MIT</b>, en l'état et sans garantie. L'idée vient de <b>Docky</b>, de Jose Quintero ; mDOCK n'a pas de lien avec son auteur et n'en reprend ni code ni image."],
           ["mDOCK is released under the <b>MIT license</b>, as is and without warranty. The idea comes from <b>Docky</b> by Jose Quintero; mDOCK is not affiliated with its author and uses none of its code or images."], tags=True) +
      note(("<b>♥ Soutenir le projet</b> : entièrement facultatif, aucune fonction bloquée. Lien dans la fenêtre « À propos » : github.com/sponsors/starbudweiser.",
            "<b>♥ Support the project</b>: optional, no feature locked. Link in the “About” window: github.com/sponsors/starbudweiser.")) +
      stats([("4", ("vues", "views")), ("14", ("thèmes de départ", "built-in themes")), ("4", ("langues", "languages")), ("1.1.0", ("version décrite ici", "version described here"))]), L)
