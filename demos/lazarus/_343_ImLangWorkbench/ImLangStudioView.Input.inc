{
  ImLangStudioView.Input.inc - pointer, wheel, keyboard and text input routing.
}

procedure TImLangStudioView.DoMouseDown(const P: TUIPointerEvent; var Handled: Boolean);
var
  I, Idx, Row, Col, Ln, NewPos, RowH: Integer;
  R: TUIRect;
  X, Y, ListTop, CellW, Stride, ThumbTop: TDEFloat;
  S: string;
  C2: TImRGBA;
begin
  Handled := True;
  FMouseX := P.X;
  FMouseY := P.Y;
  UpdateLayout;
  RefreshChips;

  { ---- modal dialogs ---- }
  if FModal = smColor then
  begin
    if not UIContains(RModal, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RColorClose, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RColorCancel, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RColorApply, P.X, P.Y) then
    begin
      ApplyColorPick;
      Exit;
    end;
    for I := 0 to 19 do
      if UIContains(RColorPresets[I], P.X, P.Y) then
      begin
        if ImHex(FmtPresets[I], C2) then
        begin
          SetPickFromRgba(C2);
          FColorHexFocus := False;
          if Scene <> nil then
              Repaint;
        end;
        Exit;
      end;
    if UIContains(RColorOld, P.X, P.Y) then
    begin
      SetPickFromRgba(FPickOld);
      FColorHexFocus := False;
      if Scene <> nil then
          Repaint;
      Exit;
    end;
    if UIContains(RColorHex, P.X, P.Y) then
    begin
      FColorHexFocus := True;
      FColorHexBad := False;
      if Scene <> nil then
          Repaint;
      Exit;
    end;
    FColorHexFocus := False;
    if UIContains(RColorSV, P.X, P.Y) then
    begin
      FDrag := drSV;
      PickFromSV(P.X, P.Y);
      if Scene <> nil then
          Repaint;
      Exit;
    end;
    if UIContains(RColorHue, P.X, P.Y) then
    begin
      FDrag := drHue;
      PickFromHue(P.X);
      if Scene <> nil then
          Repaint;
      Exit;
    end;
    if UIContains(RColorAlpha, P.X, P.Y) then
    begin
      FDrag := drAlpha;
      PickFromAlpha(P.X);
      if Scene <> nil then
          Repaint;
      Exit;
    end;
    Exit;
  end;

  if FModal = smLearn then
  begin
    if not UIContains(RLearnModal, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RLearnClose, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RLearnUse, P.X, P.Y) then
    begin
      Idx := ExampleDocMap[FLearnIndex];
      CloseModal;
      LoadExample(Idx);
      Exit;
    end;
    for I := 0 to High(WbDocs) + 1 do
    begin
      R := UIRectWH(RX0(RLearnModal) + 12, RY0(RLearnModal) + 76 + I * 40, 200, 34);
      if UIContains(R, P.X, P.Y) then
      begin
        FLearnIndex := I;
        FLearnScroll := 0;
        FLearnDirty := True;
        if Scene <> nil then
            Repaint;
        Exit;
      end;
    end;
    Exit;
  end;

  if FModal = smHelp then
  begin
    if (not UIContains(RHelpModal, P.X, P.Y)) or
       UIContains(RHelpClose, P.X, P.Y) then
        CloseModal;
    Exit;
  end;

  if FModal = smDiags then
  begin
    if (not UIContains(RDiagsModal, P.X, P.Y)) or
       UIContains(RDiagsClose, P.X, P.Y) then
        CloseModal;
    Exit;
  end;

  if FModal = smStyleForm then
  begin
    if not UIContains(RStyleModal, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RStyleClose, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RStyleInsert, P.X, P.Y) then
    begin
      InsertStyleForm;
      Exit;
    end;
    if UIContains(RStyleReset, P.X, P.Y) then
    begin
      for I := 0 to High(FStyleFieldNames) do
        begin
          FStyleFieldVals[I] := StudioDefaultField(FStyleFieldNames[I],
            ImCardStyleName(FStyleFormIdx), FDataDir);
          if (FStyleFieldNames[I] = 'theme') and
             (FStyleFormTemplate >= 0) and (FStyleFormTemplate < ImTemplateCount) then
              FStyleFieldVals[I] := ImTemplateTheme(FStyleFormTemplate);
        end;
      if FStyleFocusField >= Length(FStyleFieldNames) then
          FStyleFocusField := Length(FStyleFieldNames) - 1;
      if Scene <> nil then Repaint;
      Exit;
    end;
    for I := 0 to High(FSFFieldRects) do
      if UIContains(FSFFieldRects[I], P.X, P.Y) then
      begin
        FStyleFocusField := I;
        FDrag := drNone;
        if Scene <> nil then Repaint;
        Exit;
      end;
    Exit;
  end;

  if FModal = smAuto then
  begin
    if not UIContains(RAutoModal, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RAutoClose, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RAutoDir, P.X, P.Y) then
    begin
      AutoBrowseDir;
      Exit;
    end;
    if UIContains(RAutoFile, P.X, P.Y) then
    begin
      AutoBrowseFile;
      Exit;
    end;
    if UIContains(RAutoRun, P.X, P.Y) then
    begin
      AutoRunMatching;
      Exit;
    end;
    if UIContains(RAutoInsert, P.X, P.Y) then
    begin
      AutoInsertResult;
      Exit;
    end;
    if UIContains(RAutoPath, P.X, P.Y) then
    begin
      FAutoFocus := 0;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if UIContains(RAutoText, P.X, P.Y) then
    begin
      FAutoFocus := 1;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if UIContains(RAutoIntent, P.X, P.Y) then
    begin
      FAutoFocus := 2;
      if Scene <> nil then Repaint;
      Exit;
    end;
    Exit;
  end;

  if FModal = smAI then
  begin
    if not UIContains(RAIModal, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RAIClose, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RAISD, P.X, P.Y) then
    begin
      AIModalAction(False);
      Exit;
    end;
    if UIContains(RAICompose, P.X, P.Y) then
    begin
      AIModalAction(True);
      Exit;
    end;
    if UIContains(RAIPrompt, P.X, P.Y) then
    begin
      FAIStatus := '输入完成后按 Enter 插入 sd_image，或 Ctrl+Enter 让 LLM 编排';
      FAIOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
    Exit;
  end;

  if FModal = smFont then
  begin
    if not UIContains(RFontModal, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RFontClose, P.X, P.Y) then
    begin
      CloseModal;
      Exit;
    end;
    if UIContains(RFontTabLib, P.X, P.Y) then
    begin
      FFontTab := 0;
      FFontSearch := '';
      RefreshFontRows(False);
      FFontScroll := 0;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if UIContains(RFontTabGen, P.X, P.Y) then
    begin
      FFontTab := 1;
      FFontSearch := '';
      if not FFontSystemLoaded then LoadSystemFonts;
      RefreshFontRows(False);
      FFontScroll := 0;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if (FFontSearch <> '') and UIContains(RFontSearchClear, P.X, P.Y) then
    begin
      FFontSearch := '';
      RefreshFontRows(False);
      FFontScroll := 0;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if UIContains(RFontRescan, P.X, P.Y) then
    begin
      if FFontTab = 0 then
          ScanFontLibrary('')
      else
      begin
        LoadSystemFonts;
        RefreshFontRows(True);
      end;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if FFontTab = 0 then
    begin
      for I := 0 to 3 do
        if UIContains(RFontAliasBtn[I], P.X, P.Y) then
        begin
          FFontAlias := FontAliasNames[I];
          if Scene <> nil then Repaint;
          Exit;
        end;
    end
    else
    begin
      for I := 0 to 5 do
        if UIContains(RFontPresetBtn[I], P.X, P.Y) then
        begin
          FFontPresetId := FontPresetIds[I];
          if Scene <> nil then Repaint;
          Exit;
        end;
    end;
    if UIContains(RFontList, P.X, P.Y) then
    begin
      if FFontTab = 0 then RowH := 38 else RowH := 30;
      Row := FFontScroll + Floor((P.Y - (RY0(RFontList) + 3)) / RowH);
      if (Row >= 0) and (Row < Length(FFontRows)) then
      begin
        FFontRowSel := Row;
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    if UIContains(RFontPrimary, P.X, P.Y) then
    begin
      if FFontTab = 0 then
          ApplyLibraryFont
      else
          BuildSelectedFont;
      Exit;
    end;
    Exit;
  end;

  { ---- layout splitters (drag boundaries) ---- }
  if FLayoutMode <> 2 then
  begin
    if (P.Y >= ST_TOP_H) and (P.Y <= RH - ST_STATUS_H) and
       (Abs(P.X - RX0(RPreview)) <= 4) and (RX0(RPreview) > RX1(REditor) - 2) then
    begin
      FDrag := drSplitEditor;
      Exit;
    end;
  end
  else
  begin
    if (P.X >= RX0(REditor)) and (P.X <= RX1(REditor)) and
       (Abs(P.Y - RY0(RPreview)) <= 4) then
    begin
      FDrag := drSplitStack;
      Exit;
    end;
  end;
  if (FLayoutMode <> 3) and (P.Y >= ST_TOP_H) and (P.Y <= RH - ST_STATUS_H) and
     (Abs(P.X - RX0(RInspector)) <= 4) then
  begin
    FDrag := drSplitInspector;
    Exit;
  end;

  { ---- top bar ---- }
  if UIContains(RTopLayout, P.X, P.Y) then begin CycleLayout; Exit; end;
  if UIContains(RTopPopout, P.X, P.Y) then begin PopOutPreview; Exit; end;
  if UIContains(RTopFont, P.X, P.Y) then begin OpenFontModal; Exit; end;
  if UIContains(RTopAuto, P.X, P.Y) then begin OpenAutoModal; Exit; end;
  if UIContains(RTopAI, P.X, P.Y) then begin OpenAIModal(1); Exit; end;
  if UIContains(RTopSD, P.X, P.Y) then begin OpenAIModal(0); Exit; end;
  if UIContains(RTopRender, P.X, P.Y) then begin RenderNow(True); Exit; end;
  if UIContains(RTopLive, P.X, P.Y) then begin ToggleLive; Exit; end;
  if UIContains(RTopExport, P.X, P.Y) then begin DoExportCurrent; Exit; end;
  if UIContains(RTopExportAll, P.X, P.Y) then begin DoExportAllFormats; Exit; end;
  if UIContains(RTopHelp, P.X, P.Y) then begin OpenHelp; Exit; end;
  if UIContains(RTopOpen, P.X, P.Y) then begin DoOpenFile; Exit; end;
  if UIContains(RTopSave, P.X, P.Y) then begin DoSaveFile(P.Shift); Exit; end;
  if UIContains(RStatusMcp, P.X, P.Y) then
  begin
    if Assigned(McpToggle) then McpToggle(Self);
    Exit;
  end;
  if UIContains(RTopPanel, P.X, P.Y) then
  begin
    FPanelOpen := not FPanelOpen;
    UpdateLayout;
    if Scene <> nil then Repaint;
    Exit;
  end;

  { ---- activity rail ---- }
  if P.X < ST_RAIL_W then
  begin
    if UIContains(RRailHelp, P.X, P.Y) then
    begin
      OpenHelp;
      Exit;
    end;
    if P.Y >= ST_TOP_H + 12 then
    begin
      Idx := Floor((P.Y - (ST_TOP_H + 20)) / 64);
      if (Idx >= 0) and (Idx <= 4) and (P.Y < ST_TOP_H + 20 + Idx * 64 + 64) then
      begin
        if FLayoutMode = 3 then FLayoutMode := 0;
        case Idx of
          0: begin
            if (FPanel = spExamples) and FPanelOpen then FPanelOpen := False
            else begin FPanel := spExamples; FPanelOpen := True; end;
          end;
          1: begin
            OpenLearn(FLearnIndex);
            Exit;
          end;
          2: begin
            if (FPanel = spStyles) and FPanelOpen then FPanelOpen := False
            else begin FPanel := spStyles; FPanelOpen := True; SyncThumbs; end;
          end;
          3: begin
            if (FPanel = spEffects) and FPanelOpen then FPanelOpen := False
            else begin FPanel := spEffects; FPanelOpen := True; end;
          end;
          4: begin
            if (FPanel = spAbout) and FPanelOpen then FPanelOpen := False
            else begin FPanel := spAbout; FPanelOpen := True; end;
          end;
        end;
        UpdateLayout;
        if Scene <> nil then Repaint;
        Exit;
      end;
    end;
    Exit;
  end;

  { ---- library panel ---- }
  if FPanelOpen and UIContains(RLib, P.X, P.Y) then
  begin
    case FPanel of
      spExamples:
      begin
        if UIContains(RSearchBox, P.X, P.Y) then
        begin
          FSearchActive := True;
          FEditorFocused := False;
          if Scene <> nil then Repaint;
          Exit;
        end;
        if (FSearchText <> '') and UIContains(RSearchClear, P.X, P.Y) then
        begin
          FSearchText := '';
          FSearchActive := True;
          RefreshExampleFilter;
          FExampleScroll := 0;
          if Scene <> nil then Repaint;
          Exit;
        end;
        for I := 0 to High(FChipRects) do
          if UIContains(FChipRects[I], P.X, P.Y) then
          begin
            FCat := FChipLabels[I];
            RefreshExampleFilter;
            FExampleScroll := 0;
            FSearchActive := False;
            if Scene <> nil then Repaint;
            Exit;
          end;
        if P.Y >= ST_TOP_H + 172 then
        begin
          Row := Floor((P.Y - (ST_TOP_H + 172) + FExampleScroll) / 62);
          if (Row >= 0) and (Row <= High(FExampleFilter)) then
          begin
            LoadExample(FExampleFilter[Row]);
            Exit;
          end;
        end;
        Exit;
      end;
      spStyles:
      begin
        { style / template library mode tabs }
        for I := 0 to 1 do
          if UIContains(FStyleTabRects[I], P.X, P.Y) then
          begin
            FStyleMode := I;
            FStyleScroll := 0;
            FTemplateScroll := 0;
            UpdateLayout;
            RefreshStyleFilter;
            RefreshTemplateFilter;
            if Scene <> nil then Repaint;
            Exit;
          end;
        { category filter chips }
        for I := 0 to 7 do
          if UIContains(FStyleCatRects[I], P.X, P.Y) then
          begin
            case I of
              0: FStyleCatFilter := 'all';
              1: FStyleCatFilter := 'text';
              2: FStyleCatFilter := 'photo';
              3: FStyleCatFilter := 'layer';
              4: FStyleCatFilter := 'data';
              5: FStyleCatFilter := 'hd';
              6: FStyleCatFilter := 'story';
            else
              FStyleCatFilter := 'skin';
            end;
            FStyleScroll := 0;
            FTemplateScroll := 0;
            RefreshStyleFilter;
            RefreshTemplateFilter;
            if Scene <> nil then Repaint;
            Exit;
          end;
        { palette header paging arrows }
        if (FStyleMode = 0) and (P.Y >= ST_TOP_H + 54) and (P.Y <= ST_TOP_H + 78) then
        begin
          if (P.X >= ST_RAIL_W + ST_LIB_W - 54) and (P.X <= ST_RAIL_W + ST_LIB_W - 34) then
          begin
            if FPalettePage > 0 then Dec(FPalettePage);
            if Scene <> nil then Repaint;
            Exit;
          end;
          if (P.X >= ST_RAIL_W + ST_LIB_W - 32) and (P.X <= ST_RAIL_W + ST_LIB_W - 12) then
          begin
            Inc(FPalettePage);
            if Scene <> nil then Repaint;
            Exit;
          end;
        end;
        X := P.X - (ST_RAIL_W + 12);
        Y := P.Y - (ST_TOP_H + 80);
        if (FStyleMode = 0) and (X >= 0) and (Y >= 0) and (Y <= 64) then
        begin
          Col := Floor(X / 50);
          Row := Floor(Y / 35);
          if (Col >= 0) and (Col < 5) and (Row >= 0) and (Row <= 1) then
          begin
            Idx := FPalettePage * 10 + Row * 5 + Col;
            if (Idx <= High(FPaletteNames)) and ((X - Col * 50) <= 44) and
               ((Y - Row * 35) <= 29) then
            begin
              FPaletteIndex := Idx;
              if Scene <> nil then Repaint;
              Exit;
            end;
          end;
        end;
        if FStyleMode = 1 then
        begin
          ListTop := ST_TOP_H + 128;
          if P.Y >= ListTop then
          begin
            Row := Floor((P.Y - ListTop + FTemplateScroll) / 62);
            if (Row >= 0) and (Row < Length(FTemplateVisible)) then
            begin
              Idx := FTemplateVisible[Row];
              if (Idx < Length(FTemplateRects)) and UIContains(FTemplateRects[Idx], P.X, P.Y) then
              begin
                OpenTemplateForm(Idx);
                Exit;
              end;
            end;
          end;
        end
        else
        begin
          ListTop := ST_TOP_H + 256;
          CellW := (ST_LIB_W - 24 - 8) / 2;
          Stride := CellW * 9 / 16 + 24 + 8;
          if P.Y >= ListTop then
          begin
            Col := Floor((P.X - (ST_RAIL_W + 12)) / (CellW + 8));
            Row := Floor((P.Y - ListTop + FStyleScroll) / Stride);
            if (Col >= 0) and (Col < 2) and (Row >= 0) then
            begin
              Idx := Row * 2 + Col;
              if Idx < Length(FStyleVisible) then
              begin
                Idx := FStyleVisible[Idx];
                if (Idx < Length(FStyleRects)) and UIContains(FStyleRects[Idx], P.X, P.Y) then
                begin
                  OpenStyleForm(Idx);
                  Exit;
                end;
              end;
            end;
          end;
        end;
        Exit;
      end;
      spEffects:
      begin
        for I := 0 to High(FEffectRects) do
          if UIContains(FEffectRects[I], P.X, P.Y) then
          begin
            AppendScriptSnippet(WB_EffectCode[I], WB_EffectTitle[I]);
            Exit;
          end;
        Exit;
      end;
      spAbout:
        Exit;
    end;
  end;

  { ---- editor ---- }
  if UIContains(RDiagBar, P.X, P.Y) then
  begin
    OpenDiags;
    Exit;
  end;
  if (P.X >= RX0(REditor)) and (P.X <= RX1(REditor)) and
     (P.Y >= RY0(REditorTabBar)) and (P.Y < RY0(RDiagBar)) then
  begin
    FEditorFocused := True;
    FSearchActive := False;
    if P.Y >= RY0(REditorTabBar) + 36 then
    begin
      NewPos := EditorPointToPos(P.X, P.Y);
      SetCaret(NewPos, P.Shift);
      FDrag := drSelect;
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  { ---- preview ---- }
  if UIContains(RPrevToolbar, P.X, P.Y) then
  begin
    if UIContains(RPrevBtnMinus, P.X, P.Y) then begin ZoomStep(-1); Exit; end;
    if UIContains(RPrevBtnPlus, P.X, P.Y) then begin ZoomStep(1); Exit; end;
    if UIContains(RPrevBtnFit, P.X, P.Y) then begin FitPreview; if Scene <> nil then Repaint; Exit; end;
    if UIContains(RPrevBtn100, P.X, P.Y) then begin ZoomTo(1.0); Exit; end;
    if UIContains(RPrevBtnRulers, P.X, P.Y) then begin ToggleRulers; Exit; end;
    if UIContains(RPrevBtnGrid, P.X, P.Y) then begin ToggleGrid; Exit; end;
    if UIContains(RPrevBtnChecker, P.X, P.Y) then begin ToggleChecker; Exit; end;
    Exit;
  end;
  if UIContains(RCanvas, P.X, P.Y) then
  begin
    FEditorFocused := False;
    FSearchActive := False;
    if P.Button = pbLeft then
    begin
      FDrag := drPan;
      FPanStartX := P.X;
      FPanStartY := P.Y;
      FPanOriginX := FOriginX;
      FPanOriginY := FOriginY;
      FFitMode := False;
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  { ---- inspector ---- }
  if UIContains(RInspector, P.X, P.Y) then
  begin
    for I := 0 to 8 do
      if UIContains(RInspFmt[I], P.X, P.Y) then
      begin
        FFormatIndex := I;
        if Scene <> nil then Repaint;
        Exit;
      end;
    if UIContains(RInspQualityHit, P.X, P.Y) then
    begin
      if QualityEnabled then
      begin
        FDrag := drQuality;
        SetQualityFromX(P.X);
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    if UIContains(RInspSwatch, P.X, P.Y) or UIContains(RInspPick, P.X, P.Y) or
       UIContains(RInspMatteText, P.X, P.Y) then
    begin
      OpenColorPick;
      Exit;
    end;
    for I := 0 to 8 do
      if UIContains(RInspQuick[I], P.X, P.Y) then
      begin
        if I = 0 then FMatte := ImRGBA(255, 255, 255, 255)
        else if I = 1 then FMatte := ImRGBA(0, 0, 0, 255)
        else if I = 2 then FMatte := ImRGBA(15, 23, 42, 255)
        else if I = 3 then FMatte := ImRGBA(56, 189, 248, 255)
        else if I = 4 then FMatte := ImRGBA(79, 140, 255, 255)
        else if I = 5 then FMatte := ImRGBA(124, 92, 255, 255)
        else if I = 6 then FMatte := ImRGBA(16, 185, 129, 255)
        else if I = 7 then FMatte := ImRGBA(245, 158, 11, 255)
        else FMatte := ImRGBA(244, 63, 94, 255);
        AddToast('底色已更新', FormatHex(FMatte, False), 0);
        Exit;
      end;
    if UIContains(RInspExport, P.X, P.Y) then begin DoExportCurrent; Exit; end;
    if UIContains(RInspExportAll, P.X, P.Y) then begin DoExportAllFormats; Exit; end;
    for I := 0 to 3 do
      if UIContains(RInspToggles[I], P.X, P.Y) then
      begin
        case I of
          0: ToggleRulers;
          1: ToggleGrid;
          2: ToggleChecker;
          3: begin FitPreview; if Scene <> nil then Repaint; end;
        end;
        Exit;
      end;
    for I := 0 to 3 do
      if UIContains(RInspZoom[I], P.X, P.Y) then
      begin
        case I of
          0: ZoomTo(0.5);
          1: ZoomTo(1.0);
          2: ZoomTo(2.0);
          3: begin FitPreview; if Scene <> nil then Repaint; end;
        end;
        Exit;
      end;
    Exit;
  end;

  { click on empty chrome }
  FDrag := drNone;
  FEditorFocused := False;
  FSearchActive := False;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.DoMouseMove(const P: TUIPointerEvent; var Handled: Boolean);
var
  Pos: Integer;
begin
  FMouseX := P.X;
  FMouseY := P.Y;
  Handled := True;
  if FDrag = drSelect then
  begin
    Pos := EditorPointToPos(P.X, P.Y);
    SetCaret(Pos, FSelAnchor >= 0);
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  if FDrag = drPan then
  begin
    FOriginX := FPanOriginX + (P.X - FPanStartX);
    FOriginY := FPanOriginY + (P.Y - FPanStartY);
    FFitMode := False;
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  if FDrag = drQuality then
  begin
    SetQualityFromX(P.X);
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  if FDrag = drSV then
  begin
    PickFromSV(P.X, P.Y);
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  if FDrag = drHue then
  begin
    PickFromHue(P.X);
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  if FDrag = drAlpha then
  begin
    PickFromAlpha(P.X);
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  if FDrag = drSplitEditor then
  begin
    if RX0(RInspector) > RX0(REditor) + 10 then
        FEditorRatio := EnsureRange((P.X - RX0(REditor)) / (RX0(RInspector) - RX0(REditor)), 0.22, 0.72);
    FNeedFit := True;
    FFitMode := True;
    UpdateLayout;
    if Scene <> nil then Repaint;
    Exit;
  end;
  if FDrag = drSplitInspector then
  begin
    FInspW := EnsureRange(RW - P.X, 260, 360);
    FNeedFit := True;
    FFitMode := True;
    UpdateLayout;
    if Scene <> nil then Repaint;
    Exit;
  end;
  if FDrag = drSplitStack then
  begin
    if (RH - ST_STATUS_H - ST_TOP_H) > 10 then
        FStackRatio := EnsureRange((P.Y - ST_TOP_H) / (RH - ST_STATUS_H - ST_TOP_H), 0.22, 0.72);
    FNeedFit := True;
    FFitMode := True;
    UpdateLayout;
    if Scene <> nil then Repaint;
    Exit;
  end;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.DoMouseUp(const P: TUIPointerEvent; var Handled: Boolean);
begin
  Handled := True;
  FMouseX := P.X;
  FMouseY := P.Y;
  FDrag := drNone;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.DoMouseWheel(const P: TUIPointerEvent; var Handled: Boolean);
var
  Steps, Vis, MaxScroll, RowH: Integer;
  F: Double;
  TextH: TDEFloat;
begin
  Handled := True;
  UpdateLayout;
  Steps := P.Wheel div 120;
  if Steps = 0 then
  begin
    if P.Wheel > 0 then Steps := 1 else if P.Wheel < 0 then Steps := -1;
  end;
  if FModal <> smNone then
  begin
    if FModal = smLearn then
    begin
      FLearnScroll := FLearnScroll - Steps * 54;
      MaxScroll := Round(Max(0.0, FLearnTotalH - RHei(RLearnBody) + 4));
      FLearnScroll := EnsureRange(FLearnScroll, 0.0, MaxScroll);
      if Scene <> nil then Repaint;
    end
    else if FModal = smFont then
    begin
      if UIContains(RFontList, P.X, P.Y) then
      begin
        if FFontTab = 0 then RowH := 38 else RowH := 30;
        Vis := Max(1, Floor((RHei(RFontList) - 6) / RowH));
        FFontScroll := EnsureRange(FFontScroll - Steps * 3, 0,
          Max(0, Length(FFontRows) - Vis));
        FFontRowSel := EnsureRange(FFontRowSel, 0, Max(0, Length(FFontRows) - 1));
        if Scene <> nil then Repaint;
      end;
    end;
    Exit;
  end;
  if FPanelOpen and UIContains(RLib, P.X, P.Y) then
  begin
    if FPanel = spExamples then
    begin
      FExampleScroll := FExampleScroll - Steps * 64;
      ClampScrolls;
    end
    else if FPanel = spStyles then
    begin
      if FStyleMode = 1 then
          FTemplateScroll := FTemplateScroll - Steps * 124
      else
          FStyleScroll := FStyleScroll - Steps * 140;
      ClampScrolls;
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;
  if UIContains(REditor, P.X, P.Y) then
  begin
    TextH := FEditorTextBottom - FEditorTextTop;
    Vis := Max(1, Floor(TextH / FLineH));
    FEditorScroll := FEditorScroll - Steps * 3;
    MaxScroll := Max(0, FCodeLines.Count - Vis);
    FEditorScroll := EnsureRange(FEditorScroll, 0, MaxScroll);
    if Scene <> nil then Repaint;
    Exit;
  end;
  if UIContains(RInspector, P.X, P.Y) then
  begin
    FInspScroll := FInspScroll - Steps * 54;
    ClampScrolls;
    if Scene <> nil then Repaint;
    Exit;
  end;
  if UIContains(RCanvas, P.X, P.Y) then
  begin
    F := Power(1.12, Steps);
    SetZoomAt(FZoom * F, P.X, P.Y);
    Exit;
  end;
end;

procedure TImLangStudioView.DoKeyDown(const K: TUIKeyEvent; var Handled: Boolean);
var
  Lo, Hi, L, P, Ln, ColByte, TLine, NewPos, Vis, Delta, MaxScroll, RowH: Integer;
  S, LineText, Prefix, Indent: string;
  ShiftSel: Boolean;
begin
  Handled := True;
  ShiftSel := K.Shift;

  { ---- modal keys ---- }
  if FModal = smColor then
  begin
    if K.Key = ST_KEY_ESCAPE then
    begin
      CloseModal;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      if FColorHexFocus then
          TryApplyHexEdit;
      if not FColorHexBad then
          ApplyColorPick
      else if Scene <> nil then
          Repaint;
      Exit;
    end;
    if FColorHexFocus and (K.Key = ST_KEY_BACK) then
    begin
      if Length(FColorHexEdit) > 0 then
      begin
        L := Length(FColorHexEdit);
        while (L > 1) and ((Ord(FColorHexEdit[L]) and $C0) = $80) do
            Dec(L);
        Delete(FColorHexEdit, L, MaxInt);
        TryApplyHexEdit;
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    if (K.Ctrl and (K.Key = Ord('V'))) and FColorHexFocus then
    begin
      S := Trim(UIClipboardGet);
      if S <> '' then
      begin
        FColorHexEdit := S;
        TryApplyHexEdit;
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    Exit;
  end;

  if FModal = smAuto then
  begin
    if K.Key = ST_KEY_ESCAPE then
    begin
      CloseModal;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      if K.Ctrl then
      begin
        AutoRunMatching;
        Exit;
      end;
      if FAutoFocus = 1 then
      begin
        if Length(FAutoText) < 2399 then
          FAutoText := FAutoText + #10;
        if Scene <> nil then Repaint;
        Exit;
      end;
      AutoRunMatching;
      Exit;
    end;
    if K.Key = ST_KEY_TAB then
    begin
      FAutoFocus := (FAutoFocus + 1) mod 3;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if K.Key = ST_KEY_BACK then
    begin
      case FAutoFocus of
        0: FAutoPath := StudioTrimUTF8Last(FAutoPath);
        1: FAutoText := StudioTrimUTF8Last(FAutoText);
        2: FAutoIntent := StudioTrimUTF8Last(FAutoIntent);
      end;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if K.Ctrl and (K.Key = Ord('V')) then
    begin
      S := StringReplace(UIClipboardGet, #13, '', [rfReplaceAll]);
      if FAutoFocus = 1 then
        S := StringReplace(S, #10, #10, [rfReplaceAll])
      else
        S := StringReplace(StringReplace(S, #10, ' ', [rfReplaceAll]), #9, ' ', [rfReplaceAll]);
      case FAutoFocus of
        0: if Length(FAutoPath) + Length(S) <= 480 then FAutoPath := FAutoPath + S;
        1: if Length(FAutoText) + Length(S) <= 2400 then FAutoText := FAutoText + S;
        2: if Length(FAutoIntent) + Length(S) <= 240 then FAutoIntent := FAutoIntent + S;
      end;
      if Scene <> nil then Repaint;
      Exit;
    end;
    Exit;
  end;

  if FModal = smAI then
  begin
    if K.Key = ST_KEY_ESCAPE then
    begin
      CloseModal;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      AIModalAction(K.Ctrl);
      Exit;
    end;
    if K.Key = ST_KEY_BACK then
    begin
      FAIPrompt := StudioTrimUTF8Last(FAIPrompt);
      if Scene <> nil then Repaint;
      Exit;
    end;
    if K.Ctrl and (K.Key = Ord('V')) then
    begin
      S := StringReplace(StringReplace(UIClipboardGet, #13, ' ', [rfReplaceAll]),
        #10, ' ', [rfReplaceAll]);
      if (S <> '') and (Length(FAIPrompt) + Length(S) <= 800) then
          FAIPrompt := FAIPrompt + S;
      if Scene <> nil then Repaint;
      Exit;
    end;
    Exit;
  end;

  if FModal = smStyleForm then
  begin
    if K.Key = ST_KEY_ESCAPE then
    begin
      CloseModal;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      InsertStyleForm;
      Exit;
    end;
    if Length(FStyleFieldNames) > 0 then
    begin
      if (K.Key = ST_KEY_TAB) or (K.Key = ST_KEY_DOWN) then
          FStyleFocusField := (FStyleFocusField + 1) mod Length(FStyleFieldNames)
      else if K.Key = ST_KEY_UP then
          FStyleFocusField := (FStyleFocusField + Length(FStyleFieldNames) - 1) mod Length(FStyleFieldNames)
      else if (K.Key = ST_KEY_LEFT) or (K.Key = ST_KEY_RIGHT) then
      begin
        if (K.Key = ST_KEY_RIGHT) then
            FStyleFocusField := (FStyleFocusField + 1) mod Length(FStyleFieldNames)
        else
            FStyleFocusField := (FStyleFocusField + Length(FStyleFieldNames) - 1) mod Length(FStyleFieldNames);
      end
      else if K.Key = ST_KEY_BACK then
      begin
        S := FStyleFieldVals[FStyleFocusField];
        if S <> '' then
        begin
          L := Length(S);
          while (L > 1) and ((Ord(S[L]) and $C0) = $80) do Dec(L);
          Delete(S, L, MaxInt);
          FStyleFieldVals[FStyleFocusField] := S;
        end;
      end
      else if K.Ctrl and (K.Key = Ord('V')) then
      begin
        S := StringReplace(UIClipboardGet, #13, ' ', [rfReplaceAll]);
        S := StringReplace(S, #10, ' ', [rfReplaceAll]);
        if (S <> '') and (Length(FStyleFieldVals[FStyleFocusField]) < 600) then
            FStyleFieldVals[FStyleFocusField] := FStyleFieldVals[FStyleFocusField] + S;
      end;
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal = smFont then
  begin
    if K.Key = ST_KEY_ESCAPE then
    begin
      CloseModal;
      Exit;
    end;
    if K.Key = ST_KEY_TAB then
    begin
      if FFontTab = 0 then FFontTab := 1 else FFontTab := 0;
      FFontSearch := '';
      if (FFontTab = 1) and (not FFontSystemLoaded) then
          LoadSystemFonts;
      RefreshFontRows(False);
      FFontScroll := 0;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      if FFontTab = 0 then
          ApplyLibraryFont
      else
          BuildSelectedFont;
      Exit;
    end;
    if K.Key = ST_KEY_BACK then
    begin
      if FFontSearch <> '' then
      begin
        FFontSearch := StudioTrimUTF8Last(FFontSearch);
        RefreshFontRows(False);
        FFontScroll := 0;
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    if K.Ctrl and (K.Key = Ord('V')) then
    begin
      S := StringReplace(StringReplace(UIClipboardGet, #13, ' ', [rfReplaceAll]),
        #10, ' ', [rfReplaceAll]);
      S := Trim(S);
      if S <> '' then
      begin
        if Length(FFontSearch) + Length(S) > 60 then
            FFontSearch := Copy(FFontSearch + S, 1, 60)
        else
            FFontSearch := FFontSearch + S;
        RefreshFontRows(False);
        FFontScroll := 0;
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    if Length(FFontRows) > 0 then
    begin
      if FFontTab = 0 then RowH := 38 else RowH := 30;
      Vis := Max(1, Floor((RHei(RFontList) - 6) / RowH));
      if K.Key = ST_KEY_DOWN then Inc(FFontRowSel)
      else if K.Key = ST_KEY_UP then Dec(FFontRowSel)
      else if K.Key = ST_KEY_NEXT then FFontRowSel := FFontRowSel + Vis
      else if K.Key = ST_KEY_PRIOR then FFontRowSel := FFontRowSel - Vis
      else if K.Key = ST_KEY_HOME then FFontRowSel := 0
      else if K.Key = ST_KEY_END then FFontRowSel := Length(FFontRows) - 1;
      FFontRowSel := EnsureRange(FFontRowSel, 0, Length(FFontRows) - 1);
      if FFontRowSel < FFontScroll then FFontScroll := FFontRowSel
      else if FFontRowSel >= FFontScroll + Vis then FFontScroll := FFontRowSel - Vis + 1;
      FFontScroll := EnsureRange(FFontScroll, 0, Max(0, Length(FFontRows) - Vis));
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal = smLearn then
  begin
    if K.Key = ST_KEY_ESCAPE then
    begin
      CloseModal;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      Ln := ExampleDocMap[FLearnIndex];
      CloseModal;
      LoadExample(Ln);
      Exit;
    end;
    MaxScroll := Round(Max(0.0, FLearnTotalH - RHei(RLearnBody) + 4));
    if K.Key = ST_KEY_UP then FLearnScroll := FLearnScroll - 48
    else if K.Key = ST_KEY_DOWN then FLearnScroll := FLearnScroll + 48
    else if K.Key = ST_KEY_PRIOR then FLearnScroll := FLearnScroll - RHei(RLearnBody) + 40
    else if K.Key = ST_KEY_NEXT then FLearnScroll := FLearnScroll + RHei(RLearnBody) - 40
    else if K.Key = ST_KEY_HOME then FLearnScroll := 0
    else if K.Key = ST_KEY_END then FLearnScroll := MaxScroll;
    FLearnScroll := EnsureRange(FLearnScroll, 0.0, MaxScroll);
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal in [smHelp, smDiags] then
  begin
    if (K.Key = ST_KEY_ESCAPE) or (K.Key = ST_KEY_RETURN) then
        CloseModal;
    Exit;
  end;

  if K.Key = ST_KEY_ESCAPE then
  begin
    if FSearchActive then
        FSearchActive := False
    else
        FSelAnchor := -1;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FSearchActive then
  begin
    if K.Key = ST_KEY_BACK then
    begin
      if FSearchText <> '' then
      begin
        L := Length(FSearchText);
        while (L > 1) and ((Ord(FSearchText[L]) and $C0) = $80) do Dec(L);
        Delete(FSearchText, L, MaxInt);
        RefreshExampleFilter;
        FExampleScroll := 0;
        if Scene <> nil then Repaint;
      end;
      Exit;
    end;
    if K.Key = ST_KEY_RETURN then
    begin
      FSearchActive := False;
      if Scene <> nil then Repaint;
    end;
    Exit;
  end;

  if not FEditorFocused then
      Exit;

  { ---- editor shortcuts ---- }
  if K.Ctrl then
  begin
    if K.Key = Ord('A') then
    begin
      FSelAnchor := 1;
      FCaret := Length(FCode) + 1;
      if Scene <> nil then Repaint;
      Exit;
    end;
    if K.Key = Ord('C') then
    begin
      if (FSelAnchor >= 0) and (FSelAnchor <> FCaret) then
      begin
        Lo := Min(FCaret, FSelAnchor);
        Hi := Max(FCaret, FSelAnchor);
        UIClipboardSet(Copy(FCode, Lo, Hi - Lo));
      end;
      Exit;
    end;
    if K.Key = Ord('X') then
    begin
      if (FSelAnchor >= 0) and (FSelAnchor <> FCaret) then
      begin
        Lo := Min(FCaret, FSelAnchor);
        Hi := Max(FCaret, FSelAnchor);
        UIClipboardSet(Copy(FCode, Lo, Hi - Lo));
        ReplaceSelection('', True);
      end;
      Exit;
    end;
    if K.Key = Ord('V') then
    begin
      S := UIClipboardGet;
      if S <> '' then
          InsertText(ToLF(S), True);
      Exit;
    end;
    if K.Key = Ord('Z') then begin DoUndo; Exit; end;
    if K.Key = Ord('Y') then begin DoRedo; Exit; end;
    Exit;
  end;

  case K.Key of
    ST_KEY_RETURN:
    begin
      Ln := PosToLine(FCaret);
      LineText := FCodeLines[Ln];
      Prefix := Copy(FCode, FLineStarts[Ln], FCaret - FLineStarts[Ln]);
      if Length(Prefix) > Length(LineText) then
          Prefix := LineText;
      Indent := '';
      while (Length(Indent) < Length(LineText)) and
        (LineText[Length(Indent) + 1] = ' ') do
          Indent := Indent + ' ';
      InsertText(#10 + Indent, True);
    end;
    ST_KEY_TAB:
      InsertText('  ', True);
    ST_KEY_BACK:
    begin
      if not DeleteSelection then
      begin
        if FCaret > 1 then
        begin
          L := Utf8PrevPos(FCode, FCaret);
          FSelAnchor := L;
          ReplaceSelection('', True);
        end;
      end;
    end;
    ST_KEY_DELETE:
    begin
      if not DeleteSelection then
      begin
        if FCaret <= Length(FCode) then
        begin
          L := Utf8NextPos(FCode, FCaret);
          FSelAnchor := FCaret;
          FCaret := L;
          ReplaceSelection('', True);
        end;
      end;
    end;
    ST_KEY_LEFT:
    begin
      if (FSelAnchor >= 0) and (FSelAnchor <> FCaret) and (not ShiftSel) then
          NewPos := Min(FCaret, FSelAnchor)
      else
          NewPos := Utf8PrevPos(FCode, FCaret);
      SetCaret(NewPos, ShiftSel);
    end;
    ST_KEY_RIGHT:
    begin
      if (FSelAnchor >= 0) and (FSelAnchor <> FCaret) and (not ShiftSel) then
          NewPos := Max(FCaret, FSelAnchor)
      else
          NewPos := Utf8NextPos(FCode, FCaret);
      SetCaret(NewPos, ShiftSel);
    end;
    ST_KEY_UP, ST_KEY_DOWN:
    begin
      PosToLineCol(FCaret, Ln, ColByte);
      if K.Key = ST_KEY_UP then TLine := Ln - 1 else TLine := Ln + 1;
      TLine := EnsureRange(TLine, 0, FCodeLines.Count - 1);
      LineText := FCodeLines[TLine];
      L := ColByte;
      if L > Length(LineText) then
          L := Length(LineText);
      while (L > 0) and ((Ord(LineText[L]) and $C0) = $80) do
          Dec(L);
      SetCaret(FLineStarts[TLine] + L, ShiftSel);
    end;
    ST_KEY_HOME:
    begin
      Ln := PosToLine(FCaret);
      SetCaret(FLineStarts[Ln], ShiftSel);
    end;
    ST_KEY_END:
    begin
      Ln := PosToLine(FCaret);
      SetCaret(FLineStarts[Ln] + Length(FCodeLines[Ln]), ShiftSel);
    end;
    ST_KEY_PRIOR, ST_KEY_NEXT:
    begin
      Vis := Max(1, Floor((FEditorTextBottom - FEditorTextTop) / FLineH));
      PosToLineCol(FCaret, Ln, ColByte);
      if K.Key = ST_KEY_PRIOR then Delta := -Vis else Delta := Vis;
      TLine := EnsureRange(Ln + Delta, 0, FCodeLines.Count - 1);
      LineText := FCodeLines[TLine];
      L := ColByte;
      if L > Length(LineText) then L := Length(LineText);
      while (L > 0) and ((Ord(LineText[L]) and $C0) = $80) do Dec(L);
      SetCaret(FLineStarts[TLine] + L, ShiftSel);
    end;
  end;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.DoTextInput(const S: SystemString;
  var Handled: Boolean);
var
  T: string;
  I: Integer;
  C: Char;
begin
  Handled := True;
  T := string(S);
  if T = '' then
      Exit;

  if FModal = smColor then
  begin
    if not FColorHexFocus then
        Exit;
    if Length(FColorHexEdit) > 9 then
        FColorHexEdit := Copy(FColorHexEdit, 1, 9);
    for I := 1 to Length(T) do
    begin
      C := T[I];
      if (C = '#') or IsHexChar(C) then
          FColorHexEdit := FColorHexEdit + C;
    end;
    if Length(FColorHexEdit) > 9 then
        FColorHexEdit := Copy(FColorHexEdit, 1, 9);
    TryApplyHexEdit;
    if Scene <> nil then
        Repaint;
    Exit;
  end;

  if FModal = smAuto then
  begin
    T := StringReplace(T, #13, ' ', [rfReplaceAll]);
    T := StringReplace(T, #10, ' ', [rfReplaceAll]);
    case FAutoFocus of
      0: if Length(FAutoPath) + Length(T) <= 480 then FAutoPath := FAutoPath + T;
      1: if Length(FAutoText) + Length(T) <= 2400 then FAutoText := FAutoText + T;
      2: if Length(FAutoIntent) + Length(T) <= 240 then FAutoIntent := FAutoIntent + T;
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal = smAI then
  begin
    T := StringReplace(T, #13, ' ', [rfReplaceAll]);
    T := StringReplace(T, #10, ' ', [rfReplaceAll]);
    if Length(FAIPrompt) + Length(T) <= 800 then
        FAIPrompt := FAIPrompt + T;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal = smStyleForm then
  begin
    if (Length(FStyleFieldNames) > 0) and (FStyleFocusField >= 0) and
       (FStyleFocusField < Length(FStyleFieldNames)) then
    begin
      T := StringReplace(T, #13, ' ', [rfReplaceAll]);
      T := StringReplace(T, #10, ' ', [rfReplaceAll]);
      if Length(FStyleFieldVals[FStyleFocusField]) + Length(T) <= 600 then
          FStyleFieldVals[FStyleFocusField] := FStyleFieldVals[FStyleFocusField] + T;
    end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal = smFont then
  begin
    T := StringReplace(T, #13, ' ', [rfReplaceAll]);
    T := StringReplace(T, #10, ' ', [rfReplaceAll]);
    if (T <> '') and (Length(FFontSearch) < 60) then
      begin
        if Length(FFontSearch) + Length(T) > 60 then
            FFontSearch := Copy(FFontSearch + T, 1, 60)
        else
            FFontSearch := FFontSearch + T;
        RefreshFontRows(False);
        FFontScroll := 0;
      end;
    if Scene <> nil then Repaint;
    Exit;
  end;

  if FModal in [smLearn, smHelp, smDiags] then
      Exit;

  if FSearchActive then
  begin
    if Length(FSearchText) < 60 then
    begin
      FSearchText := FSearchText + T;
      RefreshExampleFilter;
      FExampleScroll := 0;
      if Scene <> nil then Repaint;
    end;
    Exit;
  end;

  if FEditorFocused then
      InsertText(ToLF(T), True);
end;