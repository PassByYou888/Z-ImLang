unit Z.ImLang.Catalog;

{
  Z.ImLang.Catalog - built-in card / poster styles of the image language.

  Every style is a self-contained drawing routine over TImSurface.  A style
  receives a TImCardFields record (the text slots a card can fill) and a
  palette (picked by theme name or overridden per run), and paints the whole
  canvas.  Styles use relative coordinates, so the same style renders well on
  1200x630 (OG card), 1080x1080 (square), 1080x1920 (story) and 1600x900.

  Text slots:
    Title     headline
    Subtitle  secondary line
    Body      paragraph; '\n' separates paragraphs, lines starting with '- '
              are treated as list items by styles that support lists
    Tag       small label / category / version / price badge
    Author    author / speaker / handle
    Date      date / episode / issue number (also Number)
    Footer    footer note / url / call to action
    Number    big figure (stat, promo discount, step count ...)
    Quote     quotation body (quote styles)
    Image     main picture path (optional)
    Avatar    round avatar picture path (optional)
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Math, Classes,
  Z.Core, Z.Geometry2D, Z.ImLang.Types, Z.ImLang.Surface;

type
  TImCardFields = record
    Title: string;
    Subtitle: string;
    Body: string;
    Tag: string;
    Author: string;
    Date: string;
    Footer: string;
    Number: string;
    Quote: string;
    Image: string;
    Avatar: string;
  end;

  TImPalette = record
    Bg1, Bg2: TImRGBA;
    Accent1, Accent2: TImRGBA;
    TextC, SubC, MutedC: TImRGBA;
    CardC, StrokeC: TImRGBA;
    Dark: Boolean;
  end;

function ImCardFieldsInit: TImCardFields;
function ImPaletteOf(const Name: string): TImPalette;
function ImPaletteNames: string;

function ImCardStyleCount: Integer;
function ImCardStyleName(Idx: Integer): string;
function ImCardStyleList: string;
function ImCanonStyle(const Name: string): string;
function ImStyleExists(const Name: string): Boolean;

{ Paints one styled card onto S.  Returns False when the style is unknown. }
function ImDrawCard(S: TImSurface; const Style: string; const F: TImCardFields;
  const Theme: string): Boolean;
function ImDrawCardWithPalette(S: TImSurface; const Style: string; const F: TImCardFields;
  const P: TImPalette): Boolean;

{ Replaces palette entries from optional color strings ('' = keep base). }
function ImApplyPaletteOverride(const Base: TImPalette; const Bg, A1, A2: string): TImPalette;

implementation

function ImNamedOrHex(const S: string): TImRGBA;
begin
  if not ImHex(S, Result) then
    if not ImNamedColor(S, Result) then
      Result := ImRGBA(255, 255, 255, 255);
end;

function ImCardFieldsInit: TImCardFields;
begin
  Result.Title := '';
  Result.Subtitle := '';
  Result.Body := '';
  Result.Tag := '';
  Result.Author := '';
  Result.Date := '';
  Result.Footer := '';
  Result.Number := '';
  Result.Quote := '';
  Result.Image := '';
  Result.Avatar := '';
end;

function MkPal(const BG1, BG2, A1, A2, TX, SB, MU, CD, ST: string; Dark: Boolean): TImPalette;
begin
  Result.Bg1 := ImNamedOrHex(BG1);
  Result.Bg2 := ImNamedOrHex(BG2);
  Result.Accent1 := ImNamedOrHex(A1);
  Result.Accent2 := ImNamedOrHex(A2);
  Result.TextC := ImNamedOrHex(TX);
  Result.SubC := ImNamedOrHex(SB);
  Result.MutedC := ImNamedOrHex(MU);
  Result.CardC := ImNamedOrHex(CD);
  Result.StrokeC := ImNamedOrHex(ST);
  Result.Dark := Dark;
end;

function ImPaletteOf(const Name: string): TImPalette;
var
  N: string;
begin
  N := LowerCase(ImTrim(Name));
  if (N = '') or (N = 'dark') or (N = 'slate') or (N = 'midnight') or (N = 'brand') or (N = 'night') then
      Result := MkPal('#0f172a', '#1e293b', '#38bdf8', '#a855f7', '#f8fafc', '#cbd5e1', '#94a3b8', '#1e293b', '#334155', True)
  else if N = 'ocean' then
      Result := MkPal('#082f49', '#0c4a6e', '#22d3ee', '#3b82f6', '#f0f9ff', '#bae6fd', '#7dd3fc', '#0c4a6e', '#0369a1', True)
  else if (N = 'sunset') or (N = 'warm') then
      Result := MkPal('#7c2d12', '#431407', '#fb923c', '#f43f5e', '#fff7ed', '#fed7aa', '#fdba74', '#9a3412', '#c2410c', True)
  else if (N = 'forest') or (N = 'green') then
      Result := MkPal('#052e16', '#064e3b', '#4ade80', '#10b981', '#f0fdf4', '#bbf7d0', '#86efac', '#065f46', '#047857', True)
  else if (N = 'candy') or (N = 'pink') then
      Result := MkPal('#fdf2f8', '#fce7f3', '#ec4899', '#8b5cf6', '#1f2937', '#4b5563', '#6b7280', '#ffffff', '#fbcfe8', False)
  else if (N = 'mono') or (N = 'black') then
      Result := MkPal('#0a0a0a', '#171717', '#fafafa', '#a3a3a3', '#ffffff', '#d4d4d4', '#a3a3a3', '#171717', '#404040', True)
  else if (N = 'gold') or (N = 'lux') then
      Result := MkPal('#1c1917', '#292524', '#f59e0b', '#fde047', '#fffbeb', '#e7e5e4', '#a8a29e', '#292524', '#44403c', True)
  else if (N = 'cyber') or (N = 'neon') then
      Result := MkPal('#09090b', '#18181b', '#22d3ee', '#f0abfc', '#f4f4f5', '#d4d4d8', '#a1a1aa', '#18181b', '#3f3f46', True)
  else if (N = 'pastel') or (N = 'soft') then
      Result := MkPal('#eef2ff', '#fae8ff', '#6366f1', '#ec4899', '#1e1b4b', '#475569', '#64748b', '#ffffff', '#c7d2fe', False)
  else if N = 'crimson' then
      Result := MkPal('#450a0a', '#7f1d1d', '#f87171', '#fbbf24', '#fef2f2', '#fecaca', '#fca5a5', '#7f1d1d', '#b91c1c', True)
  else if N = 'mint' then
      Result := MkPal('#ecfdf5', '#d1fae5', '#10b981', '#0ea5e9', '#064e3b', '#047857', '#059669', '#ffffff', '#a7f3d0', False)
  else if N = 'ink' then
      Result := MkPal('#f8fafc', '#e2e8f0', '#0f172a', '#3b82f6', '#0f172a', '#334155', '#64748b', '#ffffff', '#cbd5e1', False)
  else if (N = 'sand') or (N = 'paper') or (N = 'cream') then
      Result := MkPal('#fffbeb', '#fef3c7', '#d97706', '#b45309', '#1c1917', '#44403c', '#78716c', '#ffffff', '#e7e5e4', False)
  else if N = 'lavender' then
      Result := MkPal('#f5f3ff', '#ede9fe', '#8b5cf6', '#6366f1', '#1e1b4b', '#4c1d95', '#6d28d9', '#ffffff', '#ddd6fe', False)
  else if N = 'plum' then
      Result := MkPal('#2e1065', '#4c1d95', '#c084fc', '#f472b6', '#faf5ff', '#e9d5ff', '#c4b5fd', '#4c1d95', '#6d28d9', True)
  else
      Result := MkPal('#0f172a', '#1e293b', '#38bdf8', '#a855f7', '#f8fafc', '#cbd5e1', '#94a3b8', '#1e293b', '#334155', True);
end;

function ImPaletteNames: string;
begin
  Result := 'dark, ocean, sunset, forest, candy, mono, gold, cyber, pastel, crimson, mint, ink, sand, lavender, plum';
end;

{ --------------------------------------------------------------------------- }
{ style registry                                                               }
{ --------------------------------------------------------------------------- }

type
  TImStyleRec = record
    Name: string;
    Alias: string;
  end;

const
  Styles: array [0 .. 28] of TImStyleRec = (
    (Name: 'hero'; Alias: 'gradient'),
    (Name: 'blog'; Alias: 'cover,og'),
    (Name: 'minimal'; Alias: 'light,clean'),
    (Name: 'quote'; Alias: 'quote-card'),
    (Name: 'stat'; Alias: 'number'),
    (Name: 'magazine'; Alias: 'editorial'),
    (Name: 'product'; Alias: 'feature'),
    (Name: 'event'; Alias: 'poster'),
    (Name: 'social'; Alias: 'tip'),
    (Name: 'profile'; Alias: 'person'),
    (Name: 'terminal'; Alias: 'console'),
    (Name: 'code'; Alias: 'snippet'),
    (Name: 'newsletter'; Alias: 'mail'),
    (Name: 'changelog'; Alias: 'release'),
    (Name: 'checklist'; Alias: 'todo'),
    (Name: 'podcast'; Alias: 'wave'),
    (Name: 'promo'; Alias: 'sale'),
    (Name: 'pricing'; Alias: 'plan'),
    (Name: 'steps'; Alias: 'timeline'),
    (Name: 'note'; Alias: 'sticky'),
    (Name: 'tweet'; Alias: 'xpost'),
    (Name: 'art'; Alias: 'abstract'),
    (Name: 'split'; Alias: 'duo'),
    (Name: 'emblem'; Alias: 'badge'),
    (Name: 'video'; Alias: 'thumb'),
    (Name: 'launch'; Alias: 'release-hero'),
    (Name: 'glass'; Alias: 'frost'),
    (Name: 'banner'; Alias: 'strip'),
    (Name: 'end'; Alias: 'thanks')
  );

function ImCardStyleCount: Integer;
begin
  Result := Length(Styles);
end;

function ImCardStyleName(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].Name
  else
      Result := '';
end;

function ImCardStyleList: string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Styles) do
    begin
      if I > 0 then
          Result := Result + ', ';
      Result := Result + Styles[I].Name;
    end;
end;

function ImCanonStyle(const Name: string): string;
var
  N: string;
  I: Integer;
  Al, One: TImStringArray;
  K: Integer;
begin
  N := LowerCase(ImTrim(Name));
  N := StringReplace(N, '_', '-', [rfReplaceAll]);
  Result := '';
  for I := 0 to High(Styles) do
    begin
      if N = Styles[I].Name then
          Exit(Styles[I].Name);
      Al := ImSplit(Styles[I].Alias, ',');
      for K := 0 to High(Al) do
        begin
          One := ImSplit(ImTrim(Al[K]), ' ');
          if (Length(One) > 0) and (N = One[0]) then
              Exit(Styles[I].Name);
        end;
    end;
end;

function ImStyleExists(const Name: string): Boolean;
begin
  Result := ImCanonStyle(Name) <> '';
end;

{ --------------------------------------------------------------------------- }
{ shared drawing helpers                                                       }
{ --------------------------------------------------------------------------- }

function ScaledU(S: TImSurface): Single;
begin
  Result := S.W / 1200.0;
  if S.H < S.W * 0.4 then
      Result := Min(Result, S.H / 480.0);
end;

procedure Pill(S: TImSurface; X, Y: Single; const Txt: string; Size: Single;
  const Fill, TxtC: TImRGBA; Align: Integer; out PW, PH: Single);
var
  TW, R: Single;
begin
  if Txt = '' then
    begin
      PW := 0;
      PH := 0;
      Exit;
    end;
  TW := S.TextW(Txt, Size);
  PW := TW + Size * 1.5;
  PH := Size * 1.9;
  R := PH * 0.5;
  if Align = 1 then
      X := X - PW * 0.5
  else if Align = 2 then
      X := X - PW;
  S.RoundRect(X, Y, PW, PH, R, Fill, Fill, False, 0, 1, 0);
  S.Text(Txt, X + PW * 0.5, Y + (PH - Size * 0.98) * 0.5, Size, TxtC, 1, 1, False);
end;

procedure CircleFill(S: TImSurface; CX, CY, R: Single; const C: TImRGBA; Opacity: Single = 1);
begin
  S.Ellipse(CX, CY, R, R, C, C, False, Opacity);
end;

procedure SoftCircle(S: TImSurface; CX, CY, R: Single; const C: TImRGBA; Opacity: Single);
begin
  if (R <= 0) or (Opacity <= 0) then
      Exit;
  S.Ellipse(CX, CY, R, R, C, C, False, Opacity);
end;

{ Draws a title into a box and shrinks to fit.  Returns the size used. }
function Headline(S: TImSurface; const Txt: string; X, Y, MaxW, PrefSize, MinSize: Single;
  const C: TImRGBA; Align: Integer; Shadow: Boolean): Single;
var
  Sz: Single;
begin
  Result := 0;
  if Txt = '' then
      Exit;
  Sz := S.FitBlockSize(Txt, MaxW, PrefSize * 2.8, PrefSize, MinSize);
  S.DrawTextBlock(Txt, X, Y, MaxW, Sz, Sz * 1.22, C, Align, 1, Shadow, 0.45);
  Result := Sz;
end;

{ Wraps Body text into bullets: lines starting with '- ' or '• '. }
function DrawBullets(S: TImSurface; const Body: string; X, Y, MaxW: Single; Size, LineH: Single;
  const TxtC, DotC: TImRGBA; MaxItems: Integer; Shadow: Boolean = False): Single;
var
  Lines, Wrapped: TImStringArray;
  I, J, N: Integer;
  L, YY: Single;
  T: string;
begin
  YY := Y;
  N := 0;
  Lines := ImSplit(Body, #10);
  for I := 0 to High(Lines) do
    begin
      T := ImTrim(Lines[I]);
      if T = '' then
          Continue;
      if ImStartsWith(T, '- ') or ImStartsWith(T, '• ') then
          T := ImTrim(Copy(T, 3, Length(T)))
      else if ImStartsWith(T, '· ') then
          T := ImTrim(Copy(T, 3, Length(T)));
      Wrapped := S.WrapLines(T, Size, MaxW - Size * 1.4);
      CircleFill(S, X + Size * 0.35, YY + Size * 0.52, Size * 0.18, DotC, 1);
      for J := 0 to High(Wrapped) do
        begin
          S.Text(Wrapped[J], X + Size * 1.1, YY, Size, TxtC, 1, 0, Shadow);
          YY := YY + LineH;
        end;
      YY := YY + Size * 0.32;
      Inc(N);
      if (MaxItems > 0) and (N >= MaxItems) then
          Break;
    end;
  L := YY - Y;
  if L < 0 then
      L := 0;
  Result := L;
end;

{ Splits Body into raw non-empty lines. }
function BodyLines(const Body: string): TImStringArray;
var
  Raw: TImStringArray;
  I, N: Integer;
  T: string;
begin
  SetLength(Result, 0);
  Raw := ImSplit(Body, #10);
  for I := 0 to High(Raw) do
    begin
      T := ImTrim(Raw[I]);
      if T = '' then
          Continue;
      N := Length(Result);
      SetLength(Result, N + 1);
      Result[N] := T;
    end;
end;

function FooterLine(S: TImSurface; const F: TImCardFields; X, Y, W2: Single; Size: Single;
  const LineC, TxtC, AccC: TImRGBA; Align: Integer): Single;
var
  Left, Right: string;
begin
  Left := F.Author;
  Right := F.Footer;
  if (Right = '') and (F.Date <> '') then
      Right := F.Date;
  Result := Y;
  S.Line(X, Y, X + W2, Y, LineC, Max(1, Size * 0.08), 1);
  if (Left <> '') or (Right <> '') then
    begin
      if Align = 1 then
        begin
          if Left <> '' then
              S.Text(Left, X, Y + Size * 0.7, Size, TxtC, 1, 0);
          if Right <> '' then
              S.Text(Right, X + W2, Y + Size * 0.7, Size, AccC, 1, 2);
        end
      else
        begin
          if Left <> '' then
              S.Text(Left, X, Y + Size * 0.7, Size, TxtC, 1, 0);
          if Right <> '' then
              S.Text(Right, X + W2, Y + Size * 0.7, Size, AccC, 1, 2);
        end;
    end;
end;

function TagOr(const F: TImCardFields; const Def: string): string;
begin
  if F.Tag <> '' then
      Result := F.Tag
  else
      Result := Def;
end;

function HasList(const Body: string): Boolean;
begin
  Result := ImStartsWith(ImTrim(Body), '- ') or ImStartsWith(ImTrim(Body), '• ')
    or (Pos(#10 + '- ', Body) > 0) or (Pos(#10 + '• ', Body) > 0);
end;

{ --------------------------------------------------------------------------- }
{ 1. hero - bold gradient hero card                                            }
{ --------------------------------------------------------------------------- }
function CardBgOn(const P: TImPalette): Boolean; inline;
begin
  Result := P.Bg1.A > 0;
end;

procedure StyleHero(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, SZ, PY: Single;
  TxtC: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.065;
  if CardBgOn(P) then
    begin
      S.RoundRect(0, 0, W, H, 0, P.Accent1, P.Accent2, True, 135, 1, 0);
      S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg1, False, 0, 0.25, 0);
    end;
  SoftCircle(S, W * 0.86, H * 0.18, W * 0.24, ImRGBA(255, 255, 255, 255), 0.10);
  SoftCircle(S, W * 0.08, H * 0.95, W * 0.22, ImRGBA(0, 0, 0, 255), 0.16);
  S.Rings(W * 0.86, H * 0.22, W * 0.10, W * 0.05, 4, ImRGBA(255, 255, 255, 255), 2, 0.18);
  S.Stripes(0, H * 0.78, W, H * 0.22, 34, 10, -30, ImRGBA(255, 255, 255, 255), 0.06);
  TxtC := ImRGBA(255, 255, 255, 255);
  PY := M;
  if F.Tag <> '' then
    begin
      Pill(S, M, PY, F.Tag, 22 * U, ImRGBA(255, 255, 255, 235), P.Bg1, 0, PY, PY);
      PY := PY + 52 * U;
    end
    else
        PY := M + 10 * U;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.42, 92 * U, 40 * U);
  S.DrawTextBlock(F.Title, M, PY + 20 * U, W - M * 2, SZ, SZ * 1.18, TxtC, 0, 1, True, 0.35);
  PY := PY + 20 * U + (Length(S.WrapLines(F.Title, SZ, W - M * 2))) * SZ * 1.18 + 10 * U;
  if F.Subtitle <> '' then
    begin
      S.DrawTextBlock(F.Subtitle, M, PY, W - M * 2, 30 * U, 42 * U, ImRGBA(255, 255, 255, 230), 0, 1);
      PY := PY + 60 * U;
    end;
  if F.Number <> '' then
      S.Text(F.Number, W - M, M - 4 * U, 64 * U, ImRGBA(255, 255, 255, 235), 1, 2, True, 0.35);
  if (F.Author <> '') or (F.Footer <> '') then
    begin
      S.Line(M, H - M - 40 * U, W - M, H - M - 40 * U, ImRGBA(255, 255, 255, 90), 1.5, 1);
      if F.Author <> '' then
          S.Text(F.Author, M, H - M - 24 * U, 24 * U, ImRGBA(255, 255, 255, 235), 1, 0);
      if F.Footer <> '' then
          S.Text(F.Footer, W - M, H - M - 24 * U, 24 * U, ImRGBA(255, 255, 255, 235), 1, 2);
    end;
end;

{ --------------------------------------------------------------------------- }
{ 2. blog - classic OG cover: text column + picture card                       }
{ --------------------------------------------------------------------------- }
procedure StyleBlog(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, ColW, ImgX, ImgY, ImgW, ImgH, Y, SZ: Single;
  TxtC: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  S.Grid(0, 0, W, H, 48 * U, ImRGBA(255, 255, 255, 255), 1, 0.035);
  S.RoundRect(0, 0, W, 8 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
  if F.Image <> '' then
    begin
      ImgW := W * 0.44;
      ImgH := ImgW * 0.74;
      ImgX := W - M - ImgW;
      ImgY := (H - ImgH) * 0.5;
      ColW := ImgX - M - 44 * U;
      S.RoundRect(ImgX, ImgY + 14 * U, ImgW, ImgH, 28 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.35, 0);
      if not S.DrawImage(F.Image, ImgX, ImgY, ImgW, ImgH, 'cover', 28 * U, False, 1, ibmNormal, 0,
        ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
          S.RoundRect(ImgX, ImgY, ImgW, ImgH, 28 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
      S.StrokeRoundRect(ImgX, ImgY, ImgW, ImgH, 28 * U, ImRGBA(255, 255, 255, 60), 2, 1, 0);
    end
  else
    begin
      ColW := W - M * 2;
      SoftCircle(S, W * 0.86, H * 0.26, W * 0.16, P.Accent1, 0.28);
      SoftCircle(S, W * 0.78, H * 0.78, W * 0.12, P.Accent2, 0.30);
      S.Rings(W * 0.86, H * 0.28, W * 0.09, W * 0.045, 4, ImRGBA(255, 255, 255, 255), 2, 0.14);
    end;
  TxtC := P.TextC;
  Y := M + 14 * U;
  if F.Tag <> '' then
    begin
      Pill(S, M, Y, ImUtf8Upper(F.Tag), 20 * U, ImRGBA(P.Accent1.R, P.Accent1.G, P.Accent1.B, 36), P.Accent1, 0, ImgW, ImgH);
      Y := Y + 20 * U * 1.9 + 20 * U;
    end;
  SZ := S.FitBlockSize(F.Title, ColW, H * 0.38, 78 * U, 34 * U);
  S.DrawTextBlock(F.Title, M, Y, ColW, SZ, SZ * 1.18, TxtC, 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, ColW)) * SZ * 1.18 + 10 * U;
  if F.Subtitle <> '' then
    begin
      S.DrawTextBlock(F.Subtitle, M, Y, ColW, 25 * U, 36 * U, P.SubC, 0, 1);
    end;
  S.Line(M, H - M - 34 * U, W - M, H - M - 34 * U, P.StrokeC, 1.5, 0.9);
  if F.Author <> '' then
    begin
      CircleFill(S, M + 14 * U, H - M - 12 * U, 14 * U, P.Accent1, 1);
      S.Text(F.Author, M + 38 * U, H - M - 24 * U, 21 * U, P.SubC, 1, 0);
    end;
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 24 * U, 21 * U, P.Accent1, 1, 2)
  else if F.Date <> '' then
      S.Text(F.Date, W - M, H - M - 24 * U, 21 * U, P.MutedC, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 3. minimal - clean light editorial card                                      }
{ --------------------------------------------------------------------------- }
procedure StyleMinimal(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PW, PH: Single;
  Bg, Txt, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.085;
  if P.Dark then
    begin
      Bg := ImRGBA(250, 249, 246, 255);
      Txt := ImRGBA(17, 24, 39, 255);
      Sub := ImRGBA(75, 85, 99, 255);
    end
  else
    begin
      Bg := ImMix(P.Bg1, ImRGBA(255, 255, 255, 255), 0.5);
      Txt := ImRGBA(17, 24, 39, 255);
      Sub := ImRGBA(75, 85, 99, 255);
    end;
  S.Clear(Bg);
  S.RoundRect(M, M, 76 * U, 8 * U, 4 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
  if F.Tag <> '' then
      S.Text(ImUtf8Upper(F.Tag), W - M, M - 8 * U, 20 * U, P.Accent1, 1, 2);
  Y := H * 0.24;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.36, 86 * U, 36 * U);
  S.DrawTextBlock(F.Title, M, Y, W - M * 2, SZ, SZ * 1.16, Txt, 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.16 + 14 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M, Y, W - M * 2, 26 * U, 38 * U, Sub, 0, 1);
  S.Line(M, H - M - 18 * U, W - M, H - M - 18 * U, ImRGBA(17, 24, 39, 30), 1.5, 1);
  if F.Author <> '' then
      S.Text(F.Author, M, H - M - 4 * U, 21 * U, Sub, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 4 * U, 21 * U, P.Accent1, 1, 2)
  else if F.Date <> '' then
      S.Text(F.Date, W - M, H - M - 4 * U, 21 * U, Sub, 1, 2);
  if F.Number <> '' then
    begin
      SoftCircle(S, W - M * 0.4, H * 0.2, 90 * U, P.Accent1, 0.12);
      Pill(S, W - M, M + 36 * U, F.Number, 22 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 2, PW, PH);
    end;
end;

{ --------------------------------------------------------------------------- }
{ 4. quote - quotation card                                                    }
{ --------------------------------------------------------------------------- }
procedure StyleQuote(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Q, SZ: Single;
  Qt: string;
  BodyC: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.09;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 120, 1, 0);
  SoftCircle(S, W * 0.9, H * 0.12, W * 0.2, P.Accent1, 0.16);
  SoftCircle(S, W * 0.05, H * 0.92, W * 0.18, P.Accent2, 0.18);
  S.RoundRect(M - 18 * U, M, 6 * U, H - M * 2, 3 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
  S.Text('“', M, H * 0.06, 150 * U, P.Accent1, 0.9, 0, False);
  Qt := F.Quote;
  if Qt = '' then
      Qt := F.Title;
  SZ := S.FitBlockSize(Qt, W - M * 2 - 30 * U, H * 0.46, 56 * U, 28 * U);
  S.DrawTextBlock(Qt, M + 26 * U, H * 0.27, W - M * 2 - 30 * U, SZ, SZ * 1.38, P.TextC, 0, 1);
  if F.Author <> '' then
    begin
      S.Line(M + 26 * U, H - M - 84 * U, M + 86 * U, H - M - 84 * U, P.Accent1, 3 * U, 1);
      S.Text(F.Author, M + 26 * U, H - M - 68 * U, 26 * U, P.Accent1, 1, 0, False);
    end;
  if F.Subtitle <> '' then
      S.Text(F.Subtitle, M + 26 * U, H - M - 34 * U, 21 * U, P.MutedC, 1, 0);
  if F.Tag <> '' then
      S.Text(F.Tag, W - M, M + 2 * U, 20 * U, P.MutedC, 1, 2);
  BodyC := P.MutedC;
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 14 * U, 20 * U, BodyC, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 5. stat - big number card                                                    }
{ --------------------------------------------------------------------------- }
procedure StyleStat(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, PanelW, Num, SZ, Y: Single;
  NumS: string;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  PanelW := W * 0.42;
  S.RoundRect(M, M, PanelW, H - M * 2, 28 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
  S.Stripes(M, M, PanelW, H - M * 2, 26 * U, 8 * U, -32, ImRGBA(255, 255, 255, 255), 0.08);
  if F.Tag <> '' then
      Pill(S, M + 26 * U, M + 24 * U, F.Tag, 18 * U, ImRGBA(255, 255, 255, 235), P.Bg1, 0, Num, Y);
  NumS := F.Number;
  if NumS = '' then
      NumS := F.Subtitle;
  Num := S.FitLineSize(NumS, PanelW - 52 * U, 120 * U, 40 * U);
  S.Text(NumS, M + PanelW * 0.5, M + (H - M * 2 - Num * 0.95) * 0.5, Num, ImRGBA(255, 255, 255, 255), 1, 1, True, 0.3);
  Y := M + 26 * U;
  SZ := S.FitBlockSize(F.Title, W - PanelW - M * 2 - 56 * U, H * 0.42, 64 * U, 32 * U);
  S.DrawTextBlock(F.Title, M + PanelW + 42 * U, Y, W - PanelW - M * 2 - 56 * U, SZ, SZ * 1.2, P.TextC, 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - PanelW - M * 2 - 56 * U)) * SZ * 1.2 + 12 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M + PanelW + 42 * U, Y, W - PanelW - M * 2 - 56 * U, 24 * U, 35 * U, P.SubC, 0, 1);
  if (F.Author <> '') or (F.Footer <> '') then
      FooterLine(S, F, M + PanelW + 42 * U, H - M - 46 * U, W - (M + PanelW + 42 * U) - M, 20 * U,
        P.StrokeC, P.SubC, P.Accent1, 0);
end;

{ --------------------------------------------------------------------------- }
{ 6. magazine - editorial card                                                 }
{ --------------------------------------------------------------------------- }
procedure StyleMagazine(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, TopH, M, SZ, Y, Num: Single;
  PaperC, Ink, Sub: TImRGBA;
  Txt: string;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  TopH := H * 0.56;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, TopH, 0, P.Accent1, P.Accent2, True, 110, 1, 0);
  SoftCircle(S, W * 0.15, TopH * 0.4, TopH * 0.5, ImRGBA(255, 255, 255, 255), 0.12);
  SoftCircle(S, W * 0.9, TopH * 0.2, TopH * 0.45, ImRGBA(0, 0, 0, 255), 0.14);
  if F.Image <> '' then
      S.DrawImage(F.Image, 0, 0, W, TopH, 'cover', 0, False, 0.92, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5);
  S.RoundRect(0, 0, W, TopH, 0, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.22, 0);
  if P.Dark then
    begin
      PaperC := ImRGBA(250, 246, 236, 255);
      Ink := ImRGBA(20, 20, 20, 255);
      Sub := ImRGBA(90, 90, 90, 255);
    end
  else
    begin
      PaperC := ImRGBA(255, 255, 255, 255);
      Ink := P.Bg1;
      Sub := P.SubC;
    end;
  S.FillRect(0, TopH, W, H - TopH, PaperC, 1);
  if F.Tag <> '' then
    begin
      S.RoundRect(M, M, S.TextW(F.Tag, 24 * U) + 36 * U, 46 * U, 6 * U, ImRGBA(255, 255, 255, 240), ImRGBA(255, 255, 255, 240), False, 0, 1, 0);
      S.Text(F.Tag, M + 18 * U, M + 8 * U, 24 * U, P.Accent1, 1, 0);
    end;
  if F.Number <> '' then
    begin
      Txt := 'ISSUE ' + F.Number;
      S.Text(Txt, W - M, M + 8 * U, 22 * U, ImRGBA(255, 255, 255, 240), 1, 2);
    end;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.32, 76 * U, 34 * U);
  S.DrawTextBlock(F.Title, M, TopH + 30 * U, W - M * 2, SZ, SZ * 1.15, Ink, 0, 1);
  Y := TopH + 30 * U + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.15 + 8 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M, Y, W - M * 2, 24 * U, 34 * U, Sub, 0, 1);
  S.Line(M, H - M - 30 * U, W - M, H - M - 30 * U, ImRGBA(0, 0, 0, 40), 1.5, 1);
  if F.Author <> '' then
      S.Text('BY ' + ImUtf8Upper(F.Author), M, H - M - 16 * U, 21 * U, Ink, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 16 * U, 21 * U, P.Accent1, 1, 2)
  else if F.Date <> '' then
      S.Text(F.Date, W - M, H - M - 16 * U, 21 * U, Sub, 1, 2);
  Num := 0;
end;

{ --------------------------------------------------------------------------- }
{ 7. product - product / feature card                                          }
{ --------------------------------------------------------------------------- }
procedure StyleProduct(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, ImgW, ImgH, ImgX, ImgY, X, Y, CW, SZ, PriceW: Single;
  LightBg: Boolean;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  if CardBgOn(P) then
      S.RoundRect(0, 0, W, H, 0, P.Accent1, P.Accent2, True, 135, 1, 0);
  SoftCircle(S, W * 0.9, H * 0.9, W * 0.3, ImRGBA(255, 255, 255, 255), 0.10);
  S.RoundRect(M, M, W - M * 2, H - M * 2, 34 * U, ImRGBA(255, 255, 255, 250), ImRGBA(255, 255, 255, 250), False, 0, 1, 0);
  LightBg := True;
  ImgW := (W - M * 2) * 0.42;
  ImgH := H - M * 2 - 56 * U;
  ImgX := M + 28 * U;
  ImgY := M + 28 * U;
  S.RoundRect(ImgX, ImgY, ImgW, ImgH, 24 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
  if F.Image <> '' then
      S.DrawImage(F.Image, ImgX, ImgY, ImgW, ImgH, 'cover', 24 * U, False, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5)
  else
      S.Rings(ImgX + ImgW * 0.5, ImgY + ImgH * 0.5, ImgW * 0.22, ImgW * 0.1, 4, ImRGBA(255, 255, 255, 255), 3, 0.5);
  X := ImgX + ImgW + 40 * U;
  CW := W - M - 34 * U - X;
  Y := ImgY + 2 * U;
  if F.Tag <> '' then
    begin
      Pill(S, X, Y, F.Tag, 19 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 0, SZ, PriceW);
      Y := Y + 19 * U * 1.9 + 16 * U;
    end;
  SZ := S.FitBlockSize(F.Title, CW, H * 0.3, 58 * U, 28 * U);
  S.DrawTextBlock(F.Title, X, Y, CW, SZ, SZ * 1.18, ImRGBA(15, 23, 42, 255), 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, CW)) * SZ * 1.18 + 8 * U;
  if F.Subtitle <> '' then
    begin
      S.DrawTextBlock(F.Subtitle, X, Y, CW, 23 * U, 32 * U, ImRGBA(71, 85, 105, 255), 0, 1);
      Y := Y + Length(S.WrapLines(F.Subtitle, 23 * U, CW)) * 32 * U + 12 * U;
    end;
  if F.Body <> '' then
    begin
      if HasList(F.Body) then
          DrawBullets(S, F.Body, X, Y, CW, 21 * U, 30 * U, ImRGBA(51, 65, 85, 255), P.Accent1, 4)
      else
        begin
          S.DrawTextBlock(F.Body, X, Y, CW, 21 * U, 31 * U, ImRGBA(51, 65, 85, 255), 0, 1);
          Y := Y + Length(S.WrapLines(F.Body, 21 * U, CW)) * 31 * U;
        end;
    end;
  S.Line(X, H - M - 66 * U, W - M - 34 * U, H - M - 66 * U, ImRGBA(15, 23, 42, 25), 1.5, 1);
  if F.Number <> '' then
      S.Text(F.Number, X, H - M - 52 * U, 44 * U, P.Accent1, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M - 34 * U, H - M - 34 * U, 20 * U, ImRGBA(100, 116, 139, 255), 1, 2);
  if F.Author <> '' then
      S.Text(F.Author, W - M - 34 * U, H - M - 62 * U, 20 * U, ImRGBA(51, 65, 85, 255), 1, 2);
  if LightBg then;
end;

{ --------------------------------------------------------------------------- }
{ 8. event - poster / event card                                              }
{ --------------------------------------------------------------------------- }
procedure StyleEvent(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, SZ, Y, PW, PH, BoxW, BoxH, BoxX, BoxY: Single;
  DateStr, TimeStr: string;
  Al: TImStringArray;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  if H > W * 1.15 then
      U := W / 900.0;
  M := W * 0.07;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 110, 1, 0);
  SoftCircle(S, W * 0.82, H * 0.2, W * 0.3, P.Accent1, 0.22);
  SoftCircle(S, W * 0.12, H * 0.86, W * 0.26, P.Accent2, 0.24);
  S.Dots(0, 0, W, H, 34 * U, 2.2 * U, ImRGBA(255, 255, 255, 255), 0.10);
  if F.Tag <> '' then
      Pill(S, M, M, ImUtf8Upper(F.Tag), 20 * U, ImRGBA(P.Accent1.R, P.Accent1.G, P.Accent1.B, 50), P.Accent1, 0, PW, PH);
  Y := H * 0.26;
  if F.Image <> '' then
    begin
      BoxW := W - M * 2;
      BoxH := H * 0.22;
      BoxX := M;
      BoxY := H * 0.11;
      S.RoundRect(BoxX, BoxY, BoxW, BoxH, 24 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
      S.DrawImage(F.Image, BoxX, BoxY, BoxW, BoxH, 'cover', 24 * U, False, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5);
      Y := BoxY + BoxH + 34 * U;
    end;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.32, 96 * U, 42 * U);
  S.DrawTextBlock(F.Title, M, Y, W - M * 2, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.4);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.14 + 10 * U;
  if F.Subtitle <> '' then
    begin
      S.DrawTextBlock(F.Subtitle, M, Y, W - M * 2, 28 * U, 38 * U, P.SubC, 0, 1);
      Y := Y + Length(S.WrapLines(F.Subtitle, 28 * U, W - M * 2)) * 38 * U;
    end;
  S.Line(M, H - M - 92 * U, W - M, H - M - 92 * U, ImRGBA(255, 255, 255, 70), 1.5, 1);
  Al := ImSplit(F.Date, '|');
  DateStr := '';
  TimeStr := '';
  if Length(Al) > 0 then
      DateStr := ImTrim(Al[0]);
  if Length(Al) > 1 then
      TimeStr := ImTrim(Al[1]);
  if DateStr <> '' then
    begin
      S.Text(ImUtf8Upper(DateStr), M, H - M - 66 * U, 34 * U, P.Accent1, 1, 0, False);
      S.Text(F.Author, M, H - M - 16 * U, 24 * U, P.TextC, 1, 0);
    end
  else
    begin
      if F.Author <> '' then
          S.Text(F.Author, M, H - M - 46 * U, 28 * U, P.TextC, 1, 0);
    end;
  if TimeStr <> '' then
      S.Text(TimeStr, W - M, H - M - 46 * U, 24 * U, P.SubC, 1, 2)
  else if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 46 * U, 24 * U, P.Accent2, 1, 2);
  if F.Number <> '' then
      S.Text(F.Number, W - M, H - M - 146 * U, 40 * U, P.MutedC, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 9. social - square tip card                                                  }
{ --------------------------------------------------------------------------- }
procedure StyleSocial(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, SZ, Y, BH: Single;
  TextS: string;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.08;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
  if CardBgOn(P) then
      S.RoundRect(0, 0, W, H, 0, P.Accent1, P.Accent2, True, 140, 0.22, 0);
  SoftCircle(S, W * 0.85, H * 0.15, W * 0.2, ImRGBA(255, 255, 255, 255), 0.16);
  S.RoundRect(M, H * 0.2, W - M * 2, H * 0.6, 40 * U, ImRGBA(255, 255, 255, 246), ImRGBA(255, 255, 255, 246), False, 0, 1, 0);
  if F.Tag <> '' then
      Pill(S, M + 34 * U, H * 0.2 + 32 * U, F.Tag, 19 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 0, SZ, BH);
  TextS := F.Title;
  if TextS = '' then
      TextS := F.Quote;
  Y := H * 0.2 + 84 * U;
  SZ := S.FitBlockSize(TextS, W - M * 2 - 68 * U, H * 0.42, 56 * U, 26 * U);
  S.DrawTextBlock(TextS, M + 34 * U, Y, W - M * 2 - 68 * U, SZ, SZ * 1.3, ImRGBA(15, 23, 42, 255), 0, 1);
  Y := Y + Length(S.WrapLines(TextS, SZ, W - M * 2 - 68 * U)) * SZ * 1.3 + 8 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M + 34 * U, Y, W - M * 2 - 68 * U, 22 * U, 32 * U, ImRGBA(71, 85, 105, 255), 0, 1);
  if F.Author <> '' then
    begin
      CircleFill(S, M + 18 * U, H * 0.88, 18 * U, ImRGBA(255, 255, 255, 255), 1);
      S.Text(F.Author, M + 48 * U, H * 0.88 - 13 * U, 23 * U, ImRGBA(255, 255, 255, 255), 1, 0);
    end;
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H * 0.88 - 12 * U, 22 * U, ImRGBA(255, 255, 255, 235), 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 10. profile - personal card                                                 }
{ --------------------------------------------------------------------------- }
procedure StyleProfile(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, CX, CY, R, M, Y, SZ: Single;
  Lines: TImStringArray;
  I: Integer;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  S.Stripes(0, 0, W, H * 0.42, 30 * U, 12 * U, -28, P.Accent1, 0.05);
  SoftCircle(S, W * 0.5, H * 0.34, W * 0.22, P.Accent1, 0.20);
  R := Min(W, H) * 0.145;
  CX := W * 0.5;
  CY := H * 0.30;
  CircleFill(S, CX, CY, R + 8 * U, ImRGBA(255, 255, 255, 255), 1);
  CircleFill(S, CX, CY, R, P.Accent1, 1);
  if (F.Avatar <> '') or (F.Image <> '') then
    begin
      if F.Avatar <> '' then
          S.DrawImage(F.Avatar, CX - R + 4 * U, CY - R + 4 * U, (R - 4 * U) * 2, (R - 4 * U) * 2, 'cover', 0, True, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5)
      else
          S.DrawImage(F.Image, CX - R + 4 * U, CY - R + 4 * U, (R - 4 * U) * 2, (R - 4 * U) * 2, 'cover', 0, True, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5);
    end
  else
    begin
      S.Text(ImUtf8Upper(ImUtf8Copy(F.Author, 1, 1)), CX, CY - R * 0.45, R * 0.95, ImRGBA(255, 255, 255, 255), 1, 1);
    end;
  Y := CY + R + 26 * U;
  SZ := S.FitLineSize(F.Title, W - M * 2, 46 * U, 26 * U);
  S.Text(F.Title, CX, Y, SZ, P.TextC, 1, 1);
  Y := Y + SZ + 6 * U;
  if F.Subtitle <> '' then
    begin
      S.Text(F.Subtitle, CX, Y, 22 * U, P.Accent1, 1, 1);
      Y := Y + 22 * U + 10 * U;
    end;
  Lines := BodyLines(F.Body);
  if Length(Lines) > 0 then
    begin
      S.Line(CX - W * 0.25, Y, CX + W * 0.25, Y, P.StrokeC, 1.5, 1);
      Y := Y + 14 * U;
      for I := 0 to Min(High(Lines), 3) do
        begin
          S.Text(Lines[I], CX, Y, 21 * U, P.SubC, 1, 1);
          Y := Y + 28 * U;
        end;
    end;
  if F.Footer <> '' then
      S.Text(F.Footer, CX, H - M - 24 * U, 21 * U, P.SubC, 1, 1)
  else if F.Tag <> '' then
      S.Text(F.Tag, CX, H - M - 24 * U, 21 * U, P.MutedC, 1, 1);
  if F.Number <> '' then
      S.Text(F.Number, W - M, M, 22 * U, P.MutedC, 1, 2);
  if I > 0 then;
end;

{ --------------------------------------------------------------------------- }
{ 11. terminal - console window                                                }
{ --------------------------------------------------------------------------- }
procedure StyleTerminal(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, BarH, Y, LX, SZ: Single;
  i: Integer;
  Lines: TImStringArray;
  T: string;
  Green, Cyan: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  if CardBgOn(P) then
    begin
      S.Clear(ImRGBA(5, 8, 16, 255));
      S.RoundRect(0, 0, W, H, 0, ImRGBA(8, 12, 24, 255), ImRGBA(20, 12, 40, 255), True, 135, 1, 0);
    end
  else
      S.Clear(ImRGBA(0, 0, 0, 0));
  SoftCircle(S, W * 0.86, H * 0.1, W * 0.2, P.Accent1, 0.14);
  S.RoundRect(M, M, W - M * 2, H - M * 2, 22 * U, ImRGBA(13, 17, 28, 250), ImRGBA(13, 17, 28, 250), False, 0, 1, 0);
  S.StrokeRoundRect(M, M, W - M * 2, H - M * 2, 22 * U, ImRGBA(255, 255, 255, 40), 2, 1);
  BarH := 46 * U;
  S.RoundRect(M, M, W - M * 2, BarH, 22 * U, ImRGBA(30, 36, 52, 255), ImRGBA(30, 36, 52, 255), False, 0, 1, 0);
  S.FillRect(M, M + BarH - 22 * U, W - M * 2, 22 * U, ImRGBA(30, 36, 52, 255), 1);
  CircleFill(S, M + 30 * U, M + BarH * 0.5, 8 * U, ImRGBA(248, 113, 113, 255));
  CircleFill(S, M + 56 * U, M + BarH * 0.5, 8 * U, ImRGBA(250, 204, 21, 255));
  CircleFill(S, M + 82 * U, M + BarH * 0.5, 8 * U, ImRGBA(74, 222, 128, 255));
  if F.Tag <> '' then
      S.Text(F.Tag, W * 0.5, M + BarH * 0.5 - 9 * U, 19 * U, ImRGBA(148, 163, 184, 255), 1, 1);
  Y := M + BarH + 26 * U;
  LX := M + 32 * U;
  Green := ImRGBA(74, 222, 128, 255);
  Cyan := ImRGBA(56, 189, 248, 255);
  if F.Title <> '' then
    begin
      S.Text('$ ' + F.Title, LX, Y, 25 * U, Green, 1, 0);
      Y := Y + 42 * U;
    end;
  Lines := BodyLines(F.Body);
  for i := 0 to High(Lines) do
    begin
      T := Lines[i];
      if Y > H - M - 30 * U then
          Break;
      if ImStartsWith(T, '#') then
          S.Text(T, LX, Y, 23 * U, ImRGBA(100, 116, 139, 255), 1, 0)
      else if ImStartsWith(T, '> ') then
        begin
          S.Text('>', LX, Y, 23 * U, Cyan, 1, 0);
          S.Text(Copy(T, 3, Length(T)), LX + 26 * U, Y, 23 * U, ImRGBA(226, 232, 240, 255), 1, 0);
        end
      else
        begin
          S.Text(T, LX, Y, 23 * U, ImRGBA(226, 232, 240, 255), 1, 0);
        end;
      Y := Y + 38 * U;
    end;
  if F.Subtitle <> '' then
      S.Text(F.Subtitle, LX, H - M - 40 * U, 20 * U, P.MutedC, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M - 30 * U, H - M - 40 * U, 20 * U, P.Accent1, 1, 2)
  else if F.Author <> '' then
      S.Text(F.Author, W - M - 30 * U, H - M - 40 * U, 20 * U, P.MutedC, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 12. code - code snippet card                                                 }
{ --------------------------------------------------------------------------- }
procedure StyleCode(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, LX, GutterX: Single;
  i, N: Integer;
  Lines: TImStringArray;
  T: string;
  BarH: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.05;
  if CardBgOn(P) then
    begin
      S.Clear(ImRGBA(10, 14, 24, 255));
      S.RoundRect(0, 0, W, H, 0, ImRGBA(15, 23, 42, 255), ImRGBA(30, 27, 75, 255), True, 135, 1, 0);
    end
  else
      S.Clear(ImRGBA(0, 0, 0, 0));
  S.RoundRect(M, M, W - M * 2, H - M * 2, 22 * U, ImRGBA(12, 17, 30, 250), ImRGBA(12, 17, 30, 250), False, 0, 1, 0);
  S.StrokeRoundRect(M, M, W - M * 2, H - M * 2, 22 * U, ImRGBA(148, 163, 184, 70), 2, 1);
  BarH := 54 * U;
  S.FillRect(M + 2, M + 2, W - M * 2 - 4, BarH, ImRGBA(22, 30, 48, 255), 1);
  if F.Tag <> '' then
      S.Text(F.Tag, M + 28 * U, M + 15 * U, 22 * U, ImRGBA(125, 211, 252, 255), 1, 0);
  if F.Title <> '' then
      S.Text(F.Title, W - M - 28 * U, M + 15 * U, 22 * U, ImRGBA(148, 163, 184, 255), 1, 2);
  S.Line(M, M + BarH, W - M, M + BarH, ImRGBA(148, 163, 184, 50), 1.5, 1);
  Y := M + BarH + 20 * U;
  GutterX := M + 30 * U;
  LX := M + 86 * U;
  Lines := ImSplit(F.Body, #10);
  N := 0;
  for i := 0 to High(Lines) do
    begin
      if Y > H - M - 22 * U then
          Break;
      T := Lines[i];
      Inc(N);
      S.Text(IntToStr(N), GutterX, Y, 21 * U, ImRGBA(71, 85, 105, 255), 1, 2);
      if ImStartsWith(ImTrim(T), '#') or ImStartsWith(ImTrim(T), '//') then
          S.Text(T, LX, Y, 22 * U, ImRGBA(100, 116, 139, 255), 1, 0)
      else if ImStartsWith(ImTrim(T), '>') or ImStartsWith(ImTrim(T), '$') then
          S.Text(T, LX, Y, 22 * U, ImRGBA(74, 222, 128, 255), 1, 0)
      else
          S.Text(T, LX, Y, 22 * U, ImRGBA(226, 232, 240, 255), 1, 0);
      Y := Y + 34 * U;
    end;
  if F.Subtitle <> '' then
      S.Text(F.Subtitle, W - M - 28 * U, H - M - 36 * U, 19 * U, ImRGBA(148, 163, 184, 255), 1, 2)
  else if F.Footer <> '' then
      S.Text(F.Footer, W - M - 28 * U, H - M - 36 * U, 19 * U, ImRGBA(148, 163, 184, 255), 1, 2);
  if F.Number <> '' then
      S.Text(F.Number, M + 28 * U, H - M - 36 * U, 19 * U, ImRGBA(148, 163, 184, 255), 1, 0);
end;

{ --------------------------------------------------------------------------- }
{ 13. newsletter - email header card                                           }
{ --------------------------------------------------------------------------- }
procedure StyleNewsletter(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PH, PW: Single;
  Paper, Ink, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.07;
  Paper := ImRGBA(252, 250, 244, 255);
  Ink := ImRGBA(23, 23, 23, 255);
  Sub := ImRGBA(82, 82, 82, 255);
  if CardBgOn(P) then
      S.Clear(Paper)
  else
      S.Clear(ImRGBA(0, 0, 0, 0));
  S.FillRect(0, 0, W, 14 * U, P.Accent1, 1);
  S.FillRect(0, 14 * U, W * 0.55, 6 * U, P.Accent2, 1);
  if F.Tag <> '' then
      S.Text(ImUtf8Upper(F.Tag), M, M, 20 * U, P.Accent1, 1, 0)
  else
      S.Text('NEWSLETTER', M, M, 20 * U, P.Accent1, 1, 0);
  if F.Date <> '' then
      S.Text(F.Date, W - M, M, 20 * U, Sub, 1, 2);
  S.Line(M, M + 44 * U, W - M, M + 44 * U, ImRGBA(23, 23, 23, 60), 1.5, 1);
  Y := H * 0.22;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.34, 82 * U, 34 * U);
  S.DrawTextBlock(F.Title, M, Y, W - M * 2, SZ, SZ * 1.18, Ink, 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.18 + 12 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M, Y, W - M * 2, 26 * U, 38 * U, Sub, 0, 1);
  S.Line(M, H - M - 54 * U, W - M, H - M - 54 * U, ImRGBA(23, 23, 23, 40), 1.5, 1);
  if F.Author <> '' then
      S.Text(F.Author, M, H - M - 38 * U, 22 * U, Ink, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 38 * U, 22 * U, P.Accent1, 1, 2);
  if F.Number <> '' then
    begin
      Pill(S, W - M, M + 60 * U, F.Number, 20 * U, P.Accent2, ImRGBA(255, 255, 255, 255), 2, PW, PH);
    end;
end;

{ --------------------------------------------------------------------------- }
{ 14. changelog - release notes card                                           }
{ --------------------------------------------------------------------------- }
procedure StyleChangelog(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PW, PH, LX: Single;
  Lines: TImStringArray;
  I: Integer;
  T: string;
  Txt, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.065;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  S.Grid(0, 0, W, H, 44 * U, ImRGBA(255, 255, 255, 255), 1, 0.03);
  if P.Dark then
    begin
      Txt := P.TextC;
      Sub := P.SubC;
    end
  else
    begin
      Txt := ImRGBA(15, 23, 42, 255);
      Sub := ImRGBA(71, 85, 105, 255);
    end;
  Y := M;
  if F.Tag <> '' then
    begin
      Pill(S, M, Y, F.Tag, 26 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 0, PW, PH);
      Y := Y + PH + 18 * U;
    end;
  SZ := S.FitLineSize(F.Title, W - M * 2, 58 * U, 30 * U);
  S.Text(F.Title, M, Y, SZ, Txt, 1, 0);
  Y := Y + SZ * 1.25 + 12 * U;
  if F.Subtitle <> '' then
    begin
      S.Text(F.Subtitle, M, Y, 25 * U, Sub, 1, 0);
      Y := Y + 25 * U * 1.7;
    end;
  S.Line(M, Y, W - M, Y, P.StrokeC, 1.5, 1);
  Y := Y + 22 * U;
  Lines := BodyLines(F.Body);
  LX := M + 26 * U;
  for I := 0 to High(Lines) do
    begin
      T := Lines[I];
      if ImStartsWith(T, '- ') then
          T := ImTrim(Copy(T, 3, Length(T)));
      if Y > H - M - 32 * U then
          Break;
      CircleFill(S, M + 8 * U, Y + 12 * U, 6 * U, P.Accent1, 1);
      S.Text(T, LX, Y, 24 * U, Txt, 1, 0);
      Y := Y + 40 * U;
    end;
  if F.Author <> '' then
      S.Text(F.Author, M, H - M - 22 * U, 20 * U, Sub, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 22 * U, 20 * U, P.Accent1, 1, 2)
  else if F.Number <> '' then
      S.Text(F.Number, W - M, H - M - 22 * U, 20 * U, Sub, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 15. checklist - checkbox list card                                           }
{ --------------------------------------------------------------------------- }
procedure StyleChecklist(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, BoxS, LX: Single;
  Lines: TImStringArray;
  I: Integer;
  T: string;
  Txt, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.065;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  S.RoundRect(0, 0, 22 * U, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
  if P.Dark then
    begin
      Txt := P.TextC;
      Sub := P.SubC;
    end
  else
    begin
      Txt := ImRGBA(15, 23, 42, 255);
      Sub := ImRGBA(71, 85, 105, 255);
    end;
  Y := M;
  SZ := S.FitLineSize(F.Title, W - M * 2 - 40 * U, 54 * U, 30 * U);
  S.Text(F.Title, M + 34 * U, Y, SZ, Txt, 1, 0);
  Y := Y + SZ * 1.3 + 6 * U;
  if F.Subtitle <> '' then
    begin
      S.Text(F.Subtitle, M + 34 * U, Y, 23 * U, Sub, 1, 0);
      Y := Y + 23 * U * 1.8;
    end;
  S.Line(M + 34 * U, Y, W - M, Y, P.StrokeC, 1.5, 1);
  Y := Y + 24 * U;
  BoxS := 30 * U;
  LX := M + 34 * U + BoxS + 18 * U;
  Lines := BodyLines(F.Body);
  for I := 0 to High(Lines) do
    begin
      T := Lines[I];
      if ImStartsWith(T, '- ') then
          T := ImTrim(Copy(T, 3, Length(T)));
      if Y > H - M - 34 * U then
          Break;
      S.RoundRect(M + 34 * U, Y, BoxS, BoxS, 7 * U, P.Accent1, P.Accent1, False, 0, 1, 0);
      S.Line(M + 34 * U + 7 * U, Y + BoxS * 0.55, M + 34 * U + BoxS * 0.42, Y + BoxS * 0.78, ImRGBA(255, 255, 255, 255), 3.2 * U, 1);
      S.Line(M + 34 * U + BoxS * 0.42, Y + BoxS * 0.78, M + 34 * U + BoxS * 0.78, Y + BoxS * 0.26, ImRGBA(255, 255, 255, 255), 3.2 * U, 1);
      S.Text(T, LX, Y + 1 * U, 25 * U, Txt, 1, 0);
      Y := Y + 48 * U;
    end;
  if F.Author <> '' then
      S.Text(F.Author, M + 34 * U, H - M - 22 * U, 20 * U, Sub, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 22 * U, 20 * U, P.Accent1, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 16. podcast - episode / audio card                                           }
{ --------------------------------------------------------------------------- }
procedure StylePodcast(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ: Single;
  i, N: Integer;
  BH, BX, BY, BW, Gap, HH: Single;
  Seed: Cardinal;
  Txt: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.065;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  SoftCircle(S, W * 0.1, H * 0.2, W * 0.22, P.Accent1, 0.18);
  SoftCircle(S, W * 0.92, H * 0.9, W * 0.24, P.Accent2, 0.20);
  BY := H * 0.62;
  BW := W - M * 2;
  BX := M;
  Gap := 9 * U;
  N := Floor(BW / Gap);
  Seed := 20261226;
  for i := 0 to N do
    begin
      Seed := Seed * 1664525 + 1013904223;
      HH := (20 + ((Seed shr 16) mod 100)) * U;
      if (i mod 3 = 0) then
          HH := HH * 1.5;
      if HH > H * 0.2 then
          HH := H * 0.2;
      S.RoundRect(BX + i * Gap, BY - HH * 0.5, Gap * 0.55, HH, Gap * 0.28, P.Accent1, P.Accent2, True, 90, 0.9, 0);
    end;
  if F.Tag <> '' then
      S.Text(ImUtf8Upper(F.Tag), M, M, 21 * U, P.Accent1, 1, 0);
  if F.Number <> '' then
      S.Text(F.Number, W - M, M, 21 * U, P.MutedC, 1, 2);
  Y := H * 0.24;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.26, 62 * U, 32 * U);
  S.DrawTextBlock(F.Title, M, Y, W - M * 2, SZ, SZ * 1.16, P.TextC, 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.16 + 8 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M, Y, W - M * 2, 25 * U, 35 * U, P.SubC, 0, 1);
  Txt := P.Accent1;
  if F.Author <> '' then
    begin
      CircleFill(S, M + 18 * U, H - M - 12 * U, 18 * U, P.Accent1, 1);
      S.Text(F.Author, M + 46 * U, H - M - 44 * U, 24 * U, P.TextC, 1, 0);
      if F.Date <> '' then
          S.Text(F.Date, M + 46 * U, H - M - 8 * U, 19 * U, P.MutedC, 1, 0);
    end;
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 24 * U, 22 * U, Txt, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 17. promo - sale / discount card                                             }
{ --------------------------------------------------------------------------- }
procedure StylePromo(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PW, PH, NS: Single;
  Big: string;
  BgA, BgB: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  BgA := ImRGBA(190, 24, 93, 255);
  BgB := ImRGBA(234, 88, 12, 255);
  S.RoundRect(0, 0, W, H, 0, BgA, BgB, True, 120, 1, 0);
  S.Stripes(0, 0, W, H, 46 * U, 18 * U, -32, ImRGBA(255, 255, 255, 255), 0.07);
  SoftCircle(S, W * 0.85, H * 0.25, W * 0.28, ImRGBA(255, 255, 255, 255), 0.12);
  if F.Tag <> '' then
      Pill(S, M, M, F.Tag, 22 * U, ImRGBA(255, 255, 255, 240), BgA, 0, PW, PH);
  SZ := S.FitBlockSize(F.Title, W * 0.55, H * 0.32, 76 * U, 32 * U);
  S.DrawTextBlock(F.Title, M, H * 0.3, W * 0.55, SZ, SZ * 1.14, ImRGBA(255, 255, 255, 255), 0, 1, True, 0.3);
  Y := H * 0.3 + Length(S.WrapLines(F.Title, SZ, W * 0.55)) * SZ * 1.14 + 10 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M, Y, W * 0.55, 26 * U, 35 * U, ImRGBA(255, 255, 255, 235), 0, 1);
  Big := F.Number;
  if Big = '' then
      Big := F.Quote;
  if Big <> '' then
    begin
      NS := S.FitLineSize(Big, W * 0.38, 150 * U, 48 * U);
      S.Text(Big, W - M, H * 0.3, NS, ImRGBA(255, 255, 255, 255), 1, 2, True, 0.35);
    end;
  if (F.Author <> '') or (F.Footer <> '') then
    begin
      S.Line(M, H - M - 48 * U, W - M, H - M - 48 * U, ImRGBA(255, 255, 255, 110), 1.5, 1);
      if F.Author <> '' then
          S.Text(F.Author, M, H - M - 32 * U, 24 * U, ImRGBA(255, 255, 255, 240), 1, 0);
      if F.Footer <> '' then
          S.Text(F.Footer, W - M, H - M - 32 * U, 24 * U, ImRGBA(255, 255, 255, 240), 1, 2);
    end
  else if F.Date <> '' then
      S.Text(F.Date, W - M, H - M - 32 * U, 22 * U, ImRGBA(255, 255, 255, 230), 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 18. pricing - plan card                                                      }
{ --------------------------------------------------------------------------- }
procedure StylePricing(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PW, PH: Single;
  Txt, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  SoftCircle(S, W * 0.86, H * 0.12, W * 0.2, P.Accent1, 0.2);
  S.RoundRect(M, M, W - M * 2, H - M * 2, 34 * U, P.CardC, P.CardC, False, 0, 1, 0);
  S.StrokeRoundRect(M, M, W - M * 2, H - M * 2, 34 * U, P.Accent1, 3 * U, 0.8);
  if P.Dark then
    begin
      Txt := P.TextC;
      Sub := P.SubC;
    end
  else
    begin
      Txt := ImRGBA(15, 23, 42, 255);
      Sub := ImRGBA(71, 85, 105, 255);
    end;
  Y := M + 34 * U;
  if F.Tag <> '' then
    begin
      Pill(S, M + 40 * U, Y, F.Tag, 21 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 0, PW, PH);
    end;
  if F.Author <> '' then
      S.Text(F.Author, W - M - 40 * U, Y + 8 * U, 22 * U, Sub, 1, 2);
  Y := Y + 30 * U + 14 * U;
  SZ := S.FitLineSize(F.Title, W * 0.5, 54 * U, 30 * U);
  S.Text(F.Title, M + 40 * U, Y, SZ, Txt, 1, 0);
  Y := Y + SZ * 1.3;
  if F.Number <> '' then
    begin
      S.Text(F.Number, M + 40 * U, Y, 68 * U, P.Accent1, 1, 0, True, 0.3);
      Y := Y + 68 * U * 1.12;
    end;
  if F.Subtitle <> '' then
    begin
      S.DrawTextBlock(F.Subtitle, M + 40 * U, Y, W - M * 2 - 80 * U, 23 * U, 30 * U, Sub, 0, 1);
      Y := Y + Length(S.WrapLines(F.Subtitle, 23 * U, W - M * 2 - 80 * U)) * 30 * U + 8 * U;
    end;
  S.Line(M + 40 * U, Y, W - M - 40 * U, Y, P.StrokeC, 1.5, 1);
  Y := Y + 16 * U;
  if F.Body <> '' then
    begin
      if HasList(F.Body) then
          DrawBullets(S, F.Body, M + 40 * U, Y, W - M * 2 - 80 * U, 21 * U, 28 * U, Txt, P.Accent1, 5)
      else
          S.DrawTextBlock(F.Body, M + 40 * U, Y, W - M * 2 - 80 * U, 23 * U, 32 * U, Txt, 0, 1);
    end;
  if F.Footer <> '' then
    begin
      S.RoundRect(M + 40 * U, H - M - 84 * U, W - M * 2 - 80 * U, 56 * U, 28 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
      S.Text(F.Footer, W * 0.5, H - M - 84 * U + 15 * U, 23 * U, ImRGBA(255, 255, 255, 255), 1, 1);
    end;
end;

{ --------------------------------------------------------------------------- }
{ 19. steps - horizontal / vertical step card                                  }
{ --------------------------------------------------------------------------- }
procedure StyleSteps(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ: Single;
  N, I, Cols, Rows: Integer;
  Items: TImStringArray;
  T: string;
  CellW, CellH, X, NumR, CX: Single;
  Txt, Sub: TImRGBA;
  Vertical: Boolean;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  if P.Dark then
    begin
      Txt := P.TextC;
      Sub := P.SubC;
    end
  else
    begin
      Txt := ImRGBA(15, 23, 42, 255);
      Sub := ImRGBA(71, 85, 105, 255);
    end;
  Y := M;
  SZ := S.FitLineSize(F.Title, W - M * 2, 52 * U, 30 * U);
  S.Text(F.Title, M, Y, SZ, Txt, 1, 0);
  Y := Y + SZ * 1.35;
  if F.Subtitle <> '' then
    begin
      S.Text(F.Subtitle, M, Y, 24 * U, Sub, 1, 0);
      Y := Y + 24 * U * 1.8;
    end;
  Items := BodyLines(F.Body);
  N := Length(Items);
  if N = 0 then
    begin
      Items := ImSplit(F.Quote, '|');
      N := Length(Items);
    end;
  if N = 0 then
      Exit;
  Vertical := N > 4;
  if Vertical then
    begin
      Cols := IfThen(N <= 6, 2, 3);
      Rows := (N + Cols - 1) div Cols;
      CellW := (W - M * 2) / Cols;
      CellH := (H - Y - M) / Rows;
      for I := 0 to N - 1 do
        begin
          T := ImTrim(Items[I]);
          if ImStartsWith(T, '- ') then
              T := ImTrim(Copy(T, 3, Length(T)));
          X := M + (I mod Cols) * CellW;
          NumR := 23 * U;
          CX := X + NumR;
          CircleFill(S, CX, Y + (I div Cols) * CellH + NumR, NumR, P.Accent1, 1);
          S.Text(IntToStr(I + 1), CX, Y + (I div Cols) * CellH + NumR - 15 * U, 24 * U, ImRGBA(255, 255, 255, 255), 1, 1);
          S.DrawTextBlock(T, CX + NumR + 14 * U, Y + (I div Cols) * CellH + 10 * U, CellW - NumR * 2 - 24 * U, 23 * U, 33 * U, Txt, 0, 1);
        end;
    end
  else
    begin
      CellW := (W - M * 2) / N;
      CellH := H - Y - M - 10 * U;
      S.Line(M + CellW * 0.5, Y + 34 * U, W - M - CellW * 0.5, Y + 34 * U, P.StrokeC, 4 * U, 1);
      for I := 0 to N - 1 do
        begin
          T := ImTrim(Items[I]);
          if ImStartsWith(T, '- ') then
              T := ImTrim(Copy(T, 3, Length(T)));
          CX := M + CellW * (I + 0.5);
          CircleFill(S, CX, Y + 34 * U, 34 * U, P.Accent1, 1);
          CircleFill(S, CX, Y + 34 * U, 26 * U, P.Bg1, 1);
          S.Text(IntToStr(I + 1), CX, Y + 34 * U - 17 * U, 28 * U, P.Accent1, 1, 1);
          S.DrawTextBlock(T, CX, Y + 90 * U, CellW - 20 * U, 22 * U, 31 * U, Txt, 1, 1);
        end;
    end;
  if F.Author <> '' then
      S.Text(F.Author, M, H - M - 12 * U, 20 * U, Sub, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 12 * U, 20 * U, P.Accent1, 1, 2);
  if F.Date <> '' then
      S.Text(F.Date, W - M, M, 20 * U, P.MutedC, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 20. note - sticky note                                                       }
{ --------------------------------------------------------------------------- }
procedure StyleNote(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, X, Y, NW, NH, SZ, TX: Single;
  PaperC, Ink: TImRGBA;
  Tilt, Limit: Single;
  Ls, WL: TImStringArray;
  I, J: Integer;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.07;
  if CardBgOn(P) then
    begin
      S.Clear(ImRGBA(24, 24, 27, 255));
      S.RoundRect(0, 0, W, H, 0, ImRGBA(39, 39, 42, 255), ImRGBA(24, 24, 27, 255), True, 135, 1, 0);
    end
  else
      S.Clear(ImRGBA(0, 0, 0, 0));
  S.Grid(0, 0, W, H, 40 * U, ImRGBA(255, 255, 255, 255), 1, 0.04);
  NW := W * 0.66;
  NH := H * 0.68;
  X := (W - NW) * 0.5;
  Y := (H - NH) * 0.5 + 6 * U;
  if P.Dark then
      PaperC := ImRGBA(254, 240, 138, 255)
  else
      PaperC := ImMix(P.Accent1, ImRGBA(255, 255, 255, 255), 0.45);
  Ink := ImRGBA(30, 27, 20, 255);
  Tilt := -2.2;
  S.RoundRect(X + 10 * U, Y + 16 * U, NW, NH, 8 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.35, 0);
  S.RoundRect(X, Y, NW, NH, 8 * U, PaperC, ImMix(PaperC, ImRGBA(180, 130, 20, 255), 0.25), True, 160, 1, Tilt);
  S.FillRect(X + NW * 0.5 - 62 * U, Y - 14 * U, 124 * U, 30 * U, ImRGBA(255, 255, 255, 130), 0.85);
  TX := X + 46 * U;
  if F.Number <> '' then
      S.Text(F.Number, X + NW - 44 * U, Y + 28 * U, 30 * U, P.Accent1, 1, 2);
  SZ := S.FitBlockSize(F.Title, NW - 92 * U, NH * 0.40, 52 * U, 28 * U);
  Y := Y + 76 * U;
  S.DrawTextBlock(F.Title, X + NW * 0.5, Y, NW - 92 * U, SZ, SZ * 1.2, Ink, 1, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, NW - 92 * U)) * SZ * 1.2 + 14 * U;
  Limit := (H - NH) * 0.5 + 6 * U + NH - 106 * U;
  Ls := BodyLines(F.Body);
  if Length(Ls) > 0 then
    begin
      for I := 0 to High(Ls) do
        begin
          WL := S.WrapLines(Ls[I], 21 * U, NW - 108 * U);
          for J := 0 to High(WL) do
            begin
              if Y + 26 * U > Limit then
                  Break;
              S.Text(WL[J], X + NW * 0.5, Y, 21 * U, ImRGBA(60, 52, 30, 255), 1, 1);
              Y := Y + 26 * U;
            end;
        end;
    end
  else if F.Subtitle <> '' then
      S.Text(F.Subtitle, X + NW * 0.5, Y, 22 * U, ImRGBA(60, 52, 30, 255), 1, 1);
  if F.Author <> '' then
      S.Text('— ' + F.Author, X + NW - 44 * U, Limit + 10 * U, 23 * U, ImRGBA(60, 52, 30, 255), 1, 2);
  if F.Tag <> '' then
      S.Text(F.Tag, TX, Limit + 10 * U, 21 * U, ImRGBA(120, 100, 50, 255), 1, 0);
end;

{ --------------------------------------------------------------------------- }
{ 21. tweet - social post card                                                 }
{ --------------------------------------------------------------------------- }
procedure StyleTweet(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, X, Y, NW, NH, SZ, AR: Single;
  Txt: string;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.07;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  SoftCircle(S, W * 0.9, H * 0.1, W * 0.22, P.Accent1, 0.25);
  SoftCircle(S, W * 0.05, H * 0.95, W * 0.2, P.Accent2, 0.25);
  NW := W - M * 2;
  NH := H - M * 2;
  X := M;
  Y := M;
  S.RoundRect(X, Y, NW, NH, 34 * U, ImRGBA(255, 255, 255, 255), ImRGBA(255, 255, 255, 255), False, 0, 1, 0);
  AR := 34 * U;
  CircleFill(S, X + 34 * U + AR, Y + 34 * U + AR, AR, P.Accent1, 1);
  S.Text(ImUtf8Upper(ImUtf8Copy(F.Author, 1, 1)), X + 34 * U + AR, Y + 34 * U + AR - AR * 0.62, AR * 1.25, ImRGBA(255, 255, 255, 255), 1, 1);
  if F.Author <> '' then
      S.Text(F.Author, X + 34 * U + AR * 2 + 20 * U, Y + 34 * U + 8 * U, 27 * U, ImRGBA(15, 23, 42, 255), 1, 0);
  if F.Tag <> '' then
      S.Text(F.Tag, X + 34 * U + AR * 2 + 20 * U, Y + 34 * U + 46 * U, 21 * U, ImRGBA(100, 116, 139, 255), 1, 0)
  else if F.Date <> '' then
      S.Text(F.Date, X + 34 * U + AR * 2 + 20 * U, Y + 34 * U + 46 * U, 21 * U, ImRGBA(100, 116, 139, 255), 1, 0);
  S.Text('X', X + NW - 36 * U, Y + 34 * U, 34 * U, ImRGBA(15, 23, 42, 255), 1, 2);
  Txt := F.Title;
  if F.Body <> '' then
    begin
      if Txt <> '' then
          Txt := Txt + #10 + F.Body
      else
          Txt := F.Body;
    end;
  SZ := S.FitBlockSize(Txt, NW - 68 * U, NH * 0.5, 38 * U, 22 * U);
  S.DrawTextBlock(Txt, X + 34 * U, Y + 34 * U + AR * 2 + 34 * U, NW - 68 * U, SZ, SZ * 1.36, ImRGBA(15, 23, 42, 255), 0, 1);
  S.Line(X + 34 * U, Y + NH - 74 * U, X + NW - 34 * U, Y + NH - 74 * U, ImRGBA(15, 23, 42, 24), 1.5, 1);
  if (F.Footer <> '') or (F.Subtitle <> '') then
    begin
      if F.Subtitle <> '' then
          S.Text(F.Subtitle, X + 34 * U, Y + NH - 56 * U, 22 * U, ImRGBA(71, 85, 105, 255), 1, 0);
      if F.Footer <> '' then
          S.Text(F.Footer, X + NW - 34 * U, Y + NH - 56 * U, 22 * U, P.Accent1, 1, 2);
    end
  else if F.Number <> '' then
      S.Text(F.Number, X + 34 * U, Y + NH - 56 * U, 22 * U, ImRGBA(100, 116, 139, 255), 1, 0);
end;

{ --------------------------------------------------------------------------- }
{ 22. art - generative abstract art cover                                      }
{ --------------------------------------------------------------------------- }
procedure StyleArt(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, Y, SZ: Single;
  i: Integer;
  Seed: Cardinal;
  RX, RY, RR, Ang: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  Seed := 777123;
  for i := 0 to 11 do
    begin
      Seed := Seed * 1664525 + 1013904223;
      RX := (Seed shr 8) mod Trunc(W);
      Seed := Seed * 1664525 + 1013904223;
      RY := (Seed shr 8) mod Trunc(H);
      Seed := Seed * 1664525 + 1013904223;
      RR := (40 + ((Seed shr 16) mod 260)) * U;
      if i mod 2 = 0 then
          SoftCircle(S, RX, RY, RR, P.Accent1, 0.10 + (i mod 3) * 0.05)
      else
          SoftCircle(S, RX, RY, RR, P.Accent2, 0.10 + (i mod 3) * 0.05);
    end;
  for i := 0 to 5 do
    begin
      Seed := Seed * 1664525 + 1013904223;
      Ang := ((Seed shr 8) mod 180) * 0.5 - 45;
      RX := (Seed shr 4) mod Trunc(W);
      RY := (Seed shr 12) mod Trunc(H);
      S.Line(RX - W * 0.2, RY - H * 0.12, RX + W * 0.2, RY + H * 0.12, ImRGBA(255, 255, 255, 255), 1.5, 0.16);
      if Ang > 90 then Ang := Ang - 90;
    end;
  S.Rings(W * 0.8, H * 0.32, W * 0.05, W * 0.055, 6, ImRGBA(255, 255, 255, 255), 2, 0.18);
  S.RoundRect(0, H * 0.55, W, H * 0.45, 0, ImRGBA(5, 8, 15, 255), ImRGBA(5, 8, 15, 255), False, 0, 0.55, 0);
  Y := H * 0.62;
  if F.Tag <> '' then
    begin
      S.Text(ImUtf8Upper(F.Tag), M, M, 21 * U, P.Accent1, 1, 0);
    end;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.22, 80 * U, 36 * U);
  S.DrawTextBlock(F.Title, M, Y, W - M * 2, SZ, SZ * 1.12, ImRGBA(255, 255, 255, 255), 0, 1, True, 0.4);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.12 + 6 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, M, Y, W - M * 2, 25 * U, 34 * U, ImRGBA(226, 232, 240, 235), 0, 1);
  if F.Author <> '' then
      S.Text(F.Author, M, H - M - 16 * U, 21 * U, ImRGBA(203, 213, 225, 230), 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 16 * U, 21 * U, P.Accent1, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 23. split - color block + picture split card                                 }
{ --------------------------------------------------------------------------- }
procedure StyleSplit(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, HalfW, X, Y, SZ, IW: Single;
  Txt, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  HalfW := W * 0.46;
  if P.Dark then
    begin
      Txt := ImRGBA(15, 23, 42, 255);
      Sub := ImRGBA(51, 65, 85, 255);
    end
  else
    begin
      Txt := ImRGBA(15, 23, 42, 255);
      Sub := ImRGBA(51, 65, 85, 255);
    end;
  S.Clear(P.Bg1);
  if CardBgOn(P) then
      S.RoundRect(0, 0, W, H, 0, P.Accent1, P.Accent2, True, 120, 1, 0);
  SoftCircle(S, HalfW * 0.3, H * 0.25, HalfW * 0.5, ImRGBA(255, 255, 255, 255), 0.10);
  S.RoundRect(0, 0, HalfW, H, 0, ImRGBA(255, 255, 255, 250), ImRGBA(255, 255, 255, 250), False, 0, 1, 0);
  if F.Image <> '' then
      S.DrawImage(F.Image, HalfW, 0, W - HalfW, H, 'cover', 0, False, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5)
  else
    begin
      S.RoundRect(HalfW, 0, W - HalfW, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
      S.Rings(HalfW + (W - HalfW) * 0.5, H * 0.5, W * 0.06, W * 0.05, 5, ImRGBA(255, 255, 255, 255), 3, 0.35);
    end;
  X := M;
  Y := M;
  if F.Tag <> '' then
    begin
      Pill(S, X, Y, ImUtf8Upper(F.Tag), 19 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 0, SZ, IW);
      Y := Y + 19 * U * 1.9 + 18 * U;
    end
  else
      Y := H * 0.2;
  IW := HalfW - M * 2;
  SZ := S.FitBlockSize(F.Title, IW, H * 0.4, 68 * U, 32 * U);
  S.DrawTextBlock(F.Title, X, Y, IW, SZ, SZ * 1.16, Txt, 0, 1);
  Y := Y + Length(S.WrapLines(F.Title, SZ, IW)) * SZ * 1.16 + 12 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, X, Y, IW, 24 * U, 35 * U, Sub, 0, 1);
  S.Line(X, H - M - 36 * U, HalfW - M, H - M - 36 * U, ImRGBA(15, 23, 42, 30), 1.5, 1);
  if F.Author <> '' then
      S.Text(F.Author, X, H - M - 22 * U, 21 * U, Sub, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, HalfW - M, H - M - 22 * U, 21 * U, P.Accent1, 1, 2);
end;

{ --------------------------------------------------------------------------- }
{ 24. emblem - round seal / badge card                                         }
{ --------------------------------------------------------------------------- }
procedure StyleEmblem(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, CX, CY, R, SZ, Y, BS: Single;
  Txt: TImRGBA;
  Inner: string;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  CX := W * 0.5;
  CY := H * 0.39;
  R := Min(W, H) * 0.30;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  S.Dots(0, 0, W, H, 30 * U, 2 * U, ImRGBA(255, 255, 255, 255), 0.08);
  SoftCircle(S, CX, CY, R * 1.5, P.Accent1, 0.16);
  S.Dots(CX - R * 1.35, CY - R * 1.35, R * 2.7, R * 2.7, R * 0.2, R * 0.028, ImRGBA(255, 255, 255, 255), 0.28);
  S.Ellipse(CX, CY, R, R, P.Accent1, P.Accent2, True, 1);
  S.StrokeEllipse(CX, CY, R, R, ImRGBA(255, 255, 255, 230), 5 * U, 1);
  S.Star(CX, CY - R * 0.46, R * 0.2, R * 0.085, 5, 0, ImRGBA(255, 255, 255, 240), 1);
  Inner := F.Number;
  if Inner = '' then
      Inner := F.Quote;
  if Inner = '' then
      Inner := F.Tag;
  if Inner <> '' then
    begin
      BS := S.FitLineSize(Inner, R * 1.42, R * 0.62, 18 * U);
      S.Text(Inner, CX, CY - BS * 0.38, BS, ImRGBA(255, 255, 255, 255), 1, 1, True, 0.3);
    end;
  if F.Tag <> '' then
    begin
      SZ := S.FitLineSize(F.Tag, R * 1.4, 22 * U, 14 * U);
      S.Text(ImUtf8Upper(F.Tag), CX, CY + R * 0.48, SZ, ImRGBA(255, 255, 255, 230), 1, 1);
    end;
  Txt := P.TextC;
  SZ := S.FitLineSize(F.Title, W - W * 0.14, 48 * U, 26 * U);
  S.Text(F.Title, CX, CY + R + 26 * U, SZ, Txt, 1, 1);
  Y := CY + R + 26 * U + SZ * 1.55;
  if F.Subtitle <> '' then
      S.Text(F.Subtitle, CX, Y, 23 * U, P.SubC, 1, 1);
  if F.Author <> '' then
      S.Text(F.Author, CX, H - H * 0.065, 20 * U, P.MutedC, 1, 1);
end;

{ --------------------------------------------------------------------------- }
{ 25. video - video thumbnail with play button                                 }
{ --------------------------------------------------------------------------- }
procedure StyleVideo(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, Y, SZ, CX, CY, PR, PW2, PH: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  if F.Image <> '' then
      S.DrawImage(F.Image, 0, 0, W, H, 'cover', 0, False, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5)
  else
    begin
      SoftCircle(S, W * 0.7, H * 0.3, W * 0.3, P.Accent1, 0.3);
      SoftCircle(S, W * 0.3, H * 0.7, W * 0.26, P.Accent2, 0.3);
    end;
  S.RoundRect(0, H * 0.45, W, H * 0.55, 0, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.62, 0);
  CX := W * 0.5;
  CY := H * 0.42;
  PR := Min(W, H) * 0.105;
  SoftCircle(S, CX, CY, PR * 3.2, ImRGBA(255, 255, 255, 255), 0.08);
  CircleFill(S, CX, CY, PR, ImRGBA(255, 255, 255, 240), 1);
  S.Polygon([Vec2(CX - PR * 0.28, CY - PR * 0.46), Vec2(CX - PR * 0.28, CY + PR * 0.46),
    Vec2(CX + PR * 0.52, CY)], ImRGBA(15, 23, 42, 255), ImRGBA(15, 23, 42, 255), 1, False, 90);
  CY := H - H * 0.37;
  if F.Tag <> '' then
    begin
      Pill(S, M, CY - 50 * U, F.Tag, 20 * U, ImRGBA(255, 255, 255, 240), ImRGBA(15, 23, 42, 255), 0, PW2, PH);
    end;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.2, 54 * U, 28 * U);
  S.DrawTextBlock(F.Title, M, CY, W - M * 2, SZ, SZ * 1.15, ImRGBA(255, 255, 255, 255), 0, 1, True, 0.4);
  if F.Author <> '' then
      S.Text(F.Author, M, H - M - 18 * U, 21 * U, ImRGBA(226, 232, 240, 235), 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, W - M, H - M - 18 * U, 21 * U, ImRGBA(226, 232, 240, 235), 1, 2)
  else if F.Number <> '' then
      S.Text(F.Number, W - M, H - M - 18 * U, 21 * U, ImRGBA(226, 232, 240, 235), 1, 2);
  Y := 0;
  if Y > 0 then;
end;

{ --------------------------------------------------------------------------- }
{ 26. launch - product launch hero                                             }
{ --------------------------------------------------------------------------- }
procedure StyleLaunch(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PW, PH: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.07;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  SoftCircle(S, W * 0.5, H * 0.38, W * 0.34, P.Accent1, 0.22);
  SoftCircle(S, W * 0.5, H * 0.42, W * 0.2, P.Accent2, 0.26);
  S.Rings(W * 0.5, H * 0.4, W * 0.2, W * 0.07, 5, ImRGBA(255, 255, 255, 255), 2, 0.12);
  S.Grid(0, 0, W, H, 54 * U, ImRGBA(255, 255, 255, 255), 1, 0.04);
  S.Vignette(0.55, ImRGBA(0, 0, 0, 255));
  if F.Tag <> '' then
    begin
      Pill(S, W * 0.5, M, F.Tag, 21 * U, ImRGBA(P.Accent1.R, P.Accent1.G, P.Accent1.B, 60), P.Accent1, 1, PW, PH);
    end;
  Y := H * 0.3;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.3, 106 * U, 44 * U);
  S.DrawTextBlock(F.Title, W * 0.5, Y, W - M * 2, SZ, SZ * 1.14, ImRGBA(255, 255, 255, 255), 1, 1, True, 0.4);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.14 + 10 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, W * 0.5, Y, W - M * 2, 28 * U, 40 * U, P.SubC, 1, 1);
  if (F.Number <> '') or (F.Author <> '') then
    begin
      if F.Number <> '' then
          S.Text(F.Number, W * 0.5, H - M - 46 * U, 30 * U, P.Accent1, 1, 1, False)
      else
          S.Text(F.Author, W * 0.5, H - M - 40 * U, 26 * U, P.TextC, 1, 1);
      if (F.Number <> '') and (F.Footer <> '') then
          S.Text(F.Footer, W * 0.5, H - M - 8 * U, 21 * U, P.MutedC, 1, 1);
    end;
end;

{ --------------------------------------------------------------------------- }
{ 27. glass - frosted glass panel over gradient mesh                            }
{ --------------------------------------------------------------------------- }
procedure StyleGlass(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, M, U, Y, SZ, PX, PY, PW, PH, GX, GY, TW2, TH2: Single;
  Txt, Sub: TImRGBA;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  S.Clear(P.Bg1);
  SoftCircle(S, W * 0.2, H * 0.25, W * 0.34, P.Accent1, 0.55);
  SoftCircle(S, W * 0.82, H * 0.7, W * 0.34, P.Accent2, 0.55);
  SoftCircle(S, W * 0.6, H * 0.1, W * 0.22, ImRGBA(255, 255, 255, 255), 0.25);
  S.BlurAll(Max(8, 18 * U));
  S.Vignette(0.35, ImRGBA(0, 0, 0, 255));
  PX := M;
  PY := M;
  PW := W - M * 2;
  PH := H - M * 2;
  S.RoundRect(PX, PY + 10 * U, PW, PH, 36 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.22, 0);
  S.RoundRectEx(PX, PY, PW, PH, 36 * U, ImRGBA(255, 255, 255, 38), ImRGBA(255, 255, 255, 14), True, 135,
    ImRGBA(255, 255, 255, 110), 2.5 * U, 0, ImRGBA(0, 0, 0, 255), 0, 0, 1, 0);
  Txt := ImRGBA(255, 255, 255, 255);
  Sub := ImRGBA(255, 255, 255, 215);
  GX := PX + 48 * U;
  GY := PY + 44 * U;
  if F.Tag <> '' then
    begin
      Pill(S, GX, GY, F.Tag, 20 * U, ImRGBA(255, 255, 255, 46), Txt, 0, TW2, TH2);
      GY := GY + 20 * U * 1.9 + 18 * U;
    end;
  SZ := S.FitBlockSize(F.Title, PW - 96 * U, H * 0.32, 72 * U, 34 * U);
  S.DrawTextBlock(F.Title, GX, GY, PW - 96 * U, SZ, SZ * 1.16, Txt, 0, 1, True, 0.3);
  GY := GY + Length(S.WrapLines(F.Title, SZ, PW - 96 * U)) * SZ * 1.16 + 10 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, GX, GY, PW - 96 * U, 26 * U, 36 * U, Sub, 0, 1);
  if (F.Author <> '') or (F.Footer <> '') then
    begin
      S.Line(GX, H - M - 58 * U, W - M - 44 * U, H - M - 58 * U, ImRGBA(255, 255, 255, 100), 1.5, 1);
      if F.Author <> '' then
          S.Text(F.Author, GX, H - M - 40 * U, 23 * U, Txt, 1, 0);
      if F.Footer <> '' then
          S.Text(F.Footer, W - M - 44 * U, H - M - 40 * U, 23 * U, Sub, 1, 2);
    end;
  if F.Number <> '' then
    begin
      CircleFill(S, W - M - 86 * U, M + 80 * U, 46 * U, ImRGBA(255, 255, 255, 46), 1);
      S.StrokeEllipse(W - M - 86 * U, M + 80 * U, 46 * U, 46 * U, ImRGBA(255, 255, 255, 140), 2 * U, 1);
      S.Text(F.Number, W - M - 86 * U, M + 80 * U - 20 * U, 32 * U, Txt, 1, 1);
    end;
  Y := 0;
  if Y > 0 then;
end;

{ --------------------------------------------------------------------------- }
{ 28. banner - thin strip banner                                               }
{ --------------------------------------------------------------------------- }
procedure StyleBanner(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, Y, SZ, SZ2, PW, PH: Single;
begin
  W := S.W;
  H := S.H;
  U := H / 320.0;
  if U > W / 800.0 then
      U := W / 800.0;
  M := H * 0.14;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  S.RoundRect(0, 0, 16 * U, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
  SoftCircle(S, W * 0.9, H * 0.5, H * 0.9, P.Accent1, 0.18);
  S.Stripes(W * 0.62, 0, W * 0.38, H, 28 * U, 9 * U, -30, ImRGBA(255, 255, 255, 255), 0.05);
  Y := M * 0.8;
  if F.Tag <> '' then
    begin
      S.Text(ImUtf8Upper(F.Tag), M + 28 * U, Y, 20 * U, P.Accent1, 1, 0);
    end;
  SZ := S.FitLineSize(F.Title, W * 0.56, 60 * U, 28 * U);
  S.Text(F.Title, M + 28 * U, H * 0.36, SZ, P.TextC, 1, 0, True, 0.3);
  if F.Subtitle <> '' then
    begin
      SZ2 := S.FitLineSize(F.Subtitle, W * 0.52, 25 * U, 16 * U);
      S.Text(F.Subtitle, M + 28 * U, H * 0.36 + SZ * 1.22, SZ2, P.SubC, 1, 0);
    end;
  if F.Number <> '' then
      S.Text(F.Number, W - M - 20 * U, H * 0.5 - 44 * U, 74 * U, ImRGBA(255, 255, 255, 245), 1, 2, True, 0.35)
  else if F.Footer <> '' then
    begin
      Pill(S, W - M - 20 * U, H * 0.5 - 28 * U, F.Footer, 24 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 2, PW, PH);
    end;
end;

{ --------------------------------------------------------------------------- }
{ 29. end - closing / thank-you card                                           }
{ --------------------------------------------------------------------------- }
procedure StyleEnd(S: TImSurface; const F: TImCardFields; const P: TImPalette);
var
  W, H, U, M, Y, SZ, PW, PH: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.07;
  S.Clear(P.Bg1);
  S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
  SoftCircle(S, W * 0.5, H * 0.5, W * 0.3, P.Accent1, 0.18);
  S.Rings(W * 0.5, H * 0.47, W * 0.16, W * 0.07, 4, ImRGBA(255, 255, 255, 255), 2, 0.10);
  Y := H * 0.27;
  SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.3, 100 * U, 44 * U);
  S.DrawTextBlock(F.Title, W * 0.5, Y, W - M * 2, SZ, SZ * 1.14, P.TextC, 1, 1, True, 0.35);
  Y := Y + Length(S.WrapLines(F.Title, SZ, W - M * 2)) * SZ * 1.14 + 10 * U;
  if F.Subtitle <> '' then
      S.DrawTextBlock(F.Subtitle, W * 0.5, Y, W - M * 2, 28 * U, 40 * U, P.SubC, 1, 1);
  if F.Footer <> '' then
      Pill(S, W * 0.5, H - M - 66 * U, F.Footer, 22 * U, ImRGBA(P.Accent1.R, P.Accent1.G, P.Accent1.B, 55), P.Accent1, 1, PW, PH);
  if F.Author <> '' then
      S.Text(F.Author, W * 0.5, H - M - 16 * U, 21 * U, P.MutedC, 1, 1);
end;

{ --------------------------------------------------------------------------- }
{ dispatcher                                                                   }
{ --------------------------------------------------------------------------- }
function ImApplyPaletteOverride(const Base: TImPalette; const Bg, A1, A2: string): TImPalette;
var
  C: TImRGBA;
begin
  Result := Base;
  if Bg <> '' then
    begin
      if ImHex(Bg, C) or ImNamedColor(Bg, C) then
        begin
          Result.Bg1 := C;
          if C.A = 0 then
            begin
              { transparent card: keep foreground, make every painted
                background layer transparent so the alpha channel survives }
              Result.Bg1 := ImRGBA(0, 0, 0, 0);
              Result.Bg2 := ImRGBA(0, 0, 0, 0);
              Result.CardC := ImRGBA(0, 0, 0, 0);
              Result.StrokeC := ImRGBA(0, 0, 0, 0);
              Result.Dark := True;
            end
          else
            begin
              Result.Bg2 := ImMix(C, ImRGBA(255, 255, 255, 255), 0.10);
              Result.CardC := ImMix(C, ImRGBA(255, 255, 255, 255), 0.09);
              Result.StrokeC := ImMix(C, ImRGBA(255, 255, 255, 255), 0.22);
              Result.Dark := ImIsDark(C);
            end;
        end;
    end;
  if A1 <> '' then
    begin
      if ImHex(A1, C) or ImNamedColor(A1, C) then
          Result.Accent1 := C;
    end;
  if A2 <> '' then
    begin
      if ImHex(A2, C) or ImNamedColor(A2, C) then
          Result.Accent2 := C;
    end
  else if (A1 <> '') and (Bg = '') and (A2 = '') then
      Result.Accent2 := ImMix(Result.Accent1, ImRGBA(255, 255, 255, 255), 0.35);
end;

function ImDrawCard(S: TImSurface; const Style: string; const F: TImCardFields;
  const Theme: string): Boolean;
begin
  Result := ImDrawCardWithPalette(S, Style, F, ImPaletteOf(Theme));
end;

function ImDrawCardWithPalette(S: TImSurface; const Style: string; const F: TImCardFields;
  const P: TImPalette): Boolean;
var
  C: string;
begin
  C := ImCanonStyle(Style);
  if C = '' then
      Exit(False);
  if C = 'hero' then StyleHero(S, F, P)
  else if C = 'blog' then StyleBlog(S, F, P)
  else if C = 'minimal' then StyleMinimal(S, F, P)
  else if C = 'quote' then StyleQuote(S, F, P)
  else if C = 'stat' then StyleStat(S, F, P)
  else if C = 'magazine' then StyleMagazine(S, F, P)
  else if C = 'product' then StyleProduct(S, F, P)
  else if C = 'event' then StyleEvent(S, F, P)
  else if C = 'social' then StyleSocial(S, F, P)
  else if C = 'profile' then StyleProfile(S, F, P)
  else if C = 'terminal' then StyleTerminal(S, F, P)
  else if C = 'code' then StyleCode(S, F, P)
  else if C = 'newsletter' then StyleNewsletter(S, F, P)
  else if C = 'changelog' then StyleChangelog(S, F, P)
  else if C = 'checklist' then StyleChecklist(S, F, P)
  else if C = 'podcast' then StylePodcast(S, F, P)
  else if C = 'promo' then StylePromo(S, F, P)
  else if C = 'pricing' then StylePricing(S, F, P)
  else if C = 'steps' then StyleSteps(S, F, P)
  else if C = 'note' then StyleNote(S, F, P)
  else if C = 'tweet' then StyleTweet(S, F, P)
  else if C = 'art' then StyleArt(S, F, P)
  else if C = 'split' then StyleSplit(S, F, P)
  else if C = 'emblem' then StyleEmblem(S, F, P)
  else if C = 'video' then StyleVideo(S, F, P)
  else if C = 'launch' then StyleLaunch(S, F, P)
  else if C = 'glass' then StyleGlass(S, F, P)
  else if C = 'banner' then StyleBanner(S, F, P)
  else if C = 'end' then StyleEnd(S, F, P)
  else
      Exit(False);
  Result := True;
end;

end.




