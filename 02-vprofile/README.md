# 02 — VProfile : déploiement d'une application Java multi-tiers

Mise en place locale d'une application web Java répartie sur plusieurs serveurs, avec Vagrant, VirtualBox et des scripts Bash.

> **Statut :** partie en cours.
> **Code source :** application et scripts issus du projet pédagogique [hkhcoder/vprofile-project](https://github.com/hkhcoder/vprofile-project) (branche `local`, commit `9f22748`), inclus dans `project/` sans les variantes pour Mac Apple Silicon.

## Architecture

![Architecture cible de VProfile](images/architecture.png)

| Composant | Rôle |
|---|---|
| **Nginx** | Point d'entrée, reverse proxy vers Tomcat |
| **Apache Tomcat** | Exécute l'application Java (WAR) |
| **Memcached** | Cache des requêtes à la base de données |
| **RabbitMQ** | File de messages |
| **MySQL / MariaDB** | Base de données `accounts` |
| **NFS** | Stockage partagé |

Le schéma représente l'architecture cible. L'environnement Vagrant automatisé crée une seule instance de chaque service, sans NFS.

## Outils

![Vagrant, VirtualBox, Linux et Bash pour provisionner les services](images/tools.png)

## Environnement local

| VM | Service | Box | IP privée | RAM | Script |
|---|---|---|---|---|---|
| `web01` | Nginx | `ubuntu/jammy64` | 192.168.56.11 | 800 Mo | `nginx.sh` |
| `app01` | Tomcat 10.1, Java 17, Maven 3.9 | `centos/stream9` | 192.168.56.12 | 800 Mo | `tomcat.sh` |
| `mc01` | Memcached | `centos/stream9` | 192.168.56.14 | 600 Mo | `memcache.sh` |
| `db01` | MariaDB | `centos/stream9` | 192.168.56.15 | 600 Mo | `mysql.sh` |
| `rmq01` | RabbitMQ | `centos/stream9` | 192.168.56.16 | 600 Mo | `rabbitmq.sh` |

Les scripts se trouvent dans [`project/vagrant/Automated_provisioning_WinMacIntel/`](project/vagrant/Automated_provisioning_WinMacIntel/).

### Flux d'une requête

1. L'utilisateur contacte Nginx sur `web01` (port 80).
2. Nginx transmet la requête à Tomcat sur `app01` (port 8080).
3. L'application utilise la base `db01` (3306), le cache `mc01` (11211) et la file `rmq01` (5672).

## Démarrage

### Prérequis

- VirtualBox et Vagrant
- Environ 3,5 Go de RAM libre pour les cinq VM
- Le plugin `vagrant-hostmanager`, qui permet aux VM de se joindre par leur nom

### Installation

Depuis le dossier `02-vprofile` :

```bash
vagrant plugin install vagrant-hostmanager
cd project/vagrant/Automated_provisioning_WinMacIntel
vagrant up
```

L'application est ensuite attendue sur <http://web01> ou <http://192.168.56.11>.

Pour arrêter ou supprimer l'environnement :

```bash
vagrant halt
vagrant destroy -f
```

### Déployer ses modifications

Vagrant copie les sources de `project/` dans les VM : `app01` compile le code local avec Maven, et `db01` importe le dump SQL local. Après une modification du code Java :

```bash
vagrant provision app01
```

Si le build échoue, la version déjà déployée reste en place. Le dump SQL n'est importé qu'à la création de `db01` : pour le réimporter, recréez la VM avec `vagrant destroy -f db01` puis `vagrant up db01`.

> Les identifiants présents dans le projet sont des valeurs de démonstration, à ne jamais réutiliser hors de ce laboratoire.

Une variante à installer à la main est fournie dans `project/vagrant/Manual_provisioning_WinMacIntel/`, avec son guide PDF. L'adresse de `rmq01` y est différente (192.168.56.13).

## L'application

| Domaine | Technologies |
|---|---|
| Web | Spring MVC, Spring Security, JSP |
| Données | Spring Data JPA, Hibernate |
| Build | Maven, Java 17 |
| Services | Memcached, RabbitMQ, Elasticsearch (non provisionné par Vagrant) |

Le projet source contient aussi un `Jenkinsfile` (build, tests, analyse SonarQube, publication sur Nexus) et des playbooks Ansible de déploiement. Ils ne font pas partie de l'environnement local décrit ici.

## Crédits et licence

L'application et les scripts d'origine appartiennent à leurs auteurs : voir [NOTICE.md](NOTICE.md).

## Compétences visées

- Comprendre une architecture web multi-tiers et les flux entre services
- Orchestrer plusieurs VM avec un seul `Vagrantfile`
- Automatiser l'installation de services avec Bash
- Configurer un reverse proxy, un service `systemd` et le pare-feu `firewalld`
- Construire et déployer une application Java avec Maven et Tomcat
