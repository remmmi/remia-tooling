#!/usr/bin/env bash
# Hook SessionStart du plugin herdr-ouvrir : la consigne de citation des fichiers, en contexte de
# session. Hors d'un pane herdr elle ne sert à rien : silence.
[ -n "${HERDR_ENV:-}" ] || exit 0
nom=${HERDR_OUVRIR_HOSTNAME:-$(hostname 2>/dev/null)}
[ -n "$nom" ] || exit 0
cat <<TXT
## Fichiers cités : adresse complète, pour que l'utilisateur les ouvre d'un clic

Quand tu cites un fichier que l'utilisateur peut vouloir ouvrir (un document que tu viens d'écrire, un
fichier à relire, une image, un rapport), écris son adresse sous la forme
file://$nom/chemin/absolu/du/fichier (ajoute :ligne si une ligne précise compte). Règles :

- toujours le nom « $nom » après les deux barres : jamais file:/// (trois barres, sans nom), l'utilisateur
  lit depuis une autre machine et cette forme ne lui dit pas où est le fichier ;
- toujours le chemin absolu, jamais relatif ni abrégé par ~ ;
- l'adresse seule sur sa ligne dès qu'elle dépasse une soixantaine de caractères ;
- aucune ponctuation ni mise en forme collée à l'adresse (pas de point final, de parenthèse, de backtick).

L'utilisateur l'ouvre sur son poste par Ctrl+Maj+clic, ou par la liste des fichiers cités (touche
préfixe de herdr puis f). Inutile pour les fichiers nommés en passant dans une explication de code.
TXT
exit 0
