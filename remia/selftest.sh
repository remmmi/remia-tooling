#!/usr/bin/env bash
# Autotest de remia dans un HOME jetable : fausse marketplace, faux installed_plugins.json,
# fausses installations à la main. Ne touche à rien de réel.
set -uo pipefail
HERE=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok=0; ko=0
check() { if eval "$2" >/dev/null 2>&1; then echo "ok  $1"; ok=$((ok+1)); else echo "KO  $1"; ko=$((ko+1)); fi; }
export HOME="$T/home"; unset CLAUDE_CONFIG_DIR
export REMIA_NO_MAJ=1  # jamais de `claude plugin update` réel depuis l'autotest
C="$HOME/.claude"; P="$C/plugins"; M="$P/marketplaces/remia-tooling"
export REMIA_MARKETPLACE_DIR="$M"
R="$HERE/bin/remia-tooling"

# fausse marketplace : remia, alpha, usec, simple, rename-herdr en chemins relatifs + un plugin d'un autre dépôt
mkdir -p "$M/.claude-plugin" "$HOME/.local/bin" "$C/skills"
plugins=""
for p in remia alpha usec simple rename-herdr markitdown; do
  mkdir -p "$M/$p/.claude-plugin"
  printf '{"name": "%s", "version": "1.0.0"}\n' "$p" > "$M/$p/.claude-plugin/plugin.json"
  plugins="$plugins{\"name\": \"$p\", \"source\": \"./$p\", \"description\": \"outil $p\"},"
done
echo "{\"name\": \"remia-tooling\", \"plugins\": [$plugins {\"name\": \"ext\", \"description\": \"ailleurs\", \"source\": {\"source\": \"git-subdir\", \"url\": \"https://exemple.invalid/x.git\", \"path\": \"p\"}}]}" > "$M/.claude-plugin/marketplace.json"
known() { echo "{\"remia-tooling\": {\"source\": {\"source\": \"git\", \"url\": \"x\"}, \"installLocation\": \"$M\", \"lastUpdated\": \"2026-01-01T00:00:00.000Z\"$1}}" > "$P/known_marketplaces.json"; }
installed() {  # installed nom=version …
  local body=""
  for kv in "$@"; do body="$body\"${kv%%=*}@remia-tooling\": [{\"scope\": \"user\", \"version\": \"${kv#*=}\"}],"; done
  echo "{\"version\": 2, \"plugins\": {${body%,}}}" > "$P/installed_plugins.json"
}
known ', "autoUpdate": true'; installed remia=1.0.0
echo '{"model": "x"}' > "$C/settings.json"
st() { "$R" status --json | python3 -c "import json,sys; d=json.load(sys.stdin); r={x['plugin']:x for x in d['plugins']}; sys.exit(not ($1))"; }
hk() { printf '{"hook_event_name":"%s","session_id":"%s","prompt":"%s"}' "$1" "${2:-s1}" "${3:-}" | "$R" hook; }

check "status : remia à jour, les autres non installés" "st \"r['remia']['state']=='à jour' and r['alpha']['state']=='non installé' and r['ext']['state']=='non installé' and r['ext']['repo']==''\""
check "status : commande d'installation avec les réglages par défaut, explicites" "st \"r['usec']['install']=='claude plugin install usec@remia-tooling --config lang=fr' and r['rename-herdr']['install'].endswith('--config target=tab') and r['simple']['install']=='claude plugin install simple@remia-tooling'\""
check "hook session : propose les plugins jamais proposés" "hk SessionStart | grep -q 'jamais proposés sur cette machine : alpha (outil alpha)' && hk SessionStart | grep -q 'ext (ailleurs)'"
for p in alpha usec simple rename-herdr markitdown ext; do "$R" decide "$p" non >/dev/null; done
check "refus mémorisés → silence"                 "[ -z \"\$(hk SessionStart)\" ]"
check "decide : plugin inconnu refusé, choix inconnu refusé" "! '$R' decide nimporte oui && ! '$R' decide alpha peut-etre"
"$R" decide alpha oubli >/dev/null
check "decide oubli : la proposition revient"     "hk SessionStart | grep -q 'alpha (outil alpha)'"
"$R" decide alpha oui >/dev/null; installed remia=1.0.0 alpha=1.0.0
check "installé et à jour → silence"              "[ -z \"\$(hk SessionStart)\" ] && st \"r['alpha']['state']=='à jour' and r['alpha']['decision']=='oui'\""
printf '{"name": "alpha", "version": "1.1.0"}\n' > "$M/alpha/.claude-plugin/plugin.json"
check "status : alpha en retard (version installée inchangée : hook muet)" "st \"r['alpha']['state']=='en retard' and r['alpha']['repo']=='1.1.0'\" && [ -z \"\$(hk SessionStart)\" ]"
installed remia=1.0.0 alpha=1.1.0
check "mise à jour faite depuis la session précédente → une ligne" "hk SessionStart > '$T/maj' ; grep -q 'alpha 1.0.0 → 1.1.0' '$T/maj' && grep -q 'UNE seule ligne' '$T/maj'"
check "mise à jour déjà annoncée → silence"       "[ -z \"\$(hk SessionStart)\" ]"
echo '{"model": "x", "enabledPlugins": {"alpha@remia-tooling": false}}' > "$C/settings.json"
check "status : plugin désactivé"                 "st \"r['alpha']['state']=='désactivé'\""
check "accepté puis désactivé → confirmation demandée" "hk SessionStart | grep -q 'désinstallés ou désactivés depuis : alpha (désactivé)'"
"$R" decide alpha non >/dev/null
check "désactivation confirmée (decide non) → silence" "[ -z \"\$(hk SessionStart)\" ]"
known ''
check "mise à jour automatique coupée → signalée" "hk SessionStart | grep -q 'mise à jour automatique de la marketplace remia-tooling est coupée'"
echo '{"extraKnownMarketplaces": {"remia-tooling": {"source": {"source": "git", "url": "x"}, "autoUpdate": true}}}' > "$C/settings.json"
check "mise à jour automatique déclarée dans settings.json → silence" "[ -z \"\$(hk SessionStart)\" ]"
known ', "autoUpdate": true'

# installations à la main : usec (hooks + bloc + script), simple (profil rempli + journal), rename-herdr (skill + unité both)
for p in usec simple rename-herdr markitdown; do "$R" decide "$p" oubli >/dev/null; done
cat > "$C/settings.json" <<'JSON'
{"model": "x", "hooks": {
  "SessionStart": [{"hooks": [{"type": "command", "command": "autre"}, {"type": "command", "command": "/h/.claude/hooks/rename-herdr-version-check"}]}],
  "UserPromptSubmit": [{"hooks": [{"type": "command", "command": "USEC_BIN='/h/usec' '/h/usec-watch' hook --lang en"}]}],
  "PostToolUse": [{"hooks": [{"type": "command", "command": "USEC_BIN='/h/usec' '/h/usec-watch' hook --lang en"}]}]}}
JSON
printf '# Mon CLAUDE.md\n\nRègle existante.\n\n<!-- usec:start — bloc -->\n## Quotas\nblabla\n<!-- usec:end -->\n\n<!-- markitdown:start — bloc -->\n## Documents\nblabla\n<!-- markitdown:end -->\n\nRègle de fin.\n' > "$C/CLAUDE.md"
touch "$HOME/.local/bin/usec" "$HOME/.local/bin/herdr-session-name-sync"
mkdir -p "$C/skills/simple" "$C/skills/rename-herdr" "$HOME/.config/systemd/user" "$C/skills/markitdown/.venv/bin" "$C/skills/markitdown/scripts"
echo x > "$C/skills/markitdown/SKILL.md"; echo x > "$C/skills/markitdown/scripts/to_md.sh"; echo x > "$C/skills/markitdown/.venv/bin/python"
printf -- '---\nname: simple\n---\n<!-- PROFIL:DEBUT — rempli -->\n## Profil de l'"'"'utilisateur\n\n- **Niveau** : développeur.\n- **Termes à définir d'"'"'office** : _(aucun)_\n<!-- PROFIL:FIN -->\nsuite\n' > "$C/skills/simple/SKILL.md"
echo "2026-01-01 · cache · serveur" > "$C/skills/simple/journal.md"
echo "x" > "$C/skills/rename-herdr/SKILL.md"
printf '[Service]\nEnvironment=RENAME_HERDR_TARGET=both\n' > "$HOME/.config/systemd/user/rename-herdr.service"

check "status : restes d'installation à la main détectés" "st \"len(r['usec']['legacy'])==3 and len(r['simple']['legacy'])==1 and len(r['rename-herdr']['legacy'])==3 and len(r['markitdown']['legacy'])==2\""
check "status : réglages repris dans la commande d'installation" "st \"r['rename-herdr']['install'].endswith('--config target=both') and r['usec']['install'].endswith('--config lang=en')\""
check "hook session : migration proposée"         "hk SessionStart | grep -q 'à migrer vers leur plugin : usec (hooks dans settings.json'"
"$R" migrate --dry-run > "$T/dry"
check "migrate --dry-run : dit tout, ne touche à rien" "grep -q 'ferait : hooks usec-watch' '$T/dry' && grep -q usec-watch '$C/settings.json' && [ -d '$C/skills/simple' ]"
check "migrate : nom inconnu refusé"              "! '$R' migrate alpha"
"$R" migrate > "$T/mig"
check "migrate : hooks usec et de version retirés, les autres et les réglages gardés" "! grep -q 'usec-watch\|version-check' '$C/settings.json' && grep -q autre '$C/settings.json' && grep -q '\"model\": \"x\"' '$C/settings.json'"
check "migrate : blocs usec et markitdown retirés de CLAUDE.md, le reste gardé" "! grep -q 'usec:\|markitdown:' '$C/CLAUDE.md' && grep -q 'Règle existante.' '$C/CLAUDE.md' && grep -q 'Règle de fin.' '$C/CLAUDE.md'"
check "migrate : skill markitdown déplacé sans son environnement Python" "[ ! -e '$C/skills/markitdown' ] && ls '$HOME'/.config/remia-tooling/sauvegarde/*/skills/markitdown/scripts/to_md.sh && ! ls -d '$HOME'/.config/remia-tooling/sauvegarde/*/skills/markitdown/.venv && grep -q 'claude plugin install markitdown@remia-tooling' '$T/mig'"
check "migrate : profil et journal de simple conservés" "grep -q 'Niveau.* : développeur' '$HOME/.config/remia-tooling/simple/profil.md' && ! grep -q PROFIL '$HOME/.config/remia-tooling/simple/profil.md' && grep -q cache '$HOME/.config/remia-tooling/simple/journal.md'"
check "migrate : skills copiés déplacés, sauvegarde complète" "[ ! -e '$C/skills/simple' ] && [ ! -e '$C/skills/rename-herdr' ] && ls '$HOME'/.config/remia-tooling/sauvegarde/*/skills/simple/SKILL.md '$HOME'/.config/remia-tooling/sauvegarde/*/settings.json '$HOME'/.config/remia-tooling/sauvegarde/*/CLAUDE.md"
check "migrate : commandes d'installation avec les réglages d'avant" "grep -q 'claude plugin install rename-herdr@remia-tooling --config target=both' '$T/mig' && grep -q 'claude plugin install usec@remia-tooling --config lang=en' '$T/mig' && grep -q 'claude plugin install simple@remia-tooling' '$T/mig'"
check "migrate : relancé → rien à migrer"         "'$R' migrate | grep -q 'rien à migrer'"
check "hook session : scripts posés à la main sans plugin → encore proposés" "hk SessionStart | grep -q 'usec (scripts posés à la main)'"
"$R" decide usec non >/dev/null; "$R" decide rename-herdr non >/dev/null; "$R" decide simple non >/dev/null; "$R" decide markitdown non >/dev/null
check "refus du plugin, installation à la main gardée → silence" "[ -z \"\$(hk SessionStart)\" ]"

check "mention : prompt qui parle de remia-tooling → rappel" "hk UserPromptSubmit s2 'ou en est remia-tooling ?' | grep -q 'faire le point'"
check "mention : pas de répétition dans la session" "[ -z \"\$(hk UserPromptSubmit s2 'remia-tooling encore')\" ]"
check "mention : prompt sans rapport → silence"   "[ -z \"\$(hk UserPromptSubmit s3 'bonjour')\" ]"
check "hook : stdin invalide → rc 0, silence"     "[ -z \"\$(echo pasjson | '$R' hook)\" ]"
# plugin réservé aux postes de travail : sans objet sur un VPS, proposé sur un poste
mkdir -p "$M/herdr-sons/.claude-plugin"; printf '{"name": "herdr-sons", "version": "1.0.0"}\n' > "$M/herdr-sons/.claude-plugin/plugin.json"
python3 - "$M/.claude-plugin/marketplace.json" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
m["plugins"].append({"name": "herdr-sons", "source": "./herdr-sons", "description": "sons du poste"})
json.dump(m, open(sys.argv[1], "w"))
PY
export REMIA_POSTE=0
check "VPS : plugin de poste « sans objet », jamais proposé" "st \"r['herdr-sons']['state']=='sans objet'\" && [ -z \"\$(hk SessionStart)\" ]"
check "VPS : status dit pourquoi"                 "'$R' status | grep -q 'herdr-sons.*sans objet.*poste de travail seulement'"
export REMIA_POSTE=1
check "poste : plugin de poste proposé, réglage explicite" "st \"r['herdr-sons']['state']=='non installé' and r['herdr-sons']['install'].endswith('--config bibliotheque=noel')\" && hk SessionStart | grep -q 'herdr-sons (sons du poste)'"
mkdir -p "$HOME/.config/herdr/sounds/bibliotheque-blues"; ln -s bibliotheque-blues "$HOME/.config/herdr/sounds/bibliotheque"
check "poste : la bibliothèque déjà active est reprise dans la commande" "st \"r['herdr-sons']['install'].endswith('--config bibliotheque=blues')\""
"$R" decide herdr-sons non >/dev/null; unset REMIA_POSTE

# ── outils abandonnés : leurs restes sont signalés, et retirés seulement sur demande
B="$HOME/.local/bin"; mkdir -p "$B" "$HOME/.config/herdr-mdterm" "$HOME/.local/share/applications" "$C/skills/claude-bridge"
echo x > "$B/mdterm-open"; echo x > "$B/herdr-open-md"; echo x > "$HOME/.config/herdr-mdterm/remotes"; echo x > "$C/skills/claude-bridge/SKILL.md"
printf '[Default Applications]\ntext/plain=a.desktop\nx-scheme-handler/mdterm=mdterm-handler.desktop\n' > "$HOME/.config/mimeapps.list"
printf '#!/bin/sh\nexec mdterm-open "$@"\n' > "$B/xdg-open"
ab() { "$R" status --json | python3 -c "import json,sys; d=json.load(sys.stdin); a={x['outil']:x for x in d['abandonnes']}; sys.exit(not ($1))"; }
check "abandonnés : restes de ctrlmajMDTerm et de claudeBridge recensés" "ab \"len(a['ctrlmajMDTerm']['restes'])==5 and len(a['claudeBridge']['restes'])==1 and a['ctrlmajMDTerm']['remplace_par']=='herdr-ouvrir'\""
check "abandonnés : status les montre"            "'$R' status | grep -q 'abandonné.*ctrlmajMDTerm.*herdr-ouvrir'"
check "abandonnés : le hook propose le retrait"   "hk SessionStart | grep -q 'outils abandonnés.*ctrlmajMDTerm' && hk SessionStart | grep -q 'remia-tooling nettoyer --dry-run'"
"$R" nettoyer --dry-run > "$T/ndry"
check "nettoyer --dry-run : dit tout, ne touche à rien" "grep -q 'ferait : .*mdterm-open' '$T/ndry' && [ -e '$B/mdterm-open' ] && grep -q mdterm '$HOME/.config/mimeapps.list'"
check "nettoyer : nom inconnu refusé"             "! '$R' nettoyer alpha"
"$R" nettoyer ctrlmajMDTerm > "$T/net"
check "nettoyer <outil> : ses restes partent, pas ceux des autres" "[ ! -e '$B/mdterm-open' ] && [ ! -e '$B/herdr-open-md' ] && [ ! -e '$HOME/.config/herdr-mdterm' ] && [ ! -e '$B/xdg-open' ] && [ -d '$C/skills/claude-bridge' ]"
check "nettoyer : la ligne mdterm quitte mimeapps.list, le reste est gardé" "! grep -q mdterm '$HOME/.config/mimeapps.list' && grep -q 'text/plain=a.desktop' '$HOME/.config/mimeapps.list'"
check "nettoyer : tout est dans la sauvegarde"    "ls '$HOME'/.config/remia-tooling/sauvegarde/*/abandonnes/ctrlmajMDTerm/mdterm-open '$HOME'/.config/remia-tooling/sauvegarde/*/abandonnes/ctrlmajMDTerm/herdr-mdterm/remotes '$HOME'/.config/remia-tooling/sauvegarde/*/mimeapps.list && grep -q sauvegarde '$T/net'"
"$R" nettoyer >/dev/null
check "nettoyer sans nom : tous les outils abandonnés" "[ ! -e '$C/skills/claude-bridge' ] && ab \"a=={}\" "
check "nettoyer : relancé → rien à nettoyer, hook muet" "'$R' nettoyer | grep -q 'rien à nettoyer' && [ -z \"\$(hk SessionStart)\" ]"
printf '#!/bin/sh\n# un xdg-open sans rapport\n' > "$B/xdg-open"
check "abandonnés : un xdg-open sans rapport n'est pas un reste" "ab \"a=={}\" && '$R' nettoyer | grep -q 'rien à nettoyer' && [ -e '$B/xdg-open' ]"
echo x > "$B/mdlink"
check "abandonnés : decide <outil> non → restes gardés, silence" "'$R' decide ctrlmajMDTerm non && [ -z \"\$(hk SessionStart)\" ] && ab \"len(a['ctrlmajMDTerm']['restes'])==1\""
"$R" decide ctrlmajMDTerm oubli >/dev/null; rm -f "$B/mdlink" "$B/xdg-open"

# marketplace absente : le script est copié hors de tout clone, pour qu'il ne retombe pas sur ce dépôt
rm -rf "$M"; unset REMIA_MARKETPLACE_DIR; mkdir -p "$T/seul/a/bin"; cp "$R" "$T/seul/a/bin/"; R="$T/seul/a/bin/remia-tooling"
for p in usec simple rename-herdr markitdown; do "$R" decide "$p" oubli >/dev/null; done
check "marketplace absente : status le dit (rc 1), hook muet" "! '$R' status 2>/dev/null && ('$R' status 2>&1 || true) | grep -q introuvable && [ -z \"\$(hk SessionStart)\" ]"
echo "$ok ok, $ko KO"; [ "$ko" -eq 0 ]
