--[[
noblood -- hides the blood spray on monsters from melee hits.

STATUS: scaffold only. The hide step is NOT implemented yet. Nothing here changes what
the game draws until a method is confirmed in game on the Mac.

What it does now
----------------
    /noblood on|off|status     toggle and report (default: on)
    /noblood dump             write the next 8 incoming action packets (0x028) as hex to
                              addons\noblood\dump.txt, so the melee spray can be traced

Why a dump first
----------------
The melee hit comes in as an action packet (0x028). Which bytes mark a melee attack and
which one drives the spray has not been confirmed on this client. The dump gives the
raw data to confirm that before any hook is written.

Copyright (c) 2026 Bates LLC.  All rights reserved.
https://batesai.org -- help@batesai.org
]]--

addon.name    = 'noblood';
addon.author  = 'Bates LLC';
addon.version = '0.1';
addon.desc    = 'Hides the monster blood spray on melee hits (scaffold; hide step pending).';
addon.link    = 'https://batesai.org';

require 'common';

-- Ashita 4.3 faults inside LuaJIT's mcode patcher under Wine; every addon in this project
-- turns the JIT off for the same reason.
jit.off();

local ACTION_PACKET = 0x028;
local DUMP_COUNT    = 8;

local state = {
    enabled = true,
    dump_left = 0,
    dump_path = nil,
};

local function install_path()
    local ok, p = pcall(function() return AshitaCore:GetInstallPath(); end);
    if (not ok or p == nil or p == '') then
        return 'C:\\HorizonXI';
    end
    if (p:sub(-1) == '\\' or p:sub(-1) == '/') then
        p = p:sub(1, #p - 1);
    end
    return p;
end

local function say(msg)
    print('[noblood] ' .. msg);
end

ashita.events.register('command', 'noblood_command', function (e)
    local args = e.command:args();
    if (#args == 0 or args[1] ~= '/noblood') then return; end
    e.blocked = true;

    local sub = args[2];
    if (sub == 'on') then
        state.enabled = true;
        say('on (hide step not implemented yet)');
    elseif (sub == 'off') then
        state.enabled = false;
        say('off');
    elseif (sub == 'dump') then
        state.dump_left = DUMP_COUNT;
        state.dump_path = install_path() .. '\\addons\\noblood\\dump.txt';
        say('dumping the next ' .. DUMP_COUNT .. ' action packets to ' .. state.dump_path);
    else
        say(('status: %s'):format(state.enabled and 'on' or 'off'));
    end
end);

ashita.events.register('packet_in', 'noblood_packet_in', function (e)
    if (e.id ~= ACTION_PACKET or state.dump_left <= 0) then return; end

    local h = {};
    for i = 1, e.size do h[i] = ('%02X'):format(e.data:byte(i)); end

    local f = io.open(state.dump_path, 'a');
    if (f ~= nil) then
        f:write(('id=0x%03X size=%d %s\n'):format(e.id, e.size, table.concat(h, ' ')));
        f:close();
    end
    state.dump_left = state.dump_left - 1;
    if (state.dump_left == 0) then say('dump finished'); end
end);
