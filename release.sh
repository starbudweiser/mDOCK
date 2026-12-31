#!/bin/bash
# Publie une version de mDOCK : build universel, notarisation (Developer ID), release GitHub avec mDOCK.zip et son .sha256,
# que la mise à jour automatique de l'appli va chercher. Notes : DEV/_TOOLS/changelogs/mDOCK_<version>.txt (4 langues).
# Usage : ./release.sh [version]   (par défaut 1.0.0 ; le tag devient v<version>). À lancer sur demande seulement.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${1:-1.0.0}"
NOTARIZE="/Volumes/OWC 6To/TAF/DEV/_TOOLS/notarize_app.sh"
DIST="$(mktemp -d)"
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "release : modifications non commitées" >&2; exit 1; }
git fetch -q origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "release : pas synchronisé avec origin/main (push manquant)" >&2; exit 1; }
VERSION="$VERSION" UNIVERSAL=1 NO_INSTALL=1 ./build_app.sh
dev/work/build/mDOCK.app/Contents/MacOS/mDOCK --selftest
DIST="$DIST" "$NOTARIZE" dev/work/build/mDOCK.app
(cd "$DIST" && shasum -a 256 mDOCK.zip > mDOCK.zip.sha256)
python3 "/Volumes/OWC 6To/TAF/DEV/_TOOLS/release_notes.py" mDOCK "$VERSION" --sha "$DIST/mDOCK.zip.sha256" -o "$DIST/notes.md"
gh release create "v$VERSION" "$DIST/mDOCK.zip" "$DIST/mDOCK.zip.sha256" --target main --title "mDOCK $VERSION" --notes-file "$DIST/notes.md"
git fetch -q --tags origin || true          # l'étiquette de la publication numérote ensuite les builds locaux (build_app.sh)
echo "✓ https://github.com/starbudweiser/mDOCK/releases/tag/v$VERSION"
