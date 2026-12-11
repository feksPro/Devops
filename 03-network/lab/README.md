# Lab réseau : client, routeur, serveur

Mettre en pratique les notions de l'[aide-mémoire](../README.md). Durée : environ 3 heures.

## Le réseau

```
   client                      routeur                      serveur
192.168.60.10  ───────  .60.254        .61.254  ───────  192.168.61.10
        réseau A : 192.168.60.0/24        réseau B : 192.168.61.0/24
```

Chaque VM possède aussi une interface NAT (`enp0s3`) pour Internet et pour `vagrant ssh`.

## Démarrer

```powershell
cd D:\Dev\Apprentissages\DevOpps\Codes\03-network\lab
vagrant up
```

Prévoir environ 2,5 Go de RAM libre et arrêter les autres labs (`vagrant halt`). Ouvrir trois terminaux : `vagrant ssh client`, `vagrant ssh routeur`, `vagrant ssh serveur`. Passer en `root` avec `sudo -i`.

Si une VM gèle au démarrage : `vagrant reload <vm> --provision`.

**Conseil :** noter ses réponses avant d'ouvrir les solutions.

## Mission 1 — Découvrir (OSI couches 2 et 3)

Sur chaque VM :

1. Lister les interfaces et leurs adresses. Laquelle est reliée au réseau du lab ?
2. Relever l'adresse MAC de l'interface du lab.
3. Afficher la table de routage. Quelle est la passerelle par défaut ?
4. Ces adresses sont-elles privées ou publiques ? De quelle classe ?

<details><summary>Solution</summary>

```bash
ip a
ip route
```

La passerelle par défaut est `10.0.2.2` (NAT de VirtualBox). Les adresses sont privées : `192.168.x.x` en classe C, `10.0.2.15` en classe A.
</details>

## Mission 2 — Relier les deux réseaux (routage)

Objectif : le `client` doit joindre le `serveur` **en passant par le routeur**.

1. Sur `client`, lancer `ip route get 192.168.61.10`. Par où partirait le paquet ?
2. Ajouter sur `client` une route vers le réseau B, et sur `serveur` une route vers le réseau A.
3. Activer le transfert de paquets sur `routeur`.
4. Prouver le chemin avec `traceroute -n 192.168.61.10`.

<details><summary>Solution</summary>

Sans route, le paquet part par `10.0.2.2` : il peut même obtenir une réponse par le NAT, mais il ne passe pas par le routeur.

```bash
# client
ip route add 192.168.61.0/24 via 192.168.60.254
# serveur
ip route add 192.168.60.0/24 via 192.168.61.254
# routeur
sysctl -w net.ipv4.ip_forward=1
```

`traceroute` doit montrer `192.168.60.254` puis `192.168.61.10`. Ces réglages disparaissent au redémarrage de la VM.
</details>

## Mission 3 — Voir les paquets (encapsulation, ARP, ICMP)

1. Sur `routeur`, écouter le réseau A : `tcpdump -n -e -i enp0s8 arp or icmp`
2. Sur `client` : `ip neigh flush all`, puis `ping -c 2 192.168.61.10`
3. Dans la capture : quel échange précède le `ping` ? Quelles adresses MAC et IP apparaissent ?
4. Écouter ensuite sur `enp0s9` (réseau B) : qu'est-ce qui change entre les deux côtés ?

<details><summary>Solution</summary>

Une demande ARP (« qui a 192.168.60.254 ? ») précède l'ICMP. Les **adresses IP** source et destination restent les mêmes des deux côtés, les **adresses MAC** changent : la couche 2 ne vaut que sur un réseau local, la couche 3 traverse les routeurs.
</details>

## Mission 4 — Noms (DNS et `/etc/hosts`)

1. Sur `client`, faire fonctionner `ping serveur` sans serveur DNS.
2. Comparer `getent hosts serveur`, `nslookup serveur` et `nslookup serveur 8.8.8.8`. Pourquoi ces résultats ?
3. Pour un domaine public de son choix : trouver ses adresses, ses serveurs de noms et son TTL.

<details><summary>Solution</summary>

```bash
echo "192.168.61.10 serveur" >> /etc/hosts
dig example.com
dig +short NS example.com
```

`getent` suit la configuration du système, qui consulte `/etc/hosts`. `nslookup serveur` interroge `127.0.0.53`, le relais `systemd-resolved`, qui lit aussi ce fichier : il répond donc. Avec `8.8.8.8`, un serveur DNS public, l'entrée locale est inconnue.
</details>

## Mission 5 — Ports et services

1. Sur `serveur`, trouver les ports en écoute et les programmes associés.
2. Depuis `client`, scanner le serveur.
3. Tester le port 80 de trois façons différentes.
4. Observer une connexion TCP : `tcpdump -n -i enp0s8 tcp port 80` sur le routeur, puis `curl http://serveur`. Repérer l'ouverture de connexion.

<details><summary>Solution</summary>

```bash
ss -tulpn                      # serveur : 22 et 80
nmap serveur                   # client
curl -I http://serveur
telnet serveur 80
timeout 3 bash -c '</dev/tcp/serveur/80' && echo ouvert || echo bloqué
```

L'ouverture TCP se fait en trois temps : `[S]` (SYN), `[S.]` (SYN-ACK), `[.]` (ACK).
</details>

## Mission 6 — Pare-feu (moindre privilège)

Sur `serveur` : le port 80 doit être accessible **depuis le client uniquement**, et SSH doit rester ouvert. Vérifier l'accès depuis `client` et le refus depuis `routeur`.

<details><summary>Solution</summary>

```bash
ufw allow OpenSSH              # avant d'activer, sinon on perd l'accès
ufw allow from 192.168.60.10 to any port 80 proto tcp
ufw enable
ufw status
```

Depuis `routeur` : `curl -m 3 http://192.168.61.10` doit échouer.
</details>

## Mission 7 — Pannes à diagnostiquer

Vérifier d'abord que `curl http://serveur` fonctionne depuis `client`. Lancer ensuite **une** panne depuis PowerShell, dans le dossier du lab :

```powershell
vagrant provision --provision-with panne1     # puis panne2 ... panne5
```

Réparer, vérifier avec `curl`, puis passer à la suivante. Appliquer la méthode : **nom → machine → chemin → port → service → pare-feu**. Ne pas lire le `Vagrantfile`.

Pour chaque panne, noter : symptôme, commandes de diagnostic, cause, correction.

<details><summary>Solutions (après avoir cherché)</summary>

| Panne | Indice trouvé avec | Cause et correction |
| --- | --- | --- |
| 1 | `ss -tlnp` sur serveur | nginx n'écoute que sur `127.0.0.1` : dans `/etc/nginx/sites-available/default`, remettre `listen 80 default_server;`, puis `systemctl restart nginx` |
| 2 | `traceroute`, `sysctl net.ipv4.ip_forward` | le routeur ne transfère plus : `sysctl -w net.ipv4.ip_forward=1` |
| 3 | `getent hosts serveur` | mauvaise adresse dans `/etc/hosts` du client : supprimer la ligne `192.168.61.99` et remettre `192.168.61.10 serveur` |
| 4 | `iptables -L INPUT -n --line-numbers` | règle `DROP` sur le port 80 : `iptables -D INPUT -p tcp --dport 80 -j DROP` |
| 5 | `systemctl status nginx` | service arrêté : `systemctl start nginx` |
</details>

## Questions de théorie

1. À quelle couche OSI travaillent un switch et un routeur ?
2. `172.20.1.5` est-elle privée ou publique ? Et `172.32.1.5` ?
3. Combien de machines peut contenir un réseau `/24` ?
4. Pourquoi DNS utilise-t-il souvent UDP ?
5. Quelle différence entre un port `closed` et `filtered` ?

<details><summary>Réponses</summary>

1. Switch : couche 2. Routeur : couche 3.
2. La première est privée, la seconde publique (la plage s'arrête à `172.31.255.255`).
3. 254.
4. Les échanges sont courts : pas besoin d'établir une connexion. TCP sert pour les réponses volumineuses.
5. `closed` : la machine répond que rien n'écoute. `filtered` : un pare-feu empêche de le savoir.
</details>

## Terminer

```powershell
vagrant halt         # garder le lab
vagrant destroy -f   # le supprimer
```
