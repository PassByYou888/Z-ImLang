{ Z.ImLang.Catalog.Story.inc — v1.8 vertical story styles (8 styles, 1080x1920 default). }
procedure StyleStoryLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, U, M, Y, Gap, PX, PY, PW, PH, CW, CH, SZ, TY, TX, TW, R, BlockH: Single;
  I, N, MaxRows: Integer;
  Items, C: TImStringArray;
  T, Lbl, V, D, Q: string;
  Txt, SubTxt, Black: TImRGBA;
  PW2, PH2: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.08;
  Gap := 18 * U;
  Black := ImRGBA(0, 0, 0, 255);
  Items := BodyItems(F.Body);
  N := Length(Items);

  case Kind of
    0: { story-cover }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        PH := H * 0.56;
        PaintPhoto(S, F.Image, 0, 0, W, PH, 0, P, ImImageFxInit, ibmNormal, 1, 0);
        ScrimBottom(S, W, PH, Black, 0.58, 0.92);
        S.RoundRect(0, PH - 90 * U, W, 90 * U, 0, ImWithAlpha(P.Bg1, 0), P.Bg1, True, 90, 1, 0);
        S.RoundRect(0, PH, W, 6 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
        ExtraTag(S, F.Tag, M, PH + 42 * U, 17 * U, P, PW2, PH2);
        TY := PH + 52 * U + PH2;
        SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.20, 78 * U, 44 * U);
        BlockH := S.DrawTextBlock(F.Title, M, TY, W - M * 2, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.28);
        TY := TY + BlockH + 14 * U;
        if F.Subtitle <> '' then
          begin
            S.DrawTextBlock(F.Subtitle, M, TY, W - M * 2, 23 * U, 36 * U, P.SubC, 0, 0.96);
            TY := TY + 90 * U;
          end;
        S.Line(M, H - M - 34 * U, W - M, H - M - 34 * U, ImWithAlpha(P.TextC, 0.2), 1.2 * U, 1);
        if F.Author <> '' then
            S.Text(F.Author, M, H - M - 16 * U, 19 * U, P.TextC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 16 * U, 17 * U, P.SubC, 0.9, 2);
      end;

    1: { story-quote }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        SoftCircle(S, W * 0.22, H * 0.20, W * 0.55, P.Accent1, 0.18);
        SoftCircle(S, W * 0.82, H * 0.76, W * 0.55, P.Accent2, 0.16);
        S.Rings(W * 0.5, H * 0.46, W * 0.22, W * 0.09, 5, ImWithAlpha(P.TextC, 0.08), 1.5 * U, 1);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M, UpperCase(F.Tag), 16 * U, P.Accent1, P.Bg1, 1, PW2, PH2);
        S.Text('“', W * 0.5, H * 0.20, 170 * U, P.Accent1, 0.55, 1);
        Q := ExtraPickText(F.Quote, F.Title);
        SZ := S.FitBlockSize(Q, W * 0.78, H * 0.34, 66 * U, 36 * U);
        S.DrawTextBlock(Q, W * 0.5, H * 0.33, W * 0.78, SZ, SZ * 1.32, P.TextC, 1, 1, True, 0.25);
        if F.Author <> '' then
          begin
            S.RoundRect(W * 0.5 - 34 * U, H * 0.74, 68 * U, 4 * U, 2 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(F.Author, W * 0.5, H * 0.775, 22 * U, P.Accent1, 1, 1);
          end;
        if F.Title <> '' then
            S.Text(F.Title, W * 0.5, H - M, 17 * U, P.SubC, 0.9, 1);
      end;

    2: { story-steps }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        SoftCircle(S, W * 0.86, H * 0.08, W * 0.34, P.Accent1, 0.13);
        ExtraHeader(S, F, P, M, M * 0.8, W - M * 2, 17 * U, 54 * U, 36 * U, 22 * U, Y);
        PY := Y + 26 * U;
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 4;
        if MaxRows > 4 then MaxRows := 4;
        CH := (H - M - 50 * U - PY) / MaxRows;
        PX := M + 36 * U;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('%d|Step %d|Describe this step', [I + 1, I + 1]));
            C := ExtraCells(T);
            ExtraPanel(S, M, PY + I * CH + 6 * U, W - M * 2, CH - 16 * U, 22 * U, P, 0.68);
            S.Ellipse(M + 52 * U, PY + I * CH + CH * 0.30, 28 * U, 28 * U, P.Accent1, P.Accent2, True, 1);
            S.Text(ExtraCell(C, 0, IntToStr(I + 1)), M + 52 * U, PY + I * CH + CH * 0.30 - 14 * U,
              25 * U, P.Bg1, 1, 1, True, 0);
            if I < MaxRows - 1 then
                S.Line(M + 52 * U, PY + I * CH + CH * 0.30 + 28 * U, M + 52 * U,
                  PY + (I + 1) * CH + CH * 0.05, ImWithAlpha(P.Accent1, 0.4), 2 * U, 1);
            TX := M + 100 * U;
            TW := W - M * 2 - 126 * U;
            S.Text(ExtraCell(C, 1, Format('Step %d', [I + 1])), TX, PY + I * CH + CH * 0.22, 25 * U, P.TextC, 1, 0);
            S.DrawTextBlock(ExtraCell(C, 2, 'Describe this step'), TX, PY + I * CH + CH * 0.52,
              TW, 18 * U, 29 * U, P.SubC, 0, 0.95);
          end;
        FootBar(S, F, M, H - M * 0.85, W - M * 2, 16 * U, P.SubC, ImWithAlpha(P.TextC, 0.2));
      end;

    3: { story-stats }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        SoftCircle(S, W * 0.15, H * 0.85, W * 0.45, P.Accent2, 0.12);
        ExtraHeader(S, F, P, M, M * 0.8, W - M * 2, 17 * U, 54 * U, 36 * U, 22 * U, Y);
        PY := Y + 30 * U;
        MaxRows := N;
        if MaxRows <= 0 then MaxRows := 3;
        if MaxRows > 3 then MaxRows := 3;
        CH := (H - M - 60 * U - PY - Gap * (MaxRows - 1)) / MaxRows;
        for I := 0 to MaxRows - 1 do
          begin
            T := ExtraRow(Items, I, Format('Metric %d|%d|+%d%%', [I + 1, 240 - I * 60, 18]));
            C := ExtraCells(T);
            ExtraPanel(S, M, PY + I * (CH + Gap), W - M * 2, CH, 24 * U, P, 0.70);
            S.RoundRect(M, PY + I * (CH + Gap), 8 * U, CH, 4 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
            S.Text(ExtraCell(C, 0, Format('Metric %d', [I + 1])), M + 34 * U,
              PY + I * (CH + Gap) + CH * 0.18, 22 * U, P.SubC, 1, 0);
            SZ := S.FitLineSize(ExtraCell(C, 1, IntToStr(240 - I * 60)), W - M * 2 - 68 * U, CH * 0.50, 48 * U);
            S.Text(ExtraCell(C, 1, IntToStr(240 - I * 60)), M + 34 * U,
              PY + I * (CH + Gap) + CH * 0.34, SZ, P.Accent1, 1, 0, True, 0.25);
            if ExtraCell(C, 2, '') <> '' then
                S.Text(ExtraCell(C, 2, ''), W - M - 30 * U,
                  PY + I * (CH + Gap) + CH * 0.40, 22 * U, P.Accent2, 1, 2);
          end;
        FootBar(S, F, M, H - M * 0.85, W - M * 2, 16 * U, P.SubC, ImWithAlpha(P.TextC, 0.2));
      end;

    4: { story-product }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        PH := H * 0.45;
        PW := W - M * 2;
        S.RoundRect(M, M * 0.8 + 12 * U, PW, PH, 26 * U, Black, Black, False, 0, 0.20, 0);
        PaintPhoto(S, F.Image, M, M * 0.8, PW, PH, 26 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        S.StrokeRoundRect(M, M * 0.8, PW, PH, 26 * U, ImWithAlpha(P.TextC, 0.22), 1.2 * U, 1);
        TY := M * 0.8 + PH + 34 * U;
        ExtraTag(S, F.Tag, M, TY, 16 * U, P, PW2, PH2);
        TY := TY + PH2 + 18 * U;
        SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.13, 66 * U, 38 * U);
        BlockH := S.DrawTextBlock(F.Title, M, TY, W - M * 2, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.28);
        TY := TY + BlockH + 12 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, M, TY, W - M * 2, 22 * U, 34 * U, P.SubC, 0, 0.95);
            TY := TY + BlockH + 20 * U;
          end;
        if F.Number <> '' then
          begin
            SZ := S.FitLineSize(F.Number, W - M * 2, 92 * U, 48 * U);
            S.Text(F.Number, M, TY + 4 * U, SZ, P.Accent1, 1, 0, True, 0.28);
            TY := TY + SZ * 1.2 + 16 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 3 then Break;
            if TY + 36 * U > H - M - 88 * U then Break;
            S.Ellipse(M + 8 * U, TY + 12 * U, 4 * U, 4 * U, P.Accent2, P.Accent2, True, 1);
            S.Text(Items[I], M + 26 * U, TY, 18 * U, P.TextC, 0.95, 0);
            TY := TY + 34 * U;
          end;
        if F.Footer <> '' then
            Pill(S, M, H - M - 42 * U, F.Footer, 20 * U, P.Accent1, P.Accent2, 0, PW2, PH2);
      end;

    5: { story-profile }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        SoftCircle(S, W * 0.5, H * 0.24, W * 0.42, P.Accent1, 0.17);
        S.Rings(W * 0.5, H * 0.24, W * 0.20, W * 0.05, 4, ImWithAlpha(P.TextC, 0.09), 1.2 * U, 1);
        PW := W * 0.40;
        PH := PW;
        PX := (W - PW) * 0.5;
        PY := H * 0.095;
        if F.Avatar <> '' then
            S.ShadowEllipse(W * 0.5, PY + PH * 0.5, PW * 0.5, PH * 0.5, 28 * U, ImRGBA(0, 0, 0, 255), 0, 10 * U);
        PaintPhoto(S, ExtraPickText(F.Avatar, F.Image), PX, PY, PW, PH, 35 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        S.StrokeRoundRect(PX, PY, PW, PH, 35 * U, ImWithAlpha(P.TextC, 0.3), 2 * U, 1);
        ExtraTag(S, F.Tag, W * 0.5 - 60 * U, PY + PH + 24 * U, 15 * U, P, PW2, PH2);
        TY := PY + PH + 48 * U + PH2;
        SZ := S.FitLineSize(F.Title, W - M * 2, 62 * U, 36 * U);
        S.Text(F.Title, W * 0.5, TY, SZ, P.TextC, 1, 1, True, 0.26);
        TY := TY + SZ * 1.25;
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, W * 0.5, TY, 24 * U, P.Accent1, 1, 1);
        TY := TY + 48 * U;
        S.Line(W * 0.5 - 40 * U, TY, W * 0.5 + 40 * U, TY, P.Accent1, 3 * U, 1);
        TY := TY + 26 * U;
        if F.Body <> '' then
            S.DrawTextBlock(F.Body, W * 0.5, TY, W - M * 2, 21 * U, 36 * U, P.SubC, 1, 0.96);
        if F.Footer <> '' then
            Pill(S, W * 0.5, H - M - 46 * U, F.Footer, 19 * U, P.Accent1, P.Accent2, 1, PW2, PH2);
      end;

    6: { story-countdown }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        SoftCircle(S, W * 0.5, H * 0.40, W * 0.52, P.Accent1, 0.20);
        SoftCircle(S, W * 0.5, H * 0.40, W * 0.36, P.Accent2, 0.14);
        S.Rings(W * 0.5, H * 0.40, W * 0.22, W * 0.08, 6, ImWithAlpha(P.TextC, 0.10), 1.5 * U, 1);
        ExtraTag(S, F.Tag, W * 0.5 - 62 * U, M, 17 * U, P, PW2, PH2);
        V := ExtraPickText(F.Number, '03');
        SZ := S.FitLineSize(V, W * 0.86, 360 * U, 150 * U);
        S.Text(V, W * 0.5, H * 0.26, SZ, P.Accent1, 1, 1, True, 0.35);
        if F.Title <> '' then
            BlockH := S.DrawTextBlock(F.Title, W * 0.5, H * 0.58, W * 0.76, 48 * U, 64 * U, P.TextC, 1, 1, True, 0.28);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.72, W * 0.70, 23 * U, 36 * U, P.SubC, 1, 0.95);
        if F.Footer <> '' then
            Pill(S, W * 0.5, H - M - 52 * U, F.Footer, 19 * U, P.Accent1, P.Accent2, 1, PW2, PH2);
      end;

    7: { story-gallery: two stacked photos }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        PW := W - M * 2;
        PH := H * 0.36;
        PY := M * 0.8;
        S.RoundRect(M, PY + 10 * U, PW, PH, 24 * U, Black, Black, False, 0, 0.20, 0);
        PaintPhoto(S, F.Image, M, PY, PW, PH, 24 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        S.StrokeRoundRect(M, PY, PW, PH, 24 * U, ImWithAlpha(P.TextC, 0.25), 1.5 * U, 1);
        PY := PY + PH + 20 * U;
        PW := PW - 44 * U;
        PH := H * 0.28;
        PX := M + 44 * U;
        S.RoundRect(PX, PY + 10 * U, PW, PH, 24 * U, Black, Black, False, 0, 0.20, 0);
        PaintPhoto(S, SecondImg(F), PX, PY, PW, PH, 24 * U, P, ImImageFxInit, ibmNormal, 1, 1);
        S.StrokeRoundRect(PX, PY, PW, PH, 24 * U, ImWithAlpha(P.TextC, 0.25), 1.5 * U, 1);
        TY := PY + PH + 34 * U;
        ExtraTag(S, F.Tag, M, TY, 16 * U, P, PW2, PH2);
        TY := TY + PH2 + 16 * U;
        SZ := S.FitBlockSize(F.Title, W - M * 2, H * 0.11, 62 * U, 36 * U);
        BlockH := S.DrawTextBlock(F.Title, M, TY, W - M * 2, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.28);
        TY := TY + BlockH + 12 * U;
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, TY, W - M * 2, 21 * U, 34 * U, P.SubC, 0, 0.95);
        if F.Footer <> '' then
            S.Text(F.Footer, M, H - M, 17 * U, P.SubC, 0.9, 0);
      end;
  end;
end;