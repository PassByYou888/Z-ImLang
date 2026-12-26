unit Z.ImLang.Surface;

{
  Z.ImLang.Surface - the painting layer of the image language.

  TImSurface wraps one TMRaster (the memory raster engine) and adds what a
  card / poster generator needs on top of it:

    * anti-aliased vector shapes through Z.Agg (rounded rectangles, ellipses,
      lines, polygons, stars, dashes, grids, rings, stripes, vignette)
      - solid or two-stop linear gradient, optional stroke, opacity, rotation
    * soft shadows (rasterise the shape, SigmaGaussian the alpha, composite)
    * images: fit cover/contain/stretch, rounded / circle mask, grayscale,
      opacity and Agg blend modes (multiply, screen, overlay, ...)
    * text: UTF-8 in, measured with the engine's baked font, wrapped, aligned,
      auto-fitted to a box, optional drop shadow

  Text encoding note: on FPC the engine's SystemString is AnsiString and its
  font table is indexed by Unicode code point.  A UTF-8 buffer must therefore
  be decoded (UTF8Decode) and handed over as the wide form; ImEngineText does
  exactly that and is the only place that touches the conversion.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Math, Classes,
  Z.Core, Z.Geometry2D, Z.MemoryRaster, Z.Agg, Z.Agg.Basics, Z.Agg.PixelFormat, Z.PascalStrings,
  Z.ImLang.Types, Z.ImLang.Export;

type
  TImBlendMode = (ibmNormal, ibmMultiply, ibmScreen, ibmOverlay, ibmSoftLight,
    ibmAdd, ibmDarken, ibmLighten, ibmDifference);

  TImSurface = class
  public
    Ras: TMRaster;
    W, H: Integer;
    constructor Create(AW, AH: Integer);
    destructor Destroy; override;

    procedure Clear(const C: TImRGBA; Opacity: Single = 1);

    { ---- vector shapes ---- }
    procedure FillRect(X, Y, RW, RH: Single; const C: TImRGBA; Opacity: Single = 1);
    procedure RoundRect(X, Y, RW, RH, R: Single; const C1, C2: TImRGBA; Grad: Boolean;
      Angle: Single; Opacity: Single = 1; Rotate: Single = 0);
    procedure StrokeRoundRect(X, Y, RW, RH, R: Single; const C: TImRGBA; LW: Single;
      Opacity: Single = 1; Rotate: Single = 0);
    procedure RoundRectEx(X, Y, RW, RH, R: Single; const Fill1, Fill2: TImRGBA; Grad: Boolean;
      Angle: Single; const Stroke: TImRGBA; StrokeW: Single; Shadow: Single;
      const ShadowColor: TImRGBA; ShadowDX, ShadowDY: Single; Opacity, Rotate: Single);
    procedure Ellipse(CX, CY, RX, RY: Single; const C1, C2: TImRGBA; Grad: Boolean; Opacity: Single = 1);
    procedure StrokeEllipse(CX, CY, RX, RY: Single; const C: TImRGBA; LW, Opacity: Single);
    procedure Line(X1, Y1, X2, Y2: Single; const C: TImRGBA; LW, Opacity: Single; RoundCap: Boolean = True);
    procedure Polyline(const Pts: array of TVec2; const C: TImRGBA; LW, Opacity: Single);
    procedure Polygon(const Pts: array of TVec2; const C, C2: TImRGBA; Opacity: Single = 1;
      Grad: Boolean = False; Angle: Single = 90);
    procedure Star(CX, CY, R1, R2: Single; N: Integer; RotDeg: Single; const C: TImRGBA; Opacity: Single = 1);

    procedure ShadowRoundRect(X, Y, RW, RH, R, Blur: Single; const C: TImRGBA; DX, DY: Single);
    procedure ShadowEllipse(CX, CY, RX, RY, Blur: Single; const C: TImRGBA; DX, DY: Single);

    { ---- generative background helpers ---- }
    procedure Vignette(Strength: Single; const C: TImRGBA);
    procedure Noise(Amount: Integer; Seed: Integer = 1);
    procedure Stripes(X, Y, RW, RH, Gap, Thick, Angle: Single; const C: TImRGBA; Opacity: Single = 1);
    procedure Grid(X, Y, RW, RH, Step: Single; const C: TImRGBA; LW: Single; Opacity: Single = 1);
    procedure Dots(X, Y, RW, RH, Gap, Radius: Single; const C: TImRGBA; Opacity: Single = 1);
    procedure Rings(CX, CY, R0, RStep: Single; Count: Integer; const C: TImRGBA; LW, Opacity: Single);
    procedure BlurAll(Sigma: Single);

    { ---- images ---- }
    procedure DrawRasterAt(const Src: TMRaster; DX, DY, DW, DH: Single; Opacity: Single = 1;
      Blend: TImBlendMode = ibmNormal; SrcX: Single = 0; SrcY: Single = 0; SrcW: Single = 0; SrcH: Single = 0);
    function DrawImage(const Path: string; X, Y, RW, RH: Single; const Fit: string; Radius: Single;
      Circle: Boolean; Opacity: Single; Blend: TImBlendMode; Gray: Single; const Tint: TImRGBA;
      HasTint: Boolean; FocusX, FocusY: Single): Boolean;

    { ---- text ---- }
    function TextW(const S: string; Size: Single): Single;
    function TextInkH(const S: string; Size: Single; out InkTop: Single): Single;
    procedure Text(const S: string; X, Y, Size: Single; const C: TImRGBA; Opacity: Single = 1;
      Align: Integer = 0; Shadow: Boolean = False; ShadowOpacity: Single = 0.55;
      ShadowDX: Single = 2; ShadowDY: Single = 3);
    function WrapLines(const S: string; Size, MaxW: Single): TImStringArray;
    function DrawTextBlock(const S: string; X, Y, MaxW, Size, LineH: Single; const C: TImRGBA;
      Align: Integer; Opacity: Single; Shadow: Boolean = False; ShadowOpacity: Single = 0.4): Single;
    function FitLineSize(const S: string; MaxW, PrefSize, MinSize: Single): Single;
    function FitBlockSize(const S: string; MaxW, MaxH, PrefSize, MinSize: Single): Single;

    procedure SaveToFile(const FileName: string);
    function SaveToFileEx(const FileName, Format: string; Quality: Integer;
      const Matte: TImRGBA; out ExportRes: TImExportResult): Boolean;
  end;

var
  { Directory relative image paths resolve against; set by the engine per run. }
  ImBaseDir: string = '';

function ImEngineText(const S: string): SystemString;
function ImBlendOf(const S: string): TImBlendMode;
function ImResolvePath(const Path: string): string;
function ImLoadRaster(const Path: string): TMRaster;
procedure ImClearImageCache;
procedure ImPruneImageCache;

implementation

function ImSameRGBA(const A, B: TImRGBA): Boolean; inline;
begin
  Result := (A.R = B.R) and (A.G = B.G) and (A.B = B.B) and (A.A = B.A);
end;

var
  ImageCachePath: array of string;
  ImageCacheRas: array of TMRaster;

function ImEngineText(const S: string): SystemString;
begin
  Result := SystemString(UTF8Decode(S));
end;

function ImBlendOf(const S: string): TImBlendMode;
var
  T: string;
begin
  T := LowerCase(ImTrim(S));
  if (T = 'multiply') or (T = 'mul') then
      Result := ibmMultiply
  else if T = 'screen' then
      Result := ibmScreen
  else if T = 'overlay' then
      Result := ibmOverlay
  else if (T = 'softlight') or (T = 'soft-light') or (T = 'soft') then
      Result := ibmSoftLight
  else if (T = 'add') or (T = 'plus') or (T = 'lighten-add') then
      Result := ibmAdd
  else if T = 'darken' then
      Result := ibmDarken
  else if T = 'lighten' then
      Result := ibmLighten
  else if (T = 'difference') or (T = 'diff') then
      Result := ibmDifference
  else
      Result := ibmNormal;
end;

function ImResolvePath(const Path: string): string;
var
  T, Alt: string;
  I: Integer;
begin
  T := ImTrim(Path);
  if T = '' then
      Exit('');
  if (T[1] = '/') or ((Length(T) > 1) and (T[2] = ':')) then
      Exit(T);
  if ImBaseDir <> '' then
    begin
      Alt := IncludeTrailingPathDelimiter(ImBaseDir) + T;
      if FileExists(Alt) then
          Exit(Alt);
      { backslash / slash variant }
      Alt := IncludeTrailingPathDelimiter(ImBaseDir) + StringReplace(T, '/', PathDelim, [rfReplaceAll]);
      if FileExists(Alt) then
          Exit(Alt);
      Alt := IncludeTrailingPathDelimiter(ImBaseDir) + StringReplace(T, '\', PathDelim, [rfReplaceAll]);
      if FileExists(Alt) then
          Exit(Alt);
    end;
  if FileExists(T) then
      Exit(T);
  for I := 1 to 1 do
      ;
  Result := T;
end;

function ImLoadRaster(const Path: string): TMRaster;
var
  I, N: Integer;
  P: string;
  R: TMRaster;
begin
  P := ImResolvePath(Path);
  if P = '' then
      Exit(nil);
  for I := High(ImageCachePath) downto 0 do
    if ImageCachePath[I] = P then
        Exit(ImageCacheRas[I]);
  if not FileExists(P) then
      Exit(nil);
  R := TMRaster.Create;
  try
    R.LoadFromFile(P);
  except
    FreeAndNil(R);
  end;
  if R = nil then
      Exit(nil);
  if R.IsEmpty then
    begin
      R.Free;
      Exit(nil);
    end;
  N := Length(ImageCachePath);
  SetLength(ImageCachePath, N + 1);
  SetLength(ImageCacheRas, N + 1);
  ImageCachePath[N] := P;
  ImageCacheRas[N] := R;
  Result := R;
end;

procedure ImClearImageCache;
var
  I: Integer;
begin
  for I := 0 to High(ImageCacheRas) do
    if ImageCacheRas[I] <> nil then
        ImageCacheRas[I].Free;
  SetLength(ImageCachePath, 0);
  SetLength(ImageCacheRas, 0);
end;

procedure ImPruneImageCache;
var
  I: Integer;
  Doomed: array of TMRaster;
  K: Integer;
begin
  { Drop entries whose file no longer exists and keep the cache bounded. }
  K := 0;
  SetLength(Doomed, 0);
  for I := 0 to High(ImageCachePath) do
    if not FileExists(ImageCachePath[I]) then
      begin
        SetLength(Doomed, K + 1);
        Doomed[K] := ImageCacheRas[I];
        Inc(K);
        ImageCacheRas[I] := nil;
        ImageCachePath[I] := '';
      end;
  for I := 0 to K - 1 do
      Doomed[I].Free;
end;

function AggBlendOf(M: TImBlendMode): TAggBlendMode;
begin
  case M of
    ibmMultiply: Result := bmMultiply;
    ibmScreen: Result := bmScreen;
    ibmOverlay: Result := bmOverlay;
    ibmSoftLight: Result := bmSoftLight;
    ibmAdd: Result := bmPlus;
    ibmDarken: Result := bmDarken;
    ibmLighten: Result := bmLighten;
    ibmDifference: Result := bmDifference;
  else
    Result := bmDestination;
  end;
end;

procedure DrawRasterTo(Dst, Src: TMRaster; DX, DY, DW, DH, Opacity: Single;
  Blend: TImBlendMode; SrcX, SrcY, SrcW, SrcH: Single);
var
  A: Cardinal;
begin
  if (Dst = nil) or (Src = nil) or Src.IsEmpty or (Opacity <= 0) or (DW <= 0) or (DH <= 0) then
      Exit;
  if SrcW <= 0 then
    begin
      SrcX := 0;
      SrcY := 0;
      SrcW := Src.Width;
      SrcH := Src.Height;
    end;
  A := Round(Clamp(Opacity, 0, 1) * 255);
  Dst.OpenAgg;
  try
    Dst.Agg.ResetTransformations;
    Dst.Agg.ResetPath;
    Dst.Agg.ImageBlendMode := AggBlendOf(Blend);
    Dst.Agg.ImageFilter := ifBilinear;
    Dst.Agg.SetImageBlendColor(255, 255, 255, A);
    Dst.Agg.TransformImage(Src.AggImage, Trunc(SrcX), Trunc(SrcY), Trunc(SrcX + SrcW),
      Trunc(SrcY + SrcH), DX, DY, DX + DW, DY + DH);
  finally
    Dst.CloseAgg;
  end;
end;

function GradEndpoints(X, Y, RW, RH, Angle: Single; out P1, P2: TVec2): Boolean;
var
  CX, CY, Rad, DX, DY, L: Single;
begin
  CX := X + RW * 0.5;
  CY := Y + RH * 0.5;
  Rad := DegToRad(Angle);
  DX := Cos(Rad);
  DY := Sin(Rad);
  { Half-length of the diagonal projection so the gradient spans the box. }
  L := (Abs(DX) * RW + Abs(DY) * RH) * 0.5;
  if L < 0.5 then
      L := 0.5;
  P1 := Vec2(CX - DX * L, CY - DY * L);
  P2 := Vec2(CX + DX * L, CY + DY * L);
  Result := True;
end;

{ --------------------------------------------------------------------------- }
{ TImSurface                                                                  }
{ --------------------------------------------------------------------------- }

constructor TImSurface.Create(AW, AH: Integer);
begin
  inherited Create;
  if AW < 1 then
      AW := 1;
  if AH < 1 then
      AH := 1;
  W := AW;
  H := AH;
  Ras := TMRaster.Create;
  Ras.SetSize(W, H, RColor(0, 0, 0, 0));
end;

destructor TImSurface.Destroy;
begin
  if Ras <> nil then
      Ras.Free;
  inherited Destroy;
end;

procedure TImSurface.Clear(const C: TImRGBA; Opacity: Single);
var
  X, Y: Integer;
  Row: PRColorEntryArray;
  E: TRColorEntry;
begin
  E.B := Byte(EnsureRange(Round(C.B * Opacity), 0, 255));
  E.G := Byte(EnsureRange(Round(C.G * Opacity), 0, 255));
  E.R := Byte(EnsureRange(Round(C.R * Opacity), 0, 255));
  E.A := Byte(EnsureRange(Round(C.A * Opacity), 0, 255));
  for Y := 0 to H - 1 do
    begin
      Row := PRColorEntryArray(Ras.ScanLine[Y]);
      for X := 0 to W - 1 do
          Row^[X] := E;
    end;
end;

procedure TImSurface.SaveToFile(const FileName: string);
var
  Res: TImExportResult;
begin
  ImExportRaster(Ras, FileName, '', 92, ImRGBA(255, 255, 255, 255), Res);
end;

function TImSurface.SaveToFileEx(const FileName, Format: string; Quality: Integer;
  const Matte: TImRGBA; out ExportRes: TImExportResult): Boolean;
begin
  Result := ImExportRaster(Ras, FileName, Format, Quality, Matte, ExportRes);
end;

procedure TImSurface.FillRect(X, Y, RW, RH: Single; const C: TImRGBA; Opacity: Single);
begin
  if (RW <= 0) or (RH <= 0) or (Opacity <= 0) or (C.A = 0) then
      Exit;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    Ras.Agg.ResetPath;
    Ras.Agg.NoLine;
    Ras.Agg.FillColor := ImToRColor(C, Opacity);
    Ras.Agg.Rectangle(X, Y, X + RW, Y + RH);
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.RoundRect(X, Y, RW, RH, R: Single; const C1, C2: TImRGBA;
  Grad: Boolean; Angle: Single; Opacity: Single; Rotate: Single);
var
  P1, P2: TVec2;
  CX, CY: Single;
begin
  if (RW <= 0) or (RH <= 0) or (Opacity <= 0) then
      Exit;
  if R < 0 then
      R := 0;
  if R > Min(RW, RH) * 0.5 then
      R := Min(RW, RH) * 0.5;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    if Abs(Rotate) > 0.01 then
      begin
        CX := X + RW * 0.5;
        CY := Y + RH * 0.5;
        Ras.Agg.Translate(CX, CY);
        Ras.Agg.Rotate(DegToRad(Rotate));
        Ras.Agg.Translate(-CX, -CY);
      end;
    Ras.Agg.ResetPath;
    Ras.Agg.NoLine;
    if Grad and (not ImSameRGBA(C1, C2)) then
      begin
        GradEndpoints(X, Y, RW, RH, Angle, P1, P2);
        Ras.Agg.FillColor := ImToRColor(C1, Opacity);
        Ras.Agg.FillLinearGradient(P1[0], P1[1], P2[0], P2[1],
          ImToRColor(C1, Opacity), ImToRColor(C2, Opacity), 1.0);
      end
    else
        Ras.Agg.FillColor := ImToRColor(C1, Opacity);
    if R > 0.05 then
        Ras.Agg.RoundedRect(X, Y, X + RW, Y + RH, R)
    else
        Ras.Agg.Rectangle(X, Y, X + RW, Y + RH);
    Ras.Agg.ResetTransformations;
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.StrokeRoundRect(X, Y, RW, RH, R: Single; const C: TImRGBA;
  LW: Single; Opacity: Single; Rotate: Single);
var
  CX, CY: Single;
begin
  if (RW <= 0) or (RH <= 0) or (LW <= 0) or (Opacity <= 0) then
      Exit;
  if R < 0 then
      R := 0;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    if Abs(Rotate) > 0.01 then
      begin
        CX := X + RW * 0.5;
        CY := Y + RH * 0.5;
        Ras.Agg.Translate(CX, CY);
        Ras.Agg.Rotate(DegToRad(Rotate));
        Ras.Agg.Translate(-CX, -CY);
      end;
    Ras.Agg.ResetPath;
    Ras.Agg.NoFill;
    Ras.Agg.LineWidth := LW;
    Ras.Agg.LineColor := ImToRColor(C, Opacity);
    if R > 0.05 then
        Ras.Agg.RoundedRect(X, Y, X + RW, Y + RH, R)
    else
        Ras.Agg.Rectangle(X, Y, X + RW, Y + RH);
    Ras.Agg.ResetTransformations;
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.RoundRectEx(X, Y, RW, RH, R: Single; const Fill1, Fill2: TImRGBA;
  Grad: Boolean; Angle: Single; const Stroke: TImRGBA; StrokeW: Single; Shadow: Single;
  const ShadowColor: TImRGBA; ShadowDX, ShadowDY: Single; Opacity, Rotate: Single);
begin
  if Shadow > 0 then
      ShadowRoundRect(X, Y, RW, RH, R, Shadow, ShadowColor, ShadowDX, ShadowDY);
  if (Fill1.A > 0) or (Grad and (Fill2.A > 0)) then
      RoundRect(X, Y, RW, RH, R, Fill1, Fill2, Grad, Angle, Opacity, Rotate);
  if (Stroke.A > 0) and (StrokeW > 0) then
      StrokeRoundRect(X, Y, RW, RH, R, Stroke, StrokeW, Opacity, Rotate);
end;

procedure TImSurface.Ellipse(CX, CY, RX, RY: Single; const C1, C2: TImRGBA; Grad: Boolean; Opacity: Single);
begin
  if (RX <= 0) or (RY <= 0) or (Opacity <= 0) then
      Exit;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    Ras.Agg.ResetPath;
    Ras.Agg.NoLine;
    if Grad and (not ImSameRGBA(C1, C2)) then
      begin
        Ras.Agg.FillColor := ImToRColor(C1, Opacity);
        Ras.Agg.FillLinearGradient(CX - RX, CY - RY, CX + RX, CY + RY,
          ImToRColor(C1, Opacity), ImToRColor(C2, Opacity), 1.0);
      end
    else
        Ras.Agg.FillColor := ImToRColor(C1, Opacity);
    Ras.Agg.Ellipse(CX, CY, RX, RY);
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.StrokeEllipse(CX, CY, RX, RY: Single; const C: TImRGBA; LW, Opacity: Single);
begin
  if (RX <= 0) or (RY <= 0) or (LW <= 0) or (Opacity <= 0) then
      Exit;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    Ras.Agg.ResetPath;
    Ras.Agg.NoFill;
    Ras.Agg.LineWidth := LW;
    Ras.Agg.LineColor := ImToRColor(C, Opacity);
    Ras.Agg.Ellipse(CX, CY, RX, RY);
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.Line(X1, Y1, X2, Y2: Single; const C: TImRGBA; LW, Opacity: Single; RoundCap: Boolean);
begin
  if (LW <= 0) or (Opacity <= 0) then
      Exit;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    Ras.Agg.ResetPath;
    Ras.Agg.MoveTo(X1, Y1);
    Ras.Agg.LineTo(X2, Y2);
    Ras.Agg.LineWidth := LW;
    if RoundCap then
        Ras.Agg.LineCap := lcRound;
    Ras.Agg.LineColor := ImToRColor(C, Opacity);
    Ras.Agg.DrawPath(dpfStrokeOnly);
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.Polyline(const Pts: array of TVec2; const C: TImRGBA; LW, Opacity: Single);
var
  I: Integer;
begin
  if (Length(Pts) < 2) or (LW <= 0) or (Opacity <= 0) then
      Exit;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    Ras.Agg.ResetPath;
    Ras.Agg.MoveTo(Pts[0][0], Pts[0][1]);
    for I := 1 to High(Pts) do
        Ras.Agg.LineTo(Pts[I][0], Pts[I][1]);
    Ras.Agg.LineWidth := LW;
    Ras.Agg.LineCap := lcRound;
    Ras.Agg.LineJoin := ljRound;
    Ras.Agg.LineColor := ImToRColor(C, Opacity);
    Ras.Agg.DrawPath(dpfStrokeOnly);
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.Polygon(const Pts: array of TVec2; const C, C2: TImRGBA; Opacity: Single;
  Grad: Boolean; Angle: Single);
var
  I: Integer;
  MinX, MinY, MaxX, MaxY: Single;
  P1, P2: TVec2;
begin
  if (Length(Pts) < 3) or (Opacity <= 0) then
      Exit;
  MinX := Pts[0][0];
  MaxX := MinX;
  MinY := Pts[0][1];
  MaxY := MinY;
  for I := 1 to High(Pts) do
    begin
      MinX := Min(MinX, Pts[I][0]);
      MaxX := Max(MaxX, Pts[I][0]);
      MinY := Min(MinY, Pts[I][1]);
      MaxY := Max(MaxY, Pts[I][1]);
    end;
  Ras.OpenAgg;
  try
    Ras.Agg.ResetTransformations;
    Ras.Agg.ResetPath;
    Ras.Agg.MoveTo(Pts[0][0], Pts[0][1]);
    for I := 1 to High(Pts) do
        Ras.Agg.LineTo(Pts[I][0], Pts[I][1]);
    Ras.Agg.ClosePolygon;
    if Grad and (not ImSameRGBA(C, C2)) then
      begin
        GradEndpoints(MinX, MinY, MaxX - MinX, MaxY - MinY, Angle, P1, P2);
        Ras.Agg.FillLinearGradient(P1[0], P1[1], P2[0], P2[1],
          ImToRColor(C, Opacity), ImToRColor(C2, Opacity), 1.0);
      end
    else
        Ras.Agg.FillColor := ImToRColor(C, Opacity);
    Ras.Agg.DrawPath(dpfFillOnly);
  finally
    Ras.CloseAgg;
  end;
end;

procedure TImSurface.Star(CX, CY, R1, R2: Single; N: Integer; RotDeg: Single;
  const C: TImRGBA; Opacity: Single);
var
  Pts: array of TVec2;
  I, K: Integer;
  A: Single;
begin
  if (N < 3) or (R1 <= 0) then
      Exit;
  SetLength(Pts, N * 2);
  K := 0;
  for I := 0 to N * 2 - 1 do
    begin
      A := DegToRad(RotDeg - 90 + I * (360.0 / (N * 2)));
      if I mod 2 = 0 then
          Pts[K] := Vec2(CX + Cos(A) * R1, CY + Sin(A) * R1)
      else
          Pts[K] := Vec2(CX + Cos(A) * R2, CY + Sin(A) * R2);
      Inc(K);
    end;
  Polygon(Pts, C, C, Opacity);
end;

procedure TImSurface.ShadowRoundRect(X, Y, RW, RH, R, Blur: Single; const C: TImRGBA; DX, DY: Single);
begin
  ShadowEllipse(X + RW * 0.5, Y + RH * 0.5, RW * 0.5, RH * 0.5, Blur, C, DX, DY);
end;

procedure TImSurface.ShadowEllipse(CX, CY, RX, RY, Blur: Single; const C: TImRGBA; DX, DY: Single);
var
  Pad, TW, TH: Integer;
  Tmp: TMRaster;
  CC: TRColor;
begin
  if (C.A = 0) or (RX <= 0) or (RY <= 0) then
      Exit;
  Pad := Ceil(Blur * 2.2) + 2;
  TW := Ceil(RX * 2) + Pad * 2;
  TH := Ceil(RY * 2) + Pad * 2;
  if TW < 2 then
      TW := 2;
  if TH < 2 then
      TH := 2;
  Tmp := TMRaster.Create;
  try
    Tmp.SetSize(TW, TH, RColor(0, 0, 0, 0));
    Tmp.OpenAgg;
    try
      Tmp.Agg.ResetTransformations;
      Tmp.Agg.ResetPath;
      Tmp.Agg.NoLine;
      CC := ImToRColor(C, 1.0);
      Tmp.Agg.FillColor := CC;
      Tmp.Agg.Ellipse(Pad + RX, Pad + RY, RX, RY);
    finally
      Tmp.CloseAgg;
    end;
    if Blur > 0.2 then
        Tmp.SigmaGaussian(Blur);
    DrawRasterAt(Tmp, CX - RX - Pad + DX, CY - RY - Pad + DY, TW, TH, 1.0);
  finally
    Tmp.Free;
  end;
end;

procedure TImSurface.Vignette(Strength: Single; const C: TImRGBA);
var
  X, Y, A: Integer;
  Row: PRColorEntryArray;
  E: TRColorEntry;
  CX, CY, MaxR, DX, DY, Dist, K: Single;
begin
  if Strength <= 0 then
      Exit;
  CX := W * 0.5;
  CY := H * 0.5;
  MaxR := Sqrt(CX * CX + CY * CY);
  if MaxR <= 0 then
      Exit;
  for Y := 0 to H - 1 do
    begin
      Row := PRColorEntryArray(Ras.ScanLine[Y]);
      DY := (Y - CY) / MaxR;
      for X := 0 to W - 1 do
        begin
          DX := (X - CX) / MaxR;
          Dist := Sqrt(DX * DX + DY * DY);
          K := (Dist - 0.35) / 0.65;
          if K <= 0 then
              Continue;
          if K > 1 then
              K := 1;
          K := K * K * (Strength * C.A / 255.0);
          A := Round(K * 255);
          if A <= 0 then
              Continue;
          if A > 255 then
              A := 255;
          E := Row^[X];
          E.R := Byte((Integer(E.R) * (255 - A) + Integer(C.R) * A) div 255);
          E.G := Byte((Integer(E.G) * (255 - A) + Integer(C.G) * A) div 255);
          E.B := Byte((Integer(E.B) * (255 - A) + Integer(C.B) * A) div 255);
          Row^[X] := E;
        end;
    end;
end;

procedure TImSurface.Noise(Amount: Integer; Seed: Integer);
var
  X, Y: Integer;
  Row: PRColorEntryArray;
  C: TRColorEntry;
  D: Integer;
  Rng: Cardinal;

  function NextRand: Integer;
  begin
    Rng := Rng * 1664525 + 1013904223;
    Result := Integer((Rng shr 16) and $FF);
  end;

begin
  if Amount <= 0 then
      Exit;
  Rng := Cardinal(Seed) * 2654435761 + 12345;
  for Y := 0 to H - 1 do
    begin
      Row := PRColorEntryArray(Ras.ScanLine[Y]);
      for X := 0 to W - 1 do
        begin
          C := Row^[X];
          D := (NextRand - 128) * Amount div 128;
          C.B := Byte(EnsureRange(Integer(C.B) + D, 0, 255));
          C.G := Byte(EnsureRange(Integer(C.G) + D, 0, 255));
          C.R := Byte(EnsureRange(Integer(C.R) + D, 0, 255));
          Row^[X] := C;
        end;
    end;
end;

procedure TImSurface.Stripes(X, Y, RW, RH, Gap, Thick, Angle: Single; const C: TImRGBA; Opacity: Single);
var
  Pts: array [0 .. 3] of TVec2;
  I, Count: Integer;
  Rad, DX, DY, NX, NY, Span, S, L: Single;
begin
  if (Gap <= 0) or (Thick <= 0) or (Opacity <= 0) then
      Exit;
  Rad := DegToRad(Angle);
  DX := Cos(Rad);
  DY := Sin(Rad);
  NX := -DY;
  NY := DX;
  Span := Sqrt(RW * RW + RH * RH) + Gap * 2;
  L := Span;
  Count := Ceil(Span / Gap);
  for I := 0 to Count do
    begin
      S := -Span * 0.5 + I * Gap;
      Pts[0] := Vec2(X + RW * 0.5 + NX * S - DX * L, Y + RH * 0.5 + NY * S - DY * L);
      Pts[1] := Vec2(X + RW * 0.5 + NX * S + DX * L, Y + RH * 0.5 + NY * S + DY * L);
      Pts[2] := Vec2(Pts[1][0] + NX * Thick, Pts[1][1] + NY * Thick);
      Pts[3] := Vec2(Pts[0][0] + NX * Thick, Pts[0][1] + NY * Thick);
      Polygon(Pts, C, C, Opacity);
    end;
end;

procedure TImSurface.Grid(X, Y, RW, RH, Step: Single; const C: TImRGBA; LW: Single; Opacity: Single);
var
  P: Single;
  Pts: array [0 .. 1] of TVec2;
  Right, Bottom: Single;
begin
  if (Step <= 0.5) or (Opacity <= 0) or (LW <= 0) then
      Exit;
  Right := X + RW;
  Bottom := Y + RH;
  P := X;
  while P <= Right + 0.01 do
    begin
      Pts[0] := Vec2(P, Y);
      Pts[1] := Vec2(P, Bottom);
      Polyline(Pts, C, LW, Opacity);
      P := P + Step;
    end;
  P := Y;
  while P <= Bottom + 0.01 do
    begin
      Pts[0] := Vec2(X, P);
      Pts[1] := Vec2(Right, P);
      Polyline(Pts, C, LW, Opacity);
      P := P + Step;
    end;
end;

procedure TImSurface.Dots(X, Y, RW, RH, Gap, Radius: Single; const C: TImRGBA; Opacity: Single);
var
  PX, PY, Rows, Cols, I, J: Integer;
  OX, OY: Single;
begin
  if (Gap <= 0.5) or (Radius <= 0) or (Opacity <= 0) then
      Exit;
  Cols := Floor(RW / Gap) + 1;
  Rows := Floor(RH / Gap) + 1;
  OX := X + (RW - (Cols - 1) * Gap) * 0.5;
  OY := Y + (RH - (Rows - 1) * Gap) * 0.5;
  for J := 0 to Rows - 1 do
    for I := 0 to Cols - 1 do
        Ellipse(OX + I * Gap, OY + J * Gap, Radius, Radius, C, C, False, Opacity);
end;

procedure TImSurface.Rings(CX, CY, R0, RStep: Single; Count: Integer; const C: TImRGBA; LW, Opacity: Single);
var
  I: Integer;
begin
  if Count <= 0 then
      Exit;
  for I := 0 to Count - 1 do
      StrokeEllipse(CX, CY, R0 + I * RStep, R0 + I * RStep, C, LW, Opacity);
end;

procedure TImSurface.BlurAll(Sigma: Single);
begin
  if Sigma > 0.2 then
      Ras.SigmaGaussian(Sigma);
end;

procedure TImSurface.DrawRasterAt(const Src: TMRaster; DX, DY, DW, DH: Single; Opacity: Single;
  Blend: TImBlendMode; SrcX, SrcY, SrcW, SrcH: Single);
begin
  DrawRasterTo(Ras, Src, DX, DY, DW, DH, Opacity, Blend, SrcX, SrcY, SrcW, SrcH);
end;

function TImSurface.DrawImage(const Path: string; X, Y, RW, RH: Single; const Fit: string;
  Radius: Single; Circle: Boolean; Opacity: Single; Blend: TImBlendMode; Gray: Single;
  const Tint: TImRGBA; HasTint: Boolean; FocusX, FocusY: Single): Boolean;
var
  Src, Tmp: TMRaster;
  SW, SH, DW, DH: Integer;
  Scale, CX, CY: Single;
  SrcRect, DstRect: TRectV2;
  UseMask: Boolean;
  M: TMRaster;
  I, J: Integer;
  A: Byte;
  FitS: string;
  PX, PY: Integer;
  C: TRColorEntry;
  TR, TG, TB, K, F0, F1, F2, F3: Single;
begin
  Result := False;
  Src := ImLoadRaster(Path);
  if Src = nil then
      Exit;
  DW := Max(1, Round(RW));
  DH := Max(1, Round(RH));
  SW := Src.Width;
  SH := Src.Height;
  FitS := LowerCase(ImTrim(Fit));
  if FitS = '' then
      FitS := 'cover';

  UseMask := Circle or (Radius > 0.5);
  if (not UseMask) and (Gray <= 0.01) and (not HasTint) and (Abs(X - Round(X)) < 0.01) and
    (Abs(Y - Round(Y)) < 0.01) then
    begin
      { Direct path: let the raster engine scale and blend the source region. }
      if FitS = 'stretch' then
          SrcRect := RectV2(0, 0, SW, SH)
      else if FitS = 'contain' then
        begin
          Scale := Min(RW / SW, RH / SH);
          SrcRect := RectV2(0, 0, SW, SH);
          DrawRasterAt(Src, X + (RW - SW * Scale) * 0.5, Y + (RH - SH * Scale) * 0.5,
            SW * Scale, SH * Scale, Opacity, Blend);
          Exit(True);
        end
      else
        begin
          Scale := Max(RW / SW, RH / SH);
          CX := Clamp(FocusX, 0, 1) * SW;
          CY := Clamp(FocusY, 0, 1) * SH;
          SrcRect := RectV2(CX - RW / Scale * 0.5, CY - RH / Scale * 0.5,
            CX + RW / Scale * 0.5, CY + RH / Scale * 0.5);
          if SrcRect[0][0] < 0 then
            begin
              SrcRect[1][0] := SrcRect[1][0] - SrcRect[0][0];
              SrcRect[0][0] := 0;
            end;
          if SrcRect[0][1] < 0 then
            begin
              SrcRect[1][1] := SrcRect[1][1] - SrcRect[0][1];
              SrcRect[0][1] := 0;
            end;
          if SrcRect[1][0] > SW then
              SrcRect[1][0] := SW;
          if SrcRect[1][1] > SH then
              SrcRect[1][1] := SH;
        end;
      DstRect := RectV2(X, Y, X + RW, Y + RH);
      DrawRasterTo(Ras, Src, X, Y, RW, RH, Opacity, Blend, SrcRect[0][0], SrcRect[0][1],
        SrcRect[1][0] - SrcRect[0][0], SrcRect[1][1] - SrcRect[0][1]);
      Exit(True);
    end;

  { Layer path: render the fitted image into a temp raster, decorate it, then
    composite the layer with opacity and blend mode. }
  Tmp := TMRaster.Create;
  try
    Tmp.SetSize(DW, DH, RColor(0, 0, 0, 0));
    if FitS = 'stretch' then
        SrcRect := RectV2(0, 0, SW, SH)
    else if FitS = 'contain' then
      begin
        Scale := Min(DW / SW, DH / SH);
        SrcRect := RectV2(0, 0, SW, SH);
        DrawRasterTo(Tmp, Src, (DW - SW * Scale) * 0.5, (DH - SH * Scale) * 0.5,
          SW * Scale, SH * Scale, 1.0, ibmNormal, 0, 0, 0, 0);
        SrcRect := RectV2(0, 0, 0, 0); { already drawn }
      end
    else
      begin
        Scale := Max(DW / SW, DH / SH);
        CX := Clamp(FocusX, 0, 1) * SW;
        CY := Clamp(FocusY, 0, 1) * SH;
        SrcRect := RectV2(CX - DW / Scale * 0.5, CY - DH / Scale * 0.5,
          CX + DW / Scale * 0.5, CY + DH / Scale * 0.5);
        if SrcRect[0][0] < 0 then
          begin
            SrcRect[1][0] := SrcRect[1][0] - SrcRect[0][0];
            SrcRect[0][0] := 0;
          end;
        if SrcRect[0][1] < 0 then
          begin
            SrcRect[1][1] := SrcRect[1][1] - SrcRect[0][1];
            SrcRect[0][1] := 0;
          end;
        if SrcRect[1][0] > SW then
            SrcRect[1][0] := SW;
        if SrcRect[1][1] > SH then
            SrcRect[1][1] := SH;
      end;
    if SrcRect[1][0] > SrcRect[0][0] then
        DrawRasterTo(Tmp, Src, 0, 0, DW, DH, 1.0, ibmNormal,
          SrcRect[0][0], SrcRect[0][1], SrcRect[1][0] - SrcRect[0][0], SrcRect[1][1] - SrcRect[0][1]);

    if Gray > 0.01 then
      begin
        Tmp.Grayscale;
        if Gray < 0.99 then
          begin
            { Blend the gray version with the original by redrawing colour on top
              with Gray alpha; cheap approximation of a partial desaturation. }
            DrawRasterTo(Tmp, Src, 0, 0, DW, DH, 1.0 - Gray, ibmNormal,
              SrcRect[0][0], SrcRect[0][1], SrcRect[1][0] - SrcRect[0][0], SrcRect[1][1] - SrcRect[0][1]);
          end;
      end;

    if HasTint and (Tint.A > 0) then
      begin
        TR := Tint.R / 255.0;
        TG := Tint.G / 255.0;
        TB := Tint.B / 255.0;
        K := Tint.A / 255.0;
        for J := 0 to DH - 1 do
          for PX := 0 to DW - 1 do
            begin
              A := Tmp.PixelAlpha[PX, J];
              if A > 0 then
                begin
                  RColor2F(Tmp.Pixel[PX, J], F0, F1, F2, F3);
                  Tmp.Pixel[PX, J] := RColor(
                    Byte(Round(F0 * 255 * (1 - K * (1 - TR)))),
                    Byte(Round(F1 * 255 * (1 - K * (1 - TG)))),
                    Byte(Round(F2 * 255 * (1 - K * (1 - TB)))),
                    A);
                end;
            end;
      end;

    if UseMask then
      begin
        M := TMRaster.Create;
        try
          M.SetSize(DW, DH, RColor(0, 0, 0, 0));
          M.OpenAgg;
          try
            M.Agg.ResetTransformations;
            M.Agg.ResetPath;
            M.Agg.NoLine;
            M.Agg.FillColor := RColor(255, 255, 255, 255);
            if Circle then
                M.Agg.Ellipse(DW * 0.5, DH * 0.5, DW * 0.5, DH * 0.5)
            else
                M.Agg.RoundedRect(0, 0, DW, DH, Min(Radius, Min(DW, DH) * 0.5));
          finally
            M.CloseAgg;
          end;
          for J := 0 to DH - 1 do
            begin
              PY := 0;
              while PY < DW do
                begin
                  A := Tmp.PixelAlpha[PY, J];
                  if A > 0 then
                    begin
                      A := Byte((Integer(A) * M.PixelAlpha[PY, J]) div 255);
                      Tmp.PixelAlpha[PY, J] := A;
                    end;
                  Inc(PY);
                end;
            end;
        finally
          M.Free;
        end;
      end;

    DrawRasterAt(Tmp, X, Y, DW, DH, Opacity, Blend);
    Result := True;
  finally
    Tmp.Free;
  end;
end;

function TImSurface.TextW(const S: string; Size: Single): Single;
begin
  Result := Ras.TextSize(ImEngineText(S), Size)[0];
end;

function TImSurface.TextInkH(const S: string; Size: Single; out InkTop: Single): Single;
begin
  Result := Ras.TextInkSize(ImEngineText(S), Size, InkTop)[1];
end;

procedure TImSurface.Text(const S: string; X, Y, Size: Single; const C: TImRGBA; Opacity: Single;
  Align: Integer; Shadow: Boolean; ShadowOpacity: Single; ShadowDX, ShadowDY: Single);
var
  ET: SystemString;
  TW, InkTop: Single;
  DX, DY: Single;
  V: TVec2;
begin
  if (S = '') or (Opacity <= 0) or (C.A = 0) or (Size <= 0.5) then
      Exit;
  ET := ImEngineText(S);
  TW := Ras.TextSize(ET, Size)[0];
  V := Ras.TextInkSize(ET, Size, InkTop);
  DX := X;
  if Align = 1 then
      DX := X - TW * 0.5
  else if Align = 2 then
      DX := X - TW;
  DY := Y - InkTop;
  if Shadow then
      Ras.DrawText(ET, DX + ShadowDX, DY + ShadowDY, Size,
        ImToRColor(ImRGBA(0, 0, 0, 255), Opacity * ShadowOpacity));
  Ras.DrawText(ET, DX, DY, Size, ImToRColor(C, Opacity));
end;

function TImSurface.WrapLines(const S: string; Size, MaxW: Single): TImStringArray;
var
  Params: TImStringArray;
  I: Integer;

  procedure WrapOne(const Para: string);
  var
    P, NextP, LineStart, LastBreak, LastBreakP: Integer;
    CP, Cur: string;
    W: Single;
    C: Char;
    Code: Cardinal;
    Function CharIsCJK(const U: string): Boolean;
    var
      B0: Byte;
    begin
      Result := False;
      if U = '' then
          Exit;
      B0 := Ord(U[1]);
      if B0 < $E0 then
          Exit;
      { CJK ranges start at U+2E80: E2 BA 80 and above.  Treat all 3-byte
        sequences in the CJK blocks as breakable. }
      if (B0 = $E2) then
        begin
          if (Length(U) >= 3) and (Ord(U[2]) >= $BA) then
              Result := True;
        end
      else if B0 >= $E3 then
          Result := True;
    end;
  begin
    if Para = '' then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := '';
        Exit;
      end;
    P := 1;
    LineStart := 1;
    LastBreakP := 0;
    while P <= Length(Para) + 1 do
      begin
        if P > Length(Para) then
          begin
            Cur := Copy(Para, LineStart, P - LineStart);
            if Cur <> '' then
              begin
                SetLength(Result, Length(Result) + 1);
                Result[High(Result)] := Cur;
              end;
            Break;
          end;
        NextP := ImUtf8Next(Para, P);
        CP := Copy(Para, P, NextP - P);
        C := Para[P];
        { Record a break opportunity: after a space, or before a CJK glyph. }
        if (C = ' ') or CharIsCJK(CP) then
            LastBreakP := P;
        Cur := Copy(Para, LineStart, NextP - LineStart);
        W := TextW(Cur, Size);
        if (W > MaxW) and (P > LineStart) then
          begin
            { Break at the last opportunity inside the line, or hard break here. }
            if (LastBreakP > LineStart) and (LastBreakP < P) then
              begin
                SetLength(Result, Length(Result) + 1);
                Result[High(Result)] := ImTrim(Copy(Para, LineStart, LastBreakP - LineStart));
                LineStart := LastBreakP;
                { skip leading spaces of the next line }
                while (LineStart <= Length(Para)) and (Para[LineStart] = ' ') do
                    Inc(LineStart);
                P := LineStart;
                LastBreakP := P;
                Continue;
              end
            else
              begin
                SetLength(Result, Length(Result) + 1);
                Result[High(Result)] := Copy(Para, LineStart, P - LineStart);
                LineStart := P;
                LastBreakP := P;
                Continue;
              end;
          end;
        P := NextP;
      end;
  end;

begin
  SetLength(Result, 0);
  if S = '' then
    begin
      SetLength(Result, 1);
      Result[0] := '';
      Exit;
    end;
  Params := ImSplit(S, #10);
  for I := 0 to High(Params) do
    begin
      { strip trailing CR if the caller passed Windows newlines }
      if (Length(Params[I]) > 0) and (Params[I][Length(Params[I])] = #13) then
          SetLength(Params[I], Length(Params[I]) - 1);
      WrapOne(Params[I]);
    end;
  if Length(Result) = 0 then
    begin
      SetLength(Result, 1);
      Result[0] := '';
    end;
end;

function TImSurface.DrawTextBlock(const S: string; X, Y, MaxW, Size, LineH: Single;
  const C: TImRGBA; Align: Integer; Opacity: Single; Shadow: Boolean; ShadowOpacity: Single): Single;
var
  Lines: TImStringArray;
  I: Integer;
  InkTop, InkH, YY: Single;
  AlignX: Single;
begin
  Result := 0;
  if (S = '') or (Opacity <= 0) then
      Exit;
  if MaxW <= 1 then
      MaxW := 1E9;
  if LineH <= 0 then
      LineH := Size * 1.42;
  Lines := WrapLines(S, Size, MaxW);
  YY := Y;
  case Align of
    1: AlignX := X;
    2: AlignX := X;
  else
    AlignX := X;
  end;
  for I := 0 to High(Lines) do
    begin
      if Lines[I] <> '' then
        begin
          InkH := TextInkH(Lines[I], Size, InkTop);
          Text(Lines[I], AlignX, YY, Size, C, Opacity, Align, Shadow, ShadowOpacity);
          Result := YY - Y + InkH;
        end;
      YY := YY + LineH;
    end;
  if Length(Lines) > 0 then
    begin
      { height from first ink top to last line's bottom }
      Result := (Length(Lines) - 1) * LineH;
      if Lines[High(Lines)] <> '' then
          Result := Result + TextInkH(Lines[High(Lines)], Size, InkTop)
      else
          Result := Result + Size;
    end;
end;

function TImSurface.FitLineSize(const S: string; MaxW, PrefSize, MinSize: Single): Single;
var
  Sz, W: Single;
begin
  Sz := PrefSize;
  if MaxW <= 1 then
      Exit(Sz);
  W := TextW(S, Sz);
  if W <= MaxW then
      Exit(Sz);
  Sz := Sz * (MaxW / W);
  if Sz < MinSize then
      Sz := MinSize;
  { one corrective step: linear scaling is close but glyph advances are integers }
  while (Sz > MinSize) and (TextW(S, Sz) > MaxW) do
      Sz := Sz * 0.97;
  Result := Sz;
end;

function TImSurface.FitBlockSize(const S: string; MaxW, MaxH, PrefSize, MinSize: Single): Single;
var
  Sz, TotalH, LineH: Single;
  Lines: TImStringArray;
  I: Integer;
begin
  Sz := PrefSize;
  if (MaxW <= 1) or (MaxH <= 1) then
      Exit(Sz);
  while Sz > MinSize do
    begin
      Lines := WrapLines(S, Sz, MaxW);
      LineH := Sz * 1.42;
      TotalH := 0;
      for I := 0 to High(Lines) do
          TotalH := TotalH + LineH;
      if TotalH <= MaxH * 1.04 then
          Exit(Sz);
      Sz := Sz * 0.94;
    end;
  Result := Max(Sz, MinSize);
end;

initialization
  ImBaseDir := '';

end.

