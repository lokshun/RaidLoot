# RaidLoot

Addon WoW pour la guilde : quand un objet tombe en raid, le master looter voit à quel membre il sert le plus, avec le score de Forever Leveling BiS (FLB).

- Client : `_forever_`, `## Interface: 16001`, Lua 5.1 (pas de `goto`, pas de `//`, pas d'opérateurs bit natifs).
- Addons installés : `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`.
- Doc de proposition aux officiers : https://claude.ai/artifact/Bv6BhPSAt3bGttVJ5JLDxX

## Contrainte de licence (bloquante)

FLB est « All Rights Reserved ». Ne jamais copier son code, ses données ni ses poids. On appelle seulement son API publique `ForeverLevelingBiS_API` (doc : `...\AddOns\ForeverLevelingBiS\API.md`). `GetGain` / `GetTotals` ne répondent que pour le joueur connecté : chaque membre calcule donc son propre score et l'envoie au master looter.

## Commandes

- Tests : `luajit tests/run.lua` depuis la racine du repo. Si `luajit` n'est pas dans le PATH du shell : `"/c/Users/lokm/AppData/Local/Programs/LuaJIT/bin/luajit.exe" tests/run.lua`.
- Publication : un tag `v*` poussé sur GitHub lance `.github/workflows/release.yml` (tests LuaJIT puis `BigWigsMods/packager@v2`, qui envoie sur CurseForge). Tag avec `alpha` → alpha, `beta` → bêta, sinon release. Secret GitHub `CF_API_KEY` ; ID du projet dans `## X-Curse-Project-ID` du `.toc`. `.pkgmeta` exclut `tests`, `CLAUDE.md`, `README.md`. Packager : `16???` = saveur `forever`.
- Version : `## Version: @project-version@` remplacé par le packager ; `ns.VERSION` lu par `C_AddOns.GetAddOnMetadata`, `dev` dans le dépôt (jeton non remplacé).
- Pas de build. En jeu : `/raidloot test <lien>` affiche son propre score, à comparer au tooltip FLB.

## Architecture

Chaque fichier reçoit `local ADDON, ns = ...`. Tout passe par `ns`, aucune globale sauf `RaidLootDB`, `SLASH_RAIDLOOT*`.

| Fichier | Rôle | Testable hors jeu |
|---|---|---|
| `Locales/*.lua` | `ns.L`, repli sur la clé | oui |
| `Config.lua` | options par défaut (`Config.DEFAULTS`), `RaidLootDB` | oui |
| `Comm.lua` | protocole : sérialisation `^`, `-` = nil, 255 octets max, `PackLoot`, dispatch | oui |
| `Score.lua` | seul accès à FLB ; `Score.api` injectable pour les tests | oui |
| `Session.lua` | objets d'un loot, scores et choix par joueur | oui |
| `Ranking.lua` | tri : groupe (need > off > none > pass > noaddon), gain utile, malus équité, % BiS croissant, nom | oui |
| `Loot.lua` | ML : `LOOT_OPENED` → filtre qualité + équipable → session → `LOOT` au groupe ; dédoublonnage par GUID du corps ; slots gardés dans `item.slots` pour l'attribution | `Filter`/`SourceKey` purs ; reste via stub |
| `Interest.lua` | demande d'intérêt : popup si gain utilisable (ou upgrade selon `popupOnlyUpgrades`), timeout `popupTimeout`, réponse → `CHOICE` au ML ou stockage local si on est le ML | oui (popup via stub) |
| `UI/Popup.lua` | cartes sombres empilées en haut de l'écran, recyclées ; gains colorés, barre de compte à rebours (`OnUpdate` + `GetTime`), boutons Besoin / Off-spé / Passer | via stub (`WowStub.Widget`) |
| `UI/Theme.lua` | `ns.UI` : palette sombre (`COLORS`, `PILLS`, `BUTTONS`), textures plates `SetColorTexture`, bordure 1 px, boutons, pastilles, barres, interrupteurs, défilement à la molette, icône d'objet avec tooltip, couleur de qualité lue dans le lien | via stub |
| `Present.lua` | présentation pure : `Kind` / `ChoiceLabel` / `FormatRow`, `Split` (sans addon à part), `Counts`, `Responses`, `ItemStatus`, `GainBar`, `TimeLeft` | oui |
| `UI/MainWindow.lua` | fenêtre unique `RaidLootFrame` (740 × 480 min, 530 en mode compact, 1400 × 1000 max ; poignée en bas à droite, `SetResizeBounds` ou repli `SetMinResize`), position et taille dans `RaidLootDB.window`, Échap ferme ; onglets Loot / Historique / Options ; `Show(tab)`, `Toggle(tab)`, `Refresh` (onglet affiché seulement), `Layout` (chaque onglet a `Layout(largeur, hauteur)`) | via stub |
| `UI/LootTab.lua` | objets de toutes les sessions groupés par boss (statut par objet), en-tête (compteurs, temps restant), classement avec barre de gain (colonne Gain élargie avec la fenêtre : `Present.Columns`), ligne « Sans addon / Sans FLB », boutons Annoncer et Donner (2 clics : choisir la ligne, puis « Confirmer ? ») ; bouton ‹ › pour masquer la liste (mode compact, gardé dans `RaidLootDB.window.compact`) ; session d'un autre ML = lecture seule (sans boutons, roster supposé équipé) ; état vide | via stub |
| `Tooltip.lua` | top 3 (`Ranking.Top`) ajouté au tooltip d'objet (`GameTooltip`, `ItemRefTooltip`) si une session contient l'objet (la plus récente via `ns.sessionOrder`) ; hook `TooltipDataProcessor` (`data.id`), repli `OnTooltipSetItem` | oui (via stub) |
| `Announce.lua` | top 3 en chat (`C_ChatInfo.SendChatMessage`, repli `SendChatMessage`) sur RAID / PARTY, affichage local en solo ; lignes partagées avec le tooltip (`Tooltip.TopLines`) | oui (via stub) |
| `Award.lua` | attribution : `LootTab.Give` (2 clics) → `GiveMasterLoot(slot, candidat)` si l'API existe et que le corps est ouvert ; sinon enregistrement « manuel ». Annonce en chat, `item.awarded`, `ns.received` (objets reçus ce soir, colonne « Reçus », malus équité) | oui (API master loot simulée seulement dans `award_spec`) |
| `History.lua` | `RaidLootDB.history[soirée]` = liste `{time, itemID, link, player, gain, choice, boss}` ; soirée = date de `time - 6 h` (un raid après minuit reste sur sa soirée) ; `ReceivedTonight` recharge `ns.received` au login ; export texte ; `Summary` (résumé par joueur, lignes coupées sous 255 octets) et `Announce` (`/raidloot report`) ; `Remove` / `RemoveNight` : retire aussi l'attribution de la session (`sid` gardé dans l'entrée) et recalcule `ns.received` | oui |
| `UI/HistoryTab.lua` | soirées à gauche (`History.NightLabel` : « Ce soir », jour de la semaine), tableau heure / objet / joueur (couleur de classe, `class` gardée dans l'historique) / gain / choix / boss ; « Exporter » bascule vers une zone de texte sélectionnée ; « Annoncer » envoie le résumé de la soirée affichée ; suppression d'une ligne (bouton x) ou de la soirée, en 2 clics (`Tab.confirm`) | via stub |
| `Check.lua` | `/raidloot check` : `HELLO` au groupe, rapport après `Check.DELAY` (3 s) : prêts, sans RaidLoot, sans FLB (API < `Score.MIN_API`), version ancienne (`Check.Older`, comparaison numérique) ; affiché en local | oui |
| `Diag.lua` | `/raidloot diag` : présence de `GiveMasterLoot` / `GetMasterLootCandidate`, valeurs brutes des deux `GetLootMethod` (secrètes et erreurs affichées sans planter), candidats du 1er slot si un corps est ouvert, mode d'attribution | oui |
| `Options.lua` | modèle des options réglables (`Options.ITEMS` : section, bornes, pas, affichage ; `SECTIONS`, `InSection`) ; `Step` sans dérive des décimales, `Toggle` ; rafraîchit la fenêtre et le bouton de minicarte | oui |
| `UI/OptionsTab.lua` | 4 blocs (Butin, Popup, Équité, Accès), interrupteurs et sélecteurs − / + (pas de curseur : modèles peu fiables sur ce client), raccourci lu par `GetBindingKey` | via stub |
| `UI/MinimapButton.lua` | bouton maison (textures Blizzard, modèle `BetterCharacterStats/FoofiMinimap.lua`) : clic = Loot, clic droit = Options, glisser = angle `minimapAngle` ; `Position` / `AngleTo` purs | oui (calcul) ; reste via stub |
| `UI/OptionsPanel.lua` | page minimale dans Options > AddOns : bouton « Ouvrir RaidLoot » | via stub |
| `Bindings.xml` | raccourci `RAIDLOOT_TOGGLE` → `SlashCmdList.RAIDLOOT("show")` (chargé sans entrée au `.toc`, comme FLB) | non |
| `Core.lua` | événements, handlers réseau, slash, détection master looter | via `tests/wow_stub.lua` |

Protocole (préfixe `RaidLoot`) : `HELLO` → `HI^version^flbApi` ; `SHARE^sid^boss` (ML → RAID, seulement si `rankingVisibleToRaid`, avant `LOOT`) ; `LOOT^sid^lien...` (ML → RAID) ; `SCORE^sid^itemID^gainMain^gainOff^spec^pctBis` et `CHOICE^sid^itemID^need|off|pass` (membre → ML en whisper, ou → RAID si la session est partagée ; le ML diffuse aussi son propre `SCORE`) ; `AWARD^sid^itemID^joueur` (ML → RAID, session partagée seulement ; accepté du seul ML). L'attribution est aussi annoncée en chat.

## Conventions

- Logique pure dans les modules testables ; API WoW seulement dans `Core.lua` (ou des fonctions appelées à l'exécution, jamais au chargement).
- Aucune globale hors `RaidLootDB` et `SLASH_RAIDLOOT*` : le test « Globals » (`core_spec`) le vérifie contre `BASELINE_GLOBALS` (pris au démarrage de `tests/run.lua`).
- Toute nouvelle logique arrive avec ses tests dans `tests/*_spec.lua`, ajoutés à la liste de `tests/run.lua`.
- Nouveau fichier addon : l'ajouter au `.toc` et à `LOGIC_FILES` / `ALL_FILES` dans `tests/framework.lua`.
- API WoW : avant d'appeler une fonction du jeu, vérifier qu'un addon installé l'utilise sur ce client (grep dans `AddOns`). Le stub `tests/wow_stub.lua` ne doit simuler que des fonctions vérifiées : un stub trop généreux a caché `GetItemIcon`, absent du client (utiliser `ns.UI.ItemIcon` → `C_Item.GetItemIconByID`).
- Noms de joueurs : `GetRaidRosterInfo` et les expéditeurs d'addon renvoient `Nom-Royaume` (royaume : `Méphisto`), et `Ambiguate` ne retire pas le royaume sur ce client. Tout nom passe par `ns.ShortName` (coupe à `-`) avant de servir de clé.
- Valeurs secrètes : ce client a `issecretvalue`. Toute valeur lue d'une API sensible (loot method…) passe par `ns.IsSecret` avant comparaison.
- Git : toujours commiter sur `master`, jamais de branche. Commit seulement sur demande.
- Indentation 4 espaces. Pas de commentaires superflus.
- Slash : `/raidloot`, `/rloot` (pas `/rl`, souvent pris par les macros de reload). Sans argument : ouvre la fenêtre ; `help` liste les commandes.
- Globales autorisées en plus : `RaidLoot_OnAddonCompartmentClick` (`## AddonCompartmentFunc`), `BINDING_HEADER_RAIDLOOT`, `BINDING_NAME_RAIDLOOT_TOGGLE`.
- Liens d'objet : la couleur est nommée (`|cnIQ4:`), pas en hexa (`|cffa335ee`). Couleur d'un lien : `UI.LinkColor` (gère les deux).
- Pas de `:upper()` sur un texte traduit ou un nom de boss : `string.upper` casse les accents (« ACCèS »).

## À vérifier en jeu

- Mode de butin : `C_PartyInfo.GetLootMethod` **confirmé en jeu** : renvoie `2, 0, 1` quand le joueur est ML (méthode, index groupe, index raid ; index groupe 0 = le joueur, l'index raid est donné même hors raid, donc il n'est lu qu'avec `IsInRaid()`). Repli `GetLootMethod` (texte `"master"`). Valeur secrète ou API absente → chef de groupe (`UnitIsGroupLeader`). `GetMasterLootCandidate` / `GiveMasterLoot` : aucun addon installé ne les utilise, non vérifiés. Absents → `Award` passe en mode manuel. À tester : `/raidloot diag` (hors loot, puis corps ouvert en master loot).
- Unité de `GetGain` : supposée fraction (0.05 = 5 %, cohérent avec `UPGRADE_GAIN`). Confirmer avec `/raidloot test`.

## Décisions en attente des officiers

Valeurs par défaut dans `Config.DEFAULTS`, à ajuster après leur retour : qualité min (épique = 4), classement visible du ML seul (`rankingVisibleToRaid = false`, réglable dans Options > Butin), popup seulement si upgrade, Besoin main spé avant Off-spé, malus équité à 0, install obligatoire.

## État (mettre à jour en fin de session)

- 2026-12-29 : base posée (Config, Comm, Score, Session, Ranking, Core, `/raidloot test`), 48 tests verts, commit initial. Jonction `...\AddOns\RaidLoot` → `C:\Codage\RaidLoot` pour tester en jeu (`/reload` suffit, sauf ajout au `.toc`).
- 2026-12-29 : détection du loot (`Loot.lua`) : seul le ML agit, en groupe ou raid ; il se score lui-même en local (pas de whisper à soi), les autres ignorent leur propre `LOOT`. 60 tests verts. Signatures `GetLootSlotInfo` (qualité = 5e retour) et `GetLootSourceInfo` confirmées via QuestieTrace.
- 2026-12-29 : popup d'intérêt + `CHOICE` (`Interest.lua`, `UI/Popup.lua`). Pas de réponse au timeout = aucun message (le ML voit « sans réponse »). `/raidloot test` ouvre aussi la popup (test visuel solo). 73 tests verts. Rendu visuel jamais vu en jeu.
- 2026-12-29 : fenêtre de classement. Le ML envoie `HELLO` avant `LOOT` ; `HI` remplit `ns.roster` (le ML s'y inscrit au login). Statuts : sans addon / sans FLB / en attente / sans réponse. `Ranking.BuildRows` liste tous les membres du groupe (+ ceux partis après avoir répondu). `/raidloot show` bascule la fenêtre ; `/raidloot test` l'ouvre aussi. Corrigé après test en jeu : `GetItemIcon` absent (→ `C_Item.GetItemIconByID`), lecture de `C_PartyInfo.GetLootMethod`. 87 tests verts.
- 2026-12-29 : tooltip top 3 (`Tooltip.lua`). Seul le ML a les scores, donc seul lui voit le top 3. Sans pass, sans addon, ni gain nil. 94 tests verts. Jamais vu en jeu.
- 2026-12-29 : annonce /raid (`Announce.lua`) : bouton « Annoncer » de la fenêtre + `/raidloot announce`, pour l'objet affiché. Une ligne d'en-tête avec le lien puis une ligne par joueur. 103 tests verts. Jamais vu en jeu.
- 2026-12-29 : attribution (`Award.lua`), clic sur une ligne + confirmation. Objets en double : un slot par copie. 113 tests verts. Jamais vu en jeu ; API master loot non vérifiée.
- 2026-12-29 : historique (`History.lua`, `UI/HistoryWindow.lua`). Nom du boss = cible morte au moment du loot (`UnitNameFromGUID` n'est vu que dans un commentaire de QuestieTrace, pas utilisé). Test anti-globales ajouté. 123 tests verts. Jamais vu en jeu.
- 2026-12-29 : page d'options : qualité min (inhabituel → légendaire), popup seulement pour les améliorations, délai de réponse (15 → 120 s), malus équité (0 → 10 %). `rankingVisibleToRaid` reste dans `Config.DEFAULTS` mais n'est pas exposée : la fonction n'existe pas. 132 tests verts. Jamais vu en jeu.
- 2026-12-29 : refonte UX/UI d'après la maquette validée (https://claude.ai/artifact/6H31zPMP919cAcBpqrP9SC) : une fenêtre à 3 onglets, style sombre plat, options dans l'addon, popup avec compte à rebours, bouton de minicarte, menu des addons, raccourci. Attribution en 2 clics dans la fenêtre (plus de `StaticPopup`). 149 tests verts. Jamais vu en jeu.
- 2026-12-29 : classement visible du raid (option, désactivée par défaut) : messages `SHARE` / `AWARD`, scores et choix diffusés au raid, vue en lecture seule chez les membres. Fenêtre redimensionnable et mode compact (liste des objets masquée). 165 tests verts. Jamais vu en jeu.
- 2026-12-29 : rapport de fin de soirée (`/raidloot report`, bouton « Annoncer » de l'historique) et vérification d'installation (`/raidloot check`). 176 tests verts. Jamais vu en jeu.
- 2026-12-29 : `/raidloot diag` (API master loot) et nettoyage de l'historique (ligne ou soirée, 2 clics ; l'objet redevient attribuable). Suppression non diffusée aux membres d'une session partagée. 186 tests verts. Jamais vu en jeu.
- 2026-12-29 : préparation CurseForge (`.pkgmeta`, workflow de release, `LICENSE` All Rights Reserved, `README.md`, version lue dans le `.toc`). 188 tests verts.
- Prochaines étapes : vérifier le rendu en jeu (`/reload`, `/raidloot test <lien>`, `/raidloot`), puis tests à 2 joueurs en master loot (avec et sans partage), réglages par défaut selon le retour des officiers.
