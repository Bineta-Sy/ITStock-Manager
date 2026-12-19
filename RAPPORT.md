# ITStock Manager
## Rapport de projet final — Virtualisation & Conteneurisation

**Membres du groupe :** [à compléter]  
**Formation :** [à compléter]  
**Date :** [à compléter]

> Document de travail : les preuves d'exécution et les conclusions factuelles doivent être complétées après les tests dans la VM du cours. Aucun résultat n'est présumé acquis.

### Introduction et objectif

L'objectif de ce projet est de concevoir une application web de gestion d'inventaire informatique et de l'orchestrer à l'aide de Kubernetes. L'application répond à un besoin simple en entreprise : connaître le matériel disponible, sa localisation et son niveau de stock. Elle permet de créer, consulter, modifier et supprimer des références, et facilite le suivi grâce à la recherche, aux filtres et aux indicateurs de stock faible ou en rupture.

### Architecture de la solution

L'application est organisée en trois composants indépendants. Le frontend Nginx présente l'interface et transmet les appels API. Le backend Java EE expose une API REST et applique les règles métier. PostgreSQL conserve les données sur un volume persistant. Les composants communiquent par des Services Kubernetes, dont les noms DNS restent stables lorsque les pods sont remplacés.

```mermaid
flowchart TD
  U[Navigateur Windows] -->|8081 : port-forward| FS[Service frontend]
  subgraph K[Cluster Kubernetes – Minikube]
    FS --> F1[Nginx 1]
    FS --> F2[Nginx 2]
    F1 -->|/api/| BS[Service backend]
    F2 -->|/api/| BS
    BS --> B[WildFly / Jakarta EE]
    B -->|JDBC| DS[Service interne PostgreSQL]
    DS --> D[(PostgreSQL)]
    D --- V[PVC 1 Gi]
    S[Secret] -.-> B
    S -.-> D
    C[ConfigMap SQL] -.-> D
  end
```

### Choix techniques et modèle de données

Java 17 et Jakarta EE 10 ont été retenus pour séparer les responsabilités : les resources JAX-RS exposent les routes HTTP, la couche service valide les entrées et délimite les transactions, le repository s'occupe de la persistance grâce à JPA, et l'entité Equipment représente le modèle relationnel. Maven construit l'archive WAR, puis WildFly l'exécute. Le frontend HTML, CSS et JavaScript permet de se concentrer sur les échanges REST et sur l'orchestration plutôt que sur un framework supplémentaire.

PostgreSQL stocke une table equipments contenant l'identifiant, le nom, la catégorie, la quantité, le seuil minimal, l'emplacement, la description et la date de création. Les contraintes SQL et les contrôles métier garantissent notamment l'absence de quantités négatives. Au démarrage, une ConfigMap initialise cette table et six données de démonstration si le volume est neuf.

### Ressources Kubernetes

Le namespace itstock regroupe les ressources spécifiques au projet. Les Deployments et leurs ReplicaSets maintiennent le nombre de pods demandé. Deux pods frontend et un pod backend sont utilisés au départ, avec un seul pod PostgreSQL. Les Services NodePort permettent les tests du frontend et du backend, alors que le Service ClusterIP de PostgreSQL maintient son accès à l'intérieur du cluster.

Les identifiants de la base sont injectés depuis un Secret et ne sont pas codés dans les classes Java. Le PersistentVolumeClaim de 1 Gi permet de remonter le volume d'une base dont le pod a été recréé. Une readinessProbe sur /api/health garantit que seuls les pods backend capables d'accéder à la base reçoivent du trafic. Un init container attend la disponibilité du schéma avant le lancement de WildFly. La startupProbe laisse à WildFly le temps de démarrer.

### Preuves de fonctionnement (à compléter dans la VM)

**Environnement et déploiement.** Insérer les captures de minikube status, docker images et kubectl get all,pvc,secret -n itstock. Noter les versions exactes, le nombre de pods Ready et l'état du PVC.

[Capture 1 — environnement / images]  
[Capture 2 — ressources Kubernetes]

**Application et tests CRUD.** Expliquer les actions réalisées sur l'interface. Insérer les captures du tableau de bord, de l'ajout et de la modification d'une référence. Ajouter les résultats de smoke-test.sh et une capture de la table PostgreSQL.

[Capture 3 — interface]  
[Capture 4 — formulaire et enregistrement]  
[Capture 5 — résultats CRUD]  
[Capture 6 — données en base]  

Résultat réel : [à compléter ; joindre rapports/tests.txt].

**Persistance.** Décrire la création d'une référence, la suppression du pod PostgreSQL, le nom du nouveau pod et la comparaison de la référence avant/après. Préciser si le PVC est resté Bound et si la quantité a été conservée.

[Capture 7 — avant/après suppression]  

| Indicateur | Avant | Après |
|---|---|---|
| Nom du pod database | [à compléter] | [à compléter] |
| ID de l'équipement temporaire | [à compléter] | [à compléter] |
| Quantité | [à compléter] | [à compléter] |
| État du PVC | [à compléter] | [à compléter] |

Résultat réel : [à compléter ; joindre rapports/persistance.txt].

**Mise à l'échelle et résilience.** Exécuter scale-test.sh. Expliquer le changement de replicas au niveau du Deployment, le maintien de la cible par le ReplicaSet, l'ajout/retrait d'Endpoints prêts et la répartition des requêtes. Le header X-Backend-Pod permet d'identifier le pod qui a traité chaque requête.

| Phase | Réplicas demandés | Pods prêts constatés |
|---|---:|---|
| Initiale | 1 | [à compléter] |
| Scaling | 3 | [à compléter] |
| Après suppression d'un pod | 3 | [à compléter] |
| Réduction | 1 | [à compléter] |

[Capture 8 — scaling et pods]  
[Capture 9 — répartition des requêtes et recréation]

Résultat réel : [à compléter ; joindre rapports/scaling.txt].

### Difficultés et limites

[Décrire les difficultés effectivement rencontrées, les diagnostics et les solutions appliquées. Indiquer pourquoi et comment l'application a été adaptée à l'environnement du cours.]

Ce projet est une démonstration locale. Il n'intègre pas encore d'authentification, de gestion fine des permissions, de TLS, de versionnement des migrations de base ou de haute disponibilité PostgreSQL. Pour un déploiement en entreprise, ces éléments ainsi qu'une gestion sécurisée des secrets, des sauvegardes testées et une supervision seraient nécessaires.

### Conclusion

[Conclure en fonction des résultats obtenus : fonctionnalités effectivement vérifiées, rôle de Kubernetes, persistance, scaling et résilience. Ne pas déclarer de réussite avant la validation des tests.]

### Références

- Documentation du modèle fourni par l'enseignant.
- Documentation WildFly : https://docs.wildfly.org/wildfly-container/
- Documentation Kubernetes : https://kubernetes.io/docs/concepts/
- Documentation Jakarta EE : https://jakarta.ee/specifications/
