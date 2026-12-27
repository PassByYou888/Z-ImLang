{ Z.ImLang.Catalog.ExtraCommon.inc — shared helpers for v1.8 template families. }
function ExtraNum(const S: string; Def: Single): Single;
var
  T: string;
begin
  T := ImTrim(S);
  if T = '' then
      Exit(Def);
  T := StringReplace(T, '%', '', [rfReplaceAll]);
  T := StringReplace(T, ',', '', [rfReplaceAll]);
  T := StringReplace(T, '+', '', [rfReplaceAll]);
  T := StringReplace(T, '¥', '', [rfReplaceAll]);
  T := StringReplace(T, '￥', '', [rfReplaceAll]);
  T := StringReplace(T, ' ', '', [rfReplaceAll]);
  Result := ImStrToFloatDef(T, Def);
end;

function ExtraCells(const Line: string): TImStringArray;
begin
  Result := ImSplit(Line, '|');
end;

function ExtraCell(const Cells: TImStringArray; Idx: Integer; const Def: string): string;
begin
  if (Idx >= 0) and (Idx <= High(Cells)) then
      Result := ImTrim(Cells[Idx])
  else
      Result := '';
  if Result = '' then
      Result := Def;
end;

function ExtraRow(const Rows: TImStringArray; Idx: Integer; const DefLine: string): string;
begin
  if (Idx >= 0) and (Idx <= High(Rows)) then
      Result := Rows[Idx]
  else
      Result := DefLine;
end;

function ExtraClamp01(V: Single): Single;
begin
  if V < 0 then V := 0;
  if V > 1 then V := 1;
  Result := V;
end;

procedure ExtraTag(S: TImSurface; const Tag: string; X, Y, Sz: Single;
  const P: TImPalette; out PW, PH: Single);
begin
  if Tag <> '' then
      Pill(S, X, Y, UpperCase(Tag), Sz, P.Accent1, P.Bg1, 0, PW, PH)
  else
    begin
      PW := 0;
      PH := 0;
    end;
end;

procedure ExtraHeader(S: TImSurface; const F: TImCardFields; const P: TImPalette;
  X, Y, MaxW, TagSz, TitlePref, TitleMin, SubSz: Single; out NextY: Single);
var
  PW, PH, SZ, TY: Single;
begin
  TY := Y;
  if F.Tag <> '' then
    begin
      ExtraTag(S, F.Tag, X, TY, TagSz, P, PW, PH);
      TY := TY + PH + TagSz * 0.7;
    end;
  SZ := 0;
  if F.Title <> '' then
    begin
      SZ := S.FitBlockSize(F.Title, MaxW, TitlePref * 2.6, TitlePref, TitleMin);
      S.DrawTextBlock(F.Title, X, TY, MaxW, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.25);
      TY := TY + Length(S.WrapLines(F.Title, SZ, MaxW)) * SZ * 1.24 + SubSz * 0.25;
    end;
  if F.Subtitle <> '' then
    begin
      TY := TY + SubSz * 0.45;
      S.Text(F.Subtitle, X, TY, SubSz, P.SubC, 1, 0);
      TY := TY + SubSz * 1.85;
    end;
  NextY := TY;
end;

procedure ExtraKpi(S: TImSurface; X, Y, W, H: Single;
  const Lbl, Val, Delta: string; const P: TImPalette; Highlight: Boolean; U: Single);
var
  Pad, ValSz: Single;
  Txt, SubTxt: TImRGBA;
begin
  Pad := 18 * U;
  if Highlight then
    begin
      S.RoundRect(X, Y, W, H, 16 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
      if P.Dark then
          Txt := P.Bg1
      else
          Txt := ImRGBA(255, 255, 255, 255);
      SubTxt := ImWithAlpha(Txt, 0.78);
    end
  else
    begin
      S.RoundRect(X, Y, W, H, 16 * U, ImWithAlpha(P.CardC, 0.90),
        ImWithAlpha(P.CardC, 0.70), True, 150, 1, 0);
      S.StrokeRoundRect(X, Y, W, H, 16 * U, ImWithAlpha(P.StrokeC, 0.85), 1.2, 1, 0);
      S.RoundRect(X, Y, 5 * U, H, 2.5 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
      Txt := P.TextC;
      SubTxt := P.SubC;
    end;
  S.Text(UpperCase(Lbl), X + Pad, Y + Pad * 0.7, 14 * U, SubTxt, 1, 0);
  ValSz := S.FitLineSize(Val, W - Pad * 2, 46 * U, 22 * U);
  S.Text(Val, X + Pad, Y + Pad * 2.1, ValSz, Txt, 1, 0, True, 0.25);
  if Delta <> '' then
    S.Text(Delta, X + Pad, Y + H - Pad * 1.15, 15 * U, SubTxt, 0.95, 0);
end;

procedure ExtraPanel(S: TImSurface; X, Y, W, H, R: Single; const P: TImPalette; Opacity: Single = 0.72);
begin
  S.RoundRect(X, Y, W, H, R, ImWithAlpha(P.CardC, Opacity),
    ImWithAlpha(P.CardC, Opacity * 0.72), True, 150, 1, 0);
  S.StrokeRoundRect(X, Y, W, H, R, ImWithAlpha(P.StrokeC, 0.85), 1.2, 1, 0);
end;

function ExtraPickText(const A, B: string): string;
begin
  if A <> '' then Result := A else Result := B;
end;