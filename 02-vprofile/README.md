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

Si le build échoue, la version déjà déployée reste en place. Le dump SQL n'est importé que dans une base vide : pour le réimporter, recréez la VM avec `vagrant destroy -f db01` puis `vagrant up db01`.

> Les identifiants présents dans le projet sont des valeurs de démonstration, à ne jamais réutiliser hors de ce laboratoire.

Une variante à installer à la main est fournie dans `project/vagrant/Manual_provisioning_WinMacIntel/`, avec son guide PDF. L'adresse de `rmq01` y est différente (192.168.56.13). J'y ai augmenté la mémoire de `db01` et `app01` (1024 Mo) et de `web01` (2048 Mo), soit environ 5,3 Go pour les cinq VM.

## L'application

| Domaine | Technologies |
|---|---|
| Web | Spring MVC, Spring Security, JSP |
| Données | Spring Data JPA, Hibernate |
| Build | Maven, Java 17 |
| Services | Memcached, RabbitMQ, Elasticsearch (non provisionné par Vagrant) |

Le projet source contient aussi un `Jenkinsfile` (build, tests, analyse SonarQube, publication sur Nexus) et des playbooks Ansible de déploiement. Ils ne font pas partie de l'environnement local décrit ici.

## Sécurité réseau

Amélioration apportée au projet : appliquer le **moindre privilège** au réseau. Chaque service n'accepte que la machine qui en a besoin. Je l'ai d'abord mise en place et testée à la main, puis intégrée au provisionnement automatisé.

| Serveur | Port | Client autorisé |
| --- | --- | --- |
| `db01` (MariaDB) | 3306/tcp | `app01` (192.168.56.12) |
| `mc01` (Memcached) | 11211/tcp | `app01` (192.168.56.12) |
| `rmq01` (RabbitMQ) | 5672/tcp | `app01` (192.168.56.12) |
| `app01` (Tomcat) | 8080/tcp | `web01` (192.168.56.11) |

J'ai configuré `mc01` comme ci-dessous, puis appliqué le même principe aux autres serveurs.

**1. Écouter uniquement sur le réseau privé**, sans UDP, dans `/etc/sysconfig/memcached` :

```
OPTIONS="-l 192.168.56.14 -U 0"
```

Pour que l'adresse soit prête au démarrage, un complément `systemd` est ajouté dans `/etc/systemd/system/memcached.service.d/override.conf`, suivi de `systemctl daemon-reload` :

```ini
[Unit]
Wants=network-online.target
After=network-online.target
```

**2. Filtrer par adresse source** avec `firewalld` :

```bash
systemctl enable --now firewalld
firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.56.12" port port="11211" protocol="tcp" accept'
firewall-cmd --reload
firewall-cmd --list-all      # aucun autre accès à ce port, ssh toujours autorisé
```

**Piège rencontré sur `app01` :** la règle riche était bien présente, mais `8080/tcp` figurait aussi dans la ligne `ports:`, ce qui ouvrait le port à tout le monde. Les règles `firewalld` qui autorisent s'additionnent : il faut retirer l'ouverture générale.

```bash
firewall-cmd --permanent --remove-port=8080/tcp
firewall-cmd --reload
firewall-cmd --list-all      # "ports:" doit être vide
```

**3. Tester l'accès et le refus**, après un redémarrage de la VM :

```bash
ss -tulpn | grep memcached   # 192.168.56.14:11211
timeout 3 bash -c '</dev/tcp/192.168.56.14/11211' && echo "ouvert" || echo "bloqué"
```

Résultat attendu : « ouvert » depuis `app01`, « bloqué » depuis les autres VM.

### Commandes réseau par VM (installation manuelle)

À exécuter en `root`, après l'installation du service, pour reconstituer la configuration.

**Pare-feu de `db01`, `mc01`, `rmq01` et `app01`.** Définir les deux variables selon la VM, puis lancer le même bloc :

| VM | `SOURCE` | `PORT` |
| --- | --- | --- |
| `db01` | 192.168.56.12 | 3306 |
| `mc01` | 192.168.56.12 | 11211 |
| `rmq01` | 192.168.56.12 | 5672 |
| `app01` | 192.168.56.11 | 8080 |

```bash
SOURCE=192.168.56.12 ; PORT=3306      # exemple pour db01

systemctl enable --now firewalld
firewall-cmd --permanent --add-rich-rule="rule family=\"ipv4\" source address=\"$SOURCE\" port port=\"$PORT\" protocol=\"tcp\" accept"
firewall-cmd --permanent --remove-port=$PORT/tcp
firewall-cmd --reload
firewall-cmd --list-all
```

**Adresse d'écoute de `mc01` :**

```bash
sed -i 's/^OPTIONS=.*/OPTIONS="-l 192.168.56.14 -U 0"/' /etc/sysconfig/memcached
mkdir -p /etc/systemd/system/memcached.service.d
printf '[Unit]
Wants=network-online.target
After=network-online.target
' > /etc/systemd/system/memcached.service.d/override.conf
systemctl daemon-reload
systemctl restart memcached
ss -tulpn | grep memcached
```

**Corriger une règle ajoutée par erreur** (la reprendre à l'identique) :

```bash
firewall-cmd --permanent --remove-rich-rule='rule family="ipv4" source address="192.168.56.12" port port="11211" protocol="tcp" accept'
firewall-cmd --reload
```

**Vérifier les noms et les accès :**

```bash
getent hosts app01 db01 mc01 rmq01
timeout 3 bash -c '</dev/tcp/192.168.56.15/3306' && echo "ouvert" || echo "bloqué"
```

`web01` est le point d'entrée : aucune règle de filtrage n'y a été ajoutée.

### Dans le provisionnement automatisé

| Script | Durcissement |
| --- | --- |
| `firewall.sh` (nouveau) | Un port, une seule adresse source, retrait de toute ouverture générale ; appelé par le `Vagrantfile` pour `db01`, `mc01`, `rmq01` et `app01` |
| `memcache.sh` | Écoute sur l'IP privée, sans UDP, géré par `systemd` uniquement |
| `mysql.sh` | Compte `admin` utilisable seulement en local et depuis `app01` ; dump importé uniquement dans une base vide |
| `rabbitmq.sh` | Compte `guest` limité à `localhost` ; compte applicatif sans rôle administrateur |
| `tomcat.sh` | `firewalld` n'est plus désactivé |

> **Statut :** syntaxe des scripts (`bash -n`) et `Vagrantfile` (`vagrant validate`) vérifiés. Ces scripts n'ont pas encore été exécutés sur des VM neuves.

### Instantanés

J'ai pris un instantané de chaque VM une fois configurée :

```powershell
vagrant snapshot list
vagrant snapshot restore <vm> <nom>
```

Un instantané permet de revenir en arrière sur le poste ; il ne remplace pas une sauvegarde des données.

**En production**, s'ajoutent un sous-réseau privé, des security groups, l'authentification ou le chiffrement des services, la configuration par code et la supervision.

## Dépannage

### `web01` ne démarre pas : `Timed out while waiting for the machine to boot`

| | |
|---|---|
| **Contexte** | `vagrant up` de la variante manuelle, hôte Windows 11 avec VirtualBox 7.2 |
| **Symptôme** | Vagrant reste bloqué après `SSH auth method: private key`, puis expire |
| **Diagnostic** | La console de la VM montre le noyau Linux figé environ 18 s après le démarrage. `VBox.log` indique `VT-x is not available` et un repli sur `NEM` |
| **Cause probable** | L'hyperviseur Windows (VBS, intégrité de la mémoire) est actif et VirtualBox n'accède pas directement à VT-x |
| **Résolution** | `vagrant reload web01`, sans détruire les autres VM |

Comme le premier `vagrant up` s'était interrompu, les noms des VM n'étaient pas encore inscrits dans `/etc/hosts` de `web01`. Dans un terminal administrateur, depuis le dossier du `Vagrantfile` :

```powershell
vagrant hostmanager
vagrant ssh web01 -c "ping -c 2 app01"
```

Commandes utiles au diagnostic : `vagrant status`, `vagrant global-status`, et les journaux de la VM dans VirtualBox (`Logs/VBox.log`).

### `db01` inaccessible en SSH après une coupure pendant une mise à jour

**Contexte :** la batterie du poste s'est vidée pendant la mise à jour des paquets de `db01` (variante manuelle).

**Symptôme :** `vagrant reload` boucle sur `Warning: Connection reset. Retrying...` et `Connection aborted`.

**Diagnostic**, depuis la console VirtualBox, où le système affichait bien l'écran de connexion :

| Commande | Résultat |
|---|---|
| `systemctl status sshd` | Service en échec, redémarrage en boucle |
| `journalctl -u sshd -b` / `sshd -t` | `OpenSSL version mismatch. Built against 30000070, you have 30500090` |
| `rpm -q openssl openssl-libs openssh openssh-server` | `openssl`, `openssl-libs` et `openssh` en double ; `openssh-server` resté en 8.7p1 |

**Cause :** la mise à jour interrompue a laissé OpenSSL en 3.5 et le serveur SSH dans une version compilée pour OpenSSL 3.0.

**Tentative de réparation :** nettoyage et mise à jour des paquets, interrompus par des erreurs `Segmentation fault` de `dnf` puis de `rpm`. Le système n'était plus fiable.

**Résolution :** recréation de la seule VM touchée, sans impact sur les quatre autres. La nouvelle VM fonctionne.

```powershell
vagrant destroy db01
vagrant up db01
vagrant hostmanager      # terminal administrateur
```

**Prévention :** garder le poste branché et prendre un instantané avant une mise à jour.

```powershell
vagrant snapshot save db01 propre
vagrant snapshot restore db01 propre   # en cas de problème
```

**Et en production ?** Supprimer une VM contenant des données clients n'est envisageable qu'après les avoir mises en sécurité :

1. alerter l'équipe et prendre une image du disque ;
2. vérifier que la sauvegarde se restaure, et ce qui serait perdu depuis sa date (RPO) ;
3. construire une nouvelle VM par code à côté de l'ancienne ;
4. restaurer les données, rejouer les journaux binaires si disponibles, valider ;
5. basculer le service, puis supprimer l'ancienne VM après accord ;
6. rédiger un post-mortem.

Le code reconstruit le serveur, la sauvegarde reconstruit les données.

### `mc01` : le service `memcached` ne démarre pas

**Contexte :** installation manuelle de Memcached. `systemctl status memcached` affiche `failed` avec le code 71. Deux problèmes se sont succédé.

**1. `bind(): Cannot assign requested address`**

| Vérification | Résultat |
| --- | --- |
| `cat /etc/sysconfig/memcached` | `OPTIONS="-l 0.0.0.0,::1"` |
| `ip -6 addr show lo` | aucune adresse |
| `sysctl net.ipv6.conf.lo.disable_ipv6` | `1` |

**Cause :** Memcached devait écouter sur `::1`, une adresse IPv6, alors que l'IPv6 est désactivé sur la VM.

**Correction :** garder uniquement l'écoute IPv4.

```bash
sed -i 's/^OPTIONS=.*/OPTIONS="-l 0.0.0.0"/' /etc/sysconfig/memcached
systemctl restart memcached
```

**2. `failed to listen on TCP port 11211: Address already in use`**

`ss -tulpn | grep memcached` montrait un autre processus Memcached occupant déjà les ports 11211 (TCP) et 11111 (UDP).

**Cause :** une instance lancée en arrière-plan hors de `systemd`, vraisemblablement par la commande `memcached -p 11211 -U 11111 -u memcached -d`.

**Correction :** arrêter ce processus, puis démarrer le service.

```bash
ps -fp <PID>        # PID donné par ss, à vérifier avant d'arrêter
kill <PID>
systemctl restart memcached
```

**À retenir :**

- lire le message exact de l'erreur : il a changé après la première correction ;
- gérer un démon avec `systemctl` uniquement, sans le relancer à la main ;
- écouter sur l'IP privée plutôt que sur `0.0.0.0` et limiter l'accès au serveur d'application : voir [Sécurité réseau](#sécurité-réseau).

## Crédits et licence

L'application et les scripts d'origine appartiennent à leurs auteurs : voir [NOTICE.md](NOTICE.md).

## Compétences visées

- Comprendre une architecture web multi-tiers et les flux entre services
- Orchestrer plusieurs VM avec un seul `Vagrantfile`
- Automatiser l'installation de services avec Bash
- Configurer un reverse proxy, un service `systemd` et le pare-feu `firewalld`
- Construire et déployer une application Java avec Maven et Tomcat
