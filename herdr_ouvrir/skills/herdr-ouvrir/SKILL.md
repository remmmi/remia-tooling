---
name: herdr-ouvrir
description: >
  Ouvrir sur le poste de travail un fichier cité dans un pane herdr : Ctrl+Maj+clic sur une adresse
  file://machine/chemin, ou liste des fichiers cités (préfixe herdr puis f). Déclenche sur « le clic
  n'ouvre pas le fichier », « ctrl+maj+clic ne marche pas », « ouvre ce fichier sur mon poste », « la liste
  des fichiers cités », « herdr-ouvrir », « le .md ne s'ouvre pas dans Obsidian », « machine inconnue »
  dans une notification, et pour installer, vérifier ou retirer le plugin sur un poste ou un serveur.
version: 1.0.2
---

# herdr-ouvrir

Le fonctionnement, ce qui est posé et les limites sont dans le README du plugin
(`"$(remia-tooling path)/herdr_ouvrir/README.md"`). Ce skill dit quoi faire.

## Citer un fichier

Sous herdr, écrire `file://<nom de cette machine>/chemin/absolu`, seul sur sa ligne s'il est long, sans
ponctuation collée. Le hook de début de session donne le nom exact. C'est ce qui rend le fichier
ouvrable d'un clic depuis le poste, quel que soit le mode herdr.

## « Le clic n'ouvre rien »

Dans cet ordre, sur le poste :

1. `tail -5 ~/.cache/herdr-ouvrir/relais.log` à l'heure du clic.
   - aucune ligne : le clic n'arrive pas au relais. `install.sh --check` ; si `xdg-open` n'est pas
     résolu vers le shim, voir le piège 1 du README (PATH du terminal graphique).
   - `machine inconnue` : aucun hôte de `~/.ssh/config` ne porte ce nom. `herdr-ouvrir --hotes` liste
     les hôtes acceptés ; vérifier `ssh <hôte> hostname`. Pour forcer un nouvel apprentissage,
     supprimer la ligne dans `~/.cache/herdr-ouvrir/machines`.
   - `adresse incomplète` : l'adresse était coupée par la largeur du pane. Passer par la liste.
   - `passe la main` : ce n'était pas un fichier trouvable, le vrai `xdg-open` a reçu le texte.
2. `herdr-ouvrir '<adresse>'` à la main reproduit le clic et affiche la même notification.

## « La liste ne répond pas »

`prefix+f` est posé dans la config herdr de la machine du pane actif. Sur un serveur vu en mode
machine ou en `--remote`, c'est la config du serveur : y lancer `install.sh --check`. Si la touche
était déjà prise, `install.sh` l'a dit et n'a rien posé.

## Installer, retirer

`claude plugin install herdr-ouvrir@remia-tooling` sur chaque machine ; `install.sh` est lancé au
démarrage de session. Retrait : `install.sh --uninstall`. Ne jamais modifier à la main le bloc
`# herdr-ouvrir debut` … `# herdr-ouvrir fin` de la config herdr.
