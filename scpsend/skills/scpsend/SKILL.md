---
name: scpsend
description: >
  Menu contextuel « Envoyer SCP » d'un POSTE DE TRAVAIL (Dolphin, Caja, Nemo, Flameshot) qui envoie des
  fichiers dans /tmp/ d'un hôte SSH, la liste des hôtes suivant ~/.ssh/config. Déclenche sur « scpsend »,
  « le menu Envoyer SCP », « mon VPS n'apparaît pas dans le menu », « retire cet hôte du menu SCP »,
  « le clic droit pour envoyer sur le serveur », « l'envoi par clic droit ne marche pas ». Jamais sur un
  VPS : pas de bureau, ne pas installer, ne pas proposer.
version: 1.1.0
---

# scpsend

Les menus sont **générés** par `~/.local/bin/scpsend-sync.sh` à partir de `~/.ssh/config`, et
`scpsend-sync.path` (systemd utilisateur) le relance à chaque modification de ce fichier. Ne jamais
éditer les menus à la main : la prochaine synchro écrase tout.

| Besoin | Faire |
|---|---|
| un hôte manque | il doit avoir son bloc `Host <nom>` dans `~/.ssh/config`, sans joker ; vérifier qu'il n'est pas dans `~/.config/remia-tooling/scpsend/exclure` ; `systemctl --user is-active scpsend-sync.path` |
| retirer un hôte du menu sans toucher à `~/.ssh/config` | l'ajouter à `~/.config/remia-tooling/scpsend/exclure`, puis `scpsend-sync.sh` |
| forcer une synchro | `scpsend-sync.sh` |
| les entrées Nemo ne changent pas | elles s'appellent « Envoyer SCP : hôte » (`~/.local/share/nemo/actions/scpsend-<hôte>.nemo_action`) ; Nemo relit le dossier tout seul, sinon `nemo -q` puis le rouvrir |
| le menu Dolphin ne change pas | fermer et rouvrir Dolphin ; le générateur lance déjà `kbuildsycoca` |
| sous-menu en double dans Dolphin | un ancien `~/.local/share/kservices5/ServiceMenus/scpsend.desktop` : `scpsend-sync.sh` le retire |
| une capture Flameshot ne part pas | l'hôte doit accepter la clé sans mot de passe (`BatchMode=yes`) : `ssh -o BatchMode=yes <hôte> true` |
| état complet | `"$(remia-tooling path)/scpsend/install.sh" --check` ; journal : `journalctl --user -u scpsend-sync.service -n 5` |

Aucun secret dans les menus : seuls les noms d'hôtes y sont recopiés.
