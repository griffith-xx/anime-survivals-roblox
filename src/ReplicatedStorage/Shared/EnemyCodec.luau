--!strict

-- Enemy snapshot packets. Layout (little-endian):
--   header: f64 time, u8 count            (9 bytes)
--   entry:  u16 id, u8 kind, u16 x, u16 z (7 bytes)
-- Positions are quantized to 1 / PosScale studs inside +-WorldHalfExtent.

export type Net = {
	PacketBytes: number,
	PosScale: number,
	WorldHalfExtent: number,
}

local HEADER_BYTES = 9
local ENTRY_BYTES = 7

local EnemyCodec = {}

function EnemyCodec.maxEntries(net: Net): number
	return (net.PacketBytes - HEADER_BYTES) // ENTRY_BYTES
end

local function quantize(net: Net, v: number): number
	return math.clamp(math.floor((v + net.WorldHalfExtent) * net.PosScale + 0.5), 0, 65535)
end

function EnemyCodec.encode(
	net: Net,
	time: number,
	count: number,
	ids: { number },
	kinds: { number },
	xs: { number },
	zs: { number }
): { buffer }
	local packets: { buffer } = {}
	local perPacket = EnemyCodec.maxEntries(net)
	local first = 1
	while first <= count do
		local n = math.min(perPacket, count - first + 1)
		local b = buffer.create(HEADER_BYTES + n * ENTRY_BYTES)
		buffer.writef64(b, 0, time)
		buffer.writeu8(b, 8, n)
		for k = 0, n - 1 do
			local i = first + k
			local o = HEADER_BYTES + k * ENTRY_BYTES
			buffer.writeu16(b, o, ids[i])
			buffer.writeu8(b, o + 2, kinds[i])
			buffer.writeu16(b, o + 3, quantize(net, xs[i]))
			buffer.writeu16(b, o + 5, quantize(net, zs[i]))
		end
		table.insert(packets, b)
		first += n
	end
	return packets
end

function EnemyCodec.decode(
	net: Net,
	b: buffer,
	onEntry: (id: number, kind: number, x: number, z: number, time: number) -> ()
): number
	local time = buffer.readf64(b, 0)
	local n = buffer.readu8(b, 8)
	for k = 0, n - 1 do
		local o = HEADER_BYTES + k * ENTRY_BYTES
		onEntry(
			buffer.readu16(b, o),
			buffer.readu8(b, o + 2),
			buffer.readu16(b, o + 3) / net.PosScale - net.WorldHalfExtent,
			buffer.readu16(b, o + 5) / net.PosScale - net.WorldHalfExtent,
			time
		)
	end
	return time
end

return EnemyCodec
