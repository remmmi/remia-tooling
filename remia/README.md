# remia — le point dépôt vs local

`/plugin` installe, met à jour et désactive les plugins de la marketplace `remia-tooling`. Ce plugin
ajoute ce que `/plugin` ne fait pas :

- **proposer** au démarrage de session les plugins du dépôt jamais proposés sur cette machine, et
  **mémoriser** les oui/non pour ne pas redemander ;
- **ne pas proposer sur un VPS** un plugin réservé aux postes de travail (`herdr-sons`, `scpsend`) : sans session
  graphique, il est « sans objet » ;
- **signaler** les installations d'avant les plugins (faites à la main par `install.sh`) et les migrer ;
- **mettre à jour** seul les plugins déjà installés (et le paquet `voxtunnel-server`), puis l'annoncer
  en une ligne au démarrage suivant ;
- **confirmer une fois** qu'un plugin accepté puis désinstallé ou désactivé l'a été exprès, puis se taire ;
- **signaler** une mise à jour automatique coupée pour la marketplace ;
- **refaire le point** dépôt vs local quand l'utilisateur parle de remia-tooling.

Il lit le clone de la marketplace que Claude Code tient à jour (`~/.claude/plugins/marketplaces/remia-tooling/`)
et `~/.claude/plugins/installed_plugins.json`. Il n'installe aucun plugin sans accord. `maj` (lancé en
arrière-plan par le hook de démarrage, au plus une fois par heure) passe par `claude plugin marketplace update`
et `claude plugin update`, et télécharge la release `voxtunnel-server` seulement si elle est plus récente
que le paquet installé ; journal : `~/.cache/remia-tooling/maj.log`.

## Commande

```
remia-tooling status [--json]            version au dépôt / installée, état, décision, restes à la main
remia-tooling decide <plugin> oui|non|oubli
remia-tooling migrate [--dry-run] [plugin…]
remia-tooling nettoyer [--dry-run] [outil…]   # restes des outils abandonnés du dépôt, après sauvegarde
remia-tooling path                       dossier du clone de la marketplace
remia-tooling maj                        mise à jour des plugins installés en retard et de voxtunnel-server
```

Dans une session Claude, `remia-tooling` est dans le PATH de l'outil Bash (dossier `bin/` du plugin).
Hors session : `~/.claude/plugins/marketplaces/remia-tooling/remia/bin/remia-tooling`.

## Ce que fait `migrate`

| Plugin | Retiré (après sauvegarde dans `~/.config/remia-tooling/sauvegarde/<date>/`) | Conservé |
|---|---|---|
| simple | `~/.claude/skills/simple/` | profil et journal, reportés dans `~/.config/remia-tooling/simple/` |
| rename-herdr | `~/.claude/skills/rename-herdr/`, hook de version de la 1.2.0 | script, unité systemd, réglage `target` (repris dans la commande d'installation) |
| usec | hooks `usec-watch` de `~/.claude/settings.json`, bloc usec de `~/.claude/CLAUDE.md` | scripts, état, langue (reprise dans la commande d'installation) |
| markitdown | `~/.claude/skills/markitdown/` (son environnement Python `.venv` est supprimé, pas sauvegardé : le plugin recrée le sien), bloc markitdown de `~/.claude/CLAUDE.md` | une règle écrite à la main hors marqueurs, à retirer soi-même |
| herdr-vues | `~/.claude/skills/herdr-montrer/` (l'ancien skill fait main) | une règle « pane nano » écrite à la main dans `~/.claude/CLAUDE.md`, à retirer soi-même |

## Outils abandonnés : `nettoyer`

Un outil retiré du dépôt n'a plus d'`install.sh --uninstall` à lancer, et ce qu'il avait posé reste sur
chaque machine. `remia-tooling` en garde la description (table `ABANDONNES` de `bin/remia-tooling`) :

- `status` ajoute une ligne `abandonné : <outil>` par outil dont il reste quelque chose ici ;
- le hook de démarrage le signale, pour que Claude propose le retrait ;
- `nettoyer --dry-run` montre ce qui partirait, `nettoyer` le fait : fichiers et dossiers déplacés dans
  `~/.config/remia-tooling/sauvegarde/<date>/abandonnes/<outil>/`, lignes retirées d'un fichier partagé
  après copie de ce fichier. Rien n'est supprimé sans sauvegarde, rien n'est fait sans demande ;
- `decide <outil> non` garde les restes et fait taire le rappel.

Outils connus : `ctrlmajMDTerm` (remplacé par `herdr-ouvrir`), `claudeBridge`.

**Quand un outil est retiré du dépôt** : ajouter son entrée à `ABANDONNES` dans le même commit
(chemins posés, fichiers à ne retirer que s'ils contiennent une marque, lignes ajoutées à un fichier
partagé), avec un test dans `selftest.sh`.

## Fichiers

| Fichier | Rôle |
|---|---|
| `bin/remia-tooling` | la commande (python3, sans dépendance) |
| `hooks/hooks.json` | `SessionStart` (propositions, mises à jour) et `UserPromptSubmit` (rappel sur mention, une fois par heure et par session) |
| `skills/remia-tooling/SKILL.md` | la procédure pour l'agent |
| `selftest.sh` | autotest dans un HOME jetable |

État sur la machine : `~/.config/remia-tooling/decisions.json` (réponses mémorisées),
`~/.config/remia-tooling/versions-vues.json` (versions au dernier démarrage, pour annoncer les mises à jour),
`~/.cache/remia-tooling/` (témoins de rappel et de `maj`, journal `maj.log`).

## Versions

`version` de `.claude-plugin/plugin.json`, `VERSION` dans `bin/remia-tooling` et `version:` du skill,
montées ensemble (`tests/check.sh` le vérifie).

| Version | Changements |
|---|---|
| 1.1.3 | `scpsend` rejoint les plugins réservés aux postes de travail : « sans objet » sur un VPS, jamais proposé là-bas. |
| 1.1.5 | Outils abandonnés : `status` et le hook signalent leurs restes sur la machine, `nettoyer` les retire après sauvegarde (`ctrlmajMDTerm`, `claudeBridge`). |
| 1.1.4 | `herdr-ouvrir` figure dans la liste des plugins du skill. |
| 1.1.2 | Poste de travail : c'est le type de la session `Display` qui tranche (`x11`, `wayland`, `mir`). Un VPS joint en SSH a lui aussi une session `Display`, de type `tty`, et se voyait proposer `herdr-sons`. |
| 1.1.1 | Plugins réservés aux postes de travail (`herdr-sons`) : sur une machine sans session graphique (`loginctl show-user`, propriété `Display` vide), `status` les dit « sans objet » et le hook de démarrage ne les propose pas. La commande d'installation de `herdr-sons` porte le réglage `bibliotheque`. |
| 1.1.0 | Mise à jour automatique : le hook de démarrage lance `remia-tooling maj` en arrière-plan (plugins installés en retard, skill voxtunnel, paquet `voxtunnel-server` si `sudo -n` passe) et annonce en une ligne les versions changées depuis la session précédente (`~/.config/remia-tooling/versions-vues.json`). Un plugin accepté puis désinstallé ou désactivé est signalé une fois, pour confirmation (`decide … non`). |
| 1.0.3 | Plugin `herdr-vues` connu de `status` et de `migrate` : l'ancien skill `~/.claude/skills/herdr-montrer/` est signalé et mis de côté. |
| 1.0.2 | Plugin `markitdown` connu de `status` et de `migrate` : skill copié dans `~/.claude/skills/`, bloc `<!-- markitdown:start` de `CLAUDE.md`. |
| 1.0.1 | Les commandes d'installation proposées donnent toujours les réglages (`--config target=…`, `--config lang=…`), y compris par défaut : sans cela Claude Code signale une option « not yet set ». |
| 1.0.0 | Première version, en plugin de la marketplace. |
