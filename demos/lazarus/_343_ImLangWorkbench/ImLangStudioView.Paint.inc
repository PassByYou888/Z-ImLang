{
  ImLangStudioView.Paint.inc - every pixel of Studio 2.0 is drawn here through
  TDrawEngine.  No LCL controls are created at runtime.
}

const
  WB_EFFECT_COUNT = 10;
  WB_EffectTitle: array[0..WB_EFFECT_COUNT - 1] of string = (
    '文字描边 + 阴影', '霓虹发光标题', '字距 + 大写排印', '纵向渐变海报',
    '图片调色滤镜', '复古双色调', '像素化 + 反色', '叠图混合 screen',
    '旋转 + 透明度', '艺术胶片边框');
  WB_EffectDesc: array[0..WB_EFFECT_COUNT - 1] of string = (
    'stroke / strokecolor / shadowdy',
    'glow / glowcolor / strokecolor',
    'spacing / uppercase / 主标题',
    'grad / angle / rings 视觉海报',
    'brightness contrast saturation vignette blur',
    'duotone duodark duolight sepia grain',
    'pixelate invert（把图片换成你的路径）',
    'image + blend=screen + opacity',
    'rotate / opacity / shadow 组合',
    'photo-frame 样式 + 双图叠加');
  WB_EffectCode: array[0..WB_EFFECT_COUNT - 1] of string = (
    'canvas 1200x630 bg=#0f172a' + #10 +
    'text "STROKE & SHADOW" 600 270 size=112 color=#ffffff align=center stroke=4 strokecolor=#0ea5e9 shadow=true shadowdy=12' + #10 +
    'text "TEXT EFFECTS · Z.IMLANG 1.5" 600 390 size=28 color=#94a3b8 align=center spacing=2' + #10 +
    'out "text_stroke.png"',
    'canvas 1200x630 bg=#050816' + #10 +
    'text "NEON GLOW" 600 280 size=132 color=#f8fafc align=center stroke=3 strokecolor=#a855f7 glow=14 glowcolor=#38bdf8' + #10 +
    'text "SIXTEEN-WAY OUTLINE + DOUBLE HALO" 600 410 size=26 color=#7dd3fc align=center spacing=2' + #10 +
    'out "text_glow.png"',
    'canvas 1200x630 grad="#111827,#1e1b4b" angle=135' + #10 +
    'text "SPACED TYPOGRAPHY" 600 280 size=92 color=#ffffff align=center spacing=8 uppercase=true' + #10 +
    'text "uppercase=true spacing=8" 600 390 size=26 color=#a5b4fc align=center' + #10 +
    'out "text_spacing.png"',
    'canvas 1200x630 bg=#0b1220' + #10 +
    'rings 980 160 r0=70 rstep=46 count=7 color=#38bdf8 lw=3 opacity=0.28' + #10 +
    'dots 80 90 560 230 gap=28 radius=3 color=#334155' + #10 +
    'text "GRADIENT" 100 300 size=126 color=#ffffff shadow=true' + #10 +
    'text "POSTER" 104 430 size=126 color=#38bdf8 shadow=true' + #10 +
    'out "gradient_poster.png"',
    'canvas 1200x630 bg=#0b1220' + #10 +
    'image "photo.jpg" 0 0 1200 630 fit=cover brightness=1.12 contrast=1.18 saturation=1.3 vignette=0.35 blur=1.5' + #10 +
    'text "CINEMATIC FILTER" 80 520 size=68 color=#ffffff shadow=true' + #10 +
    'out "photo_filter.jpg"',
    'canvas 1200x630 bg=#0b1220' + #10 +
    'image "photo.jpg" 0 0 1200 630 fit=cover duotone=true duodark=#1e1b4b duolight=#f9a8d4 sepia=0.25 grain=0.08' + #10 +
    'text "RETRO DUOTONE" 80 520 size=68 color=#ffffff shadow=true' + #10 +
    'out "photo_duotone.jpg"',
    'canvas 1200x630 bg=#0b1220' + #10 +
    'image "photo.jpg" 0 0 1200 630 fit=cover pixelate=10 invert=true' + #10 +
    'text "PIXEL / INVERT" 80 520 size=68 color=#ffffff' + #10 +
    'out "photo_pixel.jpg"',
    'canvas 1200x630 bg=#020617' + #10 +
    'image "photo.jpg" 0 0 1200 630 fit=cover opacity=0.85' + #10 +
    'image "overlay.png" 0 0 1200 630 fit=cover blend=screen opacity=0.65' + #10 +
    'text "BLEND MODE" 80 520 size=72 color=#ffffff shadow=true' + #10 +
    'out "blend_screen.png"',
    'canvas 1200x630 bg=#0f172a' + #10 +
    'roundrect 160 140 540 350 r=28 grad="#f97316,#ec4899" angle=135 rotate=-8 shadow=26 shadowcolor=#000000cc' + #10 +
    'roundrect 520 180 540 350 r=28 grad="#22d3ee,#3b82f6" angle=135 rotate=7 opacity=0.82 shadow=22' + #10 +
    'text "ROTATE + ALPHA" 600 570 size=48 color=#e2e8f0 align=center' + #10 +
    'out "rotate_alpha.png"',
    'card style=photo-frame theme=ocean tag="FRAME" title="Gallery Frame" subtitle="photo-frame + image2 + layers" image="photo.jpg" image2="photo2.jpg" w=1200 h=630 out="frame_card.png"');

function ClipText(D: TDrawEngine; const S: string; Size, MaxW: TDEFloat): string;
var
  N, P: Integer;
begin
  Result := S;
  if (S = '') or (MaxW <= 0) then
  begin
    Result := '';
    Exit;
  end;
  if TextW(D, S, Size) <= MaxW then
      Exit;
  N := Length(S);
  while (N > 1) and (TextW(D, Copy(S, 1, N) + '…', Size) > MaxW) do
    begin
      N := N - 1;
      while (N > 1) and ((Ord(S[N]) and $C0) = $80) do
          N := N - 1;
    end;
  Result := Copy(S, 1, N) + '…';
end;

procedure TImLangStudioView.PaintTopButton(D: TDrawEngine; const R: TUIRect;
  const Caption: string; Kind: Byte; Enabled: Boolean = True);
var
  X, Y, W, H: TDEFloat;
  Hov: Boolean;
  FillC, StrokeC, TxtC: TDEColor;
  Rad, BS: TDEFloat;
begin
  X := RX0(R); Y := RY0(R); W := RWid(R); H := RHei(R);
  Hov := Enabled and UIContains(R, FMouseX, FMouseY);
  Rad := 8;
  case Kind of
    0: begin
      FillC := ColA(CHover, 0.0);
      if Hov then FillC := CHover;
      StrokeC := ColA(CBorder, 0.0);
      TxtC := CText2;
      if Hov then TxtC := CText1;
    end;
    1: begin
      FillC := CCard;
      if Hov then FillC := CPanel3;
      StrokeC := CBorder2;
      if Hov then StrokeC := CAccentLine;
      TxtC := CText1;
    end;
    2: begin
      FillC := CAccent;
      if Hov then FillC := DEColor(0.38, 0.60, 1.0, 1.0);
      StrokeC := ColA(CAccent, 0.0);
      TxtC := CWhite;
    end;
  else
    begin
      { toggle active }
      FillC := CAccentTint;
      if Hov then FillC := DEColor(0.160, 0.255, 0.435, 1.0);
      StrokeC := CAccentLine;
      TxtC := DEColor(0.760, 0.870, 1.0, 1.0);
    end;
  end;
  if not Enabled then
  begin
    FillC := CPanel2;
    StrokeC := CBorder;
    TxtC := CText3;
  end;
  if Kind = 2 then
  begin
    FillRoundRect(D, X, Y, W, H, Rad, FillC);
    { soft top highlight for the primary button }
    FillRoundRect(D, X + 1, Y + 1, W - 2, H * 0.46, Rad - 1, DEColor(1, 1, 1, 0.09));
    DBorder(D, X + 0.5, Y + 0.5, W - 1, H - 1, DEColor(1, 1, 1, 0.10), 1);
  end
  else
      DrawRoundRect(D, X, Y, W, H, Rad, FillC, StrokeC, 1.0);
  BS := 12.0;
  if H < 28 then BS := 10.5;
  TxtCenter(D, X + 4, Y, W - 8, H, Caption, BS, TxtC);
end;

procedure TImLangStudioView.PaintTopBar(D: TDrawEngine);
var
  X, Y, W, H, TW, SubW, BX: TDEFloat;
  R: TUIRect;
  SubT: string;
  LiveOn: Boolean;
begin
  D.FillBox(RTop, CPanel2);
  D.FillBox(RectV2(0, ST_TOP_H - 1, RW, ST_TOP_H), CBorder);
  { brand mark }
  X := 16; Y := 12;
  FillRoundRect(D, X, Y, 32, 32, 9, CAccent);
  D.PushClip(RectV2(X + 16, Y, X + 32, Y + 32));
  FillRoundRect(D, X, Y, 32, 32, 9, CAccent2);
  D.PopClip;
  { mini card glyph }
  DrawRoundBorder(D, X + 8, Y + 9, 16, 14, 3, ColA(CWhite, 0.94), 1.8);
  DBox(D, X + 11, Y + 13.5, 10, 1.5, ColA(CWhite, 0.9));
  DBox(D, X + 11, Y + 17, 6.5, 1.5, ColA(CWhite, 0.75));

  TxtLeft(D, 56, 8, 98, 25, 'Z.ImLang', 19.5, CText1);
  FillRoundRect(D, 158, 14, 56, 18, 9, CAccentTint);
  TxtCenter(D, 158, 14, 56, 18, 'STUDIO ' + Copy(ImLangVersion, 1, 3), 8.5, DEColor(0.76, 0.87, 1.0, 1.0));
  DBox(D, 221, 14, 1, 28, CBorder);

  { panel toggle }
  R := RTopPanel;
  if UIContains(R, FMouseX, FMouseY) and (not ActiveModal) then
      FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CHover);
  DBox(D, RX0(R) + 8, RY0(R) + 11, 16, 1.8, CText2);
  DBox(D, RX0(R) + 8, RY0(R) + 15.1, 16, 1.8, CText2);
  DBox(D, RX0(R) + 8, RY0(R) + 19.2, 11, 1.8, CText2);

  { file identity }
  X := 270;
  SubW := RX0(RTopOpen) - X - 8;
  if SubW < 60 then SubW := 60;
  { file glyph }
  DrawRoundRect(D, X, 18, 14, 18, 3, CPanel3, CBorder2, 1.0);
  DBox(D, X + 3, 23, 8, 1.2, CText3);
  DBox(D, X + 3, 26.5, 8, 1.2, CText3);
  DBox(D, X + 3, 30, 5, 1.2, CText3);
  TxtLeft(D, X + 22, 9, SubW - 22, 22, ClipText(D, FDisplayName, 13, SubW - 40), 13, CText1);
  TW := 0;
  FCodeRenderer.Measure(ClipText(D, FDisplayName, 13, SubW - 40), 13, TW, H, H);
  if FDirty then
      D.FillEllipse(RectV2(X + 22 + TW + 6, 17, X + 22 + TW + 14, 25), CWarn);
  { subtitle }
  if FCurrentFile <> '' then
      SubT := FCurrentFile
  else
      SubT := '示例脚本 · 可直接编辑';
  if FRenderPending then
      SubT := SubT + '  ·  等待渲染…';
  TxtLeft(D, X + 22, 29, SubW - 22, 17, ClipText(D, SubT, 9.5, SubW - 22), 9.5, CText3);

  { buttons }
  PaintTopButton(D, RTopOpen, '打开', 1);
  PaintTopButton(D, RTopSave, '保存', 1);
  PaintTopButton(D, RTopHelp, '帮助 F1', 0);
  PaintTopButton(D, RTopExportAll, '导出全部', 1);
  PaintTopButton(D, RTopExport, '导出', 1);
  LiveOn := FLive;
  if LiveOn then
      PaintTopButton(D, RTopLive, '● 实时', 3)
  else
      PaintTopButton(D, RTopLive, '○ 实时', 1);
  PaintTopButton(D, RTopRender, '渲染 Ctrl+Enter', 2);
  PaintTopButton(D, RTopFont, '字体', 1);
  PaintTopButton(D, RTopAuto, '自动匹配', 1);
  PaintTopButton(D, RTopSD, 'SD 生图', 1);
  PaintTopButton(D, RTopAI, 'AI 编排', 1);
  PaintTopButton(D, RTopPopout, '独立预览', 1);
  case FLayoutMode of
    0: PaintTopButton(D, RTopLayout, '标准布局', 1);
    1: PaintTopButton(D, RTopLayout, '宽预览', 3);
    2: PaintTopButton(D, RTopLayout, '上下分栏', 3);
  else
    PaintTopButton(D, RTopLayout, '专注预览', 3);
  end;
end;

procedure TImLangStudioView.PaintRail(D: TDrawEngine);
const
  Names: array[0..4] of string = ('案例', '教程', '风格', '效果', '关于');
var
  I, Sel: Integer;
  R: TUIRect;
  X, Y: TDEFloat;
  Hov, IsOn: Boolean;
begin
  D.FillBox(RRail, CPanel);
  DBox(D, ST_RAIL_W - 1, RY0(RRail), 1, RHei(RRail), CBorder);
  if FModal = smLearn then Sel := 1
  else if (FLayoutMode = 3) or (not FPanelOpen) then Sel := -1
  else
  begin
    case FPanel of
      spExamples: Sel := 0;
      spStyles: Sel := 2;
      spEffects: Sel := 3;
    else
      Sel := 4;
    end;
  end;
  for I := 0 to 4 do
    begin
      Y := ST_TOP_H + 20 + I * 64;
      R := UIRectWH(8, Y, 40, 56);
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      IsOn := (I = Sel) and ((I = 1) or FPanelOpen);
      if IsOn then
          FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 10, CPanel2)
      else if Hov then
          FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 10, CHover);
      if IsOn then
          FillRoundRect(D, 0, Y + 14, 3, 28, 1.5, CAccent);
      DrawRailIcon(D, I, 28, Y + 20, CAccent);
      if not IsOn then
      begin
        { redraw in muted over the accent base when inactive }
        DrawRailIcon(D, I, 28, Y + 20, CText3);
      end;
      TxtCenter(D, 4, Y + 34, 48, 18, Names[I], 10, IfCol(IsOn, CText1, CText3));
    end;
  { rail footer }
  TxtCenter(D, 4, RH - ST_STATUS_H - 72, 48, 16, 'v' + ImLangVersion, 8.5, CText3);
  R := RRailHelp;
  Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 10,
    IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CAccentLine, CBorder), 1);
  TxtCenter(D, RX0(R), RY0(R), RWid(R), RHei(R), '?', 16, CText2);
end;

procedure TImLangStudioView.PaintLibrary(D: TDrawEngine);
var
  Title, Sub: string;
  I: Integer;
  R: TUIRect;
  Hov, Sel: Boolean;
  Cap: string;
begin
  if (not FPanelOpen) or (RWid(RLib) <= 1) then
      Exit;
  D.FillBox(RLib, CPanel);
  DBox(D, RX1(RLib) - 1, RY0(RLib), 1, RHei(RLib), CBorder);
  case FPanel of
    spExamples: begin Title := '案例库'; Sub := '点击载入脚本并立即渲染'; end;
    spStyles: begin Title := '样式与模板库'; Sub := ''; end;
    spEffects: begin Title := '特效与滤镜库'; Sub := '点击插入特效/滤镜演示脚本'; end;
  else
    begin Title := '关于'; Sub := 'Z.ImLang Studio ' + ImLangVersion; end;
  end;
  TxtLeft(D, ST_RAIL_W + 16, ST_TOP_H + 10, 180, 22, Title, 14.5, CText1);
  if FPanel = spStyles then
    begin
      for I := 0 to 1 do
        begin
          R := FStyleTabRects[I];
          Sel := I = FStyleMode;
          Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
          if I = 0 then Cap := '样式 ' + IntToStr(ImCardStyleCount)
          else Cap := '模板 ' + IntToStr(ImTemplateCount);
          if Sel then
              DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 4, CAccentTint, CAccent, 1)
          else
              DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 4,
                IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
          TxtCenter(D, RX0(R), RY0(R), RWid(R), RHei(R), Cap, 9,
            IfCol(Sel, CAccent, CText2));
        end;
    end
  else
      TxtLeft(D, ST_RAIL_W + 16, ST_TOP_H + 31, 220, 16, Sub, 10, CText3);
  DBox(D, ST_RAIL_W, ST_TOP_H + 55, ST_LIB_W - 1, 1, CBorder);
  case FPanel of
    spExamples: PaintExamplesPanel(D);
    spStyles: PaintStylesPanel(D);
    spEffects: PaintEffectsPanel(D);
  else
    PaintAboutPanel(D);
  end;
end;

procedure TImLangStudioView.PaintExamplesPanel(D: TDrawEngine);
var
  I, Idx, N, RowY, ListTop, ListBottom, ListH, VisRows, FirstRow, LastRow, MaxScroll: Integer;
  R, RowR: TUIRect;
  X, Y, W, H, TW: TDEFloat;
  Hov, Sel: Boolean;
  S: string;
  ScrollBarH, ThumbH, ThumbY: TDEFloat;
  MaxW: TDEFloat;
begin
  RefreshChips;
  { search box }
  X := RX0(RSearchBox); Y := RY0(RSearchBox); W := RWid(RSearchBox); H := RHei(RSearchBox);
  DrawRoundRect(D, X, Y, W, H, 8, CInset,
    IfCol(FSearchActive, CAccent, CBorder), 1);
  DrawMagnifier(D, X + 18, Y + 17, IfCol(FSearchActive, CAccent, CText3));
  if FSearchText = '' then
      TxtLeft(D, X + 34, Y, W - 62, H, '搜索案例、分类、关键词…', 11, CText3)
  else
  begin
    S := ClipText(D, FSearchText, 11, W - 64);
    TxtLeft(D, X + 34, Y, W - 62, H, S, 11, CText1);
    if FSearchActive and FBlinkOn then
    begin
      TW := TextW(D, S, 11);
      DBox(D, X + 35 + TW, Y + 9, 1.4, H - 18, CAccent);
    end;
  end;
  if FSearchText <> '' then
  begin
    R := RSearchClear;
    if UIContains(R, FMouseX, FMouseY) and (not ActiveModal) then
        FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 5, CHover);
    DrawCross(D, RX0(R) + RWid(R) / 2, RY0(R) + RHei(R) / 2, 4, CText2, 1.6);
  end;

  { category chips }
  for I := 0 to High(FChipRects) do
    begin
      R := FChipRects[I];
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      Sel := FChipLabels[I] = FCat;
      if Sel then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 13,
            CAccentTint, CAccent, 1)
      else
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 13,
            IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
      TxtCenter(D, RX0(R), RY0(R), RWid(R), RHei(R), FChipLabels[I], 10.5,
        IfCol(Sel, CAccent, CText2));
    end;

  { list }
  ListTop := Round(ST_TOP_H + 172);
  ListBottom := Round(RH - ST_STATUS_H - 8);
  ListH := ListBottom - ListTop;
  if ListH < 50 then
      ListH := 50;
  VisRows := Max(1, (ListH + 6) div 62);
  N := Length(FExampleFilter);
  MaxScroll := Max(0, N * 62 - 6 - ListH);
  FExampleScroll := EnsureRange(FExampleScroll, 0, MaxScroll);

  D.PushClip(RectV2(ST_RAIL_W, ListTop, ST_RAIL_W + ST_LIB_W, ListBottom));
  if N = 0 then
  begin
    TxtCenter(D, ST_RAIL_W + 12, ListTop + 20, ST_LIB_W - 24, 24, '没有匹配的案例', 12.5, CText2);
    TxtCenter(D, ST_RAIL_W + 12, ListTop + 44, ST_LIB_W - 24, 20, '试试清空搜索或换一个分类', 10.5, CText3);
  end
  else
  begin
    FirstRow := FExampleScroll div 62;
    LastRow := Min(N - 1, FirstRow + VisRows + 1);
    for I := FirstRow to LastRow do
      begin
        Idx := FExampleFilter[I];
        RowY := ListTop + I * 62 - FExampleScroll;
        RowR := UIRectWH(ST_RAIL_W + 10, RowY + 3, ST_LIB_W - 20, 56);
        Hov := UIContains(RowR, FMouseX, FMouseY) and (not ActiveModal);
        Sel := Idx = FExampleSel;
        if Sel then
            DrawRoundRect(D, RX0(RowR), RY0(RowR), RWid(RowR), RHei(RowR), 9,
              CCard, CAccentLine, 1)
        else if Hov then
            FillRoundRect(D, RX0(RowR), RY0(RowR), RWid(RowR), RHei(RowR), 9, CHover);
        if Sel then
            FillRoundRect(D, RX0(RowR), RY0(RowR) + 12, 3, 32, 1.5, CAccent);
        { index badge }
        FillRoundRect(D, RX0(RowR) + 11, RY0(RowR) + 14, 28, 28, 7, CPanel3);
        TxtCenter(D, RX0(RowR) + 11, RY0(RowR) + 14, 28, 28,
          Format('%.2d', [Idx + 1]), 10, IfCol(Sel, CAccent, CText2));
        MaxW := RWid(RowR) - 56 - 36;
        TxtLeft(D, RX0(RowR) + 48, RY0(RowR) + 7, MaxW, 20,
          ClipText(D, WbExamples[Idx].Title, 12.5, MaxW), 12.5, CText1);
        { category chip top right }
        S := ExampleCats[Idx];
        TW := TextW(D, S, 9) + 12;
        FillRoundRect(D, RX1(RowR) - TW - 8, RY0(RowR) + 8, TW, 16, 8, CPanel3);
        TxtCenter(D, RX1(RowR) - TW - 8, RY0(RowR) + 8, TW, 16, S, 9, CText3);
        MaxW := RWid(RowR) - 56 - 14;
        TxtLeft(D, RX0(RowR) + 48, RY0(RowR) + 29, MaxW, 18,
          ClipText(D, ExampleBlurbs[Idx], 10, MaxW), 10, CText3);
      end;
  end;
  D.PopClip;

  if MaxScroll > 0 then
  begin
    ScrollBarH := ListH - 8;
    ThumbH := Max(28, ScrollBarH * ListH / (N * 62 - 6));
    ThumbY := ListTop + 4 + (ScrollBarH - ThumbH) * (FExampleScroll / MaxScroll);
    FillRoundRect(D, ST_RAIL_W + ST_LIB_W - 7, ListTop + 4, 3, ScrollBarH, 1.5,
      ColA(CBorder, 0.8));
    FillRoundRect(D, ST_RAIL_W + ST_LIB_W - 7, ThumbY, 3, ThumbH, 1.5, CBorder2);
  end;
end;

procedure TImLangStudioView.PaintStylesPanel(D: TDrawEngine);
const
  PalCols = 5;
var
  I, J, Idx, Row, Col, N, VisN, VisRows, Rows, ListTop, ListBottom, ListH, MaxScroll: Integer;
  R: TUIRect;
  X, Y, CellW, CellH, Stride, ThumbH, ScrollBarH, ThumbH2, ThumbY, RowH: TDEFloat;
  P: TImPalette;
  Hov, Sel: Boolean;
  Name, S: string;
begin
  SyncThumbs;
  { palette chips: 2 rows x 5 (10 per page) with header paging for 46 themes }
  if FStyleMode = 0 then
  begin
  SetLength(FPalRects, Length(FPaletteNames));
  N := Length(FPaletteNames);
  Rows := (N + 9) div 10;
  if Rows < 1 then Rows := 1;
  if FPalettePage < 0 then FPalettePage := 0;
  if FPalettePage >= Rows then FPalettePage := Rows - 1;
  TxtLeft(D, ST_RAIL_W + 16, ST_TOP_H + 60, 170, 16,
    '色板 PALETTE · ' + IntToStr(N) + '  ' + IntToStr(FPalettePage + 1) + '/' + IntToStr(Rows), 10, CText3);
  R := UIRectWH(ST_RAIL_W + ST_LIB_W - 52, ST_TOP_H + 57, 18, 18);
  Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(R), RY0(R), 18, 18, 5, IfCol(Hov, CPanel3, CPanel2), CBorder, 1);
  TxtCenter(D, RX0(R), RY0(R), 18, 18, '‹', 10, IfCol(FPalettePage > 0, CText1, CText3));
  R := UIRectWH(ST_RAIL_W + ST_LIB_W - 30, ST_TOP_H + 57, 18, 18);
  Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(R), RY0(R), 18, 18, 5, IfCol(Hov, CPanel3, CPanel2), CBorder, 1);
  TxtCenter(D, RX0(R), RY0(R), 18, 18, '›', 10, IfCol(FPalettePage < Rows - 1, CText1, CText3));
  for I := 0 to High(FPaletteNames) do
    begin
      if (I div 10) <> FPalettePage then
          Continue;
      J := I - FPalettePage * 10;
      Col := J mod PalCols;
      Row := J div PalCols;
      R := UIRectWH(ST_RAIL_W + 12 + Col * 50, ST_TOP_H + 80 + Row * 35, 44, 29);
      FPalRects[I] := R;
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      Sel := I = FPaletteIndex;
      if Sel then
          DrawRoundRect(D, RX0(R), RY0(R), 44, 29, 7, CAccentTint, CAccent, 1)
      else
          DrawRoundRect(D, RX0(R), RY0(R), 44, 29, 7,
            IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
      P := ImPaletteOf(FPaletteNames[I]);
      D.FillEllipse(RectV2(RX0(R) + 6, RY0(R) + 4, RX0(R) + 14, RY0(R) + 12), RgbaToCol(P.Bg1));
      D.FillEllipse(RectV2(RX0(R) + 18, RY0(R) + 4, RX0(R) + 26, RY0(R) + 12), RgbaToCol(P.Accent1));
      D.FillEllipse(RectV2(RX0(R) + 30, RY0(R) + 4, RX0(R) + 38, RY0(R) + 12), RgbaToCol(P.Accent2));
      TxtCenter(D, RX0(R) + 1, RY0(R) + 13, 42, 14,
        ClipText(D, FPaletteNames[I], 8.5, 42), 8.5, IfCol(Sel, CText1, CText2));
    end;

  DBox(D, ST_RAIL_W + 12, ST_TOP_H + 186, ST_LIB_W - 24, 1, CBorder);
  end;

  { category filter chips: 全部 / 文字 / 图文 / 叠图 / 数据 / 高清 / 竖屏 / 皮肤 }
  for I := 0 to 7 do
    begin
      R := FStyleCatRects[I];
      case I of
        0: S := 'all';
        1: S := 'text';
        2: S := 'photo';
        3: S := 'layer';
        4: S := 'data';
        5: S := 'hd';
        6: S := 'story';
      else
        S := 'skin';
      end;
      Sel := (FStyleCatFilter = S);
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      if Sel then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 6, CAccentTint, CAccent, 1)
      else
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 6,
            IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder, CBorder), 1);
      TxtCenter(D, RX0(R), RY0(R), RWid(R), RHei(R), FStyleCatLabels[I], 9.5,
        IfCol(Sel, CAccent, CText2));
    end;

  if FStyleMode = 1 then
    begin
      RefreshTemplateFilter;
      VisN := Length(FTemplateVisible);
      ListTop := Round(ST_TOP_H + 128);
      ListBottom := Round(RH - ST_STATUS_H - 8);
      ListH := ListBottom - ListTop;
      if ListH < 60 then ListH := 60;
      RowH := 56;
      Stride := 62;
      MaxScroll := Max(0, VisN * 62 - 6 - ListH);
      FTemplateScroll := EnsureRange(FTemplateScroll, 0, MaxScroll);
      SetLength(FTemplateRects, ImTemplateCount);
      for I := 0 to High(FTemplateRects) do
        FTemplateRects[I] := UIRectWH(-2000, -2000, 1, 1);
      D.PushClip(RectV2(ST_RAIL_W, ListTop, ST_RAIL_W + ST_LIB_W, ListBottom));
      if VisN = 0 then
        begin
          TxtCenter(D, ST_RAIL_W + 12, ListTop + 24, ST_LIB_W - 24, 24, '该分类暂无模板', 10.5, CText3);
        end
      else
        begin
          for J := 0 to VisN - 1 do
            begin
              Idx := FTemplateVisible[J];
              Y := ListTop + J * Stride - FTemplateScroll;
              R := UIRectWH(ST_RAIL_W + 10, Y, ST_LIB_W - 20, RowH);
              FTemplateRects[Idx] := R;
              if (Y + RowH < ListTop - 2) or (Y > ListBottom + 2) then
                  Continue;
              Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
              Sel := Idx = FTemplateIndex;
              if Sel then
                  DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CCard, CAccentLine, 1)
              else if Hov then
                  FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CHover);
              if Sel then
                  FillRoundRect(D, RX0(R), RY0(R) + 12, 3, 32, 1.5, CAccent);
              S := ImTemplateName(Idx);
              if Sel then
                  TxtLeft(D, RX0(R) + 10, RY0(R) + 4, RWid(R) - 16, 18,
                    ClipText(D, S, 10.5, RWid(R) - 16), 10.5, CAccent)
              else
                  TxtLeft(D, RX0(R) + 10, RY0(R) + 4, RWid(R) - 16, 18,
                    ClipText(D, S, 10.5, RWid(R) - 16), 10.5, CText1);
              TxtLeft(D, RX0(R) + 10, RY0(R) + 22, RWid(R) - 16, 16,
                ClipText(D, ImTemplateScene(Idx), 9.5, RWid(R) - 16), 9.5, CText2);
              S := ImTemplateStyle(Idx) + '  ·  ' +
                IntToStr(ImTemplateWidth(Idx)) + 'x' + IntToStr(ImTemplateHeight(Idx)) +
                '  ·  ' + ImTemplateTheme(Idx);
              TxtLeft(D, RX0(R) + 10, RY0(R) + 38, RWid(R) - 16, 14,
                ClipText(D, S, 8.5, RWid(R) - 16), 8.5, CText3);
            end;
        end;
      D.PopClip;
      if MaxScroll > 0 then
        begin
          ScrollBarH := ListH - 8;
          ThumbH2 := Max(30, ScrollBarH * ListH / (VisN * 62 - 6));
          ThumbY := ListTop + 4 + (ScrollBarH - ThumbH2) * (FTemplateScroll / MaxScroll);
          FillRoundRect(D, ST_RAIL_W + ST_LIB_W - 7, ListTop + 4, 3, ScrollBarH, 1.5, CBorder);
          FillRoundRect(D, ST_RAIL_W + ST_LIB_W - 7, ThumbY, 3, ThumbH2, 1.5, CBorder2);
        end;
      Exit;
    end;

  RefreshStyleFilter;
  VisN := Length(FStyleVisible);
  ListTop := Round(ST_TOP_H + 256);
  ListBottom := Round(RH - ST_STATUS_H - 8);
  ListH := ListBottom - ListTop;
  if ListH < 60 then ListH := 60;
  Rows := (VisN + 1) div 2;
  CellW := (ST_LIB_W - 24 - 8) / 2;
  ThumbH := CellW * 9 / 16;
  CellH := ThumbH + 24;
  Stride := CellH + 8;
  MaxScroll := Max(0, Round(Rows * Stride - 8 - ListH));
  FStyleScroll := EnsureRange(FStyleScroll, 0, MaxScroll);
  SetLength(FStyleRects, ImCardStyleCount);
  for I := 0 to High(FStyleRects) do
    FStyleRects[I] := UIRectWH(-2000, -2000, 1, 1);

  D.PushClip(RectV2(ST_RAIL_W, ListTop, ST_RAIL_W + ST_LIB_W, ListBottom));
  for J := 0 to VisN - 1 do
    begin
      I := FStyleVisible[J];
      Col := J mod 2;
      Row := J div 2;
      X := ST_RAIL_W + 12 + Col * (CellW + 8);
      Y := ListTop + Row * Stride - FStyleScroll;
      R := UIRectWH(X, Y, CellW, CellH);
      FStyleRects[I] := R;
      if (Y + CellH < ListTop - 2) or (Y > ListBottom + 2) then
          Continue;
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      Sel := I = FStyleIndex;
      FillRoundRect(D, X, Y, CellW, ThumbH, 7, CPanel2);
      if (I <= High(FThumbs)) and (FThumbs[I] <> nil) then
          D.DrawPicture(FThumbs[I], RectV2(0, 0, FThumbs[I].Width, FThumbs[I].Height),
            RectV2(X + 1, Y + 1, X + CellW - 1, Y + ThumbH - 1), 1.0)
      else
      begin
        DBox(D, X + CellW * 0.18, Y + ThumbH * 0.30, CellW * 0.64, 3, CText3);
        DBox(D, X + CellW * 0.18, Y + ThumbH * 0.48, CellW * 0.42, 3, CText3);
      end;
      if Sel then
          DrawRoundBorder(D, X, Y, CellW, CellH, 7, CAccent, 1.5)
      else if Hov then
          DrawRoundBorder(D, X, Y, CellW, CellH, 7, CBorder2, 1.0)
      else
          DrawRoundBorder(D, X, Y, CellW, ThumbH, 7, CBorder, 1.0);
      Name := ImCardStyleName(I);
      if Sel then
          TxtCenter(D, X, Y + ThumbH + 3, CellW, 18, Name, 10.5, CAccent)
      else
          TxtCenter(D, X, Y + ThumbH + 3, CellW, 18, Name, 10.5,
            IfCol(Hov, CText1, CText2));
    end;
  D.PopClip;

  if MaxScroll > 0 then
  begin
    ScrollBarH := ListH - 8;
    ThumbH2 := Max(30, ScrollBarH * ListH / (Rows * Stride - 8));
    ThumbY := ListTop + 4 + (ScrollBarH - ThumbH2) * (FStyleScroll / MaxScroll);
    FillRoundRect(D, ST_RAIL_W + ST_LIB_W - 7, ListTop + 4, 3, ScrollBarH, 1.5, CBorder);
    FillRoundRect(D, ST_RAIL_W + ST_LIB_W - 7, ThumbY, 3, ThumbH2, 1.5, CBorder2);
  end;
  if VisN = 0 then
      TxtCenter(D, ST_RAIL_W + 12, ListTop + 30, ST_LIB_W - 24, 24, '该分类暂无样式', 10.5, CText3);
end;

procedure TImLangStudioView.PaintAboutPanel(D: TDrawEngine);
var
  X, Y: TDEFloat;
  procedure Row(const L, V: string);
  begin
    TxtLeft(D, X, Y, 88, 20, L, 10.5, CText3);
    TxtLeft(D, X + 82, Y, ST_LIB_W - 16 - 82, 20, ClipText(D, V, 10, ST_LIB_W - 16 - 82), 10, CText1);
    Y := Y + 22;
  end;
  procedure Head(const S: string);
  begin
    Y := Y + 9;
    TxtLeft(D, X, Y, 220, 20, S, 11.5, CAccent);
    Y := Y + 21;
  end;
  procedure Para(const S: string);
  var
    C, Cur: string;
    I: Integer;
  begin
    Cur := '';
    for I := 1 to Length(S) do
    begin
      C := S[I];
      if (Cur <> '') and (TextW(D, Cur + C, 10.5) > ST_LIB_W - 32) then
      begin
        TxtLeft(D, X, Y, ST_LIB_W - 24, 20, Cur, 10.5, CText2);
        Y := Y + 19;
        Cur := C;
      end
      else
          Cur := Cur + C;
    end;
    if Cur <> '' then
    begin
      TxtLeft(D, X, Y, ST_LIB_W - 24, 20, Cur, 10.5, CText2);
      Y := Y + 19;
    end;
    Y := Y + 3;
  end;
begin
  X := ST_RAIL_W + 16;
  Y := ST_TOP_H + 70;
  Head('Z.ImLang Studio ' + ImLangVersion);
  Para('用一行行文字生成卡片、海报、透明游戏素材与多图融合成品。');
  Head('核心能力');
  Row('语言版本', 'Z.ImLang v' + ZImLangVersion);
  Row('样式与模板', IntToStr(ImCardStyleCount) + ' 套样式 + ' + IntToStr(ImTemplateCount) + ' 个场景模板');
  Row('分类筛选', '全部/文字/图文/叠图/数据/高清/竖屏/皮肤');
  Row('色板', IntToStr(Length(ImSplit(ImPaletteNames, ','))) + ' 套主题配色（5x2 分页选择）');
  Row('图片与文字特效', '16 种混合 · 13 种滤镜 · 描边/发光/阴影/字距');
  Row('自定义字库', '系统字体 → .zFont → 引擎光栅化');
  Row('导出格式', 'PNG/WebP/JPG/BMP/GIF/TGA 共 9 种');
  Row('透明通道', 'PNG · WebP · BMP32 · GIF · TGA');
  Row('布局', '4 种布局切换 · 可拖拽分栏 · 独立预览窗口');
  Head('快速上手');
  Para('1. 在「风格」中选择分类（数据/高清/竖屏/皮肤），点击样式填写参数生成脚本');
  Para('2. 在「效果」中一键插入文字描边、发光与图片滤镜示例');
  Para('3. 顶栏「字体」把系统字体提取为 .zFont 并用于脚本');
  Para('4. 顶栏切换布局 / 独立预览 / 渲染，右侧选择格式后导出');
  Head('提示');
  Para('按 F1 打开完整快捷键与操作指南。左侧「教程」可以阅读内置语法文档，并可一键载入示例试用。');
  Para('把脚本另存为 .ims 后，可在 CLI、API、MCP 与工作台中复用。');
end;

procedure TImLangStudioView.PaintEditor(D: TDrawEngine);
var
  Vis, CurLine, I, Lo, Hi, Ln, FirstLn, LastLn: Integer;
  MaxScroll: Integer;
  LineText, NameShort: string;
  LY, SelL, SelR, CaretX, ScrollH, ThumbH, ThumbY: TDEFloat;
  LineTop: TDEFloat;
  LineStartPos, LineEndPos: Integer;
  HasSel: Boolean;
  SelStartOff, SelEndOff: Integer;
  TokX: TDEFloat;
  procedure DrawSeg(const Seg: string; const Col: TDEColor);
  begin
    if Seg = '' then
        Exit;
    FCodeRenderer.Draw(D, Seg, ST_EDITOR_FONT, TokX, LY - FCodeInkTop, Col);
    TokX := TokX + TextW(D, Seg, ST_EDITOR_FONT);
  end;
  procedure DrawTokens;
  var
    P, N, J, Q: Integer;
    C: Char;
    W: string;
    Seg: string;
    Col: TDEColor;
    Tmp: string;
  begin
    N := Length(LineText);
    P := 1;
    while P <= N do
      begin
        C := LineText[P];
        if C = '"' then
        begin
          J := P + 1;
          while J <= N do
          begin
            if LineText[J] = '\' then
            begin
              if J < N then Inc(J, 2) else Inc(J);
              Continue;
            end;
            if LineText[J] = '"' then
            begin
              Inc(J);
              Break;
            end;
            Inc(J);
          end;
          if J > N + 1 then J := N + 1;
          if J > N + 1 then J := N + 1;
          if J > N then J := N + 1;
          { J is one past the closing quote, or N+1 if unterminated }
          if (J >= 1) and (J <= N + 1) then
          begin
            Seg := Copy(LineText, P, Min(J, N + 1) - P);
            DrawSeg(Seg, CCodeStr);
            P := Min(J, N + 1);
          end
          else
              P := N + 1;
          Continue;
        end;
        if C = '#' then
        begin
          if IsHexColorAt(LineText, P) then
          begin
            J := P + 1;
            while (J <= N) and IsHexChar(LineText[J]) do
                Inc(J);
            DrawSeg(Copy(LineText, P, J - P), CCodeNum);
            P := J;
            Continue;
          end;
        end;
        if IsWordStart(C) then
        begin
          J := P + 1;
          while (J <= N) and IsWordChar(LineText[J]) do
              Inc(J);
          W := LowerCase(Copy(LineText, P, J - P));
          Tmp := Copy(LineText, P, J - P);
          if (J <= N) and (LineText[J] = '=') then
              Col := CCodeKey
          else if CodeKeyword(W) then
              Col := CAccent
          else if (W = 'true') or (W = 'false') or (W = 'transparent') or (W = 'none') then
              Col := CCodeNum
          else
              Col := CCodeFg;
          DrawSeg(Tmp, Col);
          P := J;
          Continue;
        end;
        if IsDigitChar(C) or ((C = '-') and (P < N) and IsDigitChar(LineText[P + 1])) then
        begin
          J := P + 1;
          while (J <= N) and (LineText[J] in ['0'..'9', '.', '%', 'x', 'X']) do
              Inc(J);
          DrawSeg(Copy(LineText, P, J - P), CCodeNum);
          P := J;
          Continue;
        end;
        { plain run (including UTF-8 and punctuation) }
        J := P;
        while (J <= N) and
          not (LineText[J] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '"', '#', '-']) do
            Inc(J);
        if J = P then
        begin
          Seg := Copy(LineText, P, Max(1, Utf8NextPos(LineText, P) - P));
          DrawSeg(Seg, CCodeFg);
          P := P + Max(1, Utf8NextPos(LineText, P) - P);
        end
        else
        begin
          DrawSeg(Copy(LineText, P, J - P), CCodeFg);
          P := J;
        end;
      end;
  end;
begin
  D.FillBox(REditor, CEditorBg);
  DBox(D, RX1(REditor) - 1, RY0(REditor), 1, RHei(REditor), CBorder);
  { tab bar }
  D.FillBox(REditorTabBar, CPanel);
  DBox(D, RX0(REditor), RY1(REditorTabBar) - 1, RWid(REditor), 1, CBorder);
  FillRoundRect(D, RX0(REditor) + 8, RY0(REditorTabBar) + 5, RWid(REditor) - 16, 31, 8,
    CEditorBg);
  DBox(D, RX0(REditor) + 12, RY1(REditorTabBar) - 1, RWid(REditor) - 24, 1.5, CAccent);
  NameShort := ClipText(D, FDisplayName, 12, RWid(REditor) - 150);
  TxtLeft(D, RX0(REditor) + 24, RY0(REditorTabBar) + 6, 220, 28, NameShort, 12, CText1);
  I := Round(TextW(D, NameShort, 12));
  if FDirty then
      D.FillEllipse(RectV2(RX0(REditor) + 24 + I + 6, RY0(REditorTabBar) + 16,
        RX0(REditor) + 24 + I + 14, RY0(REditorTabBar) + 24), CWarn);
  { language badge }
  FillRoundRect(D, RX1(REditor) - 106, RY0(REditorTabBar) + 10, 92, 20, 6, CPanel3);
  TxtCenter(D, RX1(REditor) - 106, RY0(REditorTabBar) + 10, 92, 20, 'Z.ImLang · IMS', 9.5, CText3);

  { computed visible lines and scroll clamp }
  Vis := Max(1, Floor((FEditorTextBottom - FEditorTextTop) / FLineH));
  MaxScroll := Max(0, FCodeLines.Count - Vis);
  FEditorScroll := EnsureRange(FEditorScroll, 0, MaxScroll);
  CurLine := PosToLine(FCaret);

  { gutter background }
  FillRoundRect(D, RX0(REditor), RY0(REditorTabBar) + 36, 50, RHei(REditor) - 36 - 28,
    0, CPanel);
  DBox(D, RX0(REditor) + 50, RY0(REditorTabBar) + 36, 1, RHei(REditor) - 36 - 28, CBorder);

  HasSel := (FSelAnchor >= 0) and (FSelAnchor <> FCaret);
  Lo := FCaret; Hi := FCaret;
  if HasSel then
  begin
    Lo := Min(FCaret, FSelAnchor);
    Hi := Max(FCaret, FSelAnchor);
  end;

  D.PushClip(RectV2(RX0(REditor) + 1, RY0(REditorTabBar) + 36,
    RX1(REditor) - 10, RY0(RDiagBar)));
  FirstLn := FEditorScroll;
  LastLn := Min(FCodeLines.Count - 1, FEditorScroll + Vis);
  LY := FEditorTextTop;
  for Ln := FirstLn to LastLn do
    begin
      LineTop := FEditorTextTop + (Ln - FEditorScroll) * FLineH;
      LY := LineTop;
      LineText := FCodeLines[Ln];
      LineStartPos := FLineStarts[Ln];
      LineEndPos := LineStartPos + Length(LineText);
      if Ln = CurLine then
      begin
        if FEditorFocused then
            DBox(D, RX0(REditor) + 51, LineTop, RWid(REditor) - 61, FLineH,
              DEColor(0.310, 0.549, 1.0, 0.055));
        TxtRight(D, RX0(REditor) + 6, LineTop, 36, FLineH, IntToStr(Ln + 1), 11, CAccent);
      end
      else
          TxtRight(D, RX0(REditor) + 6, LineTop, 36, FLineH, IntToStr(Ln + 1), 11, CText3);

      { selection rectangle }
      if HasSel and (Hi > LineStartPos) and (Lo < LineEndPos) then
      begin
        if Lo > LineStartPos then SelStartOff := Lo - LineStartPos else SelStartOff := 0;
        if Hi < LineEndPos then SelEndOff := Hi - LineStartPos else SelEndOff := LineEndPos - LineStartPos;
        SelL := FEditorTextX + TextW(D, Copy(LineText, 1, SelStartOff), ST_EDITOR_FONT);
        SelR := SelL + TextW(D, Copy(LineText, SelStartOff + 1, SelEndOff - SelStartOff), ST_EDITOR_FONT);
        DBox(D, SelL, LineTop, Max(2, SelR - SelL), FLineH, DEColor(0.310, 0.549, 1.0, 0.30));
      end;

      TokX := FEditorTextX;
      { comment line short-circuit }
      if Trim(LineText) <> '' then
      begin
        if Trim(LineText)[1] = '#' then
            DrawSeg(LineText, CCodeComment)
        else
            DrawTokens;
      end;

      { caret }
      if FEditorFocused and (Ln = CurLine) and FBlinkOn then
      begin
        CaretX := FEditorTextX;
        if FCaret > LineStartPos then
            CaretX := CaretX + TextW(D, Copy(LineText, 1, Min(FCaret - LineStartPos, Length(LineText))), ST_EDITOR_FONT);
        DBox(D, CaretX, LineTop + 2, 1.6, FLineH - 4, CText1);
      end;
    end;
  D.PopClip;

  { scrollbar }
  if MaxScroll > 0 then
  begin
    ScrollH := FEditorTextBottom - FEditorTextTop;
    ThumbH := Max(28, ScrollH * Vis / FCodeLines.Count);
    ThumbY := FEditorTextTop + (ScrollH - ThumbH) * (FEditorScroll / MaxScroll);
    FillRoundRect(D, RX1(REditor) - 9, FEditorTextTop, 3, ScrollH, 1.5, ColA(CBorder, 0.7));
    FillRoundRect(D, RX1(REditor) - 9, ThumbY, 3, ThumbH, 1.5, CBorder2);
  end;

  { diagnostics strip }
  D.FillBox(RDiagBar, CPanel);
  DBox(D, RX0(RDiagBar), RY0(RDiagBar), RWid(RDiagBar), 1, CBorder);
  if FRenderPending then
  begin
    D.FillEllipse(RectV2(RX0(RDiagBar) + 12, RY0(RDiagBar) + 11,
      RX0(RDiagBar) + 20, RY0(RDiagBar) + 19), CWarn);
    TxtLeft(D, RX0(RDiagBar) + 28, RY0(RDiagBar), RWid(RDiagBar) - 90, 28,
      '代码已修改 · 等待实时预览…', 10.5, CText2);
  end
  else if FDiagHasError or FRenderFailed then
  begin
    D.FillEllipse(RectV2(RX0(RDiagBar) + 12, RY0(RDiagBar) + 11,
      RX0(RDiagBar) + 20, RY0(RDiagBar) + 19), CDanger);
    TxtLeft(D, RX0(RDiagBar) + 28, RY0(RDiagBar), RWid(RDiagBar) - 90, 28,
      ClipText(D, FLastMsg, 10.5, RWid(RDiagBar) - 110), 10.5, CDanger);
  end
  else
  begin
    D.FillEllipse(RectV2(RX0(RDiagBar) + 12, RY0(RDiagBar) + 11,
      RX0(RDiagBar) + 20, RY0(RDiagBar) + 19), CGood);
    if FDiagLines.Count > 0 then
        NameShort := Format('%d 警告 · %d 语句 · %d ms', [FDiagLines.Count, FLastStmtCount, FLastRenderMs])
    else
        NameShort := Format('0 问题 · %d 语句 · %d ms', [FLastStmtCount, FLastRenderMs]);
    TxtLeft(D, RX0(RDiagBar) + 28, RY0(RDiagBar), RWid(RDiagBar) - 100, 28,
      NameShort, 10.5, CText3);
  end;
  TxtRight(D, RX1(RDiagBar) - 76, RY0(RDiagBar), 64, 28, '诊断 ›', 10, CText3);
end;

procedure TImLangStudioView.PaintRulers(D: TDrawEngine);
var
  X0, Y0, X1, Y1: TDEFloat;
  Steps: array[0..7] of TDEFloat;
  Major, Minor, DocA, DocB: Double;
  K, K0, K1: Integer;
  PX, PY, DocPx: TDEFloat;
  S: string;
  Mx, My: Boolean;
begin
  if FShowRulers then
  begin
    D.FillBox(RPrevCorner, CRulerBg);
    D.FillBox(RPrevRulerH, CRulerBg);
    D.FillBox(RPrevRulerV, CRulerBg);
    DBox(D, RX0(RPrevRulerH), RY1(RPrevRulerH) - 1, RWid(RPrevRulerH), 1, CBorder);
    DBox(D, RX1(RPrevRulerV) - 1, RY0(RPrevRulerV), 1, RHei(RPrevRulerV), CBorder);
    Steps[0] := 10; Steps[1] := 20; Steps[2] := 50; Steps[3] := 100;
    Steps[4] := 200; Steps[5] := 500; Steps[6] := 1000; Steps[7] := 2000;
    Major := 1000;
    K := High(Steps);
    while K >= 0 do
      begin
        if Steps[K] * FZoom >= 62 then
        begin
          Major := Steps[K];
          Break;
        end;
        Dec(K);
      end;
    Minor := Major / 5.0;
    if Minor * FZoom < 6 then
        Minor := Major;

    { horizontal ruler: doc X axis }
    X0 := RX0(RCanvas); X1 := RX1(RCanvas);
    DocA := (X0 - FOriginX) / FZoom;
    DocB := (X1 - FOriginX) / FZoom;
    K0 := Floor(DocA / Minor);
    K1 := Ceil(DocB / Minor);
    if K1 - K0 > 240 then
        K1 := K0 + 240;
    for K := K0 to K1 do
      begin
        PX := FOriginX + K * Minor * FZoom;
        if (PX < X0 - 1) or (PX > X1 + 1) then
            Continue;
        if (K mod 5) = 0 then
        begin
          DBox(D, PX, RY1(RPrevRulerH) - 12, 1, 12, CRulerTick);
          DocPx := K * Minor;
          S := FormatFloat('0', DocPx);
          TxtLeft(D, PX + 3, RY0(RPrevRulerH) + 2, 52, 14, S, 9, CRulerText);
        end
        else
            DBox(D, PX, RY1(RPrevRulerH) - 6, 1, 6, CRulerTick);
      end;

    { vertical ruler: doc Y axis }
    Y0 := RY0(RCanvas); Y1 := RY1(RCanvas);
    DocA := (Y0 - FOriginY) / FZoom;
    DocB := (Y1 - FOriginY) / FZoom;
    K0 := Floor(DocA / Minor);
    K1 := Ceil(DocB / Minor);
    if K1 - K0 > 240 then
        K1 := K0 + 240;
    for K := K0 to K1 do
      begin
        PY := FOriginY + K * Minor * FZoom;
        if (PY < Y0 - 1) or (PY > Y1 + 1) then
            Continue;
        if (K mod 5) = 0 then
        begin
          DBox(D, RX1(RPrevRulerV) - 10, PY, 10, 1, CRulerTick);
          S := FormatFloat('0', K * Minor);
          TxtRight(D, RX0(RPrevRulerV) + 2, PY - 8, 16, 15, S, 8, CRulerText);
        end
        else
            DBox(D, RX1(RPrevRulerV) - 5, PY, 5, 1, CRulerTick);
      end;

    { cursor markers }
    Mx := UIContains(RCanvas, FMouseX, FMouseY) and (not ActiveModal);
    if Mx then
    begin
      DBox(D, FMouseX, RY0(RPrevRulerH), 1, RHei(RPrevRulerH) - 1, CAccent);
      DBox(D, RX0(RPrevRulerV), FMouseY, RWid(RPrevRulerV) - 1, 1, CAccent);
    end;
  end
  else
  begin
    D.FillBox(RPrevCorner, CPanel);
    D.FillBox(RPrevRulerH, CPanel);
    D.FillBox(RPrevRulerV, CPanel);
    DBox(D, RX0(RPrevRulerH), RY1(RPrevRulerH) - 1, RWid(RPrevRulerH), 1, CBorder);
    DBox(D, RX1(RPrevRulerV) - 1, RY0(RPrevRulerV), 1, RHei(RPrevRulerV), CBorder);
    TxtCenter(D, RX0(RPrevRulerH), RY0(RPrevRulerH), RWid(RPrevRulerH), RHei(RPrevRulerH),
      '标尺已隐藏 · Ctrl+R 显示', 9.5, CText3);
  end;
  { corner glyph: small grid mark }
  D.FillBox(RectV2(RX0(RPrevCorner) + 8, RY0(RPrevCorner) + 9, RX0(RPrevCorner) + 18, RY0(RPrevCorner) + 10), CText3);
  D.FillBox(RectV2(RX0(RPrevCorner) + 8, RY0(RPrevCorner) + 14, RX0(RPrevCorner) + 18, RY0(RPrevCorner) + 15), CText3);
  D.FillBox(RectV2(RX0(RPrevCorner) + 8, RY0(RPrevCorner) + 9, RX0(RPrevCorner) + 9, RY0(RPrevCorner) + 19), CText3);
  D.FillBox(RectV2(RX0(RPrevCorner) + 13, RY0(RPrevCorner) + 9, RX0(RPrevCorner) + 14, RY0(RPrevCorner) + 19), CText3);
  if Mx then ;
end;

procedure TImLangStudioView.PaintPreviewCanvas(D: TDrawEngine);
var
  DX, DY, DW, DH, VX0, VY0, VX1, VY1: TDEFloat;
  I0, I1, J0, J1, I, J: Integer;
  Cell, Steps: TDEFloat;
  Major, Minor: Double;
  K, K0, K1: Integer;
  XX, YY: TDEFloat;
  BgX, BgY, BgW, BgH, BgTextW: TDEFloat;
  S: string;
begin
  D.PushClip(RCanvas);
  D.FillBox(RCanvas, CBg);

  if (FPreviewRaster = nil) or (FPreviewW <= 0) or (FPreviewH <= 0) then
  begin
    { empty state }
    XX := RX0(RCanvas) + RWid(RCanvas) / 2;
    YY := RY0(RCanvas) + RHei(RCanvas) / 2 - 30;
    DrawRoundRect(D, XX - 38, YY - 42, 76, 58, 12, CPanel2, CBorder2, 1.2);
    DBox(D, XX - 24, YY - 24, 48, 3, CText3);
    DBox(D, XX - 24, YY - 14, 34, 3, CText3);
    DBox(D, XX - 24, YY - 4, 40, 3, CText3);
    if FRenderFailed then
        TxtCenter(D, XX - 220, YY + 28, 440, 24, '渲染失败：没有生成图片', 14.5, CDanger)
    else
        TxtCenter(D, XX - 220, YY + 28, 440, 24, '等待渲染', 14.5, CText1);
    if FRenderFailed and (FDiagLines.Count > 0) then
        TxtCenter(D, XX - 260, YY + 54, 520, 44,
          ClipText(D, FDiagLines[0], 11, 500), 11, CText2)
    else
        TxtCenter(D, XX - 260, YY + 54, 520, 22,
          '在左侧编辑脚本，或从案例库载入模板 · Ctrl+Enter 立即渲染', 11, CText3);
    D.PopClip;
    Exit;
  end;

  DW := FPreviewW * FZoom;
  DH := FPreviewH * FZoom;
  DX := FOriginX;
  DY := FOriginY;

  { clipped document bounds }
  VX0 := Max(RX0(RCanvas), DX);
  VY0 := Max(RY0(RCanvas), DY);
  VX1 := Min(RX1(RCanvas), DX + DW);
  VY1 := Min(RY1(RCanvas), DY + DH);

  { soft drop shadow just outside the artboard }
  DBox(D, DX + 4, DY + 5, DW, DH, DEColor(0, 0, 0, 0.30));

  { checkerboard behind transparent pixels }
  if FShowChecker then
  begin
    Cell := 12;
    I0 := Max(0, Floor((RX0(RCanvas) - DX) / Cell));
    I1 := Min(Ceil(DW / Cell), Ceil((RX1(RCanvas) - DX) / Cell));
    J0 := Max(0, Floor((RY0(RCanvas) - DY) / Cell));
    J1 := Min(Ceil(DH / Cell), Ceil((RY1(RCanvas) - DY) / Cell));
    if (I1 - I0) > 180 then I1 := I0 + 180;
    if (J1 - J0) > 180 then J1 := J0 + 180;
    for J := J0 to J1 - 1 do
      for I := I0 to I1 - 1 do
        begin
          XX := DX + I * Cell;
          YY := DY + J * Cell;
          if ((I + J) and 1) = 0 then
              D.FillBox(RectV2(XX, YY, Min(XX + Cell, DX + DW), Min(YY + Cell, DY + DH)), CCheckA)
          else
              D.FillBox(RectV2(XX, YY, Min(XX + Cell, DX + DW), Min(YY + Cell, DY + DH)), CCheckB);
        end;
  end
  else
      DBox(D, DX, DY, DW, DH, CPanel3);

  { picture }
  D.DrawPicture(FPreviewRaster, RectV2(0, 0, FPreviewW, FPreviewH),
    RectV2(DX, DY, DX + DW, DY + DH), 1.0);

  { adaptive grid over the document }
  if FShowGrid then
  begin
    Steps := 100;
    Major := 1000;
    K := 0;
    while K <= 7 do
      begin
        case K of
          0: Steps := 10;
          1: Steps := 20;
          2: Steps := 50;
          3: Steps := 100;
          4: Steps := 200;
          5: Steps := 500;
          6: Steps := 1000;
          7: Steps := 2000;
        end;
        if Steps * FZoom >= 78 then
        begin
          Major := Steps;
          Break;
        end;
        Inc(K);
      end;
    Minor := Major / 5.0;
    if Minor * FZoom < 11 then
        Minor := Major;
    { vertical }
    K0 := 0;
    K1 := Floor(FPreviewW / Minor);
    if K1 > 260 then K1 := 260;
    for K := K0 to K1 do
      begin
        XX := DX + K * Minor * FZoom;
        if (XX < RX0(RCanvas)) or (XX > RX1(RCanvas)) then Continue;
        if (K mod 5) = 0 then
            DBox(D, XX, VY0, 1, Max(0, VY1 - VY0), CGridMajor)
        else
            DBox(D, XX, VY0, 1, Max(0, VY1 - VY0), CGridMinor);
      end;
    { horizontal }
    K0 := 0;
    K1 := Floor(FPreviewH / Minor);
    if K1 > 260 then K1 := 260;
    for K := K0 to K1 do
      begin
        YY := DY + K * Minor * FZoom;
        if (YY < RY0(RCanvas)) or (YY > RY1(RCanvas)) then Continue;
        if (K mod 5) = 0 then
            DBox(D, VX0, YY, Max(0, VX1 - VX0), 1, CGridMajor)
        else
            DBox(D, VX0, YY, Max(0, VX1 - VX0), 1, CGridMinor);
      end;
  end;

  { artboard border }
  if (VX1 > VX0) and (VY1 > VY0) then
  begin
    DBox(D, DX, DY, DW, 1, CBorder2);
    DBox(D, DX, DY + DH - 1, DW, 1, CBorder2);
    DBox(D, DX, DY, 1, DH, CBorder2);
    DBox(D, DX + DW - 1, DY, 1, DH, CBorder2);
  end;

  { info pill top-left }
  S := Format('%d × %d', [FPreviewW, FPreviewH]);
  BgTextW := TextW(D, S, 10.5);
  if FPreviewHasAlpha then
      BgTextW := BgTextW + 62;
  BgX := RX0(RCanvas) + 12;
  BgY := RY0(RCanvas) + 10;
  BgW := BgTextW + 22;
  BgH := 24;
  FillRoundRect(D, BgX, BgY, BgW, BgH, 12, DEColor(0.02, 0.03, 0.05, 0.80));
  DBox(D, BgX + 8, BgY + 11, 3, 3, CGood);
  TxtLeft(D, BgX + 17, BgY, BgW - 22, BgH, S, 10.5, CText2);
  if FPreviewHasAlpha then
  begin
    D.FillEllipse(RectV2(BgX + BgTextW + 10, BgY + 9, BgX + BgTextW + 16, BgY + 15), CTeal);
    TxtLeft(D, BgX + BgTextW + 20, BgY, 42, BgH, 'ALPHA', 9, CTeal);
  end;

  { hint pill bottom-left }
  S := '拖动平移 · 滚轮缩放';
  BgW := TextW(D, S, 9.5) + 20;
  BgX := RX0(RCanvas) + 12;
  BgY := RY1(RCanvas) - 30;
  FillRoundRect(D, BgX, BgY, BgW, 22, 11, DEColor(0.02, 0.03, 0.05, 0.72));
  TxtLeft(D, BgX + 10, BgY, BgW - 16, 22, S, 9.5, CText3);

  D.PopClip;
end;

procedure TImLangStudioView.PaintPreview(D: TDrawEngine);
var
  Hov: Boolean;
  Pct: string;
begin
  D.FillBox(RPreview, CPanel);
  DBox(D, RX0(RPreview), RY0(RPreview), 1, RHei(RPreview), CBorder);
  D.FillBox(RPrevToolbar, CPanel);
  DBox(D, RX0(RPrevToolbar), RY1(RPrevToolbar) - 1, RWid(RPrevToolbar), 1, CBorder);
  D.FillEllipse(RectV2(RX0(RPrevToolbar) + 14, RY0(RPrevToolbar) + 17,
    RX0(RPrevToolbar) + 22, RY0(RPrevToolbar) + 25), IfCol(FLive, CGood, CText3));
  TxtLeft(D, RX0(RPrevToolbar) + 29, RY0(RPrevToolbar), 74, 42, '实时预览', 13, CText1);
  if FLastOutName <> '' then
      TxtLeft(D, RX0(RPrevToolbar) + 96, RY0(RPrevToolbar), 140, 42,
        ClipText(D, FLastOutName, 9.5, 140), 9.5, CText3);

  { toggles }
  Hov := UIContains(RPrevBtnRulers, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RPrevBtnRulers), RY0(RPrevBtnRulers), RWid(RPrevBtnRulers),
    RHei(RPrevBtnRulers), 6, IfCol(FShowRulers, CAccentTint, IfCol(Hov, CPanel3, CPanel2)),
    IfCol(FShowRulers, CAccentLine, CBorder), 1);
  TxtCenter(D, RX0(RPrevBtnRulers), RY0(RPrevBtnRulers), RWid(RPrevBtnRulers),
    RHei(RPrevBtnRulers), '标尺', 10, IfCol(FShowRulers, CAccent, CText2));

  Hov := UIContains(RPrevBtnGrid, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RPrevBtnGrid), RY0(RPrevBtnGrid), RWid(RPrevBtnGrid),
    RHei(RPrevBtnGrid), 6, IfCol(FShowGrid, CAccentTint, IfCol(Hov, CPanel3, CPanel2)),
    IfCol(FShowGrid, CAccentLine, CBorder), 1);
  TxtCenter(D, RX0(RPrevBtnGrid), RY0(RPrevBtnGrid), RWid(RPrevBtnGrid),
    RHei(RPrevBtnGrid), '网格', 10, IfCol(FShowGrid, CAccent, CText2));

  Hov := UIContains(RPrevBtnChecker, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RPrevBtnChecker), RY0(RPrevBtnChecker), RWid(RPrevBtnChecker),
    RHei(RPrevBtnChecker), 6, IfCol(FShowChecker, CAccentTint, IfCol(Hov, CPanel3, CPanel2)),
    IfCol(FShowChecker, CAccentLine, CBorder), 1);
  TxtCenter(D, RX0(RPrevBtnChecker), RY0(RPrevBtnChecker), RWid(RPrevBtnChecker),
    RHei(RPrevBtnChecker), '棋盘', 10, IfCol(FShowChecker, CAccent, CText2));

  { zoom controls }
  Hov := UIContains(RPrevBtnMinus, FMouseX, FMouseY) and (not ActiveModal);
  if Hov then FillRoundRect(D, RX0(RPrevBtnMinus), RY0(RPrevBtnMinus), RWid(RPrevBtnMinus),
    RHei(RPrevBtnMinus), 6, CHover);
  TxtCenter(D, RX0(RPrevBtnMinus), RY0(RPrevBtnMinus), RWid(RPrevBtnMinus),
    RHei(RPrevBtnMinus), '−', 15, CText2);
  Hov := UIContains(RPrevBtnPlus, FMouseX, FMouseY) and (not ActiveModal);
  if Hov then FillRoundRect(D, RX0(RPrevBtnPlus), RY0(RPrevBtnPlus), RWid(RPrevBtnPlus),
    RHei(RPrevBtnPlus), 6, CHover);
  TxtCenter(D, RX0(RPrevBtnPlus), RY0(RPrevBtnPlus), RWid(RPrevBtnPlus),
    RHei(RPrevBtnPlus), '+', 14, CText2);
  Pct := IntToStr(Round(FZoom * 100)) + '%';
  Hov := UIContains(RPrevBtn100, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RPrevBtn100), RY0(RPrevBtn100), RWid(RPrevBtn100), RHei(RPrevBtn100),
    6, IfCol(Hov, CPanel3, CPanel2), CBorder, 1);
  TxtCenter(D, RX0(RPrevBtn100), RY0(RPrevBtn100), RWid(RPrevBtn100), RHei(RPrevBtn100),
    Pct, 10.5, CText1);
  Hov := UIContains(RPrevBtnFit, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RPrevBtnFit), RY0(RPrevBtnFit), RWid(RPrevBtnFit), RHei(RPrevBtnFit),
    6, IfCol(FFitMode, CAccentTint, IfCol(Hov, CPanel3, CPanel2)),
    IfCol(FFitMode, CAccentLine, CBorder), 1);
  TxtCenter(D, RX0(RPrevBtnFit), RY0(RPrevBtnFit), RWid(RPrevBtnFit), RHei(RPrevBtnFit),
    '适应', 10, IfCol(FFitMode, CAccent, CText2));

  PaintPreviewCanvas(D);
  PaintRulers(D);
end;

procedure TImLangStudioView.PaintInspector(D: TDrawEngine);
const
  QuickHex: array[0..8] of string =
    ('#FFFFFF', '#000000', '#0F172A', '#38BDF8', '#4F8CFF', '#7C5CFF', '#10B981', '#F59E0B', '#F43F5E');
  ToggleCaps: array[0..3] of string = ('标尺  Ctrl+R', '网格  Ctrl+G', '透明棋盘格', '适应窗口');
  ZoomCaps: array[0..3] of string = ('50%', '100%', '200%', '适应');
  InfoLabels: array[0..3] of string = ('画布尺寸', '当前格式', '输出文件', '渲染引擎');
var
  IX, IW, IY, Y, X, TW: TDEFloat;
  I, Row, Col: Integer;
  R: TUIRect;
  Hov, On_: Boolean;
  Txt, Val: string;
  Col_: TDEColor;
begin
  D.FillBox(RInspector, CPanel);
  DBox(D, RX0(RInspector), RY0(RInspector), 1, RHei(RInspector), CBorder);
  IX := RX0(RInspector) + 16;
  IW := RWid(RInspector) - 32;
  IY := RY0(RInspector) + 16 - FInspScroll;

  D.PushClip(RInspector);

  { section 1: export }
  TxtLeft(D, IX, IY, IW - 110, 20, '导出', 14, CText1);
  TxtRight(D, IX + IW - 110, IY + 2, 110, 18, '9 FORMATS', 9, CText3);

  for I := 0 to 8 do
    begin
      R := RInspFmt[I];
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      if I = FFormatIndex then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 9, CAccentTint, CAccent, 1.2)
      else
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 9,
            IfCol(Hov, CPanel3, CCard), IfCol(Hov, CBorder2, CBorder), 1);
      TxtLeft(D, RX0(R) + 10, RY0(R) + 7, RWid(R) - 16, 18, FmtLabels[I], 11.5,
        IfCol(I = FFormatIndex, CAccent, CText1));
      TxtLeft(D, RX0(R) + 10, RY0(R) + 27, RWid(R) - 16, 15, FmtSubs[I], 9, CText3);
      if FmtKeepsAlpha[I] then
          D.FillEllipse(RectV2(RX1(R) - 14, RY0(R) + 9, RX1(R) - 8, RY0(R) + 15), CTeal);
    end;

  { quality }
  Y := RY0(RInspQualityTrack) - 22;
  TxtLeft(D, IX, Y, 80, 18, '质量', 11.5, CText2);
  TxtRight(D, IX + IW - 40, Y, 40, 18, IntToStr(FQuality), 11.5,
    IfCol(QualityEnabled, CText1, CText3));
  FillRoundRect(D, RX0(RInspQualityTrack), RY0(RInspQualityTrack), RWid(RInspQualityTrack),
    RHei(RInspQualityTrack), 3, CCard);
  if QualityEnabled then
  begin
    TW := RWid(RInspQualityTrack) * (FQuality - 1) / 99.0;
    if TW > 0 then
        FillRoundRect(D, RX0(RInspQualityTrack), RY0(RInspQualityTrack), TW,
          RHei(RInspQualityTrack), 3, CAccent);
    X := RX0(RInspQualityTrack) + TW;
    D.FillEllipse(RectV2(X - 7, RY0(RInspQualityTrack) - 4, X + 7, RY0(RInspQualityTrack) + 10), CText1);
  end;

  { matte }
  Y := RY0(RInspSwatch) - 21;
  TxtLeft(D, IX, Y, 130, 18, '底色 · Matte', 11.5, CText2);
  TxtRight(D, IX + IW - 150, Y, 150, 18, '无透明格式的合成底色', 9, CText3);
  R := RInspSwatch;
  Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CPanel2,
    IfCol(Hov, CAccent, CBorder2), 1.2);
  DrawChecker(D, RX0(R) + 4, RY0(R) + 4, RWid(R) - 8, RHei(R) - 8, 5, CCheckA, CCheckB);
  DrawRoundRect(D, RX0(R) + 4, RY0(R) + 4, RWid(R) - 8, RHei(R) - 8, 5,
    RgbaToCol(FMatte), ColA(CBorder, 0.0), 0);
  if FMatte.A < 255 then
  begin
    D.PushClip(RectV2(RX0(R) + 4, RY0(R) + 4, RX0(R) + 4 + (RWid(R) - 8) * FMatte.A / 255,
      RY0(R) + RHei(R) - 4));
    DrawRoundRect(D, RX0(R) + 4, RY0(R) + 4, RWid(R) - 8, RHei(R) - 8, 5,
      RgbaToCol(FMatte), ColA(CBorder, 0.0), 0);
    D.PopClip;
  end;
  TxtLeft(D, RX0(RInspMatteText), RY0(RInspMatteText) + 1, RWid(RInspMatteText), 20,
    FormatHex(FMatte, False), 12.5, CText1);
  TxtLeft(D, RX0(RInspMatteText), RY0(RInspMatteText) + 21, RWid(RInspMatteText), 16,
    '点击色块或「选择」打开取色器', 9, CText3);
  PaintTopButton(D, RInspPick, '选择…', 1);

  { quick swatches }
  for I := 0 to 8 do
    begin
      R := RInspQuick[I];
      Col_ := HexCol(QuickHex[I]);
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      D.FillEllipse(RectV2(RX0(R) + 1, RY0(R) + 1, RX1(R) - 1, RY1(R) - 1), Col_);
      D.DrawEllipse(RectV2(RX0(R), RY0(R), RX1(R), RY1(R)),
        IfCol(RgbaRGBEq(FMatte, ImRGBA(Byte(Round(Col_[0] * 255)), Byte(Round(Col_[1] * 255)), Byte(Round(Col_[2] * 255)), 255)), CAccent, IfCol(Hov, CText2, CBorder2)));
    end;

  { alpha hint }
  R := RInspAlphaHint;
  DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CInset, CBorder, 1);
  if FmtKeepsAlpha[FFormatIndex] then
  begin
    D.FillEllipse(RectV2(RX0(R) + 11, RY0(R) + 13, RX0(R) + 17, RY0(R) + 19), CTeal);
    TxtLeft(D, RX0(R) + 23, RY0(R) + 6, RWid(R) - 34, 18,
      'Alpha 透明：' + FmtLabels[FFormatIndex] + ' 保留透明通道', 10.5, CText1);
    TxtLeft(D, RX0(R) + 23, RY0(R) + 24, RWid(R) - 34, 16,
      '适合游戏 UI、贴纸与网页叠加素材', 9.5, CText3);
  end
  else
  begin
    D.FillEllipse(RectV2(RX0(R) + 11, RY0(R) + 13, RX0(R) + 17, RY0(R) + 19), CWarn);
    TxtLeft(D, RX0(R) + 23, RY0(R) + 6, RWid(R) - 34, 18,
      'Alpha 透明：' + FmtLabels[FFormatIndex] + ' 不支持透明', 10.5, CText1);
    TxtLeft(D, RX0(R) + 23, RY0(R) + 24, RWid(R) - 34, 16,
      '透明区域会合成到底色 ' + FormatHex(FMatte, False), 9.5, CText3);
  end;

  PaintTopButton(D, RInspExport, '导出 ' + FmtLabels[FFormatIndex] + ' 图片', 2);
  PaintTopButton(D, RInspExportAll, '导出全部 9 种格式', 1);

  { section 2: view & canvas }
  Y := RY0(RInspToggles[0]) - 28;
  TxtLeft(D, IX, Y, IW - 80, 20, '视图与画布', 14, CText1);
  TxtRight(D, IX + IW - 80, Y + 2, 80, 18, 'VIEW', 9, CText3);
  for I := 0 to 3 do
    begin
      R := RInspToggles[I];
      case I of
        0: On_ := FShowRulers;
        1: On_ := FShowGrid;
        2: On_ := FShowChecker;
      else
        On_ := False;
      end;
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      if On_ then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CAccentTint, CAccentLine, 1)
      else
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8,
            IfCol(Hov, CPanel3, CCard), IfCol(Hov, CBorder2, CBorder), 1);
      if I < 3 then
          DrawCheckBoxMini(D, RX0(R) + 10, RY0(R) + 9, 15, On_, CAccent, CBorder2)
      else
      begin
        DrawRoundBorder(D, RX0(R) + 10, RY0(R) + 10, 14, 13, 3, CText2, 1.4);
        DBox(D, RX0(R) + 12, RY0(R) + 14, 10, 1.4, CText2);
        DrawChevronDown(D, RX0(R) + 30, RY0(R) + 16, CText2);
      end;
      TxtLeft(D, RX0(R) + 32, RY0(R), RWid(R) - 36, RHei(R), ToggleCaps[I], 10,
        IfCol(On_, CText1, CText2));
    end;
  for I := 0 to 3 do
    begin
      R := RInspZoom[I];
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      On_ := False;
      if I = 0 then On_ := (Abs(FZoom - 0.5) < 0.015) and (not FFitMode);
      if I = 1 then On_ := (Abs(FZoom - 1.0) < 0.015) and (not FFitMode);
      if I = 2 then On_ := (Abs(FZoom - 2.0) < 0.015) and (not FFitMode);
      if I = 3 then On_ := FFitMode;
      if On_ then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7, CAccentTint, CAccentLine, 1)
      else
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7,
            IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
      TxtCenter(D, RX0(R), RY0(R), RWid(R), RHei(R), ZoomCaps[I], 10,
        IfCol(On_, CAccent, CText2));
    end;

  { section 3: doc info }
  Y := RY0(RInspDoc) - 24;
  TxtLeft(D, IX, Y, IW - 60, 18, '文档信息', 14, CText1);
  TxtRight(D, IX + IW - 60, Y + 2, 60, 16, 'INFO', 9, CText3);
  for I := 0 to 3 do
    begin
      case I of
        0: if (FPreviewW > 0) and (FPreviewH > 0) then Val := Format('%d × %d px', [FPreviewW, FPreviewH]) else Val := '—';
        1: Val := FmtLabels[FFormatIndex] + ' · ' + FmtSubs[FFormatIndex];
        2: if FLastOutName <> '' then Val := FLastOutName else Val := '—';
      else
        Val := 'Z.ImLang v' + ZImLangVersion + ' · Z.DrawEngine';
      end;
      Y := RY0(RInspDoc) + I * 21;
      TxtLeft(D, IX, Y, 70, 18, InfoLabels[I], 10, CText3);
      TxtLeft(D, IX + 66, Y, IW - 66, 18, ClipText(D, Val, 10.5, IW - 70), 10.5, CText1);
      if I = 2 then
          FLastOutName := FLastOutName;
    end;
  D.PopClip;

  { inspector scrollbar }
  if FInspScroll > 0 then
  begin
    TW := 830.0 - (RH - ST_TOP_H - ST_STATUS_H);
    if TW > 1 then
    begin
      FillRoundRect(D, RX1(RInspector) - 6, RY0(RInspector) + 6, 3, RHei(RInspector) - 12, 1.5, ColA(CBorder, 0.6));
      X := (RHei(RInspector) - 12) * (RH - ST_TOP_H - ST_STATUS_H) / 830.0;
      Y := RY0(RInspector) + 6 + (RHei(RInspector) - 12 - X) * (FInspScroll / TW);
      FillRoundRect(D, RX1(RInspector) - 6, Y, 3, X, 1.5, CBorder2);
    end;
  end;
end;

procedure TImLangStudioView.PaintStatus(D: TDrawEngine);
var
  R: TUIRect;
  DotC: TDEColor;
  S, Coord, Mid, RightTxt: string;
  MX, MY: Integer;
begin
  D.FillBox(RStatus, CPanel2);
  DBox(D, 0, RY0(RStatus), RW, 1, CBorder);
  if FRenderPending then
      DotC := CWarn
  else if FRenderFailed or FDiagHasError then
      DotC := CDanger
  else if FLastOK then
      DotC := CGood
  else
      DotC := CWarn;
  D.FillEllipse(RectV2(15, RY0(RStatus) + 10, 23, RY0(RStatus) + 18), DotC);
  if FRenderPending then
      S := '代码已修改 · 等待实时预览…'
  else
      S := FLastMsg;
  TxtLeft(D, 30, RY0(RStatus), 258, ST_STATUS_H, ClipText(D, S, 10.5, 258), 10.5, CText2);

  { Built-in MCP server pill: click to start/stop; hover highlights. }
  if FMcpActive then
  begin
    FillRoundRect(D, RX0(RStatusMcp), RY0(RStatusMcp), RWid(RStatusMcp), RHei(RStatusMcp),
      11, DEColor(0.09, 0.36, 0.20, 0.72));
    DrawRoundBorder(D, RX0(RStatusMcp) + 0.5, RY0(RStatusMcp) + 0.5,
      RWid(RStatusMcp) - 1, RHei(RStatusMcp) - 1, 11, DEColor(0.24, 0.80, 0.50, 0.55), 1.0);
    D.FillEllipse(RectV2(RX0(RStatusMcp) + 10, RY0(RStatusMcp) + 7,
      RX0(RStatusMcp) + 18, RY0(RStatusMcp) + 15), CGood);
    TxtLeft(D, RX0(RStatusMcp) + 24, RY0(RStatusMcp), RWid(RStatusMcp) - 30,
      RHei(RStatusMcp), 'MCP · 已开启', 10, DEColor(0.72, 0.97, 0.83, 1.0));
  end
  else
  begin
    if UIContains(RStatusMcp, FMouseX, FMouseY) and (not ActiveModal) then
        FillRoundRect(D, RX0(RStatusMcp), RY0(RStatusMcp), RWid(RStatusMcp), RHei(RStatusMcp),
          11, CHover)
    else
        FillRoundRect(D, RX0(RStatusMcp), RY0(RStatusMcp), RWid(RStatusMcp), RHei(RStatusMcp),
          11, CPanel3);
    D.FillEllipse(RectV2(RX0(RStatusMcp) + 10, RY0(RStatusMcp) + 7,
      RX0(RStatusMcp) + 18, RY0(RStatusMcp) + 15),
      DEColor(0.55, 0.60, 0.68, 0.9));
    if FMcpError <> '' then
        TxtLeft(D, RX0(RStatusMcp) + 24, RY0(RStatusMcp), RWid(RStatusMcp) - 30,
          RHei(RStatusMcp), ClipText(D, 'MCP · 离线', 10, RWid(RStatusMcp) - 30), 10, CText2)
    else
        TxtLeft(D, RX0(RStatusMcp) + 24, RY0(RStatusMcp), RWid(RStatusMcp) - 30,
          RHei(RStatusMcp), 'MCP · 已关闭', 10, CText2);
  end;

  if (FPreviewRaster <> nil) and (not ActiveModal) and UIContains(RCanvas, FMouseX, FMouseY) then
  begin
    MX := Round((FMouseX - FOriginX) / FZoom);
    MY := Round((FMouseY - FOriginY) / FZoom);
    Coord := Format('X %d  Y %d px', [MX, MY]);
  end
  else
      Coord := 'X —  Y —';
  TxtCenter(D, RW / 2 - 150, RY0(RStatus), 300, ST_STATUS_H, Coord, 10, CText3);

  Mid := 'F1 指南 · Ctrl+Enter 渲染';
  RightTxt := Format('%d%%  ·  Z.ImLang v%s', [Round(FZoom * 100), ZImLangVersion]);
  TxtRight(D, RW - 260, RY0(RStatus), 244, ST_STATUS_H, RightTxt, 10, CText3);
  TxtRight(D, RW - 460, RY0(RStatus), 190, ST_STATUS_H, Mid, 10, CText3);
  R := RStatus;
  if (R[1, 0] > 0) and (S = '') then ;
end;

procedure TImLangStudioView.PaintToasts(D: TDrawEngine);
var
  Now_: QWord;
  TW, MW, W, H, X, Y: TDEFloat;
  Dot: TDEColor;
begin
  Now_ := GetTickCount64;
  if (FToastUntil = 0) or (Now_ > FToastUntil) or (FToastTitle = '') then
      Exit;
  TW := TextW(D, FToastTitle, 12.5);
  MW := TextW(D, FToastMsg, 10.5);
  W := Max(300, Max(TW, MW) + 64);
  if W > RW - 80 then
      W := RW - 80;
  H := 52;
  X := (RW - W) / 2;
  Y := ST_TOP_H + 12;
  if FModal <> smNone then
      Y := ST_TOP_H + 60;
  case FToastKind of
    1: Dot := CGood;
    2: Dot := CDanger;
  else
    Dot := CAccent;
  end;
  FillRoundRect(D, X, Y, W, H, 12, CPanel3);
  DrawRoundBorder(D, X, Y, W, H, 12, IfCol(FToastKind = 2, CDanger, IfCol(FToastKind = 1, CGood, CAccentLine)), 1);
  D.FillEllipse(RectV2(X + 16, Y + 21, X + 26, Y + 31), Dot);
  TxtLeft(D, X + 36, Y + 8, W - 50, 20, ClipText(D, FToastTitle, 12.5, W - 50), 12.5, CText1);
  TxtLeft(D, X + 36, Y + 27, W - 50, 17, ClipText(D, FToastMsg, 10.5, W - 50), 10.5, CText2);
end;

procedure TImLangStudioView.PaintColorModal(D: TDrawEngine);
var
  I, J, ColN, RowN: Integer;
  X, Y, W, H, SW, SH: TDEFloat;
  R, G, B: Double;
  C, C2: TDEColor;
  Cx, Cy, Hx, Ax: TDEFloat;
  S: string;
  Hov: Boolean;
  Cr, Cg, Cb, Ca: Byte;
begin
  X := RX0(RModal); Y := RY0(RModal); W := ST_MODAL_COLOR_W; H := ST_MODAL_COLOR_H;
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  TxtLeft(D, X + 26, Y + 14, 360, 26, '底色选择器', 17, CText1);
  TxtLeft(D, X + 26, Y + 38, 420, 16, '无透明格式（JPG / PNG24 / BMP24）的合成底色', 10.5, CText3);
  DrawCross(D, RX0(RColorClose) + 15, RY0(RColorClose) + 15, 5, CText2, 1.7);
  DBox(D, X + 24, Y + 56, W - 48, 1, CBorder);

  { saturation / value square }
  SW := RWid(RColorSV); SH := RHei(RColorSV);
  ColN := 70; RowN := 45;
  for J := 0 to RowN - 1 do
    for I := 0 to ColN - 1 do
    begin
      HSVToRGB(FPickH, I / (ColN - 1), 1.0 - J / (RowN - 1), R, G, B);
      D.FillBox(RectV2(RX0(RColorSV) + SW * I / ColN, RY0(RColorSV) + SH * J / RowN,
        RX0(RColorSV) + SW * (I + 1) / ColN + 0.6, RY0(RColorSV) + SH * (J + 1) / RowN + 0.6),
        DEColor(R, G, B, 1));
    end;
  DBox(D, RX0(RColorSV), RY0(RColorSV), SW, 1, CBorder2);
  DBox(D, RX0(RColorSV), RY0(RColorSV) + SH - 1, SW, 1, CBorder2);
  DBox(D, RX0(RColorSV), RY0(RColorSV), 1, SH, CBorder2);
  DBox(D, RX0(RColorSV) + SW - 1, RY0(RColorSV), 1, SH, CBorder2);
  Cx := RX0(RColorSV) + FPickS * SW;
  Cy := RY0(RColorSV) + (1 - FPickV) * SH;
  D.FillEllipse(RectV2(Cx - 7, Cy - 7, Cx + 7, Cy + 7), ColA(CBg, 0.8));
  D.FillEllipse(RectV2(Cx - 5, Cy - 5, Cx + 5, Cy + 5), CWhite);

  { hue caption + bar }
  TxtLeft(D, RX0(RColorHue), RY0(RColorHue) - 15, 100, 14,
    Format('色相  %d°', [Round(FPickH * 360)]), 9.5, CText3);
  TxtRight(D, RX0(RColorHue) + SW - 80, RY0(RColorHue) - 15, 80, 14, '0° — 360°', 9, CText3);
  for I := 0 to 55 do
  begin
    HSVToRGB(I / 56.0, 1.0, 1.0, R, G, B);
    D.FillBox(RectV2(RX0(RColorHue) + SW * I / 56, RY0(RColorHue),
      RX0(RColorHue) + SW * (I + 1) / 56 + 0.6, RY0(RColorHue) + 14),
      DEColor(R, G, B, 1));
  end;
  DBox(D, RX0(RColorHue), RY0(RColorHue), SW, 1, CBorder2);
  DBox(D, RX0(RColorHue), RY0(RColorHue) + 13, SW, 1, CBorder2);
  Hx := RX0(RColorHue) + FPickH * SW;
  D.FillBox(RectV2(Hx - 2.5, RY0(RColorHue) - 3, Hx + 2.5, RY0(RColorHue) + 17), CBg);
  D.FillBox(RectV2(Hx - 1, RY0(RColorHue) - 1, Hx + 1, RY0(RColorHue) + 15), CWhite);

  { alpha caption + bar }
  TxtLeft(D, RX0(RColorAlpha), RY0(RColorAlpha) - 15, 100, 14,
    Format('不透明度  %d%%', [Round(FPickA / 255.0 * 100)]), 9.5, CText3);
  TxtRight(D, RX0(RColorAlpha) + SW - 70, RY0(RColorAlpha) - 15, 70, 14, '0 — 255', 9, CText3);
  DrawChecker(D, RX0(RColorAlpha), RY0(RColorAlpha), SW, 14, 5, CCheckA, CCheckB);
  HSVToRGB(FPickH, FPickS, FPickV, R, G, B);
  for I := 0 to 47 do
  begin
    D.FillBox(RectV2(RX0(RColorAlpha) + SW * I / 48, RY0(RColorAlpha),
      RX0(RColorAlpha) + SW * (I + 1) / 48 + 0.6, RY0(RColorAlpha) + 14),
      DEColor(R, G, B, (I + 0.5) / 48));
  end;
  DBox(D, RX0(RColorAlpha), RY0(RColorAlpha), SW, 1, CBorder2);
  DBox(D, RX0(RColorAlpha), RY0(RColorAlpha) + 13, SW, 1, CBorder2);
  Ax := RX0(RColorAlpha) + (FPickA / 255.0) * SW;
  D.FillBox(RectV2(Ax - 2.5, RY0(RColorAlpha) - 3, Ax + 2.5, RY0(RColorAlpha) + 17), CBg);
  D.FillBox(RectV2(Ax - 1, RY0(RColorAlpha) - 1, Ax + 1, RY0(RColorAlpha) + 15), CWhite);

  { old / new swatches }
  TxtLeft(D, RX0(RColorOld), RY0(RColorOld) - 17, 92, 14, '原底色', 9.5, CText3);
  TxtLeft(D, RX0(RColorNew), RY0(RColorNew) - 17, 92, 14, '新底色', 9.5, CText3);
  DrawChecker(D, RX0(RColorOld), RY0(RColorOld), 92, 44, 6, CCheckA, CCheckB);
  DrawRoundRect(D, RX0(RColorOld), RY0(RColorOld), 92, 44, 7, RgbaToCol(FPickOld), CBorder2, 1);
  DrawChecker(D, RX0(RColorNew), RY0(RColorNew), 92, 44, 6, CCheckA, CCheckB);
  C2 := RgbaToCol(PickRgba);
  D.PushClip(RColorNew);
  DrawRoundRect(D, RX0(RColorNew), RY0(RColorNew), 92, 44, 7,
    DEColor(C2[0], C2[1], C2[2], 1), ColA(CBorder2, 0.0), 0);
  D.PopClip;
  if FPickA < 255 then
  begin
    D.PushClip(RectV2(RX0(RColorNew), RY0(RColorNew),
      RX0(RColorNew) + 92 * (FPickA / 255.0), RY0(RColorNew) + 44));
    FillRoundRect(D, RX0(RColorNew), RY0(RColorNew), 92, 44, 7,
      DEColor(C2[0], C2[1], C2[2], 1));
    D.PopClip;
  end;
  DrawRoundBorder(D, RX0(RColorNew), RY0(RColorNew), 92, 44, 7, CBorder2, 1);

  { hex input + readout }
  TxtLeft(D, RX0(RColorHex), RY0(RColorHex) - 18, 100, 14, 'HEX 颜色值', 9.5, CText3);
  DrawRoundRect(D, RX0(RColorHex), RY0(RColorHex), RWid(RColorHex), 34, 7, CInset,
    IfCol(FColorHexFocus, CAccent, IfCol(FColorHexBad, CDanger, CBorder2)), 1.2);
  TxtLeft(D, RX0(RColorHex) + 11, RY0(RColorHex), RWid(RColorHex) - 20, 34,
    FColorHexEdit, 13.5, CText1);
  if FColorHexFocus and FBlinkOn then
  begin
    S := FColorHexEdit;
    X := RX0(RColorHex) + 11 + TextW(D, S, 13.5);
    DBox(D, X + 1, RY0(RColorHex) + 8, 1.5, 18, CAccent);
  end;
  if FColorHexBad then
      TxtLeft(D, RX0(RColorHex), RY0(RColorHex) + 38, 196, 14, '无效颜色 · 例 #0F172A 或 #0F172AFF', 9, CDanger)
  else
      TxtLeft(D, RX0(RColorHex), RY0(RColorHex) + 38, 196, 14, '输入后按 Enter 立即应用', 9, CText3);
  C2 := RgbaToCol(PickRgba);
  Cr := Round(PickRgba.R); Cg := Round(PickRgba.G);
  Cb := Round(PickRgba.B); Ca := FPickA;
  TxtLeft(D, RX0(RColorHex), RY0(RColorHex) + 58, 196, 16,
    Format('R %d   G %d   B %d   A %d', [Cr, Cg, Cb, Ca]), 10.5, CText2);

  { presets }
  TxtLeft(D, RX0(RColorPresets[0]), RY0(RColorPresets[0]) - 20, 200, 16, '预设色板', 10, CText3);
  for I := 0 to 19 do
  begin
    C := HexCol(FmtPresets[I]);
    Hov := UIContains(RColorPresets[I], FMouseX, FMouseY);
    FillRoundRect(D, RX0(RColorPresets[I]), RY0(RColorPresets[I]), 24, 24, 6, C);
    if RgbaRGBEq(PickRgba, ImRGBA(Byte(Round(C[0] * 255)), Byte(Round(C[1] * 255)),
      Byte(Round(C[2] * 255)), 255)) then
        DrawRoundBorder(D, RX0(RColorPresets[I]) - 2, RY0(RColorPresets[I]) - 2, 28, 28, 7, CWhite, 2)
    else if Hov then
        DrawRoundBorder(D, RX0(RColorPresets[I]), RY0(RColorPresets[I]), 24, 24, 6, CBorder2, 1)
    else
        DrawRoundBorder(D, RX0(RColorPresets[I]), RY0(RColorPresets[I]), 24, 24, 6, ColA(CWhite, 0.18), 1);
  end;

  { footer }
  TxtLeft(D, X + 26, Y + H - 46, 280, 26,
    ClipText(D, '拖动选色 · 点击预设 · 输入 HEX 后按 Enter', 9.5, 280), 9.5, CText3);
  PaintTopButton(D, RColorCancel, '取消', 1);
  PaintTopButton(D, RColorApply, '应用底色', 2);
end;

procedure TImLangStudioView.PaintLearnModal(D: TDrawEngine);
var
  X, Y, W, H, MX, MY, Ty, BotY, MaxScroll, LineY: TDEFloat;
  I, N: Integer;
  R: TUIRect;
  Hov, Sel: Boolean;
  S: string;
  LineH: TDEFloat;
begin
  X := RX0(RLearnModal); Y := RY0(RLearnModal);
  W := RWid(RLearnModal); H := RHei(RLearnModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  TxtLeft(D, X + 26, Y + 14, 360, 26, '学习中心', 17, CText1);
  TxtLeft(D, X + 26, Y + 38, 500, 16,
    '掌握 Z.ImLang · 11 篇入门教程 + 完整语言参考 · 右侧可滚动阅读', 10.5, CText3);
  PaintTopButton(D, RLearnUse, '载入示例试用', 1);
  DrawCross(D, RX0(RLearnClose) + 16, RY0(RLearnClose) + 16, 5, CText2, 1.7);
  DBox(D, X, Y + 58, W, 1, CBorder);

  { TOC }
  DBox(D, X + 224, Y + 58, 1, H - 58, CBorder);
  SetLength(FLearnTocLabels, Length(WbDocs) + 1);
  for I := 0 to High(WbDocs) do
      FLearnTocLabels[I] := WbDocs[I].Title;
  FLearnTocLabels[High(FLearnTocLabels)] := '完整语言参考';
  SetLength(FLearnTocRects, Length(FLearnTocLabels));
  for I := 0 to High(FLearnTocLabels) do
    begin
      R := UIRectWH(X + 12, Y + 76 + I * 40, 200, 34);
      FLearnTocRects[I] := R;
      Sel := I = FLearnIndex;
      Hov := UIContains(R, FMouseX, FMouseY);
      if Sel then
          FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CAccentTint)
      else if Hov then
          FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 8, CHover);
      if Sel then
          FillRoundRect(D, RX0(R), RY0(R) + 7, 3, 20, 1.5, CAccent);
      D.FillEllipse(RectV2(RX0(R) + 12, RY0(R) + 10, RX0(R) + 26, RY0(R) + 24),
        IfCol(Sel, CAccentTint, CPanel3));
      TxtCenter(D, RX0(R) + 12, RY0(R) + 10, 14, 14, IntToStr(I + 1), 8,
        IfCol(Sel, CAccent, CText3));
      TxtLeft(D, RX0(R) + 36, RY0(R), 156, RHei(R),
        ClipText(D, FLearnTocLabels[I], 11.5, 152), 11.5,
        IfCol(Sel, CText1, CText2));
    end;
  TxtLeft(D, X + 24, Y + H - 34, 190, 20, Format('第 %d / %d 篇', [FLearnIndex + 1, Length(FLearnTocLabels)]),
    9.5, CText3);

  { article }
  MX := RX0(RLearnBody);
  MY := RY0(RLearnBody);
  BotY := RY1(RLearnBody);
  UpdateLearnCache(D);
  MaxScroll := Round(Max(0.0, FLearnTotalH - RHei(RLearnBody) + 4));
  if FLearnScroll > MaxScroll then
      FLearnScroll := MaxScroll;
  if FLearnScroll < 0 then
      FLearnScroll := 0;
  D.PushClip(RLearnBody);
  LineY := MY - FLearnScroll;
  for I := 0 to High(FLearnLines) do
    begin
      LineH := FLearnLines[I].H;
      if LineY + LineH >= MY then
      begin
        if LineY > BotY + 2 then
            Break;
        case FLearnLines[I].Kind of
          1: TxtLeft(D, MX, LineY + 2, RWid(RLearnBody), 28, FLearnLines[I].Text, 19, CText1);
          2: begin
            DBox(D, MX, LineY + 6, 3, 15, CAccent);
            TxtLeft(D, MX + 10, LineY + 1, RWid(RLearnBody) - 10, 24, FLearnLines[I].Text, 14, CAccent);
          end;
          3: FCodeRenderer.Draw(D, FLearnLines[I].Text, 11.5, MX + 10, LineY - FCodeInkTop + 3, CCodeFg);
          4: ;
        else
          TxtLeft(D, MX, LineY, RWid(RLearnBody) - 8, 20, FLearnLines[I].Text, 13, CText2);
        end;
      end;
      LineY := LineY + LineH;
    end;
  D.PopClip;
  if MaxScroll > 0 then
  begin
    Ty := MY + (RHei(RLearnBody) - 28) * (FLearnScroll / MaxScroll);
    FillRoundRect(D, RX1(RLearnBody) - 3, MY, 3, RHei(RLearnBody), 1.5, ColA(CBorder, 0.6));
    FillRoundRect(D, RX1(RLearnBody) - 3, Ty, 3, 28, 1.5, CBorder2);
  end;
  TxtLeft(D, X + 224 + 28, Y + H - 30, W - 224 - 56, 18,
    '滚轮阅读 · Enter 应用于编辑器 · Esc 返回工作台', 9.5, CText3);
  S := '';
  if S <> '' then ;
end;

procedure TImLangStudioView.PaintHelpModal(D: TDrawEngine);
var
  X, Y, W, H, CX, CY: TDEFloat;
  procedure KeyRow(const Key, Desc: string);
  var
    KW: TDEFloat;
  begin
    KW := TextW(D, Key, 10.5) + 16;
    FillRoundRect(D, CX, CY, Max(30, KW), 22, 5, CPanel3);
    TxtCenter(D, CX, CY, Max(30, KW), 22, Key, 10, CText1);
    TxtLeft(D, CX + Max(30, KW) + 12, CY, W - 220, 22, Desc, 11, CText2);
    CY := CY + 29;
  end;
  procedure Head(const S: string);
  begin
    CY := CY + 8;
    TxtLeft(D, CX, CY, 400, 20, S, 11.5, CAccent);
    CY := CY + 26;
  end;
  procedure Step(N: Integer; const S: string);
  begin
    D.FillEllipse(RectV2(CX, CY + 3, CX + 18, CY + 21), CAccentTint);
    TxtCenter(D, CX, CY + 3, 18, 18, IntToStr(N), 9.5, CAccent);
    TxtLeft(D, CX + 28, CY, W - 360, 22, S, 11, CText2);
    CY := CY + 30;
  end;
begin
  X := RX0(RHelpModal); Y := RY0(RHelpModal);
  W := RWid(RHelpModal); H := RHei(RHelpModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  TxtLeft(D, X + 28, Y + 16, 420, 26, '操作指南与快捷键', 17, CText1);
  TxtLeft(D, X + 28, Y + 40, 560, 16, 'Z.ImLang Studio ' + ImLangVersion + ' · 全部功能都可以从键盘、鼠标与颜色选择器完成', 10.5, CText3);
  DrawCross(D, RX0(RHelpClose) + 15, RY0(RHelpClose) + 15, 5, CText2, 1.7);
  DBox(D, X, Y + 62, W, 1, CBorder);

  { left column }
  CX := X + 28;
  CY := Y + 78;
  Head('三步出图');
  Step(1, '在左侧「案例库」点击一个模板，脚本自动载入并渲染');
  Step(2, '在编辑器里修改文字、颜色或坐标，预览约 0.4 秒自动更新');
  Step(3, '在右侧选择格式、质量与底色，导出单文件或全部 9 种格式');
  Head('编辑代码');
  KeyRow('Tab', '插入 2 个空格缩进');
  KeyRow('Enter', '换行并保留当前缩进');
  KeyRow('Ctrl+Z / Ctrl+Y', '撤销 / 重做');
  KeyRow('Ctrl+A / C / V / X', '全选 / 复制 / 粘贴 / 剪切');
  KeyRow('滚轮', '滚动代码或案例列表');
  CY := CY + 8;
  TxtLeft(D, CX, CY, 340, 20, '实时预览', 11.5, CAccent);
  CY := CY + 26;
  TxtLeft(D, CX, CY, 350, 20, '开启时，修改脚本后约 0.4 秒自动重新渲染；', 10.5, CText3);
  TxtLeft(D, CX, CY + 19, 350, 20, '关闭后只在 Ctrl+Enter 或点「渲染」时更新，', 10.5, CText3);
  TxtLeft(D, CX, CY + 38, 350, 20, '适合大脚本或需要手动控制时使用。', 10.5, CText3);

  { right column }
  CX := X + 420;
  CY := Y + 78;
  Head('渲染与文件');
  KeyRow('Ctrl+Enter / F5', '立即渲染并刷新预览');
  KeyRow('Ctrl+S', '保存当前脚本（.ims）');
  KeyRow('Ctrl+Shift+S', '另存为新脚本');
  KeyRow('Ctrl+O', '打开已有 .ims 脚本');
  KeyRow('Ctrl+E', '导出当前格式');
  KeyRow('Ctrl+Shift+E', '导出全部 9 种格式');
  Head('画布与视图');
  KeyRow('拖动', '平移预览画布');
  KeyRow('滚轮', '以鼠标位置为中心缩放（10%–400%）');
  KeyRow('Ctrl+0', '适应窗口');
  KeyRow('Ctrl+= / Ctrl+-', '放大 / 缩小');
  KeyRow('Ctrl+R / Ctrl+G', '标尺 / 网格 开关');
  Head('透明与底色');
  TxtLeft(D, CX, CY, 370, 19, '脚本写 bg=transparent 得到透明画布。PNG、WebP、', 10.5, CText3);
  TxtLeft(D, CX, CY + 19, 370, 19, 'BMP32、GIF、TGA 保留 Alpha；JPG、PNG24、BMP24', 10.5, CText3);
  TxtLeft(D, CX, CY + 38, 370, 19, '会把透明区域合成到「底色 Matte」——在右侧色块', 10.5, CText3);
  TxtLeft(D, CX, CY + 57, 370, 19, '打开取色器，可用色相、不透明度、HEX 或预设色。', 10.5, CText3);
  TxtLeft(D, X + 28, Y + H - 32, W - 56, 20,
    '按 Esc 或点击右上角 × 关闭本指南', 9.5, CText3);
end;

procedure TImLangStudioView.PaintDiagsModal(D: TDrawEngine);
var
  X, Y, W, H, LY, MaxLines: TDEFloat;
  I: Integer;
  S: string;
begin
  X := RX0(RDiagsModal); Y := RY0(RDiagsModal);
  W := RWid(RDiagsModal); H := RHei(RDiagsModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  TxtLeft(D, X + 26, Y + 15, 360, 26, '诊断与日志', 17, CText1);
  TxtLeft(D, X + 26, Y + 39, 480, 16, '当前脚本的渲染诊断、警告与错误信息', 10.5, CText3);
  DrawCross(D, RX0(RDiagsClose) + 15, RY0(RDiagsClose) + 15, 5, CText2, 1.7);
  DBox(D, X, Y + 62, W, 1, CBorder);
  D.PushClip(RectV2(X + 20, Y + 72, X + W - 20, Y + H - 44));
  if FDiagLines.Count = 0 then
  begin
    D.FillEllipse(RectV2(X + 30, Y + 94, X + 42, Y + 106), CGood);
    TxtLeft(D, X + 52, Y + 86, W - 80, 24, '当前没有诊断信息', 12.5, CText1);
    TxtLeft(D, X + 30, Y + 122, W - 60, 40,
      '脚本渲染成功，没有错误或警告。继续编辑时如果出现语法问题，会在这里逐条列出。', 10.5, CText3);
  end
  else
  begin
    LY := Y + 82;
    MaxLines := Floor((H - 140) / 26);
    for I := 0 to FDiagLines.Count - 1 do
    begin
      if I >= MaxLines then
      begin
        TxtLeft(D, X + 30, LY, W - 60, 20,
          Format('… 还有 %d 条诊断信息', [FDiagLines.Count - I]), 10.5, CText3);
        Break;
      end;
      D.FillEllipse(RectV2(X + 28, LY + 7, X + 36, LY + 15),
        IfCol(FDiagHasError and (I = 0), CDanger, CWarn));
      S := ClipText(D, FDiagLines[I], 11, W - 90);
      TxtLeft(D, X + 46, LY, W - 76, 22, S, 11, IfCol(FDiagHasError and (I = 0), CDanger, CText2));
      LY := LY + 26;
    end;
  end;
  D.PopClip;
  TxtLeft(D, X + 26, Y + H - 32, W - 52, 20, 'Esc 或点击 × 关闭 · 渲染后自动刷新', 9.5, CText3);
end;

procedure TImLangStudioView.PaintEffectsPanel(D: TDrawEngine);
var
  I: Integer;
  X, Y, W: TDEFloat;
  R: TUIRect;
  Hov: Boolean;
begin
  SetLength(FEffectRects, WB_EFFECT_COUNT);
  X := ST_RAIL_W + 12;
  Y := ST_TOP_H + 68;
  W := ST_LIB_W - 24;
  for I := 0 to WB_EFFECT_COUNT - 1 do
    begin
      R := UIRectWH(X, Y + I * 61, W, 55);
      FEffectRects[I] := R;
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 9,
        IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CAccentLine, CBorder), 1);
      FillRoundRect(D, RX0(R) + 8, RY0(R) + 10, 30, 34, 7, CAccentTint);
      TxtCenter(D, RX0(R) + 8, RY0(R) + 10, 30, 34, Format('%.2d', [I + 1]), 10.5, CAccent);
      TxtLeft(D, RX0(R) + 46, RY0(R) + 6, W - 54, 20,
        ClipText(D, WB_EffectTitle[I], 11.5, W - 54), 11.5, CText1);
      TxtLeft(D, RX0(R) + 46, RY0(R) + 26, W - 54, 18,
        ClipText(D, WB_EffectDesc[I], 9.5, W - 54), 9.5, CText3);
    end;
end;

procedure TImLangStudioView.PaintStyleFormModal(D: TDrawEngine);
var
  X, Y, W, H: TDEFloat;
  I: Integer;
  R: TUIRect;
  Focus, Hov: Boolean;
  Cat, Desc, Val, TitleS: string;
begin
  X := RX0(RStyleModal); Y := RY0(RStyleModal);
  W := RWid(RStyleModal); H := RHei(RStyleModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  if (FStyleFormTemplate >= 0) and (FStyleFormTemplate < ImTemplateCount) then
    begin
      TitleS := '模板参数 · ' + ImTemplateName(FStyleFormTemplate);
      Desc := ImTemplateScene(FStyleFormTemplate) + '  ·  ' +
        IntToStr(ImTemplateWidth(FStyleFormTemplate)) + 'x' +
        IntToStr(ImTemplateHeight(FStyleFormTemplate)) + '  ·  ' +
        ImTemplateTheme(FStyleFormTemplate) + '  ·  基样式 ' + ImCardStyleName(FStyleFormIdx);
    end
  else
    begin
      TitleS := '样式参数 · ' + ImCardStyleName(FStyleFormIdx);
      Cat := ImCardStyleCategory(FStyleFormIdx);
      if Cat = 'text' then Cat := '纯文字'
      else if Cat = 'photo' then Cat := '图文'
      else if Cat = 'layer' then Cat := '叠图'
      else Cat := '';
      Desc := Cat + '  ·  ' + ImCardStyleDesc(FStyleFormIdx);
    end;
  TxtLeft(D, X + 24, Y + 14, W - 90, 26, ClipText(D, TitleS, 16, W - 90), 16, CText1);
  TxtLeft(D, X + 24, Y + 40, W - 90, 18, ClipText(D, Desc, 10, W - 90), 10, CText3);
  DrawCross(D, RX0(RStyleClose) + 15, RY0(RStyleClose) + 15, 5, CText2, 1.7);
  DBox(D, X + 22, Y + 68, W - 44, 1, CBorder);
  for I := 0 to High(FStyleFieldNames) do
    begin
      R := FSFFieldRects[I];
      Focus := I = FStyleFocusField;
      Hov := UIContains(R, FMouseX, FMouseY) and (not ActiveModal);
      TxtLeft(D, X + 24, RY0(R), 124, 32, FStyleFieldNames[I], 11, CText2);
      if Focus then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7, CPanel2, CAccent, 1.6)
      else if Hov then
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7, CPanel2, CBorder2, 1.0)
      else
          DrawRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7, CPanel2, CBorder, 1.0);
      Val := FStyleFieldVals[I];
      if Val = '' then
        begin
          TxtLeft(D, RX0(R) + 10, RY0(R), RWid(R) - 20, RHei(R),
            FStyleFieldNames[I] + ' 为空（可选）', 10.5, CText3);
        end
      else
          TxtLeft(D, RX0(R) + 10, RY0(R), RWid(R) - 20, RHei(R),
            ClipText(D, Val, 11, RWid(R) - 20), 11, CText1);
      if Focus then
          DBox(D, RX0(R) + 10, RY1(R) - 4, RWid(R) - 20, 1.5, CAccent);
    end;
  Hov := UIContains(RStyleReset, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RStyleReset), RY0(RStyleReset), RWid(RStyleReset), RHei(RStyleReset),
    8, IfCol(Hov, CPanel3, CPanel2), CBorder, 1);
  TxtCenter(D, RX0(RStyleReset), RY0(RStyleReset), RWid(RStyleReset), RHei(RStyleReset),
    '恢复默认', 11, CText2);
  Hov := UIContains(RStyleInsert, FMouseX, FMouseY) and (not ActiveModal);
  DrawRoundRect(D, RX0(RStyleInsert), RY0(RStyleInsert), RWid(RStyleInsert), RHei(RStyleInsert),
    8, IfCol(Hov, CAccent, CAccent2), CAccentLine, 1);
  TxtCenter(D, RX0(RStyleInsert), RY0(RStyleInsert), RWid(RStyleInsert), RHei(RStyleInsert),
    '生成并插入脚本', 11.5, CText1);
  TxtLeft(D, X + 24, Y + H - 50, W - 260, 18,
    '点击输入框填写 · Tab/↑↓ 切换 · 回车插入 · Esc 取消', 9.5, CText3);
end;

procedure TImLangStudioView.PaintFontModal(D: TDrawEngine);
var
  X, Y, W, H: TDEFloat;
  RowH, ListTop, ListBottom, First, Last, Vis, I, LibIdx, Idx: Integer;
  R, Box: TUIRect;
  Hov, On, Enabled: Boolean;
  Name, Sub, Cap, Hint, StatusLine: string;
  TxtC, FillC, StrokeC: TDEColor;

  procedure PaintTab(const B: TUIRect; const Label_: string; Active: Boolean);
  var
    HovT: Boolean;
  begin
    HovT := UIContains(B, FMouseX, FMouseY);
    FillC := IfCol(Active, CAccentTint, IfCol(HovT, CPanel3, ColA(CPanel3, 0.35)));
    StrokeC := IfCol(Active, CAccent, IfCol(HovT, CBorder2, CBorder));
    DrawRoundRect(D, RX0(B), RY0(B), RWid(B), RHei(B), 8,
      FillC, StrokeC, 1);
    TxtCenter(D, RX0(B), RY0(B), RWid(B), RHei(B), Label_, 11.5,
      IfCol(Active, CAccent, CText2));
  end;

  procedure PaintRowPill(const B: TUIRect; const Label_: string; Active: Boolean);
  begin
    Hov := UIContains(B, FMouseX, FMouseY) and (not FFontBusy);
    DrawRoundRect(D, RX0(B), RY0(B), RWid(B), RHei(B), 7,
      IfCol(Active, CAccentTint, IfCol(Hov, CPanel3, CPanel)),
      IfCol(Active, CAccent, IfCol(Hov, CBorder2, CBorder)), 1);
    TxtCenter(D, RX0(B), RY0(B), RWid(B), RHei(B), Label_, 10.5,
      IfCol(Active, CAccent, CText2));
  end;

begin
  X := RX0(RFontModal); Y := RY0(RFontModal);
  W := RWid(RFontModal); H := RHei(RFontModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);

  TxtLeft(D, X + 24, Y + 10, 130, 24, '字体库', 16, CText1);
  TxtLeft(D, X + 24, Y + 34, 132, 16, 'Z-FontStudio 体系', 9.5, CText3);
  PaintTab(RFontTabLib, '字体库  ' + IntToStr(Length(FFontLib)), FFontTab = 0);
  PaintTab(RFontTabGen, '生成字体', FFontTab = 1);
  DrawCross(D, RX0(RFontClose) + 15, RY0(RFontClose) + 15, 5, CText2, 1.7);
  DBox(D, X + 20, Y + 58, W - 40, 1, CBorder);

  { search row }
  DrawRoundRect(D, RX0(RFontSearch), RY0(RFontSearch), RWid(RFontSearch),
    RHei(RFontSearch), 8, CInset, CBorder2, 1);
  { tiny magnifier glyph }
  DrawRoundBorder(D, RX0(RFontSearch) + 12, RY0(RFontSearch) + 10, 9, 9, 2,
    CText3, 1.4);
  TxtLeft(D, RX0(RFontSearch) + 30, RY0(RFontSearch) + 1,
    RWid(RFontSearch) - 68, RHei(RFontSearch) - 2,
    IfStr(FFontSearch = '',
      IfStr(FFontTab = 0, '搜索字库 .zFont / 字体名…', '搜索系统字体（Z-FontStudio 列表）…'),
      FFontSearch),
    10.5, IfCol(FFontSearch = '', CText3, CText1));
  if FFontSearch <> '' then
      DrawCross(D, RX0(RFontSearchClear) + 14, RY0(RFontSearchClear) + 13,
        4.2, CText2, 1.5);

  Hov := UIContains(RFontRescan, FMouseX, FMouseY) and (not FFontBusy);
  DrawRoundRect(D, RX0(RFontRescan), RY0(RFontRescan), RWid(RFontRescan),
    RHei(RFontRescan), 8, IfCol(Hov, CPanel3, CCard),
    IfCol(Hov, CAccentLine, CBorder2), 1);
  TxtCenter(D, RX0(RFontRescan), RY0(RFontRescan), RWid(RFontRescan),
    RHei(RFontRescan), IfStr(FFontTab = 0, '刷新字库', '刷新列表'), 10.5, CText2);

  { ---- list panel ---- }
  DrawRoundRect(D, RX0(RFontList), RY0(RFontList), RWid(RFontList),
    RHei(RFontList), 10, CInset, CBorder, 1);
  ListTop := Round(RY0(RFontList));
  ListBottom := Round(RY1(RFontList));
  if FFontTab = 0 then RowH := 38 else RowH := 30;
  Vis := Max(1, (ListBottom - ListTop - 6) div RowH);
  First := EnsureRange(FFontScroll, 0, Max(0, Length(FFontRows) - Vis));
  FFontScroll := First;
  Last := Min(Length(FFontRows) - 1, First + Vis - 1);

  D.PushClip(RectV2(X + 26, ListTop + 3, RX1(RFontList) - 6, ListBottom - 3));
  if Length(FFontRows) = 0 then
    begin
      if (FFontTab = 0) then
        begin
          if Length(FFontLib) = 0 then
            begin
              TxtLeft(D, RX0(RFontList) + 18, ListTop + 26, RWid(RFontList) - 36, 22,
                '字库为空', 12, CText2);
              TxtLeft(D, RX0(RFontList) + 18, ListTop + 52, RWid(RFontList) - 36, 36,
                '切到「生成字体」选择系统字体，用 Z-FontStudio 生成首个 .zFont 并入库。',
                10, CText3);
            end
          else
              TxtLeft(D, RX0(RFontList) + 18, ListTop + 26, RWid(RFontList) - 36, 22,
                '没有匹配「' + FFontSearch + '」的字体', 11, CText3);
        end
      else
        begin
          if FFontNames.Count = 0 then
            begin
              TxtLeft(D, RX0(RFontList) + 18, ListTop + 26, RWid(RFontList) - 36, 22,
                '没有枚举到系统字体', 12, CText2);
              TxtLeft(D, RX0(RFontList) + 18, ListTop + 52, RWid(RFontList) - 36, 36,
                '请确认 zfontstudio-cli.exe 可用，或刷新列表重试。', 10, CText3);
            end
          else
              TxtLeft(D, RX0(RFontList) + 18, ListTop + 26, RWid(RFontList) - 36, 22,
                '没有匹配「' + FFontSearch + '」的系统字体', 11, CText3);
        end;
    end
  else
    for I := First to Last do
      begin
        R := UIRectWH(RX0(RFontList) + 5, ListTop + 3 + (I - First) * RowH,
          RWid(RFontList) - 12, RowH - 2);
        Hov := UIContains(R, FMouseX, FMouseY);
        On := I = FFontRowSel;
        if On then
            FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7, CAccentTint)
        else if Hov then
            FillRoundRect(D, RX0(R), RY0(R), RWid(R), RHei(R), 7, CHover);
        if FFontTab = 0 then
          begin
            LibIdx := FFontRows[I];
            if (LibIdx < 0) or (LibIdx >= Length(FFontLib)) then Continue;
            Box := UIRectWH(RX0(R) + 8, RY0(R) + 7, 24, 24);
            DrawRoundRect(D, RX0(Box), RY0(Box), 24, 24, 5,
              IfCol(On, CAccent, CPanel3), IfCol(On, CAccentLine, CBorder), 1);
            TxtCenter(D, RX0(Box), RY0(Box), 24, 24, 'Aa', 9,
              IfCol(On, CWhite, CAccent));
            TxtLeft(D, RX0(R) + 40, RY0(R) + 4, RWid(R) - 48, 18,
              ClipText(D, FFontLib[LibIdx].Name, 11.5, RWid(R) - 54), 11.5,
              IfCol(On, CText1, CText2));
            Sub := FFontLib[LibIdx].FontInfo;
            if Sub = '' then Sub := ChangeFileExt(FFontLib[LibIdx].Name, '');
            if FFontLib[LibIdx].SizePt > 0 then
                Sub := Sub + ' · ' + IntToStr(FFontLib[LibIdx].SizePt) + ' pt'
            else
                Sub := Sub + ' · ' + StudioFormatBytes(FFontLib[LibIdx].Bytes);
            if FFontLib[LibIdx].Bundled then
                Sub := Sub + ' · 内置';
            TxtLeft(D, RX0(R) + 40, RY0(R) + 21, RWid(R) - 48, 14,
              ClipText(D, Sub, 9, RWid(R) - 54), 9, CText3);
          end
        else
          begin
            Idx := FFontRows[I];
            Name := '';
            if (Idx >= 0) and (Idx < FFontNames.Count) then
                Name := FFontNames[Idx];
            TxtLeft(D, RX0(R) + 12, RY0(R), RWid(R) - 24, RHei(R),
              ClipText(D, Name, 11, RWid(R) - 30), 11,
              IfCol(On, CAccent, CText2));
          end;
      end;
  D.PopClip;

  { scrollbar for long lists }
  if Length(FFontRows) > Vis then
    begin
      Box := UIRectWH(RX1(RFontList) - 6, ListTop + 6, 3,
        Max(20.0, RHei(RFontList) - 12));
      FillRoundRect(D, RX0(Box), RY0(Box), 3, RHei(Box), 1.5, CBorder);
      FillRoundRect(D, RX0(Box), RY0(Box) +
        RHei(Box) * (FFontScroll / Max(1, Length(FFontRows))), 3,
        Max(18.0, RHei(Box) * (Vis / Length(FFontRows))), 1.5, CAccentLine);
    end;

  { ---- detail panel ---- }
  DrawRoundRect(D, RX0(RFontDetail), RY0(RFontDetail), RWid(RFontDetail),
    RHei(RFontDetail), 10, CPanel2, CBorder, 1);
  D.PushClip(RectV2(RX0(RFontDetail) + 1, RY0(RFontDetail) + 1,
    RX1(RFontDetail) - 1, RY1(RFontDetail) - 1));

  if FFontTab = 0 then
    begin
      LibIdx := SelectedLibraryFont;
      if LibIdx < 0 then
        begin
          TxtLeft(D, RX0(RFontDetail) + 18, RY0(RFontDetail) + 20,
            RWid(RFontDetail) - 36, 24, '选择字库中的 .zFont', 12.5, CText2);
          TxtLeft(D, RX0(RFontDetail) + 18, RY0(RFontDetail) + 50,
            RWid(RFontDetail) - 36, 48,
            '字库来自用户字库目录与内置字体目录；生成的字体可跨平台使用，并与工程一起保存。',
            10, CText3);
        end
      else
        begin
          Name := FFontLib[LibIdx].FontInfo;
          if Name = '' then Name := ChangeFileExt(FFontLib[LibIdx].Name, '');
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 12,
            RWid(RFontDetail) - 100, 22,
            ClipText(D, Name, 13, RWid(RFontDetail) - 100), 13, CText1);
          { source pill }
          Box := UIRectWH(RX1(RFontDetail) - 78, RY0(RFontDetail) + 12, 64, 22);
          if FFontLib[LibIdx].Bundled then Cap := '内置' else Cap := '用户字库';
          DrawRoundRect(D, RX0(Box), RY0(Box), RWid(Box), RHei(Box), 6,
            CPanel3, CBorder2, 1);
          TxtCenter(D, RX0(Box), RY0(Box), RWid(Box), RHei(Box), Cap, 9.5, CText2);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 38,
            RWid(RFontDetail) - 28, 16,
            ClipText(D, FFontLib[LibIdx].Name, 9.5, RWid(RFontDetail) - 28), 9.5, CText3);
          DBox(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 64,
            RWid(RFontDetail) - 28, 1, CBorder);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 78, 80, 16,
            '字号', 9.5, CText3);
          TxtLeft(D, RX0(RFontDetail) + 102, RY0(RFontDetail) + 74, 120, 20,
            IntToStr(FFontLib[LibIdx].SizePt) + ' pt', 11, CText1);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 102, 80, 16,
            '字形数量', 9.5, CText3);
          TxtLeft(D, RX0(RFontDetail) + 102, RY0(RFontDetail) + 98, 120, 20,
            IntToStr(FFontLib[LibIdx].Glyphs), 11, CText1);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 126, 80, 16,
            '文件大小', 9.5, CText3);
          TxtLeft(D, RX0(RFontDetail) + 102, RY0(RFontDetail) + 122, 120, 20,
            StudioFormatBytes(FFontLib[LibIdx].Bytes), 11, CText1);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 150, 80, 16,
            '字族元数据', 9.5, CText3);
          TxtLeft(D, RX0(RFontDetail) + 102, RY0(RFontDetail) + 146,
            RWid(RFontDetail) - 116, 20,
            ClipText(D, IfStr(FFontLib[LibIdx].FontInfo = '', '—', FFontLib[LibIdx].FontInfo),
              10.5, RWid(RFontDetail) - 116), 10.5, CText1);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 174, 80, 16,
            '字库路径', 9.5, CText3);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 194,
            RWid(RFontDetail) - 28, 16,
            ClipText(D, FFontLib[LibIdx].Path, 9, RWid(RFontDetail) - 28), 9, CText3);
          TxtLeft(D, RX0(RFontDetail) + 14, RY1(RFontDetail) - 108,
            RWid(RFontDetail) - 28, 16,
            '保存时自动复制到 <工程名>.fonts/，工程可跨平台运行', 9, CText3);
          TxtLeft(D, RX0(RFontDetail) + 10, RY1(RFontDetail) - 82,
            RWid(RFontDetail) - 20, 18,
            '应用到脚本别名 · font="' + FFontAlias + '"', 10, CText2);
          for I := 0 to 3 do
            PaintRowPill(RFontAliasBtn[I], FontAliasNames[I],
              SameText(FFontAlias, FontAliasNames[I]));
        end;
    end
  else
    begin
      Idx := -1;
      if (FFontRowSel >= 0) and (FFontRowSel < Length(FFontRows)) then
          Idx := FFontRows[FFontRowSel];
      if (Idx < 0) or (Idx >= FFontNames.Count) then
        begin
          TxtLeft(D, RX0(RFontDetail) + 18, RY0(RFontDetail) + 20,
            RWid(RFontDetail) - 36, 24, '选择一个系统字体', 12.5, CText2);
          TxtLeft(D, RX0(RFontDetail) + 18, RY0(RFontDetail) + 50,
            RWid(RFontDetail) - 36, 48,
            'Z-FontStudio 会把系统字体构建为多平台通用的 .zFont，并写入字体库。',
            10, CText3);
        end
      else
        begin
          Name := FFontNames[Idx];
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 12,
            RWid(RFontDetail) - 28, 22, ClipText(D, Name, 13,
            RWid(RFontDetail) - 28), 13, CText1);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 38,
            RWid(RFontDetail) - 28, 16, '系统字体 · 由 Z-FontStudio 枚举', 9.5, CText3);
          DBox(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 64,
            RWid(RFontDetail) - 28, 1, CBorder);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 80, 180, 18,
            '构建预设', 11.5, CText1);
          TxtLeft(D, RX0(RFontDetail) + 14, RY0(RFontDetail) + 102,
            RWid(RFontDetail) - 28, 16,
            '生成 .zFont 后直接入字库；CORE 字号较大时约需 30–120 秒', 9.5, CText3);
          for I := 0 to 5 do
            begin
              On := SameText(FFontPresetId, FontPresetIds[I]);
              Hov := UIContains(RFontPresetBtn[I], FMouseX, FMouseY) and
                (not FFontBusy);
              DrawRoundRect(D, RX0(RFontPresetBtn[I]), RY0(RFontPresetBtn[I]),
                RWid(RFontPresetBtn[I]), RHei(RFontPresetBtn[I]), 8,
                IfCol(On, CAccentTint, IfCol(Hov, CPanel3, CPanel)),
                IfCol(On, CAccent, IfCol(Hov, CBorder2, CBorder)), 1);
              TxtLeft(D, RX0(RFontPresetBtn[I]) + 10, RY0(RFontPresetBtn[I]) + 7,
                RWid(RFontPresetBtn[I]) - 20, 18,
                FontPresetLabels[I], 10.5, IfCol(On, CAccent, CText1));
              TxtLeft(D, RX0(RFontPresetBtn[I]) + 10, RY0(RFontPresetBtn[I]) + 29,
                RWid(RFontPresetBtn[I]) - 20, 16,
                FontPresetHints[I], 9, CText3);
            end;
          if StudioFindFontStudioCLI = '' then
            begin
              TxtLeft(D, RX0(RFontDetail) + 14, RY1(RFontDetail) - 44,
                RWid(RFontDetail) - 28, 32,
                '未找到 zfontstudio-cli.exe：请安装 Z-FontStudio，或放到 tools/ 目录。',
                9.5, CDanger);
            end
          else
              TxtLeft(D, RX0(RFontDetail) + 14, RY1(RFontDetail) - 26,
                RWid(RFontDetail) - 28, 16,
                '工具：' + ExtractFileName(StudioFindFontStudioCLI) + ' · Z-FontStudio 1.0',
                9, CText3);
        end;
    end;
  D.PopClip;

  { ---- footer ---- }
  StatusLine := FFontStatus;
  if FFontBusy then
      TxtC := CWarn
  else if FFontOk then
      TxtC := CGood
  else
      TxtC := CText2;
  TxtLeft(D, X + 24, Y + H - 60, W - 48 - 244, 42,
    ClipText(D, StatusLine, 10, W - 48 - 244), 10, TxtC);

  Enabled := (not FFontBusy) and (Length(FFontRows) > 0);
  Hov := Enabled and UIContains(RFontPrimary, FMouseX, FMouseY);
  if not Enabled then
    begin
      FillC := CPanel3; StrokeC := CBorder; TxtC := CText3;
    end
  else
    begin
      FillC := IfCol(Hov, DEColor(0.38, 0.60, 1.0, 1.0), CAccent);
      StrokeC := IfCol(Hov, DEColor(0.55, 0.72, 1.0, 0.8), CAccentLine);
      TxtC := CWhite;
    end;
  FillRoundRect(D, RX0(RFontPrimary), RY0(RFontPrimary), RWid(RFontPrimary),
    RHei(RFontPrimary), 9, FillC);
  if Enabled then
    begin
      FillRoundRect(D, RX0(RFontPrimary) + 1, RY0(RFontPrimary) + 1,
        RWid(RFontPrimary) - 2, RHei(RFontPrimary) * 0.45, 8,
        DEColor(1, 1, 1, 0.08));
    end;
  DrawRoundBorder(D, RX0(RFontPrimary), RY0(RFontPrimary), RWid(RFontPrimary),
    RHei(RFontPrimary), 9, StrokeC, 1);
  if FFontTab = 0 then
      Cap := '应用到脚本 · ' + FFontAlias
  else if FFontBusy then
      Cap := '正在构建，请稍候…'
  else
      Cap := '用 Z-FontStudio 生成并入库';
  TxtCenter(D, RX0(RFontPrimary), RY0(RFontPrimary), RWid(RFontPrimary),
    RHei(RFontPrimary), Cap, 11.5, TxtC);
end;

procedure TImLangStudioView.PaintAIModal(D: TDrawEngine);
var
  X, Y, W, H: TDEFloat;
  Hov, En: Boolean;
  Title, Hint, Cap: string;
begin
  X := RX0(RAIModal); Y := RY0(RAIModal);
  W := RWid(RAIModal); H := RHei(RAIModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  if FAIKind = 0 then
    begin
      Title := 'zSD 生图 · stable-diffusion.cpp';
      Hint := '输入画面描述（英文效果更好）。插入的 sd_image 语句会调用 Z_SD_API_URL（默认 127.0.0.1:8795）并输出图片。';
    end
  else
    begin
      Title := 'AI 编排 · LLM → ImLang';
      Hint := '用自然语言描述整张图；LLM 生成 ImLang 脚本（可含 sd_image），写入编辑器并立即渲染。';
    end;
  TxtLeft(D, X + 24, Y + 14, W - 90, 26, Title, 16, CText1);
  TxtLeft(D, X + 24, Y + 44, W - 48, 16, 'Z.ImLang 1.9 · SD / LLM 协作', 10, CText3);
  TxtLeft(D, X + 24, Y + 72, W - 48, 38, Hint, 10, CText2);
  DrawCross(D, RX0(RAIClose) + 15, RY0(RAIClose) + 15, 5, CText2, 1.7);

  DrawRoundRect(D, RX0(RAIPrompt), RY0(RAIPrompt), RWid(RAIPrompt), RHei(RAIPrompt),
    9, CPanel2, CAccent, 1.6);
  if FAIPrompt = '' then
      TxtLeft(D, RX0(RAIPrompt) + 12, RY0(RAIPrompt) + 10, RWid(RAIPrompt) - 24, 20,
        '在这里输入提示词…（支持中文 / 英文，Ctrl+V 粘贴）', 11, CText3)
  else
      TxtLeft(D, RX0(RAIPrompt) + 12, RY0(RAIPrompt) + 10, RWid(RAIPrompt) - 24, 52,
        ClipText(D, FAIPrompt, 11, RWid(RAIPrompt) - 24), 11, CText1);

  if FAIBusy then
      TxtLeft(D, X + 24, RY1(RAIPrompt) + 14, W - 48, 20, FAIStatus, 10.5, CWarn)
  else if FAIOk then
      TxtLeft(D, X + 24, RY1(RAIPrompt) + 14, W - 48, 20,
        ClipText(D, FAIStatus, 10.5, W - 48), 10.5, CGood)
  else
      TxtLeft(D, X + 24, RY1(RAIPrompt) + 14, W - 48, 20,
        ClipText(D, FAIStatus, 10.5, W - 48), 10.5, CText3);

  En := (not FAIBusy) and (Trim(FAIPrompt) <> '');
  Hov := En and UIContains(RAISD, FMouseX, FMouseY);
  DrawRoundRect(D, RX0(RAISD), RY0(RAISD), RWid(RAISD), RHei(RAISD), 8,
    IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
  TxtCenter(D, RX0(RAISD), RY0(RAISD), RWid(RAISD), RHei(RAISD),
    '插入 sd_image 语句', 11, IfCol(En, CText1, CText3));

  Hov := En and UIContains(RAICompose, FMouseX, FMouseY);
  DrawRoundRect(D, RX0(RAICompose), RY0(RAICompose), RWid(RAICompose), RHei(RAICompose),
    8, IfCol(En, IfCol(Hov, CAccent, CAccent2), CPanel3), CAccentLine, 1);
  if FAIBusy then Cap := '正在请求模型…' else Cap := 'LLM 编排并插入脚本';
  TxtCenter(D, RX0(RAICompose), RY0(RAICompose), RWid(RAICompose), RHei(RAICompose),
    Cap, 11.5, IfCol(En, CText1, CText3));
  TxtLeft(D, X + 24, Y + H - 22, W - 48, 16,
    'Enter 插入 sd_image · Ctrl+Enter LLM 编排 · Esc 关闭', 9.5, CText3);
end;

procedure TImLangStudioView.PaintAutoModal(D: TDrawEngine);
var
  X, Y, W, H, BX, BY, BW, BH, RowY: TDEFloat;
  I: Integer;
  Hov, En, Sel: Boolean;
  S, S1, S2, Main, Sub: string;
begin
  X := RX0(RAutoModal); Y := RY0(RAutoModal);
  W := RWid(RAutoModal); H := RHei(RAutoModal);
  FillRoundRect(D, X, Y, W, H, 14, CPanel);
  DrawRoundBorder(D, X, Y, W, H, 14, CBorder2, 1);
  TxtLeft(D, X + 24, Y + 14, W - 90, 26, '自动匹配 · 数据 → 模板 → 脚本', 16, CText1);
  TxtLeft(D, X + 24, Y + 44, W - 48, 16, 'Z.ImLang ' + ImLangVersion + ' · 自动分析数据画像并匹配 ' + IntToStr(ImTemplateCount) + ' 个模板', 10, CText3);
  TxtLeft(D, X + 24, Y + 70, W - 48, 20,
    '支持文件夹 / 单文件 / 内联文本 / 图片 / Markdown / CSV / JSON；结果脚本带相对资源路径，可直接保存与搬移。',
    10, CText2);
  DrawCross(D, RX0(RAutoClose) + 15, RY0(RAutoClose) + 15, 5, CText2, 1.7);

  { path }
  TxtLeft(D, X + 24, Y + 104, W - 48, 16, '数据源 · 文件夹或文件（可选）', 10, CText3);
  DrawRoundRect(D, RX0(RAutoPath), RY0(RAutoPath), RWid(RAutoPath), RHei(RAutoPath), 8,
    CPanel2, IfCol(FAutoFocus = 0, CAccent, CBorder), 1.8);
  if FAutoPath = '' then
    TxtLeft(D, RX0(RAutoPath) + 10, RY0(RAutoPath) + 9, RWid(RAutoPath) - 20, 18,
      '例如 data\samples 或 data\brief.md', 10.5, CText3)
  else
    TxtLeft(D, RX0(RAutoPath) + 10, RY0(RAutoPath) + 9, RWid(RAutoPath) - 20, 18,
      ClipText(D, FAutoPath, 10.5, RWid(RAutoPath) - 20), 10.5, CText1);

  Hov := UIContains(RAutoDir, FMouseX, FMouseY);
  DrawRoundRect(D, RX0(RAutoDir), RY0(RAutoDir), RWid(RAutoDir), RHei(RAutoDir), 8,
    IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
  TxtCenter(D, RX0(RAutoDir), RY0(RAutoDir), RWid(RAutoDir), RHei(RAutoDir), '选目录…', 10.5, CText1);
  Hov := UIContains(RAutoFile, FMouseX, FMouseY);
  DrawRoundRect(D, RX0(RAutoFile), RY0(RAutoFile), RWid(RAutoFile), RHei(RAutoFile), 8,
    IfCol(Hov, CPanel3, CPanel2), IfCol(Hov, CBorder2, CBorder), 1);
  TxtCenter(D, RX0(RAutoFile), RY0(RAutoFile), RWid(RAutoFile), RHei(RAutoFile), '选文件…', 10.5, CText1);

  { inline text }
  TxtLeft(D, X + 24, Y + 166, W - 48, 16, '或粘贴文本 / 数据（可选）', 10, CText3);
  DrawRoundRect(D, RX0(RAutoText), RY0(RAutoText), RWid(RAutoText), RHei(RAutoText), 8,
    CPanel2, IfCol(FAutoFocus = 1, CAccent, CBorder), 1.8);
  if FAutoText = '' then
    begin
      TxtLeft(D, RX0(RAutoText) + 10, RY0(RAutoText) + 9, RWid(RAutoText) - 20, 18,
        '例如：标题: 2026 Q4 经营指标', 10.5, CText3);
      TxtLeft(D, RX0(RAutoText) + 10, RY0(RAutoText) + 30, RWid(RAutoText) - 20, 18,
        '- 营收: 1280万   - 活跃用户: 42万   - 留存率: 68%', 10.5, CText3);
      TxtLeft(D, RX0(RAutoText) + 10, RY0(RAutoText) + 51, RWid(RAutoText) - 20, 18,
        '也支持 Markdown / CSV / JSON；有路径时优先生效。', 10, CText3);
    end
  else
    begin
      S := FAutoText;
      if Pos(#10, S) > 0 then
        begin
          S1 := Copy(S, 1, Pos(#10, S) - 1);
          S2 := Copy(S, Pos(#10, S) + 1, MaxInt);
          if Pos(#10, S2) > 0 then S2 := Copy(S2, 1, Pos(#10, S2) - 1);
        end
      else
        begin
          S1 := S;
          S2 := '';
        end;
      TxtLeft(D, RX0(RAutoText) + 10, RY0(RAutoText) + 9, RWid(RAutoText) - 20, 18,
        ClipText(D, S1, 10.5, RWid(RAutoText) - 20), 10.5, CText1);
      if S2 <> '' then
        TxtLeft(D, RX0(RAutoText) + 10, RY0(RAutoText) + 30, RWid(RAutoText) - 20, 18,
          ClipText(D, S2, 10.5, RWid(RAutoText) - 20), 10.5, CText2);
      if (Pos(#10, S2) > 0) or (Length(FAutoText) > Length(S1) + Length(S2)) then
        TxtLeft(D, RX0(RAutoText) + 10, RY0(RAutoText) + 51, RWid(RAutoText) - 20, 18,
          '… 按 Enter 换行继续输入，Ctrl+Enter 立即匹配', 9.5, CText3);
    end;

  { intent }
  TxtLeft(D, X + 24, Y + 280, W - 48, 16, '意图关键词（可选，帮助模板排序）', 10, CText3);
  DrawRoundRect(D, RX0(RAutoIntent), RY0(RAutoIntent), RWid(RAutoIntent), RHei(RAutoIntent), 8,
    CPanel2, IfCol(FAutoFocus = 2, CAccent, CBorder), 1.8);
  if FAutoIntent = '' then
    TxtLeft(D, RX0(RAutoIntent) + 10, RY0(RAutoIntent) + 9, RWid(RAutoIntent) - 20, 18,
      '季度看板 / 产品海报 / 竖屏封面 / 报价单 / 金句 / 拼图…', 10.5, CText3)
  else
    TxtLeft(D, RX0(RAutoIntent) + 10, RY0(RAutoIntent) + 9, RWid(RAutoIntent) - 20, 18,
      ClipText(D, FAutoIntent, 10.5, RWid(RAutoIntent) - 20), 10.5, CText1);

  { result box }
  BX := RX0(RAutoResultBox); BY := RY0(RAutoResultBox);
  BW := RWid(RAutoResultBox); BH := RHei(RAutoResultBox);
  DrawRoundRect(D, BX, BY, BW, BH, 10, CPanel2, CBorder, 1);
  if not FAutoOk then
    begin
      TxtLeft(D, BX + 14, BY + 14, BW - 28, 20, '匹配结果 · Top 3 候选模板', 11, CText2);
      TxtLeft(D, BX + 14, BY + 44, BW - 28, 20,
        '点击「开始匹配」后，这里显示数据画像摘要、候选模板、匹配得分和理由。', 10, CText3);
    end
  else
    begin
      S := ImAutoProfileLine(FAutoResult.Profile);
      if FAutoResult.IndustryLine <> '' then
        S := '行业 · ' + FAutoResult.IndustryLine + ' · ' + S;
      TxtLeft(D, BX + 14, BY + 8, BW - 28, 16,
        ClipText(D, '画像 · ' + S, 9.5, BW - 28), 9.5, CText3);
      RowY := BY + 26;
      for I := 0 to High(FAutoResult.Candidates) do
        begin
          if RowY + 44 > BY + BH - 4 then Break;
          Sel := (I = FAutoResult.SelectedIndex);
          DrawRoundRect(D, BX + 10, RowY, BW - 20, 42, 8,
            IfCol(Sel, CPanel3, CPanel), IfCol(Sel, CAccent, CBorder), 1.6);
          Main := Format('#%d  %s   %d 分   %dx%d', [I + 1,
            FAutoResult.Candidates[I].Template, FAutoResult.Candidates[I].Score,
            FAutoResult.Candidates[I].W, FAutoResult.Candidates[I].H]);
          TxtLeft(D, BX + 20, RowY + 3, BW - 40, 18, ClipText(D, Main, 11, BW - 40),
            11, IfCol(Sel, CAccent2, CText1));
          Sub := FAutoResult.Candidates[I].Reason;
          TxtLeft(D, BX + 20, RowY + 22, BW - 40, 16, ClipText(D, Sub, 9.5, BW - 40), 9.5, CText3);
          RowY := RowY + 46;
        end;
    end;

  { bottom actions }
  TxtLeft(D, X + 24, Y + H - 50, RX0(RAutoRun) - X - 38, 18,
    ClipText(D, FAutoStatus, 10, RX0(RAutoRun) - X - 38), 10,
    IfCol(FAutoBusy, CWarn, IfCol(FAutoOk, CGood, CText2)));
  En := (not FAutoBusy) and ((Trim(FAutoPath) <> '') or (Trim(FAutoText) <> ''));
  Hov := En and UIContains(RAutoRun, FMouseX, FMouseY);
  DrawRoundRect(D, RX0(RAutoRun), RY0(RAutoRun), RWid(RAutoRun), RHei(RAutoRun), 8,
    IfCol(En, IfCol(Hov, CAccent, CAccent2), CPanel3), IfCol(En, CAccentLine, CBorder), 1);
  if FAutoBusy then S := '正在匹配…' else S := '开始匹配';
  TxtCenter(D, RX0(RAutoRun), RY0(RAutoRun), RWid(RAutoRun), RHei(RAutoRun), S, 11.5,
    IfCol(En, CText1, CText3));

  En := FAutoOk and (not FAutoBusy);
  Hov := En and UIContains(RAutoInsert, FMouseX, FMouseY);
  DrawRoundRect(D, RX0(RAutoInsert), RY0(RAutoInsert), RWid(RAutoInsert), RHei(RAutoInsert), 8,
    IfCol(En, IfCol(Hov, CBorder2, CPanel3), CPanel2), IfCol(En, CAccentLine, CBorder), 1);
  TxtCenter(D, RX0(RAutoInsert), RY0(RAutoInsert), RWid(RAutoInsert), RHei(RAutoInsert),
    '插入脚本并渲染', 11.5, IfCol(En, CText1, CText3));
end;

procedure TImLangStudioView.PaintModal(D: TDrawEngine);
begin
  if FModal = smNone then
      Exit;
  DBox(D, 0, 0, RW, RH, DEColor(0.01, 0.015, 0.025, 0.62));
  case FModal of
    smColor: PaintColorModal(D);
    smLearn: PaintLearnModal(D);
    smHelp: PaintHelpModal(D);
    smDiags: PaintDiagsModal(D);
    smFont: PaintFontModal(D);
    smStyleForm: PaintStyleFormModal(D);
    smAI: PaintAIModal(D);
    smAuto: PaintAutoModal(D);
  end;
end;

procedure TImLangStudioView.DoPaint(D: TDrawEngine);
begin
  UpdateLayout;
  if FNeedFit and (FPreviewRaster <> nil) then
      FitPreview;
  RefreshChips;
  ClampScrolls;

  D.FillBox(UIRectWH(0, 0, RW, RH), CBg);
  PaintTopBar(D);
  PaintRail(D);
  PaintLibrary(D);
  PaintEditor(D);
  PaintPreview(D);
  if (RWid(RInspector) > 10) and (RHei(RInspector) > 10) then
      PaintInspector(D);
  PaintStatus(D);
  PaintModal(D);
  PaintToasts(D);
end;