# Suivi des releases

Quel commit reçoit quel tag, et ce qui est prévu. Le détail des fonctionnalités est dans [ROADMAP.md](ROADMAP.md).

## Publiées (taguées)

| Tag      | Commit    | Contenu                                                                            |
| -------- | --------- | ---------------------------------------------------------------------------------- |
| `3.3.17` | `1994c0d` | Mise à jour des .toc                                                               |
| `3.3.18` | `4ad8e06` | Commandes slash (le workflow de release avait échoué)                              |
| `3.3.19` | `2614464` | Auto-équipement, Interface 120200 — GearHelper 3.3.19, GH_Utils 1.2, GH_Social 1.0 |
| `3.3.20` | `320f297` | Hotfix : librairies Ace3 de GH_Utils — GH_Utils 1.2.1 |

## Prévues

| Tag     | Contenu                                                                         | Commit à taguer                                       | État                                                                             |
| ------- | ------------------------------------------------------------------------------- | ----------------------------------------------------- | -------------------------------------------------------------------------------- |
| `3.3.21` | Hotfix : Interface `120107, 120200`, appel à `RegisterSlashCommands` retiré — GearHelper 3.3.21, GH_Utils 1.2.2, GH_Social 1.0.1 | `7b2fcd4` (`hotfix/3.3.21`) | Taguée en local, à pousser |
| `3.4.0` | Récompenses de quête (#152), poids de stats 12.1.7 (#154), GH_Social 1.1.0 (#155) | `841ab5e` | Fusionnées (#152, #154, #155), à tester en jeu |
| `3.5.0` | Scores sur la fiche personnage (#156)                                           | `c3369db` | Fusionnée, à tester en jeu |
| `3.6.0` | Page de remerciements (#158), réorganisation des options (#159) | `7cd2698` | Fusionnées (#158, #159), à tester en jeu |
| `3.7.0` | Notification de mise à jour, versions des addons en majeur.mineur.fix | `09d354c` | Avec le hotfix 3.3.20, GH_Utils à passer en 1.2.3 — à tester en jeu |
| `3.7.1` | Templates personnalisés (#146), moins d'actions bloquées (#144) — GH_Utils à passer en 1.2.4 | `954e39f` | Avec le hotfix 3.3.20 — à tester en jeu |

**À faire avant de taguer `3.4.0` et les suivantes** : les commits ci-dessus n'ont pas le hotfix `3.3.21`. Tels quels, ils repasseraient en Interface `120200` seule (addons incompatibles en 12.1.7) et ramèneraient l'appel à `RegisterSlashCommands`. Reporter le hotfix (`.toc`, `deploy.py`, `GH_Core.lua`), revoir les numéros de version des `.toc`, puis mettre à jour les commits de la table.

## Taguer une version

Le script fait tout : il vérifie le commit, ouvre la PR vers `master`, puis pousse le tag.

```bash
python3 release.py 3.4.0 841ab5e --dry-run
```

Sans `--dry-run`, il demande de retaper le tag avant de publier. Ensuite, fusionner la PR vers `master` et reporter le commit dans la table « Publiées ».

Les tests se lancent avec `lua tests/run.lua`.

À la main, si besoin :

1. Vérifier que `## Version` dans `GearHelper/GearHelper.toc` **à ce commit** est égal au tag, sinon la CI refuse de publier.
2. Taguer le commit de la table, même si `develop` a avancé depuis :

   ```bash
   git fetch origin
   git tag -a 3.4.0 -m "3.4.0" <commit>
   git push origin 3.4.0
   ```

3. Pousser le tag publie sur CurseForge, en release, les addons modifiés depuis le tag précédent.
4. Reporter le commit dans la table « Publiées ».

Le `.toc` de chaque commit à taguer porte déjà le bon numéro (historique de `develop` réécrit pour cela). Taguer dans l'ordre des versions : la CI compare avec le tag précédent. Pour les prochaines versions, passer le `.toc` au bon numéro dans la PR elle-même.

## Versions des autres addons

`GH_Utils` et `GH_Social` ont leur propre `## Version`. L'augmenter quand l'addon change. Toutes les versions suivent le format majeur.mineur.fix.

Un seul tag, au numéro de GearHelper, publie tous les addons dont le dossier a changé depuis le tag précédent. `GH_Utils` et `GH_Social` n'ont pas de tag à eux.
