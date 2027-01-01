# CraftFinder - Revisions

Written by Neener, for Fazzu.

## Done in version 1.1 (Jan 1, 2027, during the peek test)
- Mog House check fixed. It now uses the zone-in info the game sends (the same check XIUI and zonename use). Before any zone-in it falls back to the memory flag, then to whether Mog Safe/Storage are open. Added `/cf debug` to show each check.
- Word wrap added so text stays inside the window. That covers the top area, both panels, and both checkbox labels (now wrapped text beside the box; clicking the words still ticks it).
- Recipe headers now show just the name. A wrapped line underneath says "Makes N each - you can make it X times" or "can't make yet".
- The GitHub copy (Fazzu/CraftFinder) still has version 1.0. Update it after the peek test is signed off.

## Planned for version 2 (not built yet)
1. **Synergy / CatsEye custom recipes.** Add CatsEye's custom recipes from the BG Wiki that use normal crafts (for example Dragon Fruit Pie, Rolanberry Cheesecake, Aether Key, Prismatic Key, Dragon Essence) under the matching craft tab. Mark will decide whether anything that uses the Synergy Furnace itself is included.
2. **Make Shopping List button** at the bottom of an opened recipe. It opens a read-only shopping list window showing every ingredient and crystal still needed. Each line turns green as you gather it, based on what's in your inventory.
3. **The shopping list works outside the Mog House.** It stays open while you go out gathering. The main CraftFinder window is still Mog House only.
4. **Only one shopping list at a time.** Making a new one replaces the old one.
5. **`/shop` (or `/shopping`) reopens the last shopping list** if it was closed by accident. Both are checked and free: not used by anything in the add-ons folder, on CatsEye's approved list, or in public Ashita add-ons. `/sl` is taken (Stinkshell), and `/sh` is the game's shout command.
6. **Built inside CraftFinder,** not as a separate add-on.

## Safety rules stay the same for version 2
- The shopping list only reads and displays. It never moves, buys, or sends anything.
- The only server send in the whole add-on is still the single item move you click, inside the Mog House.
- After version 2 is built: peek test, then submit it for review at https://ffxiprivateservers.com/addons.
