#!/usr/bin/env bash
# Autotest de herdr-ouvrir dans un HOME jetable, avec de faux xdg-open, notify-send, subl, ssh, scp, herdr.
# N'ouvre rien, ne contacte aucune machine.
set -uo pipefail
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok=0; ko=0
check() { if eval "$2" >/dev/null 2>&1; then echo "ok  $1"; ok=$((ok+1)); else echo "KO  $1"; ko=$((ko+1)); fi; }
export HOME="$T/home"; unset CLAUDE_PLUGIN_ROOT HERDR_ENV HERDR_ACTIVE_PANE_ID HERDR_ACTIVE_PANE_CWD
F="$T/faux"; mkdir -p "$HOME" "$F"
L="$HOME/appels.log"
for k in xdg-open notify-send subl; do
  printf '#!/usr/bin/env bash\nprintf "%%s" "%s" >> "$HOME/appels.log"; printf " [%%s]" "$@" >> "$HOME/appels.log"; echo >> "$HOME/appels.log"\n' "$k" > "$F/$k"
done
cat > "$F/xdg-mime" <<'SH'
#!/usr/bin/env bash
case "$2" in filetype) cat "$HOME/mime-type" 2>/dev/null || echo text/plain ;; default) cat "$HOME/mime-defaut" 2>/dev/null ;; esac
SH
chmod +x "$F"/*
export PATH="$F:$PATH"
export HERDR_OUVRIR_VRAI_XDG="$F/xdg-open" HERDR_OUVRIR_HOSTNAME=poste HERDR_OUVRIR_POSTE=1
R="$HERE/bin/herdr-ouvrir"
# l'ouverture part en arrière-plan : attendre qu'une ligne du journal des faux corresponde
vu() { local i; for i in $(seq 1 30); do grep -qF -- "$1" "$L" 2>/dev/null && return 0; sleep 0.1; done; return 1; }
pas_vu() { sleep 0.4; ! grep -qF -- "$1" "$L" 2>/dev/null; }
raz() { : > "$L"; }
ana() { "$R" --analyser "$1"; }
TAB=$'\t'

# ── tâche 1 : analyse
check "analyse : file://machine/chemin"        '[ "$(ana file://srv9/var/opt/p/a.txt)" = "srv9${TAB}/var/opt/p/a.txt${TAB}" ]'
check "analyse : file:/// sans machine"        '[ "$(ana file:///srv/u/a.md)" = "${TAB}/srv/u/a.md${TAB}" ]'
check "analyse : suffixe :ligne:col"           '[ "$(ana file://srv9/var/a.php:42:7)" = "srv9${TAB}/var/a.php${TAB}42" ]'
check "analyse : %xx et espaces de fin"        '[ "$(ana "file://srv9/var/a%20b/%C3%A9.md   ")" = "srv9${TAB}/var/a b/é.md${TAB}" ]'
check "analyse : chemin absolu nu"             '[ "$(ana /srv/u/a.md)" = "${TAB}/srv/u/a.md${TAB}" ]'
check "analyse : URL web, code 3"              'ana https://exemple.fr/x; [ $? -eq 3 ]'
check "analyse : obsidian://, code 3"          'ana "obsidian://open?path=x"; [ $? -eq 3 ]'

# ── tâche 1 : ouverture locale
D="$HOME/travail"; V="$HOME/Coffre"; mkdir -p "$D" "$V" "$HOME/.config/obsidian"
printf '{"vaults":{"abc":{"path":"%s","ts":1}}}' "$V" > "$HOME/.config/obsidian/obsidian.json"
echo x > "$D/a.txt"; echo x > "$D/a b.md"; echo x > "$D/n.md"; echo x > "$V/dedans.md"; echo x > "$D/a.php"; echo x > "$D/x.desktop"
raz; check "local : file:/// ouvre par xdg-open"      '"$R" "file://$D/a.txt" && vu "xdg-open [$D/a.txt]"'
raz; check "local : machine = nom du poste (casse)"   '"$R" "file://POSTE$D/a.txt" && vu "xdg-open [$D/a.txt]"'
raz; check "local : .md hors coffre copié dans _herdr" '"$R" "file://$D/n.md" && [ -f "$V/_herdr/local$D/n.md" ] && vu "xdg-open [obsidian://open?path="'
check "local : l adresse obsidian vise la copie"       'grep -qF "_herdr/local" "$L"'
raz; check "local : .md du coffre ouvert sans copie"   '"$R" "$V/dedans.md" && vu "obsidian://open?path=" && [ ! -e "$V/_herdr/local$V/dedans.md" ]'
raz; check "local : .md avec espace"                   '"$R" "file://$D/a%20b.md" && [ -f "$V/_herdr/local$D/a b.md" ]'
echo sublime_text.desktop > "$HOME/mime-defaut"
raz; check "local : :ligne passé à Sublime"            '"$R" "$D/a.php:42" && vu "subl [$D/a.php:42]"'
echo autre.desktop > "$HOME/mime-defaut"
raz; check "local : :ligne ignoré hors Sublime"        '"$R" "$D/a.php:42" && vu "xdg-open [$D/a.php]"'
raz; check "local : .desktop refusé, code 1"           '"$R" "$D/x.desktop"; [ $? -eq 1 ] && vu "notify-send" && pas_vu "xdg-open"'
raz; check "local : absent avec --essayer, code 3"     '"$R" --essayer "$D/absent.txt"; [ $? -eq 3 ] && pas_vu "xdg-open"'
raz; check "local : absent sans --essayer, code 1"     '"$R" "$D/absent.txt"; [ $? -eq 1 ] && vu "notify-send"'
for p in "($D/a.txt)" "$D/a.txt." "$D/a.txt,"; do
  raz; check "local : ponctuation collée [$p]"         '"$R" "$p" && vu "xdg-open [$D/a.txt]"'
done
echo x > "$D/b.txt."
raz; check "local : point final gardé si le fichier existe ainsi" '"$R" "$D/b.txt." && vu "xdg-open [$D/b.txt.]"'
check "journal du relais tenu"                         '[ -s "$HOME/.cache/herdr-ouvrir/relais.log" ]'

# ── tâche 2 : fichiers d'une autre machine
# Le faux ssh exécute la commande ici même : le « disque distant » est un dossier de $T, et le faux
# hostname rend le nom que l'hôte se donne. L'hôte « mort » ne répond pas.
cat > "$F/ssh" <<'SH'
#!/usr/bin/env bash
while [ "${1:-}" = -o ]; do shift 2; done
h=$1; shift
echo "$h $*" >> "$HOME/ssh.log"
[ "$h" = mort ] && { sleep 30; exit 255; }
[ -f "$HOME/noms/$h" ] || exit 255
# /seulement-distant/ n'existe sur aucun disque local : chaque hôte en a sa propre version
cmd=$*; cmd=${cmd//\/seulement-distant\//$HOME/d-$h/}
FAUX_NOM=$(cat "$HOME/noms/$h") exec bash -c "$cmd"
SH
printf '#!/usr/bin/env bash\necho "${FAUX_NOM:-poste}"\n' > "$F/hostname"
chmod +x "$F/ssh" "$F/hostname"
mkdir -p "$HOME/.ssh" "$HOME/noms" "$HOME/.config/remia-tooling/scpsend"
cat > "$HOME/.ssh/config" <<'CFG'
Host alpha
  HostName 10.0.0.1
Host beta beta-alias
  HostName 10.0.0.2
host mort
Host github.com
Host *.interne
CFG
echo srv-alpha > "$HOME/noms/alpha"; echo srv-beta > "$HOME/noms/beta"
SL="$HOME/ssh.log"; M="$HOME/.cache/herdr-ouvrir/machines"
X="$T/disque"; mkdir -p "$X/var/docs" "$X/var/deux"
echo distant > "$X/var/a.txt"; echo x > "$X/var/docs/rapport-2026.md"; echo x > "$X/var/deux/rapport-a.md"; echo x > "$X/var/deux/rapport-b.md"
truncate -s 60M "$X/var/gros.bin"; echo x > "$X/var/note.md"
check "hôtes : règle de scpsend"                 '[ "$("$R" --hotes | tr "\n" " ")" = "alpha beta mort " ]'
echo beta > "$HOME/.config/remia-tooling/scpsend/exclure"
check "hôtes : liste exclure respectée"          '[ "$("$R" --hotes | tr "\n" " ")" = "alpha mort " ]'
rm "$HOME/.config/remia-tooling/scpsend/exclure"
raz; debut=$(date +%s)
check "distant : nom appris, fichier copié et ouvert" '"$R" "file://srv-beta$X/var/a.txt" && vu "xdg-open [$HOME/.cache/herdr-ouvrir/beta$X/var/a.txt]"'
check "distant : pas bloqué par l hôte mort (< 8 s)"  '[ $(( $(date +%s) - debut )) -lt 8 ]'
check "distant : correspondance gardée"          'grep -qx "srv-beta${TAB}beta" "$M"'
check "distant : copie non exécutable (600)"     '[ "$(stat -c %a "$HOME/.cache/herdr-ouvrir/beta$X/var/a.txt")" = 600 ]'
check "distant : contenu de la copie"            '[ "$(cat "$HOME/.cache/herdr-ouvrir/beta$X/var/a.txt")" = distant ]'
n=$(grep -c ' hostname' "$SL")
raz; check "distant : second appel sans réapprendre" '"$R" "file://srv-beta$X/var/a.txt" && [ "$(grep -c " hostname" "$SL")" = "$n" ]'
raz; check "distant : nom en majuscules avec domaine" '"$R" "file://Srv-Beta.example.net$X/var/a.txt" && vu "xdg-open ["'
raz; check "distant : nom inconnu, code 1, rien copié" '"$R" "file://inconnu$X/var/a.txt"; [ $? -eq 1 ] && vu notify-send && [ ! -e "$HOME/.cache/herdr-ouvrir/inconnu" ]'
raz; check "distant : plus de 50 Mo refusé"       '"$R" "file://srv-beta$X/var/gros.bin"; [ $? -eq 1 ] && [ ! -e "$HOME/.cache/herdr-ouvrir/beta$X/var/gros.bin" ]'
raz; check "distant : adresse coupée, un seul candidat" '"$R" "file://srv-beta$X/var/docs/rapp" && [ -f "$HOME/.cache/herdr-ouvrir/beta$X/var/docs/rapport-2026.md" ] && vu "obsidian://open"'
raz; check "distant : adresse coupée, deux candidats, rien" '"$R" "file://srv-beta$X/var/deux/rapp"; [ $? -eq 1 ] && pas_vu "xdg-open" && [ ! -e "$HOME/.cache/herdr-ouvrir/beta$X/var/deux" ]'
raz; check "distant : ponctuation collée"         '"$R" "file://srv-beta$X/var/a.txt." && vu "xdg-open [$HOME/.cache/herdr-ouvrir/beta$X/var/a.txt]"'
raz; check "distant : .md déposé dans le coffre"  '"$R" "file://srv-beta$X/var/note.md" && [ -f "$V/_herdr/beta$X/var/note.md" ] && vu "obsidian://open?path="'
mkdir -p "$HOME/.cache/herdr-ouvrir/beta/vieux"; touch -d "10 days ago" "$HOME/.cache/herdr-ouvrir/beta/vieux/f.txt"
raz; check "distant : copies de plus de 7 jours purgées" '"$R" "file://srv-beta$X/var/a.txt" && [ ! -e "$HOME/.cache/herdr-ouvrir/beta/vieux/f.txt" ] && [ -s "$M" ]'
raz; check "distant : absent, code 1 même avec --essayer" '"$R" --essayer "file://srv-beta$X/var/absent.txt"; [ $? -eq 1 ]'

# ── tâche 3 : shim xdg-open
S="$HERE/bin/herdr-ouvrir-xdg"
cat > "$F/herdr" <<'SH'
#!/usr/bin/env bash
echo "herdr $*" >> "$HOME/herdr.log"
case "$*" in
  "api snapshot") [ -f "$HOME/pane-cwd" ] || exit 1
     printf '{"result":{"snapshot":{"panes":[{"focused":false,"cwd":"/nulle/part"},{"focused":true,"cwd":"%s"}]}}}\n' "$(cat "$HOME/pane-cwd")" ;;
  "server reload-config") if [ -f "$HOME/reload-ko" ] && grep -q "herdr-ouvrir debut" "$HERDR_OUVRIR_HERDR_CONFIG" 2>/dev/null; then echo '{"result":{"diagnostics":["config parse error"],"status":"applied"}}'; else echo '{"result":{"diagnostics":[],"status":"applied"}}'; fi ;;
esac
SH
chmod +x "$F/herdr"
RL="$HOME/.cache/herdr-ouvrir/relais.log"
raz; check "shim : URL web passée au vrai xdg-open"   '"$S" "https://exemple.fr/a?b=1" && vu "xdg-open [https://exemple.fr/a?b=1]" && ! grep -qF "exemple.fr" "$RL"'
raz; check "shim : plusieurs arguments passés tels quels" '"$S" --version autre && vu "xdg-open [--version] [autre]"'
raz; check "shim : adresse file:// ouverte par le relais" '"$S" "file://$D/a.txt" && vu "xdg-open [$D/a.txt]" && [ "$(grep -c xdg-open "$L")" = 1 ]'
raz; check "shim : refus du relais, le vrai n est pas appelé" '"$S" "file://inconnu/x/y.txt"; [ $? -eq 1 ] && pas_vu "xdg-open"'
raz; check "shim : fichier absent, le vrai reçoit l argument d origine" '"$S" "/nulle/part/z.txt   " && vu "xdg-open [/nulle/part/z.txt   ]"'
mkdir -p "$D/docs"; echo x > "$D/docs/r.txt"; echo "$D" > "$HOME/pane-cwd"
raz; check "shim : chemin relatif résolu contre le pane actif" '"$S" "docs/r.txt" && vu "xdg-open [$D/docs/r.txt]"'
raz; check "shim : chemin relatif avec ../"            '"$S" "../travail/docs/r.txt:3" && vu "xdg-open [$D/docs/r.txt]"'
raz; check "shim : relatif introuvable, passé au vrai" '"$S" "docs/absent.txt" && vu "xdg-open [docs/absent.txt]"'
rm "$HOME/pane-cwd"
raz; check "shim : sans herdr local, relatif passé au vrai" '"$S" "docs/r.txt" && vu "xdg-open [docs/r.txt]"'

# ── tâche 4 : consigne de début de session
CS="$HERE/hooks/consigne.sh"
check "consigne : rien hors de herdr"            '[ -f "$CS" ] && [ -z "$(env -u HERDR_ENV bash "$CS")" ]'
check "consigne : adresse au nom de la machine"  'HERDR_ENV=1 HERDR_OUVRIR_HOSTNAME=srv1 bash "$CS" | grep -qF "file://srv1/chemin/absolu"'
check "consigne : les trois règles"              'c=$(HERDR_ENV=1 HERDR_OUVRIR_HOSTNAME=srv1 bash "$CS"); grep -q "chemin absolu" <<<"$c" && grep -q "seule sur sa ligne" <<<"$c" && grep -q "ponctuation" <<<"$c"'
check "consigne : nom lu par hostname à défaut"  'HERDR_ENV=1 FAUX_NOM=srv9 env -u HERDR_OUVRIR_HOSTNAME bash "$CS" | grep -qF "file://srv9/"'
check "hooks.json valide, setup puis consigne"   'python3 -c "import json,sys; h=json.load(open(sys.argv[1]))[\"hooks\"][\"SessionStart\"][0][\"hooks\"]; assert \"setup.sh\" in h[0][\"command\"] and \"consigne.sh\" in h[1][\"command\"]" "$HERE/hooks/hooks.json"'
check "plugin-setup.sh identique à lib/"         'cmp -s "$HERE/hooks/plugin-setup.sh" "$HERE/../lib/plugin-setup.sh"'

# ── tâche 5 : extraction des fichiers cités
LI="$HERE/bin/herdr-ouvrir-liste"
E="$T/proj"; mkdir -p "$E/docs" "$E/src" "$T/abs"
echo x > "$E/docs/a.md"; echo x > "$E/src/b.php"; echo x > "$HOME/c.txt"; echo x > "$T/abs/d.png"; echo x > "$T/abs/e.md"; echo x > "$E/LISEZ.md"
cat > "$T/texte" <<TXT
J ai écrit docs/a.md et modifié ./src/b.php:42 pour toi.
Voir aussi ~/c.txt, puis $T/abs/d.png.
file://poste$T/abs/e.md
Rien dans inexistant/x.md ni sur https://x.fr/docs/a.md
● Update(LISEZ.md)
Relis (docs/a.md).
Ailleurs : file://srv-beta/var/z.md
TXT
ex() { "$LI" --extraire "$E" < "$T/texte"; }
check "extraction : ordre, du plus récent au plus ancien" '[ "$(ex | tr "\n" " ")" = "file://srv-beta/var/z.md $E/docs/a.md $E/LISEZ.md $T/abs/e.md $T/abs/d.png $HOME/c.txt $E/src/b.php:42 " ]'
check "extraction : ni inexistant ni URL web"       '! ex | grep -q -e inexistant -e x.fr'
check "extraction : texte vide, rien, code 0"       '[ -z "$("$LI" --extraire "$E" < /dev/null)" ]'

# ── tâche 5 : mise en place
I="$HERE/install.sh"; B="$HOME/.local/bin"
CF="$HOME/.config/herdr/config.toml"; mkdir -p "$(dirname "$CF")"
export HERDR_OUVRIR_HERDR_CONFIG="$CF"
printf '[ui]\nsidebar_width = 26\n' > "$CF"; cp "$CF" "$T/conf-origine"
rm -rf "$B"
export HERDR_OUVRIR_POSTE=0
check "serveur : install.sh code 0"                 'bash "$I"'
check "serveur : relais et liste posés"             'cmp -s "$HERE/bin/herdr-ouvrir" "$B/herdr-ouvrir" && cmp -s "$LI" "$B/herdr-ouvrir-liste"'
check "serveur : pas de shim xdg-open"              '[ ! -e "$B/xdg-open" ]'
check "serveur : bloc du raccourci prefix+f"        'grep -q "^# herdr-ouvrir debut" "$CF" && grep -q "^key = \"prefix+f\"" "$CF" && grep -q "^type = \"popup\"" "$CF" && grep -qF "command = \"$B/herdr-ouvrir-liste\"" "$CF"'
check "serveur : config d origine conservée en tête" '[ "$(head -n 2 "$CF")" = "$(cat "$T/conf-origine")" ]'
check "serveur : config rechargée"                  'grep -q "server reload-config" "$HOME/herdr.log"'
: > "$HOME/herdr.log"
check "second lancement : un seul bloc, pas de rechargement" 'bash "$I" && [ "$(grep -c "^# herdr-ouvrir debut" "$CF")" = 1 ] && ! grep -q reload-config "$HOME/herdr.log"'
export HERDR_OUVRIR_POSTE=1
check "poste : shim xdg-open posé"                  'bash "$I" && cmp -s "$HERE/bin/herdr-ouvrir-xdg" "$B/xdg-open"'
check "--check : tout bon, code 0"                  'PATH="$B:$PATH" bash "$I" --check > "$T/check" && ! grep -q "^\[!!\]" "$T/check" && grep -q "^\[ok\]" "$T/check"'
printf '#!/bin/sh\n# ancien shim\nexec mdterm-open "$@"\n' > "$B/xdg-open"
check "poste : shim de ctrlmajMDTerm remplacé"      'bash "$I" && cmp -s "$HERE/bin/herdr-ouvrir-xdg" "$B/xdg-open"'
printf '#!/bin/sh\n# le mien\n' > "$B/xdg-open"; cp "$B/xdg-open" "$T/etranger"
check "poste : xdg-open étranger non écrasé, signalé" '! bash "$I" > "$T/sortie" 2>&1; cmp -s "$T/etranger" "$B/xdg-open" && grep -q "xdg-open" "$T/sortie"'
check "--check : signale le shim étranger"          '! bash "$I" --check > "$T/check"; grep -q "^\[!!\].*xdg-open" "$T/check"'
rm "$B/xdg-open"
check "--check ne modifie rien"                     '! bash "$I" --check >/dev/null; [ ! -e "$B/xdg-open" ]'
bash "$I" >/dev/null 2>&1
check "--uninstall : bloc, binaires et shim retirés" 'bash "$I" --uninstall && [ "$(cat "$CF")" = "$(cat "$T/conf-origine")" ] && [ ! -e "$B/herdr-ouvrir" ] && [ ! -e "$B/herdr-ouvrir-liste" ] && [ ! -e "$B/xdg-open" ]'
printf '[ui]\nsidebar_width = 26\n\n[[keys.command]]\nkey = "prefix+f"\ntype = "popup"\ncommand = "lazygit"\n' > "$CF"; cp "$CF" "$T/conf-prise"
check "touche déjà prise : bloc non ajouté, dit, code 0" 'bash "$I" > "$T/sortie" 2>&1 && cmp -s "$CF" "$T/conf-prise" && grep -q "prefix+f" "$T/sortie"'
cp "$T/conf-origine" "$CF"; touch "$HOME/reload-ko"
check "rechargement en erreur : config remise à l identique" '! bash "$I" >/dev/null 2>&1; cmp -s "$CF" "$T/conf-origine"'
rm "$HOME/reload-ko"; rm -f "$CF"
check "sans config herdr : fichier créé avec le bloc" 'bash "$I" && grep -q "^key = \"prefix+f\"" "$CF"'

# ── revue finale : corrections
export HERDR_OUVRIR_POSTE=1
echo intact > "$HOME/precieux.txt"; mkdir -p "$X/var/piege"; echo pirate > "$X/var/piege/x.txt"
raz; check "revue 1 : .. dans une adresse distante refusé" '"$R" "file://srv-beta$X/var/piege/../piege/x.txt"; [ $? -eq 1 ] && pas_vu "xdg-open"'
prof=$(printf '../%.0s' 1 2 3 4 5 6 7 8 9 10 11 12)
raz; check "revue 1 : rien n est écrasé hors du cache"    '"$R" "file://srv-beta/${prof}$HOME/precieux.txt"; [ "$(cat "$HOME/precieux.txt")" = intact ]'
raz; check "revue 1 : .. encodé refusé aussi"             '"$R" "file://srv-beta$X/var/piege/%2E%2E/piege/x.txt"; [ $? -eq 1 ]'
cp "$M" "$T/machines.sauve"
printf 'web.client-a.fr\talpha\n' > "$M"
raz; check "revue 2 : même nom court, domaines différents, pas confondus" '"$R" "file://web.client-b.fr$X/var/a.txt"; [ $? -eq 1 ] && pas_vu "xdg-open"'
printf 'debian\talpha\ndebian\tbeta\n' > "$M"
raz; check "revue 2 : deux hôtes pour un nom, refus"      '"$R" "file://debian$X/var/a.txt"; [ $? -eq 1 ] && pas_vu "xdg-open" && grep -q "ambigu" "$RL"'
cp "$T/machines.sauve" "$M"
mkdir -p "$T/pa" "$T/pb"; echo a > "$T/pa/LISEZ.txt"; echo b > "$T/pb/LISEZ.txt"; echo "$T/pb" > "$HOME/pane-cwd"
raz; check "revue 4 : relatif pris d abord dans le dossier courant" '(cd "$T/pa" && "$S" LISEZ.txt) && vu "xdg-open [$T/pa/LISEZ.txt]"'
rm "$HOME/pane-cwd"
echo x > "$D/notes"; echo application/x-desktop > "$HOME/mime-type"
raz; check "revue 5 : lanceur sans extension refusé d après son type" '"$R" "$D/notes"; [ $? -eq 1 ] && pas_vu "xdg-open"'
rm "$HOME/mime-type"; echo sublime_text.desktop > "$HOME/mime-defaut"
for p in "$D/a.php:12." "($D/a.php:12)"; do
  raz; check "revue 6 : ponctuation après :ligne [$p]"    '"$R" "$p" && vu "subl [$D/a.php:12]"'
done
echo autre.desktop > "$HOME/mime-defaut"
printf '[ui]\nsidebar_width = 26\n\n# herdr-ouvrir debut (ancien)\n[[keys.command]]\nkey = "prefix+f"\n# herdr-ouvrir fin \n\n[apres]\nx = 1\n' > "$CF"; cp "$CF" "$T/conf-abimee"
check "revue 3 : bloc sans fin exacte, retrait sans perte" 'bash "$I" --uninstall >/dev/null 2>&1; grep -q "^\[apres\]" "$CF" && grep -q "^x = 1" "$CF"'
cp "$T/conf-origine" "$CF"; bash "$I" >/dev/null 2>&1
check "revue 3 : le retrait garde une copie de la config" 'cp "$CF" "$T/avant-retrait" && bash "$I" --uninstall >/dev/null && cmp -s "$T/avant-retrait" "$CF.avant-retrait-herdr-ouvrir"'
cat > "$F/herdr" <<'SH'
#!/usr/bin/env bash
case "$*" in "server reload-config") echo '{"result":{"diagnostics":["avertissement ancien sans rapport"],"status":"applied"}}' ;; esac
SH
cp "$T/conf-origine" "$CF"
check "revue 7 : diagnostic déjà présent, raccourci posé quand même" 'bash "$I" && grep -q "^key = \"prefix+f\"" "$CF"'

# ── chemin sans nom de machine, introuvable sur le poste : cherché sur les hôtes
mkdir -p "$HOME/d-alpha" "$HOME/d-beta"; echo de-beta > "$HOME/d-beta/x.txt"; echo x > "$HOME/d-alpha/commun.txt"; echo x > "$HOME/d-beta/commun.txt"
raz; debut=$(date +%s)
check "sans machine : file:/// trouvé sur un seul hôte, ouvert" '"$R" "file:///seulement-distant/x.txt" && vu "xdg-open [$HOME/.cache/herdr-ouvrir/beta$HOME/d-beta/x.txt]" && grep -q "trouvé sur beta" "$RL"'
check "sans machine : pas bloqué par l hôte mort (< 9 s)" '[ $(( $(date +%s) - debut )) -lt 9 ]'
raz; check "sans machine : chemin nu, même recherche"  '"$R" --essayer "/seulement-distant/x.txt" && vu "xdg-open ["'
raz; check "sans machine : présent sur deux hôtes, refus" '"$R" "/seulement-distant/commun.txt"; [ $? -eq 1 ] && pas_vu "xdg-open" && grep -q "plusieurs" "$RL"'
raz; check "sans machine : nulle part, --essayer rend 3" '"$R" --essayer "/seulement-distant/absent.txt"; [ $? -eq 3 ] && pas_vu "xdg-open"'
raz; check "sans machine : début de chemin non complété"  '"$R" --essayer "/seulement-distant/x.t"; [ $? -eq 3 ]'
n=$(wc -l < "$SL")
raz; check "sans machine : chemin relatif, aucun hôte contacté" '"$R" --essayer "docs/nulle-part.txt"; [ $? -eq 3 ] && [ "$(wc -l < "$SL")" = "$n" ]'
raz; check "sans machine : présent sur le poste, aucun hôte contacté" '"$R" "$D/a.txt" && [ "$(wc -l < "$SL")" = "$n" ]'
raz; check "sans machine : .. jamais envoyé aux hôtes" '"$R" --essayer "/seulement-distant/../seulement-distant/x.txt"; [ $? -ne 0 ] && [ "$(wc -l < "$SL")" = "$n" ]'
check "consigne : interdit la forme sans nom"      'HERDR_ENV=1 HERDR_OUVRIR_HOSTNAME=srv1 bash "$CS" | grep -qF "file:///"'

[ -n "${DEBUG:-}" ] && { cat "$HOME/.cache/herdr-ouvrir/relais.log" | tail -30; }
echo; echo "$ok ok, $ko KO"; [ "$ko" -eq 0 ]
