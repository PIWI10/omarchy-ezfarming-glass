<!-- vitrine:debut -->
<p align="center">
  <img src="docs/vitrine/logo.png" width="200" alt="Logo de EZfarming Glass">
</p>

<h1 align="center">EZfarming Glass : la ferme Minecraft dans la barre Omarchy</h1>

<p align="center"><b>Où en est la ferme auto, sans ouvrir le jeu.</b></p>

<p align="center">
  Récoltes, semis, cadence et raison de l'arrêt, lus dans l'état que le mod <a href="https://github.com/PIWI10/EZfarming">EZfarming</a> écrit chaque seconde.
</p>

<p align="center">
  <img src="docs/vitrine/badge-1.png" height="24" alt="QML : Quickshell">
  <img src="docs/vitrine/badge-2.png" height="24" alt="Omarchy : widget de barre">
  <img src="docs/vitrine/badge-3.png" height="24" alt="mod : EZfarming 1.2+">
  <img src="docs/vitrine/badge-4.png" height="24" alt="langues : fr · en">
</p>

<p align="center">
  <a href="#fonctionnalités">Fonctionnalités</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#voir-aussi">Voir aussi</a>
</p>

<p align="center">
  <a href="#installation"><img src="docs/vitrine/bouton-1.png" height="36" alt="Installation"></a>
  <a href="https://github.com/PIWI10/EZfarming"><img src="docs/vitrine/bouton-2.png" height="36" alt="EZfarming"></a>
</p>

<p align="center">
  <img src="docs/pastille.png" alt="La pastille dans la barre : un épi, les récoltes et la cadence.">
</p>
<p align="center"><sub>La pastille dans la barre : un épi, les récoltes et la cadence.</sub></p>
<!-- vitrine:fin -->

Widget de barre Omarchy pour le mod Minecraft **[EZfarming](https://github.com/PIWI10/EZfarming)** (ferme automatique), dans le style des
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

- [EZfarming](https://github.com/PIWI10/EZfarming) : le mod Minecraft qui écrit l'état lu par ce widget.
- [Hameçon Glass](https://github.com/PIWI10/piwi.hamecon-glass) : le même widget pour la pêche auto.

<!-- vitrine:famille:debut -->
---

<p align="center"><sub>
  <b>Omarchy Glass</b>, dans la même famille :<br>
  <a href="https://github.com/PIWI10/omarchy-deezer-glass">Deezer Glass</a> ·
  <a href="https://github.com/PIWI10/omarchy-markets-glass">Marchés Glass</a> ·
  <a href="https://github.com/PIWI10/omarchy-nordvpn-glass">NordVPN Glass</a> ·
  <a href="https://github.com/PIWI10/omarchy-containers-glass">Conteneurs Glass</a> ·
  <a href="https://github.com/PIWI10/omarchy-onepassword-glass">1Password Glass</a> ·
  <a href="https://github.com/PIWI10/omarchy-agents-tokens">Agents + jetons</a> ·
  <a href="https://github.com/PIWI10/omarchy-animated-background">Fond animé</a>
</sub></p>
<!-- vitrine:famille:fin -->
