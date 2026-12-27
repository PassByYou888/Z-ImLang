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
  Z.Core, Z.Geometry2D, Z.MemoryRaster, Z.Agg, Z.Agg.Basics, Z.Agg.PixelFormat, Z.PascalStrings, Z.UPascalStrings,
  Z.ImLang.Types, Z.ImLang.Export;

type
  TImBlendMode = (ibmNormal, ibmMultiply, ibmScreen, ibmOverlay, ibmSoftLight,
    ibmAdd, ibmDarken, ibmLighten, ibmDifference, ibmHardLight, ibmColorDodge,
    ibmColorBurn, ibmExclusion, ibmSubtract, ibmContrast, ibmInvert);

  { Photo finishing pipeline applied inside DrawImageEx before tint / mask. }
  TImImageFx = record
    Brightness: Single;   { -1 .. 1   add }
    Contrast: Single;     { -1 .. 2   factor 1 + value }
    Saturation: Single;   { -1 .. 1   -1 = grayscale, 1 = double }
    Hue: Single;          { degrees -180 .. 180 }
    Blur: Single;         { gaussian sigma in pixels }
    Sharpen: Single;      { 0 .. 2 unsharp amount }
    Pixelate: Integer;    { block size px, <= 1 = off }
    Vignette: Single;     { 0 .. 1 edge darkening }
    Grain: Integer;       { 0 .. 64 film grain amount }
    Invert: Boolean;
    Sepia: Single;        { 0 .. 1 blend to sepia }
    Duotone: Boolean;
    DuoDark, DuoLight: TImRGBA;
    FlipX, FlipY: Boolean;
  end;

  { Text decoration: drop shadow, outline stroke, neon glow, letter spacing. }
  TImTextFx = record
    Shadow: Boolean;
    ShadowOpacity: Single;
    ShadowDX, ShadowDY: Single;
    ShadowColor: TImRGBA;
    StrokeW: Single;
    StrokeColor: TImRGBA;
    GlowW: Single;
    GlowColor: TImRGBA;
    Spacing: Single;
    Uppercase: Boolean;
  end;

  TImFontSlot = record
    Name: string;
    FilePath: string;
    Raster: TFontRaster;
  end;

  TImSurface = class
  private
    FFontRaster: TFontRaster;   { active master font owned by FFonts }
    FFontPath: string;
    FFontName: string;
    FFonts: array of TImFontSlot;
    function FindFontSlot(const Name: string): Integer;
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
    function DrawImageEx(const Path: string; X, Y, RW, RH: Single; const Fit: string; Radius: Single;
      Circle: Boolean; Opacity: Single; Blend: TImBlendMode; Gray: Single; const Tint: TImRGBA;
      HasTint: Boolean; FocusX, FocusY: Single; const Fx: TImImageFx): Boolean;

    { Candidate font registry.  Load a .zFont made by the external Z-FontBuilder
      (or compatible tool) and optionally activate it.  Logical names let a
      script address fonts such as "heading" / "body" while the files live in
      a candidate directory. }
    function RegisterFont(const Name, Path: string; Activate: Boolean = True): Boolean;
    function UseFontAs(const Name, Path: string): Boolean;
    { Legacy helper: register a .zFont by file name and activate it. }
    function UseFont(const Path: string): Boolean;
    function SelectFont(const Name: string): Boolean;
    function HasFont(const Name: string): Boolean;
    function HasCustomFont: Boolean;
    procedure ResetFont;
    property FontPath: string read FFontPath;
    property FontName: string read FFontName;

    { ---- text ---- }
    function TextW(const S: string; Size: Single): Single;
    function TextInkH(const S: string; Size: Single; out InkTop: Single): Single;
    procedure Text(const S: string; X, Y, Size: Single; const C: TImRGBA; Opacity: Single = 1;
      Align: Integer = 0; Shadow: Boolean = False; ShadowOpacity: Single = 0.55;
      ShadowDX: Single = 2; ShadowDY: Single = 3);
    procedure TextEx(const S: string; X, Y, Size: Single; const C: TImRGBA; Opacity: Single;
      Align: Integer; const Fx: TImTextFx);
    function WrapLines(const S: string; Size, MaxW: Single): TImStringArray;
    function DrawTextBlock(const S: string; X, Y, MaxW, Size, LineH: Single; const C: TImRGBA;
      Align: Integer; Opacity: Single; Shadow: Boolean = False; ShadowOpacity: Single = 0.4): Single;
    function DrawTextBlockEx(const S: string; X, Y, MaxW, Size, LineH: Single; const C: TImRGBA;
      Align: Integer; Opacity: Single; const Fx: TImTextFx): Single;
    function FitLineSize(const S: string; MaxW, PrefSize, MinSize: Single): Single;
    function FitBlockSize(const S: string; MaxW, MaxH, PrefSize, MinSize: Single): Single;

    procedure SaveToFile(const FileName: string);
    function SaveToFileEx(const FileName, Format: string; Quality: Integer;
      const Matte: TImRGBA; out ExportRes: TImExportResult): Boolean;
  end;

var
  { Directory relative image paths resolve against; set by the engine per run. }
  ImBaseDir: string = '';
  { Extra search folder for .zFont files (the workbench sets <exe>\data\fonts). }
  ImFontDir: string = '';

function ImEngineText(const S: string): TUPascalString;
function ImBlendOf(const S: string): TImBlendMode;
function ImResolvePath(const Path: string): string;
function ImResolveFontFile(const Path: string): string;
function ImImageFxInit: TImImageFx;
function ImTextFxInit: TImTextFx;
function ImImageFxIdentity(const Fx: TImImageFx): Boolean;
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

function ImEngineText(const S: string): TUPascalString;
begin
  Result.Text := UTF8Decode(S);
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
  else if (T = 'hardlight') or (T = 'hard-light') or (T = 'hard') then
      Result := ibmHardLight
  else if (T = 'colordodge') or (T = 'dodge') then
      Result := ibmColorDodge
  else if (T = 'colorburn') or (T = 'burn') then
      Result := ibmColorBurn
  else if (T = 'exclusion') or (T = 'excl') then
      Result := ibmExclusion
  else if (T = 'subtract') or (T = 'minus') then
      Result := ibmSubtract
  else if (T = 'contrast') then
      Result := ibmContrast
  else if (T = 'invert') then
      Result := ibmInvert
  else
      Result := ibmNormal;
end;

function ImImageFxInit: TImImageFx;
begin
  Result.Brightness := 1;
  Result.Contrast := 1;
  Result.Saturation := 1;
  Result.Hue := 0;
  Result.Blur := 0;
  Result.Sharpen := 0;
  Result.Pixelate := 0;
  Result.Vignette := 0;
  Result.Grain := 0;
  Result.Invert := False;
  Result.Sepia := 0;
  Result.Duotone := False;
  Result.DuoDark := ImRGBA(15, 23, 42, 255);
  Result.DuoLight := ImRGBA(248, 250, 252, 255);
  Result.FlipX := False;
  Result.FlipY := False;
end;

function ImTextFxInit: TImTextFx;
begin
  Result.Shadow := False;
  Result.ShadowOpacity := 0.55;
  Result.ShadowDX := 2;
  Result.ShadowDY := 3;
  Result.ShadowColor := ImRGBA(0, 0, 0, 255);
  Result.StrokeW := 0;
  Result.StrokeColor := ImRGBA(0, 0, 0, 255);
  Result.GlowW := 0;
  Result.GlowColor := ImRGBA(255, 255, 255, 255);
  Result.Spacing := 0;
  Result.Uppercase := False;
end;

function ImImageFxIdentity(const Fx: TImImageFx): Boolean;
begin
  Result := (Abs(Fx.Brightness - 1) < 0.001) and (Abs(Fx.Contrast - 1) < 0.001) and
    (Abs(Fx.Saturation - 1) < 0.001) and (Abs(Fx.Hue) < 0.001) and (Fx.Blur < 0.05) and
    (Fx.Sharpen < 0.01) and (Fx.Pixelate <= 1) and (Fx.Vignette < 0.001) and
    (Fx.Grain <= 0) and (not Fx.Invert) and (Fx.Sepia < 0.001) and (not Fx.Duotone) and
    (not Fx.FlipX) and (not Fx.FlipY);
end;

function ImResolveFontFile(const Path: string): string;
var
  T: string;
  ExeDir: string;

  function TryOne(const P: string): string;
  begin
    if (P <> '') and FileExists(P) then
        Result := P
    else
        Result := '';
  end;

begin
  T := ImTrim(Path);
  Result := '';
  if T = '' then
      Exit;
  Result := TryOne(T);
  if Result <> '' then
      Exit;
  ExeDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  if ImBaseDir <> '' then
    begin
      Result := TryOne(IncludeTrailingPathDelimiter(ImBaseDir) + T);
      if Result = '' then
          Result := TryOne(IncludeTrailingPathDelimiter(ImBaseDir) + 'fonts' + PathDelim + T);
    end;
  if (Result = '') and (ImFontDir <> '') then
    begin
      Result := TryOne(IncludeTrailingPathDelimiter(ImFontDir) + T);
      if Result = '' then
          Result := TryOne(IncludeTrailingPathDelimiter(ImFontDir) + ExtractFileName(T));
    end;
  if Result = '' then
      Result := TryOne(ExeDir + T);
  if (Result = '') and (ExtractFileDir(T) = '') then
    begin
      Result := TryOne(ExeDir + 'data' + PathDelim + 'fonts' + PathDelim + T);
      if Result = '' then
          Result := TryOne(ExeDir + 'fonts' + PathDelim + T);
    end;
  if Result = '' then
      Result := T;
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
    ibmHardLight: Result := bmHardLight;
    ibmColorDodge: Result := bmColorDodge;
    ibmColorBurn: Result := bmColorBurn;
    ibmExclusion: Result := bmExclusion;
    ibmSubtract: Result := bmMinus;
    ibmContrast: Result := bmContrast;
    ibmInvert: Result := bmInvert;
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
  FFontRaster := nil;
  FFontPath := '';
  FFontName := '';
  SetLength(FFonts, 0);
  Ras := TMRaster.Create;
  Ras.SetSize(W, H, RColor(0, 0, 0, 0));
end;

destructor TImSurface.Destroy;
var
  I: Integer;
begin
  if Ras <> nil then
    begin
      Ras.CloseFont;
      Ras.Free;
    end;
  Ras := nil;
  FFontRaster := nil;
  for I := 0 to High(FFonts) do
    begin
      if FFonts[I].Raster <> nil then
          DisposeObject(FFonts[I].Raster);
      FFonts[I].Raster := nil;
    end;
  SetLength(FFonts, 0);
  inherited Destroy;
end;

function TImSurface.FindFontSlot(const Name: string): Integer;
var
  I: Integer;
  N: string;
begin
  N := LowerCase(ImTrim(Name));
  for I := 0 to High(FFonts) do
      if LowerCase(FFonts[I].Name) = N then
          Exit(I);
  { also allow addressing a registered font by its file base name }
  for I := 0 to High(FFonts) do
      if LowerCase(ChangeFileExt(ExtractFileName(FFonts[I].FilePath), '')) = N then
          Exit(I);
  Result := -1;
end;

function TImSurface.HasFont(const Name: string): Boolean;
begin
  Result := FindFontSlot(Name) >= 0;
end;

function TImSurface.HasCustomFont: Boolean;
begin
  Result := FFontRaster <> nil;
end;

procedure TImSurface.ResetFont;
begin
  Ras.CloseFont;
  FFontRaster := nil;
  FFontPath := '';
  FFontName := '';
end;

function TImSurface.SelectFont(const Name: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  I := FindFontSlot(Name);
  if (I < 0) or (FFonts[I].Raster = nil) then
      Exit;
  Ras.CloseFont;
  Ras.Font := FFonts[I].Raster;
  FFontRaster := FFonts[I].Raster;
  FFontPath := FFonts[I].FilePath;
  FFontName := FFonts[I].Name;
  Result := True;
end;

function TImSurface.RegisterFont(const Name, Path: string; Activate: Boolean): Boolean;
var
  P, N: string;
  FR: TFontRaster;
  I: Integer;
begin
  Result := False;
  P := ImResolveFontFile(Path);
  if (P = '') or (not FileExists(P)) then
      Exit;
  N := ImTrim(Name);
  if N = '' then
      N := ChangeFileExt(ExtractFileName(P), '');
  FR := TFontRaster.Create;
  try
    FR.LoadFromFile(P);
    if FR.FontSize <= 0 then
      begin
        DisposeObject(FR);
        Exit;
      end;
    if not (FR.ValidChar('A') or FR.ValidChar('a') or FR.ValidChar('0')) then
      begin
        DisposeObject(FR);
        Exit;
      end;
    I := FindFontSlot(N);
    if I >= 0 then
      begin
        if FFonts[I].Raster = FFontRaster then
          begin
            Ras.CloseFont;
            FFontRaster := nil;
            FFontPath := '';
            FFontName := '';
          end;
        if FFonts[I].Raster <> nil then
            DisposeObject(FFonts[I].Raster);
        FFonts[I].Name := N;
        FFonts[I].FilePath := P;
        FFonts[I].Raster := FR;
      end
    else
      begin
        I := Length(FFonts);
        SetLength(FFonts, I + 1);
        FFonts[I].Name := N;
        FFonts[I].FilePath := P;
        FFonts[I].Raster := FR;
      end;
    FR := nil;
    if Activate then
        Result := SelectFont(N)
    else
        Result := True;
  except
    if FR <> nil then
        DisposeObject(FR);
    Result := False;
  end;
end;

function TImSurface.UseFontAs(const Name, Path: string): Boolean;
begin
  Result := RegisterFont(Name, Path, True);
end;

function TImSurface.UseFont(const Path: string): Boolean;
begin
  Result := RegisterFont('', Path, True);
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
begin
  Result := DrawImageEx(Path, X, Y, RW, RH, Fit, Radius, Circle, Opacity, Blend, Gray,
    Tint, HasTint, FocusX, FocusY, ImImageFxInit);
end;

procedure ApplyImageFx(Ras: TMRaster; const Fx: TImImageFx);
var
  DW, DH, X, Y, K, B, N, By, Bx: Integer;
  Kf: Single;
  F0, F1, F2, F3, R, G, Bl, A, L, Sx, Sy, V, Edge, DX2, DY2, T: Single;
  Ang, Cs, Sn, NR, NG, NB, CR, CG, CB, Q, KW: Single;
  Lum, Ratio: Single;
  P: DWord;
  Blur: TMRaster;
  AccR, AccG, AccB, AccA, Cnt: Single;
  Seed: Cardinal;
  D1, D2, L1, L2: Single;
  NeedColor: Boolean;
begin
  if Ras = nil then
      Exit;
  DW := Ras.Width;
  DH := Ras.Height;
  if (DW < 1) or (DH < 1) then
      Exit;

  { flips }
  if Fx.FlipX then
    for Y := 0 to DH - 1 do
      for X := 0 to (DW div 2) - 1 do
        begin
          P := Ras.Pixel[X, Y];
          Ras.Pixel[X, Y] := Ras.Pixel[DW - 1 - X, Y];
          Ras.Pixel[DW - 1 - X, Y] := P;
        end;
  if Fx.FlipY then
    for Y := 0 to (DH div 2) - 1 do
      for X := 0 to DW - 1 do
        begin
          P := Ras.Pixel[X, Y];
          Ras.Pixel[X, Y] := Ras.Pixel[X, DH - 1 - Y];
          Ras.Pixel[X, DH - 1 - Y] := P;
        end;

  { pixelate: block average }
  if Fx.Pixelate > 1 then
    begin
      K := Fx.Pixelate;
      Y := 0;
      while Y < DH do
        begin
          X := 0;
          while X < DW do
            begin
              AccR := 0; AccG := 0; AccB := 0; AccA := 0; Cnt := 0;
              for By := Y to Min(DH - 1, Y + K - 1) do
                for Bx := X to Min(DW - 1, X + K - 1) do
                  begin
                    RColor2F(Ras.Pixel[Bx, By], F0, F1, F2, F3);
                    AccR := AccR + F0; AccG := AccG + F1; AccB := AccB + F2; AccA := AccA + F3;
                    Cnt := Cnt + 1;
                  end;
              if Cnt > 0 then
                begin
                  AccR := AccR / Cnt; AccG := AccG / Cnt; AccB := AccB / Cnt; AccA := AccA / Cnt;
                  for By := Y to Min(DH - 1, Y + K - 1) do
                    for Bx := X to Min(DW - 1, X + K - 1) do
                      Ras.Pixel[Bx, By] := RColor(Round(Clamp(AccR, 0, 1) * 255),
                        Round(Clamp(AccG, 0, 1) * 255), Round(Clamp(AccB, 0, 1) * 255),
                        Round(Clamp(AccA, 0, 1) * 255));
                end;
              X := X + K;
            end;
          Y := Y + K;
        end;
    end;

  { color pipeline }
  NeedColor := (Abs(Fx.Brightness - 1) > 0.001) or (Abs(Fx.Contrast - 1) > 0.001) or
    (Abs(Fx.Saturation - 1) > 0.001) or (Abs(Fx.Hue) > 0.001) or Fx.Invert or
    (Fx.Sepia > 0.001) or Fx.Duotone or (Fx.Vignette > 0.001) or (Fx.Grain > 0);
  if NeedColor then
    begin
      Ang := Fx.Hue * Pi / 180.0;
      Cs := Cos(Ang); Sn := Sin(Ang);
      D1 := Fx.DuoDark.R / 255.0; D2 := Fx.DuoDark.G / 255.0; L1 := Fx.DuoDark.B / 255.0;
      { D2 etc reused below via full normalization }
      Seed := 12345;
      for Y := 0 to DH - 1 do
        for X := 0 to DW - 1 do
          begin
            A := Ras.PixelAlpha[X, Y] / 255.0;
            if Ras.PixelAlpha[X, Y] > 0 then
              begin
                RColor2F(Ras.Pixel[X, Y], F0, F1, F2, F3);
                R := F0; G := F1; Bl := F2;
                if Abs(Fx.Brightness - 1) > 0.001 then
                  begin
                    R := R * Fx.Brightness; G := G * Fx.Brightness; Bl := Bl * Fx.Brightness;
                  end;
                if Abs(Fx.Contrast - 1) > 0.001 then
                  begin
                    Kf := Fx.Contrast;
                    R := (R - 0.5) * Kf + 0.5; G := (G - 0.5) * Kf + 0.5; Bl := (Bl - 0.5) * Kf + 0.5;
                  end;
                if Abs(Fx.Saturation - 1) > 0.001 then
                  begin
                    Lum := R * 0.299 + G * 0.587 + Bl * 0.114;
                    Sx := Fx.Saturation;
                    R := Lum + (R - Lum) * Sx; G := Lum + (G - Lum) * Sx; Bl := Lum + (Bl - Lum) * Sx;
                  end;
                if Abs(Fx.Hue) > 0.001 then
                  begin
                    CR := R; CG := G; CB := Bl;
                    R := (0.213 + 0.787 * Cs - 0.213 * Sn) * CR + (0.715 - 0.715 * Cs - 0.715 * Sn) * CG + (0.072 - 0.072 * Cs + 0.928 * Sn) * CB;
                    G := (0.213 - 0.213 * Cs + 0.143 * Sn) * CR + (0.715 + 0.285 * Cs + 0.140 * Sn) * CG + (0.072 - 0.072 * Cs - 0.283 * Sn) * CB;
                    Bl := (0.213 - 0.213 * Cs - 0.787 * Sn) * CR + (0.715 - 0.715 * Cs + 0.715 * Sn) * CG + (0.072 + 0.928 * Cs + 0.072 * Sn) * CB;
                  end;
                if Fx.Invert then
                  begin R := 1.0 - R; G := 1.0 - G; Bl := 1.0 - Bl; end;
                if Fx.Sepia > 0.001 then
                  begin
                    NR := 0.393 * R + 0.769 * G + 0.189 * Bl;
                    NG := 0.349 * R + 0.686 * G + 0.168 * Bl;
                    NB := 0.272 * R + 0.534 * G + 0.131 * Bl;
                    T := Clamp(Fx.Sepia, 0, 1);
                    R := R + (NR - R) * T; G := G + (NG - G) * T; Bl := Bl + (NB - Bl) * T;
                  end;
                if Fx.Duotone then
                  begin
                    Lum := Clamp(R * 0.299 + G * 0.587 + Bl * 0.114, 0, 1);
                    R := (Fx.DuoDark.R + (Fx.DuoLight.R - Fx.DuoDark.R) * Lum) / 255.0;
                    G := (Fx.DuoDark.G + (Fx.DuoLight.G - Fx.DuoDark.G) * Lum) / 255.0;
                    Bl := (Fx.DuoDark.B + (Fx.DuoLight.B - Fx.DuoDark.B) * Lum) / 255.0;
                  end;
                if Fx.Vignette > 0.001 then
                  begin
                    DX2 := (X + 0.5) / DW * 2 - 1;
                    DY2 := (Y + 0.5) / DH * 2 - 1;
                    V := Sqrt(DX2 * DX2 + DY2 * DY2);
                    V := Clamp((V - 0.35) / 1.0, 0, 1);
                    Edge := Clamp(1.0 - Fx.Vignette * V * V * (3 - 2 * V), 0, 1);
                    R := R * Edge; G := G * Edge; Bl := Bl * Edge;
                  end;
                if Fx.Grain > 0 then
                  begin
                    Seed := Seed * 1664525 + 1013904223;
                    T := (Integer(Seed shr 16 and $FF) - 128) / 128.0 * Fx.Grain / 255.0;
                    R := R + T; G := G + T; Bl := Bl + T;
                  end;
                Ras.Pixel[X, Y] := RColor(Round(Clamp(R, 0, 1) * 255),
                  Round(Clamp(G, 0, 1) * 255), Round(Clamp(Bl, 0, 1) * 255),
                  Round(Clamp(A, 0, 1) * 255));
              end;
          end;
    end;

  { blur }
  if Fx.Blur > 0.05 then
      Ras.SigmaGaussian(Fx.Blur);

  { unsharp mask }
  if Fx.Sharpen > 0.01 then
    begin
      Blur := Ras.Clone;
      try
        Blur.SigmaGaussian(1.2);
        KW := Clamp(Fx.Sharpen, 0, 2.0);
        for Y := 0 to DH - 1 do
          for X := 0 to DW - 1 do
            begin
              RColor2F(Ras.Pixel[X, Y], F0, F1, F2, F3);
              RColor2F(Blur.Pixel[X, Y], R, G, Bl, A);
              F0 := Clamp(F0 + (F0 - R) * KW, 0, 1);
              F1 := Clamp(F1 + (F1 - G) * KW, 0, 1);
              F2 := Clamp(F2 + (F2 - Bl) * KW, 0, 1);
              Ras.Pixel[X, Y] := RColor(Round(F0 * 255), Round(F1 * 255), Round(F2 * 255),
                Ras.PixelAlpha[X, Y]);
            end;
      finally
        Blur.Free;
      end;
    end;
end;

function TImSurface.DrawImageEx(const Path: string; X, Y, RW, RH: Single; const Fit: string;
  Radius: Single; Circle: Boolean; Opacity: Single; Blend: TImBlendMode; Gray: Single;
  const Tint: TImRGBA; HasTint: Boolean; FocusX, FocusY: Single;
  const Fx: TImImageFx): Boolean;
var
  Src, Tmp: TMRaster;
  SW, SH, DW, DH: Integer;
  Scale, CX, CY: Single;
  SrcRect: TRectV2;
  UseMask, NoFx: Boolean;
  M: TMRaster;
  PX, PY, J: Integer;
  A: Byte;
  FitS: string;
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
  NoFx := ImImageFxIdentity(Fx);

  UseMask := Circle or (Radius > 0.5);
  if NoFx and (not UseMask) and (Gray <= 0.01) and (not HasTint) and (Abs(X - Round(X)) < 0.01) and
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

    if not NoFx then
        ApplyImageFx(Tmp, Fx);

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
  Fx: TImTextFx;
begin
  Fx := ImTextFxInit;
  Fx.Shadow := Shadow;
  Fx.ShadowOpacity := ShadowOpacity;
  Fx.ShadowDX := ShadowDX;
  Fx.ShadowDY := ShadowDY;
  TextEx(S, X, Y, Size, C, Opacity, Align, Fx);
end;

function Utf8CharCount(const S: string): Integer;
var
  P: Integer;
begin
  Result := 0;
  P := 1;
  while P <= Length(S) do
    begin
      Inc(Result);
      P := ImUtf8Next(S, P);
    end;
end;

function Utf8CharAt(const S: string; Idx: Integer): string;
var
  P, N: Integer;
begin
  Result := '';
  P := 1;
  N := 0;
  while (P <= Length(S)) and (N < Idx) do
    begin
      P := ImUtf8Next(S, P);
      Inc(N);
    end;
  if P <= Length(S) then
    begin
      N := ImUtf8Next(S, P);
      Result := Copy(S, P, N - P);
    end;
end;

procedure DrawImTextPass(Dst: TMRaster; const T: string; X, Y, Size: Single;
  const C: TImRGBA; Op: Single; Spacing: Single);
var
  II, NN: Integer;
  O, E: string;
  CurX: Single;
begin
  if (T = '') or (Op <= 0) or (C.A = 0) then
      Exit;
  if Abs(Spacing) <= 0.01 then
    begin
      E := ImEngineText(T);
      Dst.DrawText(E, X, Y, Size, ImToRColor(C, Op));
    end
  else
    begin
      NN := Utf8CharCount(T);
      CurX := X;
      for II := 0 to NN - 1 do
        begin
          O := Utf8CharAt(T, II);
          E := ImEngineText(O);
          Dst.DrawText(E, CurX, Y, Size, ImToRColor(C, Op));
          CurX := CurX + Dst.TextSize(E, Size)[0] + Spacing;
        end;
    end;
end;

procedure TImSurface.TextEx(const S: string; X, Y, Size: Single; const C: TImRGBA;
  Opacity: Single; Align: Integer; const Fx: TImTextFx);
var
  T, One: string;
  ET: TUPascalString;
  TW, InkTop, DX, DY, Rad, Ang, ChW: Single;
  I, N: Integer;
  UseSpacing: Boolean;
begin
  T := S;
  if T = '' then
      Exit;
  if Opacity <= 0 then
      Exit;
  if Fx.Uppercase then
      T := UpperCase(T);
  if Size <= 0.5 then
      Exit;

  UseSpacing := Abs(Fx.Spacing) > 0.01;
  if not UseSpacing then
    begin
      ET := ImEngineText(T);
      TW := Ras.TextSize(ET, Size)[0];
    end
  else
    begin
      N := Utf8CharCount(T);
      TW := 0;
      for I := 0 to N - 1 do
        begin
          One := Utf8CharAt(T, I);
          TW := TW + Ras.TextSize(ImEngineText(One), Size)[0];
          if I < N - 1 then
              TW := TW + Fx.Spacing;
        end;
    end;
  Ras.TextInkSize(ImEngineText(T), Size, InkTop);
  DX := X;
  if Align = 1 then
      DX := X - TW * 0.5
  else if Align = 2 then
      DX := X - TW;
  DY := Y - InkTop;

  { neon / soft glow: two radii, 16 directions each }
  if Fx.GlowW > 0.05 then
    begin
      for I := 0 to 15 do
        begin
          Ang := I * Pi * 2 / 16;
          Rad := Fx.GlowW;
          DrawImTextPass(Ras, T, DX + Cos(Ang) * Rad, DY + Sin(Ang) * Rad, Size,
            Fx.GlowColor, Opacity * 0.16, Fx.Spacing);
          DrawImTextPass(Ras, T, DX + Cos(Ang) * Rad * 0.55, DY + Sin(Ang) * Rad * 0.55, Size,
            Fx.GlowColor, Opacity * 0.22, Fx.Spacing);
        end;
    end;

  { outline stroke: 16 offsets on the radius circle }
  if Fx.StrokeW > 0.05 then
    begin
      for I := 0 to 15 do
        begin
          Ang := I * Pi * 2 / 16;
          Rad := Fx.StrokeW;
          DrawImTextPass(Ras, T, DX + Cos(Ang) * Rad, DY + Sin(Ang) * Rad, Size,
            Fx.StrokeColor, Opacity * 0.95, Fx.Spacing);
        end;
    end;

  { drop shadow }
  if Fx.Shadow then
      DrawImTextPass(Ras, T, DX + Fx.ShadowDX, DY + Fx.ShadowDY, Size,
        Fx.ShadowColor, Opacity * Fx.ShadowOpacity, Fx.Spacing);

  DrawImTextPass(Ras, T, DX, DY, Size, C, Opacity, Fx.Spacing);
  ChW := TW;
  if ChW < 0 then;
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
  Fx: TImTextFx;
begin
  Fx := ImTextFxInit;
  Fx.Shadow := Shadow;
  Fx.ShadowOpacity := ShadowOpacity;
  Result := DrawTextBlockEx(S, X, Y, MaxW, Size, LineH, C, Align, Opacity, Fx);
end;

function TImSurface.DrawTextBlockEx(const S: string; X, Y, MaxW, Size, LineH: Single;
  const C: TImRGBA; Align: Integer; Opacity: Single; const Fx: TImTextFx): Single;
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
  AlignX := X;
  for I := 0 to High(Lines) do
    begin
      if Lines[I] <> '' then
        begin
          InkH := TextInkH(Lines[I], Size, InkTop);
          TextEx(Lines[I], AlignX, YY, Size, C, Opacity, Align, Fx);
          Result := YY - Y + InkH;
        end;
      YY := YY + LineH;
    end;
  if Length(Lines) > 0 then
    begin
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

