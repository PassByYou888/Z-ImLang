{ Z.ImLang.Catalog.Wide.inc — v1.8 720P deck styles (8 styles, 1280x720 default). }
procedure StyleWideLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, U, M, Y, Gap, PX, PY, PW, PH, CW, CH, SZ, TY, TX, TW, MX, R, BlockH: Single;
  I, N, MaxRows: Integer;
  Items, C: TImStringArray;
  T, Lbl, V, D, Q: string;
  Txt, SubTxt, Black: TImRGBA;
  PW2, PH2: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.0625;
  Gap := 14 * U;
  Black := ImRGBA(0, 0, 0, 255);
  Items := BodyItems(F.Body);
  N := Length(Items);

  case Kind of
    0: { wide-slide }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        SoftCircle(S, W * 0.92, H * 0.16, W * 0.22, P.Accent1, 0.13);
        S.Grid(0, 0, W, H, 56 * U, ImWithAlpha(P.TextC, 0.04), 1, 1);
        S.RoundRect(M * 0.42, M * 0.7, 6 * U, H - M * 1.4, 3 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
        ExtraHeader(S, F, P, M + 14 * U, M * 0.7, W * 0.70, 15 * U, 38 * U, 24 * U, 16 * U, Y);
        if F.Number <> '' then
            S.Text(F.Number, W - M, M * 0.6, 26 * U, P.Accent1, 0.9, 2);
        TY := Y + 10 * U;
        for I := 0 to N - 1 do
          begin
            if I >= 5 then Break;
            if TY + 34 * U > H - M - 38 * U then Break;
            S.Ellipse(M + 24 * U, TY + 12 * U, 4 * U, 4 * U, P.Accent1, P.Accent2, True, 1);
            S.Text(Items[I], M + 40 * U, TY, 17 * U, P.TextC, 0.95, 0);
            TY := TY + 32 * U;
          end;
        FootBar(S, F, M + 14 * U, H - M * 0.75 - 16 * U, W - M * 2 - 14 * U, 15 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    1: { wide-showcase: text left / photo right }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 155, 1, 0);
        PW := W * 0.40;
        PX := W - M - PW;
        PY := M * 0.65;
        PH := H - M * 1.3;
        S.RoundRect(PX, PY + 8 * U, PW, PH, 18 * U, Black, Black, False, 0, 0.20, 0);
        PaintPhoto(S, F.Image, PX, PY, PW, PH, 18 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        S.StrokeRoundRect(PX, PY, PW, PH, 18 * U, ImWithAlpha(P.TextC, 0.22), 1.2 * U, 1);
        TW := PX - M - W * 0.035;
        ExtraHeader(S, F, P, M, M * 0.7, TW, 15 * U, 38 * U, 24 * U, 16 * U, Y);
        TY := Y + 8 * U;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 32 * U > H - M - 40 * U then Break;
            S.RoundRect(M, TY + 8 * U, 16 * U, 4 * U, 2 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(Items[I], M + 26 * U, TY, 16 * U, P.TextC, 0.95, 0);
            TY := TY + 30 * U;
          end;
        FootBar(S, F, M, H - M * 0.75 - 12 * U, TW, 15 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    2: { wide-stats: three metric cards }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        SoftCircle(S, W * 0.50, H * 0.90, W * 0.28, P.Accent2, 0.11);
        ExtraHeader(S, F, P, M, M * 0.55, W * 0.70, 15 * U, 38 * U, 24 * U, 16 * U, Y);
        PY := Y + 22 * U;
        if PY < H * 0.32 then PY := H * 0.32;
        CH := H - M - 34 * U - PY;
        if CH > H * 0.44 then CH := H * 0.44;
        CW := (W - M * 2 - Gap * 2) / 3;
        for I := 0 to 2 do
          begin
            T := ExtraRow(Items, I, Format('Metric %d|%d', [I + 1, 98 - I * 22]));
            C := ExtraCells(T);
            ExtraKpi(S, M + I * (CW + Gap), PY, CW, CH, ExtraCell(C, 0, Format('Metric %d', [I + 1])),
              ExtraCell(C, 1, IntToStr(98 - I * 22)), ExtraCell(C, 2, ''), P, I = 0, U);
          end;
        FootBar(S, F, M, H - M - 10 * U, W - M * 2, 15 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    3: { wide-agenda: numbered agenda }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        S.RoundRect(0, 0, W * 0.035, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        ExtraHeader(S, F, P, M + 8 * U, M * 0.50, W * 0.66, 15 * U, 38 * U, 24 * U, 16 * U, Y);
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 5;
        if MaxRows > 5 then MaxRows := 5;
        TY := Y + 18 * U;
        CH := H - M - 38 * U - TY;
        R := CH / MaxRows;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Agenda item %d', [I + 1]));
            PY := TY + I * R;
            S.Text(Format('%.2d', [I + 1]), M + 18 * U, PY + R * 0.22, 28 * U, P.Accent1, 1, 0, True, 0.2);
            S.Text(T, M + 86 * U, PY + R * 0.26, 21 * U, P.TextC, 1, 0);
            if I < MaxRows - 1 then
                S.Line(M + 18 * U, PY + R, W - M, PY + R, ImWithAlpha(P.TextC, 0.12), 1.2 * U, 1);
          end;
        FootBar(S, F, M + 8 * U, H - M * 0.7 - 10 * U, W - M * 2 - 8 * U, 15 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    4: { wide-compare: before/after photos }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        PW := (W - M * 2 - Gap * 2) / 2;
        PY := M * 0.65;
        PH := H - M * 1.3 - 86 * U;
        PaintPhoto(S, F.Image, M, PY, PW, PH, 18 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        PaintPhoto(S, SecondImg(F), M + PW + Gap * 2, PY, PW, PH, 18 * U, P, ImImageFxInit, ibmNormal, 1, 1);
        S.StrokeRoundRect(M, PY, PW, PH, 18 * U, ImWithAlpha(P.TextC, 0.22), 1.2 * U, 1);
        S.StrokeRoundRect(M + PW + Gap * 2, PY, PW, PH, 18 * U, ImWithAlpha(P.TextC, 0.22), 1.2 * U, 1);
        S.Ellipse(W * 0.5, PY + PH * 0.5, 36 * U, 36 * U, P.Accent1, P.Accent2, True, 1);
        S.Text('VS', W * 0.5, PY + PH * 0.5 - 15 * U, 26 * U, P.Bg1, 1, 1);
        PY := Py + PH + 22 * U;
        S.Text(F.Title, M, PY, 28 * U, P.TextC, 1, 0, True, 0.25);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, M, PY + 36 * U, 15 * U, P.SubC, 1, 0);
        if F.Author <> '' then
            S.Text(F.Author, W - M, PY + 4 * U, 15 * U, P.SubC, 1, 2);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, PY + 32 * U, 13 * U, P.MutedC, 1, 2);
      end;

    5: { wide-quote: photo left, quote right }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 155, 1, 0);
        PW := W * 0.32;
        PH := H - M * 1.4;
        PY := M * 0.7;
        PaintPhoto(S, F.Image, M, PY, PW, PH, 20 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        MX := M + PW + W * 0.045;
        TW := W - MX - M;
        ExtraTag(S, F.Tag, MX, M * 0.75, 14 * U, P, PW2, PH2);
        S.Text('“', MX, PY + 34 * U, 100 * U, P.Accent1, 0.45, 0);
        Q := ExtraPickText(F.Quote, F.Title);
        SZ := S.FitBlockSize(Q, TW - 8 * U, H * 0.38, 42 * U, 24 * U);
        S.DrawTextBlock(Q, MX, PY + 78 * U, TW, SZ, SZ * 1.28, P.TextC, 0, 1, True, 0.25);
        if F.Author <> '' then
          begin
            S.RoundRect(MX, H - M - 88 * U, 44 * U, 3 * U, 1.5 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(F.Author, MX, H - M - 72 * U, 18 * U, P.Accent1, 1, 0);
          end;
        if F.Title <> '' then
            S.Text(F.Title, MX + TW, H - M - 32 * U, 14 * U, P.MutedC, 1, 2);
        if F.Footer <> '' then
            S.Text(F.Footer, MX + TW, H - M - 72 * U, 14 * U, P.MutedC, 1, 2);
      end;

    6: { wide-team: portrait + bio }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        SoftCircle(S, W * 0.16, H * 0.5, W * 0.24, P.Accent1, 0.15);
        PH := H - M * 1.4;
        PW := PH * 0.78;
        PY := M * 0.7;
        PaintPhoto(S, ExtraPickText(F.Avatar, F.Image), M, PY, PW, PH, 22 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        S.StrokeRoundRect(M, PY, PW, PH, 22 * U, ImWithAlpha(P.TextC, 0.25), 1.5 * U, 1);
        MX := M + PW + W * 0.045;
        TW := W - MX - M;
        ExtraTag(S, F.Tag, MX, M * 0.8, 14 * U, P, PW2, PH2);
        S.Text(F.Title, MX, M * 0.8 + PH2 + 12 * U, 36 * U, P.TextC, 1, 0, True, 0.25);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, MX, M * 0.8 + PH2 + 64 * U, 19 * U, P.Accent1, 1, 0);
        S.Line(MX, M * 0.8 + PH2 + 108 * U, MX + 56 * U, M * 0.8 + PH2 + 108 * U, P.Accent1, 2.5 * U, 1);
        TY := M * 0.8 + PH2 + 126 * U;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 30 * U > H - M - 44 * U then Break;
            S.Ellipse(MX + 5 * U, TY + 10 * U, 3.5 * U, 3.5 * U, P.Accent2, P.Accent2, True, 1);
            S.Text(Items[I], MX + 20 * U, TY, 16 * U, P.TextC, 0.95, 0);
            TY := TY + 28 * U;
          end;
        FootBar(S, F, MX, H - M - 10 * U, TW, 15 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    7: { wide-poster }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.82, H * 0.5, W * 0.32, P.Accent1, 0.20);
        if F.Image <> '' then
          begin
            PW := W * 0.42;
            PaintPhoto(S, F.Image, W - M * 0.6 - PW, M * 0.6, PW, H - M * 1.2, 22 * U, P, ImImageFxInit, ibmNormal, 0.92, 0);
            S.StrokeRoundRect(W - M * 0.6 - PW, M * 0.6, PW, H - M * 1.2, 22 * U, ImWithAlpha(P.TextC, 0.25), 1.2 * U, 1);
          end;
        if F.Number <> '' then
            S.Text(F.Number, W * 0.96, H * 0.60, 150 * U, P.Accent1, 0.24, 2, True, 0);
        S.RoundRect(0, 0, 12 * U, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        ExtraTag(S, F.Tag, M, M * 0.65, 15 * U, P, PW2, PH2);
        SZ := S.FitBlockSize(F.Title, W * 0.68, H * 0.28, 68 * U, 38 * U);
        BlockH := S.DrawTextBlock(F.Title, M, M * 1.8, W * 0.68, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, M * 1.8 + BlockH + 14 * U, W * 0.54, 18 * U, 28 * U, P.SubC, 0, 0.95);
        if F.Footer <> '' then
            Pill(S, M, H - M - 44 * U, F.Footer, 18 * U, P.Accent1, P.Accent2, 0, PW2, PH2);
      end;
  end;
end;