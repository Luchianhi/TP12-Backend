# Lab 12 – Étude comparative des performances et des architectures backend avec Spring Boot, Express.js et Laravel

> **Module :** M10 – Développement Backend avec Java, Node.js et PHP
> **Master :** IAIDDWM – Semestre 2
> **Objet :** comparer trois API REST identiques (`/api/products`) branchées sur la même base MySQL, sous une charge croissante (10 → 200 utilisateurs) mesurée avec Apache JMeter et `docker stats`.

---

## Sommaire

- [Objectifs](#objectifs)
- [Architecture](#architecture)
- [Protocole expérimental](#protocole-expérimental)
- [Environnement de test](#environnement-de-test)
- [Démarrage rapide](#démarrage-rapide)
- [Structure du dépôt](#structure-du-dépôt)
- [Résultats](#résultats)
  - [1. Environnement](#1-environnement)
  - [2. Déploiement des API](#2-déploiement-des-api)
  - [3. Tests fonctionnels](#3-tests-fonctionnels)
  - [4. Tests de charge JMeter](#4-tests-de-charge-jmeter)
  - [5. Métriques système](#5-métriques-système)
  - [6. Résultats comparatifs](#6-résultats-comparatifs)
- [Analyse critique](#analyse-critique)
- [Conclusion](#conclusion)

---

## Objectifs

- Comparer les **performances**, la **consommation de ressources** et la **maintenabilité** de trois frameworks backend.
- Mettre en place un **protocole expérimental rigoureux** : environnements isolés, scénarios de charge, collecte et analyse de métriques, rapport comparatif.

**Stack :** Docker Compose · MySQL 8.0 · Spring Boot 3.4 (Java 21) · Express.js 4 (Node 20) · Laravel 12 (PHP 8.2) · Apache JMeter 5.6.3 · Postman.

---

## Architecture

```text
 Machine hôte                 Docker Compose
 ────────────                 ─────────────────────────────────────────────────────────
                     :8080    spring_app   Spring Boot · JPA · pool Hikari 10 ──┐
 Postman / JMeter ── :3000 ── express_app  Express · mysql2 · pool 10 ──────────┼──► mysql_lab :3306
                     :8000    laravel_app  Laravel · Eloquent · artisan serve ──┘    base products_db
                                                                                     table products
                              Limites par API : 0.5 CPU · 512 Mo de RAM
```

Les trois API exposent exactement le même contrat :

| Méthode | Route | Réponse |
|---|---|---|
| `GET` | `/api/products` | `200` – tableau JSON des produits |
| `GET` | `/api/products/{id}` | `200` – un produit · `404` si absent |
| `POST` | `/api/products` | `201` – produit créé (`{"name": "...", "price": 12.34}`) |
| `PUT` | `/api/products/{id}` | `200` – produit modifié · `404` si absent |
| `DELETE` | `/api/products/{id}` | `204` – supprimé · `404` si absent |

Format d'un produit : `{"id": 1, "name": "Produit A", "price": 10.99, "created_at": "..."}`.

---

## Protocole expérimental

1. Même base MySQL et mêmes données (3 produits) pour les trois API.
2. Mêmes limites de ressources par conteneur (`0.5` CPU, `512M`).
3. Même contrat REST et même taille de pool de connexions (10) pour Spring Boot et Express.
4. Base réinitialisée avant chaque scénario (`scripts/reset_db`), API vérifiée avant chaque mesure, JVM Spring « chauffée » par un passage de `scripts/test_api`.
5. Charge croissante, une API à la fois, JMeter en mode non graphique :

| Scénario | Utilisateurs | Ramp-up | Durée | Requêtes | Critère de l'énoncé |
|---|---|---|---|---|---|
| Étapes 11-12 | 10 | 5 s | 60 s | `GET /api/products` + `POST /api/products` | moyenne < 200 ms, aucune 5xx |
| Étapes 13-14 | 50 | 10 s | 120 s | `GET` + `PUT /api/products/1` | < 300 ms, erreurs < 1 % |
| Étapes 15-16 | 100 | 15 s | 180 s | `GET` + `DELETE /api/products/1` | comportement quand la concurrence double |
| Étapes 17-18 | 200 | 20 s | 240 s | `GET` + `POST` (charge élevée) | < 500 ms, erreurs < 2 % |

---

## Environnement de test

| Élément | Version / réglage |
|---|---|
| Système hôte | Windows · Docker Desktop (moteur WSL 2) |
| Docker / Compose | Docker 29.9.3 · Docker Compose v5.7.0 |
| JDK (build Maven) | 27 (code compilé en Java 21 ; conteneur `eclipse-temurin:21`) |
| Node.js (hôte) | 24.14 (conteneur `node:20-alpine`) |
| Apache JMeter | 5.6.3, exécuté avec un **JDK 21** |

**Écarts et ajustements par rapport à l'énoncé** (aucune étape modifiée, seulement l'environnement) :

- **JMeter sur JDK 21 :** l'API `java.applet` a été retirée du JDK 26 et l'interface graphique de JMeter 5.6.3 en dépend. JMeter est donc lancé avec un JDK 21 (`bin/setenv.bat`).
- **Ports libérés :** le service Windows `MySQL80` (port 3306) et un conteneur Adminer (port 8080) ont été arrêtés pendant le lab.
- **Machine isolée :** les autres conteneurs Docker de la machine ont été arrêtés pendant les mesures pour ne pas fausser le CPU disponible.
- **Dockerfile Laravel :** `pdo_mysql` installé, Composer copié depuis `composer:2`, `migrate` lancé au démarrage, et `.env` généré depuis `.env.example` au build (aucune clé `APP_KEY` dans le dépôt).
- **`docker-compose.yml` :** le healthcheck MySQL de l'étape 3 est conservé, et les API attendent `service_healthy`.

---

## Démarrage rapide

Prérequis : Docker Desktop, JDK 21 ou plus, Node.js 20 ou plus, Apache JMeter 5.6.3 (lancé avec un Java ≤ 25).

```powershell
# 1. Base MySQL + données de test (étapes 3 et 4)
docker compose -f docker-compose.mysql.yml up -d
Get-Content scripts\init.sql -Raw | docker exec -i mysql_lab mysql -uroot -proot products_db

# 2. Jar Spring Boot (étape 6), puis les 4 conteneurs (étape 5)
cd springboot; .\mvnw.cmd clean package -DskipTests; cd ..
docker compose up -d --build

# 3. Vérification fonctionnelle des 3 API (étape 9) – attendre ~30 s le démarrage de Spring
.\scripts\test_api.ps1

# 4. Tests de charge : 4 scénarios x 3 API, environ 30 min (étapes 10 à 20)
.\scripts\run_scenarios.ps1
```

Sous Bash : `bash scripts/test_api.sh` et `bash scripts/run_scenarios.sh`. Les mesures sont écrites dans `results/` et les rapports HTML dans `reports/` (non versionnés).

---

## Structure du dépôt

```text
lab12/
├── springboot/                # API Spring Boot (Java 21) – port 8080
├── express/                   # API Express.js (Node 20) – port 3000
├── laravel/                   # API Laravel 12 (PHP 8.2) – port 8000
├── docker-compose.yml         # MySQL + 3 API (étape 5)
├── docker-compose.mysql.yml   # MySQL seul (étape 3)
├── jmeter/
│   ├── testplan.jmx           # plan de base (étape 10)
│   ├── scenarios/             # un plan par scénario (étapes 11 à 18)
│   └── snippets/              # extraits XML de l'énoncé
├── scripts/
│   ├── init.sql               # table products + 3 produits (étape 4)
│   ├── reset_db.sh / .ps1     # réinitialisation de la base
│   ├── test_api.sh / .ps1     # test CRUD des 3 API
│   └── run_scenarios.sh / .ps1  # enchaînement des tests JMeter
├── captures/resultats/        # captures affichées ci-dessous
└── README.md
```

---

## Résultats

### 1. Environnement

**Outils installés**

![Versions des outils](captures/resultats/etape00_versions.png)

**Arborescence du projet**

![Arborescence lab12](captures/resultats/etape02_arborescence.png)

**MySQL démarré et healthy**

![docker ps – mysql_lab healthy](captures/resultats/etape03_mysql_healthy.png)

**Données de test : 3 produits**

![SELECT * FROM products](captures/resultats/etape04_init_sql.png)

**Les 4 conteneurs démarrés**

![docker compose ps](captures/resultats/etape05_compose_ps.png)

### 2. Déploiement des API

**Spring Boot – build Maven et API sur le port 8080**

![Build Maven – BUILD SUCCESS](captures/resultats/etape06_maven_build.png)

![GET localhost:8080/api/products](captures/resultats/etape06_spring_get.png)

**Express.js – dépendances et API sur le port 3000**

![npm install](captures/resultats/etape07_npm_install.png)

![GET localhost:3000/api/products](captures/resultats/etape07_express_get.png)

**Laravel – migrations et API sur le port 8000**

![docker logs laravel_app](captures/resultats/etape08_laravel_logs.png)

![GET localhost:8000/api/products](captures/resultats/etape08_laravel_get.png)

### 3. Tests fonctionnels

**Postman : GET /api/products sur les trois API**

| Spring Boot (8080) | Express.js (3000) | Laravel (8000) |
|---|---|---|
| ![Postman Spring Boot](captures/resultats/etape09_postman_spring.png) | ![Postman Express](captures/resultats/etape09_postman_express.png) | ![Postman Laravel](captures/resultats/etape09_postman_laravel.png) |

**Contrat CRUD complet** (`scripts/test_api.ps1` : GET, GET/{id}, POST, PUT, DELETE, 404)

![test_api – 6/6 OK sur les 3 API](captures/resultats/etape09_test_api.png)

### 4. Tests de charge JMeter

**Plan de base**

![Plan JMeter de base](captures/resultats/etape10_jmeter_plan.png)

#### 4.1 Scénario 10 utilisateurs – GET + POST

| Thread Group | Sampler POST |
|---|---|
| ![Thread Group 10 utilisateurs](captures/resultats/etape11_threadgroup_10.png) | ![Sampler POST](captures/resultats/etape12_sampler_post.png) |

| Spring Boot | Express.js | Laravel |
|---|---|---|
| ![Résultats Spring 10](captures/resultats/etape12_resultats_spring.png) | ![Résultats Express 10](captures/resultats/etape12_resultats_express.png) | ![Résultats Laravel 10](captures/resultats/etape12_resultats_laravel.png) |

#### 4.2 Scénario 50 utilisateurs – GET + PUT

| Thread Group | Sampler PUT |
|---|---|
| ![Thread Group 50 utilisateurs](captures/resultats/etape13_threadgroup_50.png) | ![Sampler PUT](captures/resultats/etape14_sampler_put.png) |

| Spring Boot | Express.js | Laravel |
|---|---|---|
| ![Résultats Spring 50](captures/resultats/etape14_resultats_spring.png) | ![Résultats Express 50](captures/resultats/etape14_resultats_express.png) | ![Résultats Laravel 50](captures/resultats/etape14_resultats_laravel.png) |

#### 4.3 Scénario 100 utilisateurs – GET + DELETE

| Thread Group | Sampler DELETE |
|---|---|
| ![Thread Group 100 utilisateurs](captures/resultats/etape15_threadgroup_100.png) | ![Sampler DELETE](captures/resultats/etape16_sampler_delete.png) |

| Spring Boot | Express.js | Laravel |
|---|---|---|
| ![Résultats Spring 100](captures/resultats/etape16_resultats_spring.png) | ![Résultats Express 100](captures/resultats/etape16_resultats_express.png) | ![Résultats Laravel 100](captures/resultats/etape16_resultats_laravel.png) |

> Sur `DELETE /api/products/1`, seul le premier appel peut réussir (`204`) ; les suivants renvoient `404` car le produit n'existe plus. Le taux d'erreur proche de 50 % est donc **attendu** pour les trois frameworks ; `GET /api/products` est à 0 % d'erreur partout.

#### 4.4 Scénario 200 utilisateurs – GET + POST charge élevée

| Thread Group | Sampler POST (Bulk) |
|---|---|
| ![Thread Group 200 utilisateurs](captures/resultats/etape17_threadgroup_200.png) | ![Sampler POST Bulk](captures/resultats/etape18_sampler_post_bulk.png) |

| Spring Boot | Express.js | Laravel |
|---|---|---|
| ![Résultats Spring 200](captures/resultats/etape18_resultats_spring.png) | ![Résultats Express 200](captures/resultats/etape18_resultats_express.png) | ![Résultats Laravel 200](captures/resultats/etape18_resultats_laravel.png) |

### 5. Métriques système

**docker stats pendant un test de charge**

![docker stats](captures/resultats/etape19_docker_stats.png)

**Export CSV et logs applicatifs**

| `results/stats.csv` | Logs |
|---|---|
| ![stats.csv](captures/resultats/etape19_stats_csv.png) | ![logs applicatifs](captures/resultats/etape19_logs.png) |

### 6. Résultats comparatifs

**Rapport HTML JMeter**

![Tableau de bord HTML JMeter](captures/resultats/etape20_rapport_html.png)

**Tableau comparatif** – ligne *Total* de l'onglet *Statistics* de chaque rapport JMeter (`reports/<api>_<scénario>/`) ; CPU et mémoire du conteneur testé relevés par `docker stats` à mi-parcours (`results/stats.csv`). **En gras :** meilleure valeur du scénario.

| Scénario | Framework | Avg (ms) | P95 (ms) | Throughput (req/s) | Erreurs (%) | CPU (%) | Memory (MiB) |
|---|---|---|---|---|---|---|---|
| 10 utilisateurs | Spring Boot | 329,86 | 781,70 | 29,14 | **0,00** | 55,69 | 264,7 |
| 10 utilisateurs | Express.js | **214,35** | **538,35** | **44,85** | **0,00** | 57,71 | **28,2** |
| 10 utilisateurs | Laravel | 2 170,61 | 4 604,00 | 4,40 | **0,00** | 49,12 | 53,9 |
| 50 utilisateurs | Spring Boot | 1 064,62 | 2 503,70 | 45,00 | **0,00** | 49,46 | 288,5 |
| 50 utilisateurs | Express.js | **317,08** | **587,00** | **151,34** | **0,00** | 42,97 | **31,0** |
| 50 utilisateurs | Laravel | 2 439,29 | 3 086,50 | 19,49 | **0,00** | 51,16 | 68,4 |
| 100 utilisateurs | Spring Boot | 689,55 | 1 694,00 | 139,00 | 49,88 ¹ | 48,82 | 309,0 |
| 100 utilisateurs | Express.js | **293,55** | **396,00** | **327,29** | 49,96 ¹ | 50,75 | **32,2** |
| 100 utilisateurs | Laravel | 2 685,73 | 3 384,00 | 35,50 | 49,60 ¹ | 51,67 | 60,5 |
| 200 utilisateurs | Spring Boot | **6 469,56** | 18 995,20 | **29,10** | **0,57** | 51,15 | 386,7 |
| 200 utilisateurs | Express.js | 6 791,56 | **14 554,60** | 28,06 | 2,09 | 52,44 | **33,2** |
| 200 utilisateurs | Laravel | 23 755,43 | 112 630,00 | 6,95 | 5,46 | 51,04 | 58,9 |

¹ Scénario 100 : erreurs = `404` attendus sur `DELETE` (produit déjà supprimé). Hors `404` : Spring Boot 4 réponses `500` (0,02 %), Express.js 0, Laravel 0.

**Respect des critères de l'énoncé :**

| Scénario | Critère | Spring Boot | Express.js | Laravel |
|---|---|---|---|---|
| 10 utilisateurs | moyenne < 200 ms, aucune 5xx | ❌ 330 ms · ✅ 0 5xx | ❌ 214 ms · ✅ 0 5xx | ❌ 2 171 ms · ✅ 0 5xx |
| 50 utilisateurs | < 300 ms, erreurs < 1 % | ❌ 1 065 ms · ✅ 0 % | ❌ 317 ms · ✅ 0 % | ❌ 2 439 ms · ✅ 0 % |
| 200 utilisateurs | < 500 ms, erreurs < 2 % | ❌ 6 470 ms · ✅ 0,57 % | ❌ 6 792 ms · ❌ 2,09 % | ❌ 23 755 ms · ❌ 5,46 % |

![Tableau comparatif](captures/resultats/etape20_tableau_comparatif.png)

---

## Analyse critique

**Observations :**

- **Scénario 10 utilisateurs :** Express.js est le plus rapide (214 ms, 44,9 req/s), devant Spring Boot (330 ms, 29,1 req/s). Laravel est dix fois plus lent (2 171 ms, 4,4 req/s). Aucune erreur. Aucun framework n'atteint la cible de 200 ms avec 0,5 CPU, d'autant que chaque `POST` agrandit la liste renvoyée par `GET`.
- **Scénario 50 utilisateurs :** Express.js triple son débit (151 req/s) avec 317 ms de moyenne, très proche de la cible de 300 ms. Le `PUT` ne fait pas grossir la table, ce qui laisse apparaître la vitesse propre de chaque framework. Spring Boot passe à 1 065 ms pour 45 req/s ; Laravel reste à environ 2,4 s. Aucune erreur pour les trois.
- **Scénario 100 utilisateurs :** c'est le scénario au débit le plus élevé : Express.js 327 req/s (294 ms), Spring Boot 139 req/s (690 ms), Laravel 35,5 req/s (2,7 s). La plupart des `DELETE` reçoivent un `404`, une réponse très légère, ce qui explique ce débit. **Concurrence :** Spring Boot vérifie l'existence du produit (`existsById`) puis le supprime (`deleteById`) ; plusieurs requêtes simultanées passent le contrôle, d'où **2 réponses `204`** et **4 réponses `500`** au lieu d'un seul `204`. Express.js fait un unique `DELETE … WHERE id = ?` et Laravel traite les requêtes une par une : un seul `204` chacun, aucune `500`.
- **Scénario 200 utilisateurs :** la machine sature. Spring Boot et Express.js ont un débit équivalent (environ 29 req/s, plus de 6 s de moyenne) mais des pannes différentes : Spring Boot renvoie des `500` (0,57 %) quand ses requêtes attendent plus de 30 s une connexion du pool Hikari (10 connexions pour 200 utilisateurs ; Max mesuré : 33,8 s) ; Express.js perd des connexions (2,09 %, `NoHttpResponseException`, uniquement sur `POST`), car Node ferme les connexions *keep-alive* inactives au bout de 5 s. Laravel monte à 23,8 s de moyenne et jusqu'à 143 s, avec 5,46 % de connexions abandonnées.
- **Consommation CPU / mémoire :** les trois conteneurs plafonnent autour de **50 % de CPU**, soit la limite de 0,5 CPU : ce plafond est le principal facteur limitant. En mémoire, l'écart est net : Express.js reste vers **30 Mo**, Laravel vers **55–70 Mo**, Spring Boot occupe **265 à 390 Mo** (JVM, heap, classes chargées), soit jusqu'à 75 % de sa limite de 512 Mo.

**Lecture selon la grille de l'énoncé :**

- **Performances intrinsèques :** le modèle événementiel de Node.js est le plus efficace sur ces requêtes courtes, limitées par les entrées/sorties ; Java paie le démarrage à froid de la JVM (JIT) mais tient le mieux la charge extrême ; PHP, avec son modèle sans état d'une requête par processus, est desservi ici par le serveur utilisé.
- **Effets de configuration :** `php artisan serve` (imposé par l'énoncé) traite **une seule requête à la fois**, ce qui explique l'essentiel du retard de Laravel ; en production, PHP-FPM + Nginx ou Laravel Octane changeraient fortement ce résultat. Le pool de 10 connexions fixe la limite de Spring Boot à 200 utilisateurs, et le *keep-alive* par défaut de Node explique les erreurs d'Express.js.
- **Limites matérielles :** 0,5 CPU par API, JMeter et Docker sur la même machine Windows. Spring Boot a même signalé `Thread starvation or clock leap detected (housekeeper delta=3m49s)` : sa JVM a manqué de CPU pendant près de 4 minutes.
- **Biais potentiels :** dans les scénarios avec `POST`, la table grossit pendant le test, et chaque `GET` renvoie des milliers de produits (à 200 utilisateurs, Spring Boot en a créé environ 3 600, Laravel environ 1 000). Laravel est donc mesuré sur des réponses plus petites et reste malgré tout le plus lent. S'y ajoutent la chauffe de la JVM, qui pénalise Spring Boot en début de test, et une seule exécution par couple (API, scénario).

---

## Conclusion

Aucune technologie ne domine systématiquement ; le choix dépend du contexte métier, de la familiarité de l'équipe et des exigences de scalabilité. Dans ce montage :

- **Express.js** offre le meilleur débit et les meilleurs temps jusqu'à 100 utilisateurs, avec une empreinte mémoire très faible (environ 30 Mo).
- **Spring Boot** consomme le plus de mémoire et démarre lentement, mais reste le plus stable sous charge extrême (0,57 % d'erreurs à 200 utilisateurs, seul framework sous la limite de 2 %).
- **Laravel** est limité par son serveur de développement : la comparaison ne vaut que pour `artisan serve`, pas pour une architecture PHP de production.

**Ce que ce lab a permis d'apprendre :** orchestration multi-conteneurs avec Docker Compose, conception d'un protocole expérimental rigoureux, utilisation avancée d'Apache JMeter pour les tests de charge, collecte et analyse de métriques système, rédaction d'un rapport comparatif structuré.

**Prochaines étapes suggérées :** intégrer Prometheus et Grafana pour l'observabilité, comparer Laravel derrière PHP-FPM + Nginx ou Octane, ajuster les pools de connexions et le *keep-alive*, répéter chaque mesure plusieurs fois, explorer les architectures microservices et optimiser les requêtes SQL (pagination de `GET /api/products`, index).

**Ressources :** [Apache JMeter](https://jmeter.apache.org/usermanual/index.html) · [Docker Compose](https://docs.docker.com/compose/) · [Spring Boot](https://spring.io/guides) · [Express.js](https://expressjs.com/) · [Laravel](https://laravel.com/docs)
