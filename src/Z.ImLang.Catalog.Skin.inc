{ Z.ImLang.Catalog.Skin.inc — v1.8 decorative skin styles (6 styles, 1600x900 default). }
procedure StyleSkinLayout(S: TImSurface; const F: TImCardFields; const P: TImPalette; Kind: Integer);
var
  W, H, U, M, Y, Gap, PX, PY, PW, PH, SZ, TY, TW, MX, BlockH: Single;
  I, N: Integer;
  Items: TImStringArray;
  Txt, SubTxt, Black, White: TImRGBA;
  PW2, PH2: Single;
begin
  W := S.W;
  H := S.H;
  U := ScaledU(S);
  M := W * 0.055;
  Gap := 14 * U;
  Black := ImRGBA(0, 0, 0, 255);
  White := ImRGBA(255, 255, 255, 255);
  Txt := P.TextC;
  SubTxt := P.SubC;
  Items := BodyItems(F.Body);
  N := Length(Items);

  case Kind of
    0: { skin-neon }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 140, 1, 0);
        S.Grid(0, 0, W, H, 54 * U, ImWithAlpha(P.Accent2, 0.08), 1, 1);
        SoftCircle(S, W * 0.15, H * 0.20, W * 0.30, P.Accent1, 0.14);
        SoftCircle(S, W * 0.86, H * 0.80, W * 0.26, P.Accent2, 0.14);
        { layered neon frame }
        PX := M * 0.45;
        PY := M * 0.45;
        PW := W - PX * 2;
        PH := H - PY * 2;
        S.StrokeRoundRect(PX, PY, PW, PH, 22 * U, P.Accent1, 6 * U, 0.24);
        S.StrokeRoundRect(PX, PY, PW, PH, 22 * U, P.Accent1, 2.5 * U, 0.95);
        S.StrokeRoundRect(PX + 8 * U, PY + 8 * U, PW - 16 * U, PH - 16 * U, 16 * U, P.Accent2, 1.2 * U, 0.65);
        S.Line(M + 24 * U, M * 0.75, M + 150 * U, M * 0.75, P.Accent1, 2.5 * U, 1);
        S.Line(W - M - 150 * U, H - M * 0.75, W - M - 24 * U, H - M * 0.75, P.Accent2, 2.5 * U, 1);
        if F.Number <> '' then
            S.Text(F.Number, W - M, H * 0.66, 132 * U, P.Accent1, 0.15, 2, True, 0);
        ExtraTag(S, F.Tag, M + 24 * U, M + 22 * U, 16 * U, P, PW2, PH2);
        TY := M + 58 * U + PH2;
        SZ := S.FitBlockSize(F.Title, W * 0.68, H * 0.28, 76 * U, 40 * U);
        BlockH := S.DrawTextBlock(F.Title, M + 24 * U, TY, W * 0.68, SZ, SZ * 1.12, Txt, 0, 1, True, 0.5);
        S.Text(F.Title, M + 26 * U, TY + 3 * U, SZ, P.Accent2, 0.18, 0);
        TY := TY + BlockH + 14 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, M + 24 * U, TY, W * 0.68, 21 * U, 30 * U, P.Accent2, 0, 0.95);
            TY := TY + BlockH + 18 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 34 * U > H - M - 60 * U then Break;
            S.RoundRect(M + 24 * U, TY + 8 * U, 12 * U, 4 * U, 2 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
            S.Text(Items[I], M + 48 * U, TY, 18 * U, Txt, 0.95, 0);
            TY := TY + 32 * U;
          end;
        FootBar(S, F, M + 24 * U, H - M - 22 * U, W - M * 2 - 48 * U, 15 * U, SubTxt, ImWithAlpha(P.Accent1, 0.35));
      end;

    1: { skin-glass }
      begin
        if (F.Image <> '') and FileExists(ImResolvePath(F.Image)) then
          begin
            PaintPhoto(S, F.Image, 0, 0, W, H, 0, P, ImImageFxInit, ibmNormal, 1, 0);
            S.RoundRect(0, 0, W, H, 0, Black, Black, True, 0, 0.35, 0);
          end
        else
          begin
            S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
            SoftCircle(S, W * 0.18, H * 0.18, W * 0.32, P.Accent1, 0.35);
            SoftCircle(S, W * 0.84, H * 0.82, W * 0.30, P.Accent2, 0.30);
            SoftCircle(S, W * 0.65, H * 0.12, W * 0.20, P.Accent1, 0.20);
          end;
        PX := W * 0.09;
        PY := H * 0.11;
        PW := W * 0.82;
        PH := H * 0.78;
        S.RoundRect(PX, PY + 16 * U, PW, PH, 30 * U, Black, Black, False, 0, 0.20, 0);
        S.RoundRect(PX, PY, PW, PH, 30 * U, ImWithAlpha(P.CardC, 0.74), ImWithAlpha(P.CardC, 0.48), True, 145, 1, 0);
        S.StrokeRoundRect(PX, PY, PW, PH, 30 * U, ImWithAlpha(White, 0.42), 1.8 * U, 1);
        S.Line(PX + 30 * U, PY + 1.5 * U, PX + PW - 30 * U, PY + 1.5 * U, ImWithAlpha(White, 0.55), 1.4 * U, 1);
        S.RoundRect(PX + 34 * U, PY + 34 * U, 6 * U, 46 * U, 3 * U, P.Accent1, P.Accent2, True, 90, 1, 0);
        ExtraTag(S, F.Tag, PX + 56 * U, PY + 34 * U, 15 * U, P, PW2, PH2);
        TY := PY + 92 * U;
        SZ := S.FitBlockSize(F.Title, PW - 110 * U, H * 0.20, 62 * U, 34 * U);
        BlockH := S.DrawTextBlock(F.Title, PX + 56 * U, TY, PW - 110 * U, SZ, SZ * 1.14, Txt, 0, 1, True, 0.35);
        TY := TY + BlockH + 12 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, PX + 56 * U, TY, PW - 110 * U, 20 * U, 32 * U, SubTxt, 0, 0.96);
            TY := TY + BlockH + 20 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 34 * U > PY + PH - 56 * U then Break;
            S.Ellipse(PX + 64 * U, TY + 11 * U, 4 * U, 4 * U, P.Accent1, P.Accent2, True, 1);
            S.Text(Items[I], PX + 82 * U, TY, 18 * U, Txt, 0.95, 0);
            TY := TY + 32 * U;
          end;
        FootBar(S, F, PX + 56 * U, PY + PH - 36 * U, PW - 112 * U, 15 * U, SubTxt, ImWithAlpha(White, 0.25));
      end;

    2: { skin-paper }
      begin
        S.Clear(P.Bg2);
        S.Grid(0, 0, W, H, 32 * U, ImWithAlpha(P.TextC, 0.035), 1, 1);
        PX := W * 0.08;
        PY := H * 0.11;
        PW := W * 0.80;
        PH := H * 0.78;
        S.RoundRect(PX + 26 * U, PY + 12 * U, PW, PH, 8 * U, Black, Black, False, 0, 0.20, 0);
        S.RoundRect(PX + 22 * U, PY + 20 * U, PW, PH, 8 * U, ImWithAlpha(P.CardC, 0.78), ImWithAlpha(P.CardC, 0.60), True, 150, 1, 0);
        S.StrokeRoundRect(PX + 22 * U, PY + 20 * U, PW, PH, 8 * U, ImWithAlpha(P.StrokeC, 0.8), 1.2 * U, 1);
        S.RoundRect(PX + 10 * U, PY + 10 * U, PW, PH, 8 * U, ImWithAlpha(P.CardC, 0.9), ImWithAlpha(P.CardC, 0.75), True, 150, 1, 0);
        S.StrokeRoundRect(PX + 10 * U, PY + 10 * U, PW, PH, 8 * U, ImWithAlpha(P.StrokeC, 0.9), 1.4 * U, 1);
        S.RoundRect(PX, PY + 8 * U, PW, PH, 8 * U, Black, Black, False, 0, 0.20, 0);
        S.RoundRect(PX, PY, PW, PH, 8 * U, P.CardC, ImWithAlpha(P.CardC, 0.92), True, 150, 1, 0);
        S.StrokeRoundRect(PX, PY, PW, PH, 8 * U, ImWithAlpha(P.StrokeC, 1), 1.6 * U, 1);
        { washi tape strip }
        S.RoundRect(W * 0.5 - 88 * U, PY - 14 * U, 176 * U, 28 * U, 3 * U, P.Accent1, P.Accent2, True, 0, 0.82, 5);
        S.Text('NOTE / Z.ImLang', PX + 50 * U, PY + 44 * U, 13 * U, P.Accent1, 1, 0);
        S.Line(PX + 50 * U, PY + 68 * U, PX + PW - 50 * U, PY + 68 * U, ImWithAlpha(P.StrokeC, 0.9), 1.4 * U, 1);
        ExtraTag(S, F.Tag, PX + 50 * U, PY + 86 * U, 14 * U, P, PW2, PH2);
        TY := PY + 86 * U + PH2 + 18 * U;
        SZ := S.FitBlockSize(F.Title, PW - 100 * U, H * 0.20, 58 * U, 32 * U);
        BlockH := S.DrawTextBlock(F.Title, PX + 50 * U, TY, PW - 100 * U, SZ, SZ * 1.14, Txt, 0, 1, True, 0.16);
        TY := TY + BlockH + 12 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, PX + 50 * U, TY, PW - 100 * U, 20 * U, 32 * U, SubTxt, 0, 0.96);
            TY := TY + BlockH + 20 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 4 then Break;
            if TY + 34 * U > PY + PH - 58 * U then Break;
            S.Text('—', PX + 50 * U, TY, 17 * U, P.Accent1, 1, 0);
            S.Text(Items[I], PX + 78 * U, TY, 18 * U, Txt, 0.95, 0);
            TY := TY + 32 * U;
          end;
        if F.Author <> '' then
            S.Text(F.Author, PX + PW - 50 * U, PY + PH - 50 * U, 18 * U, P.Accent1, 1, 2);
        if F.Footer <> '' then
            S.Text(F.Footer, PX + 50 * U, PY + PH - 50 * U, 14 * U, P.MutedC, 1, 0);
      end;

    3: { skin-brutal }
      begin
        S.Clear(P.Bg1);
        S.RoundRect(W * 0.70, 0, W * 0.30, H * 0.50, 0, P.Accent1, P.Accent2, True, 135, 1, 0);
        S.RoundRect(W * 0.64, H * 0.62, W * 0.36, H * 0.12, 0, P.Accent2, P.Accent1, True, 0, 0.9, 0);
        S.RoundRect(0, H * 0.92, W, H * 0.08, 0, P.Accent1, P.Accent1, False, 0, 1, 0);
        PX := M * 0.5;
        PY := M * 0.5;
        PW := W - PX * 2;
        PH := H - PY * 2;
        S.StrokeRoundRect(PX, PY, PW, PH, 0, Txt, 6 * U, 1);
        if F.Number <> '' then
          begin
            SZ := S.FitLineSize(F.Number, W * 0.24, 140 * U, 64 * U);
            S.Text(F.Number, W * 0.85, H * 0.11, SZ, P.Bg1, 1, 1, True, 0.2);
          end
        else
            S.Text('Z', W * 0.85, H * 0.11, 140 * U, P.Bg1, 1, 1, True, 0.2);
        ExtraTag(S, F.Tag, M + 26 * U, M + 28 * U, 16 * U, P, PW2, PH2);
        SZ := S.FitBlockSize(F.Title, W * 0.68, H * 0.30, 88 * U, 44 * U);
        TY := M + 74 * U + PH2;
        BlockH := S.DrawTextBlock(F.Title, M + 26 * U, TY, W * 0.68, SZ, SZ * 1.08, Txt, 0, 1, True, 0.15);
        TY := TY + BlockH + 16 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, M + 26 * U, TY, W * 0.58, 21 * U, 32 * U, SubTxt, 0, 0.98);
            TY := TY + BlockH + 20 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 3 then Break;
            if TY + 34 * U > H * 0.90 then Break;
            S.RoundRect(M + 26 * U, TY + 8 * U, 20 * U, 6 * U, 0, P.Accent1, P.Accent1, False, 0, 1, 0);
            S.Text(Items[I], M + 58 * U, TY, 19 * U, Txt, 1, 0);
            TY := TY + 32 * U;
          end;
        FootBar(S, F, M + 26 * U, H - M * 1.45, W - M * 2 - 52 * U, 15 * U, SubTxt, ImWithAlpha(Txt, 0.3));
      end;

    4: { skin-mesh }
      begin
        S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 135, 1, 0);
        SoftCircle(S, W * 0.12, H * 0.18, W * 0.40, P.Accent1, 0.42);
        SoftCircle(S, W * 0.88, H * 0.15, W * 0.34, P.Accent2, 0.36);
        SoftCircle(S, W * 0.22, H * 0.88, W * 0.36, P.Accent2, 0.30);
        SoftCircle(S, W * 0.86, H * 0.86, W * 0.38, P.Accent1, 0.34);
        S.Rings(W * 0.5, H * 0.5, W * 0.24, W * 0.06, 4, ImWithAlpha(Txt, 0.09), 1.4 * U, 1);
        S.Noise(6, 42);
        S.RoundRect(M, M, W - M * 2, H - M * 2, 26 * U, ImWithAlpha(P.Bg1, 0.34),
          ImWithAlpha(P.Bg2, 0.42), True, 145, 1, 0);
        S.StrokeRoundRect(M, M, W - M * 2, H - M * 2, 26 * U, ImWithAlpha(Txt, 0.22), 1.4 * U, 1);
        if F.Tag <> '' then
            Pill(S, W * 0.5, M + 34 * U, UpperCase(F.Tag), 16 * U, P.Accent1, P.Bg1, 1, PW2, PH2);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.24, 78 * U, 42 * U);
        TY := M + 88 * U;
        BlockH := S.DrawTextBlock(F.Title, W * 0.5, TY, W * 0.72, SZ, SZ * 1.12, Txt, 1, 1, True, 0.35);
        TY := TY + BlockH + 14 * U;
        if F.Subtitle <> '' then
          begin
            BlockH := S.DrawTextBlock(F.Subtitle, W * 0.5, TY, W * 0.64, 21 * U, 33 * U, SubTxt, 1, 0.95);
            TY := TY + BlockH + 22 * U;
          end;
        for I := 0 to N - 1 do
          begin
            if I >= 3 then Break;
            if TY + 32 * U > H - M - 70 * U then Break;
            S.Text('•  ' + Items[I], W * 0.5, TY, 18 * U, Txt, 0.95, 1);
            TY := TY + 31 * U;
          end;
        FootBar(S, F, M + 42 * U, H - M - 26 * U, W - M * 2 - 84 * U, 15 * U, SubTxt,
          ImWithAlpha(Txt, 0.22));
      end;

    5: { skin-cinema }
      begin
        if (F.Image <> '') and FileExists(ImResolvePath(F.Image)) then
          begin
            PaintPhoto(S, F.Image, 0, 0, W, H, 0, P, ImImageFxInit, ibmNormal, 1, 0);
            S.RoundRect(0, 0, W, H, 0, Black, Black, True, 0, 0.25, 0);
            ScrimBottom(S, W, H, Black, 0.42, 0.92);
          end
        else
          begin
            S.RoundRect(0, 0, W, H, 0, P.Bg1, P.Bg2, True, 145, 1, 0);
            SoftCircle(S, W * 0.5, H * 0.44, W * 0.34, P.Accent1, 0.20);
            S.Rings(W * 0.5, H * 0.44, W * 0.16, W * 0.06, 4, ImWithAlpha(Txt, 0.09), 1.4 * U, 1);
          end;
        { letterbox bars }
        S.RoundRect(0, 0, W, H * 0.105, 0, Black, Black, False, 0, 1, 0);
        S.RoundRect(0, H * 0.895, W, H * 0.105, 0, Black, Black, False, 0, 1, 0);
        S.Line(0, H * 0.105, W, H * 0.105, ImWithAlpha(White, 0.25), 1 * U, 1);
        S.Line(0, H * 0.895, W, H * 0.895, ImWithAlpha(White, 0.25), 1 * U, 1);
        S.RoundRect(M, H * 0.105 + 2 * U, 84 * U, 3 * U, 1.5 * U, P.Accent1, P.Accent2, True, 0, 1, 0);
        ExtraTag(S, F.Tag, M, H * 0.105 + 26 * U, 15 * U, P, PW2, PH2);
        if F.Date <> '' then
            S.Text(F.Date, W - M, H * 0.105 + 30 * U, 15 * U, ImWithAlpha(White, 0.8), 1, 2);
        SZ := S.FitBlockSize(F.Title, W * 0.72, H * 0.22, 74 * U, 38 * U);
        BlockH := S.DrawTextBlock(F.Title, M, H * 0.58, W * 0.72, SZ, SZ * 1.12, White, 0, 1, True, 0.55);
        TY := H * 0.58 + BlockH + 14 * U;
        if F.Subtitle <> '' then
            S.DrawTextBlock(F.Subtitle, M, TY, W * 0.64, 20 * U, 32 * U, ImWithAlpha(White, 0.88), 0, 0.95);
        if F.Author <> '' then
            S.Text(F.Author, M, H * 0.86, 18 * U, ImWithAlpha(White, 0.9), 1, 0);
        if F.Footer <> '' then
            S.Text(F.Footer, W - M, H * 0.86, 16 * U, ImWithAlpha(White, 0.75), 1, 2);
      end;
  end;
end;