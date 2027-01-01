-- Tests for the auctionator addon. No game, no Ashita: run with luajit.
--   luajit tests/test_auctionator.lua   (from addons/auctionator)
addon = {};

local auctionator = dofile('auctionator.lua');
assert(type(auctionator) == 'table', 'module loads without Ashita');

local checks = 0;
local function check(name, ok)
    checks = checks + 1;
    if not ok then
        print(('FAIL %s'):format(name));
        os.exit(1);
    end
    print(('  ok %s'):format(name));
end

local function le16(v)
    return string.char(v % 256, math.floor(v / 256) % 256);
end

local function le32(v)
    return string.char(v % 256, math.floor(v / 256) % 256,
        math.floor(v / 65536) % 256, math.floor(v / 16777216) % 256);
end

-- Parcel per the 0x4C layout: Stat ItemIndex Name[16] ItemNo Qty Cat Price...
local function parcel(stat, item, qty, price, stamp)
    local name = 'Test Item';
    name = name .. string.rep('\0', 16 - #name);
    return string.char(stat, 0, 1, 0) .. name
        .. le16(item) .. string.char(qty, 2)
        .. le32(price) .. le32(7) .. le32(9) .. le32(stamp);
end

local function ah_packet(cmd, stat, item, qty, price, stamp, prefix)
    local param = string.rep('\0', 12);
    return (prefix or '')
        .. string.char(cmd, 0, 1, 0) .. param
        .. parcel(stat, item, qty, price, stamp);
end

local p = auctionator:parse(ah_packet(5, 0x0A, 0x1234, 12, 99000, 111), 0);
check('parses command', p ~= nil and p.cmd == 5);
check('parses item', p.item == 0x1234);
check('parses price and qty', p.price == 99000 and p.qty == 12);
check('parses stamp', p.stamp == 111);

check('garbage is nil',
    auctionator:parse('not a packet at all.....$$$$', 0) == nil);
check('item zero is nil',
    auctionator:parse(ah_packet(5, 0x0A, 0, 1, 5, 1), 0) == nil);
check('short is nil', auctionator:parse('short', 0) == nil);

local a2 = auctionator.new();
local with_header = ah_packet(5, 0x0A, 77, 1, 500, 5, 'HHHH');
check('base 0 rejects headered', a2:parse(with_header, 0) == nil);
local locked = a2:lock_base(with_header);
check('locks base 4', a2.base == 4 and locked ~= nil
    and locked.item == 77 and locked.price == 500);

local e = { id = 0x4C, data = ah_packet(5, 0x0A, 0x1234, 12, 99000, 111) };
auctionator:handle(e);
auctionator:handle({ id = 0x4C,
    data = ah_packet(5, 0x0C, 0x1234, 1, 101000, 112) });
auctionator:handle({ id = 0x4C,
    data = ah_packet(5, 0x0A, 0x1234, 1, 95000, 113) });
check('records three sales', auctionator.seen == 3);
check('ignores other packets',
    auctionator:handle({ id = 0x29, data = e.data }) == nil);

local st = auctionator:stats(0x1234);
check('stats count', st.count == 3);
check('stats last/min/max',
    st.last == 95000 and st.min == 95000 and st.max == 101000);
check('stats median', st.median == 99000);

auctionator.names[0x1234] = 'Test Blade';
local lines = auctionator:run({ 'price', '777777' });
check('price by missing id misses',
    #lines == 1 and lines[1]:find('no sales') ~= nil);
lines = auctionator:run({ 'price', '4660' });
check('price by id',
    #lines == 1 and lines[1]:find('99,000') ~= nil);
lines = auctionator:run({ 'price', 'blade' });
check('price by name', #lines == 1 and lines[1]:find('Test Blade') ~= nil);
lines = auctionator:run({ 'check', '4660', '200000' });
check('check flags overpay', #lines == 1 and lines[1]:find('steep') ~= nil);
lines = auctionator:run({ 'check', '4660', '500' });
check('check blesses fair', #lines == 1 and lines[1]:find('fair') ~= nil);
lines = auctionator:run({ 'recent', '2' });
check('recent lists two', #lines == 2);
lines = auctionator:run({ 'debug' });
check('debug shows base', #lines == 1 and lines[1]:find('base=0') ~= nil);
lines = auctionator:run({});
check('help', #lines == 1);

check('free items are not sales', (function()
    local before = auctionator.seen;
    auctionator:handle({ id = 0x4C,
        data = ah_packet(5, 0x0A, 0x1234, 1, 0, 114) });
    return auctionator.seen == before;
end)());

local tmp = os.getenv('TMPDIR') or '/tmp/';
local csv = tmp .. 'auctionator-test.csv';
os.remove(csv);
local a3 = auctionator.new();
a3.csv = csv;
a3:record({ item = 9, price = 700, qty = 1, stamp = 3, stat = 0x0A });
local a4 = auctionator.new();
local n = a4:load_csv(csv);
check('csv round trip', n == 1 and a4:stats(9).last == 700);
local fz = io.open(csv, 'a');
fz:write('9,0,1,4,10\n');
fz:close();
local a5 = auctionator.new();
check('zero-price csv rows are skipped', a5:load_csv(csv) == 1);
os.remove(csv);

check('money format', auctionator:fmt_money(1234567) == '1,234,567');

print(('%d checks passed'):format(checks));
