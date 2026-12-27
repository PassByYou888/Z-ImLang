{ Z.ImLang.Catalog.HD.inc — v1.8 Full HD / 1080P showcase styles (8 styles). }
procedure StyleHdLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, U, M, Y, Gap, PX, PY, PW, PH, CW, CH, SZ, R, MX, TX, TW, TY, BlockH: Single;
  I, N: Integer;
  Items: TImStringArray;
  C: TImStringArray;
  T, Lbl, V, D, ImgPath: string;
  Txt, SubTxt, AccTxt, Black: TImRGBA;
  PW2, PH2: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.052;
  Gap := 16 * U;
  Black := ImRGBA(0, 0, 0, 255);
  Items := BodyItems(F.Body);
  N := Length(Items);

  case Kind of
    0: { hd-keynote }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.84, H * 0.44, W * 0.30, P.Accent1, 0.20);
        SoftCircle(S, W * 0.95, H * 0.80, W * 0.20, P.Accent2, 0.16);
        S.Rings(W * 0.85, H * 0.46, W * 0.11, W * 0.05, 5, ImWithAlpha(P.TextC, 0.10), 1.5 * U, 1);
        S.Grid(0, H * 0.68, W, H * 0.32, 64 * U, ImWithAlpha(P.TextC, 0.05), 1, 1);
        S.RoundRect(0, 0, 14 * U, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        if F.Number <> '' then
          begin
            S.Text(F.Number, W * 0.82, H * 0.10, 64 * U, P.Accent1, 0.68, 2, True, 0.25);
            S.Text('KEYNOTE', W * 0.82, H * 0.10 + 78 * U, 15 * U, ImWithAlpha(P.TextC, 0.55), 1, 2);
          end;
        ExtraTag(S, F.Tag, M, M * 0.7, 17 * U, P, PW2, PH2);
        SZ := S.FitBlockSize(F.Title, W * 0.66, H * 0.30, 104 * U, 52 * U);
        BlockH := S.DrawTextBlock(F.Title, M, H * 0.31, W * 0.66, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.32);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, H * 0.31 + BlockH + 22 * U, W * 0.58, 22 * U, 34 * U, P.SubC, 0, 0.95);
        S.Line(M, H - M - 36 * U, W - M, H - M - 36 * U, ImWithAlpha(P.TextC, 0.18), 1.2 * U, 1);
        if F.Author <> '' then
            S.Text(F.Author, M, H - M - 20 * U, 17 * U, P.TextC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 20 * U, 16 * U, P.SubC, 0.9, 2);
      end;

    1: { hd-gallery: three framed photos }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        S.Grid(0, 0, W, H, 72 * U, ImWithAlpha(P.TextC, 0.04), 1, 1);
        ExtraHeader(S, F, P, M, M * 0.75, W * 0.66, 16 * U, 38 * U, 24 * U, 17 * U, Y);
        PY := Y + 18 * U;
        if PY < H * 0.27 then PY := H * 0.27;
        PH := H - M - 38 * U - PY;
        PW := (W - M * 2 - Gap * 2) / 3;
        for I := 0 to 2 do
          begin
            if I = 0 then ImgPath := F.Image
            else if I = 1 then ImgPath := ExtraPickText(F.Image2, F.Image)
            else ImgPath := ExtraPickText(F.Avatar, ExtraPickText(F.Image2, F.Image));
            PX := M + I * (PW + Gap);
            S.RoundRect(PX, PY + 10 * U, PW, PH - 12 * U, 18 * U, Black, Black, False, 0, 0.20, 0);
            PaintPhoto(S, ImgPath, PX, PY + (I mod 2) * 14 * U, PW, PH - 24 * U, 18 * U, P, ImImageFxInit, ibmNormal, 1, I);
            S.StrokeRoundRect(PX, PY + (I mod 2) * 14 * U, PW, PH - 24 * U, 18 * U,
              ImWithAlpha(P.TextC, 0.22), 1.2 * U, 1);
            S.RoundRect(PX + PW * 0.06, PY + PH - 52 * U + (I mod 2) * 14 * U, 46 * U, 5 * U, 2.5 * U,
              P.Accent1, P.Accent2, True, 0, 1, 0);
          end;
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, M, H - M - 22 * U, 18 * U, P.SubC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 22 * U, 16 * U, P.SubC, 0.85, 2);
      end;

    2: { hd-split: full-bleed photo left, copy right }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 160, 1, 0);
        PW := W * 0.52;
        PaintPhoto(S, F.Image, 0, 0, PW, H, 0, P, ImImageFxInit, ibmNormal, 1, 0);
        ScrimBottom(S, PW, H, Black, 0.55, 0.55);
        S.RoundRect(PW, 0, W - PW, H, 0, P.Bg1, P.Bg2, True, 150, 1, 0);
        S.RoundRect(PW, 0, 6 * U, H, 0, P.Accent1, P.Accent2, True, 90, 1, 0);
        MX := PW + M * 0.8;
        TW := W - MX - M;
        ExtraTag(S, F.Tag, MX, M, 16 * U, P, PW2, PH2);
        SZ := S.FitLineSize(F.Title, TW, 64 * U, 34 * U);
        TY := M * 1.7;
        BlockH := S.DrawTextBlock(F.Title, MX, TY, TW, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.25);
        TY := TY + BlockH + 14 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, MX, TY, TW, 21 * U, 32 * U, P.SubC, 0, 0.95);
            TY := TY + BlockH + 20 * U;
          end;
        S.Line(MX, TY + 4 * U, MX + 68 * U, TY + 4 * U, P.Accent1, 3 * U, 1);
        TY := TY + 32 * U;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 42 * U > H - M - 58 * U then Break;
            S.Ellipse(MX + 7 * U, TY + 13 * U, 5 * U, 5 * U, P.Accent1, P.Accent2, True, 1);
            S.Text(Items[I], MX + 26 * U, TY, 18 * U, P.TextC, 0.95, 0);
            TY := TY + 40 * U;
          end;
        S.Line(MX, H - M - 36 * U, W - M, H - M - 36 * U, ImWithAlpha(P.TextC, 0.18), 1.2, 1);
        if F.Author <> '' then
            S.Text(F.Author, MX, H - M - 20 * U, 17 * U, P.TextC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 20 * U, 16 * U, P.SubC, 0.9, 2);
      end;

    3: { hd-product }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        SoftCircle(S, W * 0.26, H * 0.55, W * 0.26, P.Accent1, 0.16);
        PW := W * 0.44;
        PH := H - M * 1.7;
        S.RoundRect(M, M * 0.85 + 12 * U, PW, PH, 24 * U, Black, Black, False, 0, 0.20, 0);
        PaintPhoto(S, F.Image, M, M * 0.85, PW, PH, 24 * U, P, ImImageFxInit, ibmNormal, 1, 0);
        S.StrokeRoundRect(M, M * 0.85, PW, PH, 24 * U, ImWithAlpha(P.TextC, 0.20), 1.2 * U, 1);
        MX := M + PW + W * 0.05;
        TW := W - MX - M;
        ExtraTag(S, F.Tag, MX, M * 0.9, 16 * U, P, PW2, PH2);
        TY := M * 0.9 + PH2 + 18 * U;
        SZ := S.FitBlockSize(F.Title, TW, H * 0.21, 64 * U, 36 * U);
        BlockH := S.DrawTextBlock(F.Title, MX, TY, TW, SZ, SZ * 1.14, P.TextC, 0, 1, True, 0.25);
        TY := TY + BlockH + 12 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, MX, TY, TW, 20 * U, 30 * U, P.SubC, 0, 0.95);
            TY := TY + BlockH + 22 * U;
          end;
        if F.Number <> '' then
          begin
            SZ := S.FitLineSize(F.Number, TW, 76 * U, 40 * U);
            S.Text(F.Number, MX, TY + 4 * U, SZ, P.Accent1, 1, 0, True, 0.28);
            TY := TY + SZ * 1.25 + 12 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 40 * U > H - M - 70 * U then Break;
            S.Ellipse(MX + 10 * U, TY + 18 * U, 6 * U, 6 * U, P.Accent1, P.Accent2, True, 1);
            S.RoundRect(MX + 18 * U, TY + 17 * U, 24 * U, 2 * U, 1 * U,
              ImWithAlpha(P.Accent1, 0.45), ImWithAlpha(P.Accent1, 0.45), False, 0, 1, 0);
            S.Text(Items[I], MX + 50 * U, TY + 5 * U, 18 * U, P.TextC, 0.95, 0);
            TY := TY + 40 * U;
          end;
        FootBar(S, F, MX, H - M - 16 * U, TW, 16 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    4: { hd-event poster }
      begin
        S.Clear(P.Bg1);
        PH := H * 0.54;
        PaintPhoto(S, F.Image, 0, 0, W, PH, 0, P, ImImageFxInit, ibmNormal, 1, 0);
        ScrimTop(S, W, PH, Black, 0.40, 0.60);
        S.RoundRect(0, PH - 70 * U, W, 70 * U, 0, ImWithAlpha(P.Bg1, 0.0), P.Bg1, True, 90, 1, 0);
        S.RoundRect(0, PH, W, H - PH, 0, P.Bg1, P.Bg2, True, 90, 1, 0);
        S.RoundRect(0, PH, W, 5 * U, 0, P.Accent1, P.Accent2, True, 0, 1, 0);
        ExtraTag(S, F.Tag, M, M * 0.75, 17 * U, P, PW2, PH2);
        if F.Subtitle <> '' then
            S.Text(F.Subtitle, W - M, M * 0.9, 18 * U, P.TextC, 0.85, 2, True, 0.3);
        if F.Date <> '' then
          begin
            S.Text(F.Date, M, PH + 30 * U, 26 * U, P.Accent1, 1, 0);
            S.RoundRect(M, PH + 70 * U, 54 * U, 4 * U, 2 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
          end;
        SZ := S.FitBlockSize(F.Title, W * 0.78, H * 0.24, 84 * U, 44 * U);
        S.DrawTextBlock(F.Title, M, PH + 92 * U, W * 0.78, SZ, SZ * 1.12, P.TextC, 0, 1, True, 0.3);
        if F.Author <> '' then
            S.Text(F.Author, M, H - M - 34 * U, 18 * U, P.SubC, 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H - M - 34 * U, 16 * U, P.SubC, 0.85, 2);
        S.Rings(W * 0.88, PH + 40 * U, 24 * U, 16 * U, 4, ImWithAlpha(P.Accent2, 0.30), 1.5 * U, 1);
      end;

    5: { hd-quote cinematic }
      begin
        PaintPhoto(S, F.Image, 0, 0, W, H, 0, P, ImImageFxInit, ibmNormal, 1, 0);
        ScrimTop(S, W, H, Black, 0.42, 0.72);
        ScrimBottom(S, W, H, Black, 0.30, 0.88);
        S.RoundRect(0, 0, W, H, 0, ImRGBA(0, 0, 0, 255), ImRGBA(0, 0, 0, 255), False, 0, 0.22, 0);
        ExtraTag(S, F.Tag, M, M * 0.75, 16 * U, P, PW2, PH2);
        S.Text('“', W * 0.5, H * 0.12, 150 * U, P.Accent1, 0.55, 1);
        Lbl := ExtraPickText(F.Quote, F.Title);
        SZ := S.FitBlockSize(Lbl, W * 0.72, H * 0.34, 66 * U, 34 * U);
        S.DrawTextBlock(Lbl, W * 0.5, H * 0.30, W * 0.72, SZ, SZ * 1.30, ImRGBA(255, 255, 255, 255), 1, 1, True, 0.55);
        if F.Author <> '' then
          begin
            S.RoundRect(W * 0.5 - 30 * U, H * 0.76, 60 * U, 3 * U, 1.5 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(F.Author, W * 0.5, H * 0.79, 21 * U, ImRGBA(255, 255, 255, 230), 1, 1, True, 0.4);
          end;
        if F.Title <> '' then
            S.Text(F.Title, W * 0.5, H - M * 0.75, 16 * U, ImRGBA(255, 255, 255, 180), 1, 1);
      end;

    6: { hd-feature: three numbered cards }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
        SoftCircle(S, W * 0.50, H * 0.95, W * 0.34, P.Accent1, 0.10);
        ExtraHeader(S, F, P, M, M * 0.8, W * 0.72, 16 * U, 42 * U, 26 * U, 18 * U, Y);
        PY := Y + 28 * U;
        if PY < H * 0.33 then PY := H * 0.33;
        CH := H - M - 42 * U - PY;
        if CH < H * 0.35 then CH := H * 0.35;
        CW := (W - M * 2 - Gap * 2) / 3;
        for I := 0 to 2 do
          begin
            T := ExtraRow(Items, I, Format('%.2d|Core feature|Describe the value of this feature.', [I + 1]));
            C := ExtraCells(T);
            PX := M + I * (CW + Gap);
            ExtraPanel(S, PX, PY, CW, CH, 22 * U, P, 0.72);
            S.RoundRect(PX + 26 * U, PY + 28 * U, 8 * U, 48 * U, 4 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
            S.Text(ExtraCell(C, 0, Format('%.2d', [I + 1])), PX + 46 * U, PY + 24 * U, 56 * U, P.Accent1, 0.95, 0, True, 0.2);
            Lbl := ExtraCell(C, 1, Format('Feature %d', [I + 1]));
            SZ := S.FitLineSize(Lbl, CW - 52 * U, 27 * U, 18 * U);
            S.Text(Lbl, PX + 26 * U, PY + 104 * U, SZ, P.TextC, 1, 0);
            S.Line(PX + 26 * U, PY + 146 * U, PX + CW - 26 * U, PY + 146 * U,
              ImWithAlpha(P.Accent1, 0.35), 1.4 * U, 1);
            S.DrawTextBlock(ExtraCell(C, 2, 'Describe the value of this feature.'), PX + 26 * U, PY + 166 * U,
              CW - 52 * U, 18 * U, 29 * U, P.SubC, 0, 0.95);
            S.Line(PX + 26 * U, PY + CH - 30 * U, PX + CW - 26 * U, PY + CH - 30 * U,
              ImWithAlpha(P.Accent1, 0.55), 2 * U, 1);
          end;
        FootBar(S, F, M, H - M - 14 * U, W - M * 2, 16 * U, P.SubC, ImWithAlpha(P.TextC, 0.18));
      end;

    7: { hd-cta closing page }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.5, H * 0.42, W * 0.34, P.Accent1, 0.18);
        SoftCircle(S, W * 0.5, H * 0.42, W * 0.22, P.Accent2, 0.14);
        S.Rings(W * 0.5, H * 0.42, W * 0.14, W * 0.055, 5, ImWithAlpha(P.TextC, 0.10), 1.5 * U, 1);
        S.Grid(0, 0, W, H, 72 * U, ImWithAlpha(P.TextC, 0.04), 1, 1);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M, UpperCase(F.Tag), 17 * U, P.Accent1, P.Bg1, 1, PW2, PH2);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.28, 108 * U, 52 * U);
        BlockH := S.DrawTextBlock(F.Title, W * 0.5, H * 0.30, W * 0.72, SZ, SZ * 1.14, P.TextC, 1, 1, True, 0.3);
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, W * 0.5, H * 0.30 + BlockH + 18 * U, W * 0.60, 22 * U, 34 * U, P.SubC, 1, 0.95);
        if F.Footer <> '' then
            Pill(S, W * 0.5, H * 0.72, F.Footer, 21 * U, P.Accent1, P.Accent2, 1, PW2, PH2);
        if F.Author <> '' then
            S.Text(F.Author, W * 0.5, H * 0.72 + PH2 + 22 * U, 18 * U, P.SubC, 1, 1);
        S.RoundRect(W * 0.5 - 34 * U, H - M * 0.9, 68 * U, 4 * U, 2 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
      end;
  end;
end;