#!/bin/bash
# scpsend-sync.sh -- Regenere les menus "Envoyer SCP" a partir de ~/.ssh/config
# Cibles : Dolphin (servicemenu KIO), Caja (scripts), Nemo (actions), Flameshot (lanceurs .desktop)
# Lance par l'unite systemd scpsend-sync.path a chaque modification de ~/.ssh/config.
# Peut aussi etre lance a la main.
#
# Hotes retenus : premier nom de chaque ligne "Host", sans jokers (* ? !), sans les forges
# (github.com, gitlab.com, bitbucket.org) ni les noms listes, un par ligne, dans
# ~/.config/remia-tooling/scpsend/exclure.
#
# Variables (autotest) : SCPSEND_SSH_CONFIG, SCPSEND_BIN.

VERSION="1.2.0"
set -u
SSH_CONFIG="${SCPSEND_SSH_CONFIG:-$HOME/.ssh/config}"
BIN="${SCPSEND_BIN:-$(CDPATH= cd -- "$(dirname "$0")" && pwd)}"
EXCLURE="$HOME/.config/remia-tooling/scpsend/exclure"
FORGES_RE='^(github\.com|gitlab\.com|bitbucket\.org)$'

[ "${1:-}" = --version ] && { echo "scpsend-sync $VERSION"; exit 0; }

HOSTS=()
if [ -r "$SSH_CONFIG" ]; then
    mapfile -t HOSTS < <(
        awk 'tolower($1)=="host" {print $2}' "$SSH_CONFIG" \
            | grep -v '[*?!]' | grep -Ev "$FORGES_RE" \
            | { if [ -r "$EXCLURE" ]; then grep -vxF -f <(grep -v '^[[:space:]]*\(#\|$\)' "$EXCLURE"); else cat; fi; } \
            | awk '!seen[$0]++'
    )
fi

id_of() { echo "$1" | tr -c 'A-Za-z0-9\n' '_'; }

# --- Dolphin ---
KIO_DIR="$HOME/.local/share/kio/servicemenus"
mkdir -p "$KIO_DIR"
{
    echo "[Desktop Entry]"
    echo "Type=Service"
    echo "X-KDE-ServiceTypes=KonqPopupMenu/Plugin"
    echo "MimeType=all/allfiles;inode/directory;"
    echo "X-KDE-Submenu=Envoyer SCP"
    printf 'Actions='
    for h in "${HOSTS[@]}"; do printf 'scp_%s;' "$(id_of "$h")"; done
    echo
    for h in "${HOSTS[@]}"; do
        echo
        echo "[Desktop Action scp_$(id_of "$h")]"
        echo "Name=$h"
        echo "Exec=$BIN/scpsend-caja.sh $h %F"
    done
} > "$KIO_DIR/scpsend.desktop"
chmod 750 "$KIO_DIR/scpsend.desktop"
# Ancien emplacement (Plasma 5) : lu en plus du nouveau, il doublerait le sous-menu
rm -f "$HOME/.local/share/kservices5/ServiceMenus/scpsend.desktop"

# --- Caja ---
CAJA_DIR="$HOME/.config/caja/scripts/Envoyer SCP"
mkdir -p "$CAJA_DIR"
find "$CAJA_DIR" -maxdepth 1 -type f -delete
for h in "${HOSTS[@]}"; do
    printf '#!/bin/bash\nexec %s/scpsend-caja.sh %s\n' "$BIN" "$h" > "$CAJA_DIR/$h"
    chmod 750 "$CAJA_DIR/$h"
done

# --- Nemo ---
# Une action par hote, rangees dans le sous-menu "Envoyer SCP" par ~/.config/nemo/actions-tree.json
# (Nemo 6 ; un Nemo plus ancien ignore ce fichier et montre les actions a plat).
# %F : les chemins selectionnes, passes a scpsend-caja.sh.
NEMO_DIR="$HOME/.local/share/nemo/actions"
mkdir -p "$NEMO_DIR"
rm -f "$NEMO_DIR"/scpsend-*.nemo_action
for h in "${HOSTS[@]}"; do
    cat > "$NEMO_DIR/scpsend-$h.nemo_action" <<EOF
[Nemo Action]
Name=Envoyer SCP : $h
Comment=Envoyer vers $h:/tmp/
Exec=$BIN/scpsend-caja.sh $h %F
Icon-Name=network-server
Selection=notnone
Extensions=any;
EOF
done
command -v python3 >/dev/null \
    && python3 "$BIN/scpsend-nemo-tree.py" "$HOME/.config/nemo/actions-tree.json" "${HOSTS[@]}"

# --- Flameshot ("Ouvrir avec") ---
APP_DIR="$HOME/.local/share/applications"
mkdir -p "$APP_DIR"
rm -f "$APP_DIR"/scpsend-*.desktop
for h in "${HOSTS[@]}"; do
    cat > "$APP_DIR/scpsend-$h.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=SCP vers $h
Comment=Envoyer la capture vers $h:/tmp/
Exec=$BIN/scpsend-flameshot.sh $h %f
Icon=network-server
Terminal=false
Categories=Graphics;Science;
NotShowIn=GNOME;KDE;XFCE;MATE;LXDE;LXQt;Cinnamon;Unity;Pantheon;
EOF
done
command -v update-desktop-database >/dev/null && update-desktop-database "$APP_DIR" 2>/dev/null
for k in kbuildsycoca6 kbuildsycoca5; do
    command -v "$k" >/dev/null && { "$k" >/dev/null 2>&1; break; }
done

echo "scpsend-sync : ${#HOSTS[@]} hotes -> ${HOSTS[*]:-}"
