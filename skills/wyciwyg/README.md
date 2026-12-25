# wyciwyg : commenter l'écran, l'agent code

*What You Comment Is What You Get*, prononcé « ouissi wig ». Une bulle sur un site en développement :
on vise un élément, on écrit, l'agent reçoit la phrase avec la page, l'élément, son texte et la taille
de la fenêtre. Il modifie le code, vérifie, puis la page se recharge toute seule. La bulle liste les
tâches avec un point de couleur, et chacune s'approuve ou se refuse d'un bouton.

```
bulle.js dans la page ── POST ──> wyciwyg servir ──> retours.jsonl ──> wyciwyg attendre ──> l'agent
        ▲                                                                                    │
        └────────── la page demande toutes les 3 s ── fichier « recharger » <── wyciwyg recharger
                    et reçoit la file des tâches ──── etats.jsonl, « ferme » <── wyciwyg tache, fermer, ouvrir
```

| Point | La tâche est |
|---|---|
| noir | en file |
| orange | prise par l'agent, ou refusée et reprise ; bouton « Avis » pour dire ce qui ne va pas |
| rouge | bloquée : l'agent attend une réponse dans le chat |
| jaune | finie, à approuver : boutons « Approuvé » et « Refusé » |
| vert | approuvée |

Les demandes s'empilent pendant que l'agent travaille. Quand une dizaine attendent, il met la bulle en
pause (`wyciwyg fermer`) et la rouvre dès qu'il en reste cinq ou moins.

Indépendant de la technologie du site : une balise `<script>` et deux appels HTTP. Indépendant de la
machine : Python 3.8 et sa bibliothèque standard, un navigateur récent (Popover API : Chrome 114,
Safari 17, Firefox 125).

## Installer

Plugin `wyciwyg` de la marketplace `remia-tooling` : `/plugin` dans Claude Code, ou
`claude plugin install wyciwyg@remia-tooling`, puis une session neuve. Ensuite, dans le projet :
« pose la bulle wyciwyg ». Tout autre agent peut suivre `SKILL.md` avec les deux fichiers de `bin/`.

## Sécurité

- Développement seulement : qui écrit dans la bulle commande l'agent.
- Le serveur n'écoute que sur `127.0.0.1` et n'accepte que les origines passées par `--origine` ; un
  autre site ouvert dans le même navigateur est refusé. Ce contrôle ne remplace pas une protection
  d'accès quand le site relaie `/_wyciwyg/` vers lui.
- Aucun secret à créer ni à garder. Les paramètres d'adresse qui ressemblent à un jeton sont masqués
  avant l'envoi, le contenu des champs de saisie n'est pas lu.
- Les commentaires et l'état des tâches sont rangés hors du projet, dans `~/.local/state/wyciwyg/<projet>-<empreinte>/`
  (`XDG_STATE_HOME` respecté).

## Limites

- Il faut avoir un minimum d'idée de ce qu'on est en train de faire.
- C'est fait pour de la petite itération, pas pour des changements d'architecture logicielle, hein !

## À faire (contributions bienvenues)

- [ ] ajouter le contrôle à la voix (10 min)
- [ ] réfléchir aux problématiques de scope… ou pas…
- [ ] traduire en anglais

## Fichiers

| Fichier | Rôle |
|---|---|
| `.claude-plugin/plugin.json` | le plugin (nom, version) |
| `SKILL.md` | poser la bulle, la boucle, la file et la pause, ce qu'un commentaire autorise, le contrat HTTP, les pannes |
| `bin/wyciwyg` | `servir`, `attendre`, `tache`, `taches`, `fermer`, `ouvrir`, `recharger`, `dossier` |
| `bin/bulle.js` | la bulle et la liste des tâches, sans dépendance, isolées des styles de la page |
| `selftest.sh` | autotest du serveur, de l'écoute, de la file, des décisions, de la pause et du signal, dans un dossier jetable |

Le plugin ne pose rien sur la machine en dehors du dossier des commentaires.

## Versions

`version` de `plugin.json`, `version:` de `SKILL.md` et `VERSION` de `bin/wyciwyg`, montées ensemble
(`tests/check.sh` le vérifie).

| Version | Changements |
|---|---|
| 1.2.0 | Un avis se donne dans la bulle, sans revenir dans le chat : bouton « Avis » sur chaque tâche qui n'attend pas d'approbation (un avis sur une tâche approuvée la rend à l'agent) ; un refus ou un avis peut viser un élément et porte la page d'où il est donné ; les titres de la liste ne sont plus coupés au milieu d'un mot. Une route d'application écrite pour la 1.1 doit accepter `decision: "avis"` (contrat du skill, § 4). |
| 1.1.1 | La pause ne se déclenche plus sur une tâche longue : la bulle reste ouverte jusqu'à une dizaine de tâches en attente, et se rouvre à cinq. |
| 1.1.0 | File des tâches dans la bulle : point noir (en file), orange (prise), rouge (question dans le chat), jaune (à approuver), vert (approuvée) ; boutons « Approuvé » et « Refusé », un refus rend la tâche à l'agent avec sa raison ; pause de la bulle (`fermer`, `ouvrir`) ; commandes `tache` et `taches` ; chaque commentaire porte un `id`. Une route d'application écrite pour la 1.0.0 marche encore, sans liste ni pause. |
| 1.0.0 | Première version : bulle, serveur local, écoute, rechargement qui respecte une saisie en cours, contrat pour une route de l'application. |

## Tester

`./selftest.sh` : sans dépendance ni réseau, dossier et port jetables.
