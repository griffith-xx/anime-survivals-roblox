local EnemyCodec = require("../src/ReplicatedStorage/Shared/EnemyCodec")
local net = { PacketBytes = 800, PosScale = 8, WorldHalfExtent = 4096 }

local function arrays(n: number)
	local ids, kinds, xs, zs = {}, {}, {}, {}
	for i = 1, n do
		ids[i], kinds[i], xs[i], zs[i] = i, i % 3 + 1, i * 0.5 - 20, 100 - i * 0.25
	end
	return ids, kinds, xs, zs
end

local function decodeAll(packets)
	local out = {}
	for _, b in packets do
		EnemyCodec.decode(net, b, function(id, kind, x, z)
			out[id] = { kind, x, z }
		end)
	end
	return out
end

assert(EnemyCodec.maxEntries(net) == 113) -- (800 - 9) // 7

-- chunk boundaries (Review Focus 3)
for count, expected in { [0] = 0, [1] = 1, [113] = 1, [114] = 2, [200] = 2 } do
	local packets = EnemyCodec.encode(net, 5, count, arrays(count))
	assert(#packets == expected, `count {count}: got {#packets} packets`)
	for _, b in packets do
		assert(buffer.len(b) <= net.PacketBytes)
	end
end

-- round trip: kind exact, position within half a quantum, time exact
local ids, kinds, xs, zs = arrays(200)
local packets = EnemyCodec.encode(net, 1234.5, 200, ids, kinds, xs, zs)
assert(EnemyCodec.decode(net, packets[1], function() end) == 1234.5)
local got = decodeAll(packets)
for i = 1, 200 do
	assert(got[i] and got[i][1] == kinds[i])
	assert(math.abs(got[i][2] - xs[i]) <= 0.5 / net.PosScale + 1e-9)
	assert(math.abs(got[i][3] - zs[i]) <= 0.5 / net.PosScale + 1e-9)
end

-- out-of-range positions clamp (Review Focus 3)
local c = decodeAll(EnemyCodec.encode(net, 0, 1, { 7 }, { 1 }, { 1e9 }, { -1e9 }))
assert(c[7][2] <= net.WorldHalfExtent and c[7][2] > net.WorldHalfExtent - 1)
assert(c[7][3] == -net.WorldHalfExtent)

-- largest id and kind survive
assert(decodeAll(EnemyCodec.encode(net, 0, 1, { 65535 }, { 255 }, { 0 }, { 0 }))[65535][1] == 255)
print("EnemyCodec ok")
