// Studs texture  ->  transparent PNG for Roblox (ImageLabel, ScaleType Tile)
//
//     node make_studs.js        (writes studs.png next to this file)
//
// 64x64 tileable Lego stud: white highlight top-left, black shadow bottom-right, so it
// reads on any colour underneath. No dependencies (hand-rolled PNG writer).
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const W = 64, H = 64, CX = 31.5, CY = 31.5, R = 19;
const px = Buffer.alloc(W * H * 4);

function put(x, y, v, a) { // v: 0 black / 255 white, a: 0..255 (keep the strongest)
	const i = (y * W + x) * 4;
	if (a > px[i + 3]) { px[i] = px[i + 1] = px[i + 2] = v; px[i + 3] = a; }
}

for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
	const dx = x - CX, dy = y - CY;
	const d = Math.hypot(dx, dy);
	const sd = Math.hypot(dx - 3, dy - 3); // shadow, offset down-right
	if (sd < R + 1 && d >= R - 0.5) put(x, y, 0, Math.round(120 * Math.min(1, R + 1 - sd)));
	if (d < R + 0.5) {
		const edge = Math.min(1, R + 0.5 - d);
		const lit = -(dx + dy) / (Math.SQRT2 * R); // 1 at top-left rim, -1 at bottom-right
		if (d > R - 3.5 && lit > 0) put(x, y, 255, Math.round(edge * 170 * lit)); // rim highlight
		else if (d > R - 3.5 && lit < 0) put(x, y, 0, Math.round(edge * 90 * -lit)); // rim shade
		else put(x, y, 255, Math.round(edge * 38)); // flat top
	}
}

// --- minimal PNG writer
const crcTable = Array.from({ length: 256 }, (_, n) => {
	let c = n;
	for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
	return c >>> 0;
});
function crc32(buf) {
	let c = 0xffffffff;
	for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
	return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
	const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
	const td = Buffer.concat([Buffer.from(type), data]);
	const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
	return Buffer.concat([len, td, crc]);
}
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4);
ihdr[8] = 8; ihdr[9] = 6; // 8-bit RGBA
const raw = Buffer.alloc(H * (W * 4 + 1));
for (let y = 0; y < H; y++) px.copy(raw, y * (W * 4 + 1) + 1, y * W * 4, (y + 1) * W * 4);
const png = Buffer.concat([
	Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
	chunk("IHDR", ihdr), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0)),
]);
fs.writeFileSync(path.join(__dirname, "studs.png"), png);
console.log("wrote studs.png");
