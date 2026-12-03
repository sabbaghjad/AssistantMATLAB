# Consignes pour AssistantMATLAB

Lire [CONTEXTE_PROJET.md](CONTEXTE_PROJET.md) et [CHANGELOG.md](CHANGELOG.md) avant les modifications. Le code et les tests décrivent le comportement actuel. Les notes dans `docs/` documentent aussi des objectifs historiques ou futurs.

## Exigences permanentes

- Application pédagogique en français pour ELE-265, sous MATLAB R2026a, utilisable entièrement hors ligne avec MATLAB et les toolboxes locales. Conserver la saisie libre, les opérations existantes, la copie des résultats, les différentes branches, les graphiques et leurs contrôles.
- Conserver les démarches existantes pendant toute optimisation du moteur. Préserver chaque étape, son ordre, son titre, ses explications, la propriété du cours, ses substitutions, ses équations intermédiaires, ses conditions de validité et la présentation de la réponse. Les extraits du cours fixent la méthode et la notation lorsque l’énoncé l’exige. Développer des règles générales, applicables aussi aux variantes des exercices.
- Conserver l’interface visuelle actuelle pendant les travaux de performance. Une évolution UI/UX se fait dans une tâche dédiée avec des vérifications d’interface et de démarches.
- Utiliser les données de l’énoncé et les hypothèses explicites. Conserver les paramètres libres sous forme symbolique. Une valeur de tracé via `trace=` sert au tracé. Une valeur via `param=` fait partie du calcul. Restituer les branches compatibles lorsque plusieurs supports ou régions de convergence sont possibles.

## Exactitude et affichage

- Traiter les régions de convergence, causalité, stabilité, frontières, annulations et multiplicités avec une méthode mathématiquement fiable. Couvrir les pôles simples, multiples et complexes, les cas presque dégénérés et les pôles près du cercle unité ou de l’axe imaginaire.
- Conserver les fractions rationnelles simples exactes, par exemple 1/2, 1/3, 3/4 et 5/7. Afficher les coefficients irrationnels en décimal avec une précision suffisante quand c’est pertinent, en indiquant les approximations là où la démarche l’exige. Conserver π, les exponentielles, les fonctions trigonométriques et les expressions à variables ou paramètres selon leur sens mathématique.
- Arrondir au formatage uniquement. Interdire la présentation d’un résultat flottant comme une fraction exacte par rationalisation heuristique. Garder les données internes à la précision nécessaire. Un arrondi de borne doit préserver l’information requise pour distinguer les régions et décider la stabilité.
- Séparer autant que possible résolution, construction de la démarche, écriture LaTeX et échantillonnage. Une voie numérique ou hybride est appropriée si elle préserve l’équivalence, le rendu attendu et les décisions exactes. Prévoir une voie symbolique pour les problèmes à paramètres, les cas mal conditionnés et les calculs insuffisamment certifiés.

## Développement et validation

- La campagne actuelle de performance est clôturée. Développer sur le bureau et récupérer les versions publiées depuis GitHub sur le portable. Conserver les gains déjà acquis. Observer la copie de travail et l’état distant avant d’éditer ou de publier.
- Conserver un instantané avant toute nouvelle optimisation. Comparer les mêmes saisies, options de tracé, version MATLAB et périmètres. Isoler démarrage, calcul avec démarche, échantillonnage, dessin, changements d’onglet ou de composante. Faire des sessions indépendantes avec ordre alterné ou inversé et garder les mesures individuelles.
- Utiliser `timeit` pour le calcul isolé, `tic/toc` pour les parcours UI, et le Profiler pour localiser les appels et établir les causes. Désactiver le Profiler pendant le chronométrage principal. Rapporter gains, régressions et variabilité. La variation de mémoire du processus ne mesure pas son pic.
- Lancer MATLAB Unit Testing et comparer les données de rendu avant/après. Vérifier le texte des réponses et des démarches, la logique de filtrage des régions, les séries tracées et leur tolérance selon le problème. Compléter par un test ciblé lorsqu’un calcul ou une frontière peut régresser.
- ELE265_Interface est l’application de référence d’un ami. Consultation et exécution à des fins d’analyse uniquement. Garder ses fichiers intacts et adapter seulement les idées compatibles avec les démarches d’AssistantMATLAB.
