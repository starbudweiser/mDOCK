"""mDOCK, document « Guide d'utilisation » (FR | EN)."""
from socle_pdf import *

d = Doc("guide", ("Guide d'utilisation", "User Guide"), "cover-guide.jpg")
d.cover(("Installer mDOCK, ouvrir, chercher et ranger ses applis.", "Install mDOCK, then open, find and sort your apps."))
d.toc()

I = ("Installer", "Install")
d.opener("1", I, ("Une autorisation, et le Dock répond.", "One permission, and the Dock responds."), "install.jpg", I)
d.add(title(I, ("Premiers pas", "First steps")) +
      steps([("<b>Ouvrez mDOCK.</b> Son icône apparaît dans la barre des menus, avec une bulle d'accueil.", "<b>Open mDOCK.</b> Its icon appears in the menu bar with a welcome bubble."),
             ("<b>Donnez l'autorisation.</b> Cliquez sur Ouvrir Réglages Système. Avec macOS 27.3 ou plus récent : +, puis mDOCK sous « Demande récente », puis « Ignorer les protections système ». Avant : cochez mDOCK dans la fenêtre de macOS.", "<b>Give the permission.</b> Click Open System Settings. On macOS 27.3 or later: +, then mDOCK under “Recently Requested”, then “Override System Protections”. Before: turn mDOCK on in the macOS window."),
             ("<b>Cliquez sur un dossier d'applis du Dock.</b> Il s'ouvre rangé par thème.", "<b>Click a folder of apps in the Dock.</b> It opens sorted by theme.")]) +
      note(("macOS ne propose pas d'accès limité au Dock, d'où ses avertissements en rouge. mDOCK ne lit ni vos fenêtres ni ce que vous tapez ailleurs.",
            "macOS has no access limited to the Dock, hence its red warnings. mDOCK reads neither your windows nor what you type elsewhere.")), I)
d.add(title(I, ("Une vue par dossier", "One view per folder")) +
      shot("main", ("Un clic sur l'icône de la barre des menus ouvre cette fenêtre. « Dock d'Apple » rend le dossier à macOS.",
                    "Click the menu bar icon to open this window. “Apple's Dock” gives the folder back to macOS.")) +
      text("Les dossiers que macOS protège (Téléchargements, Documents, iCloud Drive, disques externes) restent au Dock d'Apple tant que vous ne choisissez pas une vue.",
           "Folders that macOS protects (Downloads, Documents, iCloud Drive, external disks) stay with Apple's Dock until you choose a view."), I)

Q = ("Au quotidien", "Every day")
d.opener("2", Q, ("Ouvrir, chercher, déposer un fichier.", "Open, search, drop a file."), "daily.jpg", Q, right=True)
d.add(title(Q, ("Le panneau", "The panel")) +
      "<style>.shot img{display:block}</style>" +
      shot_marked("drawers", [(70, 10.4), (97.6, 10.4), (2.4, 26.5), (90, 19.9), (32, 90.6)],
            [("Recherche par nom ou par usage : tapez dès l'ouverture.", "Search by name or by use: type as soon as it opens."),
             ("Changement de vue : quartiers, tiroirs, arc. Le choix est retenu pour ce dossier.", "Switch views: blocks, drawers, arc. The choice is kept for this folder."),
             ("Survolez un thème pour ouvrir son tiroir. Glissez-le pour changer l'ordre.", "Point at a theme to open its drawer. Drag it to change the order."),
             ("Un clic ouvre l'appli, ⌘ clic la montre dans le Finder. Un point vert : elle est déjà ouverte.", "A click opens the app, ⌘-click shows it in the Finder. A green dot: already running."),
             ("Le pied décrit l'appli survolée ou compte les résultats.", "The footer describes the app under the pointer or counts the results.")]), Q)
d.add(title(Q, ("Toutes les applis", "All apps")) +
      shot("all", ("Les thèmes à gauche, la grille à droite.", "Themes on the left, the grid on the right.")) +
      text("Appuyez sur ⌥⌘A depuis n'importe où, ou passez par le menu de l'icône. Tapez pour chercher, utilisez les flèches, Entrée pour ouvrir, Échap pour fermer. ⇥ passe au thème suivant.",
           "Press ⌥⌘A from anywhere, or use the menu bar icon. Type to search, move with the arrows, Return to open, Esc to close. ⇥ goes to the next theme.") +
      note(("Le raccourci se change dans les réglages : ⌥⌘A, ⌃⌥Espace, F4 ou aucun.",
            "Change the shortcut in Settings: ⌥⌘A, ⌃⌥Space, F4 or none.")), Q)
d.add(title(Q, ("Au clavier", "With the keyboard")) +
      table((["Touche", "Effet"], ["Key", "Effect"]),
            [(["↑ ↓", "appli suivante ou précédente"], ["↑ ↓", "next or previous app"]),
             (["← →", "thème suivant ou précédent, si la recherche est vide"], ["← →", "next or previous theme, when the search is empty"]),
             (["Entrée", "ouvrir l'appli désignée"], ["Return", "open the selected app"]),
             (["⇥", "vue suivante"], ["⇥", "next view"]),
             (["Échap", "effacer la recherche, puis fermer"], ["Esc", "clear the search, then close"])]) +
      h3(("Un fichier à ouvrir", "A file to open")) +
      text("Tenez-le un instant au-dessus d'un dossier du Dock, puis déposez-le sur l'une des applis restées éclairées. Lâché ailleurs dans le panneau, il ne bouge pas. Lâché sur l'icône du dossier, il y est rangé par le Dock d'Apple.",
           "Hold it over a Dock folder for a moment, then drop it on one of the apps still lit. Dropped elsewhere in the panel, it stays where it was. Dropped on the folder icon, it is moved there by Apple's Dock."), Q)

R = ("Ranger et régler", "Sort and adjust")
d.opener("3", R, ("mDOCK propose un rangement, vous le corrigez.", "mDOCK suggests a sorting, you correct it."), "sort.jpg", R)
d.add(title(R, ("Ranger ses applis", "Sort your apps")) +
      bullets([("Glissez une appli sur un autre thème, dans les tiroirs.", "Drag an app onto another theme, in the drawers."),
               ("Clic droit sur une appli : Ranger dans, Nouveau thème, Modifier la description, Rétablir le rangement proposé.", "Right-click an app: Move to, New theme, Edit description, Restore the suggested theme."),
               ("Clic droit sur un thème : Renommer.", "Right-click a theme: Rename."),
               ("En grille, mDOCK place les dossiers en premier, puis les applis, puis les fichiers par type.", "In the grid, mDOCK puts folders first, then apps, then files by type.")]) +
      h3(("Retrouver le Dock d'Apple", "Get Apple's Dock back")) +
      text("Un clic avec ⌥, ⌘, ⌃ ou ⇧, un appui prolongé ou un clic droit gardent le comportement d'Apple. L'interrupteur en haut de la fenêtre met mDOCK en pause.",
           "A click with ⌥, ⌘, ⌃ or ⇧, a long press or a right-click keep Apple's behavior. The switch at the top of the window pauses mDOCK."), R)
d.add(title(R, ("Réglages", "Settings")) +
      shot("settings", ("Apparence, langue, police très lisible, tailles, effets et mises à jour.", "Appearance, language, highly legible font, sizes, effects and updates.")), R)
d.add(title(R, ("Si ça ne répond pas", "If it does not respond")) +
      cards([("Le clic ouvre encore la grille d'Apple", "Vérifiez l'interrupteur de la fenêtre, puis « Accès au Dock » dans les réglages. S'il est autorisé, retirez mDOCK de la liste de macOS et ajoutez-le de nouveau.",
              "The click still opens Apple's grid", "Check the switch in the window, then “Access to the Dock” in Settings. If it is allowed, remove mDOCK from the macOS list and add it again."),
             ("Un dossier est resté au Dock d'Apple", "Il contient surtout des documents, ou macOS le protège. Choisissez une vue dans la fenêtre.",
              "A folder stayed with Apple's Dock", "It holds mostly documents, or macOS protects it. Choose a view in the window."),
             ("L'arc n'apparaît pas", "Il demande un Dock en bas de l'écran. Sur le côté, mDOCK ouvre les tiroirs.",
              "The arc does not appear", "It needs a Dock at the bottom of the screen. On the side, mDOCK opens the drawers.")]), R)
