#!/bin/bash
# scpsend-caja.sh -- Pont entre les scripts Caja et scpsend.sh
# Usage (appele par un script Caja): scpsend-caja.sh <host>
# Recupere les fichiers selectionnes via la variable Caja, puis lance
# scpsend.sh dans un terminal pour afficher la progression / saisir le mot de passe.

HOST="$1"
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)

# Caja fournit les chemins selectionnes (un par ligne) dans cette variable.
mapfile -t FILES <<< "${CAJA_SCRIPT_SELECTED_FILE_PATHS:-}"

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
