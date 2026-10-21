// Studs UI textures  ->  transparent PNGs for Roblox
//
//     node make_studs.js        (writes the PNGs next to this file)
//
//   studs.png       64x64 tileable Lego stud (ImageLabel, ScaleType Tile): white highlight
//                   top-left, black shadow bottom-right, so it reads on any colour
//   back_arrow.png  64x64 left-pointing arrow, white fill + black ink outline
//
// No dependencies (hand-rolled PNG writer).
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

// ------------------------------------------------------------------ studs
function studs() {
	const W = 64, H = 64, CX = 31.5, CY = 31.5, R = 19;
	const px = Buffer.alloc(W * H * 4);
	const put = (x, y, v, a) => { // v: 0 black / 255 white, keep the strongest alpha
		const i = (y * W + x) * 4;
		if (a > px[i + 3]) { px[i] = px[i + 1] = px[i + 2] = v; px[i + 3] = a; }
	};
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
	writePng("studs.png", W, H, px);
}

// ------------------------------------------------------------------ back arrow
function backArrow() {
	const W = 64, H = 64, INK = 4.5, SS = 4; // outline width, supersampling
	// arrow head (triangle pointing left) + shaft
	const inHead = (x, y) => x >= 7 && x <= 33 && Math.abs(y - 32) <= (x - 7) * (23 / 26);
	const inShaft = (x, y) => x >= 30 && x <= 57 && y >= 24 && y <= 40;
	const inside = (x, y) => inHead(x, y) || inShaft(x, y);
	const nearInk = (x, y) => { // inside the shape grown by INK
		for (let a = 0; a < 24; a++) {
			const t = (a / 24) * Math.PI * 2;
			for (const r of [INK * 0.5, INK]) if (inside(x + Math.cos(t) * r, y + Math.sin(t) * r)) return true;
		}
		return false;
	};
	const px = Buffer.alloc(W * H * 4);
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
		let fill = 0, ink = 0;
		for (let sy = 0; sy < SS; sy++) for (let sx = 0; sx < SS; sx++) {
			const fx = x + (sx + 0.5) / SS, fy = y + (sy + 0.5) / SS;
			if (inside(fx, fy)) fill++;
			else if (nearInk(fx, fy)) ink++;
		}
		const n = SS * SS, cover = (fill + ink) / n;
		const v = Math.round(255 * fill / Math.max(fill + ink, 1)); // white where filled, black at the rim
		const i = (y * W + x) * 4;
		px[i] = px[i + 1] = px[i + 2] = v;
		px[i + 3] = Math.round(255 * cover);
	}
	writePng("back_arrow.png", W, H, px);
}

// ------------------------------------------------------------------ minimal PNG writer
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
function writePng(name, W, H, px) {
	const ihdr = Buffer.alloc(13);
	ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4);
	ihdr[8] = 8; ihdr[9] = 6; // 8-bit RGBA
	const raw = Buffer.alloc(H * (W * 4 + 1));
	for (let y = 0; y < H; y++) px.copy(raw, y * (W * 4 + 1) + 1, y * W * 4, (y + 1) * W * 4);
	fs.writeFileSync(path.join(__dirname, name), Buffer.concat([
		Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
		chunk("IHDR", ihdr), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0)),
	]));
	console.log("wrote", name);
}

studs();
backArrow();
