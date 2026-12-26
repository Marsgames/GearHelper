# Suivi des releases

Quel commit reçoit quel tag, et ce qui est prévu. Le détail des fonctionnalités est dans [ROADMAP.md](ROADMAP.md).

## Publiées (taguées)

| Tag | Commit | Contenu |
| --- | --- | --- |
| `3.3.17` | `1994c0d` | Mise à jour des .toc |
| `3.3.18` | `4ad8e06` | Commandes slash (le workflow de release avait échoué) |
| `3.3.19` | `2614464` | Auto-équipement, Interface 120200 — GearHelper 3.3.19, GH_Utils 1.2, GH_Social 1.0 |

## Prévues

| Tag | Contenu | Commit à taguer | État |
| --- | --- | --- | --- |
| `3.3.20` | Récompenses de quête (#152), poids de stats 12.1.7 (#154), GH_Social 1.1 (#155) | Le commit de merge de la dernière des PR #154 et #155 | #152 fusionnée, #154 et #155 ouvertes, à tester en jeu |
| `3.3.21` | Scores sur la fiche personnage (#156) | Le commit de merge de #156 | PR ouverte, à tester en jeu |
| `3.3.22` | Événements de quête | — | À préciser : la détection et la suggestion de récompense sont déjà dans la 3.3.20 |
| `3.3.23` | Page de remerciements (#158) ; réorganisation des options à faire | Le merge de #158 et du passage du `.toc` en 3.3.23 | PR ouverte, à tester en jeu |
| `3.4.0` | Notification de mise à jour (`GH_UpdateAddon`) | — | À faire |

## Taguer une version

1. Vérifier que `## Version` dans `GearHelper/GearHelper.toc` **à ce commit** est égal au tag, sinon la CI refuse de publier.
2. Taguer le commit de la table, même si `develop` a avancé depuis :

   ```bash
   git fetch origin
   git tag -a 3.3.20 -m "3.3.20" <commit>
   git push origin 3.3.20
   ```

3. Pousser le tag publie sur CurseForge, en release, les addons modifiés depuis le tag précédent.
4. Reporter le commit dans la table « Publiées ».

Ne pas fusionner la PR d'une version avant que le commit de la version précédente soit identifié : après le merge de #156, le `.toc` passe en 3.3.21.

## Versions des autres addons

`GH_Utils` et `GH_Social` ont leur propre `## Version`. L'augmenter quand l'addon change.
