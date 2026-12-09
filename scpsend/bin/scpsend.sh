#!/bin/bash
# scpsend.sh -- Send files/folders to a remote server via SCP
# Usage: scpsend.sh <host> <file1> [file2] [dir1] ...

if [ $# -lt 2 ]; then
    echo "Usage: scpsend.sh <host> <file1> [file2] [dir1] ..."
    exit 1
fi

HOST="$1"
shift

scp -r "$@" "${HOST}:/tmp/"
SCP_EXIT=$?

if [ $SCP_EXIT -eq 0 ]; then
    echo ""
    echo "-- Transfert termine avec succes vers ${HOST}:/tmp/ --"
else
    echo ""
    echo "-- ERREUR: le transfert a echoue (code $SCP_EXIT) --"
fi

echo "Fermeture dans 10 secondes..."
sleep 10
