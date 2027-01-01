--[[
* auctionator -- know the price before you bid.
*
* Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
* https://batesai.org -- help@batesai.org
* Licensed under the PolyForm Noncommercial License 1.0.0 with the commercial-use
* rider in the FFXI-on-Mac LICENSE (10% of gross revenue for commercial use).
*
* A local-only Auction House recorder for Ashita v4. While you browse the house
* normally, auctionator watches the sale-history packets (0x4C) the server sends
* and remembers every completed sale it sees: item, price, stack size and time.
* Ask it what something goes for before you list or bid. It never talks to the
* server, never automates buying or selling, never leaves your machine: the log
* is a plain CSV next to the addon, and everything works offline from what you
* have already seen in game.
*
* The 0x4C layout is fixed-size (atom0s/XiPackets world/server/0x004C and
* LandSandBoat src/map/packets/s2c/0x04c_auc.h): command(1) work(1) result(1)
* status(1) param(12) parcel(40), where the parcel carries Stat(1) ItemNo(2)
* Price(4) and friends. Which byte the client's Lua sees first differs by host,
* so the addon validates both bases and locks the one whose fields make sense.
*
* Commands:
*     /ah                          this help
*     /ah price <item>              last, min, median and max seen for an item
*     /ah check <item> <price>      is this bid above or below recent sales
*     /ah recent [n]                the last n sales seen (default 10)
*     /ah debug                    show the locked packet base and sale count
*
* <item> is an item id or part of a name you have seen.
--]]

addon.name    = 'auctionator';
addon.author  = 'Daniel Bates / Bates LLC';
addon.version = '0.1.0';
addon.desc    = 'Local-only Auction House sale recorder. See /ah.';

if jit and jit.off then jit.off() end

local Auctionator = {};
Auctionator.__index = Auctionator;

Auctionator.PACKET_AH = 0x4C;
Auctionator.PARCEL_LEN = 40;
Auctionator.MAX_COMMAND = 0x10;
Auctionator.MAX_ITEM = 0x8000;
Auctionator.HISTORY_CAP = 200;

function Auctionator.new(o)
    o = o or {};
    setmetatable(o, Auctionator);
    o.base = nil;
    o.sales = {};
    o.names = {};
    o.seen = 0;
    o.csv = 'auctionator_history.csv';
    return o;
end

local function u8(data, off)
    if off < 0 or off >= #data then return nil; end
    return string.byte(data, off + 1);
end

local function u16(data, off)
    if off < 0 or off + 1 >= #data then return nil; end
    local lo = string.byte(data, off + 1);
    local hi = string.byte(data, off + 2);
    return lo + hi * 256;
end

local function u32(data, off)
    if off < 0 or off + 3 >= #data then return nil; end
    local b1 = string.byte(data, off + 1);
    local b2 = string.byte(data, off + 2);
    local b3 = string.byte(data, off + 3);
    local b4 = string.byte(data, off + 4);
    return b1 + b2 * 256 + b3 * 65536 + b4 * 16777216;
end

function Auctionator:parse(data, base)
    if type(data) ~= 'string' then return nil; end
    if #data < base + 16 + self.PARCEL_LEN then return nil; end
    local cmd = u8(data, base);
    if cmd == nil or cmd > self.MAX_COMMAND then return nil; end
    local item = u16(data, base + 16 + 20);
    if item == nil or item == 0 or item >= self.MAX_ITEM then return nil; end
    local price = u32(data, base + 16 + 24);
    if price == nil then return nil; end
    return {
        cmd = cmd,
        stat = u8(data, base + 16),
        item = item,
        qty = u8(data, base + 16 + 22) or 1,
        price = price,
        stamp = u32(data, base + 16 + 36) or 0,
    };
end

function Auctionator:lock_base(data)
    if self.base ~= nil then
        return self:parse(data, self.base);
    end
    for _, b in ipairs({ 0, 4 }) do
        local p = self:parse(data, b);
        if p ~= nil then
            self.base = b;
            return p;
        end
    end
    return nil;
end

function Auctionator:item_name(id)
    if self.names[id] ~= nil then
        return self.names[id];
    end
    local name = nil;
    if ashita ~= nil then
        pcall(function()
            local res = AshitaCore:GetResourceManager();
            local it = res:GetItemById(id);
            if it ~= nil and it.Name ~= nil and it.Name[0] ~= nil then
                name = it.Name[0];
            end
        end);
    end
    if name == nil or name == '' then
        name = ('item#%d'):format(id);
    end
    self.names[id] = name;
    return name;
end

function Auctionator:record(parcel)
    if parcel.price == 0 then
        return false;
    end
    local list = self.sales[parcel.item];
    if list == nil then
        list = {};
        self.sales[parcel.item] = list;
    end
    local entry = {
        price = parcel.price, qty = parcel.qty,
        stamp = parcel.stamp, stat = parcel.stat,
    };
    list[#list + 1] = entry;
    while #list > self.HISTORY_CAP do
        table.remove(list, 1);
    end
    self.seen = self.seen + 1;
    pcall(function()
        local f = io.open(self.csv, 'a');
        if f ~= nil then
            f:write(('%d,%d,%d,%d,%d\n'):format(
                parcel.item, parcel.price, parcel.qty,
                parcel.stamp, parcel.stat or 0));
            f:close();
        end
    end);
    return true;
end

function Auctionator:load_csv(path)
    local f = io.open(path or self.csv, 'r');
    if f == nil then return 0; end
    local n = 0;
    for line in f:lines() do
        local item, price, qty, stamp, stat =
            line:match('^(%d+),(%d+),(%d+),(%d+),(%d+)$');
        if item ~= nil then
            item, price = tonumber(item), tonumber(price);
            if price ~= 0 then
                local list = self.sales[item];
                if list == nil then
                    list = {};
                    self.sales[item] = list;
                end
                if #list < self.HISTORY_CAP then
                    list[#list + 1] = {
                        price = price, qty = tonumber(qty),
                        stamp = tonumber(stamp), stat = tonumber(stat),
                    };
                    n = n + 1;
                end
            end
        end
    end
    f:close();
    return n;
end

function Auctionator:stats(id)
    local list = self.sales[id];
    if list == nil or #list == 0 then return nil; end
    local prices = {};
    for _, s in ipairs(list) do prices[#prices + 1] = s.price; end
    table.sort(prices);
    local total = 0;
    for _, v in ipairs(prices) do total = total + v; end
    local mid = math.floor((#prices + 1) / 2);
    return {
        count = #prices,
        last = list[#list].price,
        min = prices[1],
        max = prices[#prices],
        median = prices[mid],
        mean = math.floor(total / #prices),
    };
end

function Auctionator:find(query)
    if query == nil or query == '' then return nil; end
    local id = tonumber(query);
    if id ~= nil and self.sales[id] ~= nil then
        return id;
    end
    local q = query:lower();
    local best, bestname = nil, nil;
    for item, _ in pairs(self.sales) do
        local name = self:item_name(item):lower();
        if name:find(q, 1, true) ~= nil then
            if bestname == nil or #name < #bestname then
                best, bestname = item, name;
            end
        end
    end
    return best;
end

function Auctionator:fmt_money(n)
    local s = tostring(n);
    local out = '';
    while #s > 3 do
        out = ',' .. s:sub(-3) .. out;
        s = s:sub(1, -4);
    end
    return s .. out;
end

function Auctionator:run(words)
    local lines = {};
    local function say(fmt, ...)
        lines[#lines + 1] = fmt:format(...);
    end
    local sub = words[1];
    if sub == 'price' then
        local id = self:find(words[2]);
        if id == nil then
            say('no sales seen for "%s" yet -- open its history at the AH.',
                words[2] or '');
            return lines;
        end
        local st = self:stats(id);
        say('%s (x%d sales): last %s, min %s, median %s, max %s gil.',
            self:item_name(id), st.count, self:fmt_money(st.last),
            self:fmt_money(st.min), self:fmt_money(st.median),
            self:fmt_money(st.max));
    elseif sub == 'check' then
        local id = self:find(words[2]);
        local price = tonumber(words[3]);
        if id == nil or price == nil then
            say('use: /ah check <item> <price>');
            return lines;
        end
        local st = self:stats(id);
        if st == nil then
            say('no sales seen for %s yet.', self:item_name(id));
            return lines;
        end
        if price <= st.median then
            say('%s at %s gil is at or under the median %s -- fair.',
                self:item_name(id), self:fmt_money(price),
                self:fmt_money(st.median));
        else
            local over = math.floor((price - st.median) * 100 / st.median);
            say('%s at %s gil is %d%% over the median %s -- steep.',
                self:item_name(id), self:fmt_money(price), over,
                self:fmt_money(st.median));
        end
    elseif sub == 'recent' then
        local n = tonumber(words[2]) or 10;
        if n < 1 then n = 10; end
        if n > 30 then n = 30; end
        local flat = {};
        for item, list in pairs(self.sales) do
            for _, s in ipairs(list) do
                flat[#flat + 1] = { item = item, sale = s };
            end
        end
        if #flat == 0 then
            say('nothing recorded yet -- browse the AH first.');
            return lines;
        end
        table.sort(flat, function(a, b)
            if a.sale.stamp ~= b.sale.stamp then
                return a.sale.stamp > b.sale.stamp;
            end
            return a.item < b.item;
        end);
        for i = 1, math.min(n, #flat) do
            local r = flat[i];
            say('%s x%d -- %s gil.', self:item_name(r.item),
                r.sale.qty, self:fmt_money(r.sale.price));
        end
    elseif sub == 'debug' then
        local items = 0;
        for _, _ in pairs(self.sales) do items = items + 1; end
        say('base=%s items=%d sales=%d csv=%s.',
            tostring(self.base), items, self.seen, self.csv);
    else
        say('local AH recorder -- /ah price, check, recent, debug.');
    end
    return lines;
end

function Auctionator:handle(e)
    if e.id ~= self.PACKET_AH then
        return nil;
    end
    if type(e.data) ~= 'string' then
        return nil;
    end
    local parcel = self:lock_base(e.data);
    if parcel == nil then
        return nil;
    end
    self:record(parcel);
    return nil;
end

local auctionator = Auctionator.new();

local function chat(line)
    if ashita ~= nil then
        local ok = pcall(function()
            AshitaCore:GetChatManager():QueueMessage(
                1, ('[auctionator] %s'):format(line));
        end);
        if ok then return; end
    end
    print(('[auctionator] %s'):format(line));
end

if ashita ~= nil then
    auctionator:load_csv();
    ashita.events.register('packet_in', 'auctionator_packet_in', function(e)
        return auctionator:handle(e);
    end);
    ashita.events.register('command', 'auctionator_command', function(e)
        local args = e.command:args();
        if #args == 0 or args[1] ~= '/ah' then
            return false;
        end
        local rest = {};
        for i = 2, #args do rest[#rest + 1] = args[i]; end
        for _, line in ipairs(auctionator:run(rest)) do
            chat(line);
        end
        return true;
    end);
end

return auctionator;
