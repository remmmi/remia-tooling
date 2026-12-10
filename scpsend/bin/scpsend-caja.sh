#!/bin/bash
# scpsend-caja.sh -- Pont entre les menus (Dolphin, Caja, Nemo) et l'envoi
# Usage (appele par un script Caja)             : scpsend-caja.sh <host>
# Usage (appele par Dolphin ou une action Nemo) : scpsend-caja.sh <host> <chemin>...
# Recupere les fichiers selectionnes (arguments, sinon variable Caja), puis lance la fenetre
# scpsend-gui.py. Sans Tkinter (python3-tk absent) : scpsend.sh dans un terminal.

HOST="$1"
shift
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)

# Caja fournit les chemins selectionnes (un par ligne) dans cette variable.
mapfile -t FILES <<< "${CAJA_SCRIPT_SELECTED_FILE_PATHS:-}"

# Dolphin et Nemo passent les chemins en arguments : ils priment sur la variable Caja.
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

# SCPSEND_GUI=1|0 force la reponse (autotest).
gui_ok() {
    case "${SCPSEND_GUI:-}" in 1) return 0 ;; 0) return 1 ;; esac
    python3 -c 'import tkinter' 2>/dev/null
}
if gui_ok; then
    exec "$HERE/scpsend-gui.py" "$HOST" "${ARGS[@]}"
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
