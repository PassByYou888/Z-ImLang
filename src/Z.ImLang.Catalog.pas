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

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}{$CODEPAGE UTF8}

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
    Image2: string;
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
function ImCardStyleCategory(Idx: Integer): string;
function ImCardStyleCat(Idx: Integer): string;
function ImCardStyleDesc(Idx: Integer): string;
function ImCardStyleFields(Idx: Integer): string;
function ImCardStyleDefaultW(Idx: Integer): Integer;
function ImCardStyleDefaultH(Idx: Integer): Integer;
function ImCardStyleScene(Idx: Integer): string;
function ImCardStyleList: string;
function ImCanonStyle(const Name: string): string;
function ImStyleExists(const Name: string): Boolean;

{ Template presets: scenario names that combine a style, default size and
  recommended palette.  Use `card template=<name>` or pass the template name
  to style=. }
function ImTemplateCount: Integer;
function ImTemplateName(Idx: Integer): string;
function ImTemplateStyle(Idx: Integer): string;
function ImTemplateScene(Idx: Integer): string;
function ImTemplateTheme(Idx: Integer): string;
function ImTemplateWidth(Idx: Integer): Integer;
function ImTemplateHeight(Idx: Integer): Integer;
function ImTemplateFields(Idx: Integer): string;
function ImTemplateIndustry(Idx: Integer): string;
function ImResolveTemplate(const Name: string; out Style: string): Boolean;
function ImResolveCardStyle(const Name: string; out Style: string): Boolean;
function ImResolveCardKind(const Name: string; out Style: string;
  out DefW, DefH: Integer; out DefTheme: string): Boolean;
{ Tailored sample field values for the Studio style form and docs demos. }
function ImStyleSampleField(const Style, Field, DataDir: string): string;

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
  Result.Image2 := '';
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
  else if N = 'aurora' then
      Result := MkPal('#071426', '#0e3b4a', '#34d399', '#38bdf8', '#f0fdfa', '#a7f3d0', '#67e8f9', '#0e2a3d', '#115e59', True)
  else if N = 'synthwave' then
      Result := MkPal('#1a0b2e', '#451a6e', '#f472b6', '#22d3ee', '#fdf4ff', '#f5d0fe', '#c084fc', '#2e1065', '#7e22ce', True)
  else if N = 'ember' then
      Result := MkPal('#1c0a00', '#3b1204', '#fb7185', '#f59e0b', '#fff7ed', '#fed7aa', '#fdba74', '#431407', '#9a3412', True)
  else if N = 'glacier' then
      Result := MkPal('#0b1e2d', '#124559', '#a5f3fc', '#60a5fa', '#ecfeff', '#bae6fd', '#7dd3fc', '#0e3a4f', '#0369a1', True)
  else if N = 'volcano' then
      Result := MkPal('#1a0a0a', '#450a0a', '#f97316', '#ef4444', '#fff1f2', '#fecaca', '#fca5a5', '#450a0a', '#b91c1c', True)
  else if N = 'midnightblue' then
      Result := MkPal('#0a1128', '#142850', '#4f8cff', '#9b8cff', '#eef4ff', '#c7d2fe', '#93a4d8', '#132248', '#3b5bdb', True)
  else if N = 'coral' then
      Result := MkPal('#fff1f0', '#ffe0dc', '#fb7185', '#f97316', '#3b0d12', '#7f1d1d', '#9a3412', '#ffffff', '#fecdd3', False)
  else if N = 'sky' then
      Result := MkPal('#e0f2fe', '#bae6fd', '#0284c7', '#6366f1', '#0c4a6e', '#075985', '#0369a1', '#ffffff', '#7dd3fc', False)
  else if N = 'lime' then
      Result := MkPal('#f7fee7', '#ecfccb', '#4d7c0f', '#10b981', '#1a2e05', '#3f6212', '#4d7c0f', '#ffffff', '#bef264', False)
  else if N = 'peach' then
      Result := MkPal('#fff7ed', '#ffedd5', '#fb923c', '#ec4899', '#431407', '#7c2d12', '#9a3412', '#ffffff', '#fed7aa', False)
  else if N = 'nebula' then
      Result := MkPal('#140b2e', '#341b63', '#a78bfa', '#f472b6', '#faf5ff', '#e9d5ff', '#c4b5fd', '#2e1065', '#7c3aed', True)
  else if N = 'coffee' then
      Result := MkPal('#21160f', '#3b2a1e', '#d6b28a', '#f59e0b', '#fdf6ec', '#e7d3b7', '#c8ad8c', '#2e2117', '#6b4f35', True)
  else if N = 'steel' then
      Result := MkPal('#0f172a', '#334155', '#cbd5e1', '#38bdf8', '#f8fafc', '#cbd5e1', '#94a3b8', '#1e293b', '#475569', True)
  else if N = 'toxic' then
      Result := MkPal('#07130b', '#1a2e05', '#a3e635', '#22d3ee', '#f7fee7', '#d9f99d', '#84cc16', '#14260a', '#3f6212', True)
  else if N = 'hologram' then
      Result := MkPal('#07111f', '#0e2b46', '#67e8f9', '#c084fc', '#f0fdff', '#a5f3fc', '#7dd3fc', '#0c2238', '#0e7490', True)
  else if N = 'solar' then
      Result := MkPal('#18181b', '#3f2c00', '#fbbf24', '#fb923c', '#fffbeb', '#fde68a', '#fcd34d', '#292524', '#92400e', True)
  else if N = 'ice' then
      Result := MkPal('#0f172a', '#1e3a5f', '#e0f2fe', '#7dd3fc', '#f8fafc', '#bae6fd', '#93c5fd', '#173257', '#3b82f6', True)
  else if N = 'magenta' then
      Result := MkPal('#240a2c', '#4a104d', '#f0abfc', '#fb7185', '#fef1ff', '#fbcfe8', '#e879f9', '#3a0d42', '#a21caf', True)
  else if N = 'teal' then
      Result := MkPal('#042f2e', '#115e59', '#2dd4bf', '#38bdf8', '#f0fdfa', '#99f6e4', '#5eead4', '#0f3f3c', '#0d9488', True)
  else if N = 'indigo' then
      Result := MkPal('#1e1b4b', '#312e81', '#818cf8', '#c084fc', '#eef2ff', '#c7d2fe', '#a5b4fc', '#272462', '#4f46e5', True)
  else if N = 'rosewood' then
      Result := MkPal('#2b1216', '#4a1d24', '#fb7185', '#fda4af', '#fff1f2', '#fecdd3', '#fda4af', '#3a181e', '#9f1239', True)
  else if N = 'bamboo' then
      Result := MkPal('#132a1a', '#1f3d2b', '#86efac', '#facc15', '#f0fdf4', '#bbf7d0', '#86efac', '#193824', '#166534', True)
  else if N = 'safari' then
      Result := MkPal('#fef3c7', '#fde68a', '#92400e', '#b45309', '#451a03', '#78350f', '#92400e', '#fffbf0', '#fcd34d', False)
  else if N = 'porcelain' then
      Result := MkPal('#f8fafc', '#f1f5f9', '#0f766e', '#0ea5e9', '#0f172a', '#334155', '#64748b', '#ffffff', '#cbd5e1', False)
  else if N = 'blueprint' then
      Result := MkPal('#0b2545', '#13315c', '#93c5fd', '#e2e8f0', '#f0f9ff', '#bfdbfe', '#93c5fd', '#0f2b50', '#3b82f6', True)
  else if N = 'arcade' then
      Result := MkPal('#0f0f23', '#1b1b3a', '#ff4d6d', '#4cc9f0', '#fdf2f8', '#fbcfe8', '#c4b5fd', '#1a1a33', '#7c3aed', True)
  else if N = 'dusk' then
      Result := MkPal('#1f1147', '#3d2c8d', '#ffb86c', '#ff79c6', '#fff7ed', '#fed7aa', '#f9a8d4', '#2a1a5c', '#9333ea', True)
  else if N = 'dawn' then
      Result := MkPal('#fff1e6', '#ffe0cc', '#f97316', '#db2777', '#431407', '#7c2d12', '#9a3412', '#ffffff', '#fdba74', False)
  else if N = 'ivory' then
      Result := MkPal('#fffdf7', '#f5f0e1', '#1c1917', '#b45309', '#1c1917', '#44403c', '#78716c', '#ffffff', '#e7e5e4', False)
  else if N = 'obsidian' then
      Result := MkPal('#050505', '#101114', '#e5e7eb', '#22d3ee', '#fafafa', '#d4d4d8', '#a1a1aa', '#111827', '#374151', True)
  else if N = 'neonlime' then
      Result := MkPal('#07130a', '#13261a', '#bef264', '#22d3ee', '#f7fee7', '#d9f99d', '#a3e635', '#12261a', '#4d7c0f', True)
  else if N = 'matcha' then
      Result := MkPal('#f3f7ec', '#e3eed5', '#4d7c0f', '#84cc16', '#1a2e05', '#3f6212', '#65764a', '#ffffff', '#cbd5b0', False)
  else if N = 'terracotta' then
      Result := MkPal('#2b120c', '#4a1c12', '#e07a5f', '#f2cc8f', '#fff8f0', '#f5d6c6', '#c9a08d', '#3d1710', '#7a3324', True)
  else if N = 'cobalt' then
      Result := MkPal('#050b24', '#0b1b4d', '#2563eb', '#38bdf8', '#eff6ff', '#bfdbfe', '#93c5fd', '#0e1f57', '#1d4ed8', True)
  else if N = 'burgundy' then
      Result := MkPal('#2a0812', '#4c0f22', '#e11d48', '#f59e0b', '#fff1f2', '#fecdd3', '#fda4af', '#3a0b19', '#9f1239', True)
  else if N = 'seafoam' then
      Result := MkPal('#effcf8', '#d5f5ec', '#0f766e', '#14b8a6', '#083a35', '#115e59', '#4b7f79', '#ffffff', '#99e2d4', False)
  else if N = 'mustard' then
      Result := MkPal('#221c07', '#3a300b', '#eab308', '#f97316', '#fefce8', '#fde68a', '#d6c56f', '#2c2509', '#854d0e', True)
  else if N = 'lilac' then
      Result := MkPal('#faf5ff', '#f0e4ff', '#a855f7', '#ec4899', '#2e1065', '#5b21b6', '#7c6b9e', '#ffffff', '#e2cffb', False)
  else if N = 'mocha' then
      Result := MkPal('#1f1410', '#3a241b', '#c08552', '#f3d5b5', '#fff7ed', '#ead7c3', '#b99a7e', '#2a1b15', '#6b442e', True)
  else if N = 'emerald' then
      Result := MkPal('#022c22', '#064e3b', '#10b981', '#a3e635', '#ecfdf5', '#a7f3d0', '#6ee7b7', '#064e3b', '#047857', True)
  else if N = 'tangerine' then
      Result := MkPal('#fff7ed', '#ffead5', '#ea580c', '#f59e0b', '#331403', '#7c2d12', '#9a5b3a', '#ffffff', '#fdba74', False)
  else if N = 'pearl' then
      Result := MkPal('#fafafa', '#f1f1f4', '#64748b', '#94a3b8', '#111827', '#374151', '#6b7280', '#ffffff', '#e5e7eb', False)
  else if N = 'graphite' then
      Result := MkPal('#111214', '#232529', '#f43f5e', '#facc15', '#f4f4f5', '#d4d4d8', '#a1a1aa', '#1b1d21', '#3f4249', True)
  else if N = 'electric' then
      Result := MkPal('#060b2a', '#101f66', '#22d3ee', '#e879f9', '#f0f9ff', '#bae6fd', '#a5b4fc', '#0d1a50', '#4338ca', True)
  else if N = 'festival' then
      Result := MkPal('#3b0303', '#7f1d1d', '#facc15', '#fb923c', '#fffbeb', '#fde68a', '#fbbf24', '#5a0a0a', '#b91c1c', True)
  else if N = 'vapor' then
      Result := MkPal('#12052b', '#2d125c', '#f0abfc', '#22d3ee', '#fdf4ff', '#e9d5ff', '#c084fc', '#24104d', '#7e22ce', True)
  else if N = 'paperink' then
      Result := MkPal('#fbfaf5', '#f2efe2', '#1c1917', '#b91c1c', '#1c1917', '#44403c', '#78716c', '#ffffff', '#d6d3d1', False)
  else if N = 'nordic' then
      Result := MkPal('#f4f7fb', '#e4ecf5', '#335c81', '#5a8ab5', '#12263a', '#334e68', '#627d98', '#ffffff', '#bcccdc', False)
  else if N = 'blush' then
      Result := MkPal('#fff5f7', '#ffe3ea', '#e11d48', '#fb7185', '#3b0a15', '#881337', '#9f5f6d', '#ffffff', '#fecdd3', False)
  else if N = 'hdr' then
      Result := MkPal('#020617', '#0b1e3a', '#00e5ff', '#ff2d95', '#f8fafc', '#bae6fd', '#7dd3fc', '#0b1e3a', '#1d4ed8', True)
  else if N = 'imax' then
      Result := MkPal('#050505', '#111827', '#f59e0b', '#ef4444', '#fff7ed', '#fde68a', '#f59e0b', '#111827', '#78350f', True)
  else if N = 'quantum' then
      Result := MkPal('#020617', '#1e1b4b', '#818cf8', '#22d3ee', '#eef2ff', '#c7d2fe', '#a5b4fc', '#1e1b4b', '#4338ca', True)
  else if N = 'titan' then
      Result := MkPal('#0b1120', '#1f2937', '#facc15', '#e5e7eb', '#f9fafb', '#d1d5db', '#9ca3af', '#1f2937', '#854d0e', True)
  else if N = 'chrome' then
      Result := MkPal('#111827', '#374151', '#e5e7eb', '#38bdf8', '#f9fafb', '#d1d5db', '#9ca3af', '#1f2937', '#64748b', True)
  else if N = 'infrared' then
      Result := MkPal('#1a0505', '#3b0a0a', '#ff3b5c', '#ff8a00', '#fff1f2', '#fecdd3', '#fb7185', '#3b0a0a', '#9f1239', True)
  else if N = 'ultraviolet' then
      Result := MkPal('#10002b', '#240046', '#b388ff', '#00f5d4', '#f3e8ff', '#e9d5ff', '#c084fc', '#240046', '#7b2cbf', True)
  else if N = 'prism' then
      Result := MkPal('#0b1020', '#1e293b', '#ff6b6b', '#4ecdc4', '#ffffff', '#e2e8f0', '#94a3b8', '#1e293b', '#6366f1', True)
  else if N = 'skyline' then
      Result := MkPal('#0c1445', '#1e3a8a', '#60a5fa', '#f472b6', '#eff6ff', '#bfdbfe', '#93c5fd', '#1e3a8a', '#2563eb', True)
  else if N = 'reactor' then
      Result := MkPal('#06140f', '#0f3d2e', '#a3e635', '#06b6d4', '#ecfdf5', '#bbf7d0', '#86efac', '#0f3d2e', '#15803d', True)
  else if N = 'hyper' then
      Result := MkPal('#14051f', '#3a0d5c', '#f43f5e', '#22d3ee', '#fff1ff', '#f5d0fe', '#e879f9', '#3a0d5c', '#a21caf', True)
  else if N = 'vortex' then
      Result := MkPal('#001219', '#083344', '#00b4d8', '#ffd166', '#f0f9ff', '#caf0f8', '#90e0ef', '#083344', '#0e7490', True)
  else if N = 'luminous' then
      Result := MkPal('#0f0c29', '#302b63', '#ffd60a', '#ff6d00', '#ffffff', '#e0e0ff', '#b8b8d4', '#302b63', '#4f46e5', True)
  else if N = 'cinematic' then
      Result := MkPal('#0a0a0a', '#262626', '#e11d48', '#eab308', '#fafafa', '#d4d4d4', '#a3a3a3', '#262626', '#525252', True)
  else if N = 'noir' then
      Result := MkPal('#030303', '#141414', '#f5f5f5', '#ff4d4d', '#ffffff', '#d4d4d4', '#8a8a8a', '#141414', '#404040', True)
  else if N = 'prestige' then
      Result := MkPal('#1a1200', '#3d2b00', '#d4af37', '#f7e7ce', '#fffaf0', '#f3e5c3', '#c9a86a', '#3d2b00', '#8b6914', True)
  else if N = 'stealth' then
      Result := MkPal('#050709', '#14181f', '#00ffa3', '#00c2ff', '#f0fdfa', '#a7f3d0', '#5eead4', '#14181f', '#134e4a', True)
  else if N = 'spectrum' then
      Result := MkPal('#111827', '#312e81', '#f97316', '#06b6d4', '#fff7ed', '#fed7aa', '#fdba74', '#312e81', '#f97316', True)
  else if N = 'neonwave' then
      Result := MkPal('#0d0221', '#261447', '#ff2a6d', '#05d9e8', '#fdf0ff', '#f7c6ff', '#d580ff', '#261447', '#7b2cbf', True)
  else if N = 'deepblue' then
      Result := MkPal('#010b1a', '#0b2a4a', '#00c2ff', '#7dd3fc', '#f0f9ff', '#bae6fd', '#7dd3fc', '#0b2a4a', '#0369a1', True)
  else if N = 'thunder' then
      Result := MkPal('#0f172a', '#334155', '#facc15', '#60a5fa', '#f8fafc', '#cbd5e1', '#94a3b8', '#334155', '#475569', True)
  else if N = 'magma' then
      Result := MkPal('#1c0505', '#4a1207', '#ff5e00', '#ffd000', '#fff7ed', '#fed7aa', '#fdba74', '#4a1207', '#9a3412', True)
  else if N = 'abyss' then
      Result := MkPal('#020a0f', '#052e3a', '#14e0c8', '#3b82f6', '#ecfeff', '#a5f3fc', '#67e8f9', '#052e3a', '#0e7490', True)
  else if N = 'polar' then
      Result := MkPal('#0b1220', '#1e3a5f', '#e0f2fe', '#7dd3fc', '#f8fafc', '#bae6fd', '#93c5fd', '#1e3a5f', '#3b82f6', True)
  else if N = 'agentblue' then
      Result := MkPal('#f0f7ff', '#dbeafe', '#2563eb', '#0ea5e9', '#0f172a', '#334155', '#64748b', '#ffffff', '#bfdbfe', False)
  else if N = 'agentmint' then
      Result := MkPal('#f0fdf9', '#d1fae5', '#059669', '#0891b2', '#064e3b', '#115e59', '#4b7f79', '#ffffff', '#a7f3d0', False)
  else if N = 'agentamber' then
      Result := MkPal('#fffbeb', '#fef3c7', '#d97706', '#ef4444', '#451a03', '#78350f', '#92400e', '#ffffff', '#fde68a', False)
  else if N = 'report' then
      Result := MkPal('#ffffff', '#f8fafc', '#1d4ed8', '#0f766e', '#0f172a', '#334155', '#64748b', '#f8fafc', '#e2e8f0', False)
  else if N = 'brief' then
      Result := MkPal('#f8fafc', '#eef2ff', '#4f46e5', '#06b6d4', '#1e1b4b', '#3730a3', '#6366f1', '#ffffff', '#c7d2fe', False)
  else if N = 'memo' then
      Result := MkPal('#fffdf5', '#fef9e7', '#b45309', '#be123c', '#292524', '#57534e', '#78716c', '#ffffff', '#e7e5e4', False)
  else if N = 'ledger' then
      Result := MkPal('#f7f7f5', '#e7e5e4', '#0f766e', '#1e40af', '#1c1917', '#44403c', '#78716c', '#ffffff', '#d6d3d1', False)
  else if N = 'digest' then
      Result := MkPal('#f5f7fa', '#e4e9f0', '#2563eb', '#7c3aed', '#111827', '#374151', '#6b7280', '#ffffff', '#d1d5db', False)
  else if N = 'canvas' then
      Result := MkPal('#fafaf9', '#f5f5f4', '#ea580c', '#0d9488', '#1c1917', '#44403c', '#78716c', '#ffffff', '#e7e5e4', False)
  else if N = 'snow' then
      Result := MkPal('#ffffff', '#f1f5f9', '#0284c7', '#6366f1', '#0f172a', '#475569', '#94a3b8', '#ffffff', '#e2e8f0', False)
  else if N = 'linen' then
      Result := MkPal('#faf6f0', '#f1e8db', '#9a3412', '#0f766e', '#2a1a12', '#57534e', '#8a7968', '#fffdf9', '#e7dacc', False)
  else if N = 'oat' then
      Result := MkPal('#fbf8f1', '#f3ead8', '#a16207', '#3f6212', '#292524', '#57534e', '#78716c', '#fffdf7', '#e5dbc5', False)
  else if N = 'sage' then
      Result := MkPal('#f4f8f2', '#e1eedd', '#3f6212', '#0f766e', '#1a2e05', '#365314', '#65764a', '#ffffff', '#cbd5b0', False)
  else if N = 'clay' then
      Result := MkPal('#fdf3ee', '#f6ded0', '#c2410c', '#9f1239', '#3b1a0c', '#7c2d12', '#9a5b3a', '#fffaf7', '#f1c9b7', False)
  else if N = 'slateblue' then
      Result := MkPal('#eef2f9', '#dbe4f0', '#334155', '#2563eb', '#0f172a', '#334155', '#64748b', '#ffffff', '#cbd5e1', False)
  else if N = 'tealbright' then
      Result := MkPal('#effcfc', '#cffafe', '#0d9488', '#0284c7', '#083344', '#155e75', '#0e7490', '#ffffff', '#a5f3fc', False)
  else if N = 'amberlight' then
      Result := MkPal('#fff8e6', '#ffedc2', '#ca8a04', '#dc2626', '#422006', '#713f12', '#a16207', '#fffdf5', '#fde68a', False)
  else if N = 'rose' then
      Result := MkPal('#fff1f4', '#ffe0e8', '#be123c', '#7c3aed', '#4c0519', '#881337', '#9f5f6d', '#ffffff', '#fecdd3', False)
  else if N = 'grape' then
      Result := MkPal('#f6f1ff', '#e9dcff', '#7c3aed', '#db2777', '#2e1065', '#4c1d95', '#6d28d9', '#ffffff', '#ddd6fe', False)
  else if N = 'fresh' then
      Result := MkPal('#f0fdf4', '#dcfce7', '#16a34a', '#0ea5e9', '#052e16', '#166534', '#4d7c0f', '#ffffff', '#bbf7d0', False)
  else if N = 'meadow' then
      Result := MkPal('#f7fee7', '#ecfccb', '#65a30d', '#0d9488', '#1a2e05', '#3f6212', '#4d7c0f', '#ffffff', '#d9f99d', False)
  else if N = 'harbor' then
      Result := MkPal('#eff6ff', '#dbeafe', '#0369a1', '#0f766e', '#0c4a6e', '#075985', '#64748b', '#ffffff', '#bae6fd', False)
  else if N = 'cloud' then
      Result := MkPal('#f8fafc', '#e2e8f0', '#475569', '#0284c7', '#0f172a', '#334155', '#64748b', '#ffffff', '#cbd5e1', False)
  else if N = 'sunbeam' then
      Result := MkPal('#fffbeb', '#fff3c4', '#f59e0b', '#f97316', '#422006', '#854d0e', '#b45309', '#fffdf5', '#fde68a', False)
  else if N = 'medcare' then
      Result := MkPal('#f0fdfa', '#ccfbf1', '#0d9488', '#2563eb', '#083344', '#115e59', '#4b7f79', '#ffffff', '#99f6e4', False)
  else if N = 'campus' then
      Result := MkPal('#f0f7ff', '#dbeafe', '#2563eb', '#f59e0b', '#0f172a', '#334155', '#64748b', '#ffffff', '#bfdbfe', False)
  else if N = 'estate' then
      Result := MkPal('#1c1917', '#292524', '#d4af37', '#38bdf8', '#fffaf0', '#e7e5e4', '#a8a29e', '#292524', '#6b4f35', True)
  else if N = 'builder' then
      Result := MkPal('#1a1206', '#3b2608', '#f59e0b', '#facc15', '#fffbeb', '#fde68a', '#d6b26b', '#331f07', '#92400e', True)
  else if N = 'factory' then
      Result := MkPal('#0b1220', '#1e293b', '#60a5fa', '#94a3b8', '#f8fafc', '#cbd5e1', '#94a3b8', '#1e293b', '#475569', True)
  else if N = 'auto' then
      Result := MkPal('#111214', '#232529', '#ef4444', '#facc15', '#fafafa', '#d4d4d8', '#a1a1aa', '#1b1d21', '#52525b', True)
  else if N = 'foodwarm' then
      Result := MkPal('#2a1208', '#451a0c', '#fb923c', '#f59e0b', '#fff7ed', '#fed7aa', '#d6a77a', '#3d180b', '#9a3412', True)
  else if N = 'hotel' then
      Result := MkPal('#1a1714', '#2c241d', '#d6b28a', '#38bdf8', '#fdf6ec', '#e7d3b7', '#c8ad8c', '#2e2117', '#6b4f35', True)
  else if N = 'travel' then
      Result := MkPal('#042f2e', '#115e59', '#2dd4bf', '#fbbf24', '#f0fdfa', '#99f6e4', '#5eead4', '#0f3f3c', '#0d9488', True)
  else if N = 'shop' then
      Result := MkPal('#fff1f2', '#ffe4e6', '#e11d48', '#f97316', '#4c0519', '#881337', '#9f5f6d', '#ffffff', '#fecdd3', False)
  else if N = 'financegreen' then
      Result := MkPal('#052e22', '#064e3b', '#10b981', '#fbbf24', '#ecfdf5', '#a7f3d0', '#6ee7b7', '#064e3b', '#047857', True)
  else if N = 'legalnavy' then
      Result := MkPal('#0b1f3a', '#13315c', '#d4af37', '#93c5fd', '#f0f9ff', '#bfdbfe', '#93c5fd', '#0f2b50', '#3b82f6', True)
  else if N = 'govred' then
      Result := MkPal('#fff7ed', '#ffedd5', '#b91c1c', '#d97706', '#431407', '#7c2d12', '#9a5b3a', '#ffffff', '#fdba74', False)
  else if N = 'agrigreen' then
      Result := MkPal('#f7fee7', '#ecfccb', '#4d7c0f', '#f59e0b', '#1a2e05', '#3f6212', '#65764a', '#ffffff', '#bef264', False)
  else if N = 'logistics' then
      Result := MkPal('#0f172a', '#1e293b', '#fb923c', '#38bdf8', '#f8fafc', '#cbd5e1', '#94a3b8', '#1e293b', '#475569', True)
  else if N = 'ainex' then
      Result := MkPal('#090d26', '#1a1450', '#a78bfa', '#22d3ee', '#f5f3ff', '#ddd6fe', '#a5b4fc', '#15103a', '#4f46e5', True)
  else if N = 'energygreen' then
      Result := MkPal('#03251d', '#064e3b', '#a3e635', '#fbbf24', '#ecfdf5', '#bbf7d0', '#86efac', '#064e3b', '#15803d', True)
  else if N = 'chemical' then
      Result := MkPal('#0c1f24', '#143b42', '#22d3ee', '#fb923c', '#ecfeff', '#a5f3fc', '#67e8f9', '#103338', '#0e7490', True)
  else if N = 'fashion' then
      Result := MkPal('#fdf2f8', '#fce7f3', '#111827', '#ec4899', '#111827', '#374151', '#6b7280', '#ffffff', '#fbcfe8', False)
  else if N = 'beautyrose' then
      Result := MkPal('#fff1f5', '#ffe4ec', '#be123c', '#d4af37', '#4c0519', '#881337', '#9f5f6d', '#ffffff', '#fecdd3', False)
  else if N = 'media' then
      Result := MkPal('#0c0a09', '#1c1917', '#f59e0b', '#e11d48', '#fafaf9', '#d6d3d1', '#a8a29e', '#1c1917', '#57534e', True)
  else if N = 'sport' then
      Result := MkPal('#052e16', '#14532d', '#a3e635', '#22d3ee', '#f7fee7', '#d9f99d', '#bef264', '#14532d', '#4d7c0f', True)
  else if N = 'pet' then
      Result := MkPal('#fffaf0', '#ffedd5', '#f97316', '#14b8a6', '#431407', '#7c2d12', '#9a5b3a', '#ffffff', '#fed7aa', False)
  else if N = 'nonprofit' then
      Result := MkPal('#f0fdf4', '#dcfce7', '#16a34a', '#0ea5e9', '#052e16', '#166534', '#4d7c0f', '#ffffff', '#bbf7d0', False)
  else
      Result := MkPal('#0f172a', '#1e293b', '#38bdf8', '#a855f7', '#f8fafc', '#cbd5e1', '#94a3b8', '#1e293b', '#334155', True);
end;

function ImPaletteNames: string;
begin
  Result := 'dark, ocean, sunset, forest, candy, mono, gold, cyber, pastel, crimson, mint, ink, sand, lavender, plum, aurora, synthwave, ember, glacier, volcano, midnightblue, coral, sky, lime, peach, nebula, coffee, steel, toxic, hologram, solar, ice, magenta, teal, indigo, rosewood, bamboo, safari, porcelain, blueprint, arcade, dusk, dawn, ivory, obsidian, neonlime, matcha, terracotta, cobalt, burgundy, seafoam, mustard, lilac, mocha, emerald, tangerine, pearl, graphite, electric, festival, vapor, paperink, nordic, blush, hdr, imax, quantum, titan, chrome, infrared, ultraviolet, prism, skyline, reactor, hyper, vortex, luminous, cinematic, noir, prestige, stealth, spectrum, neonwave, deepblue, thunder, magma, abyss, polar, agentblue, agentmint, agentamber, report, brief, memo, ledger, digest, canvas, snow, linen, oat, sage, clay, slateblue, tealbright, amberlight, rose, grape, fresh, meadow, harbor, cloud, sunbeam, medcare, campus, estate, builder, factory, auto, foodwarm, hotel, travel, shop, financegreen, legalnavy, govred, agrigreen, logistics, ainex, energygreen, chemical, fashion, beautyrose, media, sport, pet, nonprofit';
end;

{ --------------------------------------------------------------------------- }
{ style registry                                                               }
{ --------------------------------------------------------------------------- }

type
  TImStyleRec = record
    Name: string;
    Alias: string;
    Category: string;   { text | photo | layer | data | hd | wide | story | skin }
    Fields: string;     { comma separated data slots used by the studio form }
    DefW, DefH: Integer; { 0 = classic 1200x630 default }
    Scene: string;       { human-friendly scenario description }
  end;

const
  StyleCount = 109;
  Styles: array [0 .. StyleCount - 1] of TImStyleRec = (
    (Name: 'hero'; Alias: 'gradient'; Category: 'text'; Fields: 'tag,title,subtitle,number,author,footer'),
    (Name: 'blog'; Alias: 'cover,og'; Category: 'photo'; Fields: 'tag,title,subtitle,body,image,author,footer'),
    (Name: 'minimal'; Alias: 'light,clean'; Category: 'text'; Fields: 'tag,title,subtitle,body,author,footer'),
    (Name: 'quote'; Alias: 'quote-card'; Category: 'text'; Fields: 'tag,quote,title,author,date'),
    (Name: 'stat'; Alias: 'number'; Category: 'text'; Fields: 'tag,number,title,subtitle,author,footer'),
    (Name: 'magazine'; Alias: 'editorial'; Category: 'text'; Fields: 'tag,title,subtitle,body,date,number,footer'),
    (Name: 'product'; Alias: 'feature'; Category: 'photo'; Fields: 'tag,title,subtitle,number,image,footer'),
    (Name: 'event'; Alias: 'poster'; Category: 'photo'; Fields: 'tag,title,subtitle,date,author,footer,image'),
    (Name: 'social'; Alias: 'tip'; Category: 'text'; Fields: 'tag,title,body,author'),
    (Name: 'profile'; Alias: 'person'; Category: 'photo'; Fields: 'title,subtitle,body,avatar,author,footer'),
    (Name: 'terminal'; Alias: 'console'; Category: 'text'; Fields: 'title,body,tag,footer'),
    (Name: 'code'; Alias: 'snippet'; Category: 'text'; Fields: 'title,body,tag,footer'),
    (Name: 'newsletter'; Alias: 'mail'; Category: 'text'; Fields: 'tag,title,subtitle,body,date,author,footer'),
    (Name: 'changelog'; Alias: 'release'; Category: 'text'; Fields: 'tag,title,subtitle,body,date,number'),
    (Name: 'checklist'; Alias: 'todo'; Category: 'text'; Fields: 'tag,title,body,footer'),
    (Name: 'podcast'; Alias: 'wave'; Category: 'text'; Fields: 'tag,title,subtitle,author,number'),
    (Name: 'promo'; Alias: 'sale'; Category: 'text'; Fields: 'tag,title,number,subtitle,footer'),
    (Name: 'pricing'; Alias: 'plan'; Category: 'text'; Fields: 'tag,title,number,body,footer'),
    (Name: 'steps'; Alias: 'timeline'; Category: 'text'; Fields: 'tag,title,body,footer'),
    (Name: 'note'; Alias: 'sticky'; Category: 'text'; Fields: 'tag,title,body,author'),
    (Name: 'tweet'; Alias: 'xpost'; Category: 'text'; Fields: 'title,body,author,date,avatar'),
    (Name: 'art'; Alias: 'abstract'; Category: 'text'; Fields: 'title,subtitle,tag,author'),
    (Name: 'split'; Alias: 'duo'; Category: 'photo'; Fields: 'tag,title,subtitle,body,image,footer'),
    (Name: 'emblem'; Alias: 'badge'; Category: 'text'; Fields: 'tag,title,subtitle,number,footer'),
    (Name: 'video'; Alias: 'thumb'; Category: 'photo'; Fields: 'title,subtitle,image,author,footer'),
    (Name: 'launch'; Alias: 'release-hero'; Category: 'photo'; Fields: 'tag,title,subtitle,body,image,footer'),
    (Name: 'glass'; Alias: 'frost'; Category: 'photo'; Fields: 'tag,title,subtitle,image,footer'),
    (Name: 'banner'; Alias: 'strip'; Category: 'photo'; Fields: 'tag,title,subtitle,image,footer'),
    (Name: 'end'; Alias: 'thanks'; Category: 'text'; Fields: 'title,subtitle,author,footer'),
    { ---- typographic / pure-text additions ---- }
    (Name: 'editorial'; Alias: 'paper'; Category: 'text'; Fields: 'tag,title,subtitle,body,date,author,footer'),
    (Name: 'manifesto'; Alias: 'declaration'; Category: 'text'; Fields: 'tag,title,subtitle,body,footer'),
    (Name: 'spotlight'; Alias: 'focus'; Category: 'text'; Fields: 'tag,title,subtitle,footer'),
    (Name: 'type-wall'; Alias: 'typewall,ghost'; Category: 'text'; Fields: 'tag,title,subtitle,author'),
    (Name: 'metric'; Alias: 'kpi'; Category: 'text'; Fields: 'tag,number,title,subtitle,body,footer'),
    (Name: 'agenda'; Alias: 'list'; Category: 'text'; Fields: 'tag,title,body,footer'),
    (Name: 'testimonial'; Alias: 'review'; Category: 'text'; Fields: 'tag,quote,body,title,author,date,avatar'),
    (Name: 'coupon'; Alias: 'voucher'; Category: 'text'; Fields: 'tag,title,subtitle,number,footer'),
    (Name: 'announce'; Alias: 'notice'; Category: 'text'; Fields: 'tag,title,subtitle,body,footer'),
    (Name: 'gradient-quote'; Alias: 'aura'; Category: 'text'; Fields: 'quote,title,author,tag'),
    (Name: 'mono'; Alias: 'brutal'; Category: 'text'; Fields: 'tag,title,subtitle,number,footer'),
    (Name: 'sticker'; Alias: 'label'; Category: 'text'; Fields: 'tag,title,subtitle,author'),
    (Name: 'summary'; Alias: 'recap'; Category: 'text'; Fields: 'tag,title,body,footer'),
    (Name: 'timeline'; Alias: 'roadmap'; Category: 'text'; Fields: 'tag,title,body,footer'),
    { ---- photo-over-text additions ---- }
    (Name: 'photo-hero'; Alias: 'image-hero,cover-photo'; Category: 'photo'; Fields: 'tag,title,subtitle,image,author,footer'),
    (Name: 'photo-center'; Alias: 'center-photo'; Category: 'photo'; Fields: 'tag,title,subtitle,image,footer'),
    (Name: 'photo-top'; Alias: 'photo-top-text'; Category: 'photo'; Fields: 'tag,title,subtitle,body,image,footer'),
    (Name: 'photo-left'; Alias: 'image-left'; Category: 'photo'; Fields: 'tag,title,subtitle,body,image,author,footer'),
    (Name: 'photo-right'; Alias: 'image-right'; Category: 'photo'; Fields: 'tag,title,subtitle,body,image,author,footer'),
    (Name: 'photo-story'; Alias: 'story-photo'; Category: 'photo'; Fields: 'tag,title,subtitle,image,author,footer'),
    (Name: 'photo-card'; Alias: 'image-card'; Category: 'photo'; Fields: 'tag,title,subtitle,image,author,footer'),
    (Name: 'photo-frame'; Alias: 'polaroid'; Category: 'photo'; Fields: 'title,subtitle,image,date,author'),
    (Name: 'photo-tint'; Alias: 'duotone-card'; Category: 'photo'; Fields: 'tag,title,subtitle,image,footer'),
    (Name: 'photo-band'; Alias: 'diagonal'; Category: 'photo'; Fields: 'tag,title,subtitle,image,author,footer'),
    (Name: 'photo-split'; Alias: 'diptych'; Category: 'photo'; Fields: 'tag,title,subtitle,image,image2,number,footer'),
    (Name: 'photo-trio'; Alias: 'triptych'; Category: 'photo'; Fields: 'tag,title,subtitle,image,image2,avatar,footer'),
    (Name: 'photo-poster'; Alias: 'movie-poster'; Category: 'photo'; Fields: 'tag,title,subtitle,image,author,date,footer'),
    (Name: 'photo-overlay'; Alias: 'backdrop'; Category: 'photo'; Fields: 'tag,title,subtitle,image,image2,footer'),
    (Name: 'photo-badge'; Alias: 'avatar-card'; Category: 'photo'; Fields: 'tag,title,subtitle,avatar,image,footer'),
    (Name: 'photo-banner'; Alias: 'photo-bar'; Category: 'photo'; Fields: 'tag,title,subtitle,image,footer'),
    { ---- picture over picture additions ---- }
    (Name: 'stack'; Alias: 'photo-stack'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,author,footer'),
    (Name: 'layers'; Alias: 'double-exposure'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,footer'),
    (Name: 'duo'; Alias: 'pair'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,footer'),
    (Name: 'pop'; Alias: 'instant'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,author'),
    (Name: 'window'; Alias: 'pip'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,footer'),
    (Name: 'mirror'; Alias: 'reflect'; Category: 'layer'; Fields: 'tag,title,subtitle,image,footer'),
    (Name: 'cutout'; Alias: 'cut-out'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,footer'),
    (Name: 'prism'; Alias: 'spectrum'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,footer'),
    (Name: 'collage'; Alias: 'mosaic-photo'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,avatar,footer'),
    (Name: 'filmstrip'; Alias: 'film'; Category: 'layer'; Fields: 'tag,title,subtitle,image,image2,date,footer'),
    { ---- data-driven showcase additions (default 1600x900) ---- }
    (Name: 'data-dashboard'; Alias: 'dashboard,kpi-board'; Category: 'data'; Fields: 'tag,title,subtitle,body,author,footer'; DefW: 1600; DefH: 900; Scene: '数据看板 · 4 KPI 卡片 + 条形图（数据行：名称|数值|涨跌）'),
    (Name: 'data-ranking'; Alias: 'leaderboard,top-list'; Category: 'data'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1600; DefH: 900; Scene: '排行榜 · 名次/名称|数值/进度条'),
    (Name: 'data-compare'; Alias: 'comparison,versus'; Category: 'data'; Fields: 'tag,title,subtitle,body,author,footer'; DefW: 1600; DefH: 900; Scene: '双栏对比表（行：项目|方案A|方案B）'),
    (Name: 'data-matrix'; Alias: 'feature-matrix,spec-table'; Category: 'data'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1600; DefH: 900; Scene: '功能矩阵（首行表头：功能|基础|专业|旗舰）'),
    (Name: 'data-metrics'; Alias: 'metrics-grid,kpi-cards'; Category: 'data'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1600; DefH: 900; Scene: '四宫格指标卡（行：标签|数值|变化）'),
    (Name: 'data-progress'; Alias: 'progress,bars'; Category: 'data'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1600; DefH: 900; Scene: '进度条列表（行：名称|百分比）'),
    (Name: 'data-timeline'; Alias: 'milestones,roadmap-data'; Category: 'data'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1600; DefH: 900; Scene: '里程碑时间线（行：日期|标题|说明）'),
    (Name: 'data-report'; Alias: 'quarterly,analytics'; Category: 'data'; Fields: 'tag,title,subtitle,number,body,date,author,footer'; DefW: 1600; DefH: 900; Scene: '数据报告 · 大数字 + 柱状图 + 要点'),
    (Name: 'data-scoreboard'; Alias: 'score,results'; Category: 'data'; Fields: 'tag,title,subtitle,body,date,footer'; DefW: 1600; DefH: 900; Scene: '比分板（首两行：队名|比分）'),
    (Name: 'data-pricing'; Alias: 'plans,tiers'; Category: 'data'; Fields: 'tag,title,subtitle,body,number,footer'; DefW: 1600; DefH: 900; Scene: '三档价目卡（行：套餐|价格|说明）'),
    { ---- Full HD 1920x1080 showcase additions ---- }
    (Name: 'hd-keynote'; Alias: 'keynote-1080,title-1080'; Category: 'hd'; Fields: 'tag,title,subtitle,number,author,footer'; DefW: 1920; DefH: 1080; Scene: '1080P 主题演讲封面 · 巨型标题与编号'),
    (Name: 'hd-gallery'; Alias: 'gallery-1080,triptych-1080'; Category: 'hd'; Fields: 'tag,title,subtitle,image,image2,avatar,footer'; DefW: 1920; DefH: 1080; Scene: '1080P 三图画廊 · image/image2/avatar'),
    (Name: 'hd-split'; Alias: 'split-1080,image-split-1080'; Category: 'hd'; Fields: 'tag,title,subtitle,body,image,author,footer'; DefW: 1920; DefH: 1080; Scene: '1080P 左图右文 · 全出血摄影 + 要点'),
    (Name: 'hd-product'; Alias: 'product-1080,showcase-1080'; Category: 'hd'; Fields: 'tag,title,subtitle,number,body,image,footer'; DefW: 1920; DefH: 1080; Scene: '1080P 产品主视觉 · 大图 + 价格 + 卖点'),
    (Name: 'hd-event'; Alias: 'event-1080,poster-1080'; Category: 'hd'; Fields: 'tag,title,subtitle,date,author,image,footer'; DefW: 1920; DefH: 1080; Scene: '1080P 活动海报 · 顶部大图 + 日期'),
    (Name: 'hd-quote'; Alias: 'quote-1080,cinematic-quote'; Category: 'hd'; Fields: 'tag,quote,title,author,image'; DefW: 1920; DefH: 1080; Scene: '1080P 电影感金句 · 全屏图 + 大字'),
    (Name: 'hd-feature'; Alias: 'features-1080,three-up-1080'; Category: 'hd'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1920; DefH: 1080; Scene: '1080P 三栏特性卡（行：编号|标题|说明）'),
    (Name: 'hd-cta'; Alias: 'closing-1080,thanks-1080'; Category: 'hd'; Fields: 'title,subtitle,footer,author,tag'; DefW: 1920; DefH: 1080; Scene: '1080P 结束页/行动号召 · 居中大标题'),
    { ---- 720P deck additions (1280x720) ---- }
    (Name: 'wide-slide'; Alias: 'slide-720,deck-720'; Category: 'wide'; Fields: 'tag,title,subtitle,body,number,author,footer'; DefW: 1280; DefH: 720; Scene: '720P 演示幻灯片 · 标题 + 要点 + 页码'),
    (Name: 'wide-showcase'; Alias: 'showcase-720,image-right-720'; Category: 'wide'; Fields: 'tag,title,subtitle,body,image,footer'; DefW: 1280; DefH: 720; Scene: '720P 右图左文展示'),
    (Name: 'wide-stats'; Alias: 'stats-720,kpi-720'; Category: 'wide'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1280; DefH: 720; Scene: '720P 三指标概览（行：标签|数值）'),
    (Name: 'wide-agenda'; Alias: 'agenda-720,outline-720'; Category: 'wide'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1280; DefH: 720; Scene: '720P 议程/目录（每行一项）'),
    (Name: 'wide-compare'; Alias: 'versus-720,before-after'; Category: 'wide'; Fields: 'tag,title,subtitle,image,image2,author,footer'; DefW: 1280; DefH: 720; Scene: '720P 前后对比 · image vs image2'),
    (Name: 'wide-quote'; Alias: 'quote-720,pull-quote-720'; Category: 'wide'; Fields: 'tag,quote,title,author,image,footer'; DefW: 1280; DefH: 720; Scene: '720P 左图右引语'),
    (Name: 'wide-team'; Alias: 'team-720,profile-720'; Category: 'wide'; Fields: 'tag,title,subtitle,body,avatar,author,footer'; DefW: 1280; DefH: 720; Scene: '720P 人物介绍 · 头像 + 简介'),
    (Name: 'wide-poster'; Alias: 'promo-720,sale-720'; Category: 'wide'; Fields: 'tag,title,subtitle,number,image,footer'; DefW: 1280; DefH: 720; Scene: '720P 促销海报 · 巨型数字 + 配图'),
    { ---- vertical story additions (1080x1920) ---- }
    (Name: 'story-cover'; Alias: 'story-poster,vertical-cover'; Category: 'story'; Fields: 'tag,title,subtitle,image,author,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏封面 · 上方大图 + 下方标题'),
    (Name: 'story-quote'; Alias: 'quote-story,vertical-quote'; Category: 'story'; Fields: 'tag,quote,title,author'; DefW: 1080; DefH: 1920; Scene: '竖屏金句 · 居中大字 + 光晕'),
    (Name: 'story-steps'; Alias: 'steps-story,howto-story'; Category: 'story'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏步骤（行：步骤|标题|说明）'),
    (Name: 'story-stats'; Alias: 'stats-story,data-story'; Category: 'story'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏数据卡（行：指标|数值）'),
    (Name: 'story-product'; Alias: 'product-story,shop-story'; Category: 'story'; Fields: 'tag,title,subtitle,number,body,image,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏带货卡 · 商品图 + 价格 + 卖点'),
    (Name: 'story-profile'; Alias: 'profile-story,about-me'; Category: 'story'; Fields: 'tag,title,subtitle,body,avatar,author,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏人物卡 · 头像 + 角色 + 简介'),
    (Name: 'story-countdown'; Alias: 'countdown,launch-story'; Category: 'story'; Fields: 'tag,title,subtitle,number,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏倒计时/预告 · 巨型数字'),
    (Name: 'story-gallery'; Alias: 'gallery-story,vertical-gallery'; Category: 'story'; Fields: 'tag,title,subtitle,image,image2,footer'; DefW: 1080; DefH: 1920; Scene: '竖屏双图叠放 · 上下照片卡'),
    { ---- decorative skins (default 1600x900) ---- }
    (Name: 'skin-neon'; Alias: 'neon-frame,neon-skin'; Category: 'skin'; Fields: 'tag,title,subtitle,body,number,footer'; DefW: 1600; DefH: 900; Scene: '霓虹灯管边框皮肤'),
    (Name: 'skin-glass'; Alias: 'frosted-glass,glass-skin'; Category: 'skin'; Fields: 'tag,title,subtitle,body,image,footer'; DefW: 1600; DefH: 900; Scene: '磨砂玻璃悬浮面板皮肤'),
    (Name: 'skin-paper'; Alias: 'paper-cut,craft-skin'; Category: 'skin'; Fields: 'tag,title,subtitle,body,author,footer'; DefW: 1600; DefH: 900; Scene: '层叠剪纸/便签皮肤'),
    (Name: 'skin-brutal'; Alias: 'brutalist,swiss-skin'; Category: 'skin'; Fields: 'tag,title,subtitle,number,body,footer'; DefW: 1600; DefH: 900; Scene: '粗野主义色块与大字号皮肤'),
    (Name: 'skin-mesh'; Alias: 'mesh-gradient,aurora-skin'; Category: 'skin'; Fields: 'tag,title,subtitle,body,footer'; DefW: 1600; DefH: 900; Scene: '流体渐变网格皮肤'),
    (Name: 'skin-cinema'; Alias: 'film-frame,letterbox-skin'; Category: 'skin'; Fields: 'tag,title,subtitle,image,author,date,footer'; DefW: 1600; DefH: 900; Scene: '电影宽幅上下黑边皮肤')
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

function ImCardStyleCategory(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].Category
  else
      Result := '';
end;

function ImCardStyleCat(Idx: Integer): string;
begin
  Result := ImCardStyleCategory(Idx);
end;

function ImCardStyleDesc(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].Category + ' / ' + Styles[Idx].Name + ' (' + Styles[Idx].Fields + ')'
  else
      Result := '';
end;



function ImCardStyleFields(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].Fields
  else
      Result := '';
end;

function ImCardStyleDefaultW(Idx: Integer): Integer;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].DefW
  else
      Result := 0;
end;

function ImCardStyleDefaultH(Idx: Integer): Integer;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].DefH
  else
      Result := 0;
end;

function ImCardStyleScene(Idx: Integer): string;
begin
  if (Idx >= 0) and (Idx < Length(Styles)) then
      Result := Styles[Idx].Scene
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
  W, H, M, U, SZ, PY, PW, PH, TitleW: Single;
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
      Pill(S, M, PY, F.Tag, 22 * U, ImRGBA(255, 255, 255, 235), ImRGBA(15, 23, 42, 255), 0, PW, PH);
      PY := PY + 52 * U;
    end
    else
        PY := M + 10 * U;
  TitleW := W - M * 2;
  if F.Number <> '' then
    begin
      PW := S.TextW(F.Number, 64 * U);
      if PW + 24 * U < TitleW then
          TitleW := TitleW - PW - 24 * U;
    end;
  SZ := S.FitBlockSize(F.Title, TitleW, H * 0.42, 92 * U, 40 * U);
  S.DrawTextBlock(F.Title, M, PY + 20 * U, TitleW, SZ, SZ * 1.18, TxtC, 0, 1, True, 0.35);
  PY := PY + 20 * U + (Length(S.WrapLines(F.Title, SZ, TitleW))) * SZ * 1.18 + 10 * U;
  if F.Subtitle <> '' then
    begin
      S.DrawTextBlock(F.Subtitle, M, PY, TitleW, 30 * U, 42 * U, ImRGBA(255, 255, 255, 230), 0, 1);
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

{ --------------------------------------------------------------------------- }
{ v1.5 layout families: pure text, photo + text, picture over picture          }
{ --------------------------------------------------------------------------- }

function ImgFx(Gray, Bright, Contrast, Sat, Vignette, Blur: Single): TImImageFx;
begin
  Result := ImImageFxInit;
  Result.Brightness := 1 + Bright;
  Result.Contrast := 1 + Contrast;
  Result.Saturation := Max(0, (1 + Sat) * (1 - Gray));
  Result.Vignette := Vignette;
  Result.Blur := Blur;
end;

procedure PaintPhoto(S: TImSurface; const Path: string; X, Y, W, H, R: Single;
  const P: TImPalette; const Fx: TImImageFx; Blend: TImBlendMode = ibmNormal;
  Opacity: Single = 1; Seed: Integer = 0);
var
  C1, C2: TImRGBA;
  B1, B2: TImRGBA;
begin
  if (Path <> '') and FileExists(ImResolvePath(Path)) then
    begin
      if S.DrawImageEx(Path, X, Y, W, H, 'cover', R, False, Opacity, Blend, 0,
        ImRGBA(0, 0, 0, 0), False, 0.5, 0.5, Fx) then
          Exit;
    end;
  { Placeholder: a rich generated "photo" so styles look complete even
    before the user fills the image field. }
  if Seed mod 2 = 0 then
    begin
      B1 := P.Accent1; B2 := P.Accent2;
    end
  else
    begin
      B1 := P.Accent2; B2 := P.Accent1;
    end;
  C1 := ImWithAlpha(B1, Opacity);
  C2 := ImWithAlpha(B2, Opacity);
  S.RoundRect(X, Y, W, H, R, C1, C2, True, 135, 1, 0);
  S.Ellipse(X + W * 0.74, Y + H * 0.26, Min(W, H) * 0.30, Min(W, H) * 0.30,
    ImRGBA(255, 255, 255, 255), ImRGBA(255, 255, 255, 255), False, 0.13 * Opacity);
  S.Ellipse(X + W * 0.20, Y + H * 0.84, Min(W, H) * 0.34, Min(W, H) * 0.34,
    ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0.16 * Opacity);
  S.Stripes(X, Y + H * 0.55, W, H * 0.45, 26, 8, -32, ImRGBA(255, 255, 255, 255), 0.08 * Opacity);
  S.Line(X + W * 0.08, Y + H * 0.86, X + W * 0.62, Y + H * 0.86,
    ImRGBA(255, 255, 255, 255), 2, 0.25 * Opacity);
end;

function SecondImg(const F: TImCardFields): string;
begin
  if F.Image2 <> '' then
      Result := F.Image2
  else if F.Avatar <> '' then
      Result := F.Avatar
  else
      Result := F.Image;
end;

procedure ScrimBottom(S: TImSurface; W, H: Single; const C: TImRGBA; StartFrac: Single = 0.38; MaxOp: Single = 0.94);
begin
  S.RoundRect(0, H * StartFrac, W, H * (1 - StartFrac), 0,
    ImWithAlpha(C, 0.0), ImWithAlpha(C, MaxOp), True, 90, 1, 0);
end;

procedure ScrimLeft(S: TImSurface; W, H: Single; const C: TImRGBA; EndFrac: Single = 0.72; MaxOp: Single = 0.92);
begin
  S.RoundRect(0, 0, W * EndFrac, H, 0,
    ImWithAlpha(C, MaxOp), ImWithAlpha(C, 0.0), True, 0, 1, 0);
end;

procedure ScrimTop(S: TImSurface; W, H: Single; const C: TImRGBA; EndFrac: Single = 0.45; MaxOp: Single = 0.85);
begin
  S.RoundRect(0, 0, W, H * EndFrac, 0,
    ImWithAlpha(C, MaxOp), ImWithAlpha(C, 0.0), True, 90, 1, 0);
end;

function BodyItems(const Body: string): TImStringArray;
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
      if ImStartsWith(T, '- ') or ImStartsWith(T, '• ') then
          T := ImTrim(Copy(T, 3, Length(T)));
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := T;
    end;
end;

function ItemOr(const Items: TImStringArray; Idx: Integer; const Def: string): string;
begin
  if (Idx >= 0) and (Idx <= High(Items)) then
      Result := Items[Idx]
  else
      Result := Def;
end;

procedure FootBar(S: TImSurface; const F: TImCardFields; X, Y, W: Single; Size: Single;
  const C, LineC: TImRGBA);
begin
  if (F.Author = '') and (F.Footer = '') then
      Exit;
  S.Line(X, Y, X + W, Y, LineC, 1.2, 1);
  if F.Author <> '' then
      S.Text(F.Author, X, Y + Size * 0.55, Size, C, 1, 0);
  if F.Footer <> '' then
      S.Text(F.Footer, X + W, Y + Size * 0.55, Size, C, 0.82, 2);
end;

{ --------------------------------------------------------------------------- }
{ pure-text family                                                             }
{ --------------------------------------------------------------------------- }
procedure StyleTypoLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, M, U, SZ, Y, N, Cols: Single;
  Txt, Sub, Acc, Bg, Wht: TImRGBA;
  I: Integer;
  Items: TImStringArray;
  T, W1: string;
  R, X, CW, CH, CellW, RowY, CX: Single;
  Lines: TImStringArray;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.065;
  Txt := P.TextC;
  Sub := P.SubC;
  Acc := P.Accent1;
  Bg := P.Bg1;
  case Kind of
    0: { editorial }
      begin
        S.Clear(P.Bg2);
        S.RoundRect(0, 0, W, H, 0, P.Bg2, P.Bg1, True, 90, 1, 0);
        S.RoundRect(0, 0, W, 10 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
        S.Line(M, M + 36 * U, W - M, M + 36 * U, P.TextC, 2.5, 0.9);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M, M - 2 * U, 20 * U, P.Accent1, 1, 0);
        if F.Date <> '' then
            S.Text(F.Date, W - M, M - 2 * U, 20 * U, P.MutedC, 1, 2);
        SZ := S.FitBlockSize(F.Title, W * 0.74, H * 0.34, 78 * U, 34 * U);
        S.DrawTextBlock(F.Title, M, M + 72 * U, W * 0.74, SZ, SZ * 1.12, P.TextC, 0, 1, False, 0.25);
        Y := M + 72 * U + Length(S.WrapLines(F.Title, SZ, W * 0.74)) * SZ * 1.12 + 22 * U;
        S.RoundRect(M, Y, 120 * U, 6 * U, 3 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
        Y := Y + 28 * U;
        if F.Subtitle <> '' then
          begin
            S.DrawTextBlock(F.Subtitle, M, Y, W * 0.52, 28 * U, 40 * U, P.SubC, 0, 1, False, 0.25);
            Y := Y + 44 * U;
          end;
        if F.Body <> '' then
            S.DrawTextBlock(F.Body, M, Y, W * 0.54, 21 * U, 33 * U, P.MutedC, 0, 0.95, False, 0.25);
        if F.Number <> '' then
            S.Text(F.Number, W - M, H * 0.30, 150 * U, ImWithAlpha(P.Accent1, 0.90), 1, 2);
        FootBar(S, F, M, H - M - 26 * U, W - M * 2, 18 * U, P.SubC, ImWithAlpha(P.TextC, 0.25));
      end;
    1: { manifesto }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        S.RoundRect(0, 0, W * 0.04, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        S.RoundRect(W * 0.96, 0, W * 0.04, H, 0, P.Accent2, P.Accent1, True, 90, 0.6, 0);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M * 0.8, F.Tag, 22 * U, P.Accent1, P.Bg1, 1, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.42, 86 * U, 38 * U);
        Lines := S.WrapLines(F.Title, SZ, W * 0.72);
        Y := (H - Length(Lines) * SZ * 1.16) * 0.5 - 26 * U;
        S.DrawTextBlock(F.Title, W * 0.5, Y, W * 0.72, SZ, SZ * 1.16, P.TextC, 1, 1, True, 0.35);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, Y + Length(Lines) * SZ * 1.16 + 26 * U,
              W * 0.62, 26 * U, 38 * U, P.SubC, 1, 1);
        if F.Body <> '' then
            S.DrawTextBlock(F.Body, W * 0.5, H - M - 110 * U, W * 0.66, 20 * U, 31 * U, P.MutedC, 1, 0.92);
        FootBar(S, F, M + 40 * U, H - M - 20 * U, W - M * 2 - 80 * U, 18 * U, P.SubC, ImWithAlpha(P.TextC, 0.25));
      end;
    2: { spotlight }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg2, P.Bg1, True, 160, 1, 0);
        S.Ellipse(W * 0.5, H * 0.36, W * 0.30, W * 0.30, ImWithAlpha(P.Accent1, 0.28),
          ImWithAlpha(P.Accent2, 0.18), True, 0.85);
        S.Rings(W * 0.5, H * 0.38, W * 0.17, W * 0.07, 5, ImWithAlpha(P.TextC, 0.18), 1.6, 1);
        Y := H * 0.16;
        if F.Tag <> '' then
            Pill(S, W * 0.5, Y, F.Tag, 20 * U, ImWithAlpha(P.Accent1, 0.9), ImRGBA(255, 255, 255, 255), 1, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.70, H * 0.34, 86 * U, 38 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.34, W * 0.70, SZ, SZ * 1.12, ImRGBA(255, 255, 255, 255), 1, 1, True, 0.4);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.70, W * 0.62, 27 * U, 39 * U, P.SubC, 1, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, H - M - 18 * U, 20 * U, P.MutedC, 1, 1);
      end;
    3: { type-wall }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 120, 1, 0);
        T := UpperCase(F.Tag);
        if T = '' then
            T := 'IMLANG';
        SZ := H * 0.42;
        for I := 0 to 2 do
            S.Text(T + ' ' + T + ' ' + T, W * 0.5, H * 0.06 + I * H * 0.24, SZ,
              ImWithAlpha(P.TextC, 0.08), 1, 1);
        S.RoundRect(M, H * 0.44, 16 * U, H * 0.30, 8 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.66, H * 0.38, 90 * U, 40 * U);
        S.DrawTextBlock(F.Title, M + 44 * U, H * 0.40, W * 0.66, SZ, SZ * 1.12,
          ImRGBA(255, 255, 255, 255), 0, 1, True, 0.42);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M + 44 * U, H * 0.75, W * 0.56, 25 * U, 36 * U, P.SubC, 0, 1);
        if F.Author <> '' then
            S.Text(F.Author, W - M, H - M - 18 * U, 19 * U, P.MutedC, 1, 2);
      end;
    4: { metric }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        S.Grid(0, 0, W, H, 46 * U, ImWithAlpha(P.TextC, 1), 1, 0.035);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 20 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := 170 * U;
        T := F.Number;
        if T = '' then
            T := '42%';
        S.FitBlockSize(T, W * 0.5, H * 0.48, SZ, 60 * U);
        SZ := S.FitBlockSize(T, W * 0.5, H * 0.44, 170 * U, 60 * U);
        S.Text(T, M, H * 0.28, SZ, P.Accent1, 1, 0, True, 0.35, 2 * U, 4 * U);
        S.RoundRect(M, H * 0.68, W * 0.38, 12 * U, 6 * U, ImWithAlpha(P.TextC, 0.14), ImWithAlpha(P.TextC, 0.14), False, 0, 1, 0);
        S.RoundRect(M, H * 0.68, W * 0.26, 12 * U, 6 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
        S.DrawTextBlock(F.Title, W * 0.56, H * 0.28, W * 0.37, 46 * U, 58 * U, P.TextC, 0, 1, True, 0.3);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.56, H * 0.47, W * 0.37, 22 * U, 33 * U, P.SubC, 0, 1);
        if F.Body <> '' then
            S.DrawTextBlock(F.Body, M, H * 0.78, W * 0.54, 18 * U, 28 * U, P.MutedC, 0, 0.9);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 14 * U, 18 * U, P.MutedC, 1, 2);
      end;
    5: { agenda }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M, M, 20 * U, P.Accent1, 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.64, H * 0.23, 62 * U, 32 * U);
        S.DrawTextBlock(F.Title, M, M + 34 * U, W * 0.64, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.3);
        Items := BodyItems(F.Body);
        if Length(Items) = 0 then
          begin
            SetLength(Items, 4);
            Items[0] := 'Discover the language';
            Items[1] := 'Design with styles';
            Items[2] := 'Blend and filter images';
            Items[3] := 'Export & automate';
          end;
        S.RoundRect(W * 0.72, M + 20 * U, 3 * U, H - M * 2 - 40 * U, 1.5 * U,
          ImWithAlpha(P.Accent1, 0.9), ImWithAlpha(P.Accent2, 0.2), True, 90, 1, 0);
        Y := M + 34 * U + Length(S.WrapLines(F.Title, SZ, W * 0.64)) * SZ * 1.14 + 34 * U;
        N := Min(Length(Items), 5);
        for I := 0 to Round(N) - 1 do
          begin
            CellW := Min(44 * U, (H - Y - M) / Max(1, N) * 0.62);
            S.Ellipse(M + CellW * 0.5, Y + 18 * U, CellW * 0.5, CellW * 0.5,
              P.Accent1, P.Accent2, True, 1);
            S.Text(Format('%.2d', [I + 1]), M + CellW * 0.5, Y + 18 * U - 10 * U, 17 * U, P.Bg1, 1, 1);
            S.Text(Items[I], M + CellW + 16 * U, Y + 5 * U, 22 * U, P.SubC, 1, 0);
            Y := Y + CellW * 0.5 + 26 * U + 16 * U;
            if Y > H - M - 30 * U then
                Break;
          end;
        if F.Footer <> '' then
            S.Text(F.Footer, M, H - M - 18 * U, 18 * U, P.MutedC, 1, 0);
      end;
    6: { testimonial }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg2, P.Bg1, True, 90, 1, 0);
        S.Text(#$E2#$80#$9C, M - 10 * U, M - 24 * U, 190 * U, ImWithAlpha(P.Accent1, 0.85), 1, 0);
        T := F.Quote;
        if T = '' then
            T := F.Body;
        if T = '' then
            T := F.Title;
        SZ := S.FitBlockSize(T, W * 0.72, H * 0.40, 44 * U, 24 * U);
        S.DrawTextBlock(T, M + 12 * U, H * 0.27, W * 0.72, SZ, SZ * 1.36, P.TextC, 0, 1, False, 0.3);
        Y := H - M - 92 * U;
        if F.Avatar <> '' then
            PaintPhoto(S, F.Avatar, M, Y, 68 * U, 68 * U, 34 * U, P, ImgFx(0, 0, 0, 0, 0, 0), ibmNormal, 1, 1)
        else
          begin
            S.Ellipse(M + 34 * U, Y + 34 * U, 34 * U, 34 * U, P.Accent1, P.Accent2, True, 1);
            S.Text(Copy(F.Author, 1, 1), M + 34 * U, Y + 16 * U, 30 * U, P.Bg1, 1, 1);
          end;
        if F.Author <> '' then
            S.Text(F.Author, M + 86 * U, Y + 10 * U, 24 * U, P.TextC, 1, 0);
        if F.Date <> '' then
            S.Text(F.Date, M + 86 * U, Y + 44 * U, 18 * U, P.MutedC, 1, 0);
        if F.Tag <> '' then
            Pill(S, W - M, Y + 16 * U, F.Tag, 19 * U, P.Accent1, P.Bg1, 2, R, CH);
      end;
    7: { coupon }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        S.RoundRect(M, M, W - M * 2, H - M * 2, 32 * U, ImWithAlpha(P.CardC, 0.96),
          ImWithAlpha(P.CardC, 0.96), False, 0, 1, 0);
        X := M;
        S.RoundRect(X, M + 26 * U, W * 0.30, H - M * 2 - 52 * U, 26 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
        T := F.Number;
        if T = '' then T := '50%';
        SZ := S.FitBlockSize(T, W * 0.24, H * 0.24, 82 * U, 40 * U);
        S.Text(T, M + W * 0.15, H * 0.34, SZ, Wht, 1, 1, True, 0.4);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M + W * 0.15, H * 0.62, 18 * U, ImWithAlpha(Wht, 0.9), 1, 1);
        CX := M + W * 0.30;
        I := 0;
        while I * 26 * U < H - M * 2 + 10 * U do
          begin
            S.Ellipse(CX, M + I * 28 * U + 14 * U, 8 * U, 8 * U, P.Bg1, P.Bg1, False, 1);
            Inc(I);
          end;
        SZ := S.FitBlockSize(F.Title, W * 0.44, H * 0.26, 52 * U, 26 * U);
        S.DrawTextBlock(F.Title, CX + 40 * U, M + 58 * U, W * 0.44, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.25);
        Y := M + 58 * U + Length(S.WrapLines(F.Title, SZ, W * 0.44)) * SZ * 1.12 + 18 * U;
        if F.Subtitle <> '' then
          begin
            S.DrawTextBlock(F.Subtitle, CX + 40 * U, Y, W * 0.44, 22 * U, 33 * U, P.SubC, 0, 1);
            Y := Y + 52 * U;
          end;
        if F.Footer <> '' then
          begin
            S.RoundRect(CX + 40 * U, H - M - 66 * U, W * 0.34, 40 * U, 20 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(F.Footer, CX + 40 * U + W * 0.17, H - M - 57 * U, 18 * U, Wht, 1, 1);
          end;
      end;
    8: { announce }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        S.Ellipse(W * 0.92, H * 0.12, W * 0.20, W * 0.20, ImWithAlpha(P.Accent1, 0.35),
          ImWithAlpha(P.Accent2, 0.15), True, 1);
        S.Ellipse(W * 0.06, H * 0.92, W * 0.18, W * 0.18, ImWithAlpha(P.Accent2, 0.25),
          ImWithAlpha(P.Accent1, 0.08), True, 1);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M, F.Tag, 21 * U, P.Accent1, P.Bg1, 1, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.30, 76 * U, 34 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.28, W * 0.72, SZ, SZ * 1.12, P.TextC, 1, 1, True, 0.35);
        S.RoundRect(W * 0.5 - W * 0.09, H * 0.58, W * 0.18, 8 * U, 4 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.63, W * 0.62, 26 * U, 38 * U, P.SubC, 1, 1);
        if F.Body <> '' then
            S.DrawTextBlock(F.Body, W * 0.5, H * 0.76, W * 0.56, 18 * U, 28 * U, P.MutedC, 1, 0.9);
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, H - M - 14 * U, 18 * U, P.Accent1, 1, 1);
      end;
    9: { gradient-quote }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg2, P.Bg1, True, 160, 1, 0);
        S.Ellipse(W * 0.16, H * 0.20, W * 0.28, W * 0.28, ImWithAlpha(P.Accent1, 0.55),
          ImWithAlpha(P.Accent2, 0.0), True, 1);
        S.Ellipse(W * 0.86, H * 0.82, W * 0.34, W * 0.34, ImWithAlpha(P.Accent2, 0.50),
          ImWithAlpha(P.Accent1, 0.0), True, 1);
        S.Ellipse(W * 0.60, H * 0.16, W * 0.16, W * 0.16, ImWithAlpha(P.Accent2, 0.35),
          ImWithAlpha(P.Accent2, 0.0), True, 1);
        T := F.Quote;
        if T = '' then
            T := F.Body;
        if T = '' then
            T := F.Title;
        if T = '' then
            T := 'Design is intelligence made visible.';
        SZ := S.FitBlockSize(T, W * 0.68, H * 0.40, 62 * U, 30 * U);
        S.DrawTextBlock(T, W * 0.5, H * 0.26, W * 0.68, SZ, SZ * 1.24,
          ImRGBA(255, 255, 255, 255), 1, 1, True, 0.5);
        S.RoundRect(W * 0.5 - 36 * U, H * 0.68, 72 * U, 6 * U, 3 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
        if F.Author <> '' then
            S.Text(F.Author, W * 0.5, H * 0.73, 23 * U, P.TextC, 1, 1);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), W * 0.5, H * 0.80, 17 * U, P.SubC, 0.85, 1);
      end;
    10: { mono }
      begin
        S.Clear(ImRGBA(10, 10, 10, 255));
        S.Grid(0, 0, W, H, 40 * U, ImRGBA(255, 255, 255, 255), 1, 0.07);
        S.RoundRect(0, 0, W, H, 0, ImRGBA(255, 255, 255, 255), ImRGBA(255, 255, 255, 255), False, 0, 0.02, 0);
        T := F.Number;
        if T = '' then
            T := '01';
        S.Text(T, W * 0.94, H * 0.10, 250 * U, ImWithAlpha(ImRGBA(255, 255, 255, 255), 0.10), 1, 2);
        S.RoundRect(M, M, W * 0.24, 44 * U, 0, ImRGBA(255, 255, 255, 255), ImRGBA(255, 255, 255, 255), False, 0, 1, 0);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M + 14 * U, M + 10 * U, 19 * U, ImRGBA(10, 10, 10, 255), 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.40, 82 * U, 36 * U);
        S.DrawTextBlock(F.Title, M, H * 0.30, W * 0.72, SZ, SZ * 1.10,
          ImRGBA(255, 255, 255, 255), 0, 1, False, 0.4);
        S.Line(M, H * 0.76, W - M, H * 0.76, ImRGBA(255, 255, 255, 255), 2, 0.9);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.79, W * 0.58, 22 * U, 32 * U, ImRGBA(212, 212, 212, 255), 0, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 14 * U, 18 * U, ImRGBA(163, 163, 163, 255), 1, 2);
      end;
    11: { sticker }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Accent1, P.Accent2, True, 135, 1, 0);
        S.Stripes(0, 0, W, H, 44, 12, -30, ImRGBA(255, 255, 255, 255), 0.10);
        S.RoundRect(W * 0.13, H * 0.16, W * 0.74, H * 0.68, 44 * U, ImRGBA(255, 255, 255, 255),
          ImRGBA(250, 250, 250, 255), False, 0, 1, -4);
        S.Ellipse(W * 0.20, H * 0.24, 26 * U, 26 * U, P.Accent1, P.Accent1, False, 1);
        S.Star(W * 0.84, H * 0.80, 30 * U, 13 * U, 5, -12, P.Accent2, 0.9);
        SZ := S.FitBlockSize(F.Title, W * 0.58, H * 0.30, 78 * U, 34 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.36, W * 0.58, SZ, SZ * 1.08, P.Bg1, 1, 1, False, 0.2);
        if F.Tag <> '' then
            Pill(S, W * 0.5, H * 0.25, UpperCase(F.Tag), 19 * U, P.Accent1, ImRGBA(255, 255, 255, 255), 1, R, CH);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.66, W * 0.56, 22 * U, 32 * U, P.SubC, 1, 1);
        if F.Author <> '' then
            S.Text(F.Author, W * 0.5, H * 0.88, 18 * U, ImRGBA(255, 255, 255, 255), 1, 1);
      end;
    12: { summary }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M, M, 19 * U, P.Accent1, 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.68, H * 0.20, 58 * U, 30 * U);
        S.DrawTextBlock(F.Title, M, M + 30 * U, W * 0.68, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        Items := BodyItems(F.Body);
        if Length(Items) = 0 then
          begin
            SetLength(Items, 3);
            Items[0] := 'Read the language';
            Items[1] := 'Compose styles';
            Items[2] := 'Ship the image';
          end;
        N := Min(3, Length(Items));
        CellW := (W - M * 2 - 18 * U * (N - 1)) / N;
        RowY := H * 0.46;
        CH := H - RowY - M;
        for I := 0 to Round(N) - 1 do
          begin
            X := M + I * (CellW + 18 * U);
            S.RoundRect(X, RowY + 10 * U, CellW, CH, 22 * U, ImRGBA(0, 0, 0, 255),
              ImRGBA(0, 0, 0, 255), False, 0, 0.25, 0);
            S.RoundRect(X, RowY, CellW, CH, 22 * U, P.CardC, P.CardC, False, 0, 1, 0);
            S.RoundRect(X + 20 * U, RowY + 20 * U, CellW - 40 * U, 6 * U, 3 * U,
              P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(Format('%.2d', [I + 1]), X + 20 * U, RowY + 42 * U, 34 * U, P.Accent1, 1, 0);
            S.DrawTextBlock(Items[I], X + 20 * U, RowY + 96 * U, CellW - 40 * U, 21 * U, 31 * U, P.SubC, 0, 1);
            S.RoundRect(X + 52 * U, RowY + CH - 16 * U, 54 * U, 6 * U, 3 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
          end;
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - 30 * U, 17 * U, P.MutedC, 1, 2);
      end;
    13: { timeline }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 120, 1, 0);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 19 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.70, H * 0.22, 60 * U, 30 * U);
        S.DrawTextBlock(F.Title, M, M + 44 * U, W * 0.70, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        Items := BodyItems(F.Body);
        if Length(Items) = 0 then
          begin
            SetLength(Items, 4);
            Items[0] := '2023 - idea';
            Items[1] := '2024 - prototype';
            Items[2] := '2025 - open source';
            Items[3] := '2026 - studio';
          end;
        N := Min(4, Length(Items));
        X := M + 40 * U;
        RowY := H * 0.38;
        CH := (H - RowY - M) / N;
        S.Line(X, RowY, X, RowY + N * CH - CH * 0.4, ImWithAlpha(P.Accent1, 0.85), 3, 1);
        for I := 0 to Round(N) - 1 do
          begin
            Y := RowY + I * CH + 12 * U;
            S.Ellipse(X, Y, 13 * U, 13 * U, P.Accent1, P.Accent2, True, 1);
            S.Ellipse(X, Y, 5 * U, 5 * U, P.Bg1, P.Bg1, False, 1);
            S.Text(Items[I], X + 28 * U, Y - 12 * U, 23 * U, P.SubC, 1, 0);
          end;
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 14 * U, 18 * U, P.MutedC, 1, 2);
      end;
  end;
end;

{ --------------------------------------------------------------------------- }
{ photo + text family                                                          }
{ --------------------------------------------------------------------------- }
procedure StylePhotoLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, M, U, SZ, Y, PW, PH, X, IW, IH, IX, IY, CW, CH: Single;
  Wht, Bg: TImRGBA;
  Fx: TImImageFx;
  ImgPath, Img2, T: string;
  R: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  Wht := ImRGBA(255, 255, 255, 255);
  Bg := P.Bg1;
  Fx := ImgFx(0, 0, 0.04, 0, 0, 0);
  ImgPath := F.Image;
  Img2 := SecondImg(F);
  case Kind of
    0: { photo-hero }
      begin
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.05, 0.05, 0, 0), ibmNormal, 1, 0);
        ScrimBottom(S, W, H, P.Bg1, 0.30, 0.95);
        ScrimTop(S, W, H, P.Bg1, 0.34, 0.55);
        S.RoundRect(0, 0, W, 8 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 21 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.64, H * 0.34, 84 * U, 38 * U);
        Y := H - M - 34 * U - SZ * 0.30;
        if F.Subtitle <> '' then
          begin
            S.DrawTextBlock(F.Subtitle, M, H - M - 74 * U, W * 0.54, 25 * U, 36 * U, ImRGBA(255, 255, 255, 230), 0, 1);
            Y := H - M - 118 * U - Length(S.WrapLines(F.Title, SZ, W * 0.64)) * SZ * 1.12;
          end
        else
            Y := H - M - 70 * U - Length(S.WrapLines(F.Title, SZ, W * 0.64)) * SZ * 1.12;
        if Y < M + 90 * U then Y := M + 90 * U;
        S.DrawTextBlock(F.Title, M, Y, W * 0.64, SZ, SZ * 1.12, Wht, 0, 1, True, 0.5);
        FootBar(S, F, M, H - M - 22 * U, W - M * 2, 18 * U, ImRGBA(255, 255, 255, 220), ImRGBA(255, 255, 255, 80));
      end;
    1: { photo-center }
      begin
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.08, 0, 0.25, 1.5), ibmNormal, 1, 1);
        S.RoundRect(0, 0, W, H, 0, ImWithAlpha(P.Bg1, 0.42), ImWithAlpha(P.Bg1, 0.42), False, 0, 1, 0);
        PW := W * 0.66;
        PH := H * 0.60;
        IX := (W - PW) * 0.5;
        IY := (H - PH) * 0.5;
        S.RoundRect(IX, IY + 12 * U, PW, PH, 30 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.32, 0);
        S.RoundRect(IX, IY, PW, PH, 30 * U, ImWithAlpha(P.CardC, 0.80), ImWithAlpha(P.CardC, 0.68), True, 135, 1, 0);
        S.StrokeRoundRect(IX, IY, PW, PH, 30 * U, ImWithAlpha(Wht, 0.55), 1.6, 1, 0);
        Y := IY + 34 * U;
        if F.Tag <> '' then
          begin
            Pill(S, W * 0.5, Y, F.Tag, 18 * U, P.Accent1, P.Bg1, 1, R, CH);
            Y := Y + 50 * U;
          end;
        SZ := S.FitBlockSize(F.Title, PW * 0.82, PH * 0.36, 60 * U, 28 * U);
        S.DrawTextBlock(F.Title, W * 0.5, Y, PW * 0.82, SZ, SZ * 1.12, Wht, 1, 1, True, 0.35);
        if F.Subtitle <> '' then
          begin
            Y := Y + Length(S.WrapLines(F.Title, SZ, PW * 0.82)) * SZ * 1.12 + 16 * U;
            S.DrawTextBlock(F.Subtitle, W * 0.5, Y, PW * 0.74, 22 * U, 32 * U, ImRGBA(255, 255, 255, 220), 1, 1);
          end;
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, IY + PH - 44 * U, 17 * U, ImWithAlpha(Wht, 0.85), 1, 1);
      end;
    2: { photo-top }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        IH := H * 0.56;
        PaintPhoto(S, ImgPath, 0, 0, W, IH, 0, P, ImgFx(0, 0, 0.05, 0.05, 0, 0), ibmNormal, 1, 0);
        ScrimBottom(S, W, IH * 1.4, P.Bg1, 0.50, 0.85);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 19 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.76, H * 0.24, 58 * U, 30 * U);
        S.DrawTextBlock(F.Title, M, H * 0.60, W * 0.76, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        Y := H * 0.60 + Length(S.WrapLines(F.Title, SZ, W * 0.76)) * SZ * 1.12 + 10 * U;
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, Y, W * 0.66, 22 * U, 32 * U, P.SubC, 0, 1);
        FootBar(S, F, M, H - M - 18 * U, W - M * 2, 17 * U, P.MutedC, ImWithAlpha(P.TextC, 0.2));
      end;
    3, 4: { photo-left / photo-right }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        IW := W * 0.46;
        IH := H - M * 1.6;
        if Kind = 3 then IX := M else IX := W - M - IW;
        IY := M * 0.8;
        if Kind = 4 then CW := IX - M - 34 * U else CW := W - M - (IX + IW) - 34 * U;
        if Kind = 4 then X := M else X := IX + IW + 34 * U;
        S.RoundRect(IX, IY + 12 * U, IW, IH, 26 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.35, 0);
        PaintPhoto(S, ImgPath, IX, IY, IW, IH, 26 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.15, 0), ibmNormal, 1, 0);
        S.RoundRect(IX, IY + IH - 92 * U, IW, 92 * U, 0, ImWithAlpha(P.Bg1, 0.0), ImWithAlpha(P.Bg1, 0.88), True, 90, 1, 0);
        if F.Number <> '' then
            S.Text(F.Number, IX + 22 * U, IY + IH - 72 * U, 42 * U, Wht, 1, 0, True, 0.4);
        if F.Tag <> '' then
            Pill(S, X, IY + 6 * U, F.Tag, 18 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, CW, H * 0.34, 60 * U, 28 * U);
        S.DrawTextBlock(F.Title, X, IY + 62 * U, CW, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        Y := IY + 62 * U + Length(S.WrapLines(F.Title, SZ, CW)) * SZ * 1.12 + 16 * U;
        if F.Subtitle <> '' then
          begin
            S.DrawTextBlock(F.Subtitle, X, Y, CW, 23 * U, 34 * U, P.SubC, 0, 1);
            Y := Y + 42 * U;
          end;
        if F.Body <> '' then
            DrawBullets(S, F.Body, X, Y + 6 * U, CW, 19 * U, 29 * U, P.MutedC, P.Accent1, 3);
        FootBar(S, F, X, H - M * 0.8 - 26 * U, CW, 17 * U, P.MutedC, ImWithAlpha(P.TextC, 0.2));
      end;
    5: { photo-story (vertical friendly) }
      begin
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.04, 0.05, 0, 0), ibmNormal, 1, 0);
        ScrimBottom(S, W, H, P.Bg1, 0.24, 0.96);
        ScrimTop(S, W, H, P.Bg1, 0.28, 0.5);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 20 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.80, H * 0.34, 76 * U, 34 * U);
        Y := H - M - 132 * U - Length(S.WrapLines(F.Title, SZ, W * 0.80)) * SZ * 1.10;
        if Y < M + 100 * U then Y := M + 100 * U;
        S.DrawTextBlock(F.Title, M, Y, W * 0.80, SZ, SZ * 1.10, Wht, 0, 1, True, 0.5);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, Y + Length(S.WrapLines(F.Title, SZ, W * 0.80)) * SZ * 1.10 + 12 * U,
              W * 0.72, 23 * U, 33 * U, ImRGBA(255, 255, 255, 230), 0, 1);
        FootBar(S, F, M, H - M - 22 * U, W - M * 2, 17 * U, ImRGBA(255, 255, 255, 220), ImRGBA(255, 255, 255, 80));
      end;
    6: { photo-card }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        IW := W - M * 1.6;
        IH := H - M * 2.2;
        IX := M * 0.8;
        IY := M * 0.8;
        S.RoundRect(IX, IY + 12 * U, IW, IH, 24 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.35, 0);
        PaintPhoto(S, ImgPath, IX, IY, IW, IH, 24 * U, P, ImgFx(0, 0, 0.05, 0.05, 0, 0), ibmNormal, 1, 0);
        S.RoundRect(IX, IY, IW, IH, 24 * U, ImWithAlpha(Wht, 0), ImWithAlpha(Wht, 0), False, 0, 0, 0);
        S.StrokeRoundRect(IX, IY, IW, IH, 24 * U, ImWithAlpha(Wht, 0.35), 1.5, 1, 0);
        S.RoundRect(IX, IY + IH * 0.55, IW, IH * 0.45, 24 * U, ImWithAlpha(P.Bg1, 0.0), ImWithAlpha(P.Bg1, 0.94), True, 90, 1, 0);
        if F.Tag <> '' then
            Pill(S, IX + 26 * U, IY + 24 * U, F.Tag, 18 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, IW - 70 * U, IH * 0.26, 54 * U, 26 * U);
        S.DrawTextBlock(F.Title, IX + 30 * U, IY + IH - 40 * U - SZ * 2.0, IW - 70 * U, SZ, SZ * 1.10, Wht, 0, 1, True, 0.45);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, IX + 30 * U, IY + IH - 46 * U, 21 * U, ImRGBA(255, 255, 255, 225), 1, 0);
        if (F.Author <> '') or (F.Footer <> '') then
            FootBar(S, F, IX + 30 * U, IY + IH - 16 * U, IW - 60 * U, 16 * U, ImRGBA(255, 255, 255, 210), ImWithAlpha(Wht, 45));
      end;
    7: { photo-frame (polaroid) }
      begin
        S.Clear(ImRGBA(244, 241, 234, 255));
        S.RoundRect(0, 0, W, H, 0, ImRGBA(250, 247, 240, 255), ImRGBA(236, 232, 222, 255), True, 135, 1, 0);
        PW := W * 0.74;
        PH := H * 0.76;
        IX := (W - PW) * 0.5;
        IY := (H - PH) * 0.5 - 4 * U;
        S.RoundRect(IX + 8 * U, IY + 16 * U, PW, PH, 6 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.28, 0);
        S.RoundRect(IX, IY, PW, PH, 8 * U, ImRGBA(252, 252, 250, 255), ImRGBA(252, 252, 250, 255), False, 0, 1, -2);
        PaintPhoto(S, ImgPath, IX + 22 * U, IY + 22 * U, PW - 44 * U, PH - 132 * U, 4 * U, P,
          ImgFx(0, 0.03, 0.05, -0.05, 0.20, 0), ibmNormal, 1, 1);
        S.RoundRect(IX + PW * 0.36, IY - 14 * U, PW * 0.28, 34 * U, 2 * U,
          ImWithAlpha(P.Accent1, 0.75), ImWithAlpha(P.Accent2, 0.65), True, 0, 1, 3);
        SZ := S.FitBlockSize(F.Title, PW - 64 * U, 60 * U, 34 * U, 18 * U);
        S.DrawTextBlock(F.Title, W * 0.5, IY + PH - 92 * U, PW - 64 * U, SZ, SZ * 1.05, ImRGBA(28, 25, 23, 255), 1, 1);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, W * 0.5, IY + PH - 46 * U, 17 * U, ImRGBA(87, 83, 78, 255), 1, 1);
        if F.Date <> '' then
            S.Text(F.Date, W * 0.5, H - 38 * U, 15 * U, ImRGBA(120, 113, 108, 255), 1, 1);
      end;
    8: { photo-tint (duotone) }
      begin
        Fx := ImgFx(0.25, 0, 0.10, 0, 0.25, 0);
        Fx.Duotone := True;
        Fx.DuoDark := P.Bg1;
        Fx.DuoLight := P.Accent1;
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, Fx, ibmNormal, 1, 0);
        S.RoundRect(0, 0, W, H, 0, ImWithAlpha(P.Accent2, 0.45), ImWithAlpha(P.Bg1, 0.70), True, 145, 1, 0);
        S.Ellipse(W * 0.18, H * 0.20, W * 0.08, W * 0.08, ImWithAlpha(Wht, 0.2), ImWithAlpha(Wht, 0.2), False, 1);
        S.Ellipse(W * 0.18, H * 0.20, W * 0.17, W * 0.17, ImWithAlpha(P.Accent2, 0.0), ImWithAlpha(P.Accent2, 0.0), False, 0);
        S.Rings(W * 0.18, H * 0.20, W * 0.10, W * 0.035, 4, ImWithAlpha(Wht, 0.45), 1.8, 1);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.34, 82 * U, 36 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.34, W * 0.72, SZ, SZ * 1.12, Wht, 1, 1, True, 0.5);
        if F.Tag <> '' then
            Pill(S, W * 0.5, H * 0.70, UpperCase(F.Tag), 17 * U, ImWithAlpha(Wht, 0.92), P.Bg1, 1, R, CH);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.78, W * 0.60, 19 * U, 28 * U, ImRGBA(255, 255, 255, 220), 1, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, H - M - 14 * U, 16 * U, ImWithAlpha(Wht, 0.85), 1, 1);
      end;
    9: { photo-band }
      begin
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.06, 0.05, 0, 0), ibmNormal, 1, 0);
        ScrimLeft(S, W, H, P.Bg1, 0.70, 0.92);
        S.Polygon([Vec2(W * 0.34, 0), Vec2(W * 0.44, 0), Vec2(W * 0.38, H), Vec2(W * 0.28, H)],
          P.Accent1, P.Accent2, 0.92, True, 90);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 20 * U, Wht, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.34, H * 0.46, 60 * U, 28 * U);
        S.DrawTextBlock(F.Title, M, H * 0.27, W * 0.34, SZ, SZ * 1.12, Wht, 0, 1, True, 0.5);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.76, W * 0.32, 19 * U, 28 * U, ImRGBA(255, 255, 255, 220), 0, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 14 * U, 17 * U, ImRGBA(255, 255, 255, 220), 1, 2);
      end;
    10: { photo-split (diptych) }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        IW := (W - M * 2 - 16 * U) * 0.5;
        IH := H - M * 2 - 72 * U;
        IY := M + 58 * U;
        PaintPhoto(S, ImgPath, M, IY, IW, IH, 22 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.15, 0), ibmNormal, 1, 0);
        PaintPhoto(S, Img2, M + IW + 16 * U, IY, IW, IH, 22 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.15, 0), ibmNormal, 1, 1);
        if (F.Tag <> '') or (F.Title <> '') then
          begin
            if F.Tag <> '' then
                Pill(S, M, M + 4 * U, F.Tag, 18 * U, P.Accent1, P.Bg1, 0, R, CH);
            SZ := S.FitBlockSize(F.Title, W * 0.48, 46 * U, 42 * U, 22 * U);
            S.Text(F.Title, W - M, M, SZ, P.TextC, 1, 2, True, 0.3);
          end;
        S.Ellipse(W * 0.5, H * 0.5, 36 * U, 36 * U, P.Bg1, P.Bg1, False, 1);
        S.Ellipse(W * 0.5, H * 0.5, 32 * U, 32 * U, P.Accent1, P.Accent2, True, 1);
        T := F.Number;
        if T = '' then T := '+';
        S.Text(T, W * 0.5, H * 0.5 - 14 * U, 24 * U, P.Bg1, 1, 1);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, M, H - M - 22 * U, 19 * U, P.SubC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 22 * U, 17 * U, P.MutedC, 1, 2);
      end;
    11: { photo-trio }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        IW := W * 0.56;
        IH := H - M * 2;
        PaintPhoto(S, ImgPath, M, M, IW, IH, 22 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.15, 0), ibmNormal, 1, 0);
        CW := W - M * 3 - IW;
        CH := (IH - 14 * U) * 0.5;
        PaintPhoto(S, Img2, M * 2 + IW, M, CW, CH, 20 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.15, 0), ibmNormal, 1, 1);
        T := F.Avatar;
        if (T = '') or (T = F.Image2) then T := F.Image;
        PaintPhoto(S, T, M * 2 + IW, M + CH + 14 * U, CW, CH, 20 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.25, 0), ibmNormal, 1, 2);
        S.RoundRect(M, H - M - 82 * U, IW - 28 * U, 62 * U, 14 * U, ImWithAlpha(P.Bg1, 0.82), ImWithAlpha(P.Bg1, 0.82), False, 0, 1, 0);
        SZ := S.FitBlockSize(F.Title, IW - 64 * U, 36 * U, 34 * U, 18 * U);
        S.Text(F.Title, M + 16 * U, H - M - 66 * U, SZ, Wht, 1, 0, True, 0.4);
        if F.Tag <> '' then
            Pill(S, M * 2 + IW, H - M - 38 * U, F.Tag, 16 * U, P.Accent1, P.Bg1, 0, R, CH);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 14 * U, 16 * U, P.MutedC, 1, 2);
      end;
    12: { photo-poster }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 180, 1, 0);
        IH := H * 0.63;
        IW := W - M * 1.2;
        PaintPhoto(S, ImgPath, M * 0.6, M * 0.6, IW, IH, 24 * U, P, ImgFx(0, 0, 0.06, 0.08, 0.25, 0), ibmNormal, 1, 0);
        S.RoundRect(M * 0.6, M * 0.6, IW, IH, 24 * U, ImWithAlpha(P.Bg1, 0), ImWithAlpha(P.Bg1, 0.35), True, 90, 1, 0);
        if F.Tag <> '' then
            Pill(S, M, M + 10 * U, F.Tag, 19 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.78, H * 0.24, 78 * U, 34 * U);
        S.DrawTextBlock(F.Title, M * 0.8, H * 0.55, W * 0.78, SZ, SZ * 1.05, Wht, 0, 1, True, 0.6);
        Y := H * 0.55 + Length(S.WrapLines(F.Title, SZ, W * 0.78)) * SZ * 1.05 + 10 * U;
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M * 0.8, Y, W * 0.62, 22 * U, 32 * U, P.SubC, 0, 1);
        if F.Author <> '' then
            S.Text(F.Author, M * 0.8, H - M - 16 * U, 18 * U, P.TextC, 1, 0);
        if F.Date <> '' then
            S.Text(F.Date, W - M, H - M - 16 * U, 18 * U, P.MutedC, 1, 2);
      end;
    13: { photo-overlay (backdrop + framed hero) }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, ImgFx(0, 0.05, 0.08, 0.10, 0.35, 6), ibmNormal, 0.72, 0);
        S.RoundRect(0, 0, W, H, 0, ImWithAlpha(P.Bg1, 0.45), ImWithAlpha(P.Bg1, 0.72), True, 135, 1, 0);
        IW := W * 0.46;
        IH := IW * 0.66;
        IX := W - M - IW;
        IY := H * 0.30;
        S.RoundRect(IX - 10 * U, IY - 10 * U, IW + 20 * U, IH + 20 * U, 20 * U,
          ImRGBA(255, 255, 255, 255), ImRGBA(245, 245, 245, 255), False, 0, 1, 2);
        S.RoundRect(IX - 4 * U, IY + IH - 2 * U, IW + 8 * U, 34 * U, 0, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.30, 2);
        PaintPhoto(S, Img2, IX, IY, IW, IH, 12 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.10, 0), ibmNormal, 1, 1);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 20 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.44, H * 0.36, 64 * U, 30 * U);
        S.DrawTextBlock(F.Title, M, H * 0.30, W * 0.44, SZ, SZ * 1.12, Wht, 0, 1, True, 0.45);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.63, W * 0.40, 22 * U, 32 * U, P.SubC, 0, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, M, H - M - 14 * U, 17 * U, P.MutedC, 1, 0);
      end;
    14: { photo-badge (avatar) }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        S.Ellipse(W * 0.5, H * 0.36, W * 0.24, W * 0.24, ImWithAlpha(P.Accent1, 0.30),
          ImWithAlpha(P.Accent2, 0.15), True, 1);
        S.Rings(W * 0.5, H * 0.36, W * 0.19, W * 0.05, 4, ImWithAlpha(Wht, 0.20), 1.6, 1);
        T := F.Avatar;
        if T = '' then T := F.Image;
        PW := Min(W * 0.34, H * 0.48);
        S.Ellipse(W * 0.5, H * 0.36, PW * 0.5 + 6 * U, PW * 0.5 + 6 * U, P.Accent1, P.Accent2, True, 1);
        S.Ellipse(W * 0.5, H * 0.36, PW * 0.5, PW * 0.5, P.Bg1, P.Bg1, False, 1);
        if (T <> '') and FileExists(ImResolvePath(T)) then
            S.DrawImageEx(T, W * 0.5 - PW * 0.5, H * 0.36 - PW * 0.5, PW, PW, 'cover', PW * 0.5, True, 1,
              ibmNormal, 0, ImRGBA(0, 0, 0, 0), False, 0.5, 0.5, ImgFx(0, 0, 0.03, 0.05, 0, 0))
        else
          begin
            S.Ellipse(W * 0.5, H * 0.36, PW * 0.5, PW * 0.5, P.Accent1, P.Accent2, True, 0.95);
            S.Text(Copy(F.Title, 1, 1), W * 0.5, H * 0.36 - PW * 0.20, PW * 0.30, Wht, 1, 1);
          end;
        if F.Tag <> '' then
            Pill(S, W * 0.5, M * 0.8, F.Tag, 18 * U, P.Accent1, P.Bg1, 1, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.68, H * 0.16, 50 * U, 26 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.64, W * 0.68, SZ, SZ * 1.10, P.TextC, 1, 1, True, 0.3);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.80, W * 0.58, 21 * U, 31 * U, P.SubC, 1, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, H - M * 0.8, 16 * U, P.MutedC, 1, 1);
      end;
    15: { photo-banner }
      begin
        PaintPhoto(S, ImgPath, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.05, 0.06, 0.15, 0), ibmNormal, 1, 0);
        ScrimLeft(S, W, H, P.Bg1, 0.74, 0.94);
        S.RoundRect(M - 22 * U, M, 10 * U, H - M * 2, 5 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
        S.RoundRect(0, H - 8 * U, W, 8 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
        if F.Tag <> '' then
            Pill(S, M + 8 * U, M, F.Tag, 19 * U, ImWithAlpha(Wht, 0.92), P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.50, H * 0.42, 68 * U, 30 * U);
        S.DrawTextBlock(F.Title, M + 8 * U, H * 0.28, W * 0.50, SZ, SZ * 1.12, Wht, 0, 1, True, 0.5);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M + 8 * U, H * 0.72, W * 0.44, 22 * U, 32 * U, ImRGBA(255, 255, 255, 225), 0, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 8 * U, 17 * U, ImRGBA(255, 255, 255, 220), 1, 2);
      end;
  end;
end;

{ --------------------------------------------------------------------------- }
{ picture over picture family                                                  }
{ --------------------------------------------------------------------------- }
procedure StyleLayerLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, M, U, SZ, Y, PW, PH, X, IW, IH, IX, IY, CW, CH, R: Single;
  Wht: TImRGBA;
  Img1, Img2, Img3, T: string;
  Fx: TImImageFx;
  I: Integer;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.06;
  Wht := ImRGBA(255, 255, 255, 255);
  Img1 := F.Image;
  Img2 := SecondImg(F);
  Img3 := F.Avatar;
  if (Img3 = '') or (Img3 = Img2) then Img3 := F.Image;
  case Kind of
    0: { stack }
      begin
        PaintPhoto(S, Img1, 0, 0, W, H, 0, P, ImgFx(0, 0.05, 0.10, 0.05, 0.30, 3), ibmNormal, 0.85, 0);
        S.RoundRect(0, 0, W, H, 0, ImWithAlpha(P.Bg1, 0.45), ImWithAlpha(P.Bg1, 0.78), True, 135, 1, 0);
        PW := W * 0.42;
        PH := PW * 0.70;
        IX := W - M - PW;
        IY := H - M - PH;
        S.RoundRect(IX - 8 * U, IY + 14 * U, PW + 16 * U, PH + 16 * U, 18 * U,
          ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.4, 0);
        S.RoundRect(IX - 8 * U, IY - 8 * U, PW + 16 * U, PH + 16 * U, 18 * U,
          ImRGBA(255, 255, 255, 255), ImRGBA(245, 245, 245, 255), False, 0, 1, 0);
        PaintPhoto(S, Img2, IX, IY, PW, PH, 10 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.10, 0), ibmNormal, 1, 1);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 19 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.46, H * 0.40, 66 * U, 30 * U);
        S.DrawTextBlock(F.Title, M, H * 0.26, W * 0.46, SZ, SZ * 1.12, Wht, 0, 1, True, 0.5);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.62, W * 0.42, 22 * U, 32 * U, P.SubC, 0, 1);
        FootBar(S, F, M, H - M - 24 * U, W * 0.46, 16 * U, ImWithAlpha(Wht, 0.85), ImWithAlpha(Wht, 50));
      end;
    1: { layers / double exposure }
      begin
        PaintPhoto(S, Img1, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.08, 0.10, 0.2, 0), ibmNormal, 1, 0);
        Fx := ImgFx(0, 0.04, 0.10, 0.25, 0.1, 0);
        Fx.Hue := 35;
        PaintPhoto(S, Img2, 0, 0, W, H, 0, P, Fx, ibmOverlay, 0.78, 1);
        PaintPhoto(S, Img2, 0, 0, W, H, 0, P, ImgFx(0.4, 0, 0.05, 0, 0.35, 0), ibmScreen, 0.35, 1);
        S.RoundRect(0, 0, W, H, 0, ImWithAlpha(P.Accent1, 0.22), ImWithAlpha(P.Accent2, 0.42), True, 145, 1, 0);
        ScrimBottom(S, W, H, P.Bg1, 0.30, 0.85);
        ScrimTop(S, W, H, P.Bg1, 0.30, 0.45);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M, UpperCase(F.Tag), 18 * U, ImWithAlpha(Wht, 0.90), P.Bg1, 1, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.70, H * 0.34, 82 * U, 36 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.34, W * 0.70, SZ, SZ * 1.12, Wht, 1, 1, True, 0.55);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.72, W * 0.58, 21 * U, 31 * U, ImRGBA(255, 255, 255, 225), 1, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, H - M - 12 * U, 16 * U, ImWithAlpha(Wht, 0.85), 1, 1);
      end;
    2: { duo (pair) }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M, M, 18 * U, P.Accent1, 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.64, H * 0.20, 52 * U, 26 * U);
        S.DrawTextBlock(F.Title, M, M + 28 * U, W * 0.64, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        IW := (W - M * 2 - 18 * U) * 0.5;
        IH := H * 0.48;
        IY := H * 0.36;
        PaintPhoto(S, Img1, M, IY, IW, IH, 24 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.15, 0), ibmNormal, 1, 0);
        PaintPhoto(S, Img2, M + IW + 18 * U, IY, IW, IH, 24 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.15, 0), ibmNormal, 1, 1);
        S.Ellipse(W * 0.5, IY + IH * 0.5, 32 * U, 32 * U, P.Bg1, P.Bg1, False, 1);
        S.Ellipse(W * 0.5, IY + IH * 0.5, 27 * U, 27 * U, P.Accent1, P.Accent2, True, 1);
        S.Text('+', W * 0.5, IY + IH * 0.5 - 15 * U, 24 * U, P.Bg1, 1, 1);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, M, H - M - 20 * U, 19 * U, P.SubC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 20 * U, 17 * U, P.MutedC, 1, 2);
      end;
    3: { pop (instant photo) }
      begin
        PaintPhoto(S, Img1, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.08, 0.10, 0.28, 4), ibmNormal, 1, 0);
        S.RoundRect(0, 0, W, H, 0, ImWithAlpha(P.Bg1, 0.48), ImWithAlpha(P.Bg1, 0.62), True, 135, 1, 0);
        PW := W * 0.36;
        PH := H * 0.68;
        IX := M;
        IY := H - M - PH;
        S.RoundRect(IX + 8 * U, IY + 14 * U, PW, PH, 10 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.4, -4);
        S.RoundRect(IX, IY, PW, PH, 10 * U, Wht, ImRGBA(248, 248, 248, 255), False, 0, 1, -4);
        PaintPhoto(S, Img2, IX + 18 * U, IY + 18 * U, PW - 36 * U, PH - 94 * U, 6 * U, P,
          ImgFx(0, 0.03, 0.05, 0.05, 0.15, 0), ibmNormal, 1, 1);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, IX + PW * 0.5, IY + PH - 52 * U, 18 * U, ImRGBA(31, 41, 55, 255), 1, 1);
        if F.Tag <> '' then
            Pill(S, W - M, M, F.Tag, 19 * U, P.Accent1, P.Bg1, 2, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.48, H * 0.34, 68 * U, 30 * U);
        S.DrawTextBlock(F.Title, W - M, H * 0.28, W * 0.48, SZ, SZ * 1.12, Wht, 2, 1, True, 0.5);
        if F.Author <> '' then
            S.Text(F.Author, W - M, H * 0.70, 20 * U, ImRGBA(255, 255, 255, 225), 1, 2);
      end;
    4: { window (picture in picture) }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 19 * U, P.Accent1, P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.60, H * 0.22, 58 * U, 28 * U);
        S.DrawTextBlock(F.Title, M, M + 44 * U, W * 0.60, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        IW := W * 0.62;
        IH := H * 0.50;
        IX := W - M - IW;
        IY := H - M - IH;
        S.RoundRect(IX - 10 * U, IY + 12 * U, IW + 20 * U, IH + 20 * U, 24 * U,
          ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.35, 0);
        S.RoundRect(IX - 10 * U, IY - 10 * U, IW + 20 * U, IH + 20 * U, 24 * U, Wht, Wht, False, 0, 1, 0);
        PaintPhoto(S, Img1, IX, IY, IW, IH, 16 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.12, 0), ibmNormal, 1, 0);
        PW := 132 * U;
        X := IX - 34 * U;
        Y := IY - 44 * U;
        S.Ellipse(X + PW * 0.5, Y + PW * 0.5, PW * 0.5 + 7 * U, PW * 0.5 + 7 * U, P.Accent1, P.Accent2, True, 1);
        S.Ellipse(X + PW * 0.5, Y + PW * 0.5, PW * 0.5, PW * 0.5, P.Bg1, P.Bg1, False, 1);
        PaintPhoto(S, Img2, X, Y, PW, PW, PW * 0.5, P, ImgFx(0, 0, 0.04, 0.05, 0.05, 0), ibmNormal, 1, 1);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.43, W * 0.44, 22 * U, 32 * U, P.SubC, 0, 1);
        FootBar(S, F, M, H - M - 24 * U, W * 0.44, 16 * U, P.MutedC, ImWithAlpha(P.TextC, 0.2));
      end;
    5: { mirror }
      begin
        IW := W * 0.5;
        PaintPhoto(S, Img1, 0, 0, IW, H, 0, P, ImgFx(0, 0, 0.06, 0.05, 0.15, 0), ibmNormal, 1, 0);
        Fx := ImgFx(0, 0, 0.06, 0.05, 0.15, 0);
        Fx.FlipX := True;
        PaintPhoto(S, Img1, IW, 0, IW, H, 0, P, Fx, ibmNormal, 1, 0);
        S.RoundRect(IW - 3 * U, 0, 6 * U, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        ScrimBottom(S, W, H, P.Bg1, 0.48, 0.94);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M, F.Tag, 19 * U, P.Accent1, P.Bg1, 1, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.24, 64 * U, 30 * U);
        S.DrawTextBlock(F.Title, W * 0.5, H * 0.63, W * 0.72, SZ, SZ * 1.10, Wht, 1, 1, True, 0.5);
        if F.Footer <> '' then
            S.Text(F.Footer, W * 0.5, H - M - 10 * U, 17 * U, ImWithAlpha(Wht, 0.85), 1, 1);
      end;
    6: { cutout }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Accent1, P.Accent2, True, 135, 1, 0);
        S.Ellipse(W * 0.85, H * 0.15, W * 0.26, W * 0.26, ImWithAlpha(Wht, 0.16), ImWithAlpha(Wht, 0.05), True, 1);
        S.Ellipse(W * 0.08, H * 0.92, W * 0.22, W * 0.22, ImWithAlpha(P.Bg1, 0.20), ImWithAlpha(P.Bg1, 0.05), True, 1);
        S.Stripes(0, 0, W, H, 46, 10, -30, ImWithAlpha(Wht, 1), 0.07);
        IW := W * 0.46;
        IH := H * 0.64;
        IX := M;
        IY := H * 0.20;
        S.RoundRect(IX + 10 * U, IY + 16 * U, IW, IH, 28 * U, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.35, 0);
        S.RoundRect(IX - 8 * U, IY - 8 * U, IW + 16 * U, IH + 16 * U, 30 * U, Wht, Wht, False, 0, 1, 0);
        PaintPhoto(S, Img1, IX, IY, IW, IH, 22 * U, P, ImgFx(0, 0, 0.05, 0.05, 0.10, 0), ibmNormal, 1, 0);
        PW := 148 * U;
        X := W * 0.66;
        Y := H * 0.16;
        S.Ellipse(X + PW * 0.5, Y + PW * 0.5, PW * 0.5 + 8 * U, PW * 0.5 + 8 * U, Wht, Wht, False, 1);
        PaintPhoto(S, Img2, X, Y, PW, PW, PW * 0.5, P, ImgFx(0, 0, 0.04, 0.05, 0.05, 0), ibmNormal, 1, 1);
        if F.Tag <> '' then
            Pill(S, W - M, H * 0.54, F.Tag, 17 * U, P.Bg1, Wht, 2, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.36, H * 0.24, 54 * U, 26 * U);
        S.DrawTextBlock(F.Title, W * 0.62, H * 0.64, W * 0.34, SZ, SZ * 1.10, Wht, 0, 1, True, 0.4);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 12 * U, 16 * U, ImWithAlpha(Wht, 0.9), 1, 2);
      end;
    7: { prism }
      begin
        PaintPhoto(S, Img1, 0, 0, W, H, 0, P, ImgFx(0, 0, 0.08, 0.12, 0.2, 0), ibmNormal, 1, 0);
        Fx := ImgFx(0, 0.06, 0.12, 0.35, 0.1, 0);
        Fx.Hue := -48;
        PaintPhoto(S, Img2, 0, 0, W, H, 0, P, Fx, ibmHardLight, 0.72, 1);
        PaintPhoto(S, Img2, W * 0.12, 0, W, H, 0, P, ImgFx(0, 0.02, 0.10, 0.3, 0.1, 0), ibmColorDodge, 0.35, 1);
        S.Polygon([Vec2(W * 0.62, 0), Vec2(W * 0.78, 0), Vec2(W * 0.48, H), Vec2(W * 0.32, H)],
          ImWithAlpha(P.Accent1, 0.32), ImWithAlpha(P.Accent2, 0.08), 1, True, 90);
        S.Polygon([Vec2(W * 0.84, 0), Vec2(W * 0.92, 0), Vec2(W * 0.62, H), Vec2(W * 0.54, H)],
          ImWithAlpha(Wht, 0.20), ImWithAlpha(Wht, 0.02), 1, True, 90);
        ScrimBottom(S, W, H, P.Bg1, 0.36, 0.9);
        if F.Tag <> '' then
            Pill(S, M, M, F.Tag, 19 * U, ImWithAlpha(Wht, 0.9), P.Bg1, 0, R, CH);
        SZ := S.FitBlockSize(F.Title, W * 0.64, H * 0.34, 74 * U, 32 * U);
        S.DrawTextBlock(F.Title, M, H * 0.50, W * 0.64, SZ, SZ * 1.12, Wht, 0, 1, True, 0.55);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.76, W * 0.52, 21 * U, 31 * U, ImRGBA(255, 255, 255, 230), 0, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 14 * U, 16 * U, ImWithAlpha(Wht, 0.85), 1, 2);
      end;
    8: { collage }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        IW := (W - M * 2 - 14 * U) * 0.56;
        IH := H - M * 2 - 104 * U;
        IY := M + 84 * U;
        PaintPhoto(S, Img1, M, IY, IW, IH, 20 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.15, 0), ibmNormal, 1, 0);
        CW := W - M * 3 - IW;
        CH := (IH - 14 * U) * 0.5;
        PaintPhoto(S, Img2, M * 2 + IW, IY, CW, CH, 18 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.15, 0), ibmNormal, 1, 1);
        PaintPhoto(S, Img3, M * 2 + IW, IY + CH + 14 * U, CW, CH, 18 * U, P, ImgFx(0, 0, 0.05, 0.08, 0.25, 0), ibmNormal, 1, 2);
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M, M, 18 * U, P.Accent1, 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.62, 44 * U, 40 * U, 22 * U);
        S.Text(F.Title, M, M + 22 * U, SZ, P.TextC, 1, 0, True, 0.3);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M + 8 * U, 17 * U, P.MutedC, 1, 2);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, M, H - M + 8 * U, 18 * U, P.SubC, 1, 0);
      end;
    9: { filmstrip }
      begin
        S.Clear(ImRGBA(12, 12, 14, 255));
        S.RoundRect(0, 0, W, H, 0, ImRGBA(16, 16, 20, 255), ImRGBA(8, 8, 10, 255), True, 90, 1, 0);
        CW := (W - M * 2 - 24 * U) / 3;
        CH := H * 0.52;
        IY := H * 0.20;
        for I := 0 to 2 do
          begin
            X := M + I * (CW + 12 * U);
            if I = 0 then T := Img1 else if I = 1 then T := Img2 else T := Img3;
            PaintPhoto(S, T, X, IY, CW, CH, 4 * U, P, ImgFx(0, 0, 0.08, 0.08, 0.15, 0), ibmNormal, 1, I);
          end;
        for I := 0 to 13 do
          begin
            X := M + I * ((W - M * 2 - 18 * U) / 14);
            S.RoundRect(X, M * 0.55, 12 * U, 14 * U, 3 * U, ImRGBA(255, 255, 255, 255), ImRGBA(255, 255, 255, 255), False, 0, 0.22, 0);
            S.RoundRect(X, H - M * 0.55 - 14 * U, 12 * U, 14 * U, 3 * U, ImRGBA(255, 255, 255, 255), ImRGBA(255, 255, 255, 255), False, 0, 0.22, 0);
          end;
        if F.Tag <> '' then
            S.Text(UpperCase(F.Tag), M, H * 0.10, 17 * U, P.Accent1, 1, 0);
        SZ := S.FitBlockSize(F.Title, W * 0.58, H * 0.18, 44 * U, 22 * U);
        S.Text(F.Title, M, H * 0.74, SZ, Wht, 1, 0, True, 0.4);
        if F.Date <> '' then
            S.Text(F.Date, W - M, H * 0.76, 18 * U, ImRGBA(180, 180, 190, 255), 1, 2);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H * 0.84, 15 * U, ImRGBA(140, 140, 150, 255), 1, 2);
      end;
  end;
end;

{$I Z.ImLang.Catalog.ExtraCommon.inc}
{$I Z.ImLang.Catalog.Data.inc}
{$I Z.ImLang.Catalog.HD.inc}
{$I Z.ImLang.Catalog.Wide.inc}
{$I Z.ImLang.Catalog.Story.inc}
{$I Z.ImLang.Catalog.Skin.inc}
{$I Z.ImLang.Catalog.Registry.inc}

function ImDrawCard(S: TImSurface; const Style: string; const F: TImCardFields;
  const Theme: string): Boolean;
begin
  Result := ImDrawCardWithPalette(S, Style, F, ImPaletteOf(Theme));
end;

function ImDrawCardWithPalette(S: TImSurface; const Style: string; const F: TImCardFields;
  const P: TImPalette): Boolean;
var
  C, ST: string;
begin
  C := ImCanonStyle(Style);
  if C = '' then
    begin
      if ImResolveTemplate(Style, ST) then
        C := ImCanonStyle(ST);
    end;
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

  else if C = 'editorial' then StyleTypoLayout(S, F, P, 0)
  else if C = 'manifesto' then StyleTypoLayout(S, F, P, 1)
  else if C = 'spotlight' then StyleTypoLayout(S, F, P, 2)
  else if C = 'type-wall' then StyleTypoLayout(S, F, P, 3)
  else if C = 'metric' then StyleTypoLayout(S, F, P, 4)
  else if C = 'agenda' then StyleTypoLayout(S, F, P, 5)
  else if C = 'testimonial' then StyleTypoLayout(S, F, P, 6)
  else if C = 'coupon' then StyleTypoLayout(S, F, P, 7)
  else if C = 'announce' then StyleTypoLayout(S, F, P, 8)
  else if C = 'gradient-quote' then StyleTypoLayout(S, F, P, 9)
  else if C = 'mono' then StyleTypoLayout(S, F, P, 10)
  else if C = 'sticker' then StyleTypoLayout(S, F, P, 11)
  else if C = 'summary' then StyleTypoLayout(S, F, P, 12)
  else if C = 'timeline' then StyleTypoLayout(S, F, P, 13)
  else if C = 'photo-hero' then StylePhotoLayout(S, F, P, 0)
  else if C = 'photo-center' then StylePhotoLayout(S, F, P, 1)
  else if C = 'photo-top' then StylePhotoLayout(S, F, P, 2)
  else if C = 'photo-left' then StylePhotoLayout(S, F, P, 3)
  else if C = 'photo-right' then StylePhotoLayout(S, F, P, 4)
  else if C = 'photo-story' then StylePhotoLayout(S, F, P, 5)
  else if C = 'photo-card' then StylePhotoLayout(S, F, P, 6)
  else if C = 'photo-frame' then StylePhotoLayout(S, F, P, 7)
  else if C = 'photo-tint' then StylePhotoLayout(S, F, P, 8)
  else if C = 'photo-band' then StylePhotoLayout(S, F, P, 9)
  else if C = 'photo-split' then StylePhotoLayout(S, F, P, 10)
  else if C = 'photo-trio' then StylePhotoLayout(S, F, P, 11)
  else if C = 'photo-poster' then StylePhotoLayout(S, F, P, 12)
  else if C = 'photo-overlay' then StylePhotoLayout(S, F, P, 13)
  else if C = 'photo-badge' then StylePhotoLayout(S, F, P, 14)
  else if C = 'photo-banner' then StylePhotoLayout(S, F, P, 15)
  else if C = 'stack' then StyleLayerLayout(S, F, P, 0)
  else if C = 'layers' then StyleLayerLayout(S, F, P, 1)
  else if C = 'duo' then StyleLayerLayout(S, F, P, 2)
  else if C = 'pop' then StyleLayerLayout(S, F, P, 3)
  else if C = 'window' then StyleLayerLayout(S, F, P, 4)
  else if C = 'mirror' then StyleLayerLayout(S, F, P, 5)
  else if C = 'cutout' then StyleLayerLayout(S, F, P, 6)
  else if C = 'prism' then StyleLayerLayout(S, F, P, 7)
  else if C = 'collage' then StyleLayerLayout(S, F, P, 8)
  else if C = 'filmstrip' then StyleLayerLayout(S, F, P, 9)

  else if C = 'data-dashboard' then StyleDataLayout(S, F, P, 0)
  else if C = 'data-ranking' then StyleDataLayout(S, F, P, 1)
  else if C = 'data-compare' then StyleDataLayout(S, F, P, 2)
  else if C = 'data-matrix' then StyleDataLayout(S, F, P, 3)
  else if C = 'data-metrics' then StyleDataLayout(S, F, P, 4)
  else if C = 'data-progress' then StyleDataLayout(S, F, P, 5)
  else if C = 'data-timeline' then StyleDataLayout(S, F, P, 6)
  else if C = 'data-report' then StyleDataLayout(S, F, P, 7)
  else if C = 'data-scoreboard' then StyleDataLayout(S, F, P, 8)
  else if C = 'data-pricing' then StyleDataLayout(S, F, P, 9)

  else if C = 'hd-keynote' then StyleHdLayout(S, F, P, 0)
  else if C = 'hd-gallery' then StyleHdLayout(S, F, P, 1)
  else if C = 'hd-split' then StyleHdLayout(S, F, P, 2)
  else if C = 'hd-product' then StyleHdLayout(S, F, P, 3)
  else if C = 'hd-event' then StyleHdLayout(S, F, P, 4)
  else if C = 'hd-quote' then StyleHdLayout(S, F, P, 5)
  else if C = 'hd-feature' then StyleHdLayout(S, F, P, 6)
  else if C = 'hd-cta' then StyleHdLayout(S, F, P, 7)

  else if C = 'wide-slide' then StyleWideLayout(S, F, P, 0)
  else if C = 'wide-showcase' then StyleWideLayout(S, F, P, 1)
  else if C = 'wide-stats' then StyleWideLayout(S, F, P, 2)
  else if C = 'wide-agenda' then StyleWideLayout(S, F, P, 3)
  else if C = 'wide-compare' then StyleWideLayout(S, F, P, 4)
  else if C = 'wide-quote' then StyleWideLayout(S, F, P, 5)
  else if C = 'wide-team' then StyleWideLayout(S, F, P, 6)
  else if C = 'wide-poster' then StyleWideLayout(S, F, P, 7)

  else if C = 'story-cover' then StyleStoryLayout(S, F, P, 0)
  else if C = 'story-quote' then StyleStoryLayout(S, F, P, 1)
  else if C = 'story-steps' then StyleStoryLayout(S, F, P, 2)
  else if C = 'story-stats' then StyleStoryLayout(S, F, P, 3)
  else if C = 'story-product' then StyleStoryLayout(S, F, P, 4)
  else if C = 'story-profile' then StyleStoryLayout(S, F, P, 5)
  else if C = 'story-countdown' then StyleStoryLayout(S, F, P, 6)
  else if C = 'story-gallery' then StyleStoryLayout(S, F, P, 7)

  else if C = 'skin-neon' then StyleSkinLayout(S, F, P, 0)
  else if C = 'skin-glass' then StyleSkinLayout(S, F, P, 1)
  else if C = 'skin-paper' then StyleSkinLayout(S, F, P, 2)
  else if C = 'skin-brutal' then StyleSkinLayout(S, F, P, 3)
  else if C = 'skin-mesh' then StyleSkinLayout(S, F, P, 4)
  else if C = 'skin-cinema' then StyleSkinLayout(S, F, P, 5)
  else
      Exit(False);
  Result := True;
end;

end.




