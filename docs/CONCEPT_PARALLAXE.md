# PARALLAXE — Les architectes de l’ombre

Dossier de conception • Version 1 • 10 décembre 2026
Jeu de réflexion en 3D, VR (Meta Quest 3) et adaptation PC envisagée.

## 1. Le concept
Une seule construction, plusieurs silhouettes à reproduire simultanément. PARALLAXE associe la logique de déplacement de Sokoban, l’assemblage de pièces géométriques de Tetris et la résolution de puzzles par projections orthogonales. Le joueur dispose de blocs sur une grille tridimensionnelle. Il doit les déplacer, les empiler, les faire pivoter et parfois modifier la gravité pour que leurs projections correspondent aux silhouettes imposées. Ce qui paraît correct de face peut être incorrect de côté. La réflexion spatiale est au cœur du jeu. L’originalité recherchée repose sur la combinaison de ces mécaniques, sans prétendre qu’aucun jeu existant ne les emploie.

## 2. Histoire et ambiance
Dans un monde de ruines suspendues au-dessus des nuages, les anciens architectes ont bâti un réseau de portails alimentés par la lumière. Une catastrophe a désaligné les structures qui permettaient de les ouvrir. Le joueur incarne le dernier architecte capable de rétablir les projections. Chaque énigme résolue rallume un fragment du monde et ouvre la voie vers une nouvelle plateforme. L’histoire est racontée par les environnements, les changements de lumière et de courts messages, sans interrompre la réflexion.

## 3. Boucle de jeu
1. Observer la grille, les pièces disponibles et les silhouettes cibles.
2. Déposer les nouvelles pièces sur les cases autorisées.
3. Pousser les pièces déjà placées, comme dans Sokoban, sans les tirer librement.
4. Utiliser les cases pivotantes ou les mécanismes de gravité lorsque le niveau le permet.
5. Observer en temps réel les projections de face, de côté et, selon le niveau, du dessus.
6. Ajuster les pièces jusqu’à faire coïncider exactement toutes les projections.
7. Ouvrir le portail et passer au niveau suivant.

Pas de chronomètre obligatoire. Annulation des actions, recommencement instantané et indices progressifs. Un score facultatif récompense les solutions économes en déplacements.

## 4. Règles des pièces
- Pièces simples : cubes et assemblages rigides de plusieurs cubes (L, T, barre, escalier, formes 3D).
- Déplacements : pas discrets sur une grille, collision avec les murs et les autres pièces. Une poussée est refusée si la destination n'est pas libre.
- Rotation : par quarts de tour aux endroits autorisés, avec aperçu de la position finale.
- Gravité : changement de direction sur certains plateaux ; les pièces non ancrées glissent jusqu’à un obstacle. Les projections sont vérifiées après stabilisation.
- Blocs spéciaux (progression ultérieure) : fixes, magnétiques, transparents à certaines lumières et réfléchissants.
- Les silhouettes sont évaluées à partir de la grille logique, indépendamment du rendu des ombres. Aucun pixel parasite ne doit empêcher une solution correcte.

### Exemple d’énigme simple
Sur une grille de 3 × 3 × 3, avec x horizontal, y vertical et z en profondeur, quatre cubes occupent les positions (0,0,0), (1,0,0), (1,0,1), (1,1,1). Les trois projections cibles, sur une grille 2 × 2, sont ci-dessous (# = occupé, . = vide) :

```text
Face (x,y)    Côté (z,y)    Dessus (x,z)
.#            .#            .#
##            ##            ##
```

La rangée supérieure des vues de face et de côté représente y=1 ; celle de la vue du dessus représente z=1. Les autres cases de la grille doivent rester vides dans les projections. Cette configuration est une solution possible, pas nécessairement unique. Toutes les pièces sont soutenues sous une gravité dirigée vers le bas.

## 5. Progression
| Univers | Nouvelles mécaniques |
|---|---|
| L’Éveil | Cubes simples, une puis deux projections, poussées |
| Le Miroir | Trois projections, transparence sélective et réflexion |
| L’Inversion | Gravité directionnelle et plateformes pivotantes |
| Le Labyrinthe | Obstacles, blocs ancrés, passages étroits |
| L’Infini | Combinaison des mécaniques, grandes constructions |

Chaque univers introduit sa règle par un petit niveau guidé avant de la combiner aux précédentes. Les niveaux doivent être vérifiés par un solveur ou une solution de référence. Les blocages doivent pouvoir être annulés.

## 6. Direction artistique
Ruines futuristes flottantes, ciel lumineux, pierre sombre et matériaux mats, blocs translucides aux contours néon cyan, violet et or. Portails circulaires et motifs géométriques. Les cibles sont lisibles sur de grandes parois et le retour de validation combine couleur, symbole et son. Interface peu chargée, intégrée au décor. Musique électronique atmosphérique et bruitages doux et satisfaisants.

Les quatre images PNG fournies sont les références artistiques du projet, en résolution d'origine. Elles représentent le jeu souhaité, pas des captures d’un programme fonctionnel. Certains détails des maquettes (texte anglais, commandes, silhouettes) sont illustratifs : les règles de ce dossier priment lors du développement.

## 7. Confort et interactions VR
- Vue immersive à la première personne, plateau accessible à hauteur réglable, mode assis ou debout.
- Manettes : viser/sélectionner, saisir les pièces disponibles, pousser les pièces placées, actionner les mécanismes.
- Suivi des mains envisageable après validation des manettes.
- Aperçu fantôme, accrochage à la grille, retour visuel et haptique.
- Rotation du plateau sans rotation forcée de la caméra ; téléportation et rotation par crans si déplacement nécessaire.
- Les commandes finales restent à tester sur Quest 3. Une adaptation PC pourrait employer souris et clavier avec caméra orbitale.

## 8. Proposition technique (à valider)
Godot 4 et OpenXR pour Quest 3 ; export Windows PC envisageable. Séparer logique de puzzle et affichage : état des cellules, pièces rigides, collisions, historique, validation des projections, gestion des niveaux et sauvegardes. Calculer les projections en parcourant les cellules occupées sur les trois axes, plutôt que de dépendre d’ombres dynamiques coûteuses. Pour les effets spéciaux, étendre les règles de projection explicitement. Utiliser des matériaux partagés, des éclairages précalculés, peu de transparences superposées, des effets simples et des éléments de décor instanciés. Viser une fréquence stable compatible avec le mode d’affichage choisi sur Quest 3, à vérifier sur appareil réel.

## 9. Première version jouable proposée
- Un environnement de démonstration et dix niveaux progressifs créés à la main.
- Grille 3D, cubes et quelques pièces composées.
- Déplacement, rotation autorisée et projections de face, de côté et du dessus.
- Validation, annulation, recommencement, menu de niveaux, sauvegarde de progression.
- Contrôles VR et test de confort sur Quest 3.
- Puis ajouter la gravité, les blocs spéciaux, les univers et éventuellement un éditeur de niveaux.

## 10. Inventaire des visuels
- images/01_gameplay_premier_niveau.png : première vue de gameplay immersive.
- images/02_gameplay_niveau_avance.png : plateau pivotant et mécanismes avancés.
- images/03_logo_parallaxe.png : identité visuelle et titre.
- images/04_icone_parallaxe.png : icône carrée pour l’application.

## 11. État du projet
Concept créatif et direction artistique uniquement ; aucun code, APK ou EXE n’est inclus. Les règles détaillées, la narration, le nombre de niveaux et les choix techniques sont des propositions de conception modifiables. La disponibilité commerciale du nom PARALLAXE n’a pas été vérifiée.
