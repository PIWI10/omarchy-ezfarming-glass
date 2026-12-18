# Moisson Glass

Widget de barre Omarchy pour le mod Minecraft **[Moisson](https://github.com/PIWI10/moisson)** (ferme automatique), dans le style des
widgets glass (comme Hameçon Glass et Deezer Glass) : on voit où en est la ferme sans ouvrir le jeu,
pendant qu'il tourne en arrière-plan.

![Carte de détails](docs/carte.png)

## Fonctionnalités

- **Pastille en verre** : un disque teinté avec un épi, le nombre de récoltes et la cadence par heure.
  - vert : la ferme tourne ;
  - ambre, avec une icône d'alerte : ferme arrêtée (la raison est dans la carte) ;
  - gris : le jeu ne donne plus de nouvelles depuis 10 s (figé, ou fermé sans arrêter la ferme).
- **À chaque récolte**, le disque rebondit et une onde s'étend. Rien n'anime au repos.
- **Masquée** quand la ferme ne tourne pas, 30 min après la dernière nouvelle du jeu.
- **Carte de verre au clic** :
  - halo teinté selon l'état, reflet et bordure claire ;
  - compteur géant, cadence, durée de la session ;
  - anneau des semis : la part des cases récoltées déjà resemées (et confirmées par le serveur) ;
  - la raison de l'arrêt dans un bandeau ;
  - quatre tuiles : replantées, buissons cueillis, shulkers remplies, refus du serveur (semis refusés
    et récoltes annulées) ;
  - l'activité des 30 dernières minutes (récoltes par tranche de 2 min) ;
  - la récolte, avec une jauge par objet ;
  - le serveur et l'heure de la dernière mise à jour.

![Pastille](docs/pastille.png)

## Installation

Le dossier est déjà au bon endroit (`~/.config/omarchy/plugins/piwi.moisson-glass`). Pour le mettre
sur la barre :

```sh
omarchy plugin validate ~/.config/omarchy/plugins/piwi.moisson-glass
omarchy bar put piwi.moisson-glass --after piwi.hamecon-glass
```

Ouvrir ou fermer la carte sans souris : `omarchy-shell piwi.moisson-glass toggle`.

Après une modification de `MoissonCard.qml`, le shell garde l'ancienne version en cache :
`omarchy restart shell`.

## Architecture

- `BarWidget.qml` : la pastille, la lecture du fichier d'état, l'historique pour l'activité.
- `MoissonCard.qml` : la carte (fenêtre surgissante, ancrage et animation d'ouverture comme Deezer
  Glass). Le halo est fait de deux dégradés radiaux dessinés par `Shape` avec le moteur par défaut.
  Aucun flou n'est calculé.
- `Tuile.qml` : les petites tuiles ; `Icons.js` : les glyphes Nerd Font (épi, graine, cerises…).
- `Etat.js` : lecture prudente du JSON (version vérifiée, nombres et textes bornés, 6 lignes de récolte
  au plus) et calcul de l'activité. Tout le texte est affiché en texte brut (`Text.PlainText`).
- Le mod écrit son état chaque seconde, d'un coup (fichier temporaire puis renommage), dans
  `$XDG_RUNTIME_DIR/moisson/etat.json`, ou dans `~/.minecraft/moisson/etat.json` si `XDG_RUNTIME_DIR`
  manque. Le widget lit les deux et garde le plus récent : toutes les 2 s quand la ferme tourne (1 s
  carte ouverte), toutes les 15 s sinon.
- L'activité vient de ce que le widget a vu : après un redémarrage du shell, elle repart de zéro.
- Traductions dans `i18n/` (français, anglais).

## Voir aussi

- [Moisson](https://github.com/PIWI10/moisson) : le mod Minecraft qui écrit l'état lu par ce widget.
- [Hameçon Glass](https://github.com/PIWI10/piwi.hamecon-glass) : le même widget pour la pêche auto.
