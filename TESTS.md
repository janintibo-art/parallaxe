# Fiche de test PARALLAXE (PC + Meta Quest 3)

## 1. Récupérer le projet sur le PC

1. Installer **Godot 4.3 stable** (version standard, pas .NET) : godotengine.org, rubrique « Download » puis « Previous versions ».
2. Récupérer le dépôt privé `janintibo-art/parallaxe` :
   - avec GitHub Desktop (File > Clone repository), ou
   - sur github.com, bouton vert **Code** > **Download ZIP**, puis décompresser.
3. Lancer Godot, **Importer** > choisir `project.godot`, ouvrir le projet.
4. Appuyer sur **F5** pour jouer en mode PC (souris + clavier).

## 2. Installer le jeu sur le Quest 3

1. Activer le **mode développeur** du casque dans l'application mobile Meta Horizon
   (Appareils > le casque > Paramètres du casque > Mode développeur).
2. Brancher le casque au PC en USB-C et accepter « Autoriser le débogage USB » dans le casque.
3. Télécharger `parallaxe_quest3.apk` dans la dernière release du dépôt.
4. Installer avec **SideQuest** (glisser l'APK sur la fenêtre) ou en ligne de commande :
   `adb install -r parallaxe_quest3.apk`
5. Dans le casque : Bibliothèque > filtre **Sources inconnues** > PARALLAXE.

Astuce : avec le casque branché et SideQuest ouvert, on peut aussi tester la
version PC en VR via Quest Link, mais l'APK reste la référence.

## 3. Ce qu'il faut vérifier

### Sur PC
- [ ] Le jeu démarre, la musique se lance (M pour couper).
- [ ] Viser à la souris : le cadre blanc suit la case visée.
- [ ] Clic gauche pose la pièce ; ZQSD pousse la pièce choisie dans le bon sens.
- [ ] R, T, G, Tab, U, H, F5, N, Échap font ce qui est écrit en bas de l'écran.
- [ ] Le menu (Échap) affiche les 4 univers et se ferme avec « Reprendre ».
- [ ] La progression est conservée après avoir quitté et relancé.

### Sur le Quest 3
- [ ] Le jeu s'ouvre directement en VR (pas dans une fenêtre plate).
- [ ] Après 1 à 2 secondes, le plateau est devant soi à hauteur de taille.
- [ ] Clic du stick gauche : le plateau se recentre.
- [ ] Les gants suivent les manettes ; le laser part bien de la main droite.
- [ ] Gâchette droite, stick droit, A, B, poignées, X, Y, Menu répondent.
- [ ] La poussée au stick droit part dans la direction attendue par rapport au regard.
- [ ] Les textes (titres des murs, panneau d'infos) sont lisibles.
- [ ] L'image reste fluide, sans saccades ni inconfort.
- [ ] Le son et les vibrations fonctionnent.

## 4. Remonter les résultats

Pour chaque case qui ne va pas : ce qui s'est passé, dans quel niveau, et si
possible une photo ou une capture du casque (bouton Meta + gâchette).
