# 03 — Réseau : aide-mémoire

Les notions et les commandes réseau vues pendant ma formation. Les adresses des exemples viennent de mon laboratoire : `192.168.33.21` est la VM `db01` du projet [multi-VM](../01-vagrant-vms/README.md).

**Théorie :** [OSI](#le-modèle-osi) · [Appareils](#les-appareils-réseau) · [Types de réseaux](#les-types-de-réseaux-selon-la-portée) · [Topologies](#les-topologies) · [Adresses IP](#les-adresses-ip) · [Ports et protocoles](#protocoles-et-ports)
**Pratique :** [Commandes](#quelle-commande-pour-quelle-question-) · [Diagnostic](#méthode-de-diagnostic)

## Le modèle OSI

Il découpe une communication en sept couches. Chacune a un rôle et s'appuie sur celle du dessous.

| Couche | Nom | Rôle | Exemples |
| --- | --- | --- | --- |
| 7 | Application | services utilisés par les logiciels | HTTP, DNS, SSH |
| 6 | Présentation | format, chiffrement, compression | TLS (souvent classé ici), JPEG |
| 5 | Session | ouvre, maintient et ferme les échanges | RPC, NetBIOS |
| 4 | Transport | livraison de bout en bout, ports | TCP, UDP |
| 3 | Réseau | adressage logique et routage | IP, ICMP |
| 2 | Liaison de données | échanges sur le réseau local, adresses MAC | Ethernet, Wi-Fi |
| 1 | Physique | transmission des bits | câbles, fibre, ondes radio |

**Moyen mnémotechnique,** de la couche 1 à la 7 : « **P**our **L**e **R**éseau **T**out **S**e **P**asse **A**utomatiquement ».

À l'envoi, les données descendent de la couche 7 à la couche 1, et chaque couche ajoute ses informations (**encapsulation**). À la réception, elles remontent. Les unités portent des noms différents : **segment** (couche 4), **paquet** (3), **trame** (2), **bits** (1).

Internet fonctionne en pratique avec le modèle **TCP/IP**, qui regroupe ces couches en quatre : Application (OSI 5 à 7), Transport (4), Internet (3), Accès réseau (1 et 2).

## Les appareils réseau

| Appareil | Couche OSI | Rôle |
| --- | --- | --- |
| Répéteur | 1 | régénère le signal pour porter plus loin |
| Hub (concentrateur) | 1 | recopie le signal sur tous les ports ; obsolète |
| Switch (commutateur) | 2 | envoie la trame au bon port grâce à l'adresse MAC |
| Pont (bridge) | 2 | relie deux segments d'un réseau local |
| Point d'accès Wi-Fi | 2 | relie les appareils sans fil au réseau câblé |
| Routeur | 3 | relie des réseaux différents grâce aux adresses IP |
| Pare-feu | 3 et 4, parfois 7 | autorise ou bloque le trafic |
| Répartiteur de charge | 4 ou 7 | distribue les demandes entre plusieurs serveurs |

**À retenir :** le **switch** relie des machines d'un même réseau, le **routeur** relie des réseaux entre eux. Une box Internet réunit routeur, switch, point d'accès et pare-feu.

## Les types de réseaux selon la portée

| Type | Signification | Portée | Exemple |
| --- | --- | --- | --- |
| PAN | Personal Area Network | quelques mètres | Bluetooth entre téléphone et écouteurs |
| LAN | Local Area Network | un logement, un bureau, un bâtiment | réseau de la maison |
| WLAN | LAN sans fil | idem | Wi-Fi |
| CAN | Campus Area Network | plusieurs bâtiments proches | université |
| MAN | Metropolitan Area Network | une ville | réseau d'une municipalité |
| WAN | Wide Area Network | un pays, le monde | Internet |

## Les topologies

La topologie décrit la façon dont les machines sont reliées.

| Topologie | Principe | Avantage | Limite |
| --- | --- | --- | --- |
| Bus | un câble commun | simple, peu coûteux | le câble coupé arrête tout |
| Étoile | toutes reliées à un équipement central | une panne de câble n'isole qu'une machine | l'équipement central est un point unique de panne |
| Anneau | chaque machine reliée à deux voisines | trafic ordonné | une coupure peut bloquer l'anneau simple |
| Maillée | plusieurs chemins entre les machines | très résistante | coûteuse et complexe |
| Arbre | étoiles organisées en hiérarchie | facile à étendre | dépend des niveaux supérieurs |
| Hybride | combinaison des précédentes | adaptable | conception plus complexe |

L'**étoile** est la plus courante dans un réseau local ; Internet est **partiellement maillé**.

## Les adresses IP

Une adresse **IPv4** compte 32 bits, écrits en quatre nombres de 0 à 255 (`192.168.33.21`). Le **masque** sépare la partie réseau de la partie machine. **IPv6** utilise 128 bits.

### Les classes

| Classe | Premier nombre | Masque par défaut | Usage |
| --- | --- | --- | --- |
| A | 1 à 126 | 255.0.0.0 (`/8`) | très grands réseaux |
| B | 128 à 191 | 255.255.0.0 (`/16`) | réseaux moyens |
| C | 192 à 223 | 255.255.255.0 (`/24`) | petits réseaux |

`127.x.x.x` est réservé à la boucle locale. Les classes D (224 à 239, multicast) et E (240 à 255, réservée) ne servent pas à adresser des machines.

Les classes sont aujourd'hui surtout une référence historique : on utilise la notation **CIDR**, où `/24` indique que 24 bits désignent le réseau (254 machines possibles).

### Adresses privées et publiques

| Plage privée | CIDR | Classe |
| --- | --- | --- |
| 10.0.0.0 à 10.255.255.255 | `10.0.0.0/8` | A |
| 172.16.0.0 à 172.31.255.255 | `172.16.0.0/12` | B |
| 192.168.0.0 à 192.168.255.255 | `192.168.0.0/16` | C |

- **Privée :** utilisée à l'intérieur d'un réseau, non routée sur Internet, réutilisable partout.
- **Publique :** unique sur Internet, attribuée par un fournisseur.
- Le **NAT** permet à des machines en adresse privée de sortir sur Internet avec une adresse publique.

Dans mon laboratoire, `192.168.56.x`, `192.168.33.x` et l'adresse NAT `10.0.2.15` des VM sont toutes privées.

## Protocoles et ports

Un **protocole** est l'ensemble des règles d'un échange. Un **port** (0 à 65535) désigne le service visé sur une machine.

- **TCP :** établit une connexion et garantit la livraison dans l'ordre (web, SSH, bases de données).
- **UDP :** envoie sans connexion ni garantie, mais plus vite (DNS, vidéo, voix).

| Port | Protocole ou service | Transport | Usage |
| --- | --- | --- | --- |
| 20, 21 | FTP | TCP | transfert de fichiers, non chiffré |
| 22 | SSH, SFTP | TCP | administration et transfert chiffrés |
| 23 | Telnet | TCP | administration non chiffrée, à éviter |
| 25 | SMTP | TCP | envoi de courriel entre serveurs |
| 53 | DNS | UDP et TCP | résolution de noms |
| 67, 68 | DHCP | UDP | attribution automatique d'adresses |
| 80 | HTTP | TCP | web non chiffré |
| 110 | POP3 | TCP | réception de courriel |
| 143 | IMAP | TCP | consultation du courriel |
| 443 | HTTPS | TCP (et UDP avec HTTP/3) | web chiffré |
| 3306 | MySQL / MariaDB | TCP | base de données |
| 3389 | RDP | TCP et UDP | bureau à distance Windows |
| 5672 | RabbitMQ (AMQP) | TCP | file de messages |
| 8080 | Tomcat | TCP | serveur d'applications |
| 11211 | Memcached | TCP | cache |

**ICMP**, utilisé par `ping`, fonctionne à la couche 3 et n'a pas de port.

---

> **Règle d'usage :** ne scanner (`nmap`) que des machines et des réseaux dont on est responsable ou pour lesquels on a une autorisation.

## Quelle commande pour quelle question ?

| Question | Commande |
| --- | --- |
| Quelle est mon adresse IP ? | `ip a` (ancien : `ifconfig`) |
| La machine répond-elle ? | `ping` |
| Par où passent les paquets ? | `traceroute`, `mtr` |
| Par quelle passerelle est-ce que je sors ? | `ip route` (ancien : `route -n`) |
| Qui sont mes voisins sur le réseau local ? | `ip neigh` (ancien : `arp -n`) |
| À quelle adresse correspond ce nom ? | `getent hosts`, `dig`, `nslookup` |
| À qui appartient ce domaine ou cette IP ? | `whois` |
| Quels ports écoutent sur **cette** machine ? | `ss -tulpn` (ancien : `netstat -antp`) |
| Quels ports sont ouverts sur **une autre** machine ? | `nmap` |
| Un port précis est-il joignable ? | `telnet` |

## Installation des outils

```bash
apt update
apt install net-tools dnsutils whois curl nmap mtr-tiny traceroute telnet -y
```

`net-tools` fournit `ifconfig`, `netstat`, `route` et `arp`. Ces commandes sont anciennes : `ip` et `ss`, déjà présentes, les remplacent.

## 1. Interfaces et adresses

```bash
ip a          # toutes les interfaces et leurs adresses
ifconfig      # équivalent ancien
```

**Utilité :** connaître l'IP de la machine et vérifier qu'une interface est active (`UP`).

Sur une VM Vagrant, on voit souvent `lo` (boucle locale, `127.0.0.1`), une interface NAT (`10.0.2.15`, accès Internet) et une interface sur le réseau privé (`192.168.x.x`).

## 2. Joindre une machine

### `ping`

```bash
ping -c 3 db01            # 3 essais par le nom
ping -c 3 192.168.33.21   # par l'adresse
```

**Utilité :** vérifier que la machine répond et mesurer le délai. Si l'adresse répond mais pas le nom, le problème vient de la résolution de noms.

Une absence de réponse ne prouve pas que la machine est éteinte : un pare-feu peut bloquer le `ping`.

### `traceroute` et `mtr`

```bash
traceroute 192.168.33.21   # liste des routeurs traversés
mtr -rw www.betvize.com    # trajet + pertes et délais par étape, sous forme de rapport
```

**Utilité :** trouver à quel endroit du trajet la communication ralentit ou s'arrête.

Sous Windows, la commande équivalente est `tracert` ; sous Linux, c'est `traceroute`. `mtr` a besoin d'une destination.

## 3. Routes et voisins

```bash
ip route      # ou : route -n
ip neigh      # ou : arp -n
```

**`ip route` :** la ligne `default via <adresse>` désigne la passerelle, par laquelle sort tout ce qui n'est pas sur un réseau local. `-n` affiche des adresses au lieu de chercher des noms, ce qui est plus rapide.

**`ip neigh` :** table ARP, qui associe les adresses IP du réseau local aux adresses MAC (cartes réseau). Utile pour détecter deux machines qui se disputent la même IP.

## 4. Résolution de noms (DNS)

### Le fichier `/etc/hosts`

Annuaire local, consulté avant le DNS. Format : **l'adresse d'abord, le nom ensuite**.

```bash
echo "192.168.33.21 db01" | sudo tee -a /etc/hosts
getent hosts db01     # vérifie la résolution
```

Le fichier est `/etc/hosts`, avec un `s` : `/etc/host` est un autre fichier et n'a pas cet effet.

### `nslookup` et `dig`

```bash
nslookup www.betvize.com          # adresses d'un nom
dig www.betvize.com               # réponse détaillée, avec le TTL (durée de cache)
dig +short www.betvize.com        # résultat seul
dig +short NS betvize.com         # serveurs DNS qui font autorité
dig +trace www.betvize.com        # résolution depuis les serveurs racine
dig -x 216.198.79.1               # recherche inverse : d'une adresse vers un nom
```

**Utilité :** vérifier qu'un nom pointe vers la bonne adresse, par exemple après un déploiement.

`nslookup` et `dig` interrogent un serveur DNS sans lire eux-mêmes `/etc/hosts`. Attention sur Ubuntu : le relais local `systemd-resolved` (`127.0.0.53`) lit ce fichier, donc `nslookup` peut quand même afficher son contenu. En interrogeant un autre serveur (`nslookup serveur 8.8.8.8`), l'entrée locale n'apparaît pas. Pour tester ce que le système utilise réellement : `getent hosts`.

**Lire un résultat** (extrait obtenu sur `web01`) :

```
Server:         127.0.0.53
Non-authoritative answer:
www.betvize.com canonical name = caf66cbef4e80aec.vercel-dns-017.com.
Address: 64.29.17.1
```

- `127.0.0.53` : le relais DNS local (`systemd-resolved`) ;
- `Non-authoritative` : réponse fournie par un intermédiaire, souvent depuis son cache ;
- `canonical name` : le nom est un alias (`CNAME`), ici vers l'hébergeur Vercel.

| Enregistrement | Rôle |
| --- | --- |
| `A` | nom vers adresse IPv4 |
| `AAAA` | nom vers adresse IPv6 |
| `CNAME` | alias d'un nom vers un autre |
| `NS` | serveurs DNS du domaine |

### `whois`

```bash
whois betvize.com       # informations d'enregistrement du domaine
whois 216.198.79.1      # organisation à qui est attribuée la plage d'adresses
```

**Utilité :** savoir qui gère un domaine ou une adresse. Interroger le domaine lui-même, sans `www.`.

## 5. Ports et services

### `ss` / `netstat` : ma machine

```bash
ss -tulpn          # ports en écoute, avec le programme
netstat -antp      # connexions TCP, en écoute et établies
```

| Option | Sens |
| --- | --- |
| `-t` / `-u` | TCP / UDP |
| `-l` | uniquement les ports en écoute |
| `-a` | tout : écoute et connexions |
| `-n` | numéros au lieu des noms |
| `-p` | programme concerné (droits `root` pour tout voir) |

**Utilité :** vérifier qu'un service est démarré et sur quelle adresse il écoute : `127.0.0.1` (la machine seule), une IP précise, ou `0.0.0.0` (toutes les interfaces).

### `nmap` : une autre machine

```bash
nmap db01                   # ports TCP courants
nmap -p 3306 192.168.33.21  # un port précis
```

| État | Signification |
| --- | --- |
| `open` | un service répond |
| `closed` | la machine répond, mais rien n'écoute |
| `filtered` | un pare-feu bloque la demande |

**Utilité :** contrôler de l'extérieur que seuls les ports voulus sont accessibles. Par défaut, `nmap` examine les 1 000 ports TCP les plus courants, pas tous.

### `telnet` : un port précis

```bash
telnet 192.168.33.21 3306
```

**Utilité :** tester qu'une application peut joindre un service. `Connected` indique que le port est joignable ; `Connection refused` que rien n'écoute (ou que l'accès est rejeté) ; une attente sans réponse évoque un pare-feu. Pour quitter : `Ctrl+]`, puis `quit`.

`telnet` ne chiffre rien : l'utiliser pour tester un port, jamais pour administrer un serveur (utiliser `ssh`).

Sans installer `telnet` :

```bash
timeout 3 bash -c '</dev/tcp/192.168.33.21/3306' && echo "ouvert" || echo "bloqué"
```

## Méthode de diagnostic

Exemple : « `web01` n'arrive pas à joindre la base sur `db01` ». Vérifier couche par couche :

1. **Nom :** `getent hosts db01` donne-t-il la bonne adresse ?
2. **Machine :** `ping -c 3 db01` répond-il ?
3. **Port :** `telnet db01 3306` se connecte-t-il ?
4. **Service,** sur `db01` : `systemctl status` puis `ss -tulpn`. Écoute-t-il sur la bonne adresse ?
5. **Pare-feu,** sur `db01` : le port est-il autorisé depuis `web01` ?

La première étape qui échoue indique où chercher.

## Erreurs que j'ai faites

| Erreur | Correction |
| --- | --- |
| `192..168.33.21` ou `192.1168.33.21` | relire l'adresse : quatre nombres de 0 à 255, séparés par un point |
| `tracert` sous Linux | `traceroute` |
| `/etc/host` | `/etc/hosts` |
| `dig <adresse IP>` pour obtenir un nom | `dig -x <adresse IP>` |
| `whois www.domaine.com` | `whois domaine.com` |
