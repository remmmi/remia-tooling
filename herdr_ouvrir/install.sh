#!/usr/bin/env bash
# Mise en place de herdr-ouvrir sur cette machine. Rejouable.
#
#   ./install.sh              pose ce qui manque
#   ./install.sh --check      constate seulement, ne modifie rien
#   ./install.sh --uninstall  retire les scripts, le shim et le raccourci herdr
#
# Partout : ~/.local/bin/herdr-ouvrir, ~/.local/bin/herdr-ouvrir-liste, et le raccourci prefix+f dans
# la config herdr (bloc entre « # herdr-ouvrir debut » et « # herdr-ouvrir fin »).
# Sur un poste de travail (session graphique) : en plus ~/.local/bin/xdg-open, le shim du clic.
# Lancé au démarrage de session par le hook du plugin (hooks/setup.sh).
#
# Variables (autotest) : HERDR_OUVRIR_POSTE=1|0, HERDR_OUVRIR_HERDR_CONFIG.
set -u
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
BIN="$HOME/.local/bin"
CONF="${HERDR_OUVRIR_HERDR_CONFIG:-$HOME/.config/herdr/config.toml}"
TOUCHE="prefix+f"
DEBUT="# herdr-ouvrir debut (posé par le plugin herdr-ouvrir, ne pas modifier à la main)"
FIN="# herdr-ouvrir fin"
SCRIPTS=(herdr-ouvrir herdr-ouvrir-liste)
MODE=install

while [ $# -gt 0 ]; do
  case "$1" in
    --check)     MODE=check; shift ;;
    --uninstall) MODE=uninstall; shift ;;
    -h|--help)   sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "argument inconnu : $1 (voir --help)" >&2; exit 2 ;;
  esac
done

# Un poste de travail a une session graphique (x11 ou wayland) ouverte par l'utilisateur ; un VPS n'en a pas.
poste_de_travail() {
  case "${HERDR_OUVRIR_POSTE:-}" in 1) return 0 ;; 0) return 1 ;; esac
  command -v loginctl >/dev/null || return 1
  local session; session=$(loginctl show-user "$(id -un)" -p Display --value 2>/dev/null)
  [ -n "$session" ] || return 1
  case "$(loginctl show-session "$session" -p Type --value 2>/dev/null)" in x11|wayland|mir) return 0 ;; *) return 1 ;; esac
}
ok() { echo "[ok] $*"; }
ko() { echo "[!!] $*"; }

# état du shim : absent, notre (identique), ancien (le nôtre d'une autre version, ou celui de ctrlmajMDTerm), etranger
etat_shim() {
  local f="$BIN/xdg-open"
  [ -e "$f" ] || { echo absent; return; }
  cmp -s "$HERE/bin/herdr-ouvrir-xdg" "$f" && { echo notre; return; }
  grep -q -e 'herdr-ouvrir' -e 'mdterm-open' "$f" 2>/dev/null && { echo ancien; return; }
  echo etranger
}

bloc() {
  printf '%s\n[[keys.command]]\nkey = "%s"\ntype = "popup"\ncommand = "%s"\nwidth = "80%%"\nheight = "60%%"\n%s\n' \
    "$DEBUT" "$TOUCHE" "$BIN/herdr-ouvrir-liste" "$FIN"
}
# la config sans notre bloc (ni la ligne vide qui le précède). Un bloc dont la ligne de fin manque ou a été
# modifiée n'est pas retiré : on ne sait pas où il s'arrête, et tout ce qui suit serait perdu.
sans_bloc() {
  [ -f "$CONF" ] || return 0
  awk -v fin="$FIN" '
    function vider() { if (vide) print ""; vide = 0 }
    /^# herdr-ouvrir debut/ && !dedans { dedans = 1; n = 0; avait_vide = vide; vide = 0; tampon[++n] = $0; next }
    dedans { tampon[++n] = $0; if ($0 == fin) { dedans = 0; n = 0 } next }
    { vider() }
    /^$/ { vide = 1; next }
    { print }
    END {
      if (dedans) { if (avait_vide) print ""; for (i = 1; i <= n; i++) print tampon[i] }
      else vider()
    }' "$CONF"
}
bloc_entier() { [ -f "$CONF" ] && awk -v fin="$FIN" '/^# herdr-ouvrir debut/ { d = 1 } d && $0 == fin { ok = 1 } END { exit !ok }' "$CONF"; }
bloc_present() { [ -f "$CONF" ] && grep -q '^# herdr-ouvrir debut' "$CONF" && grep -qxF "command = \"$BIN/herdr-ouvrir-liste\"" "$CONF" && grep -qxF "key = \"$TOUCHE\"" "$CONF"; }
touche_prise() { sans_bloc | grep -v '^[[:space:]]*#' | grep -qF "\"$TOUCHE\""; }

# recharge la config du serveur herdr s'il tourne, et écrit ses diagnostics, un par ligne
recharger() {
  local rep
  command -v herdr >/dev/null 2>&1 || return 0
  rep=$(herdr server reload-config 2>/dev/null) || return 0
  python3 -c 'import json,sys
for d in json.loads(sys.argv[1]).get("result",{}).get("diagnostics",[]): print(str(d).replace("\n"," "))' "$rep" 2>/dev/null
}

if [ "$MODE" = uninstall ]; then
  for s in "${SCRIPTS[@]}"; do rm -f "$BIN/$s"; done
  case "$(etat_shim)" in notre|ancien) rm -f "$BIN/xdg-open" ;; esac
  if [ -f "$CONF" ] && grep -q '^# herdr-ouvrir debut' "$CONF"; then
    if bloc_entier; then
      cp -p "$CONF" "$CONF.avant-retrait-herdr-ouvrir"
      tmp=$(mktemp) && sans_bloc > "$tmp" && cat "$tmp" > "$CONF"; rm -f "$tmp"
      recharger >/dev/null
    else
      echo "herdr-ouvrir : le bloc du raccourci dans $CONF a été modifié (ligne de fin introuvable), il n'est pas retiré : le supprimer à la main" >&2
    fi
  fi
  echo "herdr-ouvrir retiré (le cache ~/.cache/herdr-ouvrir et le dossier _herdr du coffre Obsidian restent)"
  exit 0
fi

if [ "$MODE" = check ]; then
  rc=0
  for s in "${SCRIPTS[@]}"; do
    cmp -s "$HERE/bin/$s" "$BIN/$s" && ok "$BIN/$s" || { ko "$BIN/$s absent ou différent du plugin"; rc=1; }
  done
  if bloc_present; then ok "raccourci $TOUCHE dans $CONF"
  elif touche_prise; then ko "raccourci absent : $TOUCHE est déjà pris dans $CONF"; rc=1
  else ko "raccourci $TOUCHE absent de $CONF"; rc=1; fi
  if poste_de_travail; then
    case "$(etat_shim)" in
      notre) ok "shim $BIN/xdg-open" ;;
      etranger) ko "$BIN/xdg-open existe et n'est pas celui du plugin : le clic ne passe pas par herdr-ouvrir"; rc=1 ;;
      *) ko "shim $BIN/xdg-open absent ou d'une autre version"; rc=1 ;;
    esac
    [ "$(command -v xdg-open)" = "$BIN/xdg-open" ] && ok "xdg-open résolu vers le shim dans ce shell" \
      || { ko "xdg-open n'est pas résolu vers $BIN/xdg-open dans ce shell (PATH du terminal graphique à vérifier)"; rc=1; }
    n=$("$HERE/bin/herdr-ouvrir" --hotes 2>/dev/null | wc -l)
    ok "hôtes de ~/.ssh/config acceptés : $n"
  else
    ok "pas de session graphique : ni shim ni relais du clic sur cette machine"
  fi
  exit $rc
fi

rc=0
mkdir -p "$BIN"
for s in "${SCRIPTS[@]}"; do install -m 755 "$HERE/bin/$s" "$BIN/$s"; done

if poste_de_travail; then
  case "$(etat_shim)" in
    etranger) echo "herdr-ouvrir : $BIN/xdg-open existe et vient d'ailleurs, il n'est pas remplacé ; le Ctrl+Maj+clic ne passera pas par herdr-ouvrir tant qu'il est là" >&2; rc=1 ;;
    notre) ;;
    *) install -m 755 "$HERE/bin/herdr-ouvrir-xdg" "$BIN/xdg-open" ;;
  esac
fi

if bloc_present; then
  :
elif touche_prise; then
  echo "herdr-ouvrir : $TOUCHE est déjà pris dans $CONF, raccourci de la liste non posé"
else
  mkdir -p "$(dirname "$CONF")"
  avant=$(recharger)
  sauvegarde=""
  [ -f "$CONF" ] && { sauvegarde="$CONF.avant-herdr-ouvrir"; cp -p "$CONF" "$sauvegarde"; }
  tmp=$(mktemp)
  { sans_bloc; [ -s "$CONF" ] && echo; bloc; } > "$tmp"
  cat "$tmp" > "$CONF"; rm -f "$tmp"
  apres=$(recharger)
  if [ -n "$(grep -vxF -f <(printf '%s\n' "$avant") <<< "$apres")" ]; then
    if [ -n "$sauvegarde" ]; then cat "$sauvegarde" > "$CONF"; else rm -f "$CONF"; fi
    recharger >/dev/null
    echo "herdr-ouvrir : herdr refuse la config avec le raccourci, $CONF remis comme avant" >&2
    rc=1
  fi
fi
exit $rc
