#!/usr/bin/env bash
# Autotest de scpsend dans un HOME jetable, avec de faux systemctl et kbuildsycoca.
# N'envoie rien, ne touche à rien de réel.
set -uo pipefail
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok=0; ko=0
check() { if eval "$2" >/dev/null 2>&1; then echo "ok  $1"; ok=$((ok+1)); else echo "KO  $1"; ko=$((ko+1)); fi; }
export HOME="$T/home"; unset CLAUDE_PLUGIN_ROOT SCPSEND_SSH_CONFIG SCPSEND_BIN
F="$T/faux"; mkdir -p "$HOME" "$F"
cat > "$F/systemctl" <<'SH'
#!/usr/bin/env bash
echo "$*" >> "$HOME/systemctl.log"
case "$*" in *is-system-running*) echo running ;; *is-active*) echo active ;; esac
exit 0
SH
for k in kbuildsycoca5 kbuildsycoca6 update-desktop-database; do printf '#!/usr/bin/env bash\nexit 0\n' > "$F/$k"; done
chmod +x "$F"/*
export PATH="$F:$PATH"
I="$HERE/install.sh"
K="$HOME/.local/share/kio/servicemenus/scpsend.desktop"
C="$HOME/.config/caja/scripts/Envoyer SCP"
A="$HOME/.local/share/applications"
N="$HOME/.local/share/nemo/actions"
TR="$HOME/.config/nemo/actions-tree.json"
tiroir() { python3 -c 'import json,sys; t=json.load(open(sys.argv[1]))["toplevel"]; print(" ".join(n["uuid"]+":"+",".join(c.get("user-label","") for c in n.get("children",[])) for n in t))' "$TR"; }

# ── un VPS : rien n'est posé, code 0
check "sans session graphique : code 0, message"  "SCPSEND_POSTE=0 bash '$I' > '$T/sortie' && grep -q 'rien à poser' '$T/sortie'"
check "sans session graphique : rien de posé"     "[ ! -e '$HOME/.config' ] && [ ! -e '$HOME/.local' ] && [ ! -e '$HOME/systemctl.log' ]"

# ── un poste de travail
export SCPSEND_POSTE=1
mkdir -p "$HOME/.ssh" "$HOME/.local/share/kservices5/ServiceMenus"
touch "$HOME/.local/share/kservices5/ServiceMenus/scpsend.desktop"
cat > "$HOME/.ssh/config" <<'CFG'
Host alpha
  HostName 10.0.0.1
  IdentityFile ~/.ssh/cle_secrete
Host beta beta-alias
  HostName 10.0.0.2
host gamma.example.net
Host github.com
  HostName github.com
Host *.interne
  User x
Host *
  ServerAliveInterval 30
CFG
mkdir -p "$N" "$HOME/.config/nemo"; touch "$N/autre.nemo_action"
echo '{"toplevel": [{"type": "submenu", "uuid": "a-moi", "children": [{"type": "action", "uuid": "autre.nemo_action"}]}]}' > "$TR"
check "installation : code 0"                     "bash '$I'"
check "scripts posés et exécutables"              "for s in scpsend.sh scpsend-caja.sh scpsend-flameshot.sh scpsend-sync.sh scpsend-gui.py scpsend-nemo-tree.py; do [ -x '$HOME/.local/bin/'\$s ] || exit 1; done"
check "unité posée, activée"                      "grep -q 'PathChanged=%h/.ssh/config' '$HOME/.config/systemd/user/scpsend-sync.path' && grep -q 'enable --now scpsend-sync.path' '$HOME/systemctl.log'"
check "Dolphin : alpha, beta, gamma.example.net"  "[ \"\$(grep '^Name=' '$K' | cut -d= -f2 | tr '\n' ' ')\" = 'alpha beta gamma.example.net ' ]"
check "ni forge, ni joker, ni second alias"       "! grep -qE 'github|\\*|beta-alias' '$K'"
check "aucun secret recopié"                      "! grep -rqE 'HostName|IdentityFile|cle_secrete|10\\.0\\.0' '$K' '$C' '$A' '$N'"
check "Dolphin : Exec vers le bin posé"           "grep -q \"Exec=$HOME/.local/bin/scpsend-caja.sh alpha %F\" '$K'"
check "ancien servicemenu Plasma 5 retiré"        "[ ! -e '$HOME/.local/share/kservices5/ServiceMenus/scpsend.desktop' ]"
check "Caja : un script par hôte"                 "[ \"\$(ls '$C' | wc -l)\" = 3 ] && grep -q 'scpsend-caja.sh beta' '$C/beta'"
check "Nemo : une action par hôte"                "[ \"\$(ls '$N'/scpsend-*.nemo_action | wc -l)\" = 3 ] && grep -q \"Exec=$HOME/.local/bin/scpsend-caja.sh beta %F\" '$N/scpsend-beta.nemo_action'"
check "Nemo : un seul tiroir, rangements gardés"  "[ \"\$(tiroir)\" = 'a-moi: scpsend-submenu:alpha,beta,gamma.example.net' ]"
check "Nemo : action d'une autre origine gardée"  "[ -e '$N/autre.nemo_action' ]"
check "Flameshot : un lanceur par hôte"           "[ \"\$(ls '$A'/scpsend-*.desktop | wc -l)\" = 3 ]"

# ── le pont : chemins en arguments (Nemo) ou dans la variable Caja
printf '#!/usr/bin/env bash\nshift 2; printf "%%s\\n" "$@" > "$HOME/terminal.log"\n' > "$F/konsole"; chmod +x "$F/konsole"
export SCPSEND_GUI=0
check "pont : chemins Nemo en arguments"          "'$HOME/.local/bin/scpsend-caja.sh' beta '/tmp/un fichier' /tmp/b && [ \"\$(tr '\n' '|' < '$HOME/terminal.log')\" = '$HOME/.local/bin/scpsend.sh|beta|/tmp/un fichier|/tmp/b|' ]"
check "pont : chemins Caja par la variable"       "CAJA_SCRIPT_SELECTED_FILE_PATHS='/tmp/c' '$HOME/.local/bin/scpsend-caja.sh' beta && [ \"\$(tr '\n' '|' < '$HOME/terminal.log')\" = '$HOME/.local/bin/scpsend.sh|beta|/tmp/c|' ]"

# ── un hôte retiré de ~/.ssh/config, un autre exclu
sed -i '/^Host alpha/,/IdentityFile/d' "$HOME/.ssh/config"
mkdir -p "$HOME/.config/remia-tooling/scpsend"; printf '# commentaire\ngamma.example.net\n' > "$HOME/.config/remia-tooling/scpsend/exclure"
"$HOME/.local/bin/scpsend-sync.sh" >/dev/null
check "resynchro : hôte disparu retiré partout"   "! grep -q alpha '$K' && [ ! -e '$C/alpha' ] && [ ! -e '$A/scpsend-alpha.desktop' ] && [ ! -e '$N/scpsend-alpha.nemo_action' ]"
check "Nemo : tiroir resynchronisé"               "[ \"\$(tiroir)\" = 'a-moi: scpsend-submenu:beta' ]"
check "Nemo : arbre illisible laissé tel quel"    "cp '$TR' '$T/arbre' && echo '{pas du json' > '$TR' && '$HOME/.local/bin/scpsend-sync.sh' && [ \"\$(cat '$TR')\" = '{pas du json' ] && cp '$T/arbre' '$TR'"
check "fichier exclure respecté"                  "! grep -q gamma '$K' && grep -q '^Name=beta$' '$K'"
check "--check : tout en place"                   "bash '$I' --check"

# ── la fenêtre : commande scp, et le pont qui la préfère au terminal
check "fenêtre : scp -r en BatchMode"             "[ \"\$(python3 -B -c 'import importlib.util as u,sys; s=u.spec_from_file_location(\"g\",sys.argv[1]); m=u.module_from_spec(s); s.loader.exec_module(m); print(\" \".join(m.commande(\"beta\",[\"/tmp/a\",\"/tmp/b\"])), m.resume([\"/tmp/a/\"]), m.resume([\"x\",\"y\"]))' '$HERE/bin/scpsend-gui.py')\" = 'scp -r -o BatchMode=yes -- /tmp/a /tmp/b beta:/tmp/ a 2 elements' ]"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" > "$HOME/gui.log"\n' > "$HOME/.local/bin/scpsend-gui.py"; rm -f "$HOME/terminal.log"
check "pont : fenêtre plutôt que terminal"        "SCPSEND_GUI=1 '$HOME/.local/bin/scpsend-caja.sh' beta '/tmp/un fichier' && [ \"\$(tr '\n' '|' < '$HOME/gui.log')\" = 'beta|/tmp/un fichier|' ] && [ ! -e '$HOME/terminal.log' ]"

# ── retrait
check "--uninstall : code 0"                      "bash '$I' --uninstall"
check "--uninstall : plus rien de posé"           "[ ! -e '$K' ] && [ ! -e '$C' ] && ! ls '$A'/scpsend-*.desktop && ! ls '$N'/scpsend-*.nemo_action && [ ! -e '$HOME/.local/bin/scpsend.sh' ] && [ ! -e '$HOME/.config/systemd/user/scpsend-sync.path' ]"
check "--uninstall : tiroir Nemo retiré, le reste gardé" "[ \"\$(tiroir)\" = 'a-moi:' ]"
check "--uninstall : ~/.ssh/config intact"         "grep -q '^Host beta' '$HOME/.ssh/config'"

echo "$ok ok, $ko KO"; [ "$ko" -eq 0 ]
