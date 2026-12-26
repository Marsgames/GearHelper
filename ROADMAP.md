# GearHelper — Roadmap

Version publiée : **3.3.20** — commits et tags dans [RELEASES.md](RELEASES.md)

---

## Versions à venir

### 3.3.18 — Commandes slash ✅

- Réintroduction des commandes `/gh` pour accéder aux options sans ouvrir l'interface
- Commandes de base : `/gh config`, `/gh debug`, `/gh reset`

### 3.3.19 — Auto-équipement ✅

- Réactivation de `GH_AutoEquip` : équipement automatique d'un item si le score est supérieur à l'item actuellement porté
- Option pour activer/désactiver la fonctionnalité dans les options

### 3.3.20 — Hotfix librairies ✅

- Librairies Ace3 livrées avec GH_Utils

### 3.3.21 — Hotfix 12.1.7 (à publier)

- Addons compatibles avec le client 12.1.7 (Interface `120107, 120200`)
- Suppression d'un appel à une fonction inexistante au chargement (`RegisterSlashCommands`)

### 3.4.0 — Récompenses de quête ✅

- Réactivation de `GH_QuestReward` : affichage du score GearHelper directement sur les choix de récompense de quête
- Mise en évidence de la meilleure récompense pour la spé active
- Poids de stats Noxxic (patch 12.1.7)
- GH_Social 1.1 : correctifs raid finder, alerte de mention et auto-invite

### 3.5.0 — Character Frame

- Réactivation de `GH_CharacterFrame` : affichage du score global de l'équipement sur la fiche personnage
- Score par slot et score total de l'équipement équipé

### 3.6.0 — Polish options

- Ajout de la page de remerciements (`GH_Thanks`) dans les options
- Nettoyage et réorganisation de l'interface des options

### 3.7.0 — Mise à jour automatique

- Réactivation de `GH_UpdateAddon` : notification en jeu quand une mise à jour est disponible
- Lien vers la page CurseForge dans le message
- La version la plus récente est détectée auprès de la guilde et du groupe

---

## Idées à explorer (non planifiées)

### GH_Social — Reste à finir

L'acceptation automatique du ready check est codée mais aucune option ne l'active. Les textes des options ne sont pas traduits.

### Poids de stats 12.2

Relancer `GearHelper/Scraper/NoxxicScraper.py` quand Noxxic aura publié le patch 12.2.

### GH_Social — Alertes de whisper avancées

Permettre de configurer des mots-clés multiples pour l'alerte de whisper, et jouer un son personnalisable plutôt qu'une simple notification.

### GH_Social — Suivi de boss enrichi

Afficher un résumé des boss tués cette semaine directement dans le LFR Finder, avec distinction par personnage si plusieurs alts sont connectés.

### Comparaison multi-spé

Afficher le score d'un item pour toutes les spés de la classe, pas seulement la spé active — utile pour les joueurs qui changent régulièrement de rôle.

### Profils d'options exportables

Permettre d'exporter/importer un profil de poids de stats via un string, comme le font les addons de type WeakAuras.

### Support des sets d'équipement WoW

Intégration avec les sets d'équipement natifs du jeu — détecter automatiquement quel set est actif et adapter les recommandations.

---

## Décisions déjà prises

| Sujet                        | Décision                                                          |
| ---------------------------- | ----------------------------------------------------------------- |
| Découplage Core / Social     | Fait — GearHelper (core), GH_Social, GH_Utils séparés            |
| AutoEquip                    | À réactiver, désactivé par défaut (opt-in)                        |
| QuestReward                  | À réactiver, lié aux events de quête                              |
| Mise à jour automatique      | Oui, via `GH_UpdateAddon`, notification non intrusive             |
| Monétisation                 | Non — addon gratuit, donations bienvenues                         |
| Support Retail uniquement    | Oui — Interface 120107 et 120200, pas de fork Classic prévu                 |
