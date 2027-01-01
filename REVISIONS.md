# CraftFinder - Revisions

Written by Neener, for Fazzu.

## Done in version 1.1 (Jan 1, 2027, during the peek test)
- Mog House check fixed. It now uses the zone-in info the game sends (the same check XIUI and zonename use). Before any zone-in it falls back to the memory flag, then to whether Mog Safe/Storage are open. Added `/cf debug` to show each check.
- Word wrap added so text stays inside the window. That covers the top area, both panels, and both checkbox labels (now wrapped text beside the box; clicking the words still ticks it).
- Recipe headers now show just the name. A wrapped line underneath says "Makes N each - you can make it X times" or "can't make yet".
- GitHub (Fazzu/CraftFinder) has version 1.1. Version 1.2 (the shopping list) isn't pushed yet; it gets reviewed first.

## Done in version 1.2 (Jan 1, 2027)
- **Make Shopping List button** at the bottom of an opened recipe. It opens a read-only shopping list window with the ingredients and crystal needed for one synth. Each line turns green when your inventory has enough.
- **The shopping list works outside the Mog House.** It stays open while you go out gathering, even when you zone. The main CraftFinder window is still Mog House only.
- **Only one shopping list at a time.** Making a new one replaces the old one.
- **`/shop` (or `/shopping`) reopens or hides the last shopping list** from anywhere. Both were checked and free: not used by anything in the add-ons folder, on CatsEye's approved list, or in public Ashita add-ons. `/sl` is taken (Stinkshell), and `/sh` is the game's shout command.
- **Built inside CraftFinder,** not as a separate add-on. The shopping list only reads and displays; it never moves, buys, or sends anything.

## Done in version 1.3 (Jan 1, 2027; not on GitHub yet, gets reviewed first)
- The "Send inventory items to:" picker now sits on its own lines under the Inventory label, centered, so the drop-down no longer crowds the scroll bar. The version number now reads 1.3.0.
- The full-stack checkbox hint now spells out what Shift does: "hold Shift to move just 1 item" when it is on, and "off: a click moves 1 item; hold Shift to move the whole stack" when it is off.
- Expanded recipes: the "can't make yet" part after "Makes N each" is gone, and ingredient and crystal lines read just "0/1" instead of "have 0 / need 1", in both the expanded recipes and the Shopping List window.
- Shopping List note now reads "Amounts for one synth. Counts only what you have." The list now counts Inventory plus every storage bag. Satchel, Sack and Case are read live anywhere; Mog Safe, Safe 2, Storage and Locker are read in the Mog House and their last counts are used outside it.
- When a move times out, the message now adds "(Your storage space may be full.)"
- Shopping List lines say where each ingredient is: "(inv)" when your inventory alone has enough; otherwise inventory (if any) plus each bag holding some, e.g. "Fiend Blood: 4/1 (satchel, sack)". Short names: inv, satchel, sack, case, safe, safe2, storage, locker.
- **All Mog House storage bags.** The right-hand panel lists Inventory first, then one section for each storage bag you can use, in this order: Mog Satchel, Mog Sack, Mog Case, Mog Safe, Mog Safe 2, Storage, Mog Locker. Each section lists only the items that matter for the chosen craft, the same way as before.
- **Bags you can't use are hidden.** A bag with a capacity of 0 (for example a Mog Locker that reads 0 of 0), or one that isn't loaded, isn't drawn at all.
- **Click to move:** clicking an item in any bag moves it to Inventory. Clicking an item in Inventory moves it to the bag picked in the new "Send inventory items to:" drop-down, centered under the Inventory label. The drop-down lists only bags you can use and starts on Mog Satchel.
- **Section labels:** each bag name is blue, and the dash and instruction after it stay yellow.
- **Safety:** moves still go only between Inventory and one storage bag, never from one bag straight to another, and never to or from wardrobes or temporary items. Still one item-move packet (0x029) per click, one move at a time, confirmed by the server with the 5-second timeout, Mog House only, crystals never moved, equipped and bazaar items blocked, and the full-stack checkbox and Shift work as before. "Can make now" still counts Inventory only. Stack merging is not added.

## Planned for version 2 (not built yet)
1. **Synergy / CatsEye custom recipes.** Add CatsEye's custom recipes from the BG Wiki that use normal crafts (for example Dragon Fruit Pie, Rolanberry Cheesecake, Aether Key, Prismatic Key, Dragon Essence) under the matching craft tab. Fazzu will decide whether anything that uses the Synergy Furnace itself is included.
2. **Multiple shopping lists.** Let you keep shopping lists for two or three recipes at once, for farming trips where one area (the same logs, for example) covers materials for several recipes. Right now it's one recipe, one shopping list at a time.
   - **Cap: three shopping lists at most** at the same time (decided by Fazzu, Jan 1, 2027).
   - **Restoring with `/shop`:** it checks which shopping list windows are already open and reopens only the missing ones from the current set, with no duplicates. Any list that's already open stays as it is.
   - Open question: would CatsEye's devs approve it? Ask during the add-on review before building it.
3. **Stack merging on moves.** Right now every move asks the server for a fresh empty slot, so moves never join an existing stack, and a full bag makes the move time out. The fix: when the other side already has a partial stack of the same item, aim the move at that stack's slot. The server then fills it up to the stack limit and leaves any extra where it came from. (The server only merges when a whole stack is moved; moving just one out of a bigger stack always starts a new stack.)
4. **Recipe lists that count your bags.** The left-side lists ("can make now" and "have some ingredients") still count Inventory only, because a synth can only use what is in your inventory. The idea: count the storage bags too, and mark any ingredient that's sitting in a bag so you know to pull it into your inventory before you synth.

## Safety rules stay the same for version 2
- The shopping list only reads and displays. It never moves, buys, or sends anything.
- The only server send in the whole add-on is still the single item move you click, inside the Mog House.
- After version 2 is built: peek test, then submit it for review at https://ffxiprivateservers.com/addons.
