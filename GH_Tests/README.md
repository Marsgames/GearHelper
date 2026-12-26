# Tests en jeu

1. Installer [WoWUnit](https://github.com/Jaliborc/WoWUnit) depuis CurseForge.
2. Lier ce dossier dans les addons du jeu :

   ```bash
   ln -s "$PWD/GH_Tests" "/Applications/World of Warcraft/_retail_/Interface/AddOns/GH_Tests"
   ```

3. Se connecter : les tests tournent à la connexion et à chaque changement d'équipement. Le résultat s'affiche dans la fenêtre de WoWUnit.

Les tests de logique pure restent dans `tests/` (`lua tests/run.lua`).
