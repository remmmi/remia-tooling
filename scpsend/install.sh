#!/usr/bin/env bash
# Installe (ou met à jour) scpsend : idempotent, relançable à volonté.
#
#   ./install.sh              scripts -> ~/.local/bin, unité systemd scpsend-sync.path, menus générés
#   ./install.sh --check      constate seulement (poste, scripts, unité, menus), ne modifie rien
#   ./install.sh --uninstall  arrête l'unité, retire les scripts et les menus générés
#   options : --bin DIR (défaut ~/.local/bin)
#
# Poste de travail seulement : sans session graphique (un VPS), ne pose rien et sort en code 0.
# N'écrit que dans --bin, ~/.config/systemd/user/scpsend-sync.{path,service} et les menus :
# ~/.local/share/kio/servicemenus/scpsend.desktop, ~/.config/caja/scripts/Envoyer SCP/,
# ~/.local/share/nemo/actions/scpsend-*.nemo_action, le nœud « scpsend-submenu » de
# ~/.config/nemo/actions-tree.json, ~/.local/share/applications/scpsend-*.desktop.
#
# Avec le plugin Claude Code « scpsend » (marketplace remia-tooling), ce script est lancé au
# démarrage de session quand la version change.
set -euo pipefail

HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
BIN="$HOME/.local/bin"
UNITS="$HOME/.config/systemd/user"
SCRIPTS=(scpsend.sh scpsend-caja.sh scpsend-flameshot.sh scpsend-sync.sh scpsend-gui.py scpsend-nemo-tree.py)
MODE=install

while [ $# -gt 0 ]; do
  case "$1" in
    --bin)       BIN=$2; shift 2 ;;
    --check)     MODE=check; shift ;;
    --uninstall) MODE=uninstall; shift ;;
    -h|--help)   sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "argument inconnu : $1 (voir --help)" >&2; exit 2 ;;
  esac
done

# Un poste de travail a une session graphique (x11 ou wayland) ouverte par l'utilisateur ; un VPS n'en a pas.
# SCPSEND_POSTE=1|0 force la réponse (autotest).
poste_de_travail() {
  case "${SCPSEND_POSTE:-}" in 1) return 0 ;; 0) return 1 ;; esac
  command -v loginctl >/dev/null || return 1
  # « Display » existe aussi sur un VPS (la session SSH, de type tty) : c'est le type qui tranche
  local session; session=$(loginctl show-user "$(id -un)" -p Display --value 2>/dev/null)
  [ -n "$session" ] || return 1
  case "$(loginctl show-session "$session" -p Type --value 2>/dev/null)" in x11|wayland|mir) return 0 ;; *) return 1 ;; esac
}
user_systemd_ok() { case "$(systemctl --user is-system-running 2>/dev/null)" in running|degraded) return 0 ;; *) return 1 ;; esac; }

ok() { echo "[ok] $*"; }
ko() { echo "[!!] $*"; }

if [ "$MODE" = uninstall ]; then
  systemctl --user disable --now scpsend-sync.path 2>/dev/null || true
  rm -f "$UNITS/scpsend-sync.path" "$UNITS/scpsend-sync.service"
  systemctl --user daemon-reload 2>/dev/null || true
  command -v python3 >/dev/null && [ -f "$HERE/bin/scpsend-nemo-tree.py" ] \
    && python3 "$HERE/bin/scpsend-nemo-tree.py" "$HOME/.config/nemo/actions-tree.json" || true
  for s in "${SCRIPTS[@]}"; do rm -f "$BIN/$s"; done
  rm -f "$HOME/.local/share/kio/servicemenus/scpsend.desktop" \
        "$HOME/.local/share/kservices5/ServiceMenus/scpsend.desktop" \
        "$HOME"/.local/share/applications/scpsend-*.desktop \
        "$HOME"/.local/share/nemo/actions/scpsend-*.nemo_action
  rm -rf "$HOME/.config/caja/scripts/Envoyer SCP"
  echo "scpsend retiré (~/.ssh/config et ~/.config/remia-tooling/scpsend/exclure restent)"
  exit 0
fi

if ! poste_de_travail; then
  echo "scpsend : pas de session graphique (VPS ?), rien à poser"
  exit 0
fi

if [ "$MODE" = check ]; then
  rc=0
  for s in "${SCRIPTS[@]}"; do
    cmp -s "$HERE/bin/$s" "$BIN/$s" && ok "$BIN/$s" || { ko "$BIN/$s absent ou différent du plugin"; rc=1; }
  done
  [ "$(systemctl --user is-active scpsend-sync.path 2>/dev/null)" = active ] \
    && ok "scpsend-sync.path actif" || { ko "scpsend-sync.path inactif"; rc=1; }
  f="$HOME/.local/share/kio/servicemenus/scpsend.desktop"
  [ -f "$f" ] && ok "menu Dolphin : $(grep -c '^Name=' "$f") hôtes" || { ko "menu Dolphin absent"; rc=1; }
  n=$(find "$HOME/.local/share/nemo/actions" -maxdepth 1 -name 'scpsend-*.nemo_action' 2>/dev/null | wc -l)
  [ "$n" -gt 0 ] && ok "actions Nemo : $n hôtes" || { ko "actions Nemo absentes"; rc=1; }
  exit $rc
fi

user_systemd_ok || { echo "systemd --user injoignable : impossible de poser l'unité scpsend-sync.path" >&2; exit 1; }

mkdir -p "$BIN" "$UNITS"
for s in "${SCRIPTS[@]}"; do install -m 755 "$HERE/bin/$s" "$BIN/$s"; done

cat > "$UNITS/scpsend-sync.path" <<'EOF'
[Unit]
Description=Surveille ~/.ssh/config pour regenerer les menus Envoyer SCP

[Path]
PathChanged=%h/.ssh/config

[Install]
WantedBy=default.target
EOF
cat > "$UNITS/scpsend-sync.service" <<EOF
[Unit]
Description=Regenere les menus Envoyer SCP depuis ~/.ssh/config

[Service]
Type=oneshot
ExecStart=$BIN/scpsend-sync.sh
EOF

systemctl --user daemon-reload
systemctl --user enable --now scpsend-sync.path >/dev/null 2>&1
"$BIN/scpsend-sync.sh"
