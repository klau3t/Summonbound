# Currency icons  ->  transparent 512x512 PNGs for Roblox
#
#     powershell -ExecutionPolicy Bypass -File cutout.ps1 <source.jpg>
#
# The source art has a fake "transparent" checkerboard painted into the JPG. This removes it:
# each 46px checker square's real shade is measured, every pixel is un-blended from the shade
# behind it (so soft glows keep their translucency), solid interiors are filled back in, and
# the three icons (ticket, gem, coin, left to right) are cropped to square PNGs next to this file.
# Also writes preview.png (the three icons on a coloured background) for a quick check.
param([Parameter(Mandatory = $true)][string]$Source)

Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class Cutout {
	const double P = 45.87;   // checker square size (2752 / 60)
	const double PHASE = 5.87; // first row of squares is cut to 40px

	static int CellX(int x) { return (int)(x / P); }
	static int CellY(int y) { return (int)((y + PHASE) / P); }

	public static Bitmap[] Run(string src, string previewPath) {
		var bmp = new Bitmap(src);
		int W = bmp.Width, H = bmp.Height;
		var px = new byte[W * H * 4];
		var bd = bmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
		Marshal.Copy(bd.Scan0, px, 0, px.Length);
		bmp.UnlockBits(bd);
		bmp.Dispose();

		// 1. shade of each checker square: mean of its neutral grey pixels (inner area only)
		int cw = CellX(W - 1) + 1, ch = CellY(H - 1) + 1;
		var shade = new double[cw, ch];
		var known = new bool[cw, ch];
		for (int cy = 0; cy < ch; cy++) for (int cx = 0; cx < cw; cx++) {
			double sum = 0; int n = 0, total = 0;
			int x0 = (int)Math.Ceiling(cx * P) + 4, x1 = (int)((cx + 1) * P) - 4;
			int y0 = Math.Max(0, (int)Math.Ceiling(cy * P - PHASE)) + 4, y1 = Math.Min(H, (int)((cy + 1) * P - PHASE)) - 4;
			for (int y = y0; y < y1; y++) for (int x = x0; x < Math.Min(x1, W); x++) {
				int i = (y * W + x) * 4; int b = px[i], g = px[i + 1], r = px[i + 2];
				total++;
				if (Math.Max(r, Math.Max(g, b)) - Math.Min(r, Math.Min(g, b)) < 10) { sum += (r + g + b) / 3.0; n++; }
			}
			if (total > 0 && n > total * 0.6) { shade[cx, cy] = sum / n; known[cx, cy] = true; }
		}
		// covered squares borrow the nearest known square of the same colour (same parity)
		var full = new double[cw, ch];
		for (int cy = 0; cy < ch; cy++) for (int cx = 0; cx < cw; cx++) {
			if (known[cx, cy]) { full[cx, cy] = shade[cx, cy]; continue; }
			double best = 1e9, val = 100;
			for (int oy = 0; oy < ch; oy++) for (int ox = 0; ox < cw; ox++) {
				if (!known[ox, oy] || ((ox + oy) & 1) != ((cx + cy) & 1)) continue;
				double d = (ox - cx) * (ox - cx) + (oy - cy) * (oy - cy);
				if (d < best) { best = d; val = shade[ox, oy]; }
			}
			full[cx, cy] = val;
		}

		// 2. un-blend every pixel from the shade behind it
		var alpha = new double[W * H];
		var fg = new double[W * H * 3];
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
			int cx = CellX(x), cy = CellY(y);
			double B = full[cx, cy];
			// the other shade around here (neighbour square), for the blurred square edges
			double B2 = full[Math.Min(cx + 1, cw - 1), cy];
			if (cx + 1 >= cw) B2 = full[Math.Max(cx - 1, 0), cy];
			int i = (y * W + x) * 4, k = y * W + x;
			double b = px[i], g = px[i + 1], r = px[i + 2];
			double mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b));
			double lo = Math.Min(B, B2) - 8, hi = Math.Max(B, B2) + 8;
			if (mx - mn < 14 && mn >= lo && mx <= hi) { alpha[k] = 0; continue; } // plain checker
			double a = 0;
			foreach (double c in new[] { r, g, b }) {
				double ac = c > B ? (c - B) / (255 - B) : (B - c) / B;
				if (ac > a) a = ac;
			}
			a = Math.Max(0, Math.Min(1, (a - 0.08) / 0.92)); // drop JPEG noise
			alpha[k] = a;
			if (a > 0) {
				fg[k * 3] = Clamp(B + (r - B) / a); fg[k * 3 + 1] = Clamp(B + (g - B) / a); fg[k * 3 + 2] = Clamp(B + (b - B) / a);
			}
		}

		// 3. flood the outside in from the borders through mostly-clear pixels;
		//    anything the flood can't reach is the solid inside of an icon
		var outside = new bool[W * H];
		var q = new Queue<int>();
		for (int x = 0; x < W; x++) { Seed(q, outside, alpha, x, 0, W); Seed(q, outside, alpha, x, H - 1, W); }
		for (int y = 0; y < H; y++) { Seed(q, outside, alpha, 0, y, W); Seed(q, outside, alpha, W - 1, y, W); }
		while (q.Count > 0) {
			int k = q.Dequeue(); int x = k % W, y = k / W;
			if (x > 0) Seed(q, outside, alpha, x - 1, y, W);
			if (x < W - 1) Seed(q, outside, alpha, x + 1, y, W);
			if (y > 0) Seed(q, outside, alpha, x, y - 1, W);
			if (y < H - 1) Seed(q, outside, alpha, x, y + 1, W);
		}
		for (int k = 0; k < W * H; k++) {
			if (outside[k] || alpha[k] == 0) continue;
			int i = k * 4;
			// pockets of faint glow over checker, enclosed by a glow ring, still look like
			// the checker (grey, near its shade): keep them un-blended
			double r = px[i + 2], g = px[i + 1], b = px[i];
			double mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b));
			double B = full[CellX(k % W), CellY(k / W)];
			if (mx - mn < 55 && Math.Abs((r + g + b) / 3 - B) < 45) continue;
			alpha[k] = 1; // inside: original colour, fully opaque
			fg[k * 3] = px[i + 2]; fg[k * 3 + 1] = px[i + 1]; fg[k * 3 + 2] = px[i];
		}

		// 4. crop the three icons (split at the gaps between them) to square 512px PNGs
		int[] cuts = { 0, 943, 1803, W };
		var icons = new Bitmap[3];
		for (int n = 0; n < 3; n++) {
			int bx0 = W, by0 = H, bx1 = -1, by1 = -1;
			for (int y = 0; y < H; y++) for (int x = cuts[n]; x < cuts[n + 1]; x++) {
				if (alpha[y * W + x] > 0.5) { bx0 = Math.Min(bx0, x); bx1 = Math.Max(bx1, x); by0 = Math.Min(by0, y); by1 = Math.Max(by1, y); }
			}
			int side = (int)(Math.Max(bx1 - bx0, by1 - by0) * 1.06); // sized to the solid body; the faintest glow may be clipped
			int ox = (bx0 + bx1) / 2 - side / 2, oy = (by0 + by1) / 2 - side / 2;
			var crop = new Bitmap(side, side, PixelFormat.Format32bppArgb);
			var cd = crop.LockBits(new Rectangle(0, 0, side, side), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
			var outPx = new byte[side * side * 4];
			for (int y = 0; y < side; y++) for (int x = 0; x < side; x++) {
				int sx = ox + x, sy = oy + y;
				if (sx < cuts[n] || sx >= cuts[n + 1] || sy < 0 || sy >= H) continue;
				int k = sy * W + sx, o = (y * side + x) * 4;
				outPx[o] = (byte)fg[k * 3 + 2]; outPx[o + 1] = (byte)fg[k * 3 + 1]; outPx[o + 2] = (byte)fg[k * 3];
				outPx[o + 3] = (byte)Math.Round(alpha[k] * 255);
			}
			Marshal.Copy(outPx, 0, cd.Scan0, outPx.Length);
			crop.UnlockBits(cd);
			var final = new Bitmap(512, 512, PixelFormat.Format32bppArgb);
			using (var gr = Graphics.FromImage(final)) {
				gr.CompositingMode = CompositingMode.SourceOver;
				gr.InterpolationMode = InterpolationMode.HighQualityBicubic;
				gr.PixelOffsetMode = PixelOffsetMode.HighQuality;
				gr.DrawImage(crop, 0, 0, 512, 512);
			}
			crop.Dispose();
			icons[n] = final;
		}

		// preview: the three icons on a coloured background
		using (var prev = new Bitmap(1536, 512))
		using (var gr = Graphics.FromImage(prev)) {
			gr.Clear(Color.FromArgb(40, 120, 220));
			for (int n = 0; n < 3; n++) gr.DrawImage(icons[n], n * 512, 0, 512, 512);
			prev.Save(previewPath, ImageFormat.Png);
		}
		return icons;
	}

	static void Seed(Queue<int> q, bool[] outside, double[] alpha, int x, int y, int W) {
		int k = y * W + x;
		if (outside[k] || alpha[k] >= 0.6) return;
		outside[k] = true;
		q.Enqueue(k);
	}

	static double Clamp(double v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }
}
'@

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$icons = [Cutout]::Run($Source, (Join-Path $here 'preview.png'))
$names = 'ticket.png', 'gem.png', 'coin.png'
for ($n = 0; $n -lt 3; $n++) {
	$icons[$n].Save((Join-Path $here $names[$n]), [System.Drawing.Imaging.ImageFormat]::Png)
	$icons[$n].Dispose()
	"wrote $($names[$n])"
}
