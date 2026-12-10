# PARALLAXE — Les architectes de l'ombre

Jeu de réflexion en 3D : une seule construction doit projeter plusieurs
silhouettes à la fois (face, côté, dessus). Conçu pour Meta Quest 3 (OpenXR),
avec une version PC à la souris et au clavier.

Moteur : Godot 4.3, rendu « Compatibilité ». Les compilations (APK Quest 3,
EXE Windows) et les captures d'écran sont produites par GitHub Actions et
publiées dans l'onglet **Releases** du dépôt.

## Contenu de la version 0.6

- 50 niveaux, tous vérifiés par un solveur : « L'Éveil » (1 à 10), « L'Inversion » (11 à 20), « Le Miroir » (21 à 30), « Le Labyrinthe » (31 à 40) et « L'Infini » (41 à 50).
- Étoiles : une par niveau résolu avec le nombre minimal de coups.
- Plaques pivotantes dorées : dans certains niveaux, une pièce posée ne tourne que si elle touche une plaque.
- Fiche de test PC + Quest : voir `TESTS.md`.
- Pièces de verre : chacune ne projette pas d'ombre sur un mur précis (emblème « verre : sans FACE », etc.).
- Gravité orientable (bas, haut, gauche, droite, fond, vers soi) selon les niveaux : les pièces glissent jusqu'à un obstacle.
- Pièces : cube, duo, coin, L, T (et barre, S prêtes pour la suite).
- Poser une pièce par le haut (elle tombe), pousser les pièces posées
  (poussée en chaîne), tourner d'un quart de tour, basculer une pièce en main.
- Blocs de pierre ancrés.
- Murs de projection en temps réel : cyan = juste, gris = manquant, rouge = en trop.
- Musique d'ambiance générée, bruitages, vibrations des manettes, recentrage automatique du plateau en VR.
- Annulation, recommencement, indice (silhouette dorée), sauvegarde de la progression.

## Commandes Quest 3

| Manette | Action |
|---|---|
| Gâchette droite | poser la pièce en main / choisir une pièce posée |
| Stick droit | déplacer la pièce en main / pousser la pièce choisie |
| A / B | tourner / basculer |
| Poignée droite | pièce suivante |
| X / Y | annuler / indice |
| Poignée gauche | changer la gravité |
| Menu (gauche) | recommencer |
| Clic stick gauche | recentrer le plateau devant soi |
| Stick gauche | hauteur du plateau (haut/bas), niveau précédent/suivant |
| Gâchette gauche | niveau suivant (après réussite) |

## Commandes PC

Souris pour viser, clic gauche pour poser ou choisir, clic droit glissé pour
tourner la vue, molette pour zoomer. ZQSD / WASD / flèches pour déplacer ou
pousser, Espace pour poser, R tourner, T basculer, Tab pièce suivante,
G gravité, U ou Ctrl+Z annuler, H indice, F5 recommencer, N niveau suivant, M musique, Échap menu.

## Organisation

- `scripts/puzzle.gd` : logique pure (grille, gravité, poussées, projections).
- `scripts/niveaux.gd` : niveaux, solutions de référence et nombre minimal de coups.
- `scripts/main.gd` : décor, affichage, commandes VR et PC, captures CI.
- `shaders/cube_neon.gdshader` : blocs translucides aux arêtes néon.
- `.github/workflows/compilation.yml` : tests, captures, APK, EXE, release.
- `ci/` : scripts de compilation et clé de signature de l'APK (clé de test).
