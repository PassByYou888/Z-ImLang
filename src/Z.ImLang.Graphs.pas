unit Z.ImLang.Graphs;

{
  Z.ImLang.Graphs - structured diagram, blueprint, chart and K-line primitives.

  This unit backs the graph-oriented statements of the image language:

    diagram ... node ... edge ... lane ... enddiagram
        flow charts, structure / org charts, architecture diagrams,
        logic flows, business swimlanes, economic loops.

    blueprint ... room / wall / door / window / dim / text ... endblueprint
        architectural floor plans and space layouts.

    kline
        candlestick chart with volume bars and moving averages.

    chart type=line|area|bar|hbar|pie|donut|radar|scatter
        statistical charts driven by inline labels / series.

  The unit is deterministic and only uses TImSurface, so it compiles on every
  FPC / Delphi target and follows the selected .zFont candidate automatically.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, Math,
  Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Surface, Z.ImLang.Catalog;

type
  TImDiagramNode = record
    Id: string;
    Text: string;
    Shape: string;
    Lane: string;
    Tag: string;
    Query: string;
    FontAlias: string;
    ColorSpec: string;
    FillSpec: string;
    TextSpec: string;
    HasPos: Boolean;
    HasLevel: Boolean;
    Level: Integer;
    HasW: Boolean;
    HasH: Boolean;
    X, Y, W, H: Single;
    Size: Single;
  end;

  TImDiagramEdge = record
    FromId: string;
    ToId: string;
    LabelS: string;
    Style: string;
    Route: string;
    ColorSpec: string;
    Query: string;
    FontAlias: string;
    LW, Curve, Opacity, Size: Single;
    Arrow, Double: Boolean;
    HasLabelBg: Boolean;
    LabelBgSpec: string;
  end;

  TImDiagramLane = record
    Name: string;
    Height: Single;
    ColorSpec: string;
  end;

  TImDiagram = record
    Active: Boolean;
    Kind: string;
    Title: string;
    Subtitle: string;
    Layout: string;
    Theme: string;
    BgSpec: string;
    Query: string;
    FontAlias: string;
    X, Y, W, H: Single;
    NodeW, NodeH, GapX, GapY: Single;
    Size, TitleSize, SubtitleSize: Single;
    Columns: Integer;
    Pad: Single;
    Radius: Single;
    ShowGrid: Boolean;
    HasX, HasY, HasW, HasH: Boolean;
    Nodes: array of TImDiagramNode;
    Edges: array of TImDiagramEdge;
    Lanes: array of TImDiagramLane;
  end;

  TImPlanItem = record
    Kind: string;
    X1, Y1, X2, Y2: Single;
    X, Y, W, H: Single;
    Thick: Single;
    Offset: Single;
    Swing: Single;
    LabelS: string;
    SubLabel: string;
    Dir: string;
    ColorSpec: string;
    Size: Single;
  end;

  TImPlan = record
    Active: Boolean;
    Title: string;
    Subtitle: string;
    Theme: string;
    BgSpec: string;
    WallColorSpec: string;
    RoomColorSpec: string;
    GridColorSpec: string;
    Query: string;
    FontAlias: string;
    X, Y, W, H: Single;
    Pad, GridStep, Scale: Single;
    ShowGrid: Boolean;
    HasX, HasY, HasW, HasH: Boolean;
    Items: array of TImPlanItem;
  end;

procedure ImDiagramInit(var D: TImDiagram);
function ImDiagramBegin(var D: TImDiagram; const A: TImArgs; CanvasW, CanvasH: Integer;
  const DefTheme: string; out Err: string): Boolean;
procedure ImDiagramAddNode(var D: TImDiagram; const A: TImArgs);
procedure ImDiagramAddEdge(var D: TImDiagram; const A: TImArgs);
procedure ImDiagramAddLane(var D: TImDiagram; const A: TImArgs);
function ImDiagramFindNode(const D: TImDiagram; const Id: string): Integer;
function ImDiagramRender(S: TImSurface; var D: TImDiagram; out Err: string): Boolean;

procedure ImPlanInit(var B: TImPlan);
function ImPlanBegin(var B: TImPlan; const A: TImArgs; CanvasW, CanvasH: Integer;
  const DefTheme: string; out Err: string): Boolean;
procedure ImPlanAddItem(var B: TImPlan; const Kind: string; const A: TImArgs);
function ImPlanRender(S: TImSurface; var B: TImPlan; out Err: string): Boolean;

function ImRenderKLine(S: TImSurface; const A: TImArgs; const DefTheme: string;
  out Err: string): Boolean;
function ImRenderChart(S: TImSurface; const A: TImArgs; const DefTheme: string;
  out Err: string): Boolean;

implementation

const
  CycleColors: array [0 .. 7] of TImRGBA = (
    (R: 56; G: 189; B: 248; A: 255),
    (R: 167; G: 139; B: 250; A: 255),
    (R: 52; G: 211; B: 153; A: 255),
    (R: 251; G: 191; B: 36; A: 255),
    (R: 251; G: 113; B: 133; A: 255),
    (R: 34; G: 211; B: 238; A: 255),
    (R: 249; G: 115; B: 22; A: 255),
    (R: 96; G: 165; B: 250; A: 255));

function MaxF(const A, B: Single): Single; inline;
begin
  if A > B then Result := A else Result := B;
end;

function MinF(const A, B: Single): Single; inline;
begin
  if A < B then Result := A else Result := B;
end;

function ChooseF(Cond: Boolean; const A, B: Single): Single; inline;
begin
  if Cond then Result := A else Result := B;
end;

function ClampF(const V, Lo, Hi: Single): Single; inline;
begin
  if V < Lo then Result := Lo
  else if V > Hi then Result := Hi
  else Result := V;
end;

function ParseCol(const S: string; const Def: TImRGBA): TImRGBA;
begin
  Result := Def;
  if ImTrim(S) = '' then
      Exit;
  if not ImHex(ImTrim(S), Result) and not ImNamedColor(ImTrim(S), Result) then
      Result := Def;
end;

function PosS2(const A: TImArgs; Idx: Integer; const Key, Def: string): string;
begin
  if ImArgHas(A, Key) then
      Result := ImArg(A, Key, Def)
  else
      Result := ImArgAt(A, Idx, Def);
end;

function PosF2(const A: TImArgs; Idx: Integer; const Key: string; Def: Single): Single;
begin
  if ImArgHas(A, Key) then
      Result := ImArgFloat(A, Key, Def)
  else
      Result := ImStrToFloatDef(ImArgAt(A, Idx, ''), Def);
end;

function IntToS(I: Integer): string;
begin
  Result := IntToStr(I);
end;

{ Splits S on any character in Seps, trimming each piece and skipping empties. }
function SplitLoose(const S: string; const Seps: string): TImStringArray;
var
  I, Start, N, Cnt: Integer;
  Ch: Char;
  Part: string;
begin
  SetLength(Result, 0);
  Cnt := 0;
  N := Length(S);
  Start := 1;
  for I := 1 to N + 1 do
    begin
      if I <= N then
        begin
          Ch := S[I];
          if Pos(Ch, Seps) = 0 then
              Continue;
        end;
      Part := ImTrim(Copy(S, Start, I - Start));
      if Part <> '' then
        begin
          if Cnt >= Length(Result) then
              SetLength(Result, Cnt + 8);
          Result[Cnt] := Part;
          Inc(Cnt);
        end;
      Start := I + 1;
    end;
  SetLength(Result, Cnt);
end;

function SplitDecimal(const S: string): TImStringArray;
begin
  Result := SplitLoose(S, ',;|'#10#13#9' ');
end;

function ParseFloatAt(const A: TImStringArray; Idx: Integer; Def: Single): Single;
begin
  if (Idx < 0) or (Idx > High(A)) then
      Exit(Def);
  Result := ImStrToFloatDef(A[Idx], Def);
end;

function PointInRect(const P: TVec2; const X, Y, W, H: Single): Boolean;
begin
  Result := (P[0] >= X) and (P[0] <= X + W) and (P[1] >= Y) and (P[1] <= Y + H);
end;

function NiceStep(const Span: Single; Want: Integer): Single;
var
  Raw, Mag, Norm: Single;
begin
  if Want < 1 then Want := 4;
  if Span <= 0 then Exit(1);
  Raw := Span / Want;
  Mag := Power(10, Floor(Log10(Raw)));
  Norm := Raw / Mag;
  if Norm <= 1.2 then Result := 1 * Mag
  else if Norm <= 2 then Result := 2 * Mag
  else if Norm <= 5 then Result := 5 * Mag
  else Result := 10 * Mag;
end;

function FormatCompact(V: Single): string;
var
  AV: Single;
begin
  AV := Abs(V);
  if AV >= 100000000 then Result := FormatFloat('0.##', V / 100000000) + '亿'
  else if AV >= 10000 then Result := FormatFloat('0.##', V / 10000) + '万'
  else if AV >= 100 then Result := FormatFloat('0', V)
  else if AV >= 10 then Result := FormatFloat('0.#', V)
  else Result := FormatFloat('0.##', V);
end;

procedure DrawPanel(S: TImSurface; X, Y, W, H, R: Single; const P: TImPalette;
  const FillC, StrokeC: TImRGBA; DrawShadow: Boolean);
var
  F1, F2: TImRGBA;
begin
  if DrawShadow and P.Dark then
      S.ShadowRoundRect(X, Y, W, H, R, 20, ImRGBA(0, 0, 0, 255), 0, 10);
  F1 := FillC;
  F2 := ImMix(FillC, P.Bg2, 0.30);
  S.RoundRectEx(X, Y, W, H, R, F1, F2, True, 135, StrokeC, 1.4, 0, ImRGBA(0, 0, 0, 255), 0, 0, 1, 0);
end;

{ =========================================================================== }
{ Diagram block                                                               }
{ =========================================================================== }

procedure ImDiagramInit(var D: TImDiagram);
begin
  FillChar(D, SizeOf(D), 0);
  D.Active := False;
  D.Kind := 'flow';
  D.Layout := '';
  D.Theme := '';
  D.BgSpec := '';
  D.NodeW := 230;
  D.NodeH := 86;
  D.GapX := 60;
  D.GapY := 46;
  D.Size := 19;
  D.TitleSize := 30;
  D.SubtitleSize := 16;
  D.Columns := 0;
  D.Pad := 34;
  D.Radius := 24;
  D.ShowGrid := False;
end;

function ImDiagramBegin(var D: TImDiagram; const A: TImArgs; CanvasW, CanvasH: Integer;
  const DefTheme: string; out Err: string): Boolean;
var
  K, L: string;
begin
  ImDiagramInit(D);
  Err := '';
  D.Active := True;
  D.Kind := LowerCase(ImTrim(ImArg(A, 'type', ImArg(A, 'kind', ImArg(A, 'mode', ImArgAt(A, 0, 'flow'))))));
  D.Title := ImArg(A, 'title', '');
  D.Subtitle := ImArg(A, 'subtitle', ImArg(A, 'sub', ''));
  D.Layout := LowerCase(ImTrim(ImArg(A, 'layout', ImArg(A, 'dir', ''))));
  D.Theme := ImArg(A, 'theme', DefTheme);
  D.BgSpec := ImArg(A, 'bg', ImArg(A, 'fill', ''));
  D.Query := ImArg(A, 'font', ImArg(A, 'fontname', ImArg(A, 'family', '')));
  D.HasX := ImArgHas(A, 'x'); D.HasY := ImArgHas(A, 'y');
  D.HasW := ImArgHas(A, 'w'); D.HasH := ImArgHas(A, 'h');
  D.X := ImArgFloat(A, 'x', 48);
  D.Y := ImArgFloat(A, 'y', 48);
  D.W := ImArgFloat(A, 'w', CanvasW - D.X * 2);
  D.H := ImArgFloat(A, 'h', CanvasH - D.Y * 2);
  if D.W < 100 then D.W := CanvasW - D.X * 2;
  if D.H < 100 then D.H := CanvasH - D.Y * 2;
  D.NodeW := ImArgFloat(A, 'nodew', ImArgFloat(A, 'node_w', 230));
  D.NodeH := ImArgFloat(A, 'nodeh', ImArgFloat(A, 'node_h', 86));
  D.GapX := ImArgFloat(A, 'gapx', ImArgFloat(A, 'gap', 60));
  D.GapY := ImArgFloat(A, 'gapy', ImArgFloat(A, 'gap', 46));
  D.Size := ImArgFloat(A, 'size', 19);
  D.TitleSize := ImArgFloat(A, 'titlesize', 30);
  D.SubtitleSize := ImArgFloat(A, 'subtitlesize', 16);
  D.Columns := ImArgInt(A, 'cols', ImArgInt(A, 'columns', 0));
  D.Pad := ImArgFloat(A, 'pad', 34);
  D.Radius := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', 24));
  D.ShowGrid := ImArgBool(A, 'grid', False);

  L := D.Layout;
  if L = '' then
    begin
      if (D.Kind = 'structure') or (D.Kind = 'org') or (D.Kind = 'tree') or (D.Kind = 'mindmap') or (D.Kind = 'hierarchy') then
          L := 'TB'
      else if D.Kind = 'architecture' then
          L := 'TB'
      else
          L := 'LR';
    end;
  K := D.Kind;
  if (K = 'flow') or (K = 'flowchart') or (K = 'process') or (K = 'logic') or (K = 'logicflow') then
    begin
      if D.Layout = '' then D.Layout := 'LR';
    end
  else if (K = 'business') or (K = 'bpmn') or (K = 'swimlane') or (K = 'economic') or (K = 'economy') or (K = 'valueflow') then
    begin
      if D.Layout = '' then D.Layout := 'LR';
    end;
  D.Layout := L;
  Result := True;
end;

procedure ImDiagramAddNode(var D: TImDiagram; const A: TImArgs);
var
  N: TImDiagramNode;
  Idx, I: Integer;
  S: string;
begin
  FillChar(N, SizeOf(N), 0);
  N.Shape := 'round';
  if ImArgHas(A, 'id') or ImArgHas(A, 'key') then
    begin
      N.Id := ImArg(A, 'id', ImArg(A, 'key', ''));
      N.Text := ImArg(A, 'text', ImArgAt(A, 0, ''));
    end
  else
    begin
      N.Id := ImTrim(ImArgAt(A, 0, ''));
      N.Text := ImArg(A, 'text', ImArgAt(A, 1, ''));
    end;
  if N.Id = '' then
      N.Id := 'n' + IntToS(Length(D.Nodes) + 1);
  if N.Text = '' then
      N.Text := N.Id;
  N.Shape := LowerCase(ImTrim(ImArg(A, 'shape', ImArg(A, 'type', 'round'))));
  N.Lane := ImArg(A, 'lane', '');
  N.Tag := ImArg(A, 'tag', ImArg(A, 'badge', ''));
  N.Query := ImArg(A, 'font', ImArg(A, 'fontname', ImArg(A, 'family', '')));
  N.ColorSpec := ImArg(A, 'accent', ImArg(A, 'color', ImArg(A, 'stroke', '')));
  N.FillSpec := ImArg(A, 'fill', ImArg(A, 'bg', ''));
  N.TextSpec := ImArg(A, 'textcolor', ImArg(A, 'ink', ''));
  N.HasPos := ImArgHas(A, 'x') and ImArgHas(A, 'y');
  N.X := ImArgFloat(A, 'x', 0);
  N.Y := ImArgFloat(A, 'y', 0);
  N.HasW := ImArgHas(A, 'w');
  N.HasH := ImArgHas(A, 'h');
  N.W := ImArgFloat(A, 'w', D.NodeW);
  N.H := ImArgFloat(A, 'h', D.NodeH);
  if (N.Shape = 'diamond') or (N.Shape = 'decision') then
    begin
      if not N.HasW then N.W := D.NodeW * 1.25;
      if not N.HasH then N.H := D.NodeH * 1.25;
    end;
  N.HasLevel := ImArgHas(A, 'level') or ImArgHas(A, 'rank');
  N.Level := ImArgInt(A, 'level', ImArgInt(A, 'rank', 0));
  N.Size := ImArgFloat(A, 'size', D.Size);
  if N.W < 30 then N.W := D.NodeW;
  if N.H < 24 then N.H := D.NodeH;

  { Update an existing node with the same id instead of duplicating it. }
  Idx := ImDiagramFindNode(D, N.Id);
  if Idx >= 0 then
    begin
      S := D.Nodes[Idx].Id;
      N.Id := S;
      D.Nodes[Idx] := N;
    end
  else
    begin
      I := Length(D.Nodes);
      SetLength(D.Nodes, I + 1);
      D.Nodes[I] := N;
    end;
end;

procedure ImDiagramAddEdge(var D: TImDiagram; const A: TImArgs);
var
  E: TImDiagramEdge;
  I: Integer;
begin
  FillChar(E, SizeOf(E), 0);
  if ImArgHas(A, 'from') or ImArgHas(A, 'to') then
    begin
      E.FromId := ImTrim(ImArg(A, 'from', ImArg(A, 'source', ImArgAt(A, 0, ''))));
      E.ToId := ImTrim(ImArg(A, 'to', ImArg(A, 'target', ImArgAt(A, 1, ''))));
    end
  else
    begin
      E.FromId := ImTrim(ImArgAt(A, 0, ''));
      E.ToId := ImTrim(ImArgAt(A, 1, ''));
    end;
  { tolerate "edge a -> b" where '->' becomes an extra positional token }
  if (E.ToId = '->') or (E.ToId = 'to') then
      E.ToId := ImTrim(ImArgAt(A, 2, ''));
  E.LabelS := ImArg(A, 'label', ImArg(A, 'text', ''));
  E.Style := LowerCase(ImTrim(ImArg(A, 'style', ImArg(A, 'dash', 'solid'))));
  E.Route := LowerCase(ImTrim(ImArg(A, 'route', ImArg(A, 'wire', ''))));
  E.ColorSpec := ImArg(A, 'color', ImArg(A, 'accent', ''));
  E.Query := ImArg(A, 'font', ImArg(A, 'fontname', ''));
  E.LW := ImArgFloat(A, 'lw', ImArgFloat(A, 'width', 2.6));
  E.Curve := ImArgFloat(A, 'curve', ImArgFloat(A, 'bend', 0));
  E.Opacity := ImArgFloat(A, 'opacity', 1);
  E.Size := ImArgFloat(A, 'size', Max(12, D.Size * 0.78));
  E.Arrow := ImArgBool(A, 'arrow', True);
  E.Double := ImArgBool(A, 'double', ImArgBool(A, 'both', False));
  E.LabelBgSpec := ImArg(A, 'labelbg', ImArg(A, 'labelcolor', ''));
  E.HasLabelBg := ImTrim(E.LabelBgSpec) <> '';
  I := Length(D.Edges);
  SetLength(D.Edges, I + 1);
  D.Edges[I] := E;
end;

procedure ImDiagramAddLane(var D: TImDiagram; const A: TImArgs);
var
  L: TImDiagramLane;
  I: Integer;
begin
  FillChar(L, SizeOf(L), 0);
  L.Name := PosS2(A, 0, 'name', ImArg(A, 'label', ImArg(A, 'title', '')));
  L.Height := ImArgFloat(A, 'h', ImArgFloat(A, 'height', 0));
  L.ColorSpec := ImArg(A, 'color', ImArg(A, 'accent', ''));
  if L.Name = '' then
      L.Name := 'Lane ' + IntToS(Length(D.Lanes) + 1);
  I := Length(D.Lanes);
  SetLength(D.Lanes, I + 1);
  D.Lanes[I] := L;
end;

function ImDiagramFindNode(const D: TImDiagram; const Id: string): Integer;
var
  I: Integer;
begin
  for I := 0 to High(D.Nodes) do
      if LowerCase(D.Nodes[I].Id) = LowerCase(ImTrim(Id)) then
          Exit(I);
  Result := -1;
end;

function NodeTintColor(const D: TImDiagram; Idx: Integer): TImRGBA;
begin
  if ImTrim(D.Nodes[Idx].ColorSpec) <> '' then
      Result := ParseCol(D.Nodes[Idx].ColorSpec, CycleColors[Idx mod Length(CycleColors)])
  else
      Result := CycleColors[Idx mod Length(CycleColors)];
end;

procedure DrawArrowHead(S: TImSurface; const Tip, FromPt: TVec2; H: Single;
  const C: TImRGBA; Op: Single);
var
  DX, DY, L, NX, NY: Single;
  Tri: array [0 .. 2] of TVec2;
begin
  if H <= 0.5 then Exit;
  DX := Tip[0] - FromPt[0];
  DY := Tip[1] - FromPt[1];
  L := Sqrt(DX * DX + DY * DY);
  if L < 0.001 then Exit;
  DX := DX / L; DY := DY / L;
  NX := -DY; NY := DX;
  Tri[0][0] := Tip[0]; Tri[0][1] := Tip[1];
  Tri[1][0] := Tip[0] - DX * H + NX * H * 0.45;
  Tri[1][1] := Tip[1] - DY * H + NY * H * 0.45;
  Tri[2][0] := Tip[0] - DX * H - NX * H * 0.45;
  Tri[2][1] := Tip[1] - DY * H - NY * H * 0.45;
  S.Polygon(Tri, C, C, Op, False, 0);
end;

procedure DrawStyledSegment(S: TImSurface; X1, Y1, X2, Y2, LW, Op: Single;
  const C: TImRGBA; const Style: string);
var
  DX, DY, Len, Pos, Dash, Gap, T0, T1: Single;
begin
  if Style = 'dashed' then
    begin
      Dash := Max(10, LW * 4.0); Gap := Max(6, LW * 2.6);
    end
  else if Style = 'dotted' then
    begin
      Dash := Max(1.5, LW * 0.6); Gap := Max(5, LW * 2.2);
    end
  else
    begin
      S.Line(X1, Y1, X2, Y2, C, LW, Op, True);
      Exit;
    end;
  DX := X2 - X1; DY := Y2 - Y1;
  Len := Sqrt(DX * DX + DY * DY);
  if Len < 0.01 then Exit;
  Pos := 0;
  while Pos < Len do
    begin
      T0 := Pos / Len;
      T1 := MinF(1, (Pos + Dash) / Len);
      S.Line(X1 + DX * T0, Y1 + DY * T0, X1 + DX * T1, Y1 + DY * T1, C, LW, Op, True);
      Pos := Pos + Dash + Gap;
    end;
end;

procedure DrawStyledPath(S: TImSurface; const Pts: array of TVec2; LW, Op: Single;
  const C: TImRGBA; const Style: string; ArrowEnd, ArrowStart: Boolean; Head: Single);
var
  I, N: Integer;
  Pts2: array of TVec2;
  Last, Prev: TVec2;
begin
  N := Length(Pts);
  if N < 2 then Exit;
  { shorten the terminal segment so the arrow head tip stays crisp }
  SetLength(Pts2, N);
  for I := 0 to N - 1 do Pts2[I] := Pts[I];
  if ArrowEnd and (Head > 0.5) then
    begin
      Last := Pts2[N - 1]; Prev := Pts2[N - 2];
      if Sqrt(Sqr(Last[0] - Prev[0]) + Sqr(Last[1] - Prev[1])) > Head * 0.6 then
        begin
          Pts2[N - 1][0] := Last[0] - (Last[0] - Prev[0]) * (Head * 0.72 / Sqrt(Sqr(Last[0] - Prev[0]) + Sqr(Last[1] - Prev[1])));
          Pts2[N - 1][1] := Last[1] - (Last[1] - Prev[1]) * (Head * 0.72 / Sqrt(Sqr(Last[0] - Prev[0]) + Sqr(Last[1] - Prev[1])));
        end;
    end;
  for I := 0 to N - 2 do
      DrawStyledSegment(S, Pts2[I][0], Pts2[I][1], Pts2[I + 1][0], Pts2[I + 1][1], LW, Op, C, Style);
  if ArrowEnd then
      DrawArrowHead(S, Pts[N - 1], Pts[N - 2], Head, C, Op);
  if ArrowStart then
      DrawArrowHead(S, Pts[0], Pts[1], Head, C, Op);
end;

function ShapeBoundary(const N: TImDiagramNode; const NX, NY, TX, TY: Single): TVec2;
var
  CX, CY, DX, DY, HW, HH, T: Single;
  Sh: string;
begin
  CX := NX + N.W * 0.5;
  CY := NY + N.H * 0.5;
  DX := TX - CX;
  DY := TY - CY;
  HW := MaxF(10, N.W * 0.5);
  HH := MaxF(8, N.H * 0.5);
  Sh := LowerCase(N.Shape);
  if (Abs(DX) < 0.001) and (Abs(DY) < 0.001) then
    begin
      Result[0] := CX; Result[1] := CY; Exit;
    end;
  if (Sh = 'diamond') or (Sh = 'decision') then
    begin
      T := Abs(DX) / HW + Abs(DY) / HH;
      if T < 0.001 then T := 1 else T := 1 / T;
    end
  else if (Sh = 'ellipse') or (Sh = 'circle') or (Sh = 'cloud') then
    begin
      T := Sqrt(Sqr(DX / HW) + Sqr(DY / HH));
      if T < 0.001 then T := 1 else T := 1 / T;
    end
  else
    begin
      if Abs(DX) / HW > Abs(DY) / HH then
        begin
          if Abs(DX) < 0.001 then T := 0 else T := HW / Abs(DX);
        end
      else
        begin
          if Abs(DY) < 0.001 then T := 0 else T := HH / Abs(DY);
        end;
    end;
  Result[0] := CX + DX * T;
  Result[1] := CY + DY * T;
end;

procedure DrawNodeShape(S: TImSurface; const N: TImDiagramNode; const X, Y, W, H: Single;
  const Accent, FillC, StrokeC: TImRGBA; const P: TImPalette; Op: Single);
var
  CX, CY, R, IX: Single;
  Pts, Pts2: array of TVec2;
  Sh: string;
  F2: TImRGBA;

  procedure ClosedPoly(const Arr: array of TVec2; const Fill, Stroke: TImRGBA; SW: Single);
  var
      J: Integer;
  begin
    S.Polygon(Arr, Fill, Fill, Op, False, 0);
    SetLength(Pts2, Length(Arr) + 1);
    for J := 0 to High(Arr) do Pts2[J] := Arr[J];
    Pts2[Length(Arr)] := Arr[0];
    S.Polyline(Pts2, Stroke, SW, Op);
  end;

begin
  Sh := LowerCase(N.Shape);
  CX := X + W * 0.5;
  CY := Y + H * 0.5;
  F2 := ImMix(FillC, Accent, 0.18);
  if Sh = 'diamond' then Sh := 'diamond'
  else if Sh = 'decision' then Sh := 'diamond';

  if (Sh = 'diamond') then
    begin
      SetLength(Pts, 4);
      Pts[0][0] := CX; Pts[0][1] := Y;
      Pts[1][0] := X + W; Pts[1][1] := CY;
      Pts[2][0] := CX; Pts[2][1] := Y + H;
      Pts[3][0] := X; Pts[3][1] := CY;
      ClosedPoly(Pts, FillC, StrokeC, 2.2);
    end
  else if Sh = 'hex' then
    begin
      SetLength(Pts, 6);
      Pts[0][0] := X + W * 0.16; Pts[0][1] := Y;
      Pts[1][0] := X + W * 0.84; Pts[1][1] := Y;
      Pts[2][0] := X + W; Pts[2][1] := CY;
      Pts[3][0] := X + W * 0.84; Pts[3][1] := Y + H;
      Pts[4][0] := X + W * 0.16; Pts[4][1] := Y + H;
      Pts[5][0] := X; Pts[5][1] := CY;
      ClosedPoly(Pts, FillC, StrokeC, 2.2);
    end
  else if (Sh = 'parallelogram') or (Sh = 'data') or (Sh = 'input') then
    begin
      if Sh = 'parallelogram' then IX := W * 0.16 else IX := W * 0.10;
      SetLength(Pts, 4);
      Pts[0][0] := X + IX; Pts[0][1] := Y;
      Pts[1][0] := X + W; Pts[1][1] := Y;
      Pts[2][0] := X + W - IX; Pts[2][1] := Y + H;
      Pts[3][0] := X; Pts[3][1] := Y + H;
      ClosedPoly(Pts, FillC, StrokeC, 2.2);
    end
  else if (Sh = 'ellipse') or (Sh = 'cloud') then
    begin
      S.Ellipse(CX, CY, W * 0.5, H * 0.5, FillC, F2, False, Op);
      S.StrokeEllipse(CX, CY, W * 0.5, H * 0.5, StrokeC, 2.2, Op);
    end
  else if Sh = 'circle' then
    begin
      S.Ellipse(CX, CY, MinF(W, H) * 0.5, MinF(W, H) * 0.5, FillC, F2, False, Op);
      S.StrokeEllipse(CX, CY, MinF(W, H) * 0.5, MinF(W, H) * 0.5, StrokeC, 2.2, Op);
    end
  else if (Sh = 'pill') or (Sh = 'terminator') or (Sh = 'start') or (Sh = 'end') then
    begin
      R := H * 0.5;
      S.RoundRectEx(X, Y, W, H, R, FillC, F2, True, 135, StrokeC, 2.2, 0, ImRGBA(0, 0, 0, 255), 0, 0, Op, 0);
    end
  else if Sh = 'cylinder' then
    begin
      S.RoundRectEx(X, Y + 6, W, H - 6, 12, FillC, F2, True, 135, StrokeC, 2.0, 0, ImRGBA(0, 0, 0, 255), 0, 0, Op, 0);
      S.Ellipse(CX, Y + 14, W * 0.5, 14, ImMix(FillC, Accent, 0.28), FillC, False, Op);
      S.StrokeEllipse(CX, Y + 14, W * 0.5, 14, StrokeC, 2.0, Op);
    end
  else if (Sh = 'document') or (Sh = 'file') then
    begin
      SetLength(Pts, 5);
      Pts[0][0] := X; Pts[0][1] := Y;
      Pts[1][0] := X + W; Pts[1][1] := Y;
      Pts[2][0] := X + W; Pts[2][1] := Y + H - 12;
      Pts[3][0] := X + W * 0.72; Pts[3][1] := Y + H;
      Pts[4][0] := X + W * 0.40; Pts[4][1] := Y + H - 12;
      SetLength(Pts, 7);
      Pts[5][0] := X; Pts[5][1] := Y + H;
      Pts[6][0] := X; Pts[6][1] := Y;
      S.Polygon(Pts, FillC, F2, Op, False, 0);
      S.Polyline(Pts, StrokeC, 2.2, Op);
    end
  else if Sh = 'subroutine' then
    begin
      S.RoundRectEx(X, Y, W, H, 12, FillC, F2, True, 135, StrokeC, 2.2, 0, ImRGBA(0, 0, 0, 255), 0, 0, Op, 0);
      S.Line(X + 16, Y + 10, X + 16, Y + H - 10, StrokeC, 1.8, Op, False);
      S.Line(X + W - 16, Y + 10, X + W - 16, Y + H - 10, StrokeC, 1.8, Op, False);
    end
  else if (Sh = 'box') or (Sh = 'rect') or (Sh = 'rectangle') then
    begin
      S.RoundRectEx(X, Y, W, H, 4, FillC, F2, True, 135, StrokeC, 2.2, 0, ImRGBA(0, 0, 0, 255), 0, 0, Op, 0);
    end
  else
    begin
      { default: soft round node with accent bar on the left }
      S.RoundRectEx(X, Y, W, H, 14, FillC, F2, True, 135, StrokeC, 2.2, 0, ImRGBA(0, 0, 0, 255), 0, 0, Op, 0);
      S.RoundRect(X + 3, Y + 12, 4, H - 24, 2, Accent, Accent, False, 0, Op, 0);
    end;
end;

procedure DrawCenteredText(S: TImSurface; const Txt: string; X, Y, W, H, Sz: Single;
  const C: TImRGBA; Op: Single; BoldStyle: Boolean = False);
var
  Lines: TImStringArray;
  I: Integer;
  LineH, TotalH, StartY, CX: Single;
begin
  if Txt = '' then Exit;
  Lines := S.WrapLines(Txt, Sz, Max(20, W));
  LineH := Sz * 1.32;
  TotalH := (Length(Lines) - 1) * LineH + Sz * 0.95;
  StartY := Y + (H - TotalH) * 0.5;
  CX := X + W * 0.5;
  for I := 0 to High(Lines) do
    begin
      if Lines[I] <> '' then
        begin
          if BoldStyle then
              S.TextEx(Lines[I], CX + 0.5, StartY + I * LineH + 0.5, Sz, ImRGBA(0, 0, 0, 0), Op, 1, ImTextFxInit);
          S.Text(Lines[I], CX, StartY + I * LineH, Sz, C, Op, 1, False);
        end;
    end;
end;

function ImDiagramRender(S: TImSurface; var D: TImDiagram; out Err: string): Boolean;
var
  P: TImPalette;
  X, Y, W, H, Pad, HeadH, CX0, CY0, CW, CH: Single;
  PanelFill, PanelStroke, TitleC, SubC, GridC: TImRGBA;
  I, J, N, E, MaxRank, Iter, K, Cols, Row, Col: Integer;
  Ranks: array of Integer;
  LaneOf: array of Integer;
  LaneTop, LaneH, LaneBodyTop: array of Single;
  AutoXs, AutoYs: array of Single;
  NodePosX, NodePosY: array of Single;
  HeadW, HeadHh, HeadGap, EdgeC: Single;
  Accent, FillC, StrokeC, TxtC, EdgeCol, LabelBg, LabelTxt: TImRGBA;
  Sh: string;
  P1, P2, Mid: TVec2;
  Route: string;
  Path: array of TVec2;
  SX, SY, TX, TY, DX, DY, OutLen, MidX, MidY: Single;
  HasEdge: Boolean;
  V: Single;
  Reach: array of Byte;
  Pass: Integer;
  IsBack: Boolean;
  ChanX, CtrX, CtrY: Single;
  Order, Pos, StackNode, StackEdge: array of Integer;
  Top, CurEdge, OrdLen, UIdx, VIdx: Integer;
  EdgeRoutes: array of string;
  AutoIndeg, AutoQueue: array of Integer;
  function HeaderBottom: Single;
  begin
    Result := Y + Pad;
  end;
  function FindIdx(const Id: string): Integer;
  var
      Q: Integer;
  begin
    for Q := 0 to High(D.Nodes) do
        if LowerCase(D.Nodes[Q].Id) = LowerCase(Id) then
            Exit(Q);
    Result := -1;
  end;
begin
  Err := '';
  Result := True;
  P := ImPaletteOf(D.Theme);
  X := D.X; Y := D.Y; W := D.W; H := D.H;
  Pad := MaxF(16, D.Pad);
  N := Length(D.Nodes);
  if N = 0 then
    begin
      Err := 'diagram has no nodes';
      Result := False;
      Exit;
    end;

  if D.BgSpec <> '' then PanelFill := ParseCol(D.BgSpec, P.CardC)
  else PanelFill := P.CardC;
  PanelStroke := P.StrokeC;
  TitleC := P.TextC;
  SubC := P.SubC;
  GridC := P.Accent1;
  HeadH := 0;
  if (D.Title <> '') or (D.Subtitle <> '') then
    begin
      HeadH := Pad * 0.55 + D.TitleSize * 1.85 + D.SubtitleSize * 1.5 + 14;
      if D.Title = '' then HeadH := Pad * 0.55 + D.SubtitleSize * 1.5 + 14;
    end;

  DrawPanel(S, X, Y, W, H, D.Radius, P, PanelFill, PanelStroke, True);
  if D.ShowGrid then
      S.Grid(X + 12, Y + HeadH, W - 24, H - HeadH - 12, 36, GridC, 1, 0.06);

  { Header }
  if D.Title <> '' then
    begin
      S.RoundRect(X + Pad, Y + Pad * 0.55 + 2, 5, D.TitleSize * 0.96, 2.5, P.Accent1, P.Accent2, False, 0, 1, 0);
      S.Text(D.Title, X + Pad + 18, Y + Pad * 0.55, D.TitleSize, TitleC, 1, 0, False);
    end;
  if D.Subtitle <> '' then
    begin
      if D.Title <> '' then
          S.Text(D.Subtitle, X + Pad + 18, Y + Pad * 0.55 + D.TitleSize * 1.85, D.SubtitleSize, SubC, 0.95, 0, False)
      else
          S.Text(D.Subtitle, X + Pad + 18, Y + Pad * 0.55, D.SubtitleSize, SubC, 0.95, 0, False);
    end;

  CX0 := X + Pad;
  CY0 := Y + HeadH + Pad * 0.55;
  CW := W - Pad * 2;
  CH := Y + H - Pad - CY0;
  if CW < 40 then CW := 40;
  if CH < 40 then CH := 40;

  { Lanes (swimlanes) }
  SetLength(LaneOf, N);
  for I := 0 to N - 1 do LaneOf[I] := -1;
  SetLength(LaneTop, Length(D.Lanes));
  SetLength(LaneH, Length(D.Lanes));
  SetLength(LaneBodyTop, Length(D.Lanes));
  if Length(D.Lanes) > 0 then
    begin
      K := Length(D.Lanes);
      HeadGap := 0;
      for I := 0 to K - 1 do HeadGap := HeadGap + D.Lanes[I].Height;
      if HeadGap <= 0 then
        begin
          for I := 0 to K - 1 do D.Lanes[I].Height := CH / K;
        end
      else
        begin
          for I := 0 to K - 1 do
              if D.Lanes[I].Height <= 0 then
                  D.Lanes[I].Height := (CH - HeadGap) / K;
        end;
      HeadGap := 0;
      for I := 0 to K - 1 do
        begin
          LaneTop[I] := HeadGap;
          LaneH[I] := D.Lanes[I].Height;
          LaneBodyTop[I] := HeadGap + 38;
          HeadGap := HeadGap + LaneH[I];
        end;
      for I := 0 to N - 1 do
        begin
          if D.Nodes[I].Lane <> '' then
            begin
              for J := 0 to K - 1 do
                  if LowerCase(D.Lanes[J].Name) = LowerCase(D.Nodes[I].Lane) then
                      LaneOf[I] := J;
            end;
          if LaneOf[I] < 0 then
              LaneOf[I] := 0;
        end;
    end;

  { Rank / layer computation: DFS back-edge-safe longest path (cycles ignored) }
  SetLength(Ranks, N);
  for I := 0 to N - 1 do
    begin
      if D.Nodes[I].HasLevel then Ranks[I] := D.Nodes[I].Level else Ranks[I] := 0;
    end;
  SetLength(Reach, N);       { state: 0 white, 1 gray, 2 black }
  SetLength(Order, N);
  SetLength(Pos, N);
  SetLength(StackNode, N + 1);
  SetLength(StackEdge, N + 1);
  for I := 0 to N - 1 do begin Reach[I] := 0; Pos[I] := 0; end;
  OrdLen := 0;
  for I := 0 to N - 1 do
    if Reach[I] = 0 then
      begin
        Top := 0;
        StackNode[0] := I;
        StackEdge[0] := 0;
        Reach[I] := 1;
        while Top >= 0 do
          begin
            UIdx := StackNode[Top];
            CurEdge := StackEdge[Top];
            VIdx := -1;
            while CurEdge <= High(D.Edges) do
              begin
                K := FindIdx(D.Edges[CurEdge].FromId);
                J := FindIdx(D.Edges[CurEdge].ToId);
                Inc(CurEdge);
                if (K = UIdx) and (J >= 0) and (J <> UIdx) then
                  begin
                    VIdx := J;
                    Break;
                  end;
              end;
            StackEdge[Top] := CurEdge;
            if VIdx >= 0 then
              begin
                if Reach[VIdx] = 0 then
                  begin
                    Reach[VIdx] := 1;
                    Inc(Top);
                    StackNode[Top] := VIdx;
                    StackEdge[Top] := 0;
                  end;
              end
            else
              begin
                Reach[UIdx] := 2;
                Order[OrdLen] := UIdx;
                Pos[UIdx] := OrdLen;
                Inc(OrdLen);
                Dec(Top);
              end;
          end;
      end;
  for Pass := OrdLen - 1 downto 0 do
    begin
      UIdx := Order[Pass];
      for E := 0 to High(D.Edges) do
        begin
          K := FindIdx(D.Edges[E].FromId);
          J := FindIdx(D.Edges[E].ToId);
          if (K = UIdx) and (J >= 0) and (J <> K) then
            begin
              { skip DFS back edges: targets later in postorder are ancestors }
              if Pos[J] <= Pos[K] then
                if Ranks[J] < Ranks[K] + 1 then Ranks[J] := Ranks[K] + 1;
            end;
        end;
    end;
  MaxRank := 0;
  for I := 0 to N - 1 do
      if Ranks[I] > MaxRank then MaxRank := Ranks[I];

  SetLength(NodePosX, N);
  SetLength(NodePosY, N);
  for I := 0 to N - 1 do
    begin
      NodePosX[I] := D.Nodes[I].X;
      NodePosY[I] := D.Nodes[I].Y;
    end;

  { Pick a fitting orientation when layers are too numerous for LR. }
  if (Length(D.Lanes) = 0) and (MaxRank > 0) and ((D.Layout = 'LR') or (D.Layout = 'RL')) then
    begin
      HeadW := 0; HeadHh := 0;
      for I := 0 to N - 1 do
        begin
          if D.Nodes[I].W > HeadW then HeadW := D.Nodes[I].W;
          if D.Nodes[I].H > HeadHh then HeadHh := D.Nodes[I].H;
        end;
      DX := (MaxRank + 1) * HeadW + MaxRank * 32;
      if DX > CW then
        begin
          DY := (CH - 16) / (MaxRank + 1);
          if DY >= 60 then
            begin
              D.Layout := 'TB';
            end
          else
            begin
              V := (CW - 24 - MaxRank * 24) / MaxF(1, (MaxRank + 1) * HeadW);
              if V < 1 then
                for I := 0 to N - 1 do
                    if not D.Nodes[I].HasPos then
                        D.Nodes[I].W := MaxF(88, D.Nodes[I].W * V);
            end;
        end;
    end;

  if Length(D.Lanes) > 0 then
    begin
      { Swimlanes: columns follow rank, rows follow lane. }
      DX := (CW - 56) / Max(1, MaxRank + 1);
      for I := 0 to N - 1 do
        begin
          if D.Nodes[I].HasPos then Continue;
          if D.Nodes[I].W > DX * 0.74 then
              D.Nodes[I].W := MaxF(88, DX * 0.74);
          V := LaneH[LaneOf[I]] - 38 - 24;
          if (V > 40) and (D.Nodes[I].H > V) then D.Nodes[I].H := V;
          if MaxRank = 0 then
            begin
              Row := 0;
              for J := 0 to I - 1 do
                  if LaneOf[J] = LaneOf[I] then Inc(Row);
              Col := Row;
            end
          else if D.Layout = 'RL' then
              Col := MaxRank - Ranks[I]
          else
              Col := Ranks[I];
          NodePosX[I] := 28 + Col * DX + (DX - D.Nodes[I].W) * 0.5;
          NodePosY[I] := LaneBodyTop[LaneOf[I]] + MaxF(4, (LaneH[LaneOf[I]] - 38 - D.Nodes[I].H) * 0.5);
        end;
    end
  else if MaxRank = 0 then
    begin
      Cols := D.Columns;
      if Cols <= 0 then
          Cols := Max(1, Ceil(Sqrt(N * 1.45)));
      if Cols > N then Cols := N;
      K := (N + Cols - 1) div Cols;
      for I := 0 to N - 1 do
        begin
          if D.Nodes[I].HasPos then Continue;
          Row := I div Cols;
          Col := I mod Cols;
          if D.Nodes[I].W > CW / Cols - 16 then
              D.Nodes[I].W := MaxF(90, CW / Cols - 20);
          if D.Nodes[I].H > CH / K - 16 then
              D.Nodes[I].H := MaxF(54, CH / K - 20);
          NodePosX[I] := Col * (CW / Cols) + (CW / Cols - D.Nodes[I].W) * 0.5;
          NodePosY[I] := Row * (CH / K) + (CH / K - D.Nodes[I].H) * 0.5;
        end;
    end
  else if (D.Layout = 'LR') or (D.Layout = 'RL') then
    begin
      { equal-width columns per rank }
      for I := 0 to N - 1 do
        begin
          if D.Nodes[I].HasPos then Continue;
          K := 0;
          for J := 0 to N - 1 do if Ranks[J] = Ranks[I] then Inc(K);
          Row := 0;
          for J := 0 to I - 1 do if Ranks[J] = Ranks[I] then Inc(Row);
          DX := CW / (MaxRank + 1);
          if D.Nodes[I].W > DX - 12 then
              D.Nodes[I].W := MaxF(88, DX - 16);
          NodePosX[I] := Ranks[I] * DX + (DX - D.Nodes[I].W) * 0.5;
          if D.Layout = 'RL' then
              NodePosX[I] := CW - (Ranks[I] + 1) * DX + (DX - D.Nodes[I].W) * 0.5;
          DY := CH / Max(1, K);
          if D.Nodes[I].H > DY - 10 then
              D.Nodes[I].H := MaxF(50, DY - 14);
          NodePosY[I] := Row * DY + (DY - D.Nodes[I].H) * 0.5;
        end;
    end
  else
    begin
      { TB / BT / tree / structure / architecture }
      for I := 0 to N - 1 do
        begin
          if D.Nodes[I].HasPos then Continue;
          K := 0;
          for J := 0 to N - 1 do if Ranks[J] = Ranks[I] then Inc(K);
          Col := 0;
          for J := 0 to I - 1 do if Ranks[J] = Ranks[I] then Inc(Col);
          DY := CH / (MaxRank + 1);
          if D.Nodes[I].H > DY * 0.62 then
              D.Nodes[I].H := MaxF(46, DY * 0.62);
          if D.Layout = 'BT' then
              NodePosY[I] := CH - (Ranks[I] + 1) * DY + (DY - D.Nodes[I].H) * 0.5
          else
              NodePosY[I] := Ranks[I] * DY + (DY - D.Nodes[I].H) * 0.5;
          if D.Nodes[I].W > (CW - 24 - (K - 1) * 20) / Max(1, K) then
              D.Nodes[I].W := MaxF(86, (CW - 24 - (K - 1) * 20) / K);
          HeadGap := 24;
          HeadW := K * D.Nodes[I].W + (K - 1) * HeadGap;
          NodePosX[I] := (CW - HeadW) * 0.5 + Col * (D.Nodes[I].W + HeadGap);
        end;
    end;

  { Lane backgrounds (behind edges and nodes) }
  for I := 0 to High(D.Lanes) do
    begin
      Accent := ParseCol(D.Lanes[I].ColorSpec, CycleColors[I mod Length(CycleColors)]);
      FillC := ImMix(PanelFill, Accent, 0.09);
      S.RoundRectEx(X + Pad - 8, CY0 + LaneTop[I] + 2, W - Pad * 2 + 16, LaneH[I] - 6, 14,
        FillC, FillC, False, 0, ImWithAlpha(Accent, 0.35), 1.2, 0, ImRGBA(0, 0, 0, 255), 0, 0, 0.95, 0);
      S.RoundRect(X + Pad + 4, CY0 + LaneTop[I] + 10, 4, 20, 2, Accent, Accent, False, 0, 1, 0);
      S.Text(D.Lanes[I].Name, X + Pad + 16, CY0 + LaneTop[I] + 8, 16, ImMix(P.TextC, Accent, 0.25), 1, 0, False);
    end;

  { Edges (drawn behind nodes) }
  SetLength(EdgeRoutes, Length(D.Edges));
  for E := 0 to High(D.Edges) do
    begin
      J := FindIdx(D.Edges[E].FromId);
      K := FindIdx(D.Edges[E].ToId);
      if (J < 0) or (K < 0) then
        begin
          Err := 'edge references unknown node: ' + D.Edges[E].FromId + ' -> ' + D.Edges[E].ToId;
          Result := False;
          Continue;
        end;
      SX := CX0 + NodePosX[J]; SY := CY0 + NodePosY[J];
      TX := CX0 + NodePosX[K]; TY := CY0 + NodePosY[K];
      if ImTrim(D.Edges[E].ColorSpec) <> '' then
          EdgeCol := ParseCol(D.Edges[E].ColorSpec, P.SubC)
      else
          EdgeCol := ImMix(P.SubC, CycleColors[J mod Length(CycleColors)], 0.55);
      HeadW := Max(9, D.Edges[E].LW * 4.2);
      Route := D.Edges[E].Route;
      if Route = '' then
        begin
          if D.Kind = 'architecture' then Route := 'ortho' else Route := 'straight';
        end;
      P1 := ShapeBoundary(D.Nodes[J], SX, SY, TX + D.Nodes[K].W * 0.5, TY + D.Nodes[K].H * 0.5);
      P2 := ShapeBoundary(D.Nodes[K], TX, TY, SX + D.Nodes[J].W * 0.5, SY + D.Nodes[J].H * 0.5);

      IsBack := Ranks[K] <= Ranks[J];
      if IsBack then
        begin
          ChanX := Max(SX + D.Nodes[J].W, TX + D.Nodes[K].W) + 70;
          if ChanX > CX0 + CW - 12 then
              ChanX := Min(SX, TX) - 70;
          if Abs(ChanX - SX) < Abs(ChanX - (SX + D.Nodes[J].W)) then
            begin
              P1[0] := SX; P1[1] := SY + D.Nodes[J].H * 0.5;
              P2[0] := TX; P2[1] := TY + D.Nodes[K].H * 0.5;
            end
          else
            begin
              P1[0] := SX + D.Nodes[J].W; P1[1] := SY + D.Nodes[J].H * 0.5;
              P2[0] := TX + D.Nodes[K].W; P2[1] := TY + D.Nodes[K].H * 0.5;
            end;
          SetLength(Path, 4);
          Path[0] := P1;
          Path[1][0] := ChanX; Path[1][1] := P1[1];
          Path[2][0] := ChanX; Path[2][1] := P2[1];
          Path[3] := P2;
          DrawStyledPath(S, Path, D.Edges[E].LW, D.Edges[E].Opacity, EdgeCol,
            D.Edges[E].Style, D.Edges[E].Arrow, D.Edges[E].Double, HeadW);
          Mid[0] := ChanX;
          Mid[1] := (P1[1] + P2[1]) * 0.5;
        end
      else if Route = 'ortho' then
        begin
          DX := (TX + D.Nodes[K].W * 0.5) - (SX + D.Nodes[J].W * 0.5);
          DY := (TY + D.Nodes[K].H * 0.5) - (SY + D.Nodes[J].H * 0.5);
          if Abs(DX) >= Abs(DY) then
            begin
              if DX >= 0 then
                begin
                  P1[0] := SX + D.Nodes[J].W; P2[0] := TX;
                end
              else
                begin
                  P1[0] := SX; P2[0] := TX + D.Nodes[K].W;
                end;
              P1[1] := SY + D.Nodes[J].H * 0.5;
              P2[1] := TY + D.Nodes[K].H * 0.5;
              MidX := (P1[0] + P2[0]) * 0.5;
              if Abs(P1[1] - P2[1]) < 2 then
                begin
                  SetLength(Path, 2);
                  Path[0] := P1; Path[1] := P2;
                end
              else
                begin
                  SetLength(Path, 4);
                  Path[0] := P1;
                  Path[1][0] := MidX; Path[1][1] := P1[1];
                  Path[2][0] := MidX; Path[2][1] := P2[1];
                  Path[3] := P2;
                end;
            end
          else
            begin
              if DY >= 0 then
                begin
                  P1[1] := SY + D.Nodes[J].H; P2[1] := TY;
                end
              else
                begin
                  P1[1] := SY; P2[1] := TY + D.Nodes[K].H;
                end;
              P1[0] := SX + D.Nodes[J].W * 0.5;
              P2[0] := TX + D.Nodes[K].W * 0.5;
              MidY := (P1[1] + P2[1]) * 0.5;
              if Abs(P1[0] - P2[0]) < 2 then
                begin
                  SetLength(Path, 2);
                  Path[0] := P1; Path[1] := P2;
                end
              else
                begin
                  SetLength(Path, 4);
                  Path[0] := P1;
                  Path[1][0] := P1[0]; Path[1][1] := MidY;
                  Path[2][0] := P2[0]; Path[2][1] := MidY;
                  Path[3] := P2;
                end;
            end;
          DrawStyledPath(S, Path, D.Edges[E].LW, D.Edges[E].Opacity, EdgeCol,
            D.Edges[E].Style, D.Edges[E].Arrow, D.Edges[E].Double, HeadW);
          Mid[0] := (P1[0] + P2[0]) * 0.5;
          Mid[1] := (P1[1] + P2[1]) * 0.5;
          if Length(Path) = 4 then
            begin
              Mid[0] := Path[1][0];
              Mid[1] := (Path[1][1] + Path[2][1]) * 0.5;
              if Abs(Path[1][0] - Path[2][0]) < 2 then
                begin
                  Mid[0] := (Path[1][0] + Path[2][0]) * 0.5;
                  Mid[1] := Path[1][1];
                end;
            end;
        end
      else
        begin
          if D.Edges[E].Style = 'curve' then D.Edges[E].Style := 'solid';
          if (Abs(D.Edges[E].Curve) > 0.5) or (D.Edges[E].Style = 'solid') then
            begin
              if D.Edges[E].Style = 'solid' then
                begin
                  { use a quadratic curve when curve != 0, straight otherwise }
                  SetLength(Path, 2);
                  Path[0] := P1; Path[1] := P2;
                  DrawStyledPath(S, Path, D.Edges[E].LW, D.Edges[E].Opacity, EdgeCol,
                    'solid', D.Edges[E].Arrow, D.Edges[E].Double, HeadW);
                  Mid[0] := (P1[0] + P2[0]) * 0.5;
                  Mid[1] := (P1[1] + P2[1]) * 0.5;
                end
              else
                begin
                  SetLength(Path, 2);
                  Path[0] := P1; Path[1] := P2;
                  DrawStyledPath(S, Path, D.Edges[E].LW, D.Edges[E].Opacity, EdgeCol,
                    D.Edges[E].Style, D.Edges[E].Arrow, D.Edges[E].Double, HeadW);
                  Mid[0] := (P1[0] + P2[0]) * 0.5;
                  Mid[1] := (P1[1] + P2[1]) * 0.5;
                end;
            end
          else
            begin
              SetLength(Path, 2);
              Path[0] := P1; Path[1] := P2;
              DrawStyledPath(S, Path, D.Edges[E].LW, D.Edges[E].Opacity, EdgeCol,
                D.Edges[E].Style, D.Edges[E].Arrow, D.Edges[E].Double, HeadW);
              Mid[0] := (P1[0] + P2[0]) * 0.5;
              Mid[1] := (P1[1] + P2[1]) * 0.5;
            end;
        end;
      EdgeRoutes[E] := '';

      { keep labels for the final pass (stored via temp fields not available in record,
        so draw them after all nodes by a second loop) }
      D.Edges[E].Curve := D.Edges[E].Curve; { no-op }
    end;

  { Nodes }
  for I := 0 to N - 1 do
    begin
      SX := CX0 + NodePosX[I];
      SY := CY0 + NodePosY[I];
      Accent := NodeTintColor(D, I);
      if ImTrim(D.Nodes[I].FillSpec) <> '' then
          FillC := ParseCol(D.Nodes[I].FillSpec, ImMix(PanelFill, Accent, 0.18))
      else
          FillC := ImMix(PanelFill, Accent, 0.16);
      StrokeC := Accent;
      if ImTrim(D.Nodes[I].TextSpec) <> '' then
          TxtC := ParseCol(D.Nodes[I].TextSpec, P.TextC)
      else
          TxtC := P.TextC;

      if D.Nodes[I].FontAlias <> '' then
          S.SelectFont(D.Nodes[I].FontAlias);

      if (not D.Nodes[I].HasPos) or True then
        begin
          if P.Dark and (not ((LowerCase(D.Nodes[I].Shape) = 'diamond') or (LowerCase(D.Nodes[I].Shape) = 'decision'))) then
              S.ShadowRoundRect(SX, SY, D.Nodes[I].W, D.Nodes[I].H, 14, 10, ImRGBA(0, 0, 0, 120), 0, 4);
          DrawNodeShape(S, D.Nodes[I], SX, SY, D.Nodes[I].W, D.Nodes[I].H,
            Accent, FillC, StrokeC, P, 1);
          { Tag / badge }
          if D.Nodes[I].Tag <> '' then
            begin
              HeadW := MaxF(44, S.TextW(D.Nodes[I].Tag, 12) + 18);
              S.RoundRect(SX + 12, SY - 10, HeadW, 22, 11, Accent, Accent, False, 0, 1, 0);
              S.Text(D.Nodes[I].Tag, SX + 12 + HeadW * 0.5, SY - 7, 12, ImContrastText(Accent), 1, 1, False);
            end;
          { Text }
          if D.Nodes[I].Text <> '' then
            begin
              DrawCenteredText(S, D.Nodes[I].Text, SX + 10, SY + 6, D.Nodes[I].W - 20, D.Nodes[I].H - 12,
                D.Nodes[I].Size, TxtC, 1);
            end;
        end;
    end;

  { Edge labels on top of nodes }
  for E := 0 to High(D.Edges) do
    begin
      if ImTrim(D.Edges[E].LabelS) = '' then Continue;
      J := FindIdx(D.Edges[E].FromId);
      K := FindIdx(D.Edges[E].ToId);
      if (J < 0) or (K < 0) then Continue;
      SX := CX0 + NodePosX[J]; SY := CY0 + NodePosY[J];
      TX := CX0 + NodePosX[K]; TY := CY0 + NodePosY[K];
      CtrX := (SX + D.Nodes[J].W * 0.5 + TX + D.Nodes[K].W * 0.5) * 0.5;
      CtrY := (SY + D.Nodes[J].H * 0.5 + TY + D.Nodes[K].H * 0.5) * 0.5;
      if Ranks[K] <= Ranks[J] then
        begin
          ChanX := Max(SX + D.Nodes[J].W, TX + D.Nodes[K].W) + 70;
          if ChanX > CX0 + CW - 12 then
              ChanX := Min(SX, TX) - 70;
          Mid[0] := ChanX;
          Mid[1] := CtrY;
        end
      else if D.Layout = 'TB' then
        begin
          Mid[0] := CtrX;
          Mid[1] := (SY + D.Nodes[J].H * 0.5) * 0.42 + (TY + D.Nodes[K].H * 0.5) * 0.58;
        end
      else
        begin
          Mid[0] := CtrX;
          Mid[1] := CtrY;
        end;
      if D.Edges[E].Route = 'ortho' then
        begin
          DX := (TX + D.Nodes[K].W * 0.5) - (SX + D.Nodes[J].W * 0.5);
          DY := (TY + D.Nodes[K].H * 0.5) - (SY + D.Nodes[J].H * 0.5);
          if Abs(DX) >= Abs(DY) then
            begin
              Mid[0] := (SX + D.Nodes[J].W * 0.5 + TX + D.Nodes[K].W * 0.5) * 0.5;
              Mid[1] := (SY + D.Nodes[J].H * 0.5 + TY + D.Nodes[K].H * 0.5) * 0.5;
            end;
        end;
      if D.Edges[E].FontAlias <> '' then
          S.SelectFont(D.Edges[E].FontAlias);
      HeadW := S.TextW(D.Edges[E].LabelS, D.Edges[E].Size) + 18;
      HeadHh := D.Edges[E].Size * 1.65;
      if D.Edges[E].HasLabelBg then
          LabelBg := ParseCol(D.Edges[E].LabelBgSpec, PanelFill)
      else
          LabelBg := PanelFill;
      LabelTxt := ImMix(P.TextC, CycleColors[J mod Length(CycleColors)], 0.25);
      S.RoundRect(Mid[0] - HeadW * 0.5, Mid[1] - HeadHh * 0.5, HeadW, HeadHh, HeadHh * 0.5,
        LabelBg, LabelBg, False, 0, 0.96, 0);
      S.Text(D.Edges[E].LabelS, Mid[0], Mid[1] - HeadHh * 0.5 + 4, D.Edges[E].Size, LabelTxt, 1, 1, False);
    end;

  D.Active := False;
end;

{ =========================================================================== }
{ Blueprint block (floor plan / building diagram)                             }
{ =========================================================================== }

procedure ImPlanInit(var B: TImPlan);
begin
  FillChar(B, SizeOf(B), 0);
  B.Active := False;
  B.Pad := 34;
  B.GridStep := 40;
  B.Scale := 0;
  B.ShowGrid := True;
end;

function ImPlanBegin(var B: TImPlan; const A: TImArgs; CanvasW, CanvasH: Integer;
  const DefTheme: string; out Err: string): Boolean;
begin
  ImPlanInit(B);
  Err := '';
  B.Active := True;
  B.Title := ImArg(A, 'title', '');
  B.Subtitle := ImArg(A, 'subtitle', ImArg(A, 'sub', ''));
  B.Theme := ImArg(A, 'theme', DefTheme);
  B.BgSpec := ImArg(A, 'bg', '');
  B.WallColorSpec := ImArg(A, 'wallcolor', '');
  B.RoomColorSpec := ImArg(A, 'roomcolor', '');
  B.GridColorSpec := ImArg(A, 'gridcolor', '');
  B.Query := ImArg(A, 'font', ImArg(A, 'fontname', ImArg(A, 'family', '')));
  B.HasX := ImArgHas(A, 'x'); B.HasY := ImArgHas(A, 'y');
  B.HasW := ImArgHas(A, 'w'); B.HasH := ImArgHas(A, 'h');
  B.X := ImArgFloat(A, 'x', 48);
  B.Y := ImArgFloat(A, 'y', 48);
  B.W := ImArgFloat(A, 'w', CanvasW - B.X * 2);
  B.H := ImArgFloat(A, 'h', CanvasH - B.Y * 2);
  B.Pad := ImArgFloat(A, 'pad', 34);
  B.GridStep := ImArgFloat(A, 'gridstep', 40);
  B.Scale := ImArgFloat(A, 'scale', 0);
  B.ShowGrid := ImArgBool(A, 'grid', True);
  Result := True;
end;

procedure ImPlanAddItem(var B: TImPlan; const Kind: string; const A: TImArgs);
var
  It: TImPlanItem;
  I: Integer;
begin
  FillChar(It, SizeOf(It), 0);
  It.Kind := LowerCase(Kind);
  It.X := PosF2(A, 0, 'x', 0);
  It.Y := PosF2(A, 1, 'y', 0);
  It.W := ImArgFloat(A, 'w', 120);
  It.H := ImArgFloat(A, 'h', 80);
  It.X1 := PosF2(A, 0, 'x1', ImArgFloat(A, 'x', 0));
  It.Y1 := PosF2(A, 1, 'y1', ImArgFloat(A, 'y', 0));
  It.X2 := PosF2(A, 2, 'x2', ImArgFloat(A, 'tox', It.X1 + It.W));
  It.Y2 := PosF2(A, 3, 'y2', ImArgFloat(A, 'toy', It.Y1));
  It.Thick := ImArgFloat(A, 'thick', 12);
  It.Offset := ImArgFloat(A, 'offset', -26);
  It.Swing := ImArgFloat(A, 'swing', 90);
  if It.Kind = 'text' then
      It.LabelS := ImArg(A, 'label', ImArg(A, 'text', ImArgAt(A, 0, '')))
  else
      It.LabelS := ImArg(A, 'label', ImArg(A, 'name', ImArg(A, 'text', '')));
  It.SubLabel := ImArg(A, 'sub', ImArg(A, 'area', ImArg(A, 'subtitle', '')));
  It.SubLabel := StringReplace(It.SubLabel, 'm²', '平米', [rfReplaceAll]);
  It.SubLabel := StringReplace(It.SubLabel, '㎡', '平米', [rfReplaceAll]);
  It.LabelS := StringReplace(It.LabelS, 'm²', '平米', [rfReplaceAll]);
  It.LabelS := StringReplace(It.LabelS, '㎡', '平米', [rfReplaceAll]);
  It.Dir := LowerCase(ImTrim(ImArg(A, 'dir', ImArg(A, 'orient', 'h'))));
  It.ColorSpec := ImArg(A, 'color', ImArg(A, 'accent', ''));
  It.Size := ImArgFloat(A, 'size', 18);
  I := Length(B.Items);
  SetLength(B.Items, I + 1);
  B.Items[I] := It;
end;

procedure DrawPlanDim(S: TImSurface; const A, B: TVec2; Offset: Single; const Txt: string;
  const C: TImRGBA; Sz: Single; HasLabel: Boolean; Scale: Single);
var
  DX, DY, L, NX, NY, AX, AY, BX, BY, MX, MY, TW, TH: Single;
  P, T1, T2: TVec2;
  LabelS: string;
begin
  DX := B[0] - A[0];
  DY := B[1] - A[1];
  L := Sqrt(DX * DX + DY * DY);
  if L < 1 then Exit;
  NX := -DY / L; NY := DX / L;
  { Offset is positive to the right of the direction vector. }
  AX := A[0] + NX * Offset; AY := A[1] + NY * Offset;
  BX := B[0] + NX * Offset; BY := B[1] + NY * Offset;
  S.Line(A[0], A[1], AX + NX * Sign(Offset) * 8, AY + NY * Sign(Offset) * 8, C, 1.2, 0.75, False);
  S.Line(B[0], B[1], BX + NX * Sign(Offset) * 8, BY + NY * Sign(Offset) * 8, C, 1.2, 0.75, False);
  S.Line(AX, AY, BX, BY, C, 1.6, 0.95, False);
  { tick marks }
  T1[0] := AX - (DX / L) * 6 - NX * 6; T1[1] := AY - (DY / L) * 6 - NY * 6;
  T2[0] := AX + (DX / L) * 6 + NX * 6; T2[1] := AY + (DY / L) * 6 + NY * 6;
  S.Line(T1[0], T1[1], T2[0], T2[1], C, 2, 1, True);
  T1[0] := BX - (DX / L) * 6 - NX * 6; T1[1] := BY - (DY / L) * 6 - NY * 6;
  T2[0] := BX + (DX / L) * 6 + NX * 6; T2[1] := BY + (DY / L) * 6 + NY * 6;
  S.Line(T1[0], T1[1], T2[0], T2[1], C, 2, 1, True);
  if (not HasLabel) or (Txt = '') then
    begin
      if Scale > 0 then LabelS := FormatFloat('0.0', L / Scale) + 'm'
      else LabelS := FormatFloat('0', L);
    end
  else LabelS := Txt;
  MX := (AX + BX) * 0.5; MY := (AY + BY) * 0.5;
  TW := S.TextW(LabelS, Sz) + 18;
  TH := Sz * 1.6;
  S.RoundRect(MX - TW * 0.5, MY - TH * 0.5, TW, TH, 6, ImRGBA(15, 23, 42, 220), ImRGBA(15, 23, 42, 220),
    False, 0, 1, 0);
  S.Text(LabelS, MX, MY - TH * 0.5 + 4, Sz, C, 1, 1, False);
end;

function ImPlanRender(S: TImSurface; var B: TImPlan; out Err: string): Boolean;
var
  P: TImPalette;
  X, Y, W, H, Pad, HeadH, CX0, CY0, CW, CH: Single;
  PanelFill, PanelStroke, TitleC, SubC, GridC, WallC, RoomC, DimC: TImRGBA;
  I: Integer;
  It: TImPlanItem;
  KX, KY: Single;
  P1, P2: TVec2;
  Arc: array of TVec2;
  AI: Integer;
  Ang, StepA: Single;
  Accent: TImRGBA;
  LabelS: string;
begin
  Err := '';
  Result := True;
  P := ImPaletteOf(B.Theme);
  X := B.X; Y := B.Y; W := B.W; H := B.H; Pad := MaxF(14, B.Pad);
  if B.BgSpec <> '' then PanelFill := ParseCol(B.BgSpec, P.CardC)
  else PanelFill := P.CardC;
  PanelStroke := P.StrokeC;
  TitleC := P.TextC; SubC := P.SubC;
  GridC := P.Accent1;
  if B.GridColorSpec <> '' then GridC := ParseCol(B.GridColorSpec, GridC);
  if B.WallColorSpec <> '' then WallC := ParseCol(B.WallColorSpec, P.TextC)
  else WallC := ImMix(P.TextC, P.Bg1, 0.15);
  if B.RoomColorSpec <> '' then RoomC := ParseCol(B.RoomColorSpec, P.Accent1)
  else RoomC := P.Accent1;
  DimC := P.Accent2;
  HeadH := 0;
  if (B.Title <> '') or (B.Subtitle <> '') then
    begin
      HeadH := Pad * 0.55 + 34 + 24;
      if B.Title = '' then HeadH := Pad * 0.55 + 24;
    end;

  DrawPanel(S, X, Y, W, H, 20, P, PanelFill, PanelStroke, True);
  CX0 := X + Pad;
  CY0 := Y + HeadH + 8;
  CW := W - Pad * 2;
  CH := H - HeadH - Pad;

  if B.Title <> '' then
    begin
      S.RoundRect(X + Pad, Y + Pad * 0.55 + 2, 5, 26, 2.5, P.Accent1, P.Accent2, False, 0, 1, 0);
      S.Text(B.Title, X + Pad + 16, Y + Pad * 0.55, 26, TitleC, 1, 0, False);
    end;
  if B.Subtitle <> '' then
    S.Text(B.Subtitle, X + Pad + 16, Y + Pad * 0.55 + ChooseF(B.Title <> '', 32, 0), 15, SubC, 0.9, 0, False);

  { blueprint grid }
  if B.ShowGrid and (B.GridStep > 4) then
    S.Grid(CX0, CY0, CW, CH, B.GridStep, GridC, 1, 0.10);
  { frame corner ticks }
  S.StrokeRoundRect(CX0, CY0, CW, CH, 6, ImWithAlpha(PanelStroke, 0.7), 1.2, 1, 0);

  { Pass 1: rooms fill + labels, text notes }
  for I := 0 to High(B.Items) do
    begin
      It := B.Items[I];
      if It.Kind = 'room' then
        begin
          if It.ColorSpec <> '' then Accent := ParseCol(It.ColorSpec, RoomC) else Accent := RoomC;
          S.RoundRectEx(CX0 + It.X, CY0 + It.Y, It.W, It.H, 4,
            ImMix(PanelFill, Accent, 0.10), ImMix(PanelFill, Accent, 0.05), False, 0,
            ImWithAlpha(Accent, 0.75), 2.0, 0, ImRGBA(0, 0, 0, 255), 0, 0, 1, 0);
        end
      else if It.Kind = 'text' then
        begin
          if ImTrim(It.ColorSpec) <> '' then Accent := ParseCol(It.ColorSpec, TitleC) else Accent := TitleC;
          if It.LabelS <> '' then
              S.Text(It.LabelS, CX0 + It.X, CY0 + It.Y, It.Size, Accent, 1, 0, False);
        end;
    end;

  { Pass 2: walls }
  for I := 0 to High(B.Items) do
    begin
      It := B.Items[I];
      if It.Kind = 'wall' then
        begin
          if It.ColorSpec <> '' then Accent := ParseCol(It.ColorSpec, WallC) else Accent := WallC;
          S.Line(CX0 + It.X1, CY0 + It.Y1, CX0 + It.X2, CY0 + It.Y2, Accent, It.Thick, 1, False);
          S.Line(CX0 + It.X1, CY0 + It.Y1, CX0 + It.X2, CY0 + It.Y2, ImWithAlpha(PanelStroke, 0.5), Max(1, It.Thick * 0.18), 0.8, False);
        end;
    end;

  { Pass 3: doors and windows (cut wall gaps then draw symbols) }
  for I := 0 to High(B.Items) do
    begin
      It := B.Items[I];
      if It.Kind = 'door' then
        begin
          if It.ColorSpec <> '' then Accent := ParseCol(It.ColorSpec, DimC) else Accent := DimC;
          KX := CX0 + It.X; KY := CY0 + It.Y;
          if (It.Dir = 'v') or (It.Dir = 'vertical') then
            begin
              S.Line(KX, KY, KX, KY + It.W, PanelFill, It.Thick + 2, 1, False);
              S.Line(KX, KY, KX - It.W, KY, Accent, 2.4, 1, True);
              { quarter arc from leaf tip to wall end }
              SetLength(Arc, 17);
              StepA := (Pi * 0.5) / 16;
              for AI := 0 to 16 do
                begin
                  Ang := Pi - AI * StepA;
                  Arc[AI][0] := KX + It.W * Cos(Ang);
                  Arc[AI][1] := KY + It.W * Sin(Ang);
                end;
              S.Polyline(Arc, ImWithAlpha(Accent, 0.55), 1.6, 0.9);
            end
          else
            begin
              S.Line(KX, KY, KX + It.W, KY, PanelFill, It.Thick + 2, 1, False);
              S.Line(KX, KY, KX, KY - It.W, Accent, 2.4, 1, True);
              { quarter arc from leaf tip to wall end }
              SetLength(Arc, 17);
              StepA := (Pi * 0.5) / 16;
              for AI := 0 to 16 do
                begin
                  Ang := -Pi * 0.5 + AI * StepA;
                  Arc[AI][0] := KX + It.W * Cos(Ang);
                  Arc[AI][1] := KY + It.W * Sin(Ang);
                end;
              S.Polyline(Arc, ImWithAlpha(Accent, 0.55), 1.6, 0.9);
            end;
        end
      else if It.Kind = 'window' then
        begin
          if It.ColorSpec <> '' then Accent := ParseCol(It.ColorSpec, P.Accent1) else Accent := P.Accent1;
          KX := CX0 + It.X; KY := CY0 + It.Y;
          if (It.Dir = 'v') or (It.Dir = 'vertical') then
            begin
              S.Line(KX, KY, KX, KY + It.W, PanelFill, It.Thick + 2, 1, False);
              S.Line(KX - 3, KY, KX - 3, KY + It.W, Accent, 2, 1, False);
              S.Line(KX + 3, KY, KX + 3, KY + It.W, Accent, 2, 1, False);
            end
          else
            begin
              S.Line(KX, KY, KX + It.W, KY, PanelFill, It.Thick + 2, 1, False);
              S.Line(KX, KY - 3, KX + It.W, KY - 3, Accent, 2, 1, False);
              S.Line(KX, KY + 3, KX + It.W, KY + 3, Accent, 2, 1, False);
            end;
        end;
    end;

  { Pass 4: dimensions }
  for I := 0 to High(B.Items) do
    begin
      It := B.Items[I];
      if It.Kind = 'dim' then
        begin
          if It.ColorSpec <> '' then Accent := ParseCol(It.ColorSpec, DimC) else Accent := DimC;
          P1[0] := CX0 + It.X1; P1[1] := CY0 + It.Y1;
          P2[0] := CX0 + It.X2; P2[1] := CY0 + It.Y2;
          DrawPlanDim(S, P1, P2, It.Offset, It.LabelS, Accent, It.Size, It.LabelS <> '', B.Scale);
        end;
    end;

  { Pass 5: room labels + area badges }
  for I := 0 to High(B.Items) do
    begin
      It := B.Items[I];
      if It.Kind = 'room' then
        begin
          if It.ColorSpec <> '' then Accent := ParseCol(It.ColorSpec, RoomC) else Accent := RoomC;
          DrawCenteredText(S, It.LabelS, CX0 + It.X + 8, CY0 + It.Y + 8 + ChooseF(It.SubLabel <> '', -10, 0),
            It.W - 16, It.H - 16, It.Size, TitleC, 1);
          if It.SubLabel <> '' then
            begin
              LabelS := It.SubLabel;
              if B.Scale > 0 then ;
              S.Text(LabelS, CX0 + It.X + It.W * 0.5, CY0 + It.Y + It.H * 0.5 + It.Size * 0.75,
                Max(11, It.Size * 0.72), ImMix(SubC, Accent, 0.35), 0.95, 1, False);
            end;
        end;
    end;

  B.Active := False;
end;

{ =========================================================================== }
{ K-line (candlestick) chart                                                  }
{ =========================================================================== }

function ReadAllFileText(const Path: string): string;
var
  FS: TFileStream;
  N: Int64;
begin
  Result := '';
  if not FileExists(Path) then Exit;
  FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
  try
    N := FS.Size;
    if N > 0 then
      begin
        SetLength(Result, N);
        FS.ReadBuffer(Pointer(Result)^, N);
      end;
  finally
    FS.Free;
  end;
end;

function ImRenderKLine(S: TImSurface; const A: TImArgs; const DefTheme: string;
  out Err: string): Boolean;
var
  Pal: TImPalette;
  X, Y, W, H, Pad, HeadH, PlotX, PlotY, PlotW, PlotH: Single;
  PanelFill, PanelStroke, TitleC, SubC, GridC, UpC, DownC: TImRGBA;
  Raw, Path, RowS, TitleS, SubTitleS, MaS, TmpS: string;
  Lines, Flds: TImStringArray;
  Dates: TImStringArray;
  O, HiA, LoA, Cl, Vol: array of Single;
  N, I, J, K, MaCount: Integer;
  MaPeriods: array of Integer;
  MaColors: array [0 .. 5] of TImRGBA;
  MaVals: array of array of Single;
  MaPts: array of TVec2;
  MinP, MaxP, RangeP, StepP, LowBound, HighBound: Single;
  VolH, VolTop, PriceBottom, Slot, CX, BodyW: Single;
  V, YV, YO, YC, YH, YL, XV, MaxVol, LblSize: Single;
  IsUp: Boolean;
  TagW: Single;
  PrevAlign: Integer;

  function XP(i: Integer): Single;
  begin
    Result := PlotX + Slot * i + Slot * 0.5;
  end;

  function YP(v: Single): Single;
  begin
    if HighBound <= LowBound then Result := PlotY + PlotH * 0.5
    else Result := PriceBottom - (v - LowBound) / (HighBound - LowBound) * PlotH;
  end;

begin
  Err := '';
  Result := False;
  Pal := ImPaletteOf(ImArg(A, 'theme', DefTheme));
  X := ImArgFloat(A, 'x', 0);
  Y := ImArgFloat(A, 'y', 0);
  W := ImArgFloat(A, 'w', S.W - X);
  H := ImArgFloat(A, 'h', S.H - Y);
  if W < 160 then W := S.W - X;
  if H < 120 then H := S.H - Y;
  Pad := ImArgFloat(A, 'pad', 30);
  TitleS := ImArg(A, 'title', '');
  SubTitleS := ImArg(A, 'subtitle', ImArg(A, 'sub', ''));
  LblSize := ImArgFloat(A, 'labelsize', 13);

  Raw := ImArg(A, 'data', '');
  Path := ImArg(A, 'datafile', ImArg(A, 'file', ''));
  if (ImTrim(Raw) = '') and (ImTrim(Path) <> '') then
    begin
      Path := ImResolvePath(ImTrim(Path));
      if not FileExists(Path) then
        begin
          Err := 'data file not found: ' + Path;
          Exit;
        end;
      Raw := ReadAllFileText(Path);
    end;
  if ImTrim(Raw) = '' then
    begin
      Err := 'missing data="date,open,high,low,close,volume;..." or datafile=...';
      Exit;
    end;

  Raw := StringReplace(Raw, #13#10, #10, [rfReplaceAll]);
  Raw := StringReplace(Raw, #13, #10, [rfReplaceAll]);
  Raw := StringReplace(Raw, ';', #10, [rfReplaceAll]);
  Lines := ImSplit(Raw, #10);
  SetLength(Dates, 0); SetLength(O, 0); SetLength(HiA, 0); SetLength(LoA, 0);
  SetLength(Cl, 0); SetLength(Vol, 0);
  N := 0;
  for I := 0 to High(Lines) do
    begin
      RowS := ImTrim(Lines[I]);
      if (RowS = '') or (Copy(RowS, 1, 1) = '#') then Continue;
      Flds := SplitLoose(RowS, ',|'#9' ');
      if Length(Flds) < 5 then Continue;
      if not TryStrToFloat(Flds[1], V) then Continue;
      if not TryStrToFloat(Flds[2], V) then Continue;
      if not TryStrToFloat(Flds[3], V) then Continue;
      if not TryStrToFloat(Flds[4], V) then Continue;
      SetLength(Dates, N + 1); SetLength(O, N + 1); SetLength(HiA, N + 1);
      SetLength(LoA, N + 1); SetLength(Cl, N + 1); SetLength(Vol, N + 1);
      Dates[N] := Flds[0];
      O[N] := ImStrToFloatDef(Flds[1], 0);
      HiA[N] := ImStrToFloatDef(Flds[2], O[N]);
      LoA[N] := ImStrToFloatDef(Flds[3], O[N]);
      Cl[N] := ImStrToFloatDef(Flds[4], O[N]);
      if Length(Flds) >= 6 then Vol[N] := ImStrToFloatDef(Flds[5], 0) else Vol[N] := 0;
      if HiA[N] < LoA[N] then
        begin
          V := HiA[N]; HiA[N] := LoA[N]; LoA[N] := V;
        end;
      Inc(N);
    end;
  if N = 0 then
    begin
      Err := 'no valid OHLC rows (expected date,open,high,low,close[,volume])';
      Exit;
    end;

  MinP := LoA[0]; MaxP := HiA[0]; MaxVol := 0;
  for I := 0 to N - 1 do
    begin
      if LoA[I] < MinP then MinP := LoA[I];
      if HiA[I] > MaxP then MaxP := HiA[I];
      if Vol[I] > MaxVol then MaxVol := Vol[I];
    end;

  MaColors[0] := ImRGBA(250, 191, 36, 255);
  MaColors[1] := ImRGBA(96, 165, 250, 255);
  MaColors[2] := ImRGBA(192, 132, 252, 255);
  MaColors[3] := ImRGBA(45, 212, 191, 255);
  MaColors[4] := ImRGBA(251, 113, 133, 255);
  MaColors[5] := ImRGBA(163, 230, 53, 255);
  MaS := ImArg(A, 'ma', '5,10,20');
  Lines := SplitLoose(MaS, ',; ');
  MaCount := Length(Lines);
  if MaCount > 6 then MaCount := 6;
  SetLength(MaPeriods, MaCount);
  SetLength(MaVals, MaCount);
  for I := 0 to MaCount - 1 do
      MaPeriods[I] := Max(1, Round(ImStrToFloatDef(Lines[I], 5)));
  for I := 0 to MaCount - 1 do
    begin
      SetLength(MaVals[I], N);
      for J := 0 to N - 1 do
        begin
          MaVals[I][J] := 0;
          if J >= MaPeriods[I] - 1 then
            begin
              V := 0;
              for K := J - MaPeriods[I] + 1 to J do V := V + Cl[K];
              MaVals[I][J] := V / MaPeriods[I];
              if MaVals[I][J] < MinP then MinP := MaVals[I][J];
              if MaVals[I][J] > MaxP then MaxP := MaVals[I][J];
            end;
        end;
    end;

  if MaxP <= MinP then MaxP := MinP + 1;
  RangeP := MaxP - MinP;
  MinP := MinP - RangeP * 0.04;
  MaxP := MaxP + RangeP * 0.04;
  StepP := NiceStep(MaxP - MinP, 5);
  LowBound := Floor(MinP / StepP) * StepP;
  HighBound := Ceil(MaxP / StepP) * StepP;
  if HighBound <= LowBound then HighBound := LowBound + StepP;

  if ImArg(A, 'bg', ImArg(A, 'fill', '')) <> '' then
      PanelFill := ParseCol(ImArg(A, 'bg', ImArg(A, 'fill', '')), Pal.CardC)
  else PanelFill := Pal.CardC;
  PanelStroke := Pal.StrokeC;
  TitleC := Pal.TextC; SubC := Pal.SubC; GridC := Pal.StrokeC;
  UpC := ImArgColor(A, 'up', ImRGBA(239, 68, 68, 255));
  DownC := ImArgColor(A, 'down', ImRGBA(34, 197, 94, 255));
  if ImTrim(ImArg(A, 'upcolor', '')) <> '' then UpC := ParseCol(ImArg(A, 'upcolor', ''), UpC);
  if ImTrim(ImArg(A, 'downcolor', '')) <> '' then DownC := ParseCol(ImArg(A, 'downcolor', ''), DownC);

  DrawPanel(S, X, Y, W, H, 22, Pal, PanelFill, PanelStroke, True);
  HeadH := 0;
  if TitleS <> '' then HeadH := HeadH + 26 + 22;
  if SubTitleS <> '' then HeadH := HeadH + 26;
  if TitleS <> '' then
    begin
      S.RoundRect(X + Pad, Y + 22, 5, 28, 2.5, UpC, UpC, False, 0, 1, 0);
      S.Text(TitleS, X + Pad + 16, Y + 22, 26, TitleC, 1, 0, False);
    end;
  if SubTitleS <> '' then
    begin
      if TitleS <> '' then
          S.Text(SubTitleS, X + Pad + 16, Y + 22 + 44, 14, SubC, 0.9, 0, False)
      else
          S.Text(SubTitleS, X + Pad + 16, Y + 22, 14, SubC, 0.9, 0, False);
    end;

  PlotX := X + Pad + 8;
  PlotY := Y + HeadH + 22;
  PriceBottom := Y + H - Pad - 34;
  if ImArgBool(A, 'volume', True) and (MaxVol > 0) then
    begin
      VolH := (PriceBottom - PlotY) * 0.20;
      if VolH < 36 then VolH := 36;
      PriceBottom := PriceBottom - VolH - 22;
      VolTop := PriceBottom + 22;
    end
  else
    begin
      VolH := 0;
      VolTop := PriceBottom;
    end;
  PlotW := W - Pad * 2 - 84;
  PlotH := PriceBottom - PlotY;
  if (PlotW < 80) or (PlotH < 50) then
    begin
      Err := 'plot area too small (increase w/h)';
      Exit;
    end;
  Slot := PlotW / N;

  { horizontal grid + price axis }
  V := LowBound;
  while V <= HighBound + StepP * 0.001 do
    begin
      YV := YP(V);
      S.Line(PlotX, YV, PlotX + PlotW, YV, GridC, 1, 0.30, False);
      TmpS := FormatCompact(V);
      S.Text(TmpS, PlotX + PlotW + 10, YV - 7, LblSize, SubC, 0.95, 0, False);
      V := V + StepP;
    end;
  S.Line(PlotX, PlotY, PlotX, Y + H - Pad - 30, GridC, 1.2, 0.55, False);

  { vertical date grid }
  K := Max(2, Round(N / 8));
  J := 0;
  while J < N do
    begin
      XV := XP(J);
      S.Line(XV, PlotY, XV, Y + H - Pad - 30, GridC, 1, 0.16, False);
      TmpS := Dates[J];
      if Length(TmpS) > 10 then TmpS := Copy(TmpS, 1, 10);
      S.Text(TmpS, XV, Y + H - Pad - 24, LblSize, SubC, 0.9, 1, False);
      if Slot * K < 64 then K := Max(1, Ceil(64 / Max(1, Slot)));
      Inc(J, K);
    end;

  { volume bars }
  if VolH > 0 then
    begin
      BodyW := ClampF(Slot * 0.58, 1.5, 16);
      for I := 0 to N - 1 do
        begin
          if MaxVol <= 0 then Continue;
          V := Vol[I] / MaxVol * VolH;
          if V < 1 then V := 1;
          if Cl[I] >= O[I] then
              S.FillRect(XP(I) - BodyW * 0.5, VolTop + VolH - V, BodyW, V, ImWithAlpha(UpC, 0.48), 1)
          else
              S.FillRect(XP(I) - BodyW * 0.5, VolTop + VolH - V, BodyW, V, ImWithAlpha(DownC, 0.48), 1);
        end;
      S.Line(PlotX, VolTop + VolH, PlotX + PlotW, VolTop + VolH, GridC, 1, 0.4, False);
    end;

  { candles }
  BodyW := ClampF(Slot * 0.62, 2.0, 18);
  for I := 0 to N - 1 do
    begin
      CX := XP(I);
      YO := YP(O[I]); YC := YP(Cl[I]); YH := YP(HiA[I]); YL := YP(LoA[I]);
      IsUp := Cl[I] >= O[I];
      if IsUp then
        begin
          S.Line(CX, YH, CX, YL, UpC, 1.6, 1, False);
          V := Abs(YC - YO);
          if V < 1.2 then
              S.Line(CX - BodyW * 0.5, YO, CX + BodyW * 0.5, YO, UpC, 2.4, 1, False)
          else
              S.RoundRect(CX - BodyW * 0.5, MinF(YO, YC), BodyW, V, 1.2, UpC, UpC, False, 0, 1, 0);
        end
      else
        begin
          S.Line(CX, YH, CX, YL, DownC, 1.6, 1, False);
          V := Abs(YC - YO);
          if V < 1.2 then
              S.Line(CX - BodyW * 0.5, YO, CX + BodyW * 0.5, YO, DownC, 2.4, 1, False)
          else
              S.RoundRect(CX - BodyW * 0.5, MinF(YO, YC), BodyW, V, 1.2, DownC, DownC, False, 0, 1, 0);
        end;
    end;

  { moving average lines }
  for I := 0 to MaCount - 1 do
    begin
      SetLength(MaPts, 0);
      for J := MaPeriods[I] - 1 to N - 1 do
        begin
          SetLength(MaPts, Length(MaPts) + 1);
          MaPts[High(MaPts)][0] := XP(J);
          MaPts[High(MaPts)][1] := YP(MaVals[I][J]);
        end;
      if Length(MaPts) >= 2 then
          S.Polyline(MaPts, MaColors[I mod 6], 2.4, 0.95);
    end;

  { MA legend in the header }
  if MaCount > 0 then
    begin
      XV := X + W - Pad;
      for I := MaCount - 1 downto 0 do
        begin
          TmpS := 'MA' + IntToStr(MaPeriods[I]);
          TagW := S.TextW(TmpS, 13) + 28;
          XV := XV - TagW;
          S.Line(XV, Y + 34, XV + 18, Y + 34, MaColors[I mod 6], 3, 1, True);
          S.Text(TmpS, XV + 24, Y + 25, 13, SubC, 0.95, 0, False);
          XV := XV - 10;
        end;
    end;

  { last close marker on the right axis }
  XV := YP(Cl[N - 1]);
  if Cl[N - 1] >= O[N - 1] then PanelStroke := UpC else PanelStroke := DownC;
  V := PlotX;
  while V < PlotX + PlotW do
    begin
      S.Line(V, XV, MinF(V + 7, PlotX + PlotW), XV, PanelStroke, 1.4, 0.85, False);
      V := V + 13;
    end;
  TmpS := FormatCompact(Cl[N - 1]);
  TagW := S.TextW(TmpS, LblSize) + 14;
  S.RoundRect(PlotX + PlotW + 5, XV - 11, TagW, 22, 5, PanelStroke, PanelStroke, False, 0, 1, 0);
  S.Text(TmpS, PlotX + PlotW + 5 + TagW * 0.5, XV - 8, LblSize, ImContrastText(PanelStroke), 1, 1, False);

  { direction legend bottom right }
  TmpS := '涨 ' + FormatCompact(Cl[N - 1] - O[N - 1]);
  if Cl[N - 1] < O[N - 1] then TmpS := '跌 ' + FormatCompact(Cl[N - 1] - O[N - 1]);
  S.Text(TmpS, PlotX + PlotW, Y + H - Pad, LblSize, SubC, 0.9, 2, False);
  Result := True;
end;

{ =========================================================================== }
{ Statistical charts: line / area / bar / hbar / pie / donut / radar / scatter }
{ =========================================================================== }

type
  TSingleArray = array of Single;
  TImChartSeries = record
    Name: string;
    Raw: string;
    Vals: TSingleArray;
    PXs, PYs: TSingleArray;
    Color: TImRGBA;
  end;
  TImChartSeriesArr = array of TImChartSeries;

function ParseNumList(const S: string): TSingleArray;
var
  Parts: TImStringArray;
  I, Cnt: Integer;
begin
  Parts := SplitLoose(S, ',;) ');
  SetLength(Result, Length(Parts));
  Cnt := 0;
  for I := 0 to High(Parts) do
    begin
      Result[Cnt] := ImStrToFloatDef(Parts[I], 0);
      Inc(Cnt);
    end;
  SetLength(Result, Cnt);
end;

procedure ParseChartSeriesData(const A: TImArgs; out Arr: TImChartSeriesArr;
  out Labels: TImStringArray; out Err: string);
var
  SeriesArg, DataArg, ColorArg, NameArg, Piece, NameS, DataS: string;
  Items, ColorItems: TImStringArray;
  I, P: Integer;
  Ser: TImChartSeries;
begin
  SetLength(Arr, 0);
  Err := '';
  Labels := SplitLoose(ImArg(A, 'labels', ImArg(A, 'categories', ImArg(A, 'xlabels', ''))), ',|;');
  ColorArg := ImArg(A, 'colors', ImArg(A, 'palette', ''));
  ColorItems := SplitLoose(ColorArg, ',|;');
  SeriesArg := ImArg(A, 'series', '');
  if ImTrim(SeriesArg) <> '' then
    begin
      Items := ImSplit(SeriesArg, '|');
      for I := 0 to High(Items) do
        begin
          Piece := ImTrim(Items[I]);
          if Piece = '' then Continue;
          P := Pos(':', Piece);
          if P > 0 then
            begin
              NameS := ImTrim(Copy(Piece, 1, P - 1));
              DataS := ImTrim(Copy(Piece, P + 1, MaxInt));
            end
          else
            begin
              NameS := '系列' + IntToStr(Length(Arr) + 1);
              DataS := Piece;
            end;
          FillChar(Ser, SizeOf(Ser), 0);
          Ser.Name := NameS;
          Ser.Raw := DataS;
          Ser.Vals := ParseNumList(DataS);
          if (I <= High(ColorItems)) then
              Ser.Color := ParseCol(ColorItems[I], CycleColors[Length(Arr) mod Length(CycleColors)])
          else
              Ser.Color := CycleColors[Length(Arr) mod Length(CycleColors)];
          SetLength(Arr, Length(Arr) + 1);
          Arr[High(Arr)] := Ser;
        end;
    end
  else
    begin
      DataArg := ImArg(A, 'data', ImArg(A, 'values', ''));
      if ImTrim(DataArg) = '' then
        begin
          Err := 'missing data="..." or series="名称:值1,值2|名称2:..."';
          Exit;
        end;
      NameArg := ImArg(A, 'name', '系列1');
      FillChar(Ser, SizeOf(Ser), 0);
      Ser.Name := NameArg;
      Ser.Raw := DataArg;
      Ser.Vals := ParseNumList(DataArg);
      if Length(ColorItems) > 0 then
          Ser.Color := ParseCol(ColorItems[0], CycleColors[0])
      else
          Ser.Color := CycleColors[0];
      SetLength(Arr, 1);
      Arr[0] := Ser;
    end;
  if Length(Arr) = 0 then Err := 'no series data';
  if Length(Labels) = 0 then
    begin
      P := 0;
      for I := 0 to High(Arr) do
          if Length(Arr[I].Vals) > P then P := Length(Arr[I].Vals);
      SetLength(Labels, P);
      for I := 0 to P - 1 do Labels[I] := IntToStr(I + 1);
    end;
end;

procedure DrawChartLegend(S: TImSurface; const Arr: TImChartSeriesArr;
  RightX, Y: Single; const SubC: TImRGBA);
var
  I: Integer;
  TW, X: Single;
  TmpS: string;
begin
  X := RightX;
  for I := High(Arr) downto 0 do
    begin
      TmpS := Arr[I].Name;
      TW := S.TextW(TmpS, 14) + 36;
      X := X - TW;
      S.Line(X, Y + 10, X + 20, Y + 10, Arr[I].Color, 3.4, 1, True);
      S.Ellipse(X + 10, Y + 10, 4, 4, Arr[I].Color, Arr[I].Color, False, 1);
      S.Text(TmpS, X + 26, Y, 14, SubC, 0.95, 0, False);
      X := X - 16;
    end;
end;

function ImRenderChart(S: TImSurface; const A: TImArgs; const DefTheme: string;
  out Err: string): Boolean;
var
  Pal: TImPalette;
  Typ, TitleS, SubTitleS, TmpS: string;
  X, Y, W, H, Pad, HeadH, CX0, CY0, CW, CH, LegendH: Single;
  PanelFill, PanelStroke, TitleC, SubC, GridC: TImRGBA;
  Arr: TImChartSeriesArr;
  Labels: TImStringArray;
  I, J, K, N, M, NCat, MaxN: Integer;
  MinV, MaxV, StepV, LoV, HiB, V, V2, VX, VY, Slot, BaseY, YV, XV: Single;
  PlotX, PlotY, PlotW, PlotH, LeftM, BottomM: Single;
  BodyW, GroupW, BarW, AccX, AccY, TW, TH: Single;
  IsVerticalBar, Stacked: Boolean;
  Colors: array [0 .. 9] of TImRGBA;
  Pts: array of TVec2;
  Total, Angle, Sweep, AngEnd, R, InnerR, CXP, CYP: Single;
  Seg, A0: Integer;
  P1, P2: TVec2;
  LegendX, LegendY, LegRowH: Single;
  CX, CY, RRad, MaxRad: Single;
  CoordX, CoordY, Radius: Single;
  XMinS, XMaxS, YMinS, YMaxS, Sx, Sy: Single;
  function YP(v: Single): Single;
  begin
    if HiB <= LoV then Result := PlotY + PlotH * 0.5
    else Result := PlotY + PlotH - (v - LoV) / (HiB - LoV) * PlotH;
  end;
  function XP(i: Integer): Single;
  begin
    if MaxN <= 1 then Result := PlotX + PlotW * 0.5
    else Result := PlotX + Slot * i + Slot * 0.5;
  end;
  function XPV(v: Single): Single;
  begin
    if XMaxS <= XMinS then Result := PlotX + PlotW * 0.5
    else Result := PlotX + (v - XMinS) / (XMaxS - XMinS) * PlotW;
  end;
  function YPV(v: Single): Single;
  begin
    if YMaxS <= YMinS then Result := PlotY + PlotH * 0.5
    else Result := PlotY + PlotH - (v - YMinS) / (YMaxS - YMinS) * PlotH;
  end;
begin
  Err := '';
  Result := False;
  Pal := ImPaletteOf(ImArg(A, 'theme', DefTheme));
  Typ := LowerCase(ImTrim(ImArg(A, 'type', 'line')));
  if Typ = 'column' then Typ := 'bar';
  if Typ = 'doughnut' then Typ := 'donut';
  if Typ = 'scatterplot' then Typ := 'scatter';
  if Typ = 'area_chart' then Typ := 'area';
  X := ImArgFloat(A, 'x', 0);
  Y := ImArgFloat(A, 'y', 0);
  W := ImArgFloat(A, 'w', S.W - X);
  H := ImArgFloat(A, 'h', S.H - Y);
  if W < 200 then W := S.W - X;
  if H < 140 then H := S.H - Y;
  Pad := ImArgFloat(A, 'pad', 30);
  TitleS := ImArg(A, 'title', '');
  SubTitleS := ImArg(A, 'subtitle', ImArg(A, 'sub', ''));
  if ImTrim(ImArg(A, 'bg', ImArg(A, 'fill', ''))) <> '' then
      PanelFill := ParseCol(ImArg(A, 'bg', ImArg(A, 'fill', '')), Pal.CardC)
  else PanelFill := Pal.CardC;
  PanelStroke := Pal.StrokeC;
  TitleC := Pal.TextC; SubC := Pal.SubC; GridC := Pal.StrokeC;

  DrawPanel(S, X, Y, W, H, 22, Pal, PanelFill, PanelStroke, True);
  HeadH := 0;
  if TitleS <> '' then HeadH := HeadH + 26 + 22;
  if SubTitleS <> '' then HeadH := HeadH + 26;
  if TitleS <> '' then
    begin
      S.RoundRect(X + Pad, Y + 22, 5, 28, 2.5, Pal.Accent1, Pal.Accent2, False, 0, 1, 0);
      S.Text(TitleS, X + Pad + 16, Y + 22, 26, TitleC, 1, 0, False);
    end;
  if SubTitleS <> '' then
    begin
      if TitleS <> '' then S.Text(SubTitleS, X + Pad + 16, Y + 22 + 44, 14, SubC, 0.9, 0, False)
      else S.Text(SubTitleS, X + Pad + 16, Y + 22, 14, SubC, 0.9, 0, False);
    end;
  CX0 := X + Pad;
  CY0 := Y + HeadH + 14;
  CW := W - Pad * 2;
  CH := H - HeadH - Pad - 14;
  if (CW < 120) or (CH < 80) then
    begin
      Err := 'chart area too small';
      Exit;
    end;

  for I := 0 to 9 do Colors[I] := CycleColors[I mod Length(CycleColors)];
  ParseChartSeriesData(A, Arr, Labels, Err);
  if Err <> '' then Exit;
  N := Length(Arr);

  { -------- pie / donut -------- }
  if (Typ = 'pie') or (Typ = 'donut') then
    begin
      Total := 0;
      M := Length(Arr[0].Vals);
      if M = 0 then begin Err := 'pie chart needs values'; Exit; end;
      for I := 0 to M - 1 do if Arr[0].Vals[I] > 0 then Total := Total + Arr[0].Vals[I];
      if Total <= 0 then begin Err := 'pie chart values must be positive'; Exit; end;
      LegendX := CX0 + CW * 0.60;
      R := MinF(CH * 0.78, CW * 0.42) * 0.5;
      if R < 30 then R := 30;
      CXP := CX0 + CW * 0.30;
      CYP := CY0 + CH * 0.5;
      Angle := -90;
      for I := 0 to M - 1 do
        begin
          if Arr[0].Vals[I] <= 0 then Continue;
          Sweep := Arr[0].Vals[I] / Total * 360;
          Seg := Max(6, Round(Sweep / 6));
          SetLength(Pts, Seg + 2);
          Pts[0][0] := CXP; Pts[0][1] := CYP;
          for J := 0 to Seg do
            begin
              AngEnd := DegToRad(Angle + Sweep * J / Seg);
              Pts[J + 1][0] := CXP + Cos(AngEnd) * R;
              Pts[J + 1][1] := CYP + Sin(AngEnd) * R;
            end;
          S.Polygon(Pts, Colors[I mod 10], Colors[I mod 10], 1, False, 0);
          { crisp separator arc }
          for J := 1 to Seg - 1 do
            begin
              AngEnd := DegToRad(Angle + Sweep * J / Seg);
            end;
          Angle := Angle + Sweep;
        end;
      if Typ = 'donut' then
        begin
          InnerR := R * 0.58;
          S.Ellipse(CXP, CYP, InnerR, InnerR, PanelFill, PanelFill, False, 1);
          S.StrokeEllipse(CXP, CYP, InnerR, InnerR, ImWithAlpha(PanelStroke, 0.7), 1.4, 1);
          TmpS := FormatCompact(Total);
          S.Text(TmpS, CXP, CYP - 16, 24, TitleC, 1, 1, False);
          S.Text('总计', CXP, CYP + 12, 13, SubC, 0.9, 1, False);
        end
      else
        begin
          S.StrokeEllipse(CXP, CYP, R, R, ImWithAlpha(PanelStroke, 0.5), 1.2, 0.8);
        end;
      { legend list }
      LegendY := CY0 + 8;
      LegRowH := MinF(32, MaxF(20, CH / Max(1, M)));
      for I := 0 to M - 1 do
        begin
          if LegendY + LegRowH > CY0 + CH then Break;
          S.RoundRect(LegendX, LegendY + 3, 14, 14, 4, Colors[I mod 10], Colors[I mod 10], False, 0, 1, 0);
          TmpS := '';
          if I <= High(Labels) then TmpS := Labels[I];
          if TmpS = '' then TmpS := '项目 ' + IntToStr(I + 1);
          S.Text(TmpS, LegendX + 24, LegendY, 15, TitleC, 0.98, 0, False);
          TmpS := FormatCompact(Arr[0].Vals[I]) + ' · ' + FormatFloat('0.0', Arr[0].Vals[I] / Total * 100) + '%';
          S.Text(TmpS, CX0 + CW, LegendY, 14, SubC, 0.95, 2, False);
          LegendY := LegendY + LegRowH;
        end;
      Result := True;
      Exit;
    end;

  { -------- radar -------- }
  if Typ = 'radar' then
    begin
      NCat := Length(Labels);
      if NCat < 3 then
        begin
          NCat := Length(Arr[0].Vals);
          if NCat < 3 then begin Err := 'radar chart needs at least 3 axes'; Exit; end;
          SetLength(Labels, NCat);
          for I := 0 to NCat - 1 do Labels[I] := '维度' + IntToStr(I + 1);
        end;
      MaxRad := 0;
      for I := 0 to N - 1 do
        for J := 0 to Min(NCat, Length(Arr[I].Vals)) - 1 do
          if Arr[I].Vals[J] > MaxRad then MaxRad := Arr[I].Vals[J];
      if MaxRad <= 0 then begin Err := 'radar values must be positive'; Exit; end;
      RRad := MinF(CW * 0.62, CH) * 0.34;
      if RRad < 40 then RRad := 40;
      CX := CX0 + CW * 0.33;
      CY := CY0 + CH * 0.5 + 6;
      { rings }
      for K := 1 to 4 do
        begin
          SetLength(Pts, NCat + 1);
          for J := 0 to NCat - 1 do
            begin
              AngEnd := DegToRad(-90 + 360.0 * J / NCat);
              Pts[J][0] := CX + Cos(AngEnd) * RRad * K / 4;
              Pts[J][1] := CY + Sin(AngEnd) * RRad * K / 4;
            end;
          Pts[NCat] := Pts[0];
          S.Polyline(Pts, GridC, 1, 0.28);
        end;
      { spokes + labels }
      for J := 0 to NCat - 1 do
        begin
          AngEnd := DegToRad(-90 + 360.0 * J / NCat);
          S.Line(CX, CY, CX + Cos(AngEnd) * RRad, CY + Sin(AngEnd) * RRad, GridC, 1, 0.25, False);
          TW := S.TextW(Labels[J], 14);
          if Cos(AngEnd) > 0.25 then
              S.Text(Labels[J], CX + Cos(AngEnd) * (RRad + 14), CY + Sin(AngEnd) * (RRad + 14) - 9, 14, SubC, 0.95, 0, False)
          else if Cos(AngEnd) < -0.25 then
              S.Text(Labels[J], CX + Cos(AngEnd) * (RRad + 14), CY + Sin(AngEnd) * (RRad + 14) - 9, 14, SubC, 0.95, 2, False)
          else
              S.Text(Labels[J], CX + Cos(AngEnd) * (RRad + 14), CY + Sin(AngEnd) * (RRad + 14) - 9, 14, SubC, 0.95, 1, False);
        end;
      { series polygons }
      for I := 0 to N - 1 do
        begin
          SetLength(Pts, NCat + 1);
          for J := 0 to NCat - 1 do
            begin
              AngEnd := DegToRad(-90 + 360.0 * J / NCat);
              V := 0;
              if J <= High(Arr[I].Vals) then V := Arr[I].Vals[J];
              Pts[J][0] := CX + Cos(AngEnd) * RRad * (V / MaxRad);
              Pts[J][1] := CY + Sin(AngEnd) * RRad * (V / MaxRad);
            end;
          Pts[NCat] := Pts[0];
          S.Polygon(Pts, ImWithAlpha(Arr[I].Color, 0.18), ImWithAlpha(Arr[I].Color, 0.08), 1, True, 90);
          S.Polyline(Pts, Arr[I].Color, 2.8, 0.98);
          for J := 0 to NCat - 1 do
              S.Ellipse(Pts[J][0], Pts[J][1], 4.2, 4.2, Arr[I].Color, Arr[I].Color, False, 1);
        end;
      { legend right }
      LegendY := CY0 + 10;
      for I := 0 to N - 1 do
        begin
          S.Line(CX0 + CW - 190, LegendY + 10, CX0 + CW - 166, LegendY + 10, Arr[I].Color, 3.2, 1, True);
          S.Text(Arr[I].Name, CX0 + CW - 158, LegendY, 15, TitleC, 0.98, 0, False);
          LegendY := LegendY + 28;
        end;
      Result := True;
      Exit;
    end;

  { -------- scatter -------- }
  if Typ = 'scatter' then
    begin
      XMinS := 1E30; XMaxS := -1E30; YMinS := 1E30; YMaxS := -1E30;
      for I := 0 to N - 1 do
        begin
          SetLength(Arr[I].PXs, 0); SetLength(Arr[I].PYs, 0);
          Labels := ImSplit(Arr[I].Raw, ';');
          for J := 0 to High(Labels) do
            begin
              if ImTrim(Labels[J]) = '' then Continue;
              V := 0; V2 := 0;
              { parse pair x,y }
              TmpS := ImTrim(Labels[J]);
              K := Pos(',', TmpS);
              if K <= 0 then Continue;
              V := ImStrToFloatDef(Copy(TmpS, 1, K - 1), 0);
              V2 := ImStrToFloatDef(Copy(TmpS, K + 1, MaxInt), 0);
              SetLength(Arr[I].PXs, Length(Arr[I].PXs) + 1);
              SetLength(Arr[I].PYs, Length(Arr[I].PYs) + 1);
              Arr[I].PXs[High(Arr[I].PXs)] := V;
              Arr[I].PYs[High(Arr[I].PYs)] := V2;
              if V < XMinS then XMinS := V; if V > XMaxS then XMaxS := V;
              if V2 < YMinS then YMinS := V2; if V2 > YMaxS then YMaxS := V2;
            end;
        end;
      if (XMaxS < XMinS) or (YMaxS < YMinS) then begin Err := 'scatter needs "x,y;x,y" pairs'; Exit; end;
      if XMaxS <= XMinS then XMaxS := XMinS + 1;
      if YMaxS <= YMinS then YMaxS := YMinS + 1;
      LeftM := 70; BottomM := 42;
      PlotX := CX0 + LeftM; PlotY := CY0 + 34; PlotW := CW - LeftM - 18; PlotH := CH - 34 - BottomM;
      Sx := NiceStep(XMaxS - XMinS, 5);
      XMinS := Floor(XMinS / Sx) * Sx; XMaxS := Ceil(XMaxS / Sx) * Sx;
      Sy := NiceStep(YMaxS - YMinS, 5);
      YMinS := Floor(YMinS / Sy) * Sy; YMaxS := Ceil(YMaxS / Sy) * Sy;
      if (N > 1) or ((Arr[0].Name <> '') and (Arr[0].Name <> '系列1')) then
      DrawChartLegend(S, Arr, CX0 + CW, Y + 28, SubC);
      { grid + axis labels }
      V := YMinS;
      while V <= YMaxS + Sy * 0.001 do
        begin
          YV := YPV(V);
          S.Line(PlotX, YV, PlotX + PlotW, YV, GridC, 1, 0.3, False);
          S.Text(FormatCompact(V), PlotX - 10, YV - 7, 13, SubC, 0.95, 2, False);
          V := V + Sy;
        end;
      V := XMinS;
      while V <= XMaxS + Sx * 0.001 do
        begin
          XV := XPV(V);
          S.Line(XV, PlotY, XV, PlotY + PlotH, GridC, 1, 0.18, False);
          S.Text(FormatCompact(V), XV, PlotY + PlotH + 10, 13, SubC, 0.95, 1, False);
          V := V + Sx;
        end;
      S.Line(PlotX, PlotY + PlotH, PlotX + PlotW, PlotY + PlotH, GridC, 1.4, 0.6, False);
      S.Line(PlotX, PlotY, PlotX, PlotY + PlotH, GridC, 1.4, 0.6, False);
      for I := 0 to N - 1 do
        for J := 0 to High(Arr[I].PXs) do
          begin
            CoordX := XPV(Arr[I].PXs[J]);
            CoordY := YPV(Arr[I].PYs[J]);
            S.Ellipse(CoordX, CoordY, 5.5, 5.5, ImWithAlpha(Arr[I].Color, 0.85), Arr[I].Color, False, 1);
            S.StrokeEllipse(CoordX, CoordY, 5.5, 5.5, ImWithAlpha(PanelFill, 0.9), 1.2, 0.8);
          end;
      Result := True;
      Exit;
    end;

  { -------- cartesian charts: line / area / bar / stacked / hbar -------- }
  IsVerticalBar := (Typ = 'bar') or (Typ = 'stacked');
  Stacked := Typ = 'stacked';
  if (Typ <> 'line') and (Typ <> 'area') and (not IsVerticalBar) and (Typ <> 'hbar') then
    begin
      Err := 'unknown chart type: ' + Typ;
      Exit;
    end;
  MaxN := 0;
  for I := 0 to N - 1 do if Length(Arr[I].Vals) > MaxN then MaxN := Length(Arr[I].Vals);
  if Length(Labels) < MaxN then
    begin
      K := Length(Labels);
      SetLength(Labels, MaxN);
      for I := K to MaxN - 1 do Labels[I] := IntToStr(I + 1);
    end;
  NCat := MaxN;
  if IsVerticalBar or (Typ = 'hbar') then
      if Length(Labels) > NCat then NCat := Length(Labels);

  MinV := 1E30; MaxV := -1E30;
  if Stacked and IsVerticalBar then
    begin
      for J := 0 to NCat - 1 do
        begin
          V := 0; V2 := 0;
          for I := 0 to N - 1 do
            begin
              if J <= High(Arr[I].Vals) then
                begin
                  if Arr[I].Vals[J] >= 0 then V := V + Arr[I].Vals[J] else V2 := V2 + Arr[I].Vals[J];
                end;
            end;
          if V > MaxV then MaxV := V;
          if V2 < MinV then MinV := V2;
        end;
    end
  else
    begin
      for I := 0 to N - 1 do
        for J := 0 to High(Arr[I].Vals) do
          begin
            if Arr[I].Vals[J] < MinV then MinV := Arr[I].Vals[J];
            if Arr[I].Vals[J] > MaxV then MaxV := Arr[I].Vals[J];
          end;
    end;
  if MinV > 0 then MinV := 0;
  if MaxV < 0 then MaxV := 0;
  if MaxV <= MinV then MaxV := MinV + 1;
  StepV := NiceStep(MaxV - MinV, 5);
  LoV := Floor(MinV / StepV) * StepV;
  HiB := Ceil(MaxV / StepV) * StepV;
  if HiB <= LoV then HiB := LoV + StepV;

  if Typ = 'hbar' then begin LeftM := 130; BottomM := 42; end
  else begin LeftM := 70; BottomM := 44; end;
  LegendH := 32;
  PlotX := CX0 + LeftM;
  PlotY := CY0 + LegendH;
  PlotW := CW - LeftM - 18;
  PlotH := CH - LegendH - BottomM;
  if (PlotW < 80) or (PlotH < 50) then begin Err := 'plot area too small'; Exit; end;
  if (N > 1) or ((Arr[0].Name <> '') and (Arr[0].Name <> '系列1')) then
    DrawChartLegend(S, Arr, CX0 + CW, Y + 28, SubC);

  if Typ = 'hbar' then
    begin
      { horizontal bars: categories along Y, values along X }
      NCat := Length(Labels);
      if NCat < 1 then NCat := 1;
      Slot := PlotH / NCat;
      { value grid vertical lines }
      V := LoV;
      while V <= HiB + StepV * 0.001 do
        begin
          XV := PlotX + (V - LoV) / (HiB - LoV) * PlotW;
          S.Line(XV, PlotY, XV, PlotY + PlotH, GridC, 1, 0.26, False);
          S.Text(FormatCompact(V), XV, PlotY + PlotH + 12, 13, SubC, 0.95, 1, False);
          V := V + StepV;
        end;
      S.Line(PlotX, PlotY, PlotX, PlotY + PlotH, GridC, 1.4, 0.6, False);
      for J := 0 to NCat - 1 do
        begin
          AccY := PlotY + Slot * J + Slot * 0.5;
          TmpS := Labels[J];
          V := S.FitLineSize(TmpS, LeftM - 22, 15, 10);
          S.Text(TmpS, PlotX - 12, AccY - V * 0.55, V, SubC, 0.96, 2, False);
        end;
      GroupW := Slot * 0.68;
      if GroupW < 4 then GroupW := 4;
      BarW := GroupW / Max(1, N);
      if BarW < 2 then BarW := 2;
      for I := 0 to N - 1 do
        for J := 0 to High(Arr[I].Vals) do
          begin
            if J >= NCat then Break;
            AccY := PlotY + Slot * J + (Slot - GroupW) * 0.5 + BarW * I;
            VX := PlotX + (0 - LoV) / (HiB - LoV) * PlotW;
            XV := PlotX + (Arr[I].Vals[J] - LoV) / (HiB - LoV) * PlotW;
            if Arr[I].Vals[J] >= 0 then
                S.RoundRect(MinF(VX, XV), AccY + 1.5, MaxF(1, Abs(XV - VX)), MaxF(2, BarW - 3), 2.5,
                  Arr[I].Color, Arr[I].Color, False, 0, 0.92, 0)
            else
                S.RoundRect(MinF(VX, XV), AccY + 1.5, MaxF(1, Abs(XV - VX)), MaxF(2, BarW - 3), 2.5,
                  Arr[I].Color, Arr[I].Color, False, 0, 0.92, 0);
          end;
      Result := True;
      Exit;
    end;

  { vertical cartesian: draw horizontal value grid + labels }
  BaseY := YP(0);
  V := LoV;
  while V <= HiB + StepV * 0.001 do
    begin
      YV := YP(V);
      S.Line(PlotX, YV, PlotX + PlotW, YV, GridC, 1, 0.28, False);
      S.Text(FormatCompact(V), PlotX - 10, YV - 7, 13, SubC, 0.95, 2, False);
      V := V + StepV;
    end;
  S.Line(PlotX, PlotY, PlotX, PlotY + PlotH, GridC, 1.4, 0.6, False);
  S.Line(PlotX, BaseY, PlotX + PlotW, BaseY, GridC, 1.6, 0.65, False);

  Slot := PlotW / Max(1, NCat);
  K := Max(1, Ceil(NCat / 12));
  if (Typ = 'line') or (Typ = 'area') then
    begin
      M := MaxN;
      if M <= 1 then Slot := PlotW else if M > 1 then Slot := PlotW / M;
    end;
  for J := 0 to NCat - 1 do
    begin
      if (J mod K) <> 0 then
        begin
          { still draw grid line sparsely }
          if NCat <= 16 then
            begin
              XV := PlotX + Slot * J + Slot * 0.5;
              S.Line(XV, PlotY, XV, PlotY + PlotH, GridC, 1, 0.12, False);
            end;
        end
      else
        begin
          XV := PlotX + Slot * J + Slot * 0.5;
          S.Line(XV, PlotY, XV, PlotY + PlotH, GridC, 1, 0.12, False);
          TmpS := Labels[J];
          V := S.FitLineSize(TmpS, Slot * K - 6, 13, 9);
          S.Text(TmpS, XV, PlotY + PlotH + 12, V, SubC, 0.94, 1, False);
        end;
    end;

  if (Typ = 'line') or (Typ = 'area') then
    begin
      for I := 0 to N - 1 do
        begin
          M := Length(Arr[I].Vals);
          if M = 0 then Continue;
          if Typ = 'area' then
            begin
              SetLength(Pts, M + 2);
              Pts[0][0] := XP(0); Pts[0][1] := BaseY;
              for J := 0 to M - 1 do
                begin
                  Pts[J + 1][0] := XP(J);
                  Pts[J + 1][1] := YP(Arr[I].Vals[J]);
                end;
              Pts[M + 1][0] := XP(M - 1); Pts[M + 1][1] := BaseY;
              S.Polygon(Pts, ImWithAlpha(Arr[I].Color, 0.24), ImWithAlpha(Arr[I].Color, 0.04), 1, True, 90);
            end;
          SetLength(Pts, M);
          for J := 0 to M - 1 do
            begin
              Pts[J][0] := XP(J);
              Pts[J][1] := YP(Arr[I].Vals[J]);
            end;
          if M >= 2 then S.Polyline(Pts, Arr[I].Color, 3.2, 0.98);
          for J := 0 to M - 1 do
            begin
              S.Ellipse(Pts[J][0], Pts[J][1], 4.6, 4.6, PanelFill, PanelFill, False, 1);
              S.StrokeEllipse(Pts[J][0], Pts[J][1], 4.6, 4.6, Arr[I].Color, 2.4, 1);
            end;
        end;
    end
  else
    begin
      GroupW := Slot * 0.72;
      if GroupW < 4 then GroupW := 4;
      if not Stacked then
        begin
          BarW := GroupW / Max(1, N);
          if BarW < 2 then BarW := 2;
          for I := 0 to N - 1 do
            for J := 0 to High(Arr[I].Vals) do
              begin
                if J > High(Labels) then Break;
                AccX := PlotX + Slot * J + (Slot - GroupW) * 0.5 + BarW * I;
                YV := YP(Arr[I].Vals[J]);
                V := MaxF(2, Abs(BaseY - YV));
                if Arr[I].Vals[J] >= 0 then
                    S.RoundRect(AccX + 1, YV, MaxF(2, BarW - 2), V, 3, Arr[I].Color, Arr[I].Color, False, 0, 0.94, 0)
                else
                    S.RoundRect(AccX + 1, BaseY, MaxF(2, BarW - 2), V, 3, Arr[I].Color, Arr[I].Color, False, 0, 0.94, 0);
              end;
        end
      else
        begin
          BarW := ClampF(GroupW * 0.68, 3, 42);
          for J := 0 to NCat - 1 do
            begin
              V := 0; V2 := 0;
              AccX := PlotX + Slot * J + (Slot - BarW) * 0.5;
              for I := 0 to N - 1 do
                begin
                  if J > High(Arr[I].Vals) then Continue;
                  if Arr[I].Vals[J] >= 0 then
                    begin
                      YV := YP(V + Arr[I].Vals[J]);
                      VY := YP(V);
                      if VY - YV > 0.5 then
                          S.RoundRect(AccX, YV, BarW, VY - YV, 1.5, Arr[I].Color, Arr[I].Color, False, 0, 0.94, 0);
                      V := V + Arr[I].Vals[J];
                    end
                  else
                    begin
                      YV := YP(V2);
                      VY := YP(V2 + Arr[I].Vals[J]);
                      if VY - YV > 0.5 then
                          S.RoundRect(AccX, YV, BarW, VY - YV, 1.5, Arr[I].Color, Arr[I].Color, False, 0, 0.94, 0);
                      V2 := V2 + Arr[I].Vals[J];
                    end;
                end;
            end;
        end;
    end;

  Result := True;
end;

end.