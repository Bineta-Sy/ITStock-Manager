# ITStock Manager — Projet final Virtualisation & Conteneurisation

Application web de gestion de matériel informatique. CRUD complet (créer, lister, consulter, modifier et supprimer), recherche, filtres par catégorie et état du stock, tableau de bord et alertes de stock. Les données sont sauvegardées dans PostgreSQL. Le projet est conçu pour la VM Rocky Linux fournie par l'enseignant et Minikube.

## 1. Technologies et architecture

- Frontend : HTML, CSS, JavaScript natif, servi par Nginx (2 pods).
- Backend : Java 17, Jakarta EE 10, JAX-RS, CDI, JPA/Hibernate, transactions JTA, Maven, WildFly 34.0.1 (1 pod au départ, 3 pendant le test de scaling).
- PostgreSQL 17 (1 pod, volume persistant de 1 Gi).
- Docker construit les deux images de l'application directement dans Minikube. Aucun JDK, Maven ni WildFly à installer dans Windows ou la VM : le Dockerfile multi-stage inclut les outils de build.
- Kubernetes : namespace `itstock`, Deployment, ReplicaSet, Service, Secret, ConfigMap, PVC et probes.

```mermaid
flowchart TD
  U[Navigateur Windows :8081] -->|port-forward| FS
  subgraph Cluster["Minikube — namespace itstock"]
    FS[frontend-service :80 / NodePort 30081] --> F1[Nginx pod 1]
    FS --> F2[Nginx pod 2]
    F1 -->|/api/| BS[backend-service :8080 / NodePort 30080]
    F2 -->|/api/| BS
    BS --> B[WildFly / Jakarta EE pod]
    B -->|JPA / JDBC| DS[database-service :5432 ClusterIP]
    DS --> D[(PostgreSQL)]
    D --- P[PVC 1 Gi]
    S[Secret] -.-> B
    S -.-> D
    C[ConfigMap : schéma SQL et démo] -.-> D
  end
```

Le navigateur interroge le frontend ; Nginx relaie /api/ vers le Service du backend. JAX-RS expose l'API ; le service valide les entrées et gère les transactions, le repository utilise JPA. Le pool JDBC de WildFly accède à PostgreSQL par le DNS `database-service`. La base n'est pas exposée en dehors du cluster. Le header `X-Backend-Pod` affiche le pod qui a répondu.

## 2. Prérequis et placement (Windows)

Le ZIP ne remplace pas le dépôt de cours. Conserver le dossier `02_SETUP` fourni par l'enseignant. Extraire le ZIP puis placer le dossier `ITStock-Manager` à côté de `02_SETUP` dans le dépôt de cours, par exemple :

```text
depot-du-cours/
├── 02_SETUP/
│   ├── Vagrantfile
│   └── postinstall.sh
├── 04_PROJET_FINAL/     # modèle original (à conserver)
└── ITStock-Manager/     # ce projet
    ├── backend/
    ├── frontend/
    ├── k8s/
    ├── scripts/
    ├── README.md
    └── RAPPORT.md
```

Windows : VirtualBox, Vagrant et Git (selon `02_SETUP/README.md`). Dans PowerShell, se placer dans le dossier `02_SETUP` :

```powershell
vagrant up
vagrant rsync
vagrant ssh
```

Si la VM existait mais n'a pas le provisioning du cours à jour, lancer `vagrant reload --provision` depuis Windows **avant** `vagrant ssh`. Le rsync se fait Windows → VM : modifier les fichiers côté Windows, puis resynchroniser. Les fichiers de preuves générés dans la VM ne sont pas automatiquement rapatriés sur Windows.

## 3. Démarrer Minikube (dans la VM)

```bash
ls /vagrant
cd /vagrant/ITStock-Manager
docker --version
minikube version
kubectl version --client
minikube start --driver=docker --container-runtime=docker --cpus=4 --memory=6144 --profile=minikube
kubectl config use-context minikube
minikube status
kubectl get nodes
```

Si le projet exemple du cours tourne déjà et occupe les NodePorts 30080/30081, arrêter uniquement sa publication (ne pas effacer ses données) :
```bash
kubectl get svc -A
# Seulement si les Services du modèle existent et bloquent les ports :
kubectl delete svc frontend-service backend-service -n microservice
```
Le modèle peut être republié par ses propres manifestes une fois les ports libérés.

## 4. Construire et déployer

Dans la VM, depuis `/vagrant/ITStock-Manager` :

```bash
eval "$(minikube docker-env --profile=minikube)"
docker build -t itstock-backend:1.0 ./backend
docker build -t itstock-frontend:1.0 ./frontend
docker images | grep itstock

kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/
kubectl rollout status deployment/database -n itstock --timeout=600s
kubectl rollout status deployment/backend -n itstock --timeout=600s
kubectl rollout status deployment/frontend -n itstock --timeout=300s
kubectl get all,pvc,secret -n itstock
```

Le premier build télécharge les images Maven, WildFly, Nginx, ainsi que les dépendances Maven et le pilote JDBC. Une connexion Internet et un espace disque suffisant sont nécessaires. Le Docker interne de Minikube doit être sélectionné dans **le même terminal**.

Alternative automatisée (construit, déploie dans l'ordre puis redémarre les deployments applicatifs pour recharger les images) :

```bash
bash scripts/deploy.sh
```

Résultat attendu : 1 pod PostgreSQL, 1 pod backend, 2 pods frontend, tous Running et Ready ; le PVC `database-pvc` est Bound. L'init container du backend attend que la table existe. La ConfigMap initialise la base avec six références de démonstration **seulement à la première création du volume**.

## 5. Consulter et tester

### Terminal VM

```bash
IP=$(minikube ip)
curl "http://$IP:30080/api/health"
curl "http://$IP:30081/api/equipments"
bash scripts/smoke-test.sh
```

Le health retourne `{"status":"UP","database":"UP"}` (ordre des champs éventuellement différent). Le script vérifie le frontend, l'API via le proxy, la base, les quatre opérations CRUD, la validation d'une quantité négative et le code 404 après suppression. Il crée puis supprime une référence temporaire identifiable. Rapport : `rapports/tests.txt`.

### Navigateur Windows

Dans **un terminal VM**, exécuter :

```bash
kubectl port-forward --address 0.0.0.0 -n itstock svc/frontend-service 8081:80
```

Ouvrir http://192.168.56.11:8081 dans Windows ; cette IP est celle de la VM du cours, pas celle de Minikube. Laisser le terminal de port-forward actif. Si besoin, vérifier le port ouvert dans la VM :
```bash
sudo firewall-cmd --list-ports
# Seulement si 8081/tcp est absent :
sudo firewall-cmd --add-port=8081/tcp --permanent
sudo firewall-cmd --reload
```

Créer un équipement, le modifier, rechercher sa référence, filtrer ses stocks, puis le supprimer. Le nom du pod backend qui a répondu s'affiche en bas de page. Faire des captures de la page, d'un formulaire et d'un équipement modifié.

Les commandes et scripts restants doivent être exécutés dans **un deuxième terminal SSH** pour ne pas interrompre le port-forward.

### Voir les vraies données dans PostgreSQL

```bash
kubectl exec -n itstock deploy/database -- sh -ec 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT id,name,category,quantity,min_stock,location FROM equipments ORDER BY id;"'
```

## 6. Prouver la persistance

```bash
bash scripts/persistence-test.sh
cat rapports/persistance.txt
```

Le script crée une référence temporaire, récupère ses valeurs, supprime **uniquement** le pod PostgreSQL, attend la création du nouveau pod et vérifie que la même référence a toujours la même quantité. Il montre les noms différents des pods et le PVC, puis supprime la référence de test.
Le Deployment recrée le pod qui remonte le même volume. Pendant le redémarrage, la readiness du backend peut temporairement échouer : aucun trafic ne doit lui être envoyé s'il n'est pas prêt. Ne jamais supprimer le PVC pendant ce test.

## 7. Prouver la mise à l'échelle

```bash
bash scripts/scale-test.sh
cat rapports/scaling.txt
```

Le script passe le backend de 1 à 3 répliques, affiche Deployment / ReplicaSet / pods et EndpointSlices, interroge plusieurs fois le Service via NodePort et compte les valeurs distinctes de `X-Backend-Pod`. Il supprime ensuite un des pods et vérifie son remplacement automatique, redescend à 1 et restaure le nombre initial. Les requêtes ne sont pas obligatoirement distribuées de façon uniforme.

Commandes de démonstration manuelle (optionnelles, dans la VM) :

```bash
kubectl scale deployment backend --replicas=3 -n itstock
kubectl rollout status deployment/backend -n itstock --timeout=420s
kubectl get deploy,rs,pods -n itstock -l app=backend -o wide
IP=$(minikube ip)
for i in {1..20}; do curl -fsS -D - -o /dev/null "http://$IP:30080/api/health" | grep -i x-backend-pod; done
kubectl scale deployment backend --replicas=1 -n itstock
```

Le backend est sans état : les données se trouvent dans PostgreSQL. Ne pas augmenter le nombre de pods PostgreSQL de cette manière, car un seul volume et aucune réplication de base ne sont configurés.

## 8. API REST et base de données

| Méthode | Route | Succès |
|---|---|---|
| GET | /api/health | 200 si base et table accessibles ; 503 sinon |
| GET | /api/equipments | 200 + liste |
| GET | /api/equipments/{id} | 200 + équipement, 404 si absent |
| POST | /api/equipments | 201 + équipement créé et Location |
| PUT | /api/equipments/{id} | 200 + équipement modifié, 404 si absent |
| DELETE | /api/equipments/{id} | 204, 404 si absent |

Corps JSON pour POST/PUT :

```json
{
  "name": "Écran Lenovo",
  "category": "Écran",
  "quantity": 10,
  "minStock": 3,
  "location": "Salle A102",
  "description": "24 pouces"
}
```

Les champs requis sont name, category, quantity, minStock et location ; description est facultative. Les quantités sont des entiers de 0 à 1 000 000. Le seuil est atteint quand la quantité positive est inférieure ou égale à minStock ; une quantité nulle est comptée séparément comme une rupture. Le backend retourne 400 pour une entrée métier invalide.

Table `equipments` : id BIGSERIAL, name VARCHAR(120), category VARCHAR(60), quantity INTEGER, min_stock INTEGER, location VARCHAR(120), description VARCHAR(1000), created_at TIMESTAMPTZ. L'entité JPA utilise les colonnes définies par le SQL d'initialisation. La base applique aussi des contraintes de quantités valides.

## 9. Diagnostic / modification

```bash
kubectl get pods -n itstock
kubectl get events -n itstock --sort-by=.lastTimestamp
kubectl describe pod -n itstock -l app=backend
kubectl logs -n itstock deployment/backend --tail=100
kubectl logs -n itstock deployment/backend -c wait-for-database
kubectl logs -n itstock deployment/database --tail=100
kubectl logs -n itstock deployment/frontend --tail=100
```

- `ErrImageNeverPull` : refaire les builds dans le Docker de Minikube, puis redémarrer les deployments.
- `Init:0/1` : vérifier la base, son Service, le PVC et le log du conteneur d'attente.
- `ImagePullBackOff` : vérifier la connexion Internet et les registres d'images.
- `Pending` : vérifier les ressources de la VM et le stockage.
- `503` : vérifier le health du backend et PostgreSQL.
- `port is already allocated` / NodePort déjà attribué : identifier le Service du modèle qui utilise ces ports.
- `ERR_CONNECTION_TIMED_OUT` : vérifier le port-forward et le pare-feu de la VM.
- Après modification côté Windows, faire `vagrant rsync`, puis dans la VM `bash scripts/deploy.sh`.

Le projet de cours utilise des identifiants de démonstration dans le Secret YAML (pas dans le code Java), sans authentification ni TLS. Cette configuration est réservée à l'environnement pédagogique local ; un vrai déploiement nécessite gestion externe des secrets, identifiants à privilèges limités, authentification, autorisation, TLS et durcissement réseau.

## 10. Préparer le rendu

Remplir `RAPPORT.md` avec les **résultats réels** de la VM et les captures, puis exporter éventuellement en PDF. Conserver les rapports de tests. Pour copier les sorties depuis la VM sans synchronisation inverse, les afficher au terminal et les copier, ou produire une archive et la récupérer via SSH/SCP depuis Windows (voir `vagrant ssh-config`). Ne jamais inclure les secrets réels.

Arrêter le port-forward avec Ctrl+C ; pour mettre le cluster en pause sans supprimer les objets, `minikube stop`.

**Nettoyage destructif uniquement après le rendu** : `kubectl delete namespace itstock` supprime aussi son PVC et peut détruire les données. Ne pas exécuter pour prouver la persistance.

## Références techniques

- [WildFly container images](https://docs.wildfly.org/wildfly-container/)
- [Jakarta EE et WildFly sur Kubernetes, Eclipse Foundation](https://www.eclipse.org/community/eclipse_newsletter/2020/november/3.php)
- [Deployments Kubernetes](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [Services Kubernetes](https://kubernetes.io/docs/concepts/services-networking/service/)
- [Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
