#!/bin/bash
# scpsend-flameshot.sh -- Envoie une capture Flameshot vers un hote SSH
# Usage (appele par le lanceur "Open With" de Flameshot):
#   scpsend-flameshot.sh <host> <fichier>
# Aucun terminal n'est ouvert: le resultat est affiche via une notification.

HOST="$1"
FILE="$2"

notify() {
    # $1 = titre, $2 = message
    if command -v kdialog >/dev/null 2>&1; then
        kdialog --title "$1" --passivepopup "$2" 6 >/dev/null 2>&1
    elif command -v notify-send >/dev/null 2>&1; then
        notify-send "$1" "$2" >/dev/null 2>&1
    elif command -v zenity >/dev/null 2>&1; then
        zenity --notification --text="$1 -- $2" >/dev/null 2>&1
    fi
}

if [ -z "$HOST" ] || [ -z "$FILE" ]; then
    notify "scpsend" "Usage: scpsend-flameshot.sh <host> <fichier>"
    exit 1
fi

if [ ! -f "$FILE" ]; then
    notify "scpsend -- echec" "Fichier introuvable: $FILE"
    exit 1
fi

# BatchMode=yes: sans terminal, une demande de mot de passe bloquerait le
# script indefiniment. Les hotes doivent donc etre joignables par cle SSH.
OUTPUT=$(scp -o BatchMode=yes "$FILE" "${HOST}:/tmp/" 2>&1)
STATUS=$?

if [ $STATUS -eq 0 ]; then
    notify "Capture envoyee" "${HOST}:/tmp/$(basename "$FILE")"
else
    notify "scpsend -- echec (code $STATUS)" "${OUTPUT:-erreur inconnue}"
    exit 1
fi
