# 01 — Machines virtuelles avec Vagrant

Première partie de ma formation DevOps : créer des machines virtuelles à partir de code avec Vagrant et VirtualBox, y déployer des services automatiquement et réviser les bases de Linux.

## Objectifs

- Décrire une VM dans un `Vagrantfile` (box, réseau, mémoire, CPU)
- Provisionner une VM avec un script shell, intégré ou externe
- Déployer des services web (Apache, MySQL, PHP, WordPress)
- Configurer un environnement multi-VM
- Pratiquer l'administration Linux (CentOS et Ubuntu)

## Les projets

| Dossier                                    | Box                                 | IP privée                         | IP publique (bridge) | RAM / CPU      | Contenu                                     |
| ------------------------------------------ | ----------------------------------- | --------------------------------- | -------------------- | -------------- | ------------------------------------------- |
| [`centos`](centos/Vagrantfile)             | `eurolinux-vagrant/centos-stream-9` | 192.168.33.10                     | 192.168.40.80        | 2048 Mo / 2    | Apache et outils, relevés mémoire et disque |
| [`ubuntu`](ubuntu/Vagrantfile)             | `ubuntu/jammy64`                    | 192.168.33.11                     | 192.168.40.81        | 2048 Mo / 2    | VM Ubuntu 22.04 sans provisioning actif     |
| [`carbonIAC`](carbonIAC/Vagrantfile)       | `eurolinux-vagrant/centos-stream-9` | 192.168.33.13                     | 192.168.40.83        | 1024 Mo / 2    | Site statique servi par Apache (`httpd`)    |
| [`wordpressIAC`](wordpressIAC/Vagrantfile) | `ubuntu/jammy64`                    | 192.168.33.14                     | 192.168.40.84        | 2000 Mo / 2    | WordPress complet : Apache, PHP, MySQL      |
| [`multivm`](multivm/Vagrantfile)           | `ubuntu/jammy64`                    | 192.168.33.20 (web01), .21 (db01) | —                    | 1024 Mo par VM | WordPress sur deux serveurs                 |

### carbonIAC : site statique

Le provisioning intégré au `Vagrantfile` installe Apache, active le service au démarrage, télécharge le template [Neon Carbon de Tooplate](https://www.tooplate.com) et le copie dans `/var/www/html/`.

### wordpressIAC : WordPress automatisé

Le script [`provision.sh`](wordpressIAC/provision.sh) :

1. installe Apache, PHP et MySQL ;
2. télécharge WordPress dans `/srv/www` ;
3. crée le VirtualHost Apache et active la réécriture d'URL ;
4. crée la base de données et son utilisateur, avec un mot de passe généré aléatoirement ;
5. génère `wp-config.php` avec des clés de sécurité uniques.

Aucun mot de passe n'est écrit dans le dépôt. Le script est rejouable avec `vagrant provision`.

### multivm : web et base de données séparés

Un seul [`Vagrantfile`](multivm/Vagrantfile) décrit deux VM avec `config.vm.define` :

- **db01** ([`db.sh`](multivm/db.sh)) : MySQL, à l'écoute sur le réseau privé, avec un utilisateur autorisé uniquement depuis web01 ;
- **web01** ([`web.sh`](multivm/web.sh)) : Apache, PHP et WordPress connecté à db01.

Le mot de passe de la base est généré au premier lancement dans `multivm/.db_password`, ignoré par Git.

```bash
cd multivm
vagrant up              # démarre db01 puis web01
vagrant ssh web01       # ou db01
vagrant destroy -f
```

## Prérequis

- [VirtualBox](https://www.virtualbox.org/)
- [Vagrant](https://developer.hashicorp.com/vagrant) (version 2.4.9 sur mon poste)
- Une connexion Internet (téléchargement des boxes et des paquets)

## Utilisation

```bash
cd wordpressIAC     # ou centos, ubuntu, carbonIAC, multivm
vagrant up          # crée et provisionne la VM
vagrant ssh         # ouvre une session dans la VM
vagrant halt        # arrête la VM
vagrant destroy     # supprime la VM
```

Les sites sont ensuite accessibles depuis le poste hôte :

- carbonIAC : <http://192.168.33.13>
- WordPress : <http://192.168.33.14>
- WordPress multi-VM : <http://192.168.33.20>

> **Réseau :** les IP publiques et le nom de la carte `bridge` correspondent à mon réseau local. Adaptez-les ou supprimez la ligne `public_network`. Les VM en mode bridge sont visibles par les autres appareils du réseau.

## Commandes Vagrant utiles

| Commande                | Rôle                                                     |
| ----------------------- | -------------------------------------------------------- |
| `vagrant init <box>`    | Génère un `Vagrantfile`                                  |
| `vagrant status`        | État de la VM du dossier courant                         |
| `vagrant global-status` | Liste toutes les VM Vagrant                              |
| `vagrant reload`        | Redémarre en appliquant les changements du `Vagrantfile` |
| `vagrant provision`     | Relance les scripts de provisioning                      |
| `vagrant box list`      | Liste les boxes téléchargées                             |
| `vagrant global-status` | Liste l'état global des machines vagrant installées      |

## Aide-mémoire Linux

| Besoin              | CentOS Stream               | Ubuntu                      |
| ------------------- | --------------------------- | --------------------------- |
| Installer un paquet | `sudo dnf install <paquet>` | `sudo apt install <paquet>` |
| Service Apache      | `httpd`                     | `apache2`                   |

| Besoin                     | Commande                                    |
| -------------------------- | ------------------------------------------- |
| Gérer un service           | `systemctl status\|start\|enable <service>` |
| Lire les logs d'un service | `journalctl -u <service>`                   |
| Mémoire et disque          | `free -m`, `df -h`                          |
| Ports en écoute            | `ss -tulpn`                                 |
| Droits et propriétaires    | `chmod`, `chown`                            |

## Compétences mises en pratique

- Infrastructure as Code avec Vagrant
- Scripts shell de provisioning
- Administration Linux (paquets, services, droits)
- Réseau de VM : privé et bridge
- Déploiement d'une pile LAMP et de WordPress
- Gestion des secrets : aucun mot de passe versionné

## Problème corrigé

Le provisioning de la VM `centos` lançait `apt-get`, le gestionnaire de paquets d'Ubuntu. CentOS utilise `dnf` : les commandes ont été remplacées et Apache est maintenant activé avec `systemctl enable --now httpd`.

## Dépannage : VM qui gèlent au démarrage sous Windows 11

**Symptôme :** `vagrant up` finit en `Timed out while waiting for the machine to boot`. La console de la VM s'arrête après environ 15 à 20 secondes de démarrage du noyau, de façon intermittente.

**Indice :** le journal `VBox.log` contient `VT-x is not available` et `fall back to NEM`, alors que la virtualisation est activée dans le BIOS. L'hyperviseur de Windows occupe VT-x et VirtualBox passe par lui.

**Diagnostic :**

```powershell
(Get-CimInstance Win32_ComputerSystem).HypervisorPresent                 # True : hyperviseur actif
(Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control).SystemStartOptions
```

**Solution appliquée** (PowerShell administrateur) :

1. créer une entrée de démarrage dédiée, « DevOps Mode » : `bcdedit /copy '{current}' /d "DevOps Mode"` ;
2. sur cette entrée : `bcdedit /set '{identifiant}' hypervisorlaunchtype off` et `vsmlaunchtype off` ;
3. désactiver l'intégrité de la mémoire ;
4. la sécurité virtualisée restant imposée par le Registre, après sauvegarde de la clé : `EnableVirtualizationBasedSecurity` à `0` sous `HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard`, et `Enabled` à `0` sous `Scenarios\WindowsHello` ;
5. redémarrer sur « DevOps Mode » : `HypervisorPresent` doit valoir `False`.

**Contrepartie :** les réglages des étapes 3 et 4 valent pour toutes les entrées de démarrage et réduisent la sécurité du poste. WSL2 et Docker Desktop ne fonctionnent pas dans « DevOps Mode ».

**Retour en arrière :** importer la sauvegarde du Registre (`reg import`), réactiver l'intégrité de la mémoire et redémarrer.
