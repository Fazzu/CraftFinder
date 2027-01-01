# CraftFinder

CraftFinder is an Ashita v4 add-on for Final Fantasy XI on CatsEyeXI. It is a helper you open inside your Mog House. It looks at what is in your inventory and shows what you can craft from it, one craft at a time.

Written by Neener, for Fazzu. It has **not been tested in the game yet**. Please read "Check before a peek test" at the bottom before trying it.

## What it does

- Opens a window with a tab for each craft: Woodworking, Smithing, Goldsmithing, Clothcraft, Leathercraft, Bonecraft, Alchemy and Cooking. Each tab shows your skill level in that craft.
- For the craft you picked, it lists the recipes you can make right now from your inventory. For each recipe it shows how many times you can make it. That number is limited by the ingredient you have the least of, and the crystal counts too.
- Open a recipe to see each ingredient and the crystal, with how many you have and how many it needs.
- If a recipe needs a key item (for example a special recipe unlocked by a key item), it checks whether you have it. If you don't, the recipe is not counted as makeable.
- Shows the crystals that craft uses, and how many of each are in your inventory. This is information only.
- Lists the items that matter for the chosen craft in your inventory and in each Mog House storage bag you can use: Mog Satchel, Mog Sack, Mog Case, Mog Safe, Mog Safe 2, Storage and Mog Locker. A bag you can't use (capacity 0, such as a Mog Locker that reads 0 of 0) is not shown.
- **Click to move:** click an item in any storage bag to move it to your Inventory. Click an item in the Inventory list to move it to the bag chosen in the **Send inventory items to:** drop-down next to the Inventory label. That drop-down lists only bags you can use and starts on Mog Satchel. Items never move straight from one bag to another bag.
- Each bag name is blue, and the instruction after it is yellow.
- A checkbox chooses whether a click moves the whole stack or just 1. Holding Shift while clicking does the opposite of the checkbox.
- Only one move happens at a time. After a click, CraftFinder waits for the server to confirm the move before it allows another. If the server doesn't confirm within 5 seconds, it unlocks and shows an error. It never tries again by itself.
- There is no "move all", no queue and no batch. Every move needs its own click.
- An optional checkbox also lists recipes you can't make yet but already have some ingredients for.

## Safety rules

These rules are also written at the top of `craftfinder.lua`.

1. Your inventory, storage bags, skill levels, key items and Mog House status are only **read** from the game on your own computer.
2. Recipes come only from CraftFinder's own file, `recipes.lua`.
3. CraftFinder does not use Trove and never sends Trove's recipe request or any other add-on's custom request.
4. The **only** thing CraftFinder ever sends to the server is one normal item move, and only right after you click an item in its window. It is the same move the game makes when you move an item between bags yourself. It only moves items between Inventory and one of your Mog House storage bags (Mog Satchel, Mog Sack, Mog Case, Mog Safe, Mog Safe 2, Storage or Mog Locker), never from one bag straight to another.
5. Only one move waits at a time. Nothing is queued, batched or retried automatically.
6. No timers send anything. CraftFinder never starts a synthesis and never takes anything from a moogle.
7. Crystals are never moved by CraftFinder. Equipped items and items up for bazaar are not moved either.
8. No internet access. CraftFinder writes no files.
9. The window only works inside your Mog House. If you leave, it closes by itself, forgets any move it was waiting on, and sends nothing.

## Why CatsEye would call this Tier 1

CatsEye's add-on policy is here: https://catseyexi.com/addon-policy

- An add-on that only reads and shows information, and never sends anything to the server, is **Tier 2 (Information)**. Those are allowed by default.
- An add-on that sends actions to the server is **Tier 1 (Sanctioned)**, even when those actions are the same ones the normal game could send. Tier 1 add-ons must be on the approved list or reviewed first.

CraftFinder's click-to-move sends a normal item move, so CraftFinder is **Tier 1**. If the click-to-move feature were removed, it would only show information and would be **Tier 2**.

**Before regular use, CraftFinder must be submitted for review at https://ffxiprivateservers.com/addons.** CatsEye staff announced on December 14, 2026 that add-on reviews go through that page.

## Shopping list

Open a recipe and click **Make Shopping List** below its ingredients. A small window, **CraftFinder - Shopping List**, shows the recipe and how much of each ingredient and the crystal you need for one synth. Every half second it checks your inventory and storage bags. A line turns green when you have enough, and it says **All gathered!** when every line is green. It counts Inventory plus every storage bag. Mog Safe, Safe 2, Storage and Locker are only readable in the Mog House, so outside it the list uses their last counts from there.

This window stays open when you leave the Mog House or change zones. Making a new list replaces the old one. The list only shows information: it doesn't move or buy anything. It is forgotten when CraftFinder is unloaded or reloaded.

## Install and load

1. The folder is on your Desktop as `CraftFinder`. It is **not** installed in Ashita.
2. When you want to try it, copy (or rename) the folder into your Ashita add-ons folder so it is named `craftfinder` (lowercase):
   `C:\catseyexi\catseyexi-client\Ashita\addons\craftfinder`
   The folder must contain `craftfinder.lua`, `logic.lua` and `recipes.lua`.
3. Log in, go inside your Mog House, and type:
   `/addon load craftfinder`
4. Type `/cf` to open the window.
5. To remove it after a peek test, type `/addon unload craftfinder` and move the folder back out of the add-ons folder.

## Commands

| Command | What it does |
|---|---|
| `/cf` | Opens CraftFinder. If it is already open, closes it. Only opens inside your Mog House. |
| `/craftfinder` | Same as `/cf`. |
| `/cf close` | Closes the window. |
| `/cf help` | Shows a short reminder in chat. |
| `/cf debug` | Shows the Mog House checks in chat. |
| `/shop` | Opens your last shopping list from anywhere, inside or outside the Mog House. If it is already open, closes it. |
| `/shopping` | Same as `/shop`. |

Commands are not case-sensitive, so `/CF` works too. `/cf` does not take over other commands that start with the same letters.

You can also close the window with its X button. Typing `/cf` opens it again.

## Mog House check

CraftFinder checks whether you are inside your Mog House by reading the game's zone flags in memory, the same read-only way LuAshitacast and bagdump do. One bit of those flags (0x100) is set while you are inside your Mog House. If the check cannot be done, CraftFinder treats you as outside and will not open. It also closes when you zone or log out.

## Files

| File | What it is |
|---|---|
| `craftfinder.lua` | The add-on itself: window, commands, Mog House check and click-to-move. |
| `logic.lua` | Recipe matching and the item-move packet layout. |
| `recipes.lua` | The recipe list. |
| `README.md` | This file. |
| `REVISIONS.md` | What changed in each version and what is planned. |
| `tests\` | Test scripts that run outside the game. Ashita does not load them. |

## Recipe data credit

The recipes were generated from LandSandBoat's public synth recipe table:
https://github.com/LandSandBoat/server/blob/base/sql/synth_recipes.sql

LandSandBoat is licensed under the GNU General Public License version 3 (GPL-3). Credit: LandSandBoat Dev Teams.

Desynthesis recipes and recipes that LandSandBoat leaves switched off are not included. **CatsEyeXI may have its own custom recipes that are not in this list.** Item names are read from the game itself.

## Check before a peek test

- **Item-move packet:** the move uses packet 0x029 with this layout: quantity, source bag, destination bag, source slot, destination slot 0x52 (next free slot). This matches LandSandBoat's server source and the XiPackets documentation, but it has not been tried on CatsEye.
- **Mog House detection:** check that the window opens inside your Mog House, refuses to open outside, and closes by itself when you walk out. The Mog Garden is probably not counted as inside.
- **Mog Satchel:** check that moving between Inventory and the Mog Satchel works from inside your Mog House on CatsEye, and that the satchel shows its items.
- **Other storage bags (version 1.3):** check that each bag you can use shows up in the right order, that a bag you can't use is hidden, that clicking a bag item moves it to Inventory, and that clicking an inventory item sends it to the bag picked in "Send inventory items to:".
- **Move confirmation:** check that after one click, the next click works once the first move shows up, and that a failed move unlocks after about 5 seconds.
- **Skill levels and key items:** check that the tabs show the right skill levels, and that recipes needing a key item behave sensibly.
- **Custom recipes:** recipes unique to CatsEye will not appear.
- Remember it is Tier 1 because of click-to-move, so it needs review at https://ffxiprivateservers.com/addons before regular use.
