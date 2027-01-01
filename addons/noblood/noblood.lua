--[[
* noblood -- take the gore out of combat without touching gameplay.
*
* Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.
* https://batesai.org -- help@batesai.org
* Licensed under the PolyForm Noncommercial License 1.0.0 with the commercial-use
* rider in the FFXI-on-Mac LICENSE (10% of gross revenue for commercial use).
*
* What it does: melee hits in FINAL FANTASY XI burst red blood particles. noblood
* softens that by clearing the small "effect display" bits (info, 5 bits per result)
* the client reads out of each action packet (0x28) for basic attacks. Damage
* numbers, messages, animations, enspell/drain numbers and everything else in the
* packet are left byte-identical: after patching, the addon re-parses the packet
* and passes the original through untouched unless every other field matches.
*
* How the layout is known: the client's own unpacker is documented in
* atom0s/XiPackets (world/server/0x0028, README + Reversing): LSB-first bits,
* skipping the 4-byte header and one size byte, then actor(32) targets(6)
* results(4) command(4) arg(32) info(32), per target id(32) result-count(4),
* per result miss(3) kind(2) subkind(12) info(5) scale(5) value(17) message(10)
* bit(31) proc-flag(1) [proc(6+4+17+10)] react-flag(1) [react(6+4+14+10)].
*
* Status: beta. The parser and the fail-safe reparse check are unit-tested
* (tests/test_noblood.lua, run with luajit). What no test can prove without the
* game running is which on-screen particle the client draws from the info bits,
* so patching ships OFF. Turn it on with /noblood on, watch one fight, and use
* /noblood report to see exactly what each of your hits carried. If a fight ever
* looks wrong, /noblood off returns the game to stock instantly: the addon never
* blocks packets, only rewrites the five info bits, and only while enabled.
*
* Commands:
*     /noblood          this help
*     /noblood on       start softening melee-hit effects
*     /noblood off      stop (packets pass through untouched)
*     /noblood status   show state, patched-packet and passthrough counts
*     /noblood report   list the last hits seen: command, kind, info, message
--]]

addon.name    = 'noblood';
addon.author  = 'Daniel Bates / Bates LLC';
addon.version = '0.1.0';
addon.desc    = 'Softens melee blood effects. Beta, off by default. See /noblood.';

if jit and jit.off then jit.off() end

local Noblood = {};
Noblood.__index = Noblood;

Noblood.PACKET_ACTION = 0x28;
Noblood.CMD_MELEE = { [1] = true, [2] = true, [11] = true };

function Noblood.new(o)
    o = o or {};
    setmetatable(o, Noblood);
    o.enabled = false;
    o.patched = 0;
    o.passthrough = 0;
    o.refused = 0;
    o.report = {};
    o.reportMax = 12;
    return o;
end

function Noblood:bits(data, first)
    return { data = data, byte = first, bit = 0 };
end

function Noblood:read(st, count)
    local ret = 0;
    local shift = 0;
    local left = count;
    while left > 0 do
        if st.byte > #st.data then
            return nil;
        end
        local b = string.byte(st.data, st.byte);
        local avail = 8 - st.bit;
        local take = left;
        if take > avail then take = avail; end
        local chunk = math.floor(b / (2 ^ st.bit)) % (2 ^ take);
        ret = ret + (chunk * (2 ^ shift));
        st.bit = st.bit + take;
        if st.bit == 8 then
            st.bit = 0;
            st.byte = st.byte + 1;
        end
        shift = shift + take;
        left = left - take;
    end
    return ret;
end

function Noblood:mark(st)
    return { byte = st.byte, bit = st.bit };
end

function Noblood:parse(data, base)
    if type(data) ~= 'string' then return nil; end
    local st = self:bits(data, base + 1);
    local actor = self:read(st, 32);
    if actor == nil then return nil; end
    local targets = self:read(st, 6);
    if targets == nil then return nil; end
    local results = self:read(st, 4);
    if results == nil then return nil; end
    local cmd = self:read(st, 4);
    if cmd == nil then return nil; end
    local arg = self:read(st, 32);
    if arg == nil then return nil; end
    local info0 = self:read(st, 32);
    if info0 == nil then return nil; end
    local out = {
        actor = actor, targets = targets, results = results,
        cmd = cmd, arg = arg, info0 = info0, hits = {}, truncated = false,
    };
    for _ = 1, targets do
        if #out.hits >= 64 then out.truncated = true; break; end
        local tid = self:read(st, 32);
        if tid == nil then return nil; end
        local rsum = self:read(st, 4);
        if rsum == nil then return nil; end
        if rsum > 8 then out.truncated = true; end
        local tgt = { id = tid, results = {} };
        for _ = 1, rsum do
            if #tgt.results >= 8 then break; end
            local h = {};
            h.miss = self:read(st, 3);
            h.kind = self:read(st, 2);
            h.subkind = self:read(st, 12);
            h.infoPos = self:mark(st);
            h.info = self:read(st, 5);
            h.scale = self:read(st, 5);
            h.value = self:read(st, 17);
            h.message = self:read(st, 10);
            h.bit = self:read(st, 31);
            if h.miss == nil or h.bit == nil then return nil; end
            local hasProc = self:read(st, 1);
            if hasProc == nil then return nil; end
            if hasProc == 1 then
                h.proc = {
                    kind = self:read(st, 6), info = self:read(st, 4),
                    value = self:read(st, 17), message = self:read(st, 10),
                };
                if h.proc.message == nil then return nil; end
            end
            local hasReact = self:read(st, 1);
            if hasReact == nil then return nil; end
            if hasReact == 1 then
                h.react = {
                    kind = self:read(st, 6), info = self:read(st, 4),
                    value = self:read(st, 14), message = self:read(st, 10),
                };
                if h.react.message == nil then return nil; end
            end
            tgt.results[#tgt.results + 1] = h;
        end
        out.hits[#out.hits + 1] = tgt;
    end
    out.endPos = self:mark(st);
    return out;
end

local function clear_bits(bytes, pos, count)
    for i = 0, count - 1 do
        local p = pos.bit + i;
        local idx = pos.byte + math.floor(p / 8);
        local b = p % 8;
        local v = bytes[idx] or 0;
        local bitval = math.floor(v / (2 ^ b)) % 2;
        if bitval == 1 then
            bytes[idx] = v - (2 ^ b);
        end
    end
end

function Noblood:patch(data, base, parsed)
    if self.CMD_MELEE[parsed.cmd] == nil then
        return nil;
    end
    if parsed.truncated then
        return nil;
    end
    local bytes = {};
    for i = 1, #data do bytes[i] = string.byte(data, i); end
    local touched = false;
    for _, tgt in ipairs(parsed.hits) do
        for _, h in ipairs(tgt.results) do
            if h.info ~= nil and h.info ~= 0 then
                clear_bits(bytes, h.infoPos, 5);
                touched = true;
            end
        end
    end
    if not touched then
        return nil;
    end
    local chars = {};
    for i = 1, #bytes do chars[i] = string.char(bytes[i]); end
    return table.concat(chars);
end

local function same_hit(a, b)
    if a.miss ~= b.miss or a.kind ~= b.kind or a.subkind ~= b.subkind
        or a.scale ~= b.scale or a.value ~= b.value or a.message ~= b.message
        or a.bit ~= b.bit then
        return false;
    end
    local pa, pb = a.proc, b.proc;
    if (pa == nil) ~= (pb == nil) then return false; end
    if pa and (pa.kind ~= pb.kind or pa.info ~= pb.info
        or pa.value ~= pb.value or pa.message ~= pb.message) then
        return false;
    end
    local ra, rb = a.react, b.react;
    if (ra == nil) ~= (rb == nil) then return false; end
    if ra and (ra.kind ~= rb.kind or ra.info ~= rb.info
        or ra.value ~= rb.value or ra.message ~= rb.message) then
        return false;
    end
    return true;
end

function Noblood:same_except_info(a, b)
    if a == nil or b == nil then return false; end
    if a.actor ~= b.actor or a.targets ~= b.targets or a.results ~= b.results
        or a.cmd ~= b.cmd or a.arg ~= b.arg or a.info0 ~= b.info0 then
        return false;
    end
    if #a.hits ~= #b.hits then return false; end
    for i, ta in ipairs(a.hits) do
        local tb = b.hits[i];
        if ta.id ~= tb.id or #ta.results ~= #tb.results then return false; end
        for j, ha in ipairs(ta.results) do
            if not same_hit(ha, tb.results[j]) then return false; end
        end
    end
    return true;
end

function Noblood:note(parsed)
    if parsed.cmd ~= 1 and parsed.cmd ~= 2 and parsed.cmd ~= 11 then
        return;
    end
    for _, tgt in ipairs(parsed.hits) do
        for _, h in ipairs(tgt.results) do
            self.report[#self.report + 1] = {
                cmd = parsed.cmd, kind = h.kind,
                info = h.info, message = h.message, value = h.value,
            };
            while #self.report > self.reportMax do
                table.remove(self.report, 1);
            end
        end
    end
end

function Noblood:handle(e)
    if e.id ~= self.PACKET_ACTION then
        return nil;
    end
    if type(e.data) ~= 'string' or #e.data < 2 then
        return nil;
    end
    local parsed = self:parse(e.data, 1);
    if parsed == nil then
        return nil;
    end
    self:note(parsed);
    if not self.enabled then
        self.passthrough = self.passthrough + 1;
        return nil;
    end
    local patched = self:patch(e.data, 1, parsed);
    if patched == nil then
        self.passthrough = self.passthrough + 1;
        return nil;
    end
    local check = self:parse(patched, 1);
    if not self:same_except_info(parsed, check) then
        self.refused = self.refused + 1;
        return nil;
    end
    local ok = pcall(function() e.data = patched; end);
    if not ok then
        self.refused = self.refused + 1;
        return nil;
    end
    local same = false;
    pcall(function() same = (e.data == patched); end);
    if not same then
        self.refused = self.refused + 1;
        return nil;
    end
    self.patched = self.patched + 1;
    return true;
end

local noblood = Noblood.new();

local function chat(msg)
    if ashita ~= nil then
        local ok, chatmgr = pcall(function()
            return AshitaCore:GetChatManager();
        end);
        if ok and chatmgr ~= nil then
            pcall(function()
                chatmgr:QueueMessage(1, ('[noblood] %s'):format(msg));
            end);
            return;
        end
    end
    print(('[noblood] %s'):format(msg));
end

local function help()
    chat('softens melee blood effects -- beta, off until you say on.');
    chat('/noblood on|off -- start/stop patching.');
    chat('/noblood status -- counts. /noblood report -- recent hits.');
end

local function on_command(e)
    local args = e.command:args();
    if #args == 0 or args[1] ~= '/noblood' then
        return false;
    end
    local sub = args[2];
    if sub == 'on' then
        noblood.enabled = true;
        chat('on -- watching one fight is enough to judge it.');
    elseif sub == 'off' then
        noblood.enabled = false;
        chat('off -- packets pass through untouched.');
    elseif sub == 'status' then
        chat(('enabled=%s patched=%d passthrough=%d refused=%d'):format(
            tostring(noblood.enabled), noblood.patched,
            noblood.passthrough, noblood.refused));
    elseif sub == 'report' then
        if #noblood.report == 0 then
            chat('no melee hits seen yet -- fight something first.');
        end
        for i, h in ipairs(noblood.report) do
            chat(('#%d cmd=%d kind=%d info=%d msg=%d dmg=%d'):format(
                i, h.cmd, h.kind, h.info, h.message, h.value));
        end
    else
        help();
    end
    return true;
end

if ashita ~= nil then
    ashita.events.register('packet_in', 'noblood_packet_in', function(e)
        return noblood:handle(e);
    end);
    ashita.events.register('command', 'noblood_command', on_command);
end

return noblood;
