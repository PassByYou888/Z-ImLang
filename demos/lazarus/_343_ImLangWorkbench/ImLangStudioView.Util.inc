{
  ImLangStudioView.Util.inc - colours, small maths/string helpers and
  immediate-mode drawing primitives shared by the Studio view.
}

const
  ST_VERSION = '2.1.0';
  ST_KEY_BACK = 8;
  ST_KEY_TAB = 9;
  ST_KEY_RETURN = 13;
  ST_KEY_ESCAPE = 27;
  ST_KEY_PRIOR = 33;
  ST_KEY_NEXT = 34;
  ST_KEY_END = 35;
  ST_KEY_HOME = 36;
  ST_KEY_LEFT = 37;
  ST_KEY_UP = 38;
  ST_KEY_RIGHT = 39;
  ST_KEY_DOWN = 40;
  ST_KEY_DELETE = 46;
  ST_KEY_F1 = 112;
  ST_KEY_F5 = 116;

  ST_LINE_H = 21.0;
  ST_EDITOR_FONT = 13.0;
  ST_CODE_FONT = 12.0;

  ST_TOP_H = 56.0;
  ST_STATUS_H = 28.0;
  ST_RAIL_W = 56.0;
  ST_LIB_W = 268.0;
  ST_MODAL_COLOR_W = 560.0;
  ST_MODAL_COLOR_H = 496.0;

  FontAliasNames: array[0..3] of string = ('title', 'body', 'mono', 'studio');
  FontPresetIds: array[0..5] of string = (
    'core-sharp-36', 'core-sharp-28', 'core-bold-48',
    'core-italic-32', 'sample-ascii-28', 'classic-gbk-32');
  FontPresetLabels: array[0..5] of string = (
    'CORE 36 · 标准', 'CORE 28 · 小字', 'CORE 48 · 标题粗体',
    'CORE 32 · 斜体', 'ASCII 28 · 英文', 'GBK 32 · 老系统');
  FontPresetHints: array[0..5] of string = (
    '常用符号 + ASCII + 中文 3500', '紧凑正文与图注', '大标题展示',
    '引用与强调文字', '轻量英文 / 数字', 'GBK 兼容字库');

  FmtKeys: array[0..8] of string =
    ('png', 'png24', 'webp', 'webplossy', 'jpg', 'bmp', 'bmp24', 'gif', 'tga');
  FmtOutExts: array[0..8] of string =
    ('png', 'png', 'webp', 'webp', 'jpg', 'bmp', 'bmp', 'gif', 'tga');
  FmtLabels: array[0..8] of string =
    ('PNG', 'PNG24', 'WebP', 'WebP·L', 'JPG', 'BMP', 'BMP24', 'GIF', 'TGA');
  FmtSubs: array[0..8] of string =
    ('RGBA', 'RGB', '无损α', '有损α', '不透明', '32位α', '24位', '1位α', '32位BGRA');
  FmtKeepsAlpha: array[0..8] of Boolean =
    (True, False, True, True, False, True, False, True, True);

  ExampleCats: array[0..34] of string =
    ('透明', '透明', '卡片', '卡片', '卡片', '卡片', '卡片', '卡片', '卡片',
     '批量', '融合', '导出', '进阶', '进阶', '进阶', '进阶', '融合', '卡片',
     '卡片', '进阶', '进阶', '模板', '模板', '模板', '模板',
     '图表', '图表', '图表', '图表', '图表', '图表', '图表', '图表', '图表', '图表');
  ExampleBlurbs: array[0..34] of string =
    ('透明画布 · 渐变圆角按钮 · 游戏素材',
     '圆环 + 五角星 + 胶囊标签',
     '标题 / 副标题 / 作者页脚',
     '文章封面 · 大标题与配图区',
     '产品卡 · 价格与标签',
     '引语卡 · 金句与署名',
     '数据卡 · 大数字与说明',
     '活动卡 · 日期与时间',
     '终端窗口 · 多行输出',
     'pack 批量生成 3 张系列卡片',
     '三图 fuse 融合 · hero 布局',
     '透明画布 · 一次导出 9 种格式',
     'let 变量与 ${插值}',
     '圆环 / 点阵 / 斜纹 / 段落',
     '文字描边 / 发光 / 字距 / 大写',
     '图片滤镜 · 调色 / 颗粒 / 暗角',
     '16 种混合模式 · 叠层滤镜',
     '纯文字 Editorial 版式',
     '图文 Photo Hero 叠图',
     '候选字体目录 · .zFont 多字体',
     '多面板 · 箭头 · callout · HUD',
     '模板 kpi-dashboard-fhd · 1080P 数据看板',
     '模板 keynote-1080 · 1080P 发布会封面',
     '模板 story-cover · 1080x1920 竖屏封面',
     '模板 neon-poster-fhd · 霓虹皮肤海报',
     '流程图 · 订单履约 · 判断分支与反馈',
     '架构图 · 平台分层 · 分组与跨层连线',
     '泳道图 · 报销审批 · 多角色职责划分',
     '组织架构图 · 树形层级关系',
     '经济循环图 · 产业循环与资金流',
     '建筑平面图 · 三居室 · 门/窗/尺寸/网格',
     '股票 K 线图 · OHLCV · 均线与成交量',
     '统计图表 · 折线/柱/饼/环/雷达组合',
     '统计图表 · 面积/散点/甜甜圈/多系列',
     '统计图表 · 堆叠柱图与多系列对比');
  ExampleDocMap: array[0..11] of Integer =
    (0, 13, 13, 4, 9, 10, 12, 11, 12, 20, 20, 26);

var
  CBg, CPanel, CPanel2, CPanel3, CCard, CInset, CEditorBg, CHover: TDEColor;
  CBorder, CBorder2, CText1, CText2, CText3, CAccent, CAccent2, CAccentSoft: TDEColor;
  CAccentLine, CAccentTint, CGood, CWarn, CDanger, CTeal, CPurple, CPink, CWhite: TDEColor;
  CCodeKey, CCodeStr, CCodeNum, CCodeComment, CCodeFg, CCodeBadge: TDEColor;
  CGridMinor, CGridMajor, CRulerBg, CRulerText, CRulerTick: TDEColor;
  CCheckA, CCheckB: TDEColor;
  FmtPresets: array[0..19] of string;

procedure InitStudioColors;
begin
  CBg := DEColor(0.031, 0.043, 0.067, 1.0);            // #080B11
  CPanel := DEColor(0.051, 0.071, 0.109, 1.0);         // #0D121C
  CPanel2 := DEColor(0.071, 0.098, 0.145, 1.0);        // #121924
  CPanel3 := DEColor(0.086, 0.118, 0.173, 1.0);        // #161E2C
  CCard := DEColor(0.098, 0.129, 0.188, 1.0);          // #192130
  CInset := DEColor(0.039, 0.055, 0.086, 1.0);         // #0A0E16
  CEditorBg := DEColor(0.031, 0.043, 0.067, 1.0);
  CHover := DEColor(0.118, 0.153, 0.216, 1.0);         // #1E2737
  CBorder := DEColor(0.122, 0.165, 0.235, 1.0);        // #1F2A3C
  CBorder2 := DEColor(0.176, 0.231, 0.322, 1.0);       // #2D3B52
  CText1 := DEColor(0.902, 0.933, 0.973, 1.0);         // #E6EEF8
  CText2 := DEColor(0.655, 0.714, 0.796, 1.0);         // #A7B6CB
  CText3 := DEColor(0.435, 0.502, 0.596, 1.0);         // #6F8098
  CAccent := DEColor(0.310, 0.549, 1.0, 1.0);          // #4F8CFF
  CAccent2 := DEColor(0.486, 0.361, 1.0, 1.0);         // #7C5CFF
  CAccentSoft := DEColor(0.310, 0.549, 1.0, 0.14);
  CAccentTint := DEColor(0.118, 0.192, 0.337, 1.0);     // opaque active fill #1E3156
  CAccentLine := DEColor(0.310, 0.549, 1.0, 0.52);
  CGood := DEColor(0.204, 0.827, 0.600, 1.0);          // #34D399
  CWarn := DEColor(0.961, 0.620, 0.043, 1.0);          // #F59E0B
  CDanger := DEColor(0.973, 0.443, 0.443, 1.0);        // #F87171
  CTeal := DEColor(0.133, 0.827, 0.933, 1.0);          // #22D3EE
  CPurple := DEColor(0.655, 0.545, 0.980, 1.0);        // #A78BFA
  CPink := DEColor(0.957, 0.447, 0.714, 1.0);          // #F472B6
  CWhite := DEColor(1.0, 1.0, 1.0, 1.0);
  CCodeKey := DEColor(0.490, 0.749, 1.0, 1.0);         // #7DBFFF
  CCodeStr := DEColor(0.741, 0.902, 0.631, 1.0);       // #BDE6A1
  CCodeNum := DEColor(0.988, 0.749, 0.443, 1.0);       // #FBBF71
  CCodeComment := DEColor(0.384, 0.459, 0.561, 1.0);   // #62758F
  CCodeFg := DEColor(0.875, 0.914, 0.965, 1.0);
  CCodeBadge := DEColor(0.718, 0.847, 0.996, 1.0);
  CGridMinor := DEColor(0.620, 0.740, 0.980, 0.18);
  CGridMajor := DEColor(0.620, 0.740, 0.980, 0.38);
  CRulerBg := DEColor(0.055, 0.075, 0.114, 1.0);
  CRulerText := DEColor(0.690, 0.769, 0.878, 1.0);
  CRulerTick := DEColor(0.420, 0.510, 0.639, 1.0);
  CCheckA := DEColor(0.106, 0.137, 0.192, 1.0);
  CCheckB := DEColor(0.145, 0.184, 0.251, 1.0);
  FmtPresets[0] := '#FFFFFF'; FmtPresets[1] := '#000000';
  FmtPresets[2] := '#0F172A'; FmtPresets[3] := '#64748B';
  FmtPresets[4] := '#0EA5E9'; FmtPresets[5] := '#3B82F6';
  FmtPresets[6] := '#4F46E5'; FmtPresets[7] := '#7C3AED';
  FmtPresets[8] := '#A855F7'; FmtPresets[9] := '#D946EF';
  FmtPresets[10] := '#EC4899'; FmtPresets[11] := '#F43F5E';
  FmtPresets[12] := '#EF4444'; FmtPresets[13] := '#F97316';
  FmtPresets[14] := '#F59E0B'; FmtPresets[15] := '#FDE047';
  FmtPresets[16] := '#A3E635'; FmtPresets[17] := '#10B981';
  FmtPresets[18] := '#14B8A6'; FmtPresets[19] := '#06B6D4';
end;

function RX0(const R: TUIRect): TDEFloat; inline;
begin
  Result := R[0, 0];
end;

function RY0(const R: TUIRect): TDEFloat; inline;
begin
  Result := R[0, 1];
end;

function RX1(const R: TUIRect): TDEFloat; inline;
begin
  Result := R[1, 0];
end;

function RY1(const R: TUIRect): TDEFloat; inline;
begin
  Result := R[1, 1];
end;

function RWid(const R: TUIRect): TDEFloat; inline;
begin
  Result := R[1, 0] - R[0, 0];
end;

function RHei(const R: TUIRect): TDEFloat; inline;
begin
  Result := R[1, 1] - R[0, 1];
end;

function ColA(const C: TDEColor; A: Single): TDEColor; inline;
begin
  Result := DEColor(C[0], C[1], C[2], A);
end;

function IfCol(Cond: Boolean; const A, B: TDEColor): TDEColor; inline;
begin
  if Cond then Result := A else Result := B;
end;

function IfStr(Cond: Boolean; const A, B: string): string; inline;
begin
  if Cond then Result := A else Result := B;
end;

function ColMix(const A, B: TDEColor; T: Single): TDEColor; inline;
begin
  Result := DEColor(A[0] + (B[0] - A[0]) * T, A[1] + (B[1] - A[1]) * T,
    A[2] + (B[2] - A[2]) * T, A[3] + (B[3] - A[3]) * T);
end;

function HexNibble(C: Char): Integer;
begin
  case C of
    '0'..'9': Result := Ord(C) - Ord('0');
    'a'..'f': Result := Ord(C) - Ord('a') + 10;
    'A'..'F': Result := Ord(C) - Ord('A') + 10;
  else
    Result := -1;
  end;
end;

function HexCol(const H: string; A: Single = 1.0): TDEColor;
var
  S: string;
  R, G, B: Integer;
  I, N: Integer;
begin
  Result := DEColor(1, 1, 1, A);
  S := Trim(H);
  if (S <> '') and (S[1] = '#') then
      Delete(S, 1, 1);
  if Length(S) <> 6 then
      Exit;
  R := 0; G := 0; B := 0;
  for I := 0 to 5 do
    begin
      N := HexNibble(S[I + 1]);
      if N < 0 then
          Exit;
      case I of
        0: R := N * 16;
        1: Inc(R, N);
        2: G := N * 16;
        3: Inc(G, N);
        4: B := N * 16;
        5: Inc(B, N);
      end;
    end;
  Result := DEColor(R / 255.0, G / 255.0, B / 255.0, A);
end;

function RgbaToCol(const C: TImRGBA): TDEColor; inline;
begin
  Result := DEColor(C.R / 255.0, C.G / 255.0, C.B / 255.0, C.A / 255.0);
end;

function FormatHex(const C: TImRGBA; ForceAlpha: Boolean = False): string;
var
  Base: string;
begin
  Base := '#' + IntToHex(C.R, 2) + IntToHex(C.G, 2) + IntToHex(C.B, 2);
  if ForceAlpha or (C.A <> 255) then
      Result := Base + IntToHex(C.A, 2)
  else
      Result := Base;
end;

function RgbaEq(const A, B: TImRGBA): Boolean; inline;
begin
  Result := (A.R = B.R) and (A.G = B.G) and (A.B = B.B) and (A.A = B.A);
end;

function RgbaRGBEq(const A, B: TImRGBA): Boolean; inline;
begin
  Result := (A.R = B.R) and (A.G = B.G) and (A.B = B.B);
end;

procedure HSVToRGB(H, S, V: Double; out R, G, B: Double);
var
  I: Integer;
  F, P, Q, T: Double;
begin
  H := H - Floor(H);
  if H < 0 then
      H := H + 1.0;
  H := H * 6.0;
  I := Trunc(Floor(H));
  F := H - I;
  P := V * (1.0 - S);
  Q := V * (1.0 - F * S);
  T := V * (1.0 - (1.0 - F) * S);
  case I mod 6 of
    0: begin R := V; G := T; B := P; end;
    1: begin R := Q; G := V; B := P; end;
    2: begin R := P; G := V; B := T; end;
    3: begin R := P; G := Q; B := V; end;
    4: begin R := T; G := P; B := V; end;
  else
    R := V; G := P; B := Q;
  end;
end;

procedure RGBToHSV(R, G, B: Double; out H, S, V: Double);
var
  MX, MN, D: Double;
begin
  MX := Max(R, Max(G, B));
  MN := Min(R, Min(G, B));
  V := MX;
  D := MX - MN;
  if MX <= 0.00001 then
      S := 0.0
  else
      S := D / MX;
  if D <= 0.00001 then
      H := 0.0
  else if MX = R then
      H := (G - B) / D / 6.0
  else if MX = G then
      H := (2.0 + (B - R) / D) / 6.0
  else
      H := (4.0 + (R - G) / D) / 6.0;
  if H < 0 then
      H := H + 1.0;
end;

function TImLangStudioView.PickRgba: TImRGBA;
var
  R, G, B: Double;
begin
  HSVToRGB(FPickH, FPickS, FPickV, R, G, B);
  Result.R := EnsureRange(Round(R * 255), 0, 255);
  Result.G := EnsureRange(Round(G * 255), 0, 255);
  Result.B := EnsureRange(Round(B * 255), 0, 255);
  Result.A := EnsureRange(FPickA, 0, 255);
end;

function ToLF(const S: string): string;
begin
  Result := StringReplace(S, #13#10, #10, [rfReplaceAll]);
  Result := StringReplace(Result, #13, #10, [rfReplaceAll]);
end;

function ReadAllText(const FN: string): string;
var
  FS: TFileStream;
begin
  Result := '';
  FS := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, FS.Size);
    if FS.Size > 0 then
        FS.ReadBuffer(Result[1], FS.Size);
  finally
    FS.Free;
  end;
end;

procedure WriteAllText(const FN, S: string);
var
  FS: TFileStream;
begin
  FS := TFileStream.Create(FN, fmCreate);
  try
    if Length(S) > 0 then
        FS.WriteBuffer(S[1], Length(S));
  finally
    FS.Free;
  end;
end;

function Utf8PrevPos(const S: string; P: Integer): Integer;
var
  Q: Integer;
begin
  Q := P - 1;
  if Q < 1 then
      Q := 1;
  while (Q > 1) and ((Ord(S[Q]) and $C0) = $80) do
      Dec(Q);
  Result := Q;
end;

function Utf8NextPos(const S: string; P: Integer): Integer;
var
  Q, N: Integer;
begin
  N := Length(S);
  Q := P;
  if Q < 1 then
      Q := 1;
  if Q > N then
  begin
    Result := N + 1;
    Exit;
  end;
  Inc(Q);
  while (Q <= N) and ((Ord(S[Q]) and $C0) = $80) do
      Inc(Q);
  Result := Q;
end;

function NextCaretPos(const S: string; P: Integer): Integer; inline;
begin
  Result := Utf8NextPos(S, P);
end;

function PrevCaretPos(const S: string; P: Integer): Integer; inline;
begin
  Result := Utf8PrevPos(S, P);
end;

function IsHexChar(C: Char): Boolean; inline;
begin
  Result := C in ['0'..'9', 'a'..'f', 'A'..'F'];
end;

function IsWordStart(C: Char): Boolean; inline;
begin
  Result := C in ['A'..'Z', 'a'..'z', '_'];
end;

function IsWordChar(C: Char): Boolean; inline;
begin
  Result := C in ['A'..'Z', 'a'..'z', '0'..'9', '_'];
end;

function IsDigitChar(C: Char): Boolean; inline;
begin
  Result := C in ['0'..'9'];
end;

function IsHexColorAt(const S: string; P: Integer): Boolean;
var
  N, I: Integer;
begin
  Result := False;
  N := Length(S);
  if (P > N) or (S[P] <> '#') then
      Exit;
  I := P + 1;
  while (I <= N) and IsHexChar(S[I]) do
      Inc(I);
  Result := (I - P - 1) in [3, 4, 6, 8];
end;

function CodeKeyword(const W: string): Boolean;
const
  KWs: array[0..59] of string =
    (
     'card', 'poster', 'pack', 'endpack', 'item', 'canvas',
     'out', 'save', 'export', 'exportall', 'fuse', 'collage',
     'combine', 'let', 'var', 'set', 'include', 'echo',
     'end', 'stop', 'rect', 'box', 'roundrect', 'rrect',
     'panel', 'ellipse', 'circle', 'line', 'polyline', 'polygon',
     'star', 'text', 'para', 'paragraph', 'block', 'pill',
     'badge', 'chip', 'vignette', 'noise', 'diagram', 'enddiagram',
     'node', 'edge', 'lane', 'blueprint', 'endblueprint', 'room',
     'wall', 'door', 'window', 'dim', 'dimension', 'kline',
     'chart', 'linechart', 'barchart', 'piechart', 'areachart', 'radarchart');
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(KWs) do
    if KWs[I] = W then
      begin
        Result := True;
        Exit;
      end;
end;

{ ------------------------------ drawing helpers ---------------------------- }

procedure DBox(D: TDrawEngine; X, Y, W, H: TDEFloat; const C: TDEColor);
begin
  if (W > 0) and (H > 0) then
      D.FillBox(RectV2(X, Y, X + W, Y + H), C);
end;

procedure DBorder(D: TDrawEngine; X, Y, W, H: TDEFloat; const C: TDEColor;
  T: TDEFloat = 1.0);
begin
  if (W <= 0) or (H <= 0) then
      Exit;
  D.FillBox(RectV2(X, Y, X + W, Y + T), C);
  D.FillBox(RectV2(X, Y + H - T, X + W, Y + H), C);
  D.FillBox(RectV2(X, Y + T, X + T, Y + H - T), C);
  D.FillBox(RectV2(X + W - T, Y + T, X + W, Y + H - T), C);
end;

procedure FillRoundRect(D: TDrawEngine; X, Y, W, H, R: TDEFloat;
  const C: TDEColor);
var
  RR: TDEFloat;
begin
  if (W <= 0) or (H <= 0) then
      Exit;
  if C[3] <= 0.001 then
      Exit;
  if R <= 0.5 then
  begin
    DBox(D, X, Y, W, H, C);
    Exit;
  end;
  RR := R;
  if RR > W * 0.5 then
      RR := W * 0.5;
  if RR > H * 0.5 then
      RR := H * 0.5;
  DBox(D, X + RR, Y, W - 2 * RR, H, C);
  DBox(D, X, Y + RR, W, H - 2 * RR, C);
  D.FillEllipse(RectV2(X, Y, X + 2 * RR, Y + 2 * RR), C);
  D.FillEllipse(RectV2(X + W - 2 * RR, Y, X + W, Y + 2 * RR), C);
  D.FillEllipse(RectV2(X, Y + H - 2 * RR, X + 2 * RR, Y + H), C);
  D.FillEllipse(RectV2(X + W - 2 * RR, Y + H - 2 * RR, X + W, Y + H), C);
end;

procedure DrawRoundRect(D: TDrawEngine; X, Y, W, H, R: TDEFloat;
  const FillC, StrokeC: TDEColor; StrokeW: TDEFloat = 1.0);
begin
  if StrokeW > 0 then
  begin
    FillRoundRect(D, X, Y, W, H, R, StrokeC);
    FillRoundRect(D, X + StrokeW, Y + StrokeW, W - 2 * StrokeW,
      H - 2 * StrokeW, Max(0, R - StrokeW), FillC);
  end
  else
    FillRoundRect(D, X, Y, W, H, R, FillC);
end;

procedure DrawCornerArcs(D: TDrawEngine; X, Y, W, H, R: TDEFloat;
  const C: TDEColor; T: TDEFloat); forward;

procedure DrawRoundBorder(D: TDrawEngine; X, Y, W, H, R: TDEFloat;
  const C: TDEColor; T: TDEFloat = 1.0);
begin
  if (W <= T * 2) or (H <= T * 2) then
      Exit;
  DBox(D, X + R, Y, W - 2 * R, T, C);
  DBox(D, X + R, Y + H - T, W - 2 * R, T, C);
  DBox(D, X, Y + R, T, H - 2 * R, C);
  DBox(D, X + W - T, Y + R, T, H - 2 * R, C);
  DrawCornerArcs(D, X, Y, W, H, R, C, T);
end;

procedure DrawCornerArcs(D: TDrawEngine; X, Y, W, H, R: TDEFloat;
  const C: TDEColor; T: TDEFloat);
var
  I: Integer;
  A, CX, CY: TDEFloat;
  Steps: Integer;
begin
  if R <= 0.5 then
      Exit;
  Steps := EnsureRange(Round(R * 1.2), 4, 12);
  for I := 0 to Steps do
    begin
      A := (I / Steps) * (Pi * 0.5);
      { top-left }
      CX := X + R - R * Cos(A);
      CY := Y + R - R * Sin(A);
      D.FillBox(RectV2(CX - T * 0.5, CY - T * 0.5, CX + T * 0.5, CY + T * 0.5), C);
      { top-right }
      CX := X + W - R + R * Sin(A);
      CY := Y + R - R * Cos(A);
      D.FillBox(RectV2(CX - T * 0.5, CY - T * 0.5, CX + T * 0.5, CY + T * 0.5), C);
      { bottom-right }
      CX := X + W - R + R * Cos(A);
      CY := Y + H - R + R * Sin(A);
      D.FillBox(RectV2(CX - T * 0.5, CY - T * 0.5, CX + T * 0.5, CY + T * 0.5), C);
      { bottom-left }
      CX := X + R - R * Sin(A);
      CY := Y + H - R + R * Cos(A);
      D.FillBox(RectV2(CX - T * 0.5, CY - T * 0.5, CX + T * 0.5, CY + T * 0.5), C);
    end;
end;

procedure DrawGradientBox(D: TDrawEngine; X, Y, W, H: TDEFloat;
  const A, B: TDEColor; Horizontal: Boolean = True);
const
  N = 48;
var
  I: Integer;
  T: Single;
  C: TDEColor;
begin
  if (W <= 0) or (H <= 0) then
      Exit;
  for I := 0 to N - 1 do
    begin
      T := I / (N - 1);
      C := ColMix(A, B, T);
      if Horizontal then
          D.FillBox(RectV2(X + W * I / N, Y, X + W * (I + 1) / N + 0.5, Y + H), C)
      else
          D.FillBox(RectV2(X, Y + H * I / N, X + W, Y + H * (I + 1) / N + 0.5), C);
    end;
end;

procedure DrawGradientRound(D: TDrawEngine; X, Y, W, H, R: TDEFloat;
  const A, B: TDEColor);
var
  I, N: Integer;
  T: Single;
  C: TDEColor;
  Step: TDEFloat;
begin
  if (W <= 0) or (H <= 0) then
      Exit;
  N := 48;
  Step := W / N;
  for I := 0 to N - 1 do
    begin
      T := I / (N - 1);
      C := ColMix(A, B, T);
      DBox(D, X + Step * I, Y + 2, Step + 1.0, H - 4, C);
      DBox(D, X + 2, Y + Step * I, W - 4, Step + 1.0, C);
    end;
  { round the four corners by filling with the approximate end colour discs }
  FillRoundRect(D, X + R * 0.35, Y + H * 0.35, W - R * 0.7, H - R * 0.7, R, ColMix(A, B, 0.5));
end;

procedure TxtLeft(D: TDrawEngine; X, Y, W, H: TDEFloat; const S: string;
  Size: TDEFloat; const C: TDEColor);
begin
  if S = '' then
      Exit;
  UIDrawTextLeft(D, UIRectWH(X, Y, W, H), S, Size, C);
end;

procedure TxtCenter(D: TDrawEngine; X, Y, W, H: TDEFloat; const S: string;
  Size: TDEFloat; const C: TDEColor);
begin
  if S = '' then
      Exit;
  UIDrawTextCentered(D, UIRectWH(X, Y, W, H), S, Size, C);
end;

procedure TxtRight(D: TDrawEngine; X, Y, W, H: TDEFloat; const S: string;
  Size: TDEFloat; const C: TDEColor);
begin
  if S = '' then
      Exit;
  UIDrawTextRight(D, UIRectWH(X, Y, W, H), S, Size, C);
end;

function TextW(D: TDrawEngine; const S: string; Size: TDEFloat): TDEFloat;
begin
  if S = '' then
      Result := 0
  else
      Result := UITextWidth(D, S, Size);
end;

procedure DrawChecker(D: TDrawEngine; X, Y, W, H, Cell: TDEFloat;
  const A, B: TDEColor);
var
  Rows, Cols, I, J: Integer;
  CX, CY: TDEFloat;
begin
  if (W <= 0) or (H <= 0) or (Cell <= 1) then
      Exit;
  Cols := Ceil(W / Cell);
  Rows := Ceil(H / Cell);
  if Cols > 400 then
      Cols := 400;
  if Rows > 400 then
      Rows := 400;
  for J := 0 to Rows - 1 do
    for I := 0 to Cols - 1 do
      begin
        CX := X + I * Cell;
        CY := Y + J * Cell;
        if ((I + J) and 1) = 0 then
            D.FillBox(RectV2(CX, CY, Min(CX + Cell, X + W), Min(CY + Cell, Y + H)), A)
        else
            D.FillBox(RectV2(CX, CY, Min(CX + Cell, X + W), Min(CY + Cell, Y + H)), B);
      end;
end;

procedure DrawRailIcon(D: TDrawEngine; Idx: Integer; CX, CY: TDEFloat;
  const C: TDEColor);
var
  X, Y: TDEFloat;
begin
  { 24x24 icon centred on CX, CY; line art built from boxes and thin lines }
  X := CX - 11;
  Y := CY - 11;
  case Idx of
    0: begin
      { cards stack }
      DBorder(D, X + 3, Y + 2, 15, 13, C, 1.6);
      DBox(D, X + 1.5, Y + 6.5, 1.8, 13, C);
      DBox(D, X + 5, Y + 6, 11, 1.5, C);
      DBox(D, X + 5, Y + 9.5, 8, 1.5, C);
      DBox(D, X + 5, Y + 12.5, 9, 1.5, C);
    end;
    1: begin
      { open book }
      DBorder(D, X + 2, Y + 4, 8.5, 15, C, 1.6);
      DBorder(D, X + 12.5, Y + 4, 8.5, 15, C, 1.6);
      DBox(D, X + 11.2, Y + 4, 1.6, 15, C);
      DBox(D, X + 4.5, Y + 8.5, 4, 1.4, C);
      DBox(D, X + 15, Y + 8.5, 4, 1.4, C);
    end;
    2: begin
      { palette / swatches }
      D.FillEllipse(RectV2(X + 1, Y + 2, X + 22, Y + 22), C);
      D.FillEllipse(RectV2(X + 4, Y + 5, X + 15, Y + 16), CPanel);
      D.FillEllipse(RectV2(X + 14, Y + 12, X + 16.5, Y + 14.5), CPanel);
      D.FillEllipse(RectV2(X + 9, Y + 13, X + 11.5, Y + 15.5), CPanel);
      D.FillEllipse(RectV2(X + 6, Y + 9, X + 8.5, Y + 11.5), CPanel);
    end;
  3: begin
      { effects: sparkle / magic wand }
      DBox(D, X + 10.5, Y + 2, 2, 19, C);
      DBox(D, X + 2, Y + 10.5, 19, 2, C);
      DBox(D, X + 5, Y + 5, 2, 2, C);
      DBox(D, X + 16, Y + 16, 2, 2, C);
      DBox(D, X + 16, Y + 5, 2, 2, C);
    end;
    4: begin
      { info circle }
      D.DrawEllipse(RectV2(X + 2, Y + 2, X + 22, Y + 22), C);
      DBox(D, X + 10.7, Y + 5.5, 1.8, 6.5, C);
      DBox(D, X + 10.7, Y + 14, 1.8, 1.8, C);
    end;
  else
    begin
      { fallback info circle }
      D.DrawEllipse(RectV2(X + 2, Y + 2, X + 22, Y + 22), C);
      DBox(D, X + 10.7, Y + 5.5, 1.8, 6.5, C);
      DBox(D, X + 10.7, Y + 14, 1.8, 1.8, C);
    end;
  end;
end;

procedure DrawCheck(D: TDrawEngine; X, Y: TDEFloat; const C: TDEColor;
  S: TDEFloat = 1.0);
begin
  D.DrawLine(Vec2(X, Y + 5 * S), Vec2(X + 4 * S, Y + 9 * S), C, 1.8 * S);
  D.DrawLine(Vec2(X + 4 * S, Y + 9 * S), Vec2(X + 11 * S, Y + 1 * S), C, 1.8 * S);
end;

procedure DrawCross(D: TDrawEngine; CX, CY, S: TDEFloat; const C: TDEColor;
  W: TDEFloat = 1.8);
begin
  D.DrawLine(Vec2(CX - S, CY - S), Vec2(CX + S, CY + S), C, W);
  D.DrawLine(Vec2(CX + S, CY - S), Vec2(CX - S, CY + S), C, W);
end;

procedure DrawMagnifier(D: TDrawEngine; CX, CY: TDEFloat; const C: TDEColor);
begin
  D.DrawEllipse(RectV2(CX - 6, CY - 7, CX + 4, CY + 3), C);
  D.DrawLine(Vec2(CX + 2.5, CY + 2.5), Vec2(CX + 7, CY + 7), C, 1.8);
end;

procedure DrawChevronDown(D: TDrawEngine; CX, CY: TDEFloat; const C: TDEColor);
begin
  D.DrawLine(Vec2(CX - 4, CY - 2), Vec2(CX, CY + 2), C, 1.6);
  D.DrawLine(Vec2(CX, CY + 2), Vec2(CX + 4, CY - 2), C, 1.6);
end;

procedure DrawCheckBoxMini(D: TDrawEngine; X, Y, S: TDEFloat; On_: Boolean;
  const AccentC, IdleC: TDEColor);
begin
  if On_ then
  begin
    FillRoundRect(D, X, Y, S, S, 4, AccentC);
    DrawCheck(D, X + S * 0.20, Y + S * 0.18, CWhite, S / 14.0);
  end
  else
  begin
    FillRoundRect(D, X, Y, S, S, 4, CInset);
    DBox(D, X + 1, Y + 1, S - 2, 1, IdleC);
    DBox(D, X + 1, Y + S - 2, S - 2, 1, IdleC);
    DBox(D, X + 1, Y + 1, 1, S - 2, IdleC);
    DBox(D, X + S - 2, Y + 1, 1, S - 2, IdleC);
  end;
end;