#!/bin/bash
# scpsend-caja.sh -- Pont entre les menus Caja et Nemo et scpsend.sh
# Usage (appele par un script Caja)   : scpsend-caja.sh <host>
# Usage (appele par une action Nemo)  : scpsend-caja.sh <host> <chemin>...
# Recupere les fichiers selectionnes (arguments, sinon variable Caja), puis lance
# scpsend.sh dans un terminal pour afficher la progression / saisir le mot de passe.

HOST="$1"
shift
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)

# Caja fournit les chemins selectionnes (un par ligne) dans cette variable.
mapfile -t FILES <<< "${CAJA_SCRIPT_SELECTED_FILE_PATHS:-}"

# Nemo passe les chemins en arguments : ils priment sur la variable Caja.
[ $# -gt 0 ] && FILES=("$@")

ARGS=()
for f in "${FILES[@]}"; do
    [ -n "$f" ] && ARGS+=("$f")
done

if [ ${#ARGS[@]} -eq 0 ]; then
    kdialog --error "Aucun fichier selectionne." 2>/dev/null \
        || zenity --error --text="Aucun fichier selectionne." 2>/dev/null
    exit 1
fi

# --separate force une nouvelle instance konsole (sinon les arguments
# peuvent etre rediriges vers une konsole existante).
if command -v konsole >/dev/null; then
    exec konsole --separate -e "$HERE/scpsend.sh" "$HOST" "${ARGS[@]}"
elif command -v mate-terminal >/dev/null; then
    exec mate-terminal -- "$HERE/scpsend.sh" "$HOST" "${ARGS[@]}"
else
    exec x-terminal-emulator -e "$HERE/scpsend.sh" "$HOST" "${ARGS[@]}"
fi
