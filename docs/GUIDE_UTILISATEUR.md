# mDOCK : guide d'utilisation

## Installer

1. Téléchargez `mDOCK.zip` dans la [dernière version](https://github.com/starbudweiser/mDOCK/releases/latest), placez mDOCK dans le dossier Applications et ouvrez-le. Son icône apparaît dans la barre des menus, avec une bulle d'accueil.
2. Donnez l'autorisation demandée (voir ci-dessous). Si le Dock ne réagit pas dans les secondes qui suivent, ouvrez une fois la fenêtre de mDOCK.
3. Cliquez sur un dossier d'applis dans le Dock.

### Donner l'autorisation

Avec macOS 27.3 ou plus récent, cliquez sur **Ouvrir Réglages Système** dans la bulle de mDOCK. Le volet « Ignorer les protections du système et des apps » s'ouvre.

1. Cliquez sur +, puis sur mDOCK sous « Demande récente ».
2. Choisissez « Ignorer les protections système ». « Choisir des apps » ne suffit pas : mDOCK ne recevrait pas vos clics.
3. Validez chaque avertissement rouge, puis cliquez sur « Permettre d'ignorer les protections du système et des apps ».
4. Entrez votre mot de passe si macOS le demande.

Avec une version plus ancienne, cliquez sur **Autoriser** et cochez mDOCK dans la fenêtre que macOS ouvre.

macOS ne propose pas d'accès limité au Dock, d'où ces avertissements. mDOCK se sert de cet accès pour repérer les dossiers du Dock et répondre à votre clic. Il ne lit ni vos fenêtres ni ce que vous tapez ailleurs.

## Ouvrir une appli

| Vue | À choisir quand |
| --- | --- |
| **Tiroirs** | vous avez beaucoup d'applis, ou oublié un nom. Survolez un thème, ses applis s'affichent avec ce qu'elles font. |
| **Quartiers** | vous voulez tout voir d'un coup. Chaque thème a son bloc. |
| **Arc** | vous connaissez le geste. Visez un thème autour du Dock, puis l'appli derrière. Dix applis par thème au plus ; au-delà, les neuf plus ouvertes et un bouton « … » vers le tiroir. |
| **Grille** | le dossier est petit. Les sous-dossiers viennent en premier et s'ouvrent dans le même panneau ; suivent les applis, puis les fichiers par type. |

Les trois boutons en haut à droite du panneau changent de vue. mDOCK retient le choix pour ce dossier.

Un point vert signale une appli déjà ouverte. Une teinte passagère signale une appli mise à jour depuis votre dernière visite.

## Toutes les applis du Mac

Tapez ⌥⌘A, où que vous soyez : un panneau s'ouvre au centre de l'écran avec les applis des dossiers Applications, rangées par thème. Les thèmes sont à gauche, les applis à droite. Tapez un nom ou un usage pour chercher, déplacez-vous avec les flèches, ouvrez avec ↩ et fermez avec Échap.

Le raccourci se change dans les réglages : ⌥⌘A, ⌃⌥Espace, F4 ou aucun. Avec F4, il peut falloir maintenir la touche fn. Le menu de l'icône mDOCK ouvre aussi ce panneau.

## Chercher

Tapez dès que le panneau est ouvert. La recherche porte sur le nom, la description et le thème, sans tenir compte des accents.

| Touche | Effet |
| --- | --- |
| ↑ ↓ | appli suivante ou précédente |
| ← → | thème suivant ou précédent, si la recherche est vide |
| Entrée | ouvrir l'appli désignée |
| ⇥ | vue suivante |
| Échap | effacer la recherche, puis fermer |

⌘ clic sur une appli la montre dans le Finder.

## Ouvrir un fichier avec la bonne appli

Tenez un fichier un instant au-dessus d'un dossier du Dock. Le panneau s'ouvre et n'éclaire que les applis capables de lire ce fichier. Déposez-le sur l'une d'elles. Lâché ailleurs, le fichier ne bouge pas.

Lâché sur l'icône du dossier elle-même, le fichier y est rangé par le Dock d'Apple, comme d'habitude.

## Ranger

mDOCK propose un thème pour chaque appli, d'après sa catégorie et les fichiers qu'elle ouvre. Pour corriger :

- dans les tiroirs, glissez une appli sur un autre thème ;
- glissez un thème plus haut ou plus bas pour changer l'ordre ;
- clic droit sur une appli : **Ranger dans**, **Nouveau thème…**, **Modifier la description…**, **Rétablir le rangement proposé** ;
- clic droit sur un thème : **Renommer le thème…**.

## Choisir quels dossiers mDOCK ouvre

Cliquez sur l'icône de la barre des menus. La fenêtre liste vos dossiers du Dock avec un menu pour chacun. **Dock d'Apple** rend le dossier à macOS. **Rétablir** revient aux vues proposées.

Les dossiers que macOS protège (Téléchargements, Documents, iCloud Drive, disques externes) restent au Dock d'Apple tant que vous ne choisissez pas une vue. macOS vous demandera alors l'accès.

## Retrouver le Dock d'Apple

Un clic avec ⌥, ⌘, ⌃ ou ⇧, un appui prolongé ou un clic droit gardent le comportement d'Apple. L'interrupteur en haut de la fenêtre met mDOCK en pause. Si vous quittez mDOCK, le Dock répond comme avant.

## Réglages

Apparence claire, sombre ou automatique ; langue ; police très lisible ; taille du texte de 100 à 150 % ; taille de l'interface de 90 à 150 % (⌥ + et ⌥ −) ; effets d'animation ; ouverture au démarrage ; mises à jour.

mDOCK cherche une nouvelle version une fois par jour et l'installe seul. Coupez « Installer les mises à jour automatiquement » pour décider vous-même.

Les effets se coupent d'eux-mêmes si le Mac réduit les animations.

## Si ça ne répond pas

- **Le clic ouvre encore la grille d'Apple.** Vérifiez l'interrupteur de la fenêtre, puis « Accès au Dock » dans les réglages. S'il est déjà autorisé, retirez mDOCK de la liste de macOS et ajoutez-le de nouveau.
- **Un dossier est resté au Dock d'Apple.** Il contient surtout des documents, ou macOS le protège. Choisissez une vue dans la fenêtre.
- **L'arc n'apparaît pas.** Il demande un Dock en bas de l'écran ; sur le côté, mDOCK ouvre les tiroirs.

Les réglages sont dans `~/Library/Application Support/mDOCK`.
