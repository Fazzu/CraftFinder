--[[
  ============================================================================
  CraftFinder - SAFETY RULES (please keep this block if you edit the file)
  ============================================================================
  CatsEyeXI add-on policy: https://catseyexi.com/addon-policy

  1. Inventory, satchel, skill levels, key items and the Mog House flag are
     READ from the game's memory on this computer only.
  2. Recipes come ONLY from this add-on's own local file, recipes.lua.
  3. No dependency on Trove. CraftFinder never sends Trove's custom recipe
     request, or any other add-on's custom packet.
  4. The ONLY outgoing packet this add-on can ever send is the normal
     item-move packet (0x029) for ONE item, and only right after the player
     clicks that item in the CraftFinder window. It moves items only between
     Inventory and the Mog Satchel, the same move the normal game menu makes.
  5. Only one move can be waiting for the server at a time. No queues, no
     batches, no "move all", and nothing is ever retried automatically.
  6. No timers or automatic actions that send anything. No synthesis, no
     crafting, no withdrawing from a moogle.
  7. Crystals are shown for information only. CraftFinder never moves a
     crystal, and never moves equipped or bazaar items.
  8. No internet or network access. No files are written.
  9. The window only works inside your Mog House. Leaving it closes the
     window and drops any waiting move, without sending anything.

  Because of rule 4 (click-to-move), CraftFinder is a Tier 1 (Sanctioned)
  add-on: it must be reviewed and approved before regular use. Without the
  click-to-move feature it would be Tier 2 (Information), allowed by default.
  ============================================================================
]]--

addon.name    = 'CraftFinder';
addon.author  = 'Neener (for Fazzu)';
addon.version = '1.0.0';
addon.desc    = 'Mog House helper: shows what you can craft from your inventory, one craft at a time.';

require('common');
local bit   = require('bit');
local imgui = require('imgui');

-- Load a file from this add-on's own folder (works whatever the folder is named).
local function addonFolder()
    if type(addon.path) == 'string' and addon.path ~= '' then
        local sep = addon.path:find('\\', 1, true) and '\\' or '/';
        return (addon.path:gsub('[\\/]+$', '')) .. sep;
    end
    local src = (debug.getinfo(1, 'S').source or ''):gsub('^@', '');
    return src:match('^(.*[\\/])') or '';
end

local function loadLocal(file)
    local chunk, err = loadfile(addonFolder() .. file);
    if chunk == nil then return nil, err; end
    local ok, result = pcall(chunk);
    if not ok then return nil, result; end
    return result;
end

local logic, logicErr     = loadLocal('logic.lua');
local recipes, recipesErr = loadLocal('recipes.lua');

---------------------------------------------------------------------------
-- Settings for this session (nothing is saved to disk)
---------------------------------------------------------------------------
local MOVE_TIMEOUT   = 5.0;   -- seconds to wait for the server to confirm a move
local INVENTORY      = 0;
local MOG_SATCHEL    = 5;

local state = {
    open        = { false },  -- imgui wants a table for the close button
    job         = 1,
    fullStack   = { true },   -- true = move the whole stack, false = move 1
    showMissing = { false },  -- also list recipes you are only missing a little for
    pending     = nil,        -- the one move waiting for the server, or nil
    message     = '',
    messageErr  = false,
    wasInMog    = false,
    cache       = nil,        -- last computed view
    cacheAt     = 0,
};

local function say(msg)
    print('[CraftFinder] ' .. tostring(msg));
end

local function setMessage(msg, isErr)
    state.message = msg or '';
    state.messageErr = isErr == true;
end

---------------------------------------------------------------------------
-- Mog House check (read-only memory read, the same check LuAshitacast and
-- bagdump use). Bit 0x100 of the zone flags is set while you are inside
-- your Mog House. If the check can't be done, the answer is "not inside".
---------------------------------------------------------------------------
local pZoneFlags, pZoneOffset = 0, 0;

local function initZoneFlags()
    local ok, ptr = pcall(ashita.memory.find, 'FFXiMain.dll', 0,
        '8B8C24040100008B90????????0BD18990????????8B15????????8B82', 0, 0);
    if not ok or ptr == nil or ptr == 0 then pZoneFlags = 0; return; end
    pZoneOffset = ashita.memory.read_uint32(ptr, 0x09);
    if pZoneOffset == 0 then pZoneFlags = 0; return; end
    pZoneFlags = ashita.memory.read_uint32(ptr, 0x17);
end

local function memFlagInMog()
    if pZoneFlags == 0 then initZoneFlags(); end
    if pZoneFlags == 0 then return nil; end
    local ok, inside = pcall(function ()
        local zonePointer = ashita.memory.read_uint32(pZoneFlags);
        if zonePointer ~= 0 then
            local zoneFlags = ashita.memory.read_uint32(zonePointer + pZoneOffset);
            return bit.band(zoneFlags, 0x100) == 0x100;
        end
        return false;
    end);
    if not ok then return nil; end
    return inside == true;
end

-- Mog House state from the zone-in packet (0x00A, byte 0x80 = 1 inside your
-- Mog House). This is the same read-only check the zonename add-on and
-- XIUI's satchel module use on this client. nil until the first zone-in
-- after loading.
local packetMog = nil;

-- Mog Safe (1) and Storage (2) only open inside the Mog House. Used only
-- as a fallback before any zone-in packet has been seen (for example when
-- CraftFinder is loaded while you are already standing inside).
local function mogBagsLoaded()
    local ok, r = pcall(function ()
        local inv = AshitaCore:GetMemoryManager():GetInventory();
        return (inv:GetContainerCountMax(1) or 0) > 0 or (inv:GetContainerCountMax(2) or 0) > 0;
    end);
    return ok and r == true;
end

local function inMogHouse()
    if packetMog ~= nil then return packetMog; end
    if memFlagInMog() == true then return true; end
    return mogBagsLoaded();
end

---------------------------------------------------------------------------
-- Reading bags (read-only)
---------------------------------------------------------------------------
local function itemName(id)
    local ok, item = pcall(function ()
        return AshitaCore:GetResourceManager():GetItemById(id);
    end);
    if ok and item ~= nil and item.Name ~= nil then
        local n = item.Name[3];
        if n == nil or n == '' then n = item.Name[1]; end
        if n ~= nil and n ~= '' and n ~= '.' then return n; end
    end
    return 'Item #' .. tostring(id);
end

local function keyItemName(id)
    local ok, n = pcall(function ()
        return AshitaCore:GetResourceManager():GetString('keyitems.names', id);
    end);
    if ok and type(n) == 'string' and n ~= '' then return n; end
    return 'key item #' .. tostring(id);
end

-- Slots that hold equipped gear in the inventory, so they are never moved.
local function equippedSlots()
    local set = {};
    local inv = AshitaCore:GetMemoryManager():GetInventory();
    for slot = 0, 15 do
        local ok, eq = pcall(function () return inv:GetEquippedItem(slot); end);
        if ok and eq ~= nil and eq.Index ~= nil then
            local container = math.floor(eq.Index / 256);
            local index = eq.Index % 256;
            if container == INVENTORY and index ~= 0 then set[index] = true; end
        end
    end
    return set;
end

-- Read one container. Returns list of { slot, id, count, flags } and totals by id.
local function readContainer(container)
    local inv = AshitaCore:GetMemoryManager():GetInventory();
    local list, totals = {}, {};
    local maxSlots = tonumber(inv:GetContainerCountMax(container)) or 0;
    for slot = 1, maxSlots do
        local e = inv:GetContainerItem(container, slot);
        if e ~= nil and e.Id ~= nil and e.Id ~= 0 and e.Id ~= 65535 and (e.Count or 0) > 0 then
            list[#list + 1] = { slot = slot, id = e.Id, count = e.Count, flags = e.Flags or 0 };
            totals[e.Id] = (totals[e.Id] or 0) + e.Count;
        end
    end
    return list, totals, maxSlots;
end

local function craftSkill(jobIndex)
    local ok, lvl = pcall(function ()
        local s = AshitaCore:GetMemoryManager():GetPlayer():GetCraftSkill(jobIndex);
        if s == nil then return nil; end
        return s:GetSkill();
    end);
    if ok then return lvl; end
    return nil;
end

local function hasKeyItemFn()
    local ok, player = pcall(function () return AshitaCore:GetMemoryManager():GetPlayer(); end);
    if not ok or player == nil then return nil; end
    local works, probe = pcall(function () return player:HasKeyItem(0); end);
    if not works or type(probe) ~= 'boolean' then return nil; end
    return function (id)
        local ok2, has = pcall(function () return player:HasKeyItem(id); end);
        if not ok2 then return true; end
        return has == true;
    end
end

---------------------------------------------------------------------------
-- Building the view for the selected job
---------------------------------------------------------------------------
local relevantCache = {};

local function relevantFor(job)
    if relevantCache[job] == nil then
        relevantCache[job] = logic.relevantIds(recipes.byJob[job] or {});
    end
    return relevantCache[job];
end

local function rebuild()
    local job = state.job;
    local invList, invTotals = readContainer(INVENTORY);
    local satList, satTotals, satMax = readContainer(MOG_SATCHEL);
    local equipped = equippedSlots();
    local relevant = relevantFor(job);

    local view = {
        job = job,
        skill = craftSkill(job),
        inv = {},
        sat = {},
        satAvailable = satMax > 0,
        crystals = {},
        recipes = {},
        partial = {},
    };

    for _, it in ipairs(invList) do
        if relevant[it.id] then
            it.name = itemName(it.id);
            it.equipped = equipped[it.slot] == true;
            it.bazaar = it.flags == 19;
            it.crystal = logic.isCrystal(it.id);
            view.inv[#view.inv + 1] = it;
        end
    end
    for _, it in ipairs(satList) do
        if relevant[it.id] then
            it.name = itemName(it.id);
            it.bazaar = it.flags == 19;
            it.crystal = logic.isCrystal(it.id);
            view.sat[#view.sat + 1] = it;
        end
    end
    local byName = function (a, b) return a.name < b.name; end
    table.sort(view.inv, byName);
    table.sort(view.sat, byName);

    local hasKey = hasKeyItemFn();
    local rows = recipes.byJob[job] or {};
    view.recipes = logic.craftable(rows, invTotals, hasKey);

    -- Crystals used by this job, with how many are in inventory (read-only).
    local seen = {};
    for _, row in ipairs(rows) do
        local c = row[2];
        if not seen[c] then
            seen[c] = true;
            view.crystals[#view.crystals + 1] = { id = c, name = itemName(c), have = invTotals[c] or 0, satchel = satTotals[c] or 0 };
        end
    end
    table.sort(view.crystals, function (a, b) return a.id < b.id; end);

    -- Optional: recipes you can't make yet but already have at least one ingredient for.
    if state.showMissing[1] then
        for _, row in ipairs(rows) do
            local times, parts, missingKey, r = logic.evaluate(row, invTotals, hasKey);
            if times < 1 then
                local any = false;
                for _, p in ipairs(parts) do
                    if not p.crystal and p.have > 0 then any = true; break; end
                end
                if any then
                    view.partial[#view.partial + 1] = { times = 0, parts = parts, recipe = r, missingKey = missingKey };
                end
            end
        end
        table.sort(view.partial, function (a, b)
            if a.recipe.level ~= b.recipe.level then return a.recipe.level < b.recipe.level; end
            return a.recipe.name < b.recipe.name;
        end);
    end

    view.invTotals = invTotals;
    state.cache = view;
    state.cacheAt = os.clock();
end

---------------------------------------------------------------------------
-- Click-to-move: the ONLY place CraftFinder sends anything.
-- One move per click, one move waiting at a time, Inventory <-> Mog Satchel.
---------------------------------------------------------------------------
local function slotSnapshot(container, slot)
    local inv = AshitaCore:GetMemoryManager():GetInventory();
    local e = inv:GetContainerItem(container, slot);
    if e == nil or e.Id == nil or e.Id == 0 or e.Id == 65535 then return 0, 0; end
    return e.Id, e.Count or 0;
end

local function requestMove(item, fromContainer)
    if state.pending ~= nil then
        setMessage('Please wait for the last move to finish.', true);
        return;
    end
    if not inMogHouse() then
        setMessage('You can only move items inside your Mog House.', true);
        return;
    end
    local toContainer = (fromContainer == INVENTORY) and MOG_SATCHEL or INVENTORY;
    if not logic.isAllowedMove(fromContainer, toContainer) then return; end

    -- Re-read the slot so we move exactly what is there now.
    local id, count = slotSnapshot(fromContainer, item.slot);
    if id ~= item.id or count <= 0 then
        setMessage('That item moved already. Try again.', true);
        state.cache = nil;
        return;
    end
    if logic.isCrystal(id) then
        setMessage('Crystals are shown for information only and are never moved by CraftFinder.', true);
        return;
    end
    if item.equipped then
        setMessage('That item is equipped. Unequip it first if you want to move it.', true);
        return;
    end
    if item.bazaar then
        setMessage('That item is up for bazaar and can\'t be moved.', true);
        return;
    end
    local _, _, satMax = readContainer(MOG_SATCHEL);
    if satMax <= 0 then
        setMessage('Your Mog Satchel isn\'t available.', true);
        return;
    end

    local shift = false;
    pcall(function () shift = imgui.GetIO().KeyShift == true; end);
    local full = state.fullStack[1];
    if shift then full = not full; end
    local qty = full and count or 1;

    local packet = logic.buildMovePacket(qty, fromContainer, toContainer, item.slot);
    state.pending = {
        from = fromContainer, to = toContainer, slot = item.slot,
        id = id, qty = qty, before = count, at = os.clock(),
        name = itemName(id),
    };
    setMessage(string.format('Moving %d x %s ...', qty, state.pending.name), false);

    -- The single outgoing send in this add-on.
    AshitaCore:GetPacketManager():AddOutgoingPacket(0x029, packet);
end

-- Called often while a move is waiting. Unlocks when the source slot changed
-- (fewer items, empty, or a different item), or after the timeout.
local function checkPending()
    local p = state.pending;
    if p == nil then return; end
    local id, count = slotSnapshot(p.from, p.slot);
    if id ~= p.id or count ~= p.before then
        state.pending = nil;
        setMessage(string.format('Moved %d x %s.', p.qty, p.name), false);
        state.cache = nil;
        return;
    end
    if os.clock() - p.at > MOVE_TIMEOUT then
        state.pending = nil;
        setMessage(string.format('The server didn\'t confirm moving %s within %d seconds. Nothing else was sent.', p.name, MOVE_TIMEOUT), true);
        state.cache = nil;
    end
end

---------------------------------------------------------------------------
-- Opening and closing
---------------------------------------------------------------------------
local function closeWindow(reason)
    state.open[1] = false;
    state.pending = nil;   -- drop any waiting move; nothing is sent
    state.cache = nil;
    if reason then setMessage(reason, false); end
end

local function tryOpen()
    if logic == nil or recipes == nil then
        say('Could not load its files: ' .. tostring(logicErr or recipesErr));
        return;
    end
    if not inMogHouse() then
        say('CraftFinder only works inside your Mog House.');
        return;
    end
    state.open[1] = true;
    state.wasInMog = true;
    state.cache = nil;
    setMessage('', false);
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local COL_OK    = { 0.45, 1.00, 0.45, 1.00 };
local COL_DIM   = { 0.65, 0.65, 0.65, 1.00 };
local COL_WARN  = { 1.00, 0.55, 0.35, 1.00 };
local COL_HEAD  = { 1.00, 0.85, 0.40, 1.00 };

local function drawRecipe(entry, index)
    local r = entry.recipe;
    -- The clickable header holds only the name (headers can't wrap); the
    -- amount line is drawn under it as wrapped text so nothing is cut off.
    local label = string.format('%s###recipe%d_%d', r.name, state.job, index);
    local status;
    if entry.times < 1 then
        status = string.format('Makes %d each - can\'t make yet', r.qty);
    else
        status = string.format('Makes %d each - you can make it %d time%s', r.qty, entry.times, entry.times == 1 and '' or 's');
    end
    local open = imgui.TreeNode(label);
    if imgui.Indent then imgui.Indent(); end
    imgui.TextColored(entry.times < 1 and COL_WARN or COL_DIM, status);
    if imgui.Unindent then imgui.Unindent(); end
    if open then
        imgui.TextColored(COL_DIM, string.format('Skill level %d', r.level));
        for _, p in ipairs(entry.parts) do
            local text = string.format('%s%s: have %d / need %d', p.crystal and 'Crystal - ' or '', itemName(p.id), p.have, p.need);
            if p.have >= p.need then
                imgui.TextColored(COL_OK, text);
            else
                imgui.TextColored(COL_WARN, text);
            end
        end
        if r.keyItem ~= 0 then
            if entry.missingKey then
                imgui.TextColored(COL_WARN, 'Needs key item: ' .. keyItemName(r.keyItem) .. ' (not owned)');
            else
                imgui.TextColored(COL_DIM, 'Needs key item: ' .. keyItemName(r.keyItem));
            end
        end
        imgui.TreePop();
    end
end

local function drawItemRow(it, container, prefix)
    local movable = not it.crystal and not it.equipped and not it.bazaar;
    local tag = '';
    if it.crystal then tag = '  (crystal, not moved)';
    elseif it.equipped then tag = '  (equipped)';
    elseif it.bazaar then tag = '  (bazaar)'; end
    local label = string.format('%s x%d%s###%s%d', it.name, it.count, tag, prefix, it.slot);
    local locked = state.pending ~= nil;
    if not movable or locked then
        imgui.TextColored(COL_DIM, label:gsub('###.*$', ''));
    else
        if imgui.Selectable(label, false) then
            requestMove(it, container);
        end
    end
end

-- Word wrap: text wraps at the edge of the current window or panel.
local function wrapOn()  if imgui.PushTextWrapPos then imgui.PushTextWrapPos(0.0); end end
local function wrapOff() if imgui.PopTextWrapPos then imgui.PopTextWrapPos(); end end

local function drawWindow()
    imgui.SetNextWindowSize({ 720, 520 }, ImGuiCond_FirstUseEver);
    if not imgui.Begin('CraftFinder', state.open, ImGuiWindowFlags_None) then
        imgui.End();
        return;
    end

    if imgui.BeginTabBar('##cf_jobs', ImGuiTabBarFlags_None) then
        for i, name in ipairs(recipes.jobs) do
            local skill = craftSkill(i);
            local title = skill and string.format('%s (%d)', name, skill) or name;
            if imgui.BeginTabItem(title) then
                if state.job ~= i then
                    state.job = i;
                    state.cache = nil;
                end
                imgui.EndTabItem();
            end
        end
        imgui.EndTabBar();
    end
    wrapOn();

    -- Refresh the view when something changed, or twice a second.
    if state.cache == nil or state.cache.job ~= state.job or os.clock() - state.cacheAt > 0.5 then
        rebuild();
    end
    local view = state.cache;

    -- Checkbox labels are drawn as wrapped text beside the box so they never
    -- run past the window edge. Clicking the text toggles the box too.
    imgui.Checkbox('##cf_fullstack', state.fullStack);
    imgui.SameLine();
    imgui.TextWrapped('Move full stack (hold Shift to do the opposite)');
    if imgui.IsItemClicked and imgui.IsItemClicked() then state.fullStack[1] = not state.fullStack[1]; end
    local missingChanged = imgui.Checkbox('##cf_showmissing', state.showMissing);
    imgui.SameLine();
    imgui.TextWrapped('Also show recipes I can\'t make yet');
    if imgui.IsItemClicked and imgui.IsItemClicked() then
        state.showMissing[1] = not state.showMissing[1];
        missingChanged = true;
    end
    if missingChanged then
        state.cache = nil;
    end

    if state.pending ~= nil then
        imgui.TextColored(COL_HEAD, 'Waiting for the server to confirm the last move...');
    elseif state.message ~= '' then
        imgui.TextColored(state.messageErr and COL_WARN or COL_DIM, state.message);
    end

    imgui.Separator();
    imgui.TextColored(COL_HEAD, 'Crystals in inventory (read-only):');
    local parts = {};
    for _, c in ipairs(view.crystals) do
        parts[#parts + 1] = string.format('%s: %d', c.name, c.have);
    end
    imgui.TextWrapped(#parts > 0 and table.concat(parts, '   ') or 'None used by this craft.');

    imgui.Separator();
    local availW = imgui.GetContentRegionAvail();
    local half = math.floor(availW / 2) - 4;

    -- Left: recipes
    imgui.BeginChild('##cf_recipes', { half, 0 }, true);
    wrapOn();
    imgui.TextColored(COL_HEAD, string.format('Can make now (%d)', #view.recipes));
    if #view.recipes == 0 then
        imgui.TextColored(COL_DIM, 'Nothing for this craft from your current inventory.');
    end
    for i, entry in ipairs(view.recipes) do
        drawRecipe(entry, i);
    end
    if state.showMissing[1] and #view.partial > 0 then
        imgui.Separator();
        imgui.TextColored(COL_HEAD, string.format('Have some ingredients (%d)', #view.partial));
        for i, entry in ipairs(view.partial) do
            drawRecipe(entry, 100000 + i);
        end
    end
    wrapOff();
    imgui.EndChild();

    imgui.SameLine();

    -- Right: inventory and satchel items for this job
    imgui.BeginChild('##cf_items', { 0, 0 }, true);
    wrapOn();
    imgui.TextColored(COL_HEAD, 'Inventory - click an item to move it to the Mog Satchel');
    if #view.inv == 0 then imgui.TextColored(COL_DIM, 'No items for this craft in your inventory.'); end
    for _, it in ipairs(view.inv) do
        drawItemRow(it, INVENTORY, 'inv');
    end
    imgui.Separator();
    imgui.TextColored(COL_HEAD, 'Mog Satchel - click an item to move it to Inventory');
    if not view.satAvailable then
        imgui.TextColored(COL_DIM, 'Mog Satchel not available.');
    elseif #view.sat == 0 then
        imgui.TextColored(COL_DIM, 'No items for this craft in your Mog Satchel.');
    end
    for _, it in ipairs(view.sat) do
        drawItemRow(it, MOG_SATCHEL, 'sat');
    end
    wrapOff();
    imgui.EndChild();

    wrapOff();
    imgui.End();
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
ashita.events.register('load', 'craftfinder_load', function ()
    initZoneFlags();
    if logic == nil or recipes == nil then
        say('Could not load its files: ' .. tostring(logicErr or recipesErr));
    else
        say('Loaded. Type /cf or /craftfinder inside your Mog House.');
    end
end);

ashita.events.register('unload', 'craftfinder_unload', function ()
    state.pending = nil;
end);

ashita.events.register('command', 'craftfinder_command', function (e)
    local args = e.command:args();
    if #args == 0 then return; end
    local cmd = args[1]:lower();
    if cmd ~= '/cf' and cmd ~= '/craftfinder' then return; end
    e.blocked = true;

    local sub = args[2] and args[2]:lower() or nil;
    if sub == 'close' or sub == 'hide' then
        closeWindow(nil);
    elseif sub == 'help' then
        say('/cf - open (or close) CraftFinder, Mog House only. /cf close - close it. /cf debug - show the Mog House checks.');
    elseif sub == 'debug' then
        say(string.format('Mog House checks: zone-in packet=%s, memory flag=%s, Mog Safe/Storage open=%s, result=%s',
            tostring(packetMog), tostring(memFlagInMog()), tostring(mogBagsLoaded()), tostring(inMogHouse())));
    elseif state.open[1] then
        closeWindow(nil);
    else
        tryOpen();
    end
end);

-- Incoming packets are only watched, never changed or answered.
-- 0x00A = zone in, 0x00B = logout/zone out: close cleanly.
ashita.events.register('packet_in', 'craftfinder_packet_in', function (e)
    if e.id == 0x00A then
        local ok, flag = pcall(string.byte, e.data, 0x80 + 1);
        if ok then packetMog = (flag == 1); end
        if state.open[1] then closeWindow(nil); end
        state.pending = nil;
    elseif e.id == 0x00B then
        if state.open[1] then closeWindow(nil); end
        state.pending = nil;
    elseif e.id == 0x001D or e.id == 0x001E or e.id == 0x001F or e.id == 0x0020 then
        -- An inventory update arrived: check right away whether our move landed.
        checkPending();
        state.cache = nil;
    end
end);

ashita.events.register('d3d_present', 'craftfinder_present', function ()
    if not state.open[1] then return; end

    -- Mog House gating: close cleanly when leaving.
    if not inMogHouse() then
        closeWindow(nil);
        say('You left your Mog House, so CraftFinder closed.');
        return;
    end

    checkPending();

    drawWindow();
    if not state.open[1] then
        -- Closed with the window's X button.
        state.pending = nil;
        state.cache = nil;
    end
end);
