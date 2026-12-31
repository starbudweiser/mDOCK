// mDOCK — textes de l'interface : une seule table, quatre langues (fr rédigé en premier, en, es, it).
import Foundation

enum L {
    static let codes = ["fr", "en", "es", "it"]
    nonisolated(unsafe) static var code = detect()
    static func detect() -> String {
        if let forced = ProcessInfo.processInfo.environment["MDOCK_LANG"], codes.contains(forced) { return forced }
        return Locale.preferredLanguages.lazy.map { String($0.prefix(2)) }.first { codes.contains($0) } ?? "en"
    }
    static func force(_ choice: String) { code = codes.contains(choice) ? choice : detect() }
    static func t(_ key: String, _ args: CVarArg...) -> String {
        guard let row = table[key], let i = codes.firstIndex(of: code) else { return key }
        return args.isEmpty ? row[i] : String(format: row[i], arguments: args)
    }
    static func problems() -> [String] {
        table.filter { $0.value.count != 4 || $0.value.contains(where: \.isEmpty) || Set($0.value.map { $0.components(separatedBy: "%").count }).count != 1 }.map(\.key).sorted()
    }

    // [fr, en, es, it]
    static let table: [String: [String]] = [
        // Panneau
        "search": ["Rechercher", "Search", "Buscar", "Cerca"],
        "search.hint": ["Nom ou usage : « silence », « convertir »…", "Name or use: “silence”, “convert”…", "Nombre o uso: «silencio», «convertir»…", "Nome o uso: «silenzio», «convertire»…"],
        "search.short": ["Nom ou usage", "Name or use", "Nombre o uso", "Nome o uso"],
        "search.clear": ["Effacer", "Clear", "Borrar", "Cancella"],
        "back": ["Retour", "Back", "Atrás", "Indietro"],
        "more": ["%d autres", "%d more", "%d más", "Altre %d"],
        "total": ["%d applis, %d thèmes", "%d apps, %d themes", "%d apps, %d temas", "%d app, %d temi"],
        "apps": ["%d applis", "%d apps", "%d apps", "%d app"],
        "apps.one": ["1 appli", "1 app", "1 app", "1 app"],
        "running": ["%d ouvertes", "%d running", "%d abiertas", "%d aperte"],
        "running.one": ["1 ouverte", "1 running", "1 abierta", "1 aperta"],
        "open": ["ouverte", "running", "abierta", "aperta"],
        "fresh": ["mise à jour récente", "recently updated", "actualizada hace poco", "aggiornata di recente"],
        "kind.folder": ["Dossier", "Folder", "Carpeta", "Cartella"],
        "kind.file": ["fichier", "file", "archivo", "file"],
        "found.none": ["Aucune appli", "No app", "Ninguna app", "Nessuna app"],
        "found.one": ["1 appli", "1 app", "1 app", "1 app"],
        "found.many": ["%d applis", "%d apps", "%d apps", "%d app"],
        "found.for": ["pour « %@ »", "for “%@”", "para «%@»", "per «%@»"],
        "found.file": ["pour un fichier .%@", "for a .%@ file", "para un archivo .%@", "per un file .%@"],
        "enter": ["Entrée : ouvrir %@", "Return: open %@", "Intro: abrir %@", "Invio: apri %@"],
        "enter.first": ["Entrée ouvre la première", "Return opens the first one", "Intro abre la primera", "Invio apre la prima"],
        "drop": ["Déposez le fichier sur l'appli", "Drop the file on the app", "Suelte el archivo sobre la app", "Rilasci il file sull'app"],
        "esc": ["Échap : effacer", "Esc: clear", "Esc: borrar", "Esc: cancella"],
        "none.title": ["Aucune appli trouvée", "No app found", "Ninguna app encontrada", "Nessuna app trovata"],
        "none.text": ["Essayez un autre mot, par exemple « vidéo ».", "Try another word, such as “video”.", "Pruebe otra palabra, por ejemplo «vídeo».", "Provi un'altra parola, ad esempio «video»."],
        "none.file": ["Rien ici n'ouvre un fichier .%@.", "Nothing here opens a .%@ file.", "Nada aquí abre un archivo .%@.", "Qui niente apre un file .%@."],
        "none.short": ["Essayez un autre mot", "Try another word", "Pruebe otra palabra", "Provi un'altra parola"],
        "item.open": ["Ouvrir", "Open", "Abrir", "Apri"],
        "item.reveal": ["Afficher dans le Finder", "Show in Finder", "Mostrar en el Finder", "Mostra nel Finder"],
        "item.file": ["Ranger dans", "Move to", "Mover a", "Sposta in"],
        "item.note": ["Modifier la description…", "Edit description…", "Editar la descripción…", "Modifica descrizione…"],
        "item.noteTitle": ["À quoi sert %@ ?", "What is %@ for?", "¿Para qué sirve %@?", "A cosa serve %@?"],
        "item.reset": ["Rétablir le rangement proposé", "Restore the suggested theme", "Restablecer el tema propuesto", "Ripristina il tema proposto"],
        "item.quit": ["Quitter %@", "Quit %@", "Salir de %@", "Esci da %@"],
        "theme.new": ["Nouveau thème…", "New theme…", "Nuevo tema…", "Nuovo tema…"],
        "theme.newTitle": ["Nom du nouveau thème", "Name of the new theme", "Nombre del nuevo tema", "Nome del nuovo tema"],
        "theme.rename": ["Renommer le thème…", "Rename theme…", "Renombrar el tema…", "Rinomina tema…"],
        "theme.renameTitle": ["Nouveau nom du thème", "New theme name", "Nuevo nombre del tema", "Nuovo nome del tema"],
        "theme.reset": ["Rétablir le nom d'origine", "Restore the original name", "Restablecer el nombre original", "Ripristina il nome originale"],
        "theme.delete": ["Supprimer le thème", "Delete theme", "Eliminar el tema", "Elimina tema"],
        "ok": ["Valider", "OK", "Aceptar", "OK"],
        "cancel": ["Annuler", "Cancel", "Cancelar", "Annulla"],
        // Thèmes : nom entier, puis nom court de l'arc
        "theme.video": ["Vidéo", "Video", "Vídeo", "Video"], "short.video": ["Vidéo", "Video", "Vídeo", "Video"],
        "theme.image": ["Image et design", "Images and design", "Imagen y diseño", "Immagini e design"], "short.image": ["Image", "Images", "Imagen", "Immagini"],
        "theme.text": ["Textes et notes", "Text and notes", "Textos y notas", "Testi e note"], "short.text": ["Textes", "Text", "Textos", "Testi"],
        "theme.desk": ["Bureau et fenêtres", "Desktop and windows", "Escritorio y ventanas", "Scrivania e finestre"], "short.desk": ["Bureau", "Desktop", "Mesa", "Scrivania"],
        "theme.chat": ["Communication", "Communication", "Comunicación", "Comunicazione"], "short.chat": ["Contacts", "Contacts", "Chat", "Contatti"],
        "theme.care": ["Entretien du Mac", "Mac care", "Cuidado del Mac", "Cura del Mac"], "short.care": ["Mac", "Mac", "Mac", "Mac"],
        "theme.life": ["Vie perso", "Personal life", "Vida personal", "Vita personale"], "short.life": ["Perso", "Life", "Vida", "Vita"],
        "theme.file": ["Fichiers et sauvegardes", "Files and backups", "Archivos y copias", "File e backup"], "short.file": ["Fichiers", "Files", "Archivos", "File"],
        "theme.code": ["Code et IA", "Code and AI", "Código e IA", "Codice e IA"], "short.code": ["Code", "Code", "Código", "Codice"],
        "theme.game": ["Machines et jeux", "Machines and games", "Máquinas y juegos", "Macchine e giochi"], "short.game": ["Jeux", "Games", "Juegos", "Giochi"],
        "theme.sound": ["Son et voix", "Sound and voice", "Sonido y voz", "Suono e voce"], "short.sound": ["Son", "Sound", "Sonido", "Suono"],
        "theme.web": ["Internet", "Internet", "Internet", "Internet"], "short.web": ["Web", "Web", "Web", "Web"],
        "theme.tool": ["Utilitaires", "Utilities", "Utilidades", "Utility"], "short.tool": ["Outils", "Tools", "Útiles", "Utility"],
        "theme.other": ["Autres", "Other", "Otras", "Altre"], "short.other": ["Autres", "Other", "Otras", "Altre"],
        // Vues
        "view.drawers": ["Tiroirs", "Drawers", "Cajones", "Cassetti"],
        "view.blocks": ["Quartiers", "Blocks", "Barrios", "Quartieri"],
        "view.arc": ["Arc", "Arc", "Arco", "Arco"],
        "view.grid": ["Grille", "Grid", "Cuadrícula", "Griglia"],
        "view.apple": ["Dock d'Apple", "Apple's Dock", "Dock de Apple", "Dock di Apple"],
        // Fenêtre
        "state.on": ["Actif", "On", "Activo", "Attivo"],
        "state.off": ["En pause", "Paused", "En pausa", "In pausa"],
        "main.title": ["Dossiers du Dock", "Dock folders", "Carpetas del Dock", "Cartelle del Dock"],
        "main.sub": ["Choisissez comment chaque dossier s'ouvre.", "Choose how each folder opens.", "Elija cómo se abre cada carpeta.", "Scelga come si apre ogni cartella."],
        "main.reset": ["Rétablir", "Reset", "Restablecer", "Ripristina"],
        "main.resetHelp": ["Rend à chaque dossier la vue proposée", "Gives every folder its suggested view back", "Devuelve a cada carpeta la vista propuesta", "Ridà a ogni cartella la vista proposta"],
        "main.empty": ["Aucun dossier dans le Dock. Glissez-en un à droite du Dock, près de la corbeille.", "No folder in the Dock. Drag one to the right of the Dock, near the Trash.", "No hay carpetas en el Dock. Arrastre una a la derecha del Dock, junto a la papelera.", "Nessuna cartella nel Dock. Ne trascini una a destra del Dock, vicino al Cestino."],
        "main.hint": ["Un clic avec ⌥, ⌘, ⌃ ou ⇧, un appui prolongé ou un clic droit gardent le comportement du Dock d'Apple.", "A click with ⌥, ⌘, ⌃ or ⇧, a long press or a right-click keep Apple's Dock behavior.", "Un clic con ⌥, ⌘, ⌃ o ⇧, una pulsación larga o un clic derecho conservan el comportamiento del Dock de Apple.", "Un clic con ⌥, ⌘, ⌃ o ⇧, una pressione prolungata o un clic destro mantengono il comportamento del Dock di Apple."],
        "count.nested": ["sous-dossiers", "subfolders", "subcarpetas", "sottocartelle"],
        "count.none": ["documents", "documents", "documentos", "documenti"],
        "access.title": ["mDOCK a besoin de l'accessibilité", "mDOCK needs Accessibility", "mDOCK necesita Accesibilidad", "mDOCK ha bisogno di Accessibilità"],
        "access.text": ["Cette autorisation lui permet de repérer les dossiers du Dock et de répondre à votre clic. Il ne lit ni vos fenêtres ni ce que vous tapez ailleurs.", "It lets mDOCK find the folders in the Dock and answer your click. It reads neither your windows nor what you type elsewhere.", "Le permite localizar las carpetas del Dock y responder a su clic. No lee sus ventanas ni lo que escribe en otros lugares.", "Gli permette di trovare le cartelle del Dock e di rispondere al clic. Non legge le finestre né ciò che scrive altrove."],
        "settings": ["Réglages", "Settings", "Ajustes", "Impostazioni"],
        "done": ["Terminé", "Done", "Listo", "Fine"],
        "set.login": ["Ouvrir au démarrage du Mac", "Open at login", "Abrir al iniciar sesión", "Apri all'avvio del Mac"],
        "set.ax": ["Accessibilité", "Accessibility", "Accesibilidad", "Accessibilità"],
        "set.axHint": ["pour répondre aux clics sur le Dock", "to answer clicks on the Dock", "para responder a los clics en el Dock", "per rispondere ai clic sul Dock"],
        "set.granted": ["Autorisée", "Allowed", "Permitida", "Consentita"],
        "set.grant": ["Autoriser", "Allow", "Permitir", "Consenti"],
        "set.effects": ["Effets d'animation", "Animation effects", "Efectos de animación", "Effetti di animazione"],
        "set.effectsHint": ["coupés si le Mac réduit les animations", "off when the Mac reduces motion", "sin efecto si el Mac reduce el movimiento", "disattivati se il Mac riduce il movimento"],
        "set.theme": ["Apparence", "Appearance", "Apariencia", "Aspetto"],
        "look.light": ["Clair", "Light", "Claro", "Chiaro"],
        "look.dark": ["Sombre", "Dark", "Oscuro", "Scuro"],
        "look.auto": ["Auto", "Auto", "Auto", "Auto"],
        "set.language": ["Langue", "Language", "Idioma", "Lingua"],
        "set.langAuto": ["Celle du Mac", "Same as Mac", "La del Mac", "Quella del Mac"],
        "set.legible": ["Police très lisible", "Highly legible font", "Tipografía muy legible", "Carattere molto leggibile"],
        "set.text": ["Taille du texte", "Text size", "Tamaño del texto", "Dimensione del testo"],
        "set.zoom": ["Taille de l'interface", "Interface size", "Tamaño de la interfaz", "Dimensione interfaccia"],
        "set.auto": ["Installer les mises à jour automatiquement", "Install updates automatically", "Instalar actualizaciones automáticamente", "Installa aggiornamenti automaticamente"],
        "set.version": ["Version %@", "Version %@", "Versión %@", "Versione %@"],
        "set.check": ["Rechercher", "Check now", "Buscar", "Cerca"],
        // Menus
        "menu.pause": ["Mettre en pause", "Pause", "Poner en pausa", "Metti in pausa"],
        "menu.resume": ["Reprendre", "Resume", "Reanudar", "Riprendi"],
        "menu.folders": ["Dossiers du Dock…", "Dock folders…", "Carpetas del Dock…", "Cartelle del Dock…"],
        "menu.update": ["Rechercher une mise à jour", "Check for updates", "Buscar actualizaciones", "Cerca aggiornamenti"],
        "menu.about": ["À propos de mDOCK", "About mDOCK", "Acerca de mDOCK", "Informazioni su mDOCK"],
        "menu.quit": ["Quitter mDOCK", "Quit mDOCK", "Salir de mDOCK", "Esci da mDOCK"],
        "menu.hide": ["Masquer mDOCK", "Hide mDOCK", "Ocultar mDOCK", "Nascondi mDOCK"],
        "menu.view": ["Présentation", "View", "Visualización", "Vista"],
        "menu.zoomIn": ["Agrandir", "Zoom In", "Ampliar", "Ingrandisci"],
        "menu.zoomOut": ["Réduire l'interface", "Zoom Out", "Reducir", "Riduci"],
        "menu.zoomReset": ["Taille réelle", "Actual Size", "Tamaño real", "Dimensioni reali"],
        "menu.window": ["Fenêtre", "Window", "Ventana", "Finestra"],
        "menu.minimize": ["Placer dans le Dock", "Minimize", "Minimizar", "Contrai"],
        "menu.close": ["Fermer", "Close", "Cerrar", "Chiudi"],
        // Accueil et À propos
        "hello.title": ["mDOCK est en marche", "mDOCK is running", "mDOCK está en marcha", "mDOCK è in funzione"],
        "hello.text": ["Cliquez sur un dossier d'applis du Dock : il s'ouvre rangé par thème. Cette icône mène aux réglages.", "Click a folder of apps in the Dock: it opens sorted by theme. This icon leads to the settings.", "Haga clic en una carpeta de apps del Dock: se abre ordenada por temas. Este icono lleva a los ajustes.", "Faccia clic su una cartella di app nel Dock: si apre ordinata per tema. Questa icona porta alle impostazioni."],
        "hello.access": ["Pour répondre à un clic sur un dossier du Dock, mDOCK a besoin de l'accessibilité. Cochez mDOCK dans la fenêtre qui va s'ouvrir.", "To answer a click on a Dock folder, mDOCK needs Accessibility. Turn mDOCK on in the window that opens next.", "Para responder a un clic en una carpeta del Dock, mDOCK necesita Accesibilidad. Active mDOCK en la ventana que se abrirá.", "Per rispondere a un clic su una cartella del Dock, mDOCK ha bisogno di Accessibilità. Attivi mDOCK nella finestra che si aprirà."],
        "hello.ok": ["Compris", "Got it", "Entendido", "Ho capito"],
        "about.version": ["Version %@ (%@)", "Version %@ (%@)", "Versión %@ (%@)", "Versione %@ (%@)"],
        "about.tagline": ["Ouvre les dossiers du Dock par thème.", "Opens Dock folders by theme.", "Abre las carpetas del Dock por temas.", "Apre le cartelle del Dock per tema."],
        "about.license": ["Licence MIT. © 2026 Starbudweiser.", "MIT License. © 2026 Starbudweiser.", "Licencia MIT. © 2026 Starbudweiser.", "Licenza MIT. © 2026 Starbudweiser."],
        "about.disclaimer": ["Fourni en l'état, sans garantie.", "Provided as is, without warranty.", "Se proporciona tal cual, sin garantía.", "Fornito così com'è, senza garanzia."],
        "about.credit": ["Inspiré de Docky, sans lien avec son auteur.", "Inspired by Docky, not affiliated with its author.", "Inspirado en Docky, sin relación con su autor.", "Ispirato a Docky, senza legami con il suo autore."],
        "about.support": ["Soutenir le projet", "Support the project", "Apoyar el proyecto", "Sostieni il progetto"],
    ]
}
