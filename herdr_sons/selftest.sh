#!/usr/bin/env bash
# Autotest de herdr-sons dans un HOME jetable, avec de faux systemctl, loginctl et herdr.
# Ne lance pas le démon, ne joue aucun son, ne touche à rien de réel.
set -uo pipefail
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok=0; ko=0
check() { if eval "$2" >/dev/null 2>&1; then echo "ok  $1"; ok=$((ok+1)); else echo "KO  $1"; ko=$((ko+1)); fi; }
export HOME="$T/home"; unset XDG_CONFIG_HOME CLAUDE_PLUGIN_ROOT
F="$T/faux"; mkdir -p "$HOME" "$F"
# faux outils : systemctl note ses appels et répond « running »/« active » ; herdr note les siens
cat > "$F/systemctl" <<'SH'
#!/usr/bin/env bash
echo "$*" >> "$HOME/systemctl.log"
case "$*" in *is-system-running*) echo running ;; *is-active*) echo active ;; *is-enabled*) echo enabled ;; esac
exit 0
SH
printf '#!/usr/bin/env bash\necho "$*" >> "$HOME/herdr.log"\n' > "$F/herdr"
printf '#!/usr/bin/env bash\nexit 0\n' > "$F/paplay"
chmod +x "$F"/*
export PATH="$F:$PATH"
S="$HOME/.config/herdr/sounds"; C="$HOME/.config/herdr/config.toml"
I="$HERE/install.sh"

# ── un VPS : rien n'est posé, code 0
check "sans session graphique : code 0, message"        "HERDR_SONS_POSTE=0 bash '$I' > '$T/sortie' && grep -q 'rien n.est installé' '$T/sortie'"
check "sans session graphique : rien de posé"           "[ ! -e '$HOME/.config' ] && [ ! -e '$HOME/.local' ] && [ ! -e '$HOME/systemctl.log' ]"

# ── un poste de travail
export HERDR_SONS_POSTE=1
printf 'onboarding = false\n\n[ui]\nstatus_indicators = "symbols"\n' > "$T/config.avant"
mkdir -p "$HOME/.config/herdr"; cp "$T/config.avant" "$C"
check "installation : code 0"                           "bash '$I'"
check "bibliothèques posées (noel et blues)"            "[ \"\$(ls '$S/bibliotheque-noel' | wc -l)\" = \"\$(ls '$HERE/sons/noel' | wc -l)\" ] && [ -f '$S/bibliotheque-blues/01-mi-7-diese9.mp3' ]"
check "bibliothèque active par défaut : noel"           "[ \"\$(readlink '$S/bibliotheque')\" = bibliotheque-noel ]"
check "démon et unité posés"                            "[ -x '$HOME/.local/bin/herdr-son-aleatoire' ] && grep -q 'ExecStart=%h/.local/bin/herdr-son-aleatoire' '$HOME/.config/systemd/user/herdr-son-aleatoire.service'"
check "unité activée et relancée"                       "grep -q 'enable herdr-son-aleatoire.service' '$HOME/systemctl.log' && grep -q 'restart herdr-son-aleatoire.service' '$HOME/systemctl.log'"
check "config.toml : section [ui.sound] ajoutée, le reste intact" "grep -q '^path = \"sounds/notification.mp3\"' '$C' && head -n 4 '$C' | cmp -s - '$T/config.avant'"
bash "$I" >/dev/null 2>&1
check "relance : une seule section [ui.sound]"          "[ \"\$(grep -c '^\[ui\.sound\]' '$C')\" = 1 ]"
check "--check : tout bon"                              "bash '$I' --check"
bash "$I" --bibliotheque blues >/dev/null 2>&1
check "--bibliotheque blues : le lien change"           "[ \"\$(readlink '$S/bibliotheque')\" = bibliotheque-blues ]"
check "bibliothèque inconnue : refus, lien inchangé"    "! bash '$I' --bibliotheque absente && [ \"\$(readlink '$S/bibliotheque')\" = bibliotheque-blues ]"
check "nom de bibliothèque avec un / : refus"           "! bash '$I' --bibliotheque ../x"
mkdir -p "$S/bibliotheque-perso"; cp "$HERE/sons/blues/02-la-9.mp3" "$S/bibliotheque-perso/mon-son.mp3"
cp "$HERE/sons/blues/02-la-9.mp3" "$S/bibliotheque-noel/ajout-a-la-main.mp3"
check "bibliothèque à soi : acceptée"                   "bash '$I' --bibliotheque perso && [ \"\$(readlink '$S/bibliotheque')\" = bibliotheque-perso ]"

# ── le démon choisit dans la bibliothèque active, jamais deux fois de suite le même son
check "démon : --version = plugin.json"                 "[ \"\$('$HERE/herdr-son-aleatoire' --version)\" = \"herdr-son-aleatoire \$(sed -n 's/^ *\"version\": *\"\\([^\"]*\\)\".*/\\1/p' '$HERE/.claude-plugin/plugin.json')\" ]"
bash "$I" --bibliotheque noel >/dev/null 2>&1
check "démon : choisir() évite le son précédent"        "python3 - '$HERE/herdr-son-aleatoire' <<'PY'
import importlib.machinery, importlib.util, sys
loader = importlib.machinery.SourceFileLoader('d', sys.argv[1])
d = importlib.util.module_from_spec(importlib.util.spec_from_loader('d', loader)); loader.exec_module(d)
prec = None
for _ in range(60):
    s = d.choisir(prec)
    assert s and s != prec and s.endswith('.mp3'), (s, prec)
    prec = s
PY"

# ── une section [ui.sound] déjà là et réglée autrement : on n'y touche pas
printf '[ui.sound]\nenabled = false\n' > "$C"
bash "$I" > "$T/sortie" 2>&1
check "config déjà réglée autrement : avertissement, fichier intact" "grep -q 'déjà une section' '$T/sortie' && [ \"\$(cat '$C')\" = \"\$(printf '[ui.sound]\nenabled = false')\" ]"
cp "$T/config.avant" "$C"; bash "$I" >/dev/null 2>&1

# ── désinstallation : ce qui a été posé part, ce qui a été ajouté à la main reste
check "désinstallation : code 0"                        "bash '$I' --uninstall"
check "démon, unité, lien, section [ui.sound] retirés"  "[ ! -e '$HOME/.local/bin/herdr-son-aleatoire' ] && [ ! -e '$HOME/.config/systemd/user/herdr-son-aleatoire.service' ] && [ ! -e '$S/bibliotheque' ] && ! grep -q 'ui.sound' '$C'"
check "config.toml revenu à l'état d'avant"             "sed -e :a -e '/^\\n*\$/{\$d;N;ba' -e '}' '$C' | cmp -s - '$T/config.avant'"
check "sons ajoutés à la main gardés, sons du plugin retirés" "[ -f '$S/bibliotheque-noel/ajout-a-la-main.mp3' ] && [ -f '$S/bibliotheque-perso/mon-son.mp3' ] && [ ! -e '$S/bibliotheque-noel/01-vive-le-vent.mp3' ] && [ ! -e '$S/bibliotheque-blues' ]"

echo "$ok ok, $ko KO"; [ "$ko" -eq 0 ]
