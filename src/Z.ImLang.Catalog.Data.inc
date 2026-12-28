{ Z.ImLang.Catalog.Data.inc — v1.8 data-driven card styles (10 styles, 1600x900 default). }
procedure StyleDataLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, U, M, Y, SZ, Gap, KW, KH, PX, PY, PH, PW, R, BarW, BarH, BarX, BarY, TrackW, Val, MaxV, Pct: Single;
  I, J, N, Cols, MaxRows, RowIdx, CardCount: Integer;
  Items, C: TImStringArray;
  Line, Lbl, V, D, T: string;
  Txt, SubTxt, FillC: TImRGBA;
  PW2, PH2: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  Gap := 14 * U;
  Txt := P.TextC;
  SubTxt := P.SubC;
  Items := BodyItems(F.Body);
  N := Length(Items);

  case Kind of
    0: { data-dashboard: 4 KPI tiles + horizontal bars }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.88, H * 0.10, W * 0.26, P.Accent1, 0.12);
        S.Grid(W * 0.52, H * 0.07, W * 0.44, H * 0.86, 52 * U, ImWithAlpha(Txt, 0.045), 1, 1);
        ExtraHeader(S, F, P, M, M * 0.8, W * 0.58, 16 * U, 40 * U, 24 * U, 17 * U, Y);
        if F.Number <> '' then
            S.Text(F.Number, W - M, M * 0.55, 62 * U, P.Accent1, 0.92, 2, True, 0.25);
        if Y < H * 0.26 then Y := H * 0.26;
        { v1.13: only render cards that have real rows; no METRIC 3/4 placeholders. }
        CardCount := N;
        if CardCount <= 0 then CardCount := 4;
        if CardCount > 4 then CardCount := 4;
        KW := (W - M * 2 - Gap * (CardCount - 1)) / CardCount;
        KH := H * 0.215;
        for I := 0 to CardCount - 1 do
          begin
            T := ExtraRow(Items, I, Format('指标 %d|%d|', [I + 1, 80 - I * 12]));
            C := ExtraCells(T);
            Lbl := ExtraCell(C, 0, Format('指标 %d', [I + 1]));
            V := ExtraCell(C, 1, IntToStr(80 - I * 12));
            D := ExtraCell(C, 2, '');
            ExtraKpi(S, M + I * (KW + Gap), Y, KW, KH, Lbl, V, D, P, I = 0, U);
          end;
        PY := Y + KH + 20 * U;
        PH := H - M - 30 * U - PY;
        if PH < 70 * U then PH := 70 * U;
        ExtraPanel(S, M, PY, W - M * 2, PH, 18 * U, P, 0.60);
        { v1.13: when content only has the 4 KPI rows, reuse those rows as
          the bar chart instead of showing English Channel 1..4 placeholders. }
        if (N > 4) then
          begin
            MaxRows := N - 4;
            if MaxRows > 5 then MaxRows := 5;
          end
        else if N > 0 then
          MaxRows := N
        else
          MaxRows := 4;
        MaxV := 1;
        for I := 0 to MaxRows - 1 do
          begin
            RowIdx := I + 4;
            if (N <= 4) and (I < N) then RowIdx := I;
            T := ExtraRow(Items, RowIdx, Format('指标 %d|%d', [I + 1, 70 - I * 10]));
            C := ExtraCells(T);
            Val := ExtraNum(ExtraCell(C, 1, '50'), 50);
            if Val > MaxV then MaxV := Val;
          end;
        R := (PH - 32 * U) / MaxRows;
        for I := 0 to MaxRows - 1 do
          begin
            RowIdx := I + 4;
            if (N <= 4) and (I < N) then RowIdx := I;
            T := ExtraRow(Items, RowIdx, Format('指标 %d|%d', [I + 1, 70 - I * 10]));
            C := ExtraCells(T);
            Lbl := ExtraCell(C, 0, Format('指标 %d', [I + 1]));
            V := ExtraCell(C, 1, '50');
            Val := ExtraNum(V, 50);
            Pct := ExtraClamp01(Val / MaxV);
            PX := M + 22 * U;
            PY := PY + 2;
            S.Text(Lbl, PX, PY + I * R + 2 * U, 16 * U, SubTxt, 1, 0);
            S.Text(V, W - M - 22 * U, PY + I * R + 2 * U, 16 * U, Txt, 1, 2);
            TrackW := W - M * 2 - 44 * U;
            BarW := TrackW * Pct;
            if BarW < 8 * U then BarW := 8 * U;
            S.RoundRect(PX, PY + I * R + 28 * U, TrackW, 10 * U, 5 * U,
              ImWithAlpha(P.StrokeC, 0.55), ImWithAlpha(P.StrokeC, 0.55), False, 0, 1, 0);
            if I mod 2 = 0 then
                FillC := P.Accent1
            else
                FillC := P.Accent2;
            S.RoundRect(PX, PY + I * R + 28 * U, BarW, 10 * U, 5 * U, FillC, FillC, False, 0, 1, 0);
          end;
        FootBar(S, F, M, H - M - 6 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    1: { data-ranking: numbered leaderboard bars }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 155, 1, 0);
        S.RoundRect(0, 0, W, 9 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
        SoftCircle(S, W * 0.09, H * 0.09, W * 0.18, P.Accent2, 0.12);
        ExtraHeader(S, F, P, M, M * 0.9, W * 0.7, 16 * U, 40 * U, 24 * U, 17 * U, Y);
        if Y < H * 0.24 then Y := H * 0.24;
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 6;
        if MaxRows > 7 then MaxRows := 7;
        MaxV := 1;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Item %d|%d', [I + 1, 92 - I * 11]));
            C := ExtraCells(T);
            Val := ExtraNum(ExtraCell(C, 1, '50'), 50);
            if Val > MaxV then MaxV := Val;
          end;
        R := (H - M - 32 * U - Y) / MaxRows;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Item %d|%d', [I + 1, 92 - I * 11]));
            C := ExtraCells(T);
            Lbl := ExtraCell(C, 0, Format('Item %d', [I + 1]));
            V := ExtraCell(C, 1, IntToStr(80 - I * 10));
            Val := ExtraNum(V, 80);
            Pct := ExtraClamp01(Val / MaxV);
            PY := Y + I * R;
            if I = 0 then
                ExtraPanel(S, M, PY + 2 * U, W - M * 2, R - 6 * U, 14 * U, P, 0.82)
            else
                S.Line(M, PY, W - M, PY, ImWithAlpha(Txt, 0.10), 1, 1);
            S.Text(Format('%.2d', [I + 1]), M + 16 * U, PY + R * 0.5 - 16 * U, 30 * U,
              P.Accent1, 1, 0, True, 0.2);
            S.Text(Lbl, M + 72 * U, PY + R * 0.5 - 15 * U, 20 * U, Txt, 1, 0);
            TrackW := W * 0.46;
            PX := W - M - TrackW - 110 * U;
            if I = 0 then
                FillC := P.Accent1
            else
                FillC := P.Accent2;
            S.RoundRect(PX, PY + R * 0.5 - 5 * U, TrackW, 10 * U, 5 * U,
              ImWithAlpha(P.StrokeC, 0.45), ImWithAlpha(P.StrokeC, 0.45), False, 0, 1, 0);
            BarW := TrackW * Pct;
            if BarW < 8 * U then BarW := 8 * U;
            S.RoundRect(PX, PY + R * 0.5 - 5 * U, BarW, 10 * U, 5 * U, FillC, FillC, False, 0, 1, 0);
            S.Text(V, W - M - 16 * U, PY + R * 0.5 - 13 * U, 22 * U, P.Accent1, 1, 2);
          end;
        FootBar(S, F, M, H - M - 6 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    2: { data-compare: 3-column comparison table }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 160, 1, 0);
        ExtraHeader(S, F, P, M, M * 0.9, W * 0.72, 16 * U, 38 * U, 24 * U, 16 * U, Y);
        if Y < H * 0.22 then Y := H * 0.22;
        PX := M;
        PW := W - M * 2;
        R := H - M - 30 * U - Y;
        Cols := 3;
        KW := PW / Cols;
        { header row }
        S.RoundRect(PX, Y, PW, R * 0.13, 12 * U, ImWithAlpha(P.Accent1, 0.92),
          ImWithAlpha(P.Accent2, 0.92), True, 135, 1, 0);
        S.Text('对比项', PX + 18 * U, Y + R * 0.13 * 0.32, 16 * U, P.Bg1, 1, 0);
        S.Text('方案 A', PX + KW + KW * 0.5, Y + R * 0.13 * 0.32, 17 * U, P.Bg1, 1, 1);
        S.Text('方案 B', PX + KW * 2 + KW * 0.5, Y + R * 0.13 * 0.32, 17 * U, P.Bg1, 1, 1);
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 5;
        if MaxRows > 6 then MaxRows := 6;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Dimension %d|Value A|Value B', [I + 1]));
            C := ExtraCells(T);
            PY := Y + R * 0.13 + I * ((R * 0.87) / MaxRows);
            if I mod 2 = 0 then
                S.FillRect(PX, PY, PW, (R * 0.87) / MaxRows, ImWithAlpha(P.CardC, 0.50), 1);
            S.Line(PX, PY, PX + PW, PY, ImWithAlpha(Txt, 0.08), 1, 1);
            S.Text(ExtraCell(C, 0, Format('Dimension %d', [I + 1])), PX + 18 * U,
              PY + (R * 0.87) / MaxRows * 0.30, 16 * U, SubTxt, 1, 0);
            S.Text(ExtraCell(C, 1, '—'), PX + KW + KW * 0.5,
              PY + (R * 0.87) / MaxRows * 0.28, 17 * U, Txt, 1, 1);
            S.Text(ExtraCell(C, 2, '—'), PX + KW * 2 + KW * 0.5,
              PY + (R * 0.87) / MaxRows * 0.28, 17 * U, P.Accent1, 1, 1);
          end;
        S.Line(PX + KW, Y, PX + KW, Y + R, ImWithAlpha(Txt, 0.12), 1, 1);
        S.Line(PX + KW * 2, Y, PX + KW * 2, Y + R, ImWithAlpha(Txt, 0.12), 1, 1);
        S.StrokeRoundRect(PX, Y, PW, R, 12 * U, ImWithAlpha(P.StrokeC, 0.9), 1.2, 1, 0);
        FootBar(S, F, M, H - M - 6 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    3: { data-matrix: feature matrix with check marks }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        S.Grid(0, 0, W, H, 64 * U, ImWithAlpha(Txt, 0.035), 1, 1);
        ExtraHeader(S, F, P, M, M * 0.9, W * 0.74, 16 * U, 38 * U, 24 * U, 16 * U, Y);
        if Y < H * 0.22 then Y := H * 0.22;
        PX := M;
        PW := W - M * 2;
        R := H - M - 30 * U - Y;
        Cols := 4;
        KW := PW / Cols;
        { header row from first body line }
        C := ExtraCells(ExtraRow(Items, 0, '功能|基础版|专业版|旗舰版'));
        S.RoundRect(PX, Y, PW, R * 0.14, 10 * U, P.Accent1, P.Accent2, True, 135, 1, 0);
        S.Text(ExtraCell(C, 0, '功能'), PX + 18 * U, Y + R * 0.14 * 0.32, 16 * U, P.Bg1, 1, 0);
        for J := 1 to 3 do
            S.Text(ExtraCell(C, J, Format('Tier %d', [J])), PX + J * KW + (KW * 0.5),
              Y + R * 0.14 * 0.32, 16 * U, P.Bg1, 1, 1);
        MaxRows := N - 1;
        if MaxRows <= 0 then
          begin
            MaxRows := 5;
            Items := nil;
          end;
        if MaxRows > 6 then MaxRows := 6;
        for I := 0 to MaxRows - 1 do
          begin
            if N > 1 then
                T := ExtraRow(Items, I + 1, Format('Feature %d|✓|✓|—', [I + 1]))
            else
                T := Format('Feature %d|✓|✓|—', [I + 1]);
            C := ExtraCells(T);
            PY := Y + R * 0.14 + I * ((R * 0.86) / MaxRows);
            if I mod 2 = 0 then
                S.FillRect(PX, PY, PW, (R * 0.86) / MaxRows, ImWithAlpha(P.CardC, 0.48), 1);
            S.Text(ExtraCell(C, 0, Format('Feature %d', [I + 1])), PX + 18 * U,
              PY + (R * 0.86) / MaxRows * 0.30, 16 * U, SubTxt, 1, 0);
            for J := 1 to 3 do
              begin
                V := UpperCase(ExtraCell(C, J, '—'));
                if (V = '✓') or (V = 'YES') or (V = 'Y') or (V = '+') or (V = '是') or (V = '√') then
                  begin
                    BarX := PX + J * KW + KW * 0.5;
                    BarY := PY + (R * 0.86) / MaxRows * 0.50;
                    S.Ellipse(BarX, BarY, 11 * U, 11 * U, ImWithAlpha(P.Accent1, 0.22),
                      ImWithAlpha(P.Accent1, 0.22), False, 1);
                    S.Polyline([Vec2(BarX - 5 * U, BarY + 0.5 * U),
                      Vec2(BarX - 1.5 * U, BarY + 4 * U),
                      Vec2(BarX + 6 * U, BarY - 4.5 * U)], P.Accent1, 2.6 * U, 1);
                  end
                else
                    S.Text(V, PX + J * KW + KW * 0.5, PY + (R * 0.86) / MaxRows * 0.30,
                      16 * U, ImWithAlpha(Txt, 0.65), 1, 1);
              end;
          end;
        for J := 1 to 3 do
            S.Line(PX + J * KW, Y, PX + J * KW, Y + R, ImWithAlpha(Txt, 0.10), 1, 1);
        S.StrokeRoundRect(PX, Y, PW, R, 10 * U, ImWithAlpha(P.StrokeC, 0.9), 1.2, 1, 0);
        FootBar(S, F, M, H - M - 6 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    4: { data-metrics: 2x2 or 3x2 KPI grid }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        SoftCircle(S, W * 0.84, H * 0.82, W * 0.26, P.Accent2, 0.10);
        ExtraHeader(S, F, P, M, M * 0.9, W * 0.74, 16 * U, 40 * U, 24 * U, 17 * U, Y);
        if Y < H * 0.25 then Y := H * 0.25;
        if N <= 0 then N := 4;
        if N <= 4 then Cols := 2 else Cols := 3;
        MaxRows := (N + Cols - 1) div Cols;
        if MaxRows > 2 then MaxRows := 2;
        KW := (W - M * 2 - Gap * (Cols - 1)) / Cols;
        KH := (H - M - 32 * U - Y - Gap * (MaxRows - 1)) / MaxRows;
        for I := 0 to MaxRows * Cols - 1 do
          begin
            T := ExtraRow(Items, I, Format('Metric %d|%d|+%d%%', [I + 1, 120 - I * 18, 22 - I * 4]));
            C := ExtraCells(T);
            ExtraKpi(S, M + (I mod Cols) * (KW + Gap), Y + (I div Cols) * (KH + Gap),
              KW, KH, ExtraCell(C, 0, Format('Metric %d', [I + 1])),
              ExtraCell(C, 1, IntToStr(120 - I * 18)), ExtraCell(C, 2, ''), P, I = 0, U);
          end;
        FootBar(S, F, M, H - M - 6 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    5: { data-progress: labelled progress bars }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        S.RoundRect(0, 0, W * 0.035, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        ExtraHeader(S, F, P, M + 8 * U, M * 0.9, W * 0.72, 16 * U, 40 * U, 24 * U, 17 * U, Y);
        if Y < H * 0.24 then Y := H * 0.24;
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 5;
        if MaxRows > 6 then MaxRows := 6;
        R := (H - M - 32 * U - Y) / MaxRows;
        TrackW := W - M * 2 - 12 * U;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Goal %d|%d%%', [I + 1, 84 - I * 12]));
            C := ExtraCells(T);
            Lbl := ExtraCell(C, 0, Format('Goal %d', [I + 1]));
            V := ExtraCell(C, 1, IntToStr(84 - I * 12) + '%');
            Val := ExtraNum(V, 50);
            Pct := ExtraClamp01(Val / 100);
            PY := Y + I * R;
            S.Text(Lbl, M + 8 * U, PY, 19 * U, Txt, 1, 0);
            S.Text(V, W - M, PY, 21 * U, P.Accent1, 1, 2);
            BarH := 14 * U;
            S.RoundRect(M + 8 * U, PY + 32 * U, TrackW, BarH, BarH * 0.5,
              ImWithAlpha(P.StrokeC, 0.45), ImWithAlpha(P.StrokeC, 0.45), False, 0, 1, 0);
            BarW := TrackW * Pct;
            if BarW < BarH then BarW := BarH;
            if I mod 2 = 0 then
                S.RoundRect(M + 8 * U, PY + 32 * U, BarW, BarH, BarH * 0.5, P.Accent1, P.Accent2, True, 0, 1, 0)
            else
                S.RoundRect(M + 8 * U, PY + 32 * U, BarW, BarH, BarH * 0.5, P.Accent2, P.Accent1, True, 0, 1, 0);
          end;
        FootBar(S, F, M + 8 * U, H - M - 6 * U, W - M * 2 - 8 * U, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    6: { data-timeline: vertical milestones }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        SoftCircle(S, W * 0.84, H * 0.56, W * 0.22, P.Accent2, 0.10);
        S.Rings(W * 0.84, H * 0.56, W * 0.08, W * 0.04, 4, ImWithAlpha(Txt, 0.07), 1.2, 1);
        ExtraHeader(S, F, P, M, M * 0.9, W * 0.72, 16 * U, 38 * U, 24 * U, 16 * U, Y);
        if Y < H * 0.23 then Y := H * 0.23;
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 4;
        if MaxRows > 5 then MaxRows := 5;
        R := (H - M - 30 * U - Y) / MaxRows;
        PX := M + 116 * U;
        S.Line(PX, Y + 14 * U, PX, Y + (MaxRows - 1) * R + 30 * U, ImWithAlpha(P.Accent1, 0.65), 2.2, 1);
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Q%d|Milestone %d|Key outcome', [I + 1, I + 1]));
            C := ExtraCells(T);
            PY := Y + I * R;
            S.Ellipse(PX, PY + 24 * U, 9 * U, 9 * U, P.Accent1, P.Accent2, True, 1);
            S.Ellipse(PX, PY + 24 * U, 15 * U, 15 * U, ImWithAlpha(P.Accent1, 0.25),
              ImWithAlpha(P.Accent1, 0.25), False, 1);
            S.Text(ExtraCell(C, 0, Format('2026-Q%d', [I + 1])), M, PY + 12 * U, 17 * U, P.Accent1, 1, 0);
            S.Text(ExtraCell(C, 1, Format('Milestone %d', [I + 1])), PX + 28 * U, PY + 6 * U,
              21 * U, Txt, 1, 0);
            S.Text(ExtraCell(C, 2, 'Key outcome'), PX + 28 * U, PY + 38 * U, 16 * U, SubTxt, 1, 0);
          end;
        FootBar(S, F, M, H - M - 6 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    7: { data-report: big number + vertical bar chart }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.12, H * 0.80, W * 0.26, P.Accent1, 0.12);
        { left column }
        S.Text('Z.ImLang / REPORT', M, M * 0.85, 13 * U, P.Accent1, 1, 0);
        ExtraHeader(S, F, P, M, M * 1.75, W * 0.32, 15 * U, 34 * U, 22 * U, 16 * U, Y);
        if F.Number <> '' then
          begin
            SZ := S.FitLineSize(F.Number, W * 0.30, 104 * U, 44 * U);
            S.Text(F.Number, M, H * 0.43, SZ, P.Accent1, 1, 0, True, 0.3);
          end;
        if F.Subtitle = '' then
            S.Text('关键指标', M, H * 0.43 + 112 * U, 18 * U, SubTxt, 1, 0);
        if F.Author <> '' then
            S.Text(F.Author, M, H - M - 52 * U, 16 * U, Txt, 1, 0);
        if F.Date <> '' then
            S.Text(F.Date, M, H - M - 28 * U, 14 * U, P.MutedC, 1, 0);
        { right column: chart panel }
        PX := M + W * 0.37;
        PW := W - M - PX;
        PY := M * 0.9;
        PH := H - M * 2 - 10 * U;
        ExtraPanel(S, PX, PY, PW, PH, 20 * U, P, 0.55);
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 5;
        if MaxRows > 6 then MaxRows := 6;
        MaxV := 1;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Q%d|%d', [I + 1, 62 - I * 6]));
            C := ExtraCells(T);
            Val := ExtraNum(ExtraCell(C, 1, '60'), 60);
            if Val > MaxV then MaxV := Val;
          end;
        Cols := MaxRows;
        R := (PW - 64 * U) / Cols;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Q%d|%d', [I + 1, 62 - I * 6]));
            C := ExtraCells(T);
            Lbl := ExtraCell(C, 0, Format('Q%d', [I + 1]));
            V := ExtraCell(C, 1, IntToStr(60 - I * 5));
            Val := ExtraNum(V, 60);
            Pct := ExtraClamp01(Val / MaxV);
            BarW := R * 0.56;
            BarH := (PH - 150 * U) * Pct;
            if BarH < 14 * U then BarH := 14 * U;
            BarX := PX + 32 * U + I * R + (R - BarW) * 0.5;
            BarY := PY + PH - 72 * U - BarH;
            S.RoundRect(BarX, BarY, BarW, BarH, 8 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
            S.Text(V, BarX + BarW * 0.5, BarY - 26 * U, 16 * U, Txt, 1, 1);
            S.Text(Lbl, BarX + BarW * 0.5, PY + PH - 54 * U, 15 * U, SubTxt, 1, 1);
          end;
        S.Line(PX + 26 * U, PY + PH - 64 * U, PX + PW - 26 * U, PY + PH - 64 * U,
          ImWithAlpha(Txt, 0.18), 1.2, 1);
        if F.Footer <> '' then
            S.Text(F.Footer, PX + PW - 24 * U, PY + 20 * U, 14 * U, P.MutedC, 1, 2);
      end;

    8: { data-scoreboard: two teams, huge score }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.5, H * 0.54, W * 0.30, P.Accent1, 0.13);
        S.Rings(W * 0.5, H * 0.54, W * 0.14, W * 0.06, 5, ImWithAlpha(Txt, 0.10), 1.5, 1);
        ExtraHeader(S, F, P, M, M * 0.85, W * 0.72, 16 * U, 38 * U, 24 * U, 16 * U, Y);
        C := ExtraCells(ExtraRow(Items, 0, 'Team A|3'));
        Lbl := ExtraCell(C, 0, 'Team A');
        V := ExtraCell(C, 1, '3');
        D := ExtraCell(C, 2, '');
        C := ExtraCells(ExtraRow(Items, 1, 'Team B|2'));
        { left team panel }
        PX := M;
        PW := W * 0.34;
        PY := H * 0.28;
        PH := H * 0.50;
        ExtraPanel(S, PX, PY, PW, PH, 24 * U, P, 0.72);
        S.Text(Lbl, PX + PW * 0.5, PY + 46 * U, 30 * U, Txt, 1, 1);
        SZ := S.FitLineSize(V, PW * 0.72, 190 * U, 90 * U);
        S.Text(V, PX + PW * 0.5, PY + 112 * U, SZ, P.Accent1, 1, 1, True, 0.3);
        { right team panel }
        PX := W - M - PW;
        ExtraPanel(S, PX, PY, PW, PH, 24 * U, P, 0.72);
        S.Text(ExtraCell(C, 0, 'Team B'), PX + PW * 0.5, PY + 46 * U, 30 * U, Txt, 1, 1);
        SZ := S.FitLineSize(ExtraCell(C, 1, '2'), PW * 0.72, 190 * U, 90 * U);
        S.Text(ExtraCell(C, 1, '2'), PX + PW * 0.5, PY + 112 * U, SZ, P.Accent2, 1, 1, True, 0.3);
        { center VS badge }
        S.Ellipse(W * 0.5, PY + PH * 0.5, 44 * U, 44 * U, P.Accent1, P.Accent2, True, 1);
        S.Text('VS', W * 0.5, PY + PH * 0.5 - 18 * U, 30 * U, P.Bg1, 1, 1);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, W * 0.5, H - M - 74 * U, 20 * U, SubTxt, 1, 1);
        FootBar(S, F, M, H - M - 10 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;

    9: { data-pricing: three pricing tier cards }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        SoftCircle(S, W * 0.5, H * 0.10, W * 0.28, P.Accent2, 0.10);
        ExtraHeader(S, F, P, M, M * 0.85, W * 0.72, 16 * U, 38 * U, 24 * U, 16 * U, Y);
        if Y < H * 0.22 then Y := H * 0.22;
        KW := (W - M * 2 - Gap * 2) / 3;
        KH := H - M - 34 * U - Y;
        for I := 0 to 2 do
          begin
            T := ExtraRow(Items, I, Format('Plan %d|¥%d|Everything you need', [I + 1, 99 + I * 100]));
            C := ExtraCells(T);
            PX := M + I * (KW + Gap);
            if I = 1 then
              begin
                S.RoundRect(PX, Y - 10 * U, KW, KH + 10 * U, 22 * U, P.Accent1, P.Accent2, True, 145, 1, 0);
                Txt := P.Bg1;
                SubTxt := ImWithAlpha(P.Bg1, 0.78);
              end
            else
              begin
                ExtraPanel(S, PX, Y, KW, KH, 20 * U, P, 0.76);
                Txt := P.TextC;
                SubTxt := P.SubC;
              end;
            S.Text(UpperCase(ExtraCell(C, 0, Format('Plan %d', [I + 1]))), PX + 26 * U,
              Y + 30 * U, 17 * U, SubTxt, 1, 0);
            SZ := S.FitLineSize(ExtraCell(C, 1, '¥99'), KW - 52 * U, 64 * U, 34 * U);
            S.Text(ExtraCell(C, 1, '¥99'), PX + 26 * U, Y + KH * 0.30, SZ, Txt, 1, 0, True, 0.25);
            S.Line(PX + 26 * U, Y + KH * 0.52, PX + KW - 26 * U, Y + KH * 0.52, SubTxt, 1, 0.35);
            S.DrawTextBlock(ExtraCell(C, 2, 'Everything you need'), PX + 26 * U, Y + KH * 0.58,
              KW - 52 * U, 17 * U, 27 * U, SubTxt, 0, 0.95);
            if I = 1 then
                Pill(S, PX + KW * 0.5, Y + KH - 58 * U, F.Number, 18 * U, P.Bg1, P.Accent1, 1, PW2, PH2);
          end;
        FootBar(S, F, M, H - M - 8 * U, W - M * 2, 15 * U, SubTxt, ImWithAlpha(Txt, 0.2));
      end;
  end;
end;