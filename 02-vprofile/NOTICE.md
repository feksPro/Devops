# Origine du code

Le contenu de `project/` provient de [hkhcoder/vprofile-project](https://github.com/hkhcoder/vprofile-project), branche `local`, commit `9f22748`. Il est repris ici à des fins d'apprentissage.

Aucune licence n'était déclarée sur le dépôt d'origine au moment de la reprise. Les droits restent à ses auteurs, et ce dépôt n'accorde aucun droit de réutilisation sur ce code.

## Modifications apportées

- Variantes de provisionnement pour Mac Apple Silicon retirées.
- `Vagrantfile`, `tomcat.sh` et `mysql.sh` (provisionnement automatisé) : déploiement à partir des sources locales au lieu d'un clonage depuis GitHub.
- Provisionnement automatisé : durcissement réseau (`firewall.sh` ajouté ; `Vagrantfile`, `memcache.sh`, `mysql.sh`, `rabbitmq.sh` et `tomcat.sh` modifiés) et scripts rendus plus faciles à rejouer.
- `Vagrantfile` de la variante manuelle : mémoire des VM augmentée et interface graphique désactivée.

La documentation en français (`README.md`) a été ajoutée dans le cadre de ma formation.
