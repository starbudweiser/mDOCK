# mDOCK: user guide

## Install

1. Download `mDOCK.zip` from the [latest release](https://github.com/starbudweiser/mDOCK/releases/latest), move mDOCK to your Applications folder and open it. Its icon appears in the menu bar with a welcome bubble.
2. Give the permission it asks for (see below). If the Dock does not react within a few seconds, open the mDOCK window once.
3. Click a folder of apps in the Dock.

### Give the permission

On macOS 27.3 or later, click **Open System Settings** in the mDOCK bubble. The "System & App Protection Override" pane opens.

1. Click +, then mDOCK under "Recently Requested".
2. Choose "Override System Protections". "Choose Apps" is not enough: mDOCK would not receive your clicks.
3. Accept each red warning, then click "Allow System & App Protection Override".
4. Enter your password if macOS asks for it.

On earlier versions, click **Allow** and turn mDOCK on in the window that macOS opens.

macOS has no access limited to the Dock, hence these warnings. mDOCK uses this access to find the folders in the Dock and answer your click. It reads neither your windows nor what you type elsewhere.

## Open an app

| View | Choose it when |
| --- | --- |
| **Drawers** | you have many apps, or forgot a name. Point at a theme and its apps appear with what they do. |
| **Blocks** | you want to see everything at once. Each theme has its block. |
| **Arc** | you know the gesture. Aim at a theme around the Dock, then the app behind it. Ten apps per theme at most; beyond that, the nine you open most and a "…" button to the drawer. |
| **Grid** | the folder is small. Subfolders come first and open in the same panel; apps follow, then files by type. |

The three buttons at the top right of the panel switch views. mDOCK remembers the choice for that folder.

A green dot marks an app that is already running. A brief tint marks an app updated since your last visit.

## All the apps on your Mac

Press ⌥⌘A from anywhere: a panel opens in the middle of the screen with the apps from your Applications folders, sorted by theme. Themes are on the left, apps on the right. Type a name or a use to search, move with the arrows, open with ↩ and close with Esc.

You can change the shortcut in the settings: ⌥⌘A, ⌃⌥Space, F4 or none. With F4 you may need to hold fn. The mDOCK icon menu opens the same panel.

## Search

Start typing as soon as the panel is open. The search covers name, description and theme, and ignores accents.

| Key | Effect |
| --- | --- |
| ↑ ↓ | next or previous app |
| ← → | next or previous theme, when the search is empty |
| Return | open the selected app |
| ⇥ | next view |
| Esc | clear the search, then close |

⌘-click an app to show it in the Finder.

## Open a file with the right app

Hold a file over a Dock folder for a moment. The panel opens and lights only the apps that can read that file. Drop it on one of them. Dropped anywhere else in the panel, the file stays where it was.

Dropped on the folder icon itself, the file is moved there by Apple's Dock, as usual.

## Sort

mDOCK suggests a theme for each app from its category and the files it opens. To correct it:

- in the drawers, drag an app onto another theme;
- drag a theme up or down to change the order;
- right-click an app: **Move to**, **New theme…**, **Edit description…**, **Restore the suggested theme**;
- right-click a theme: **Rename theme…**.

## Choose which folders mDOCK opens

Click the menu bar icon. The window lists your Dock folders, each with a menu. **Apple's Dock** gives the folder back to macOS. **Reset** returns to the suggested views.

Folders that macOS protects (Downloads, Documents, iCloud Drive, external disks) stay with Apple's Dock until you choose a view. macOS will then ask you for access.

## Get Apple's Dock back

A click with ⌥, ⌘, ⌃ or ⇧, a long press or a right-click keep Apple's behavior. The switch at the top of the window pauses mDOCK. If you quit mDOCK, the Dock works as before.

## Settings

Light, dark or automatic appearance; language; highly legible font; text size from 100 to 150%; interface size from 90 to 150% (⌥ + and ⌥ −); animation effects; open at login; updates.

mDOCK looks for a new version once a day and installs it by itself. Turn off "Install updates automatically" to decide yourself.

The effects turn themselves off when the Mac reduces motion.

## If it does not respond

- **The click still opens Apple's grid.** Check the switch in the window, then "Access to the Dock" in Settings. If it is already allowed, remove mDOCK from the macOS list and add it again.
- **A folder stayed with Apple's Dock.** It holds mostly documents, or macOS protects it. Choose a view in the window.
- **The arc does not appear.** It needs a Dock at the bottom of the screen; on the side, mDOCK opens the drawers.

Settings are in `~/Library/Application Support/mDOCK`.
