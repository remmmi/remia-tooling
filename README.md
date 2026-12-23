# remia-tooling

Outils pour Claude Code sur les VPS et postes de travail (Linux, systemd utilisateur), distribués
comme une **marketplace de plugins Claude Code**. Chaque machine les voit, les installe, les règle,
les met à jour et les désactive depuis `/plugin`, sans cloner ce dépôt ni lancer d'`install.sh`.

Ce README est la procédure de référence. Pour mettre une machine sur ce système, dire à son agent :

> Lis le README de `git@github.com:remmmi/remia-tooling.git` et installe cette machine selon la
> section « Installer une machine ».

## Les plugins

| Plugin | Ce qu'il apporte | Réglage | Pose sur la machine |
|---|---|---|---|
| `remia` | propose les plugins jamais proposés ici (oui/non mémorisés), signale les installations à la main à migrer, fait le point dépôt vs local quand on parle de remia-tooling | — | rien |
| `rename-herdr` | l'onglet herdr (ou le pane) suit le `/rename` de la session | `target` : `tab`, `pane`, `both` | un script dans `~/.local/bin`, une unité systemd utilisateur |
| `usec` | quotas de l'abonnement : surveillance silencieuse, alerte seulement si critique, commande `usec` | `lang` : `fr`, `en` | `usec`, `usec-watch`, `quota_gate.sh` dans `~/.local` |
| `simple` | skill `/simple:simple` : rejouer une explication ratée dans un registre concret | — | rien (profil dans `~/.config/remia-tooling/simple/`) |
| `decode` | skill `/decode:decode` : comprendre le texte d'un autre (mainteneur, issue, doc, LLM) paragraphe par paragraphe, sans résumer, code à l'appui | — | rien (glossaire dans `~/.config/remia-tooling/decode/`) |
| `anti-slop-fr` | skill `/anti-slop-fr:anti-slop-fr` : écrire et relire un texte en français pour qu'il sonne humain, pas généré (liste noire, formes de phrase, voix de l'auteur) | — | rien (voix dans `~/.config/remia-tooling/anti-slop-fr/`) |
| `voxtunnel` | skill d'installation, de diagnostic et de pilotage de [Voxtunnel](https://github.com/remmmi/voxtunnel) : le micro du poste vers un serveur par SSH, plus le téléphone (adb, port 5037) et un Chrome (CDP, localhost:9222) du poste pilotés depuis le serveur | — | rien d'automatique : l'application s'installe par le skill, à la demande |
| `chatroom` | skill de salon Agent Room : entrer focus et terse sur une URL agent-room.com, écouter, travailler par le board, sortir seulement sur « au revoir » de l'hôte | — | rien |
| `wyciwyg` | skill et commande `wyciwyg` (*What You Comment Is What You Get*) : une bulle sur un site en développement, on vise un élément, on écrit, l'agent le reçoit en direct, modifie le code, vérifie, puis la page se recharge | — | rien (la commande vient avec le plugin ; commentaires dans `~/.local/state/wyciwyg/`) |
| `herdr-vues` | skill et commande `vue` : ce que l'utilisateur doit saisir (secrets, collages), lire (brouillons, textes longs) ou voir vivre (logs, commandes longues) s'ouvre dans un pane herdr à côté, pas dans le chat | — | rien (la commande `vue` vient avec le plugin) |
| `herdr-sons` | **poste de travail seulement** : le son que herdr joue quand un agent a fini change à chaque fois, pioché au hasard dans une bibliothèque de clochettes (Noël, blues, ou la sienne) ; skill pour changer de bibliothèque, fabriquer et faire valider un son | `bibliotheque` : `noel`, `blues`, ou la sienne | les sons dans `~/.config/herdr/sounds/`, un démon dans `~/.local/bin`, une unité systemd utilisateur, une section `[ui.sound]` dans la config herdr ; rien sur un VPS |
| `scpsend` | **poste de travail seulement** : clic droit « Envoyer SCP » dans Dolphin, Caja, Nemo et Flameshot, les fichiers partent dans `/tmp/` d'un hôte SSH ; la liste des hôtes suit `~/.ssh/config` toute seule | — | 6 scripts dans `~/.local/bin`, une unité systemd utilisateur (`scpsend-sync.path`), les menus générés ; rien sur un VPS |
| `herdr-ouvrir` | les fichiers que Claude cite dans un pane herdr s'ouvrent sur le poste : Ctrl+Maj+clic sur une adresse `file://machine/chemin`, ou liste des fichiers cités sur `prefix+f` ; herdr local, `--remote` et mode machine ; les serveurs sont ceux de `~/.ssh/config` | — | partout : `herdr-ouvrir` et `herdr-ouvrir-liste` dans `~/.local/bin`, le raccourci `prefix+f` dans la config herdr ; sur un poste, en plus le shim `~/.local/bin/xdg-open` |
| `markitdown` | skill d'aiguillage des documents non-markdown (PDF, Word, Excel, PowerPoint…) : source de contenu, le document est converti en Markdown avant lecture ; règle en début de session, commande `to-md` | — | un environnement Python dans `~/.local/share/markitdown/` (350 Mo environ), `to-md` dans `~/.local/bin` |
| `bandeau-sous-agents` | bandeau au-dessus de la saisie : les sous-agents en cours, leur modèle et leur effort (`Explore·Haiku 5.5 high`), le modèle en cyan comme dans la status line | — | rien |
| `cve-tournee` | skill et commande `cve-tournee` : une alerte de sécurité (lien, CVE) donnée une fois depuis le poste, chaque VPS joignable en SSH audité par son propre Claude en lecture seule, tableau des verdicts, un onglet herdr ouvert sur chaque VPS vulnérable | — | rien (la commande vient avec le plugin ; rapports dans `~/.cache/cve-tournee/`) |

Détail de chaque outil : le README de son dossier (`remia/`, `rename_herdr/`, `usec/`, `skills/simple/`, `skills/decode/`, `skills/anti-slop-fr/`, `skills/chatroom/`, `skills/wyciwyg/`, `markitdown/`, `herdr_vues/`, `herdr_sons/`, `scpsend/`, `herdr_ouvrir/`, `bandeau_sous_agents/`, `cve_tournee/`).

`markitdown` s'installe aussi sans Claude Code, pour tout agent qui sait lancer un script et lire un
fichier d'instructions : [`markitdown/INSTALL.md`](markitdown/INSTALL.md).

Hors marketplace, installés à la main depuis un clone : [`prismText`](prismText/) (réécriture de textes
par prismes) et
[`skills/integration-maquettes`](skills/integration-maquettes/) (vérifier une intégration contre sa
maquette par la mesure ; usage ponctuel, `remia` ne le propose pas).

## Installer une machine

Vaut pour une machine neuve comme pour une machine où les outils ont été installés à la main avant ce
système. Toutes les étapes sont idempotentes : en cas de doute, relancer.

### 0. Prérequis

| Prérequis | Contrôle | Sinon |
|---|---|---|
| Claude Code récent (testé sur 2.1.289) | `claude --version` | `claude update` |
| `git`, `python3` | `command -v git python3` | paquets de la distribution |
| accès SSH à ce dépôt **sans mot de passe** | `git ls-remote git@github.com:remmmi/remia-tooling.git HEAD` | autoriser la clé de la machine sur le dépôt ; les mises à jour se font sans terminal, un mot de passe les bloquerait |
| systemd utilisateur (pour `rename-herdr`) | `systemctl --user is-system-running` répond `running` ou `degraded` | `sudo loginctl enable-linger $USER` |

Par outil : `rename-herdr` demande herdr ≥ 0.8 avec son intégration Claude (`herdr integration status`
→ `claude: current`) ; `usec` demande un abonnement Claude (pas une clé API).

### 1. Marketplace, mise à jour automatique, plugin `remia`

```bash
git clone --depth 1 git@github.com:remmmi/remia-tooling.git /tmp/remia-tooling   # ou git pull dans un clone existant
/tmp/remia-tooling/bootstrap.sh
```

`bootstrap.sh` vérifie les prérequis (et s'arrête sans rien modifier s'il en manque un), ajoute la
marketplace, active sa mise à jour automatique, installe le plugin `remia`, puis affiche l'état de la
machine et la suite. Le clone peut être supprimé ensuite : Claude Code tient le sien dans
`~/.claude/plugins/marketplaces/remia-tooling/`.

À la main, c'est l'équivalent de :

```bash
claude plugin marketplace add git@github.com:remmmi/remia-tooling.git
# /plugin → Marketplaces → remia-tooling → Enable auto-update   (coupée par défaut pour une marketplace tierce)
claude plugin install remia@remia-tooling
```

### 2. Migrer ce qui avait été installé à la main

Seulement si l'état affiché par `bootstrap.sh` contient des lignes `à la main : …`. Ces restes feraient
doublon avec les plugins (alertes de quota en double, skills en double).

```bash
R=~/.claude/plugins/marketplaces/remia-tooling/remia/bin/remia-tooling
$R migrate --dry-run    # la liste de ce qui serait retiré : la montrer à l'utilisateur
$R migrate              # avec son accord
```

`migrate` sauvegarde d'abord (`~/.config/remia-tooling/sauvegarde/<date>/`), puis retire les skills
copiés dans `~/.claude/skills/` (`simple`, `rename-herdr`, `markitdown`), les hooks `usec-watch` et le hook
de version de rename_herdr dans `~/.claude/settings.json`, et les blocs usec et markitdown de
`~/.claude/CLAUDE.md`. Le profil et
le journal de `simple` sont reportés dans `~/.config/remia-tooling/simple/`. Les scripts de `~/.local`
et l'unité systemd restent en place. La commande finit par afficher les installations à lancer, avec
les réglages qu'avait la machine.

### 3. Installer les plugins

Ceux qu'affiche `migrate`, ou au choix :

```bash
claude plugin install rename-herdr@remia-tooling --config target=tab    # ou pane, ou both
claude plugin install usec@remia-tooling --config lang=fr               # ou en
claude plugin install simple@remia-tooling
claude plugin install decode@remia-tooling
claude plugin install anti-slop-fr@remia-tooling
claude plugin install chatroom@remia-tooling
claude plugin install wyciwyg@remia-tooling
claude plugin install voxtunnel@remia-tooling
claude plugin install markitdown@remia-tooling
$R decide <plugin> oui     # pour chaque plugin installé ; « non » pour un plugin refusé : il ne sera plus proposé
```

Dans Claude Code, la même chose se fait par `/plugin` → onglet Discover. Un plugin ni installé ni
refusé est proposé par `remia` au démarrage de session suivant.

### 4. Ouvrir une nouvelle session Claude, et vérifier

Les hooks d'un plugin se chargent au démarrage d'une session ; c'est ce démarrage qui pose les scripts
et l'unité systemd. Un message `[remia-tooling] <plugin> X.Y.Z mis en place` apparaît pour chaque outil.

```bash
$R status                                                    # tout « à jour », plus aucune ligne « à la main »
cat ~/.config/remia-tooling/rename-herdr/installed-version   # version et cible mises en place
systemctl --user is-active rename-herdr.path                 # active
usec --version && usec-watch status                          # version du plugin, dernier relevé
```

Puis `/rename essai` dans une session ouverte sous herdr : l'onglet suit. Les skills installés
(`/simple:simple`, `/decode:decode`, `/anti-slop-fr:anti-slop-fr`, `chatroom`, `wyciwyg`, `markitdown`) figurent dans la liste des skills.

## Au quotidien

| Besoin | Geste |
|---|---|
| voir, installer, désactiver un plugin | `/plugin` |
| changer un réglage | `/plugin` → le plugin → Configure ; pris en compte au démarrage de session suivant |
| savoir où en est la machine | demander « où en est remia-tooling ? », ou `remia-tooling status` |
| nouveau plugin dans le dépôt | proposé au démarrage de session ; la réponse est mémorisée |
| revenir sur un refus | `remia-tooling decide <plugin> oubli` |
| forcer une mise à jour tout de suite | `claude plugin marketplace update remia-tooling && claude plugin update <plugin>@remia-tooling`, puis nouvelle session |
| retirer un outil | désactiver le plugin dans `/plugin`, puis nettoyer (plus bas) |

Dans une session, `remia-tooling` est dans le PATH de l'outil Bash. Hors session :
`~/.claude/plugins/marketplaces/remia-tooling/remia/bin/remia-tooling`.

## Comment ça marche

```
dépôt (ce dépôt, + github.com/remmmi/voxtunnel pour le plugin voxtunnel)
   │  .claude-plugin/marketplace.json : la liste des plugins et où les prendre
   ▼
Claude Code, au démarrage d'une session interactive (mise à jour automatique activée)
   │  met à jour son clone de la marketplace, puis les plugins installés dont la version a monté
   ▼
~/.claude/plugins/cache/remia-tooling/<plugin>/<version>/      une copie par version
   │  la session suivante charge cette copie : skills, hooks, réglages
   ▼
hook SessionStart du plugin (rename-herdr, usec, markitdown)  →  hooks/plugin-setup.sh
   │  compare « version + réglages » au témoin ~/.config/remia-tooling/<plugin>/installed-version
   │    identique : ne fait rien (une lecture de fichier)
   │    différent : lance l'install.sh de l'outil, écrit le témoin, le dit en une ligne
   │    échec     : le dit avec la raison, réessaie à la session suivante ; ne bloque jamais la session
   ▼
la machine : ~/.local/bin, ~/.local/share, unité systemd utilisateur
```

Ce qu'il faut en retenir :

- **La version de `plugin.json` commande tout.** Claude Code ne met un plugin à jour que si elle a
  monté ; l'outil n'est remis en place que si elle diffère du témoin.
- **Une nouvelle version arrive en deux démarrages** de session interactive : le premier télécharge la
  mise à jour (« Restart to apply changes »), le suivant la charge et remet l'outil en place. Une session
  lancée par `claude -p` ne télécharge rien (constaté sur 2.1.289) : une machine qui ne tourne qu'en
  lots se met à jour par la commande « forcer une mise à jour » ci-dessus.
- **`remia-tooling status` dit si la machine suit** : âge de la dernière mise à jour de la marketplace,
  état de la mise à jour automatique, plugins « en retard ». Un plugin qui reste « en retard » après
  deux démarrages se débloque par la même commande.
- **Activer un plugin vaut accord pour sa mise en place.** Elle n'écrit que dans `~/.local`,
  `~/.config/systemd/user` et `~/.config/remia-tooling`, sans `sudo`. Exception : `voxtunnel`, dont
  l'application demande `sudo` et un module noyau ; son plugin n'installe rien, son skill le fait à la
  demande. La première mise en place de `markitdown` télécharge ses dépendances Python depuis PyPI :
  le démarrage de cette session-là attend une à deux minutes, les suivants rien.

Le plugin `remia` n'installe et ne met à jour rien. Il lit le clone de la marketplace et
`~/.claude/plugins/installed_plugins.json`, et parle par deux hooks : au démarrage (plugin jamais
proposé, reste d'installation à la main, mise à jour automatique coupée) et quand un message mentionne
remia-tooling (au plus une fois par heure et par session). Il se tait quand il n'a rien à dire.

### Où sont les choses sur une machine

| Chemin | Contenu | Tenu par |
|---|---|---|
| `~/.claude/plugins/marketplaces/remia-tooling/` | clone de ce dépôt | Claude Code |
| `~/.claude/plugins/cache/remia-tooling/` | les plugins installés, une copie par version | Claude Code |
| `~/.claude/settings.json` | `extraKnownMarketplaces` (marketplace, `autoUpdate`), `enabledPlugins`, `pluginConfigs` (réglages) | Claude Code, `bootstrap.sh` pour `autoUpdate` |
| `~/.config/remia-tooling/<plugin>/installed-version` | témoin de mise en place : version et réglages | `plugin-setup.sh` |
| `~/.config/remia-tooling/decisions.json` | oui/non mémorisés | `remia-tooling decide` |
| `~/.config/remia-tooling/simple/` | profil et journal du skill `simple` (profil lu aussi par `decode`) | le skill, avec accord |
| `~/.config/remia-tooling/decode/` | glossaire du skill `decode` | le skill, avec accord |
| `~/.config/remia-tooling/anti-slop-fr/` | voix de l'utilisateur, liste noire personnelle, fiches par destinataire | le skill, avec accord |
| `~/.config/remia-tooling/sauvegarde/<date>/` | ce que `migrate` a retiré | `remia-tooling migrate` |
| `~/.local/bin/herdr-session-name-sync`, `~/.config/systemd/user/rename-herdr.*` | rename_herdr | son `install.sh` |
| `~/.local/bin/usec`, `usec-watch`, `~/.local/share/usec/`, `~/.local/state/usec/` | usec et son historique | son `install.sh`, `usec-watch` |
| `~/.config/herdr/sounds/`, `~/.local/bin/herdr-son-aleatoire`, `~/.config/systemd/user/herdr-son-aleatoire.service` | herdr-sons : bibliothèques de sons, démon de pioche et son unité (postes de travail) | son `install.sh`, le démon |
| `~/.local/bin/scpsend*.sh`, `~/.config/systemd/user/scpsend-sync.*`, menus `Envoyer SCP` (Dolphin, Caja, Nemo, Flameshot) | scpsend : envoi, générateur des menus et surveillance de `~/.ssh/config` (postes de travail) | son `install.sh`, `scpsend-sync.sh` |
| `~/.local/share/markitdown/venv/`, `~/.local/bin/to-md` | markitdown : environnement Python à part et commande de conversion | son `install.sh` |

## Retirer un outil

Désactiver ou désinstaller un plugin arrête ses hooks et retire ses skills, mais laisse ce que sa mise
en place a posé. Pour nettoyer, plugin désactivé :

```bash
"$(remia-tooling path)/rename_herdr/install.sh" --uninstall   # unité systemd, script, état
"$(remia-tooling path)/usec/install.sh" --uninstall           # scripts, porte quota, état
"$(remia-tooling path)/markitdown/install.sh" --uninstall     # environnement Python, to-md, état
"$(remia-tooling path)/herdr_sons/install.sh" --uninstall     # démon, unité, sons du plugin, section [ui.sound]
"$(remia-tooling path)/scpsend/install.sh" --uninstall        # unité, scripts, menus générés
```

Tout retirer d'une machine : `claude plugin uninstall <plugin>@remia-tooling` pour chacun, les
commandes ci-dessus, `claude plugin marketplace remove remia-tooling`, puis `rm -rf ~/.config/remia-tooling`.

## Dépannage

| Symptôme | Cause probable | Faire |
|---|---|---|
| `mise en place en échec` au démarrage, `systemd --user injoignable` alors que `systemctl --user is-system-running` répond `degraded` | version de rename-herdr < 1.3.1 (prenait `degraded` pour injoignable) | `claude plugin marketplace update remia-tooling && claude plugin update rename-herdr@remia-tooling`, nouvelle session ; au besoin `systemctl --user reset-failed` |
| `mise en place en échec` au démarrage | prérequis de l'outil manquant ; la fin de la sortie d'`install.sh` est dans le message | corriger, ouvrir une session ; détail : `<clone>/<outil>/install.sh --check` |
| plugin installé mais outil absent ou ancien | session ouverte avant l'installation, ou témoin en avance sur la machine | nouvelle session ; sinon supprimer `~/.config/remia-tooling/<plugin>/installed-version` et rouvrir |
| la machine ne suit plus le dépôt (`status` : marketplace ancienne, plugin « en retard ») | mise à jour automatique coupée, clé SSH refusée, ou machine qui ne lance que des `claude -p` | relancer `bootstrap.sh` (il met la marketplace à jour et réactive la mise à jour automatique) ; tester `git ls-remote` du prérequis ; forcer la mise à jour du plugin |
| alertes de quota en double | hooks `usec-watch` restés dans `settings.json` | `remia-tooling migrate usec` |
| un réglage changé n'a pas d'effet | il se lit au démarrage de session | nouvelle session |
| `remia-tooling` introuvable | session ouverte avant l'installation de `remia` | chemin complet (plus haut), ou nouvelle session |
| un plugin refusé devrait être reproposé | refus mémorisé | `remia-tooling decide <plugin> oubli` |

## Faire évoluer le dépôt

```
.claude-plugin/marketplace.json   la marketplace : les plugins en chemins relatifs, voxtunnel en source externe
bootstrap.sh                      mise d'une machine sur la marketplace
lib/plugin-setup.sh               hook de mise en place commun ; copié dans rename_herdr/hooks/, usec/hooks/, markitdown/hooks/, herdr_sons/hooks/, scpsend/hooks/ et herdr_ouvrir/hooks/
tests/check.sh                    contrôle avant de pousser
tests/plugin-setup-test.sh        autotest de lib/plugin-setup.sh (HOME jetable, faux plugin)
remia/  rename_herdr/  usec/  markitdown/  herdr_sons/  scpsend/  herdr_ouvrir/   un dossier par plugin (.claude-plugin/plugin.json, hooks/, skills/)
skills/simple/  skills/decode/  skills/anti-slop-fr/  skills/chatroom/  skills/wyciwyg/   les plugins qui ne sont qu'un skill ; skills/README.md les liste
skills/integration-maquettes/                                 skill hors marketplace (lien symbolique à la main, pas proposé)
prismText/                                                   hors marketplace, installé à la main (son README)
.github/workflows/prismtext.yml   tests de prismText sous Node 18, 20 et 22 à chaque push qui le touche
docs/superpowers/specs/           la conception de ce système
```

Publier une modification d'un outil :

1. modifier, puis **monter la version** partout où l'outil la porte (`plugin.json`, le script, le
   `SKILL.md`) et ajouter la ligne au tableau « Versions » de son README. Sans montée de version, aucune
   machine ne reçoit la modification ;
2. `lib/plugin-setup.sh` modifié : le recopier dans `rename_herdr/hooks/`, `usec/hooks/` et
   `markitdown/hooks/`, et monter la version de ces trois plugins ;
3. `tests/check.sh` : versions cohérentes, copies identiques, manifestes valides
   (`claude plugin validate`), autotests, rien de personnel dans les fichiers distribués. Attendu : `0 KO` ;
4. pousser sur `main`. Les machines suivent à leurs deux prochains démarrages de session.

Ajouter un outil : un dossier avec `.claude-plugin/plugin.json`, une entrée dans
`.claude-plugin/marketplace.json`, `"dependencies": ["remia"]` pour que `remia` vienne avec. Un outil qui
pose des fichiers sur la machine fournit un `install.sh` idempotent (avec `--uninstall`) et un hook
`SessionStart` qui appelle une copie de `lib/plugin-setup.sh`. `remia` le proposera de lui-même sur
chaque machine.

Le plugin `voxtunnel` vit dans le dépôt public de Voxtunnel (dossier `claude-plugin/`), d'où la
marketplace le prend par une source `git-subdir`. Sa version suit celle de l'application ; un test de
ce dépôt-là le vérifie.
