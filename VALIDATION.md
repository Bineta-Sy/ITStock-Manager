# État de validation avant livraison

Contrôles effectués hors de la VM du cours :
- syntaxe Bash des scripts : vérifiée ;
- syntaxe JavaScript : vérifiée ;
- lecture YAML des manifestes et cohérence des labels/selectors : vérifiées ;
- lecture XML du POM, de la configuration de persistance et des descripteurs : vérifiée.

Non exécutés dans cet environnement : compilation Maven, build Docker, démarrage de WildFly, tests API/PostgreSQL, déploiement Minikube et tests visuels navigateur (outils d'exécution ou dépendances indisponibles). Les tests fournis doivent être lancés dans la VM du cours avant de conclure à la réussite du projet. Les sorties et captures du rapport sont donc à compléter avec ces résultats réels.
