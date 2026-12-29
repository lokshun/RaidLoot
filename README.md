# RaidLoot

Quand un objet tombe en raid, le master looter voit à quel membre il sert le plus, d'après les scores de Forever Leveling BiS (FLB).

**Requis :** Forever Leveling BiS (API v6 ou plus), chez chaque membre du raid. Chaque joueur calcule son propre score et l'envoie au master looter.

## Fonctions

- **Classement par objet** : gain en main spé et off-spé, % du BiS, choix du joueur (Besoin, Off-spé, Passer), objets déjà reçus ce soir.
- **Popup d'intérêt** chez chaque membre, avec compte à rebours.
- **Attribution en 2 clics** depuis la fenêtre, annoncée en raid.
- **Tooltip** : top 3 sur l'objet survolé.
- **Historique** par soirée : export texte, résumé en chat, suppression d'une erreur.
- **Classement partagé** (option) : le raid voit le classement en lecture seule.
- **Options** dans la fenêtre : qualité minimale, délai de réponse, malus d'équité, bouton de minicarte.

## Commandes

| Commande | Effet |
|---|---|
| `/raidloot` | ouvre la fenêtre |
| `/raidloot history`, `/raidloot options` | ouvre l'onglet |
| `/raidloot announce` | top 3 de l'objet affiché en chat |
| `/raidloot report` | résumé de la soirée en chat |
| `/raidloot check` | qui a RaidLoot et FLB dans le groupe |
| `/raidloot diag` | état de l'API master loot |
| `/raidloot test <lien>` | votre score pour un objet |

Aussi : bouton de minicarte, menu des addons, raccourci clavier (Options du jeu > Raccourcis > AddOns).

---

**English.** When an item drops in a raid, the master looter sees which member gains the most from it, using Forever Leveling BiS scores. Every raid member needs Forever Leveling BiS (API v6+) and RaidLoot. Type `/raidloot help` for the commands.

Licence : All Rights Reserved. RaidLoot ne contient ni code ni données de Forever Leveling BiS ; il appelle seulement son API publique en jeu.
