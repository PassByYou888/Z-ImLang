param(
  [Parameter(Mandatory=$true)][string]$IcoPath,
  [string]$PngPath = ''
)
# Programmatically draws the Z.ImLang icon (no image-generation model) and
# packs 16/24/32/48/64/128/256 px PNG frames into a Windows .ico file.
# Run with Windows PowerShell: powershell.exe -ExecutionPolicy Bypass -File make-icon.ps1 -IcoPath out.ico -PngPath out.png
Add-Type -AssemblyName System.Drawing
$code = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Collections.Generic;

public static class ImLangIconMaker {
  static GraphicsPath RoundRect(RectangleF r, float rad) {
    var p = new GraphicsPath();
    float d = rad * 2;
    p.AddArc(r.X, r.Y, d, d, 180, 90);
    p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
    p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
    p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
    p.CloseFigure();
    return p;
  }
  static Bitmap Draw(int S) {
    var bmp = new Bitmap(S, S, PixelFormat.Format32bppArgb);
    using (var g = Graphics.FromImage(bmp)) {
      g.SmoothingMode = SmoothingMode.AntiAlias;
      g.InterpolationMode = InterpolationMode.HighQualityBicubic;
      g.Clear(Color.Transparent);
      float pad = S * 0.06f;
      var rect = new RectangleF(pad, pad, S - pad * 2, S - pad * 2);
      float r = S * 0.22f;
      using (var path = RoundRect(rect, r))
      using (var br = new LinearGradientBrush(rect, Color.FromArgb(255, 14, 165, 233), Color.FromArgb(255, 124, 58, 237), 135f)) {
        g.FillPath(br, path);
      }
      var hi = new RectangleF(pad + S*0.04f, pad + S*0.04f, S - pad*2 - S*0.08f, (S - pad*2) * 0.46f);
      using (var path = RoundRect(hi, S*0.17f))
      using (var br = new LinearGradientBrush(hi, Color.FromArgb(70, 255, 255, 255), Color.FromArgb(0, 255, 255, 255), 90f)) {
        g.FillPath(br, path);
      }
      float m = S * 0.25f;
      using (var pen = new Pen(Color.White, Math.Max(1.5f, S * 0.095f))) {
        pen.LineJoin = LineJoin.Round; pen.StartCap = LineCap.Round; pen.EndCap = LineCap.Round;
        g.DrawLine(pen, m, S*0.33f, S-m, S*0.33f);
        g.DrawLine(pen, S-m, S*0.33f, m, S*0.67f);
        g.DrawLine(pen, m, S*0.67f, S-m, S*0.67f);
      }
      float cx = S*0.79f, cy = S*0.20f, d = Math.Max(1.5f, S*0.055f);
      PointF[] dia = { new PointF(cx, cy-d), new PointF(cx+d, cy), new PointF(cx, cy+d), new PointF(cx-d, cy) };
      using (var b = new SolidBrush(Color.FromArgb(255, 253, 224, 71))) g.FillPolygon(b, dia);
    }
    return bmp;
  }
  public static void Build(string icoPath, string pngPath) {
    int[] sizes = { 16, 24, 32, 48, 64, 128, 256 };
    var pngs = new List<byte[]>();
    foreach (int s in sizes) {
      using (var bmp = Draw(s)) {
        if (s == 256 && pngPath.Length > 0) bmp.Save(pngPath, ImageFormat.Png);
        using (var ms = new MemoryStream()) { bmp.Save(ms, ImageFormat.Png); pngs.Add(ms.ToArray()); }
      }
    }
    using (var fs = new FileStream(icoPath, FileMode.Create))
    using (var bw = new BinaryWriter(fs)) {
      bw.Write((short)0); bw.Write((short)1); bw.Write((short)sizes.Length);
      int offset = 6 + 16 * sizes.Length;
      for (int i = 0; i < sizes.Length; i++) {
        int s = sizes[i];
        bw.Write((byte)(s >= 256 ? 0 : s)); bw.Write((byte)(s >= 256 ? 0 : s));
        bw.Write((byte)0); bw.Write((byte)0);
        bw.Write((short)1); bw.Write((short)32);
        bw.Write(pngs[i].Length); bw.Write(offset);
        offset += pngs[i].Length;
      }
      foreach (var p in pngs) bw.Write(p);
    }
  }
}
'@
Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
[ImLangIconMaker]::Build($IcoPath, $PngPath)