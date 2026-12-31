#!/usr/bin/env python3
"""Écrit Resources/applis.json : thème et description (fr, en, es, it) des applis connues, par identifiant.
Seules les applis publiques de mHUB y figurent. Les autres se décrivent dans l'appli (clic droit) : rien de privé n'est livré."""
import json, os, subprocess
ICI = os.path.dirname(os.path.abspath(__file__))
CAT = json.load(open(os.path.join(ICI, "../../../mHUB/Resources/catalogue.json")))["apps"]
IDS = {a["name"]: a["bundleId"] for a in CAT} | {"mHUB": "fr.stephan.mhub"}   # mHUB ne se liste pas lui-même
T = {
 "kYNEDIT": ("video", "Trie et transcode les rushes", "Sorts and transcodes footage", "Ordena y transcodifica el material", "Ordina e transcodifica il girato"),
 "mETAS": ("video", "Remplit les fiches des films MP4", "Fills in MP4 movie details", "Completa las fichas de películas MP4", "Compila le schede dei film MP4"),
 "mINFO": ("video", "Inspecte un fichier vidéo, son ou image", "Inspects a video, audio or image file", "Inspecciona un vídeo, audio o imagen", "Ispeziona un file video, audio o immagine"),
 "mKVMP4": ("video", "Convertit les MKV en MP4 sans perte", "Converts MKV to MP4 without loss", "Convierte MKV en MP4 sin pérdida", "Converte MKV in MP4 senza perdite"),
 "mREVIEW": ("video", "Fait valider un montage par un client", "Gets an edit approved by a client", "Un cliente valida tu montaje", "Fa approvare un montaggio al cliente"),
 "mSLICE": ("video", "Coupe une vidéo ou un son sans réencoder", "Cuts video or audio without re-encoding", "Corta vídeo o audio sin recodificar", "Taglia video o audio senza ricodifica"),
 "mSNAP": ("video", "Extrait l'image exacte d'une vidéo", "Grabs the exact frame of a video", "Extrae el fotograma exacto de un vídeo", "Estrae il fotogramma esatto da un video"),
 "mTAPES": ("video", "Filme l'écran et monte la démo", "Records the screen and edits the demo", "Graba la pantalla y monta la demo", "Registra lo schermo e monta la demo"),
 "mTRIM": ("video", "Retire les silences et les prises ratées", "Removes silences and bad takes", "Quita silencios y tomas fallidas", "Toglie silenzi e riprese sbagliate"),
 "qLOOKS": ("video", "Aperçus Finder des vidéos ProRes et MKV", "Finder previews for ProRes and MKV", "Vistas previas de ProRes y MKV", "Anteprime Finder di ProRes e MKV"),
 "iCONIQ": ("image", "Bibliothèque d'icônes", "Icon library", "Biblioteca de iconos", "Libreria di icone"),
 "MiCONE": ("image", "Transforme une image en icône macOS", "Turns an image into a macOS icon", "Convierte una imagen en icono de macOS", "Trasforma un'immagine in icona macOS"),
 "mFONTS": ("image", "Range et active les polices", "Sorts and activates fonts", "Ordena y activa las tipografías", "Ordina e attiva i font"),
 "mPIXELS": ("image", "Atelier de création d'images", "Image creation studio", "Taller de creación de imágenes", "Laboratorio di creazione di immagini"),
 "mSIZER": ("image", "Redimensionne des photos par lots", "Resizes photos in batches", "Redimensiona fotos por lotes", "Ridimensiona foto in blocco"),
 "mVECTOR": ("image", "Vectorise une image", "Turns an image into vectors", "Vectoriza una imagen", "Vettorializza un'immagine"),
 "mVIEW": ("image", "Visionneuse d'images légère", "Light image viewer", "Visor de imágenes ligero", "Visualizzatore di immagini leggero"),
 "sHADEX": ("image", "Effets d'interface à essayer et régler", "Interface effects to try and tune", "Efectos de interfaz para probar", "Effetti di interfaccia da provare"),
 "mKOBO": ("text", "Trouve des livres libres pour la liseuse", "Finds free books for your e-reader", "Encuentra libros libres para el lector", "Trova libri liberi per l'e-reader"),
 "mPARLE": ("text", "Traduit le texte sélectionné", "Translates the selected text", "Traduce el texto seleccionado", "Traduce il testo selezionato"),
 "mPDF": ("text", "Lit, annote et remplit les PDF", "Reads, annotates and fills in PDFs", "Lee, anota y rellena PDF", "Legge, annota e compila i PDF"),
 "mSTICK": ("text", "Notes de bureau empilables", "Stackable desktop notes", "Notas de escritorio apilables", "Note da scrivania impilabili"),
 "qNOTES": ("text", "Notes en texte enrichi, toujours à portée", "Rich text notes, always at hand", "Notas con formato, siempre a mano", "Note formattate, sempre a portata"),
 "mDESK": ("desk", "Mémorise la place des icônes et fenêtres", "Remembers icon and window positions", "Recuerda la posición de iconos y ventanas", "Ricorda la posizione di icone e finestre"),
 "mHAZE": ("desk", "Voile tout sauf la fenêtre active", "Dims all but the active window", "Vela todo menos la ventana activa", "Vela tutto tranne la finestra attiva"),
 "mHUB": ("desk", "Installe et met à jour les applis maison", "Installs and updates the toolkit apps", "Instala y actualiza las apps del toolkit", "Installa e aggiorna le app del toolkit"),
 "mLINKS": ("desk", "Liens et dossiers dans la barre des menus", "Links and folders in the menu bar", "Enlaces y carpetas en la barra de menús", "Link e cartelle nella barra dei menu"),
 "mMOUSE": ("desk", "Règle la souris, la molette, les boutons", "Sets the mouse, wheel and buttons", "Ajusta el ratón, la rueda y los botones", "Regola mouse, rotella e pulsanti"),
 "mPASTE": ("desk", "Colle en texte brut partout", "Pastes as plain text everywhere", "Pega como texto sin formato", "Incolla come testo semplice ovunque"),
 "mPIE": ("desk", "Menu circulaire sous le pointeur", "Pie menu under the pointer", "Menú circular bajo el puntero", "Menu circolare sotto il puntatore"),
 "mSCREENS": ("desk", "Dispose et règle les écrans", "Arranges and adjusts displays", "Coloca y ajusta las pantallas", "Dispone e regola gli schermi"),
 "mSPACES": ("desk", "Sépare les icônes de la barre des menus", "Separates menu bar icons", "Separa los iconos de la barra de menús", "Separa le icone della barra dei menu"),
 "mTAB": ("desk", "Passe d'une fenêtre à l'autre", "Switches between windows", "Cambia de una ventana a otra", "Passa da una finestra all'altra"),
 "MAiLS": ("chat", "Messagerie iCloud, Gmail et IMAP", "Mail for iCloud, Gmail and IMAP", "Correo de iCloud, Gmail e IMAP", "Posta iCloud, Gmail e IMAP"),
 "mCONTACTS": ("chat", "Cherche, appelle ou écrit à quelqu'un", "Finds, calls or writes to someone", "Busca, llama o escribe a alguien", "Cerca, chiama o scrive a qualcuno"),
 "mSIGNS": ("chat", "Compose des signatures de mail", "Builds email signatures", "Crea firmas de correo", "Crea firme per le e-mail"),
 "mSTAGRAM": ("chat", "Instagram en version téléphone", "Instagram, phone version", "Instagram en versión móvil", "Instagram in versione telefono"),
 "SOCiALS": ("chat", "Toutes les messageries dans une fenêtre", "Every messenger in one window", "Toda la mensajería en una ventana", "Tutte le chat in una finestra"),
 "hdCLEANER": ("care", "Nettoie le disque", "Cleans up the disk", "Limpia el disco", "Pulisce il disco"),
 "mCLEAN": ("care", "Surveille et libère la mémoire", "Watches and frees memory", "Vigila y libera la memoria", "Controlla e libera la memoria"),
 "mSILENCE": ("care", "Pare-feu, appli par appli", "Per-app firewall", "Cortafuegos, app por app", "Firewall, app per app"),
 "mTHEATER": ("life", "Prochaines sorties cinéma et séries", "Upcoming films and series", "Próximos estrenos de cine y series", "Prossime uscite di film e serie"),
 "ARCHiVES": ("file", "Ouvre et crée des archives", "Opens and creates archives", "Abre y crea archivos comprimidos", "Apre e crea archivi"),
 "mBACKUP": ("file", "Copies miroir planifiées", "Scheduled mirror copies", "Copias espejo programadas", "Copie speculari pianificate"),
 "mCLOUD": ("file", "Monte les clouds comme des disques", "Mounts clouds as disks", "Monta las nubes como discos", "Monta i cloud come dischi"),
 "mDOWN": ("file", "Télécharge vidéos et sons", "Downloads video and audio", "Descarga vídeos y audio", "Scarica video e audio"),
 "mMTP": ("file", "Monte les tablettes Android", "Mounts Android tablets", "Monta las tabletas Android", "Monta i tablet Android"),
 "mRING": ("file", "Convertit au clic droit", "Converts from a right-click", "Convierte con el clic derecho", "Converte con il clic destro"),
 "mSYNCH": ("file", "Synchronise Mac et tablette", "Syncs Mac and tablet", "Sincroniza Mac y tableta", "Sincronizza Mac e tablet"),
 "mTORRENT": ("file", "Cherche et télécharge des torrents", "Finds and downloads torrents", "Busca y descarga torrents", "Cerca e scarica torrent"),
 "mGIT": ("code", "Client Git visuel", "Visual Git client", "Cliente Git visual", "Client Git visuale"),
 "mTOKENS": ("code", "Quotas d'IA dans la barre des menus", "AI quotas in the menu bar", "Cuotas de IA en la barra de menús", "Quote IA nella barra dei menu"),
 "mUGGINFACE": ("code", "Modèles d'IA adaptés à ce Mac", "AI models that suit this Mac", "Modelos de IA para este Mac", "Modelli IA adatti a questo Mac"),
 "mZSH": ("code", "Configure zsh et iTerm", "Sets up zsh and iTerm", "Configura zsh e iTerm", "Configura zsh e iTerm"),
 "wCLAUDE": ("code", "Navigateur piloté par IA", "AI-driven browser", "Navegador controlado por IA", "Browser guidato dall'IA"),
 "mAMIGA": ("game", "Émulateur Amiga", "Amiga emulator", "Emulador de Amiga", "Emulatore Amiga"),
 "mDOSBOX": ("game", "Lance les jeux MS-DOS", "Runs MS-DOS games", "Abre juegos de MS-DOS", "Avvia i giochi MS-DOS"),
 "mDROÏD": ("game", "Applis Android en fenêtres", "Android apps in windows", "Apps de Android en ventanas", "App Android in finestre"),
 "mISO": ("game", "Crée et monte les images disque", "Creates and mounts disk images", "Crea y monta imágenes de disco", "Crea e monta immagini disco"),
 "mSCUMM": ("game", "Lance les jeux d'aventure ScummVM", "Runs ScummVM adventure games", "Abre aventuras de ScummVM", "Avvia le avventure ScummVM"),
 "TESSERaCT": ("game", "Machines virtuelles", "Virtual machines", "Máquinas virtuales", "Macchine virtuali"),
 "mCASTING": ("sound", "Casting et clonage de voix", "Voice casting and cloning", "Casting y clonación de voces", "Casting e clonazione di voci"),
 "mSOUND": ("sound", "Convertit et édite l'audio", "Converts and edits audio", "Convierte y edita audio", "Converte e modifica l'audio"),
 "mTALKIE": ("sound", "Extrait les voix des jeux LucasArts", "Extracts voices from LucasArts games", "Extrae voces de juegos de LucasArts", "Estrae le voci dai giochi LucasArts"),
}
out = {}
for nom, (theme, *d) in T.items():
    if nom not in IDS: print("absente de mHUB :", nom); continue
    out[IDS[nom]] = {"t": theme, "d": d}
# mDOCK lui-même
out["fr.stephan.mdock"] = {"t": "desk", "d": ["Ouvre les dossiers du Dock par thème", "Opens Dock folders by theme", "Abre las carpetas del Dock por temas", "Apre le cartelle del Dock per tema"]}
json.dump(out, open(os.path.join(ICI, "../../Resources/applis.json"), "w"), ensure_ascii=False, separators=(",", ":"), sort_keys=True)
trop = [(n, x) for n, (_, *d) in T.items() for x in d if len(x) > 42]
print(len(out), "applis,", "trop longues :", trop)
