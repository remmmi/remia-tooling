# scpsend — envoyer un fichier dans /tmp/ d'un serveur, depuis le menu contextuel

Clic droit sur des fichiers ou des dossiers, « Envoyer SCP », puis le nom d'un hôte : ils partent par
`scp -r` dans `/tmp/` de cet hôte. Le menu existe dans Dolphin, dans Caja (Scripts), dans Nemo
(une entrée « Envoyer SCP : hôte » par hôte) et dans le « Ouvrir avec » de Flameshot (une capture part
sans terminal, résultat en notification).

La liste des hôtes **suit `~/.ssh/config` toute seule** : une unité systemd utilisateur surveille le
fichier et refait les quatre menus à chaque modification. Un hôte ajouté apparaît dans le menu, un hôte
retiré disparaît, sans rien relancer.

**Poste de travail seulement** (laptop, desktop). Sur un VPS, l'`install.sh` constate l'absence de
session graphique et ne pose rien ; `remia-tooling` ne propose pas le plugin sur ces machines.

## Installer

```bash
claude plugin install scpsend@remia-tooling
```

À la session suivante, le hook de démarrage lance `install.sh`. Prérequis : Linux, systemd utilisateur,
`scp`, des hôtes joignables par clé (Flameshot envoie en `BatchMode`, sans demande de mot de passe).

## Quels hôtes

Le premier nom de chaque ligne `Host` de `~/.ssh/config` (`Host beta beta-alias` donne `beta`), sauf :

- les motifs avec joker (`Host *`, `Host *.interne`) ;
- les forges : `github.com`, `gitlab.com`, `bitbucket.org` ;
- les noms listés, un par ligne, dans `~/.config/remia-tooling/scpsend/exclure` (lignes `#` ignorées).

Seuls les noms d'hôtes sont recopiés dans les menus : ni `HostName`, ni `User`, ni `IdentityFile`. `scp`
lit la clé dans `~/.ssh/config` au moment de l'envoi.

Après une modification de `exclure`, relancer `scpsend-sync.sh` (ou toucher `~/.ssh/config`).

## Ce qui est posé sur la machine

| Chemin | Contenu |
|---|---|
| `~/.local/bin/scpsend.sh` | l'envoi (`scp -r … hôte:/tmp/`), dans un terminal |
| `~/.local/bin/scpsend-caja.sh`, `scpsend-flameshot.sh` | les ponts Caja et Nemo (`scpsend-caja.sh`) et Flameshot |
| `~/.local/bin/scpsend-sync.sh` | le générateur des menus |
| `~/.config/systemd/user/scpsend-sync.path`, `.service` | la surveillance de `~/.ssh/config` |
| `~/.local/share/kio/servicemenus/scpsend.desktop` | menu Dolphin (l'ancien `~/.local/share/kservices5/ServiceMenus/scpsend.desktop` est retiré : Plasma 5 lit les deux et doublerait le sous-menu) |
| `~/.config/caja/scripts/Envoyer SCP/` | un script par hôte |
| `~/.local/share/nemo/actions/scpsend-<hôte>.nemo_action` | une action Nemo par hôte ; les autres actions du dossier ne sont pas touchées |
| `~/.local/share/applications/scpsend-<hôte>.desktop` | lanceurs Flameshot, cachés des menus du bureau |

Les menus sont entièrement régénérés : un lanceur `scpsend-*.desktop`, une action
`scpsend-*.nemo_action` ou un script de `Envoyer SCP/` ajouté à la main serait effacé.

## Vérifier

```bash
"$(remia-tooling path)/scpsend/install.sh" --check
journalctl --user -u scpsend-sync.service -n 5
```

## Retirer

Plugin désactivé : `"$(remia-tooling path)/scpsend/install.sh" --uninstall` (unité, scripts, menus).

## Versions

`version` de `.claude-plugin/plugin.json`, `VERSION` dans `bin/scpsend-sync.sh` et `version:` du skill,
montées ensemble (`tests/check.sh` le vérifie).

| Version | Changements |
|---|---|
| 1.1.0 | Nemo : une action « Envoyer SCP : hôte » par hôte dans `~/.local/share/nemo/actions/`, générée et resynchronisée comme les autres menus ; `scpsend-caja.sh` accepte les chemins en arguments. |
| 1.0.1 | Fonctionne avec une variable `CDPATH` dans le shell : les scripts trouvent leur propre dossier par `CDPATH= cd --` (avant, `cd` affichait le chemin et le dossier calculé était faux). |
| 1.0.0 | Première version : menus Dolphin, Caja et Flameshot générés depuis `~/.ssh/config`, resynchronisés par `scpsend-sync.path` ; fichier `exclure` ; mise en place réservée aux postes de travail. |
