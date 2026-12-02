<#
.SYNOPSIS
  Cuts Beastborne's AI-generated combat videos into transparent, feet-anchored PNG frame sequences.

.DESCRIPTION
  1. ffmpeg decodes a fixed crop window of each source clip at a chosen frame rate.
  2. A small compiled C# keyer removes the flat dark background. It floods from the image border so
     dark ink outlines enclosed by the character stay opaque, and it gives glow / spark / smoke effects
     a soft alpha instead of a hard edge.
  3. Every frame of an animation is cropped to that animation's union bounding box and written to
     projects/beastborn/assets/art/Beastborne/frames/<name>/<name>_NNN.png.
  4. frames.json records frame count, fps, per-animation offset (relative to the feet anchor) and size,
     which scripts/player_sprite_rig.gd reads at runtime.

  Native Windows PowerShell + ffmpeg only. No installs, no network.

.PARAMETER Only
  Optional list of animation names to rebuild (default: all).
.PARAMETER KeepRaw
  Keep the raw ffmpeg frames in the work directory.
#>
param(
	[string[]]$Only = @(),
	[string]$WorkDir = (Join-Path $env:TEMP 'beastborne_frame_work'),
	[switch]$KeepRaw,
	[switch]$Preview
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$srcDir = Join-Path $repo 'projects\beastborn\assets\art\Beastborne'
$outRoot = Join-Path $srcDir 'frames'
$ffmpeg = (Get-Command ffmpeg -ErrorAction Stop).Source

# Source clips (the video that is NOT used: Make_this_character_do_a_e0dc583d.mp4 contains a gore frame).
$clipWalk = 'Excellent_can_you_now_make_622152c1.mp4'
$clipMoves = 'Make_th_character_do_more_56ebc9ef.mp4'
$clipWave = 'Can_you_take_this_video_d8ed9dd6.mp4'

# Whole 1280x720 source frame (big slam effects fill it), scaled so the hero stands ~120px tall in-game.
$cropX = 0; $cropY = 0; $cropW = 1280; $cropH = 720
$scale = 0.33
$anchorX = [int][Math]::Round((460 - $cropX) * $scale)   # feet / body centre, source x=460
$anchorY = [int][Math]::Round((608 - $cropY) * $scale)   # ground line, source y=608
$outW = [int][Math]::Round($cropW * $scale); $outH = [int][Math]::Round($cropH * $scale)

# name, clip, start(s), duration(s), fps, loop, fadeLastFrames
$anims = @(
	@{ name = 'idle';           clip = $clipWalk;  start = 0.00; dur = 0.05; fps = 24; loop = $true;  fade = 0 },
	@{ name = 'walk';           clip = $clipWalk;  start = 0.90; dur = 2.40; fps = 24; loop = $true;  fade = 0 },
	@{ name = 'slash_overhead'; clip = $clipMoves; start = 1.10; dur = 0.80; fps = 20; loop = $false; fade = 0 },
	@{ name = 'slash_backhand'; clip = $clipMoves; start = 4.40; dur = 0.55; fps = 24; loop = $false; fade = 0 },
	@{ name = 'thrust';         clip = $clipMoves; start = 3.00; dur = 0.95; fps = 18; loop = $false; fade = 0 },
	@{ name = 'ground_slam';    clip = $clipMoves; start = 5.30; dur = 2.40; fps = 15; loop = $false; fade = 4 },
	@{ name = 'ground_wave';    clip = $clipWave;  start = 5.10; dur = 2.30; fps = 15; loop = $false; fade = 3 }
)
if ($Only.Count -gt 0) { $anims = $anims | Where-Object { $Only -contains $_.name } }

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

public static class BeastKeyer
{
	const int BR = 14, BG = 21, BB = 19;
	const int STRONG = 24;     // clearly foreground
	const int FLOOR = 8;       // below this a pixel is background noise
	const int HALO = 1;
	const int DARKMIN = 12;    // darker-than-backdrop pixels must differ at least this much to count as ink
	const int GROW = 7;        // max reach (px) of dark ink / shading from solid pixels        // ink-outline restoration radius (px)

	public static byte[] Load(string path, out int w, out int h)
	{
		using (Bitmap bmp = new Bitmap(path))
		{
			w = bmp.Width; h = bmp.Height;
			Rectangle r = new Rectangle(0, 0, w, h);
			BitmapData bd = bmp.LockBits(r, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
			byte[] buf = new byte[bd.Stride * h];
			System.Runtime.InteropServices.Marshal.Copy(bd.Scan0, buf, 0, buf.Length);
			bmp.UnlockBits(bd);
			if (bd.Stride != w * 4)
			{
				byte[] tight = new byte[w * h * 4];
				for (int y = 0; y < h; y++) Buffer.BlockCopy(buf, y * bd.Stride, tight, y * w * 4, w * 4);
				return tight;
			}
			return buf;
		}
	}

	public static void Save(string path, byte[] bgra, int w, int h)
	{
		using (Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb))
		{
			Rectangle r = new Rectangle(0, 0, w, h);
			BitmapData bd = bmp.LockBits(r, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
			for (int y = 0; y < h; y++)
				System.Runtime.InteropServices.Marshal.Copy(bgra, y * w * 4, new IntPtr(bd.Scan0.ToInt64() + (long)y * bd.Stride), w * 4);
			bmp.UnlockBits(bd);
			bmp.Save(path, ImageFormat.Png);
		}
	}

	// Returns a BGRA buffer with the background keyed out.
	public static byte[] Key(byte[] src, int w, int h)
	{
		int n = w * h;
		int[] d = new int[n];
		bool[] strong = new bool[n];
		for (int i = 0; i < n; i++)
		{
			int b = src[i * 4], g = src[i * 4 + 1], r = src[i * 4 + 2];
			int dd = Math.Max(Math.Abs(r - BR), Math.Max(Math.Abs(g - BG), Math.Abs(b - BB)));
			d[i] = dd;
			strong[i] = dd >= STRONG;
		}

		// near-strong mask (separable dilation) used for outline restoration and as the flood barrier
		bool[] tmp = new bool[n];
		bool[] near = new bool[n];
		for (int y = 0; y < h; y++)
			for (int x = 0; x < w; x++)
			{
				bool v = false;
				for (int k = -HALO; k <= HALO && !v; k++) { int xx = x + k; if (xx >= 0 && xx < w && strong[y * w + xx]) v = true; }
				tmp[y * w + x] = v;
			}
		for (int y = 0; y < h; y++)
			for (int x = 0; x < w; x++)
			{
				bool v = false;
				for (int k = -HALO; k <= HALO && !v; k++) { int yy = y + k; if (yy >= 0 && yy < h && tmp[yy * w + x]) v = true; }
				near[y * w + x] = v;
			}

		// flood from the border through everything that is not near foreground -> true outside
		bool[] outside = new bool[n];
		Stack<int> st = new Stack<int>();
		for (int x = 0; x < w; x++) { Seed(x, 0, w, near, outside, st); Seed(x, h - 1, w, near, outside, st); }
		for (int y = 0; y < h; y++) { Seed(0, y, w, near, outside, st); Seed(w - 1, y, w, near, outside, st); }
		while (st.Count > 0)
		{
			int p = st.Pop();
			int px = p % w, py = p / w;
			if (px > 0) Seed(px - 1, py, w, near, outside, st);
			if (px < w - 1) Seed(px + 1, py, w, near, outside, st);
			if (py > 0) Seed(px, py - 1, w, near, outside, st);
			if (py < h - 1) Seed(px, py + 1, w, near, outside, st);
		}

		byte[] dst = new byte[n * 4];
		int bgAvg = (BR + BG + BB) / 3;

		// Dark ink / black cape lining / shaded trousers are DARKER than the backdrop, while glow and
		// sparks are always brighter. Grow solid regions from the strong pixels through dark pixels only.
		bool[] dark = new bool[n];
		bool[] solid = new bool[n];
		for (int i = 0; i < n; i++)
		{
			int avg = (src[i * 4] + src[i * 4 + 1] + src[i * 4 + 2]) / 3;
			dark[i] = d[i] >= DARKMIN && avg <= bgAvg + 2;
			solid[i] = strong[i];
		}
		bool[] nxt = new bool[n];
		for (int it = 0; it < GROW; it++)
		{
			Array.Copy(solid, nxt, n);
			for (int y = 0; y < h; y++)
				for (int x = 0; x < w; x++)
				{
					int p = y * w + x;
					if (solid[p] || !dark[p]) continue;
					if ((x > 0 && solid[p - 1]) || (x < w - 1 && solid[p + 1]) || (y > 0 && solid[p - w]) || (y < h - 1 && solid[p + w])) nxt[p] = true;
				}
			bool[] t2 = solid; solid = nxt; nxt = t2;
		}

		for (int i = 0; i < n; i++)
		{
			int b = src[i * 4], g = src[i * 4 + 1], r = src[i * 4 + 2];
			double a;
			if (d[i] >= STRONG) a = 1.0;
			else if (!outside[i] && !near[i]) a = 1.0;                       // enclosed hole (ink inside the body)
			else if (solid[i]) a = 1.0;                                      // dark ink / shading attached to the body
			else a = Math.Min(1.0, Math.Max(0.0, (d[i] - FLOOR) / (double)(STRONG - FLOOR)));
			if (a <= 0.0) continue;
			double cr = r, cg = g, cb = b;
			if (a < 1.0)
			{
				double inv = 1.0 / Math.Max(a, 0.2);   // un-premultiply glow against the dark backdrop
				cr = Clamp(BR + (r - BR) * inv); cg = Clamp(BG + (g - BG) * inv); cb = Clamp(BB + (b - BB) * inv);
			}
			dst[i * 4] = (byte)cb; dst[i * 4 + 1] = (byte)cg; dst[i * 4 + 2] = (byte)cr; dst[i * 4 + 3] = (byte)(a * 255.0 + 0.5);
		}
		return dst;
	}

	static double Clamp(double v) { return v < 0 ? 0 : (v > 255 ? 255 : v); }

	static void Seed(int x, int y, int w, bool[] near, bool[] outside, Stack<int> st)
	{
		int p = y * w + x;
		if (outside[p] || near[p]) return;
		outside[p] = true;
		st.Push(p);
	}

	public static int[] Bounds(byte[] bgra, int w, int h, int alphaMin)
	{
		int x0 = w, y0 = h, x1 = -1, y1 = -1;
		for (int y = 0; y < h; y++)
			for (int x = 0; x < w; x++)
				if (bgra[(y * w + x) * 4 + 3] >= alphaMin)
				{
					if (x < x0) x0 = x; if (x > x1) x1 = x;
					if (y < y0) y0 = y; if (y > y1) y1 = y;
				}
		return new int[] { x0, y0, x1, y1 };
	}

	public static byte[] Crop(byte[] src, int w, int h, int x0, int y0, int cw, int ch)
	{
		byte[] dst = new byte[cw * ch * 4];
		for (int y = 0; y < ch; y++)
		{
			int sy = y0 + y; if (sy < 0 || sy >= h) continue;
			for (int x = 0; x < cw; x++)
			{
				int sx = x0 + x; if (sx < 0 || sx >= w) continue;
				Buffer.BlockCopy(src, (sy * w + sx) * 4, dst, (y * cw + x) * 4, 4);
			}
		}
		return dst;
	}

	public static void MulAlpha(byte[] bgra, double f)
	{
		for (int i = 3; i < bgra.Length; i += 4) bgra[i] = (byte)(bgra[i] * f + 0.5);
	}

	// Mean absolute difference of two equally sized BGRA frames over the pixels either one covers.
	public static double Diff(byte[] a, byte[] b)
	{
		long sum = 0; long cnt = 0;
		for (int i = 0; i < a.Length; i += 4)
		{
			if (a[i + 3] < 128 && b[i + 3] < 128) continue;
			sum += Math.Abs(a[i] - b[i]) + Math.Abs(a[i + 1] - b[i + 1]) + Math.Abs(a[i + 2] - b[i + 2]);
			cnt += 3;
		}
		return cnt == 0 ? 0 : (double)sum / cnt;
	}

	// Composite a keyed frame over a flat backdrop for visual QA.
	public static byte[] OverBackdrop(byte[] fg, int w, int h, int br, int bg, int bb)
	{
		byte[] o = new byte[w * h * 4];
		for (int i = 0; i < w * h; i++)
		{
			double a = fg[i * 4 + 3] / 255.0;
			o[i * 4] = (byte)(fg[i * 4] * a + bb * (1 - a));
			o[i * 4 + 1] = (byte)(fg[i * 4 + 1] * a + bg * (1 - a));
			o[i * 4 + 2] = (byte)(fg[i * 4 + 2] * a + br * (1 - a));
			o[i * 4 + 3] = 255;
		}
		return o;
	}
}
'@

New-Item -ItemType Directory -Force -Path $WorkDir, $outRoot | Out-Null
$meta = [ordered]@{}
$metaPath = Join-Path $outRoot 'frames.json'
if ((Test-Path $metaPath) -and $Only.Count -gt 0) {
	$old = Get-Content $metaPath -Raw | ConvertFrom-Json
	foreach ($p in $old.animations.PSObject.Properties) { $meta[$p.Name] = $p.Value }
}

foreach ($a in $anims) {
	$name = $a.name
	$raw = Join-Path $WorkDir $name
	if (Test-Path $raw) { Remove-Item $raw -Recurse -Force }
	New-Item -ItemType Directory -Force -Path $raw | Out-Null
	$clipPath = Join-Path $srcDir $a.clip
	& $ffmpeg -v error -y -ss $a.start -t $a.dur -i $clipPath -vf ("fps={0},crop={1}:{2}:{3}:{4},scale={5}:{6}:flags=lanczos" -f $a.fps, $cropW, $cropH, $cropX, $cropY, $outW, $outH) (Join-Path $raw 'f_%03d.png')
	if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed for $name" }

	$files = Get-ChildItem $raw -Filter 'f_*.png' | Sort-Object Name
	$keyed = New-Object System.Collections.Generic.List[object]
	$w = 0; $h = 0
	foreach ($f in $files) {
		$buf = [BeastKeyer]::Load($f.FullName, [ref]$w, [ref]$h)
		$keyed.Add([BeastKeyer]::Key($buf, $w, $h))
	}

	# Walk loop: pick the closest-matching frame pair so the cycle repeats without a pop.
	if ($name -eq 'walk') {
		$bestI = 0; $bestJ = $keyed.Count - 1; $best = [double]::MaxValue
		for ($i = 0; $i -lt $keyed.Count - 10; $i++) {
			for ($j = $i + 10; $j -lt $keyed.Count; $j++) {
				$dv = [BeastKeyer]::Diff($keyed[$i], $keyed[$j])
				if ($dv -lt $best) { $best = $dv; $bestI = $i; $bestJ = $j }
			}
		}
		Write-Host ("walk loop: frames {0}..{1} (diff {2:N2}) of {3}" -f $bestI, ($bestJ - 1), $best, $keyed.Count)
		$sub = New-Object System.Collections.Generic.List[object]
		for ($i = $bestI; $i -lt $bestJ; $i++) { $sub.Add($keyed[$i]) }
		$keyed = $sub
	}

	# Union bounds (alpha >= 10 so faint haze does not inflate the canvas)
	$ux0 = $w; $uy0 = $h; $ux1 = -1; $uy1 = -1
	foreach ($k in $keyed) {
		$bb = [BeastKeyer]::Bounds($k, $w, $h, 10)
		if ($bb[2] -lt 0) { continue }
		if ($bb[0] -lt $ux0) { $ux0 = $bb[0] }; if ($bb[1] -lt $uy0) { $uy0 = $bb[1] }
		if ($bb[2] -gt $ux1) { $ux1 = $bb[2] }; if ($bb[3] -gt $uy1) { $uy1 = $bb[3] }
	}
	$ux0 = [Math]::Max(0, $ux0 - 2); $uy0 = [Math]::Max(0, $uy0 - 2)
	$ux1 = [Math]::Min($w - 1, $ux1 + 2); $uy1 = [Math]::Min($h - 1, $uy1 + 2)
	$cw = $ux1 - $ux0 + 1; $ch = $uy1 - $uy0 + 1

	$dest = Join-Path $outRoot $name
	if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
	New-Item -ItemType Directory -Force -Path $dest | Out-Null
	$count = $keyed.Count
	for ($i = 0; $i -lt $count; $i++) {
		$c = [BeastKeyer]::Crop($keyed[$i], $w, $h, $ux0, $uy0, $cw, $ch)
		if ($a.fade -gt 0 -and $i -ge $count - $a.fade) {
			$left = $count - 1 - $i   # 0 on the last frame
			[BeastKeyer]::MulAlpha($c, ($left + 1.0) / ($a.fade + 1.0))
		}
		[BeastKeyer]::Save((Join-Path $dest ("{0}_{1:D3}.png" -f $name, $i)), $c, $cw, $ch)
		if ($Preview -and ($i % [Math]::Max(1, [int]($count / 6)) -eq 0)) {
			$pv = Join-Path $WorkDir 'preview'
			New-Item -ItemType Directory -Force -Path $pv | Out-Null
			[BeastKeyer]::Save((Join-Path $pv ("{0}_{1:D3}.png" -f $name, $i)), [BeastKeyer]::OverBackdrop($c, $cw, $ch, 92, 84, 96), $cw, $ch)
		}
	}
	$meta[$name] = [ordered]@{
		frames = $count; fps = $a.fps; loop = [bool]$a.loop
		offset = @(($ux0 - $anchorX), ($uy0 - $anchorY)); size = @($cw, $ch)
	}
	Write-Host ("{0}: {1} frames, {2}x{3}, offset ({4},{5})" -f $name, $count, $cw, $ch, ($ux0 - $anchorX), ($uy0 - $anchorY))
	if (-not $KeepRaw) { Remove-Item $raw -Recurse -Force }
}

$out = [ordered]@{
	note = 'Generated by tools/Extract-BeastborneFrames.ps1. offset = top-left of each frame relative to the feet anchor (px, unscaled).'
	animations = $meta
}
$out | ConvertTo-Json -Depth 6 | Set-Content -Path $metaPath -Encoding UTF8
Write-Host "Wrote $metaPath"

