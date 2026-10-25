// Removes a fake "transparent" checkerboard painted into AI-generated art (used by
// Assets/UI/Currency/cutout.ps1 and Assets/UI/MenuIcons/stills.ps1).
//
// Each checker square's real shade is measured, every pixel is un-blended from the shade behind
// it (so soft glows keep their translucency), and solid icon interiors are filled back in.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public sealed class Keyed {
	public int W, H;
	public double[] Alpha; // 0..1 per pixel
	public double[] Fg;    // r, g, b per pixel (un-blended colour)
}

public static class CheckerKey {
	// size: checker square size in px. phaseX / phaseY: added to x / y so square edges fall on
	// multiples of size (e.g. a first row of squares cut to 40px out of 46 -> phaseY = 6).
	public static Keyed Key(Bitmap bmp, double size, double phaseX, double phaseY) {
		int W = bmp.Width, H = bmp.Height;
		var px = new byte[W * H * 4];
		var bd = bmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
		Marshal.Copy(bd.Scan0, px, 0, px.Length);
		bmp.UnlockBits(bd);
		Func<int, int> cellX = x => (int)((x + phaseX) / size);
		Func<int, int> cellY = y => (int)((y + phaseY) / size);

		// 1. shade of each checker square: mean of its neutral grey pixels (inner area only)
		int cw = cellX(W - 1) + 1, ch = cellY(H - 1) + 1;
		var shade = new double[cw, ch];
		var known = new bool[cw, ch];
		int inset = Math.Max(2, (int)(size / 10));
		for (int cy = 0; cy < ch; cy++) for (int cx = 0; cx < cw; cx++) {
			double sum = 0; int n = 0, total = 0;
			int x0 = Math.Max(0, (int)Math.Ceiling(cx * size - phaseX)) + inset, x1 = Math.Min(W, (int)((cx + 1) * size - phaseX)) - inset;
			int y0 = Math.Max(0, (int)Math.Ceiling(cy * size - phaseY)) + inset, y1 = Math.Min(H, (int)((cy + 1) * size - phaseY)) - inset;
			for (int y = y0; y < y1; y++) for (int x = x0; x < x1; x++) {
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
			int cx = cellX(x), cy = cellY(y);
			double B = full[cx, cy];
			// the other shade around here (neighbour square), for the blurred square edges
			double B2 = cx + 1 < cw ? full[cx + 1, cy] : full[Math.Max(cx - 1, 0), cy];
			int i = (y * W + x) * 4, k = y * W + x;
			double b = px[i], g = px[i + 1], r = px[i + 2];
			double mx = Math.Max(r, Math.Max(g, b)), mn = Math.Min(r, Math.Min(g, b));
			double lo = Math.Min(B, B2) - 8, hi = Math.Max(B, B2) + 8;
			if (mx - mn < 14 && mn >= lo && mx <= hi) continue; // plain checker: alpha stays 0
			double a = 0;
			foreach (double c in new[] { r, g, b }) {
				double ac = c > B ? (c - B) / (255 - B) : (B - c) / B;
				if (ac > a) a = ac;
			}
			a = Math.Max(0, Math.Min(1, (a - 0.08) / 0.92)); // drop compression noise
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
			double B = full[cellX(k % W), cellY(k / W)];
			if (mx - mn < 55 && Math.Abs((r + g + b) / 3 - B) < 45) continue;
			alpha[k] = 1; // inside: original colour, fully opaque
			fg[k * 3] = px[i + 2]; fg[k * 3 + 1] = px[i + 1]; fg[k * 3 + 2] = px[i];
		}
		return new Keyed { W = W, H = H, Alpha = alpha, Fg = fg };
	}

	// Bounding box of pixels above minAlpha inside area (empty rectangle when there are none).
	public static Rectangle BBox(Keyed k, Rectangle area, double minAlpha) {
		int x0 = int.MaxValue, y0 = int.MaxValue, x1 = -1, y1 = -1;
		for (int y = area.Top; y < area.Bottom; y++) for (int x = area.Left; x < area.Right; x++) {
			if (k.Alpha[y * k.W + x] > minAlpha) { x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y); }
		}
		return x1 < 0 ? Rectangle.Empty : Rectangle.FromLTRB(x0, y0, x1 + 1, y1 + 1);
	}

	// Copies box (pixels outside area stay transparent) and scales it to outSize x outSize.
	public static Bitmap Crop(Keyed k, Rectangle area, Rectangle box, int outSize) {
		var crop = new Bitmap(box.Width, box.Height, PixelFormat.Format32bppArgb);
		var cd = crop.LockBits(new Rectangle(0, 0, box.Width, box.Height), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
		var outPx = new byte[box.Width * box.Height * 4];
		for (int y = 0; y < box.Height; y++) for (int x = 0; x < box.Width; x++) {
			int sx = box.Left + x, sy = box.Top + y;
			if (!area.Contains(sx, sy) || sx >= k.W || sy >= k.H) continue;
			int i = sy * k.W + sx, o = (y * box.Width + x) * 4;
			outPx[o] = (byte)k.Fg[i * 3 + 2]; outPx[o + 1] = (byte)k.Fg[i * 3 + 1]; outPx[o + 2] = (byte)k.Fg[i * 3];
			outPx[o + 3] = (byte)Math.Round(k.Alpha[i] * 255);
		}
		Marshal.Copy(outPx, 0, cd.Scan0, outPx.Length);
		crop.UnlockBits(cd);
		var final = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb);
		using (var gr = Graphics.FromImage(final)) {
			gr.InterpolationMode = InterpolationMode.HighQualityBicubic;
			gr.PixelOffsetMode = PixelOffsetMode.HighQuality;
			gr.DrawImage(crop, 0, 0, outSize, outSize);
		}
		crop.Dispose();
		return final;
	}

	// Square around the centre of box, side = longest edge * pad.
	public static Rectangle Square(Rectangle box, double pad) {
		int side = (int)(Math.Max(box.Width, box.Height) * pad);
		return new Rectangle(box.Left + box.Width / 2 - side / 2, box.Top + box.Height / 2 - side / 2, side, side);
	}

	static void Seed(Queue<int> q, bool[] outside, double[] alpha, int x, int y, int W) {
		int k = y * W + x;
		if (outside[k] || alpha[k] >= 0.6) return;
		outside[k] = true;
		q.Enqueue(k);
	}

	static double Clamp(double v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }
}
