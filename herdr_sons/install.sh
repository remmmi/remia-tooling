#!/usr/bin/env bash
# Installe (ou met à jour) herdr-sons : idempotent, relançable à volonté.
#
#   ./install.sh              sons -> ~/.config/herdr/sounds, démon -> ~/.local/bin, unité systemd, activation
#   ./install.sh --check      constate seulement (poste, fichiers, unité, config herdr), ne modifie rien
#   ./install.sh --uninstall  arrête l'unité et retire ce qui a été posé (les sons ajoutés à la main restent)
#   options : --bin DIR (défaut ~/.local/bin)   --bibliotheque NOM (défaut noel ; aussi blues, ou la sienne)
#
# Poste de travail seulement : sans session graphique (un VPS), ne pose rien et sort en code 0.
# N'écrit que dans --bin, ~/.config/systemd/user/herdr-son-aleatoire.service, ~/.config/herdr/sounds/
# et, si elle n'y est pas, une section [ui.sound] entre marqueurs à la fin de ~/.config/herdr/config.toml.
#
# Avec le plugin Claude Code « herdr-sons » (marketplace remia-tooling), ce script est lancé au
# démarrage de session quand la version ou le réglage « bibliotheque » change.
set -euo pipefail

HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
BIN="$HOME/.local/bin"
UNITS="$HOME/.config/systemd/user"
HERDR_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/herdr"
SONS="$HERDR_CONF/sounds"
CONFIG="$HERDR_CONF/config.toml"
UNIT=herdr-son-aleatoire.service
MODE=install
LIB=noel

while [ $# -gt 0 ]; do
  case "$1" in
    --bin)          BIN=$2; shift 2 ;;
    --bibliotheque) LIB=$2; shift 2 ;;
    --check)        MODE=check; shift ;;
    --uninstall)    MODE=uninstall; shift ;;
    -h|--help)      sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "argument inconnu : $1 (voir --help)" >&2; exit 2 ;;
  esac
done
case "$LIB" in ""|*[!A-Za-z0-9_-]*) echo "--bibliotheque : lettres, chiffres, - et _ seulement" >&2; exit 2 ;; esac

# Un poste de travail a une session graphique (x11 ou wayland) ouverte par l'utilisateur ; un VPS n'en a pas.
# HERDR_SONS_POSTE=1|0 force la réponse (autotest).
poste_de_travail() {
  case "${HERDR_SONS_POSTE:-}" in 1) return 0 ;; 0) return 1 ;; esac
  command -v loginctl >/dev/null || return 1
  # « Display » existe aussi sur un VPS (la session SSH, de type tty) : c'est le type qui tranche
  local session; session=$(loginctl show-user "$(id -un)" -p Display --value 2>/dev/null)
  [ -n "$session" ] || return 1
  case "$(loginctl show-session "$session" -p Type --value 2>/dev/null)" in x11|wayland|mir) return 0 ;; *) return 1 ;; esac
}
# systemd utilisateur joignable : « running » ou « degraded » (une unité en échec rend « degraded », rc 1)
user_systemd_ok() { case "$(systemctl --user is-system-running 2>/dev/null)" in running|degraded) return 0 ;; *) return 1 ;; esac; }
find_herdr() { command -v herdr || ls "$HOME/.local/bin/herdr" "$HOME/.cargo/bin/herdr" 2>/dev/null | head -n 1 || true; }
lecteur() { for p in paplay pw-play ffplay mpg123 mpv; do command -v "$p" >/dev/null && { echo "$p"; return 0; }; done; return 1; }
reload_herdr() { local h; h=$(find_herdr); [ -n "$h" ] && "$h" server reload-config >/dev/null 2>&1 || true; }
# la section [ui.sound] de herdr pointe-t-elle sur le fichier que le démon remplace ?
config_etat() {
  [ -f "$CONFIG" ] || { echo absente; return; }
  grep -Eq '^[[:space:]]*\[ui\.sound\]' "$CONFIG" || { echo sans-section; return; }
  grep -Eq '^[[:space:]]*path[[:space:]]*=[[:space:]]*"sounds/notification\.mp3"' "$CONFIG" && echo ok || echo autre
}

ok()  { echo "[ok] $*"; }
ko()  { echo "[!!] $*"; }

if [ "$MODE" = uninstall ]; then
  systemctl --user disable --now "$UNIT" 2>/dev/null || true
  rm -f "$UNITS/$UNIT" "$BIN/herdr-son-aleatoire"
  for d in "$HERE"/sons/*/; do
    n=$(basename "$d")
    for f in "$d"*.mp3; do rm -f "$SONS/bibliotheque-$n/$(basename "$f")"; done
    rmdir "$SONS/bibliotheque-$n" 2>/dev/null || true
  done
  [ -L "$SONS/bibliotheque" ] && rm -f "$SONS/bibliotheque"
  rm -f "$SONS/notification.mp3" "$SONS/.notification.tmp"
  rmdir "$SONS" 2>/dev/null || true
  if [ -f "$CONFIG" ] && grep -q '^# herdr-sons:start' "$CONFIG"; then
    sed -i '/^# herdr-sons:start/,/^# herdr-sons:end/d' "$CONFIG"
    echo "retiré : section [ui.sound] posée par herdr-sons dans $CONFIG (herdr reprend son son intégré)"
  elif [ "$(config_etat)" = ok ]; then
    echo "à retirer à la main : la section [ui.sound] de $CONFIG (elle n'a pas été posée par ce script)"
  fi
  rm -f "$HOME/.config/remia-tooling/herdr-sons/installed-version"
  systemctl --user daemon-reload 2>/dev/null || true
  reload_herdr
  echo "herdr-sons retiré"; exit 0
fi

if [ "$MODE" = check ]; then
  rc=0
  poste_de_travail && ok "poste de travail (session graphique)" || { ko "pas de session graphique : herdr-sons ne s'installe que sur un poste de travail"; rc=1; }
  command -v python3 >/dev/null && ok "python3" || { ko "python3 absent"; rc=1; }
  user_systemd_ok && ok "systemd --user joignable" || { ko "systemd --user injoignable"; rc=1; }
  H=$(find_herdr); [ -n "$H" ] && ok "herdr ($H)" || { ko "herdr introuvable"; rc=1; }
  p=$(lecteur) && ok "lecteur audio pour herdr : $p" || { ko "aucun lecteur audio (paplay, pw-play, ffplay, mpg123 ou mpv) : herdr ne peut rien jouer"; rc=1; }
  cmp -s "$HERE/herdr-son-aleatoire" "$BIN/herdr-son-aleatoire" 2>/dev/null && ok "$BIN/herdr-son-aleatoire identique au dépôt" || { ko "démon absent ou différent du dépôt (relancer ./install.sh)"; rc=1; }
  [ "$(systemctl --user is-active "$UNIT" 2>/dev/null)" = active ] && ok "$UNIT actif" || { ko "$UNIT inactif (journalctl --user -u herdr-son-aleatoire -n 20)"; rc=1; }
  [ "$(systemctl --user is-enabled "$UNIT" 2>/dev/null)" = enabled ] && ok "$UNIT activé au login" || ko "$UNIT non activé au login"
  if [ -L "$SONS/bibliotheque" ] && [ -d "$SONS/bibliotheque" ]; then
    ok "bibliothèque active : $(readlink "$SONS/bibliotheque") ($(find -L "$SONS/bibliotheque" -maxdepth 1 -name '*.mp3' | wc -l) sons)"
  else ko "$SONS/bibliotheque : lien absent ou cassé"; rc=1; fi
  case "$(config_etat)" in
    ok) ok "config.toml : [ui.sound] path = sounds/notification.mp3" ;;
    *)  ko "config.toml : pas de [ui.sound] avec path = \"sounds/notification.mp3\" (herdr joue son son intégré)"; rc=1 ;;
  esac
  exit $rc
fi

# ── poste de travail seulement
poste_de_travail || { echo "herdr-sons : pas de session graphique sur cette machine (VPS ?), rien n'est installé"; exit 0; }

# ── prérequis
command -v python3 >/dev/null || { echo "python3 requis" >&2; exit 1; }
user_systemd_ok || { echo "systemd --user injoignable : il faut une session utilisateur" >&2; exit 1; }
[ -n "$(find_herdr)" ] || { echo "herdr introuvable (ni dans le PATH, ni ~/.local/bin, ni ~/.cargo/bin)" >&2; exit 1; }
lecteur >/dev/null || echo "attention : aucun lecteur audio (paplay, pw-play, ffplay, mpg123 ou mpv), herdr ne pourra rien jouer"

# ── sons : les bibliothèques du plugin, sans toucher aux sons ajoutés à la main
[ ! -e "$SONS/bibliotheque" ] || [ -L "$SONS/bibliotheque" ] || {
  echo "$SONS/bibliotheque est un vrai dossier : le renommer en bibliotheque-<nom>, ce script en fait un lien" >&2; exit 1; }
mkdir -p "$BIN" "$UNITS" "$SONS"
for d in "$HERE"/sons/*/; do
  n=$(basename "$d")
  mkdir -p "$SONS/bibliotheque-$n"
  install -m 0644 "$d"*.mp3 "$SONS/bibliotheque-$n/"
  echo "installé : $SONS/bibliotheque-$n/ ($(ls "$d" | wc -l) sons)"
done
[ -n "$(find "$SONS/bibliotheque-$LIB" -maxdepth 1 -name '*.mp3' 2>/dev/null | head -n 1)" ] || {
  echo "bibliothèque « $LIB » : $SONS/bibliotheque-$LIB absent ou sans mp3" >&2; exit 1; }
ln -sfn "bibliotheque-$LIB" "$SONS/bibliotheque"
echo "bibliothèque active : $LIB"

# ── herdr lit un seul fichier : lui dire lequel, si personne ne l'a déjà fait
case "$(config_etat)" in
  ok) ;;
  autre) echo "attention : $CONFIG a déjà une section [ui.sound] sans path = \"sounds/notification.mp3\" ; la régler à la main, sinon herdr ne jouera pas ces sons" ;;
  *) mkdir -p "$HERDR_CONF"
     printf '\n# herdr-sons:start (posé par le plugin herdr-sons, retiré par son install.sh --uninstall)\n[ui.sound]\npath = "sounds/notification.mp3"\n# herdr-sons:end\n' >> "$CONFIG"
     echo "ajouté : section [ui.sound] à la fin de $CONFIG" ;;
esac

# ── démon et unité ; le démon pose notification.mp3 et fait relire sa config à herdr dès son lancement
install -m 0755 "$HERE/herdr-son-aleatoire" "$BIN/herdr-son-aleatoire"
{
  cat "$HERE/units/$UNIT"
  [ "$BIN" != "$HOME/.local/bin" ] && printf '\n[Service]\nExecStart=\nExecStart=%s/herdr-son-aleatoire\n' "$BIN"
  true
} > "$UNITS/$UNIT"
echo "installé : $BIN/herdr-son-aleatoire, $UNITS/$UNIT"
systemctl --user daemon-reload
systemctl --user reset-failed "$UNIT" 2>/dev/null || true
systemctl --user enable "$UNIT" >/dev/null 2>&1
systemctl --user restart "$UNIT"
echo "unité $UNIT : $(systemctl --user is-active "$UNIT")"
echo "vérifier : ./install.sh --check ; journal : journalctl --user -u herdr-son-aleatoire -n 20"
