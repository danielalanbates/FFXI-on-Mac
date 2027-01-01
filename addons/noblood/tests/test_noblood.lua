-- Tests for the noblood addon. No game, no Ashita: run with luajit.
--   luajit tests/test_noblood.lua   (from addons/noblood)
addon = {};

local noblood = dofile('noblood.lua');
assert(type(noblood) == 'table', 'module loads without Ashita');

local checks = 0;
local function check(name, ok)
    checks = checks + 1;
    if not ok then
        print(('FAIL %s'):format(name));
        os.exit(1);
    end
    print(('  ok %s'):format(name));
end

-- Bit writer mirroring the client's LSB-first packing. Byte 1 is the
-- size byte the client skips; the bit stream starts at byte 2.
local function writer()
    local w = { bytes = { 0, 0 }, byte = 2, bit = 0 };
    function w:put(value, count)
        local left = count;
        local shift = 0;
        while left > 0 do
            local avail = 8 - self.bit;
            local take = left;
            if take > avail then take = avail; end
            local chunk = math.floor(value / (2 ^ shift)) % (2 ^ take);
            self.bytes[self.byte] = self.bytes[self.byte]
                + chunk * (2 ^ self.bit);
            self.bit = self.bit + take;
            if self.bit == 8 then
                self.bit = 0;
                self.byte = self.byte + 1;
                self.bytes[self.byte] = 0;
            end
            shift = shift + take;
            left = left - take;
        end
    end
    function w:bytes_str()
        local chars = {};
        for i = 1, self.byte do
            chars[i] = string.char(self.bytes[i] or 0);
        end
        return table.concat(chars);
    end
    return w;
end

local function melee_packet(info, cmd, rsum)
    local w = writer();
    w:put(0xAB, 32);
    w:put(1, 6);
    w:put(1, 4);
    w:put(cmd or 1, 4);
    w:put(0, 32);
    w:put(0, 32);
    w:put(0x12345678, 32);
    w:put(rsum or 1, 4);
    for _ = 1, (rsum or 1) do
        w:put(3, 3);
        w:put(1, 2);
        w:put(0xABC, 12);
        w:put(info, 5);
        w:put(0, 5);
        w:put(250, 17);
        w:put(123, 10);
        w:put(0x55, 31);
        w:put(0, 1);
        w:put(0, 1);
    end
    return w:bytes_str();
end

local pkt = melee_packet(7);
local p = noblood:parse(pkt, 1);
check('parses actor', p ~= nil and p.actor == 0xAB);
check('parses command', p.cmd == 1);
check('parses target', p.hits[1].id == 0x12345678);
local h = p.hits[1].results[1];
check('parses result fields',
    h.miss == 3 and h.kind == 1 and h.subkind == 0xABC
    and h.info == 7 and h.value == 250 and h.message == 123
    and h.bit == 0x55);

check('short packet is nil', noblood:parse('ab', 1) == nil);
check('non-string is nil', noblood:parse(nil, 1) == nil);

local other = noblood:parse(pkt, 1);
check('reparse matches except info slot',
    noblood:same_except_info(p, other));

local patched = noblood:patch(pkt, 1, p);
check('patch produced', type(patched) == 'string' and patched ~= pkt);
local q = noblood:parse(patched, 1);
check('patched info is zero', q.hits[1].results[1].info == 0);
check('patched packet otherwise identical',
    noblood:same_except_info(p, q));
check('patched length unchanged', #patched == #pkt);

local clean = noblood:patch(melee_packet(0), 1,
    noblood:parse(melee_packet(0), 1));
check('all-zero info needs no patch', clean == nil);

local magic = melee_packet(7, 4);
local pm = noblood:parse(magic, 1);
check('magic parses', pm ~= nil and pm.cmd == 4);
check('magic is not patched', noblood:patch(magic, 1, pm) == nil);

local e = { id = 0x28, data = pkt };
local before = noblood.passthrough;
local r = noblood:handle(e);
check('disabled passes through', r == nil and e.data == pkt
    and noblood.passthrough == before + 1);

noblood.enabled = true;
local e2 = { id = 0x28, data = pkt };
local r2 = noblood:handle(e2);
check('enabled patches melee', r2 == true and e2.data ~= pkt);
check('patched count', noblood.patched == 1);
local qr = noblood:parse(e2.data, 1);
check('live patch keeps fields',
    noblood:same_except_info(p, qr)
    and qr.hits[1].results[1].info == 0);

local e3 = { id = 0x29, data = pkt };
check('other packets ignored', noblood:handle(e3) == nil);

noblood.enabled = false;
check('report recorded hits', #noblood.report >= 2);
check('report shows info bits', noblood.report[1].info == 7);

local tweaked = noblood:parse(pkt, 1);
tweaked.results = 9;
check('results-count mismatch fails the guard',
    not noblood:same_except_info(p, tweaked));

local crowded = melee_packet(7, 1, 9);
local pc = noblood:parse(crowded, 1);
check('nine results parse truncated', pc ~= nil and pc.truncated);
noblood.enabled = true;
local ec = { id = 0x28, data = crowded };
check('truncated packet passes through',
    noblood:handle(ec) == nil and ec.data == crowded);
noblood.enabled = false;

print(('%d checks passed'):format(checks));
