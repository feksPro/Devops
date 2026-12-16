# 04 — Conteneurs et Docker

Comprendre ce qu'est un conteneur, ce qui le distingue d'une machine virtuelle, puis manipuler des images et des conteneurs avec Docker.

> **Statut :** pratique en cours.

## Qu'est-ce qu'un conteneur ?

Un conteneur est un **processus isolé** qui emporte une application et ses dépendances (bibliothèques, fichiers, configuration). Il n'a pas son propre système d'exploitation complet : il **partage le noyau** de la machine hôte.

L'intérêt : l'application se comporte de la même façon sur le poste du développeur, sur un serveur de test et en production.

Sous Linux, deux mécanismes du noyau rendent cela possible :

| Mécanisme | Rôle |
| --- | --- |
| **Namespaces** | isolent ce que le conteneur voit : processus, réseau, fichiers, nom d'hôte |
| **Cgroups** | limitent ce qu'il consomme : processeur, mémoire, disque |

## Conteneur ou machine virtuelle ?

```
   Machines virtuelles                    Conteneurs

  App A        App B                  App A        App B
  Libs         Libs                   Libs         Libs
  OS invité    OS invité              ─── Moteur de conteneurs ───
  ────── Hyperviseur ──────           OS hôte (noyau partagé)
  OS hôte ou matériel                 Matériel (ou VM)
```

| Critère | Machine virtuelle | Conteneur |
| --- | --- | --- |
| Système d'exploitation | un OS complet par VM | noyau de l'hôte partagé |
| Taille | souvent plusieurs Go | souvent quelques dizaines à centaines de Mo |
| Démarrage | dizaines de secondes à minutes | secondes ou moins |
| Isolation | forte | plus légère |
| Usage adapté | un serveur entier, un autre OS | une application ou un service |

Les deux se complètent : en entreprise, les conteneurs tournent souvent **dans des VM**.

Les conteneurs Linux ont besoin d'un noyau Linux. Sous Windows ou macOS, Docker passe donc par une petite VM Linux.

## Docker

Docker est un outil pour **construire, partager et exécuter** des conteneurs.

| Élément | Rôle |
| --- | --- |
| **Client** (`docker`) | la commande que l'on tape |
| **Démon** (`dockerd`) | le service qui crée et gère images et conteneurs |
| **Image** | modèle en lecture seule de l'application et de ses dépendances |
| **Conteneur** | instance d'une image, en cours d'exécution ou arrêtée |
| **Registre** (Docker Hub) | dépôt d'images à télécharger ou publier |
| **Dockerfile** | recette pour construire une image |

## Image et conteneur

```
Dockerfile ──build──▶ Image ──run──▶ Conteneur
                        ▲ │
                   pull │ │ push
                        │ ▼
                      Registre
```

- Une image peut lancer **plusieurs conteneurs** indépendants.
- Une image est faite de **couches** superposées, réutilisées d'une image à l'autre.
- Le conteneur ajoute une couche modifiable. **Elle disparaît avec lui** : les données à conserver vont dans un **volume**.

Comparaison avec la programmation orientée objet : l'image est la classe, le conteneur est l'objet.

## Premières commandes

| Commande | Rôle |
| --- | --- |
| `docker pull nginx` | télécharger une image |
| `docker images` | lister les images |
| `docker run -d --name web -p 8080:80 nginx` | créer et démarrer un conteneur |
| `docker ps` / `docker ps -a` | conteneurs actifs / tous |
| `docker logs web` | lire les journaux |
| `docker exec -it web bash` | ouvrir un terminal dans le conteneur |
| `docker stop web` / `docker start web` | arrêter / redémarrer |
| `docker rm web` | supprimer un conteneur arrêté |
| `docker rmi nginx` | supprimer une image |

`-d` : en arrière-plan. `-p 8080:80` : le port 8080 de la machine hôte mène au port 80 du conteneur.

## Pratique

VM Vagrant `ubuntu/jammy64` avec Docker installé par le [`Vagrantfile`](Vagrantfile).

**Lancer un conteneur :**

```bash
docker run hello-world                        # vérifie l'installation
docker run --name web01 -d -p 9080:80 nginx   # nginx sur le port 9080 de la VM
docker ps                                     # conteneurs actifs
docker inspect web01                          # détails, dont l'adresse IP
```

**Construire une image** à partir du [`Dockerfile`](images/Dockerfile), en deux étapes (préparer le site, puis le servir avec Apache) :

```bash
cd /vagrant/images
docker build -t testimg .
docker run -d --name site -p 9081:80 testimg
```

**Problème rencontré :** au build, `tar: Cannot open: Function not implemented`. L'image `ubuntu:latest` était trop récente pour le noyau de la VM (5.4). **Solution :** fixer la version (`ubuntu:22.04`) et recréer la VM en `ubuntu/jammy64`.

**À retenir :** un conteneur utilise le noyau de son hôte, et il vaut mieux éviter `latest`.

## VProfile avec Docker Compose

L'application de la [partie 02](../02-vprofile/README.md), redéployée avec des conteneurs à la place des cinq VM. Le fichier [`docker-compose.yaml`](docker-compose.yaml) vient du projet pédagogique [devopshydclub/vprofile-project](https://github.com/devopshydclub/vprofile-project) (branche `docker`).

| Service | Image | Port publié | Rôle |
| --- | --- | --- | --- |
| `vproweb` | `vprocontainers/vprofileweb` | 80 | Nginx |
| `vproapp` | `vprocontainers/vprofileapp` | 8080 | Tomcat et l'application |
| `vprodb` | `vprocontainers/vprofiledb` | 3306 | base de données |
| `vprocache01` | `memcached` | 11211 | cache |
| `vpromq01` | `rabbitmq` | 15672 | file de messages |

Les données de la base et les applications Tomcat sont gardées dans des **volumes**.

```bash
cd /vagrant                 # dossier partagé contenant docker-compose.yaml
docker compose up -d        # télécharge les images et démarre tout
docker compose ps           # état des services
docker compose down         # arrête et supprime les conteneurs (les volumes restent)
```

L'application se consulte sur <http://192.168.56.82>.

### Nettoyage

```bash
docker stop <nom> && docker rm <nom>   # arrêter puis supprimer un conteneur
docker rmi <id_image>                  # supprimer une image (aucun conteneur ne doit l'utiliser)
docker system prune -a                 # supprime conteneurs arrêtés, réseaux et images inutilisés
```

### À améliorer

- Ne publier que le port 80 : les services communiquent déjà entre eux sur le réseau de Compose.
- Sortir les mots de passe du fichier (fichier `.env` non versionné).
- Fixer les versions des images au lieu de `latest`.

## Questions pour se tester

1. Quelle différence entre une image et un conteneur ?
2. Pourquoi un conteneur démarre-t-il plus vite qu'une VM ?
3. Que deviennent les fichiers créés dans un conteneur que l'on supprime ?
4. Dans `-p 8080:80`, quel port appartient à la machine hôte ?
