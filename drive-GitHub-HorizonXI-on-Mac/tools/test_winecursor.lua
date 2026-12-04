-- Copyright (c) 2026 Daniel Bates / Bates LLC. All rights reserved.

local show_count = -3;
local load_count = 0;
local set_count = 0;
local present;

addon = {}
ashita = { events = { register = function (event, _, callback)
    if event == 'd3d_present' then present = callback end
end } }

package.loaded.ffi = {
    cdef = function () end,
    cast = function (_, value) return value end,
    C = {
        LoadCursorA = function (_, cursor) load_count = load_count + 1; return cursor end,
        SetCursor = function () set_count = set_count + 1 end,
        ShowCursor = function (show)
            show_count = show == 0 and show_count - 1 or show_count + 1
            return show_count
        end,
    },
}

dofile('addons/winecursor/winecursor.lua')
assert(type(present) == 'function', 'registers its D3D present callback')

for _ = 1, 40 do
    show_count = show_count - 1
    present()
    assert(show_count == 1, 'keeps the counter at the visible target after game hide')
end

show_count = 12
present()
assert(show_count == 1, 'clamps a high counter instead of growing it')
assert(load_count == 1, 'loads the arrow cursor once')
assert(set_count == 41, 'sets the arrow every frame')
print('winecursor: 43 assertions passed')
