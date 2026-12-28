{
  ImLangStudioView.Logic.inc - document, rendering, export, files, undo,
  colour picker helpers, layout calculation and misc state changes.
}

constructor TImLangStudioView.Create;
var
  W, IH, IT: TDEFloat;
begin
  inherited Create;
  InitStudioColors;
  FCodeLines := TStringList.Create;
  FDiagLines := TStringList.Create;
  FCodeRenderer := TGDITextRenderer.Create('Consolas');
  FCodeRenderer.Measure('Mg', ST_EDITOR_FONT, W, IH, IT);
  FCodeInkTop := IT;
  FLineH := ST_LINE_H;

  SetLength(FUndo, 100);
  SetLength(FRedo, 100);
  FUndoCount := 0;
  FRedoCount := 0;

  FPreviewDir := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'imlang_studio';
  ForceDirectories(FPreviewDir);
  FDataDir := FindDataDir;

  Focusable := True;
  TabStop := True;
  HitTestable := True;
  ShowFocusRing := False;

  FPanel := spExamples;
  FPanelOpen := True;
  FCat := '全部';
  FSearchText := '';
  FExampleSel := 0;
  FStyleIndex := -1;
  FStyleMode := 0;
  FTemplateIndex := -1;
  FTemplateScroll := 0;
  FStyleFormTemplate := -1;
  FPaletteIndex := 1;
  FPalettePage := 0;
  FPaletteNames := ImSplit(ImPaletteNames, ',');
  FStyleCatFilter := 'all';
  FStyleCatLabels[0] := '全部';
  FStyleCatLabels[1] := '文字';
  FStyleCatLabels[2] := '图文';
  FStyleCatLabels[3] := '叠图';
  FStyleCatLabels[4] := '数据';
  FStyleCatLabels[5] := '高清';
  FStyleCatLabels[6] := '竖屏';
  FStyleCatLabels[7] := '皮肤';
  FStyleFormIdx := -1;
  FStyleFocusField := -1;
  FFontNames := TStringList.Create;
  FFontTab := 0;
  FFontRowSel := 0;
  FFontScroll := 0;
  FFontPresetId := FontPresetIds[0];
  FFontAlias := FontAliasNames[0];
  FFontSearch := '';
  FFontCLI := '';
  FFontSystemLoaded := False;
  FFontStatus := '从字库选择 .zFont，或切到「生成字体」用 Z-FontStudio 生成';
  FFontBusy := False;
  FFontOk := False;
  FLayoutMode := 0;
  FLibW := ST_LIB_W;
  FInspW := 308;
  FEditorRatio := 0.42;
  FStackRatio := 0.46;
  FLivePreviewFile := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'imlang_studio_live' + PathDelim + 'preview.png';
  ForceDirectories(ExtractFileDir(FLivePreviewFile));
  FPopoutLaunched := False;

  FFormatIndex := 0;
  FQuality := 92;
  FMatte := ImRGBA(255, 255, 255, 255);
  FLive := True;
  FShowRulers := True;
  FShowGrid := True;
  FShowChecker := True;
  FZoom := 1.0;
  FFitMode := True;
  FNeedFit := True;
  FPreviewHasAlpha := False;
  FLastOK := True;
  FLastMsg := '就绪';

  FCaret := 1;
  FSelAnchor := -1;
  FBlinkOn := True;
  FDirty := False;
  FModal := smNone;
  FDrag := drNone;
  FColorHexFocus := False;

  RefreshChips;
  RefreshExampleFilter;
  LoadExample(0);
end;

destructor TImLangStudioView.Destroy;
var
  I: Integer;
begin
  for I := 0 to High(FThumbs) do
    if FThumbs[I] <> nil then
      FreeAndNil(FThumbs[I]);
  FreeAndNil(FPreviewRaster);
  FreeAndNil(FFontNames);
  FreeAndNil(FCodeLines);
  FreeAndNil(FDiagLines);
  FreeAndNil(FCodeRenderer);
  inherited Destroy;
end;

procedure TImLangStudioView.SetMcpStatus(Active: Boolean; const Url, Err: string);
begin
  FMcpActive := Active;
  FMcpUrl := Url;
  FMcpError := Err;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ShowToast(const T, M: string; Kind: Byte);
begin
  AddToast(T, M, Kind);
end;

function TImLangStudioView.FindDataDir: string;
var
  ExeDir, Cur: string;
  Candidates: array[0..5] of string;
  I: Integer;
begin
  ExeDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  Cur := IncludeTrailingPathDelimiter(GetCurrentDir);
  Candidates[0] := ExeDir + 'data';
  Candidates[1] := ExeDir + '..\_343_ImLangWorkbench\data';
  Candidates[2] := Cur + 'data';
  Candidates[3] := Cur + 'demos\lazarus\_343_ImLangWorkbench\data';
  Candidates[4] := ExeDir + '..\..\demos\lazarus\_343_ImLangWorkbench\data';
  Candidates[5] := Cur + '..\_343_ImLangWorkbench\data';
  for I := 0 to High(Candidates) do
    if DirectoryExists(Candidates[I]) then
      begin
        Result := IncludeTrailingPathDelimiter(Candidates[I]);
        Exit;
      end;
  Result := ExeDir + 'data' + PathDelim;
end;

procedure TImLangStudioView.SyncThumbs;
var
  I, N: Integer;
  FN: string;
  Ras: TMRaster;
begin
  if FThumbsTried then
      Exit;
  FThumbsTried := True;
  N := ImCardStyleCount;
  SetLength(FThumbs, N);
  for I := 0 to N - 1 do
    begin
      FThumbs[I] := nil;
      FN := FDataDir + 'thumbs' + PathDelim + Format('style_%.2d_%s.png',
        [I, ImCardStyleName(I)]);
      if FileExists(FN) then
      begin
        Ras := TMRaster.Create;
        try
          try
            Ras.LoadFromFile(FN);
            FThumbs[I] := Ras;
          except
            FreeAndNil(Ras);
          end;
        except
          FreeAndNil(Ras);
        end;
      end
    end;
  RefreshStyleFilter;
end;

procedure TImLangStudioView.RefreshStyleFilter;
var
  I, N: Integer;
  S: string;
begin
  SetLength(FStyleVisible, 0);
  N := 0;
  for I := 0 to ImCardStyleCount - 1 do
    begin
      S := ImCardStyleCategory(I);
      if (FStyleCatFilter = '') or (FStyleCatFilter = 'all') or
         ((FStyleCatFilter = 'text') and (S = 'text')) or
         ((FStyleCatFilter = 'photo') and (S = 'photo')) or
         ((FStyleCatFilter = 'layer') and (S = 'layer')) or
         ((FStyleCatFilter = 'data') and (S = 'data')) or
         ((FStyleCatFilter = 'hd') and ((S = 'hd') or (S = 'wide'))) or
         ((FStyleCatFilter = 'story') and (S = 'story')) or
         ((FStyleCatFilter = 'skin') and (S = 'skin')) then
        begin
          SetLength(FStyleVisible, N + 1);
          FStyleVisible[N] := I;
          Inc(N);
        end;
    end;
end;

procedure TImLangStudioView.RefreshTemplateFilter;
var
  I, J, N: Integer;
  Cat, SN, C: string;
  Ok: Boolean;
begin
  SetLength(FTemplateVisible, 0);
  N := 0;
  for I := 0 to ImTemplateCount - 1 do
    begin
      SN := ImTemplateStyle(I);
      C := '';
      for J := 0 to ImCardStyleCount - 1 do
        if ImCardStyleName(J) = SN then
          begin
            C := ImCardStyleCategory(J);
            Break;
          end;
      Ok := (FStyleCatFilter = '') or (FStyleCatFilter = 'all');
      if not Ok then
        begin
          if FStyleCatFilter = 'hd' then
              Ok := (C = 'hd') or (C = 'wide') or
                ((ImTemplateWidth(I) >= 1280) and (ImTemplateHeight(I) >= 720) and
                 (ImTemplateWidth(I) > ImTemplateHeight(I)))
          else if FStyleCatFilter = 'story' then
              Ok := (C = 'story') or (ImTemplateHeight(I) > ImTemplateWidth(I))
          else
              Ok := (C = FStyleCatFilter);
        end;
      if Ok then
        begin
          SetLength(FTemplateVisible, N + 1);
          FTemplateVisible[N] := I;
          Inc(N);
        end;
    end;
end;

procedure TImLangStudioView.AddToast(const T, M: string; Kind: Byte);
begin
  FToastTitle := T;
  FToastMsg := M;
  FToastKind := Kind;
  FToastUntil := GetTickCount64 + 3600;
  if Scene <> nil then
      Repaint;
end;

{ ------------------------------ document ---------------------------------- }

procedure TImLangStudioView.RebuildLines;
var
  I, StartPos, N: Integer;
begin
  FCodeLines.Clear;
  N := Length(FCode);
  SetLength(FLineStarts, 1);
  FLineStarts[0] := 1;
  if N = 0 then
    begin
      FCodeLines.Add('');
      Exit;
    end;
  StartPos := 1;
  for I := 1 to N do
    if FCode[I] = #10 then
      begin
        FCodeLines.Add(Copy(FCode, StartPos, I - StartPos));
        StartPos := I + 1;
        SetLength(FLineStarts, Length(FLineStarts) + 1);
        FLineStarts[High(FLineStarts)] := StartPos;
      end;
  FCodeLines.Add(Copy(FCode, StartPos, MaxInt));
end;

function TImLangStudioView.PosToLine(Pos: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(FLineStarts) do
    begin
      if Pos >= FLineStarts[I] then
          Result := I
      else
          Break;
    end;
end;

procedure TImLangStudioView.PosToLineCol(Pos: Integer; out Line,
  ColByte: Integer);
begin
  Line := PosToLine(Pos);
  if Line > FCodeLines.Count - 1 then
      Line := FCodeLines.Count - 1;
  if Line < 0 then
      Line := 0;
  ColByte := Pos - FLineStarts[Line];
  if ColByte < 0 then
      ColByte := 0;
  if ColByte > Length(FCodeLines[Line]) then
      ColByte := Length(FCodeLines[Line]);
end;

procedure TImLangStudioView.SetCaret(Pos: Integer; Extend: Boolean);
begin
  if Pos < 1 then
      Pos := 1;
  if Pos > Length(FCode) + 1 then
      Pos := Length(FCode) + 1;
  if not Extend then
      FSelAnchor := -1
  else if FSelAnchor < 0 then
      FSelAnchor := FCaret;
  FCaret := Pos;
  FBlinkOn := True;
  FCaretTime := 0;
  EnsureCaretVisible;
end;

procedure TImLangStudioView.EnsureCaretVisible;
var
  Ln, Vis: Integer;
  TextH: TDEFloat;
begin
  TextH := FEditorTextBottom - FEditorTextTop;
  if TextH < FLineH then
      Vis := 1
  else
      Vis := Max(1, Floor(TextH / FLineH));
  Ln := PosToLine(FCaret);
  if Ln < FEditorScroll then
      FEditorScroll := Ln;
  if Ln >= FEditorScroll + Vis then
      FEditorScroll := Ln - Vis + 1;
  if FEditorScroll < 0 then
      FEditorScroll := 0;
  if FEditorScroll > Max(0, FCodeLines.Count - 1) then
      FEditorScroll := Max(0, FCodeLines.Count - 1);
end;

procedure TImLangStudioView.PushUndo;
var
  I: Integer;
begin
  if FUndoCount >= Length(FUndo) then
    begin
      for I := 1 to High(FUndo) do
          FUndo[I - 1] := FUndo[I];
      FUndoCount := High(FUndo);
    end;
  FUndo[FUndoCount].Code := FCode;
  FUndo[FUndoCount].Caret := FCaret;
  Inc(FUndoCount);
  FRedoCount := 0;
end;

procedure TImLangStudioView.DoUndo;
var
  I: Integer;
begin
  if FUndoCount <= 0 then
      Exit;
  { push current onto redo }
  if FRedoCount >= Length(FRedo) then
    begin
      for I := 1 to High(FRedo) do
          FRedo[I - 1] := FRedo[I];
      FRedoCount := High(FRedo);
    end;
  FRedo[FRedoCount].Code := FCode;
  FRedo[FRedoCount].Caret := FCaret;
  Inc(FRedoCount);
  Dec(FUndoCount);
  FCode := FUndo[FUndoCount].Code;
  FCaret := EnsureRange(FUndo[FUndoCount].Caret, 1, Length(FCode) + 1);
  FSelAnchor := -1;
  AfterCodeChange;
end;

procedure TImLangStudioView.DoRedo;
var
  I: Integer;
begin
  if FRedoCount <= 0 then
      Exit;
  if FUndoCount >= Length(FUndo) then
    begin
      for I := 1 to High(FUndo) do
          FUndo[I - 1] := FUndo[I];
      FUndoCount := High(FUndo);
    end;
  FUndo[FUndoCount].Code := FCode;
  FUndo[FUndoCount].Caret := FCaret;
  Inc(FUndoCount);
  Dec(FRedoCount);
  FCode := FRedo[FRedoCount].Code;
  FCaret := EnsureRange(FRedo[FRedoCount].Caret, 1, Length(FCode) + 1);
  FSelAnchor := -1;
  AfterCodeChange;
end;

procedure TImLangStudioView.ReplaceSelection(const S: string; RecordUndo: Boolean);
var
  Lo, Hi: Integer;
begin
  Lo := FCaret;
  Hi := FCaret;
  if FSelAnchor >= 0 then
    begin
      Lo := Min(FCaret, FSelAnchor);
      Hi := Max(FCaret, FSelAnchor);
    end;
  Lo := EnsureRange(Lo, 1, Length(FCode) + 1);
  Hi := EnsureRange(Hi, 1, Length(FCode) + 1);
  if RecordUndo then
      PushUndo;
  FCode := Copy(FCode, 1, Lo - 1) + S + Copy(FCode, Hi, MaxInt);
  FCaret := Lo + Length(S);
  FSelAnchor := -1;
  AfterCodeChange;
end;

procedure TImLangStudioView.InsertText(const S: string; RecordUndo: Boolean);
begin
  if S = '' then
      Exit;
  ReplaceSelection(S, RecordUndo);
end;

function TImLangStudioView.DeleteSelection: Boolean;
begin
  if (FSelAnchor >= 0) and (FSelAnchor <> FCaret) then
  begin
    ReplaceSelection('', True);
    Result := True;
  end
  else
    Result := False;
end;

procedure TImLangStudioView.AfterCodeChange;
begin
  RebuildLines;
  if FCaret < 1 then
      FCaret := 1;
  if FCaret > Length(FCode) + 1 then
      FCaret := Length(FCode) + 1;
  FDirty := True;
  FBlinkOn := True;
  FCaretTime := 0;
  EnsureCaretVisible;
  ScheduleRender;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ScheduleRender;
begin
  if FLive then
    begin
      FRenderPending := True;
      FNextRenderAt := GetTickCount64 + 420;
    end;
end;

{ ------------------------------ render ------------------------------------ }

procedure TImLangStudioView.ClearPreviewDir;
var
  SR: TSearchRec;
  D: string;
begin
  ForceDirectories(FPreviewDir);
  if FindFirst(FPreviewDir + '*', faAnyFile, SR) = 0 then
  begin
    repeat
      if (SR.Name <> '.') and (SR.Name <> '..') and
         ((SR.Attr and faDirectory) = 0) then
      try
        DeleteFile(FPreviewDir + SR.Name);
      except
      end;
    until FindNext(SR) <> 0;
    FindClose(SR);
  end;
  D := FPreviewDir + 'cards' + PathDelim;
  if DirectoryExists(D) then
    begin
      if FindFirst(D + '*.png', faAnyFile, SR) = 0 then
      begin
        repeat
          if (SR.Attr and faDirectory) = 0 then
          try
            DeleteFile(D + SR.Name);
          except
          end;
        until FindNext(SR) <> 0;
        FindClose(SR);
      end;
    end;
end;

function TImLangStudioView.PickPreviewFile(const Outputs: TImStringArray): string;
var
  I: Integer;
  Ext, Dir, Best: string;
  BestSize, Sz: Int64;
  SR: TSearchRec;
begin
  Result := '';
  Best := '';
  BestSize := -1;
  { 1) prefer the largest PNG written directly into the preview folder }
  for I := 0 to High(Outputs) do
    if FileExists(Outputs[I]) then
    begin
      Ext := LowerCase(ExtractFileExt(Outputs[I]));
      Dir := ExcludeTrailingPathDelimiter(ExtractFileDir(Outputs[I]));
      if (Ext = '.png') and (CompareText(Dir, ExcludeTrailingPathDelimiter(FPreviewDir)) = 0) then
      begin
        if FindFirst(Outputs[I], faAnyFile, SR) = 0 then
        begin
          Sz := SR.Size;
          FindClose(SR);
          if Sz > BestSize then
          begin
            BestSize := Sz;
            Best := Outputs[I];
          end;
        end;
      end;
    end;
  if Best <> '' then
  begin
    Result := Best;
    Exit;
  end;
  { 2) any PNG output }
  for I := 0 to High(Outputs) do
    if FileExists(Outputs[I]) and (LowerCase(ExtractFileExt(Outputs[I])) = '.png') then
    begin
      Result := Outputs[I];
      Exit;
    end;
  { 3) other raster outputs }
  for I := High(Outputs) downto 0 do
    if FileExists(Outputs[I]) then
    begin
      Ext := LowerCase(ExtractFileExt(Outputs[I]));
      if (Ext = '.jpg') or (Ext = '.jpeg') or (Ext = '.bmp') or
         (Ext = '.gif') or (Ext = '.webp') or (Ext = '.tga') then
      begin
        Result := Outputs[I];
        Exit;
      end;
    end;
end;

function TImLangStudioView.DetectAlpha: Boolean;
var
  X, Y, St: Integer;
begin
  Result := False;
  if (FPreviewRaster = nil) or (FPreviewW <= 0) or (FPreviewH <= 0) then
      Exit;
  St := Min(FPreviewW, FPreviewH) div 64;
  if St < 1 then St := 1;
  Y := 0;
  while Y < FPreviewH do
  begin
    X := 0;
    while X < FPreviewW do
    begin
      if FPreviewRaster.PixelAlpha[X, Y] < 255 then
      begin
        Result := True;
        Exit;
      end;
      X := X + St;
    end;
    Y := Y + St;
  end;
end;

procedure TImLangStudioView.LoadPreviewFile(const P: string);
var
  Ras: TMRaster;
begin
  Ras := TMRaster.Create;
  try
    try
      Ras.LoadFromFile(P);
    except
      FreeAndNil(Ras);
      Exit;
    end;
    FreeAndNil(FPreviewRaster);
    FPreviewRaster := Ras;
    FPreviewW := FPreviewRaster.Width;
    FPreviewH := FPreviewRaster.Height;
    FPreviewFile := P;
    FNeedFit := True;
    FFitMode := True;
    FRenderFailed := False;
  except
    FreeAndNil(Ras);
  end;
end;

procedure TImLangStudioView.RenderNow(Notify: Boolean);
var
  Opt: TImRunOptions;
  R: TImRunResult;
  I: Integer;
  P: string;
  T0: QWord;
  S: string;
begin
  FRenderPending := False;
  ClearPreviewDir;
  Opt := ImDefaultOptions;
  Opt.OutputDir := FPreviewDir;
  Opt.OutputFile := FPreviewDir + 'preview.png';
  Opt.Width := 1200;
  Opt.Height := 630;
  Opt.Quiet := True;
  Opt.Theme := 'dark';
  if FCurrentFile <> '' then
      Opt.BaseDir := ExtractFileDir(FCurrentFile);
  T0 := GetTickCount64;
  try
    R := ImRunScript(FCode, Opt);
  except
    on E: Exception do
    begin
      R.Ok := False;
      SetLength(R.Outputs, 0);
      SetLength(R.Diags, 1);
      R.Diags[0].Line := 1;
      R.Diags[0].Col := 1;
      R.Diags[0].Msg := E.ClassName + ': ' + E.Message;
      R.Diags[0].Fatal := True;
      R.StmtCount := 0;
    end;
  end;
  FLastRenderMs := Int64(GetTickCount64 - T0);
  FLastOK := R.Ok;
  FLastStmtCount := R.StmtCount;
  FDiagLines.Clear;
  FDiagHasError := False;
  for I := 0 to High(R.Diags) do
    begin
      S := Format('第 %d 行 · %s', [R.Diags[I].Line, R.Diags[I].Msg]);
      FDiagLines.Add(S);
      if R.Diags[I].Fatal then
          FDiagHasError := True;
    end;
  if (not R.Ok) and (not FDiagHasError) then
      FDiagHasError := True;

  P := PickPreviewFile(R.Outputs);
  if P <> '' then
    begin
      FLastOutName := ExtractFileName(P);
      LoadPreviewFile(P);
      CopyLivePreview(P);
      FPreviewHasAlpha := DetectAlpha;
      if R.Ok and (not FDiagHasError) then
          FLastMsg := Format('渲染成功 · %d ms', [FLastRenderMs])
      else
          FLastMsg := Format('渲染完成（有警告）· %d ms', [FLastRenderMs]);
    end
  else
    begin
      FreeAndNil(FPreviewRaster);
      FPreviewW := 0;
      FPreviewH := 0;
      FPreviewFile := '';
      FLastOutName := '';
      FPreviewHasAlpha := False;
      FRenderFailed := True;
      FNeedFit := True;
      if FDiagLines.Count > 0 then
          FLastMsg := '渲染失败 · ' + FDiagLines[0]
      else
          FLastMsg := '渲染失败 · 脚本没有生成图片输出';
    end;
  if Notify then
    begin
      if FRenderFailed then
          AddToast('渲染失败', FLastMsg, 2)
      else if FDiagHasError then
          AddToast('渲染完成', Format('%d 个警告 · %d ms', [FDiagLines.Count, FLastRenderMs]), 0)
      else
          AddToast('渲染成功', Format('%s · %dx%d · %d ms',
            [FmtLabels[0], FPreviewW, FPreviewH, FLastRenderMs]), 1);
    end;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ToggleLive;
begin
  FLive := not FLive;
  if FLive then
    begin
      FRenderPending := True;
      FNextRenderAt := GetTickCount64 + 60;
      AddToast('实时预览已开启', '修改脚本后约 0.4 秒自动渲染', 0);
    end
  else
    begin
      FRenderPending := False;
      AddToast('实时预览已暂停', '按 Ctrl+Enter 或点击「渲染」更新预览', 0);
    end;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.LoadExample(Index: Integer);
begin
  if (Index < 0) or (Index > High(WbExamples)) then
      Exit;
  FCode := ToLF(WbExamples[Index].Body);
  FDisplayName := WbExamples[Index].Title + '.ims';
  FCurrentFile := '';
  FDirty := False;
  FCaret := 1;
  FSelAnchor := -1;
  FExampleSel := Index;
  FEditorScroll := 0;
  FUndoCount := 0;
  FRedoCount := 0;
  FRenderPending := False;
  RebuildLines;
  RenderNow(False);
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.InsertStyle(Idx: Integer);
var
  SName, SPal, Src: string;
begin
  if (Idx < 0) or (Idx >= ImCardStyleCount) then
      Exit;
  SName := ImCardStyleName(Idx);
  SPal := 'ocean';
  if (FPaletteIndex >= 0) and (FPaletteIndex <= High(FPaletteNames)) then
      SPal := FPaletteNames[FPaletteIndex];
  Src := 'card style=' + SName + ' theme=' + SPal +
    ' tag="Z.ImLang Studio" title="在这里写标题" subtitle="在这里写副标题"' +
    ' author="Your Name" footer="zpascal.net" w=1200 h=630 out="' + SName + '_card.png"';
  PushUndo;
  if (FCode <> '') and (FCode[Length(FCode)] <> #10) then
      FCode := FCode + #10;
  if FCode <> '' then
      FCode := FCode + #10;
  FCode := FCode + Src + #10;
  FCaret := Length(FCode) + 1;
  FSelAnchor := -1;
  FStyleIndex := Idx;
  AfterCodeChange;
  RenderNow(False);
  AddToast('已插入样式模板', SName + ' · ' + SPal + ' · 修改 title 即可', 1);
end;

procedure TImLangStudioView.RefreshExampleFilter;
var
  I: Integer;
  Q: string;
  OkCat, OkSearch: Boolean;
  Hay: string;
begin
  SetLength(FExampleFilter, 0);
  Q := LowerCase(Trim(FSearchText));
  for I := 0 to High(WbExamples) do
    begin
      OkCat := (FCat = '') or (FCat = '全部') or (ExampleCats[I] = FCat);
      Hay := LowerCase(WbExamples[I].Title + ' ' + ExampleCats[I] + ' ' + ExampleBlurbs[I]);
      OkSearch := (Q = '') or (Pos(Q, Hay) > 0);
      if OkCat and OkSearch then
      begin
        SetLength(FExampleFilter, Length(FExampleFilter) + 1);
        FExampleFilter[High(FExampleFilter)] := I;
      end;
    end;
  if FExampleScroll < 0 then
      FExampleScroll := 0;
end;

procedure TImLangStudioView.RefreshChips;
var
  I: Integer;
  X, Y: TDEFloat;
  W2: Integer;
begin
  SetLength(FChipLabels, 7);
  FChipLabels[0] := '全部'; FChipLabels[1] := '卡片'; FChipLabels[2] := '透明';
  FChipLabels[3] := '融合'; FChipLabels[4] := '批量'; FChipLabels[5] := '导出';
  FChipLabels[6] := '进阶';
  SetLength(FChipRects, 7);
  for I := 0 to 6 do
    begin
      W2 := I mod 4;
      if I < 4 then
      begin
        X := ST_RAIL_W + 12 + W2 * 54;
        Y := ST_TOP_H + 100;
      end
      else
      begin
        X := ST_RAIL_W + 12 + (I - 4) * 54;
        Y := ST_TOP_H + 132;
      end;
      FChipRects[I] := UIRectWH(X, Y, 48, 26);
    end;
end;

{ ------------------------------ colour picker ----------------------------- }

procedure TImLangStudioView.SetPickFromRgba(const C: TImRGBA);
begin
  RGBToHSV(C.R / 255.0, C.G / 255.0, C.B / 255.0, FPickH, FPickS, FPickV);
  FPickA := C.A;
  SyncPickToHex;
end;

procedure TImLangStudioView.SyncPickToHex;
begin
  FColorHexEdit := FormatHex(PickRgba, False);
  FColorHexBad := False;
end;

procedure TImLangStudioView.PickFromSV(X, Y: TDEFloat);
var
  L, T, W, H: TDEFloat;
begin
  L := RX0(RColorSV); T := RY0(RColorSV);
  W := RWid(RColorSV); H := RHei(RColorSV);
  if W <= 0 then W := 1;
  if H <= 0 then H := 1;
  FPickS := EnsureRange((X - L) / W, 0.0, 1.0);
  FPickV := EnsureRange(1.0 - (Y - T) / H, 0.0, 1.0);
  SyncPickToHex;
end;

procedure TImLangStudioView.PickFromHue(X: TDEFloat);
var
  L, W: TDEFloat;
begin
  L := RX0(RColorHue); W := RWid(RColorHue);
  if W <= 0 then W := 1;
  FPickH := EnsureRange((X - L) / W, 0.0, 0.9999);
  SyncPickToHex;
end;

procedure TImLangStudioView.PickFromAlpha(X: TDEFloat);
var
  L, W: TDEFloat;
begin
  L := RX0(RColorAlpha); W := RWid(RColorAlpha);
  if W <= 0 then W := 1;
  FPickA := EnsureRange(Round(EnsureRange((X - L) / W, 0.0, 1.0) * 255), 0, 255);
  SyncPickToHex;
end;

procedure TImLangStudioView.TryApplyHexEdit;
var
  S: string;
  C: TImRGBA;
begin
  S := Trim(FColorHexEdit);
  if S = '' then
  begin
    FColorHexBad := True;
    Exit;
  end;
  if S[1] <> '#' then
      S := '#' + S;
  if ImHex(S, C) then
  begin
    RGBToHSV(C.R / 255.0, C.G / 255.0, C.B / 255.0, FPickH, FPickS, FPickV);
    FPickA := C.A;
    FColorHexBad := False;
    FColorHexEdit := FormatHex(C, False);
  end
  else
      FColorHexBad := True;
end;

procedure TImLangStudioView.ApplyColorPick;
var
  C: TImRGBA;
begin
  C := PickRgba;
  if C.A = 0 then
      C.A := 255;
  FMatte := C;
  FModal := smNone;
  FDrag := drNone;
  FColorHexFocus := False;
  AddToast('底色已更新', FormatHex(FMatte, False) + ' · 用于 JPG / PNG24 / BMP24', 0);
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.OpenColorPick;
begin
  FPickOld := FMatte;
  SetPickFromRgba(FMatte);
  FColorHexFocus := False;
  FColorHexBad := False;
  FDrag := drNone;
  FEditorFocused := False;
  FSearchActive := False;
  FModal := smColor;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.OpenDiags;
begin
  FModal := smDiags;
  FDrag := drNone;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.OpenHelp;
begin
  FModal := smHelp;
  FDrag := drNone;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.CloseModal;
begin
  FModal := smNone;
  FDrag := drNone;
  FColorHexFocus := False;
  if Scene <> nil then
      Repaint;
end;

function TImLangStudioView.HandleEscape: Boolean;
begin
  Result := True;
  if FModal <> smNone then
  begin
    CloseModal;
    Exit;
  end;
  if FSearchActive then
  begin
    FSearchActive := False;
    if Scene <> nil then
        Repaint;
    Exit;
  end;
  FSelAnchor := -1;
  FColorHexFocus := False;
  if Scene <> nil then
      Repaint;
end;

{ ------------------------------ learning centre --------------------------- }

procedure TImLangStudioView.OpenLearn(Idx: Integer);
begin
  if Idx < 0 then
      Idx := 0;
  if Idx > High(WbDocs) + 1 then
      Idx := High(WbDocs) + 1;
  FModal := smLearn;
  FLearnIndex := Idx;
  FLearnScroll := 0;
  FLearnDirty := True;
  FDrag := drNone;
  FEditorFocused := False;
  FSearchActive := False;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.UpdateLearnCache(D: TDrawEngine);
var
  Raw, Src, Line, Cur, Ch: string;
  RawLines, Wrapped: TStringList;
  MaxW: TDEFloat;
  I, J: Integer;
  SeenTitle: Boolean;
  Kind: Byte;
  Tmp: string;
  function IsUnderline(const S: string): Boolean;
  var
    K: Integer;
  begin
    Result := Length(S) >= 3;
    if not Result then Exit;
    for K := 2 to Length(S) do
      if S[K] <> S[1] then
        begin
          Result := False;
          Exit;
        end;
    Result := (S[1] = '=') or (S[1] = '-');
  end;
  function SectionHeading(const S: string): Boolean;
  const
    Pats: array[0..8] of string =
      ('一、', '二、', '三、', '四、', '五、', '六、', '七、', '八、', '九、');
  var
    K: Integer;
  begin
    Result := False;
    for K := 0 to High(Pats) do
      if Copy(S, 1, Length(Pats[K])) = Pats[K] then
      begin
        Result := True;
        Exit;
      end;
  end;
  procedure EmitLine(const T: string; K: Byte);
  var
    N: Integer;
    HH: TDEFloat;
  begin
    N := Length(FLearnLines);
    SetLength(FLearnLines, N + 1);
    FLearnLines[N].Text := T;
    FLearnLines[N].Kind := K;
    case K of
      1: HH := 32;
      2: HH := 28;
      3: HH := 19;
      4: HH := 9;
    else
      HH := 21;
    end;
    FLearnLines[N].H := HH;
    FLearnTotalH := FLearnTotalH + HH;
  end;
  procedure WrapOne(const T: string; K: Byte);
  var
    P, Q, N: Integer;
    C2, Best: string;
  begin
    if T = '' then
    begin
      EmitLine('', 4);
      Exit;
    end;
    P := 1;
    N := Length(T);
    Cur := '';
    while P <= N do
      begin
        Q := Utf8NextPos(T, P);
        Ch := Copy(T, P, Q - P);
        if Ch = #9 then
            Ch := '    ';
        if (Cur <> '') and (TextW(D, Cur + Ch, 13) > MaxW) then
        begin
          { emit up to last space if there is one, to keep Latin words together }
          Best := Cur;
          EmitLine(Best, K);
          Cur := Ch;
        end
        else
            Cur := Cur + Ch;
        P := Q;
      end;
    if Cur <> '' then
        EmitLine(Cur, K)
    else if T <> '' then
        EmitLine(T, K);
  end;
begin
  if not FLearnDirty then
      Exit;
  FLearnDirty := False;
  SetLength(FLearnLines, 0);
  FLearnTotalH := 0;

  if FLearnIndex < Length(WbDocs) then
      Src := ToLF(WbDocs[FLearnIndex].Body)
  else
      Src := ToLF(ImLanguageReference);

  MaxW := RWid(RLearnBody) - 8;
  if MaxW < 200 then
      MaxW := 200;

  RawLines := TStringList.Create;
  try
    RawLines.Text := Src;
    { TStringList.Text normalises line endings; recover raw split to keep blanks }
    RawLines.Clear;
    I := 1;
    J := 1;
    while J <= Length(Src) do
      begin
        if Src[J] = #10 then
        begin
          RawLines.Add(Copy(Src, I, J - I));
          I := J + 1;
        end;
        Inc(J);
      end;
    RawLines.Add(Copy(Src, I, MaxInt));

    SeenTitle := False;
    for I := 0 to RawLines.Count - 1 do
      begin
        Raw := RawLines[I];
        if IsUnderline(Trim(Raw)) then
            Continue;
        Tmp := Trim(Raw);
        if Tmp = '' then
        begin
          EmitLine('', 4);
          Continue;
        end;
        if (not SeenTitle) and (FLearnIndex < Length(WbDocs)) then
        begin
          SeenTitle := True;
          WrapOne(Tmp, 1);
          Continue;
        end;
        if (not SeenTitle) and (FLearnIndex >= Length(WbDocs)) then
        begin
          SeenTitle := True;
          WrapOne(Tmp, 1);
          Continue;
        end;
        if SectionHeading(Raw) then
          Kind := 2
        else if (Copy(Raw, 1, 2) = '  ') and (Copy(TrimLeft(Raw), 1, 1) <> '-') then
          Kind := 3
        else
          Kind := 0;
        if Kind = 3 then
            WrapOne(Raw, 3)
        else
            WrapOne(Tmp, Kind);
      end;
  finally
    RawLines.Free;
  end;
end;

procedure TImLangStudioView.ClampScrolls;
var
  ListH, Rows: Integer;
begin
  { examples }
  if FPanel = spExamples then
    begin
      ListH := Round(RH - ST_STATUS_H - 8 - (ST_TOP_H + 172));
      if ListH < 40 then
          ListH := 40;
      FExampleScroll := EnsureRange(FExampleScroll, 0,
        Max(0, Length(FExampleFilter) * 62 - ListH));
      FExampleScroll := (FExampleScroll div 62) * 62;
    end;
  { styles }
  if FPanel = spStyles then
    begin
      ListH := Round(RH - ST_STATUS_H - 8 - (ST_TOP_H + 214));
      if ListH < 40 then
          ListH := 40;
      Rows := (ImCardStyleCount + 1) div 2;
      FStyleScroll := EnsureRange(FStyleScroll, 0, Max(0, Rows * 94 - ListH));
      if FStyleMode = 1 then
        begin
          ListH := Round(RH - ST_STATUS_H - 8 - (ST_TOP_H + 128));
          if ListH < 40 then
              ListH := 40;
          FTemplateScroll := EnsureRange(FTemplateScroll, 0,
            Max(0, Length(FTemplateVisible) * 62 - ListH));
        end;
    end;
  { inspector }
  FInspScroll := EnsureRange(FInspScroll, 0.0,
    Max(0.0, 830.0 - (RH - ST_TOP_H - ST_STATUS_H)));
  { learning }
  if FModal = smLearn then
    FLearnScroll := EnsureRange(FLearnScroll, 0.0,
      Max(0.0, FLearnTotalH - (RHei(RLearnBody) - 4)));
end;

{ ------------------------------ keyboard fallback ------------------------- }

procedure TImLangStudioView.ApplyUiState(const S: string);
var
  T: string;
begin
  T := Trim(S);
  if T = '' then Exit;
  if FPendingUiState <> '' then
      FPendingUiState := FPendingUiState + ';' + T
  else
      FPendingUiState := T;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ApplyUiStateNow(const S: string);
var
  T: string;
  P, I: Integer;
begin
  T := LowerCase(Trim(S));
  if T = '' then
      Exit;
  { Multiple queued states (e.g. "fontapply;save") run left to right. }
  P := Pos(';', T);
  if P > 0 then
    begin
      ApplyUiStateNow(Trim(Copy(T, 1, P - 1)));
      ApplyUiStateNow(Trim(Copy(T, P + 1, MaxInt)));
      Exit;
    end;
  if T = 'styles' then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    FStyleMode := 0;
    UpdateLayout;
    SyncThumbs;
  end
  else if T = 'templates' then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    FStyleMode := 1;
    UpdateLayout;
    RefreshTemplateFilter;
  end
  else if (T = 'templatehd') or (T = 'templatestory') then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    FStyleMode := 1;
    if T = 'templatehd' then FStyleCatFilter := 'hd'
    else FStyleCatFilter := 'story';
    FTemplateScroll := 0;
    UpdateLayout;
    RefreshTemplateFilter;
  end
  else if T = 'templateform' then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    FStyleMode := 1;
    UpdateLayout;
    RefreshTemplateFilter;
    I := -1;
    while I < ImTemplateCount - 1 do
      begin
        Inc(I);
        if ImTemplateName(I) = 'tpl-hero-classic' then Break;
      end;
    if (I >= 0) and (ImTemplateName(I) = 'tpl-hero-classic') then
      begin
        FTemplateIndex := I;
        OpenTemplateForm(I);
      end;
  end
  else if T = 'tplinsert' then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    FStyleMode := 1;
    UpdateLayout;
    RefreshTemplateFilter;
    I := -1;
    while I < ImTemplateCount - 1 do
      begin
        Inc(I);
        if ImTemplateName(I) = 'tpl-hero-classic' then Break;
      end;
    if (I >= 0) and (ImTemplateName(I) = 'tpl-hero-classic') then
      begin
        FTemplateIndex := I;
        OpenTemplateForm(I);
        InsertStyleForm;
      end;
  end
  else if T = 'about' then
  begin
    FPanel := spAbout;
    FPanelOpen := True;
  end
  else if T = 'examples' then
  begin
    FPanel := spExamples;
    FPanelOpen := True;
  end
  else if T = 'alpha' then
    LoadExample(0)
  else if T = 'fusion' then
    LoadExample(10)
  else if T = 'learn' then
    OpenLearn(0)
  else if T = 'ref' then
    OpenLearn(9)
  else if T = 'color' then
    OpenColorPick
  else if T = 'help' then
    OpenHelp
  else if T = 'diags' then
    OpenDiags
  else if T = 'effects' then
  begin
    FPanel := spEffects;
    FPanelOpen := True;
  end
  else if T = 'layout1' then SetLayoutMode(1)
  else if T = 'layout2' then SetLayoutMode(2)
  else if T = 'layout3' then SetLayoutMode(3)
  else if T = 'layout0' then SetLayoutMode(0)
  else if T = 'styleform' then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    SyncThumbs;
    OpenStyleForm(Max(0, FStyleIndex));
  end
  else if T = 'font' then OpenFontModal
  else if T = 'sdai' then OpenAIModal(0)
  else if T = 'aiai' then OpenAIModal(1)
  else if T = 'auto' then OpenAutoModal
  else if T = 'autorun' then
  begin
    OpenAutoModal;
    FAutoText :=
      '标题: 2026 Q4 经营指标' + #10 +
      '- 营收: 1280万' + #10 +
      '- 活跃用户: 42万' + #10 +
      '- 留存率: 68%' + #10 +
      '- 交付项目: 36' + #10 +
      '- 客户满意度: 96%';
    FAutoIntent := '季度数据看板 汇报 KPI 1080';
    FAutoFocus := 1;
    AutoRunMatching;
  end
  else if T = 'autoindustry' then
  begin
    OpenAutoModal;
    FAutoText :=
      '标题: 市中心医院门诊排班通知' + #10 +
      '正文: 门诊、住院与体检安排，请患者提前预约，医保窗口正常办理。';
    FAutoIntent := '医院医疗通知';
    FAutoFocus := 1;
    AutoRunMatching;
  end
  else if T = 'autoinsert' then
  begin
    OpenAutoModal;
    FAutoText :=
      '标题: 2026 Q4 经营指标' + #10 +
      '- 营收: 1280万' + #10 +
      '- 活跃用户: 42万' + #10 +
      '- 留存率: 68%' + #10 +
      '- 交付项目: 36' + #10 +
      '- 客户满意度: 96%';
    FAutoIntent := '季度数据看板 汇报 KPI 1080';
    FAutoFocus := 1;
    AutoRunMatching;
    if FAutoOk then AutoInsertResult;
  end
  else if T = 'fontgen' then
  begin
    OpenFontModal;
    FFontTab := 1;
    RefreshFontRows(False);
  end
  else if T = 'fontapply' then
  begin
    if FModal <> smFont then OpenFontModal;
    ApplyLibraryFont;
  end
  else if T = 'fontbuildfast' then
  begin
    { Scripted QA hook: run the real Z-FontStudio build path with the fast
      ASCII preset on the currently selected system font. }
    if FModal <> smFont then OpenFontModal;
    FFontTab := 1;
    if not FFontSystemLoaded then LoadSystemFonts;
    FFontPresetId := 'sample-ascii-28';
    RefreshFontRows(False);
    if FFontRowSel < 0 then FFontRowSel := 0;
    BuildSelectedFont;
  end
  else if T = 'save' then
  begin
    if FCurrentFile <> '' then
        DoSaveFile(False);
  end
  else if T = 'cattext' then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    FStyleCatFilter := 'text';
    RefreshStyleFilter;
    SyncThumbs;
  end
  else if (T = 'catdata') or (T = 'cathd') or (T = 'catstory') or (T = 'catskin') then
  begin
    FPanel := spStyles;
    FPanelOpen := True;
    if T = 'catdata' then FStyleCatFilter := 'data'
    else if T = 'cathd' then FStyleCatFilter := 'hd'
    else if T = 'catstory' then FStyleCatFilter := 'story'
    else FStyleCatFilter := 'skin';
    RefreshStyleFilter;
    SyncThumbs;
  end
  else if T = 'nogrid' then
  begin
    FShowGrid := False;
    FShowRulers := True;
  end
  else if T = '100' then
  begin
    FNeedFit := False;
    FFitMode := False;
    UpdateLayout;
    FitPreview;
    ZoomTo(1.0);
  end;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.DoTick(const Dt: Double);
var
  Now_: QWord;
  Pending: string;
begin
  if FPendingUiState <> '' then
  begin
    Pending := FPendingUiState;
    FPendingUiState := '';
    ApplyUiStateNow(Pending);
  end;
  Now_ := GetTickCount64;
  FCaretTime := FCaretTime + Dt;
  if FCaretTime >= 0.5 then
  begin
    FCaretTime := FCaretTime - 0.5;
    FBlinkOn := not FBlinkOn;
    if (FEditorFocused or FColorHexFocus) and (Scene <> nil) then
        Repaint;
  end;
  if FRenderPending and FLive and (Now_ >= FNextRenderAt) then
      RenderNow(False);
  if (FToastUntil <> 0) and (Now_ >= FToastUntil) then
  begin
    FToastUntil := 0;
    FToastTitle := '';
    FToastMsg := '';
    if Scene <> nil then
        Repaint;
  end;
end;

function TImLangStudioView.OpenProject(const Path: string): Boolean;
var
  S: string;
begin
  Result := False;
  if Trim(Path) = '' then
      Exit;
  try
    S := ReadAllText(Path);
  except
    on E: Exception do
    begin
      AddToast('打开失败', E.Message, 2);
      Exit;
    end;
  end;
  FCode := ToLF(S);
  FCurrentFile := ExpandFileName(Path);
  FDisplayName := ExtractFileName(FCurrentFile);
  FDirty := False;
  FCaret := 1;
  FSelAnchor := -1;
  FEditorScroll := 0;
  FUndoCount := 0;
  FRedoCount := 0;
  RebuildLines;
  RenderNow(False);
  Result := True;
end;

procedure TImLangStudioView.DoOpenFile;
var
  Dlg: TOpenDialog;
begin
  if OwnerForm = nil then
      Exit;
  Dlg := TOpenDialog.Create(OwnerForm);
  try
    Dlg.Title := '打开 Z.ImLang 脚本';
    Dlg.Filter := 'Z.ImLang 脚本 (*.ims)|*.ims|文本文件 (*.txt)|*.txt|所有文件 (*.*)|*.*';
    Dlg.Options := [ofFileMustExist, ofEnableSizing];
    if FCurrentFile <> '' then
        Dlg.InitialDir := ExtractFileDir(FCurrentFile);
    if not Dlg.Execute then
        Exit;
    if OpenProject(Dlg.FileName) then
        AddToast('已打开脚本', FDisplayName, 1);
  finally
    Dlg.Free;
  end;
end;

procedure TImLangStudioView.DoSaveFile(AsNew: Boolean);
var
  Dlg: TSaveDialog;
  Target, OldBase, NewCode, Report, Msg, ExeDir: string;
  SearchDirs: array[0..6] of string;
  Copied, Reused, Missing: Integer;
  PkgOK: Boolean;
begin
  Target := FCurrentFile;
  if AsNew or (Target = '') then
  begin
    if OwnerForm = nil then
        Exit;
    Dlg := TSaveDialog.Create(OwnerForm);
    try
      Dlg.Title := '保存 Z.ImLang 工程';
      Dlg.Filter := 'Z.ImLang 工程 (*.ims)|*.ims|文本文件 (*.txt)|*.txt|所有文件 (*.*)|*.*';
      Dlg.DefaultExt := 'ims';
      Dlg.Options := [ofOverwritePrompt, ofEnableSizing];
      if FCurrentFile <> '' then
        begin
          Dlg.InitialDir := ExtractFileDir(FCurrentFile);
          Dlg.FileName := ExtractFileName(FCurrentFile);
        end
      else
          Dlg.FileName := FDisplayName;
      if not Dlg.Execute then
          Exit;
      Target := Dlg.FileName;
    finally
      Dlg.Free;
    end;
  end;
  if Target = '' then Exit;
  Target := ExpandFileName(Target);
  OldBase := '';
  if FCurrentFile <> '' then
      OldBase := ExtractFileDir(ExpandFileName(FCurrentFile));
  ExeDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  if FFontLibraryDir = '' then
      FFontLibraryDir := StudioFontLibraryDir;
  SearchDirs[0] := OldBase;
  SearchDirs[1] := FDataDir;
  SearchDirs[2] := FFontLibraryDir;
  SearchDirs[3] := ExeDir + 'fonts';
  SearchDirs[4] := ExeDir + 'data' + PathDelim + 'fonts';
  SearchDirs[5] := IncludeTrailingPathDelimiter(FDataDir) + '..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'fonts';
  SearchDirs[6] := ExeDir + 'tools';

  NewCode := FCode;
  Copied := 0; Reused := 0; Missing := 0;
  PkgOK := True;
  try
    PkgOK := ImPackageProjectFonts(NewCode, Target, OldBase, SearchDirs,
      Report, Copied, Reused, Missing);
  except
    on E: Exception do
    begin
      PkgOK := False;
      Missing := Missing + 1;
      Report := '字体打包异常：' + E.Message;
    end;
  end;
  try
    WriteAllText(Target, NewCode);
  except
    on E: Exception do
    begin
      AddToast('保存失败', E.Message, 2);
      Exit;
    end;
  end;
  if NewCode <> FCode then
    begin
      FCode := NewCode;
      if FCaret > Length(FCode) + 1 then FCaret := Length(FCode) + 1;
      if FSelAnchor > Length(FCode) then FSelAnchor := -1;
      RebuildLines;
    end;
  FCurrentFile := Target;
  FDisplayName := ExtractFileName(Target);
  FDirty := False;
  if (Copied = 0) and (Reused = 0) and (Missing = 0) then
      Msg := FDisplayName + ' · 未引用 .zFont 字体'
  else
    begin
      Msg := FDisplayName + ' · 字体随工程：';
      if Copied > 0 then Msg := Msg + '复制 ' + IntToStr(Copied) + ' ';
      if Reused > 0 then Msg := Msg + '复用 ' + IntToStr(Reused) + ' ';
      if Missing > 0 then Msg := Msg + '缺失 ' + IntToStr(Missing);
      Msg := Trim(Msg);
    end;
  if (not PkgOK) or (Missing > 0) then
      AddToast('已保存工程（字体未完全打包）', Msg + ' · ' + Report, 2)
  else
      AddToast('已保存工程', Msg, 1);
  RenderNow(False);
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.DoExportCurrent;
var
  Dlg: TSaveDialog;
  Target, Ext, Base, FilterStr: string;
  Ras: TMRaster;
  Res: TImExportResult;
  I: Integer;
begin
  if FPreviewRaster = nil then
      RenderNow(False);
  if FPreviewRaster = nil then
    begin
      AddToast('无法导出', '当前没有可导出的渲染结果', 2);
      Exit;
    end;
  if OwnerForm = nil then
      Exit;
  FilterStr := '';
  for I := 0 to High(FmtKeys) do
    FilterStr := FilterStr + FmtLabels[I] + ' (*.' + FmtOutExts[I] + ')|*.' + FmtOutExts[I] + '|';
  FilterStr := FilterStr + '所有文件 (*.*)|*.*';
  Dlg := TSaveDialog.Create(OwnerForm);
  try
    Dlg.Title := '导出 ' + FmtLabels[FFormatIndex] + ' 图片';
    Dlg.Filter := FilterStr;
    Dlg.FilterIndex := FFormatIndex + 1;
    Dlg.DefaultExt := FmtOutExts[FFormatIndex];
    Dlg.Options := [ofOverwritePrompt, ofEnableSizing];
    Base := ChangeFileExt(FDisplayName, '');
    if Base = '' then
        Base := 'imlang';
    Ext := FmtOutExts[FFormatIndex];
    if (FmtKeys[FFormatIndex] = 'png24') or (FmtKeys[FFormatIndex] = 'bmp24') then
        Dlg.FileName := Base + '_24.' + Ext
    else if FmtKeys[FFormatIndex] = 'webplossy' then
        Dlg.FileName := Base + '_lossy.' + Ext
    else
        Dlg.FileName := Base + '.' + Ext;
    if not Dlg.Execute then
        Exit;
    Target := Dlg.FileName;
  finally
    Dlg.Free;
  end;
  Ras := FPreviewRaster;
  if ImExportRaster(Ras, Target, FmtKeys[FFormatIndex], FQuality, FMatte, Res) then
  begin
    if (not FmtKeepsAlpha[FFormatIndex]) and FPreviewHasAlpha then
        AddToast('已导出 ' + Res.Format,
          ExtractFileName(Target) + ' · ' + IntToStr(Res.Bytes) + ' B · 透明区已合成底色 ' + FormatHex(FMatte, False), 1)
    else
        AddToast('已导出 ' + Res.Format,
          ExtractFileName(Target) + ' · ' + IntToStr(Res.Bytes) + ' B', 1);
  end
  else
      AddToast('导出失败', ExtractFileName(Target) + ' · ' + Res.Note, 2);
end;

procedure TImLangStudioView.DoExportAllFormats;
var
  Dlg: TSaveDialog;
  Base, Target: string;
  Files: TImStringArray;
  N, I: Integer;
begin
  if FPreviewRaster = nil then
      RenderNow(False);
  if FPreviewRaster = nil then
    begin
      AddToast('无法导出', '当前没有可导出的渲染结果', 2);
      Exit;
    end;
  if OwnerForm = nil then
      Exit;
  Dlg := TSaveDialog.Create(OwnerForm);
  try
    Dlg.Title := '导出全部 9 种格式（选择基础文件名）';
    Dlg.Filter := '任意文件名 (*.*)|*.*';
    Dlg.DefaultExt := 'png';
    Dlg.Options := [ofOverwritePrompt, ofEnableSizing];
    Base := ChangeFileExt(FDisplayName, '');
    if Base = '' then
        Base := 'imlang';
    Dlg.FileName := Base + '.png';
    if not Dlg.Execute then
        Exit;
    Target := ChangeFileExt(Dlg.FileName, '');
  finally
    Dlg.Free;
  end;
  N := ImExportAll(FPreviewRaster, Target, FQuality, FMatte, Files);
  if N > 0 then
      AddToast('已导出全部格式', IntToStr(N) + ' 个文件 · ' + ExtractFileDir(Target), 1)
  else
      AddToast('导出全部失败', '没有文件写出，请检查目录权限', 2);
  if (N > 0) and (Length(Files) > 0) then
      FLastMsg := '已导出 ' + IntToStr(N) + ' 个文件到 ' + ExtractFileDir(Target);
  I := N;
  if I < 0 then ;
end;

procedure TImLangStudioView.ToggleRulers;
begin
  FShowRulers := not FShowRulers;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ToggleGrid;
begin
  FShowGrid := not FShowGrid;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ToggleChecker;
begin
  FShowChecker := not FShowChecker;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.FitPreview;
var
  CW, CH, Z, Pad: TDEFloat;
begin
  CW := RWid(RCanvas);
  CH := RHei(RCanvas);
  if (CW <= 10) or (CH <= 10) then
      Exit;
  if (FPreviewRaster = nil) or (FPreviewW <= 0) or (FPreviewH <= 0) then
  begin
    FZoom := 1.0;
    FOriginX := RX0(RCanvas) + CW / 2;
    FOriginY := RY0(RCanvas) + CH / 2;
    FFitMode := True;
    FNeedFit := False;
    Exit;
  end;
  Pad := 42;
  Z := Min((CW - 2 * Pad) / FPreviewW, (CH - 2 * Pad) / FPreviewH);
  Z := EnsureRange(Z, 0.1, 4.0);
  FZoom := Z;
  FOriginX := RX0(RCanvas) + (CW - FPreviewW * FZoom) / 2;
  FOriginY := RY0(RCanvas) + (CH - FPreviewH * FZoom) / 2;
  FFitMode := True;
  FNeedFit := False;
end;

procedure TImLangStudioView.SetZoomAt(const NewZoom: Double; const PX,
  PY: TDEFloat);
var
  Z, DX, DY: Double;
begin
  Z := EnsureRange(NewZoom, 0.1, 4.0);
  if FZoom <= 0.0001 then
      FZoom := 1.0;
  DX := (PX - FOriginX) / FZoom;
  DY := (PY - FOriginY) / FZoom;
  FZoom := Z;
  FOriginX := PX - DX * Z;
  FOriginY := PY - DY * Z;
  FFitMode := False;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.ZoomCenter(NewZoom: Double);
begin
  if (RWid(RCanvas) <= 1) or (RHei(RCanvas) <= 1) then
    begin
      FZoom := EnsureRange(NewZoom, 0.1, 4.0);
      Exit;
    end;
  SetZoomAt(NewZoom, RX0(RCanvas) + RWid(RCanvas) / 2,
    RY0(RCanvas) + RHei(RCanvas) / 2);
end;

procedure TImLangStudioView.ZoomStep(Dir: Integer);
begin
  if Dir > 0 then
      ZoomCenter(FZoom * 1.2)
  else
      ZoomCenter(FZoom / 1.2);
end;

procedure TImLangStudioView.ZoomTo(Z: Double);
begin
  ZoomCenter(Z);
end;

function TImLangStudioView.QualityEnabled: Boolean;
begin
  Result := (FFormatIndex >= 0) and (FFormatIndex <= High(FmtKeys)) and
    ((FmtKeys[FFormatIndex] = 'jpg') or (FmtKeys[FFormatIndex] = 'webplossy'));
end;

procedure TImLangStudioView.SetQualityFromX(X: TDEFloat);
var
  L, W: TDEFloat;
begin
  L := RX0(RInspQualityTrack);
  W := RWid(RInspQualityTrack);
  if W <= 0 then
      Exit;
  FQuality := EnsureRange(Round(EnsureRange((X - L) / W, 0.0, 1.0) * 99) + 1, 1, 100);
end;

function TImLangStudioView.ActiveModal: Boolean;
begin
  Result := FModal <> smNone;
end;

{ ------------------------------ layout ------------------------------------ }

procedure TImLangStudioView.UpdateLayout;
var
  W, H, WorkY, WorkH, LibW, InsW, CenterX, CenterW, EditorW: TDEFloat;
  X, Y, CW, CH, CellW, CellH, TW, ZW, QS, Gap, ModalW, ModalH, MX, MY: TDEFloat;
  I, J: Integer;
begin
  W := Width;
  H := Height;
  if W <= 0 then W := 1600;
  if H <= 0 then H := 1000;
  RW := W;
  RH := H;
  WorkY := ST_TOP_H;
  WorkH := H - ST_TOP_H - ST_STATUS_H;
  if WorkH < 100 then WorkH := 100;

  RTop := UIRectWH(0, 0, W, ST_TOP_H);
  RStatus := UIRectWH(0, H - ST_STATUS_H, W, ST_STATUS_H);
  RStatusMcp := UIRectWH(296, RY0(RStatus) + 3, 160, ST_STATUS_H - 6);
  RRail := UIRectWH(0, WorkY, ST_RAIL_W, WorkH);
  RRailHelp := UIRectWH(8, H - ST_STATUS_H - 48, 40, 40);

  if FLayoutMode = 3 then
    begin
      LibW := 0;
      InsW := 0;
    end
  else
    begin
      if FPanelOpen then LibW := ST_LIB_W else LibW := 0;
      if FLayoutMode = 1 then InsW := 268
      else InsW := EnsureRange(FInspW, 260, 360);
    end;

  RLib := UIRectWH(ST_RAIL_W, WorkY, LibW, WorkH);
  RPanelBody := UIRectWH(ST_RAIL_W, WorkY + 56, LibW, Max(0, WorkH - 56));

  RInspector := UIRectWH(W - InsW, WorkY, InsW, WorkH);

  CenterX := ST_RAIL_W + LibW;
  CenterW := RX0(RInspector) - CenterX;
  if CenterW < 260 then CenterW := 260;
  if FLayoutMode = 2 then
    begin
      EditorW := EnsureRange(WorkH * FStackRatio, 180, Max(200, WorkH - 220));
      REditor := UIRectWH(CenterX, WorkY, CenterW, EditorW);
      RPreview := UIRectWH(CenterX, WorkY + EditorW, CenterW, WorkH - EditorW);
    end
  else
    begin
      if FLayoutMode = 1 then
          FEditorRatio := EnsureRange(FEditorRatio, 0.22, 0.38)
      else if FLayoutMode = 3 then
          FEditorRatio := EnsureRange(FEditorRatio, 0.24, 0.55)
      else
          FEditorRatio := EnsureRange(FEditorRatio, 0.28, 0.62);
      EditorW := Round(CenterW * FEditorRatio);
      EditorW := EnsureRange(EditorW, 300, CenterW - 300);
      if EditorW < 300 then
          EditorW := Max(220, CenterW * 0.4);
      REditor := UIRectWH(CenterX, WorkY, EditorW, WorkH);
      RPreview := UIRectWH(CenterX + EditorW, WorkY, CenterW - EditorW, WorkH);
    end;

  { top bar buttons, laid out from the right }
  X := W - 16;
  RTopRender := UIRectWH(X - 126, 11, 126, 34); X := X - 126 - 8;
  RTopLive := UIRectWH(X - 68, 11, 68, 34); X := X - 68 - 8;
  RTopExport := UIRectWH(X - 74, 11, 74, 34); X := X - 74 - 8;
  RTopExportAll := UIRectWH(X - 88, 11, 88, 34); X := X - 88 - 12;
  RTopHelp := UIRectWH(X - 66, 11, 66, 34); X := X - 66 - 16;
  RTopSave := UIRectWH(X - 66, 11, 66, 34); X := X - 66 - 8;
  RTopOpen := UIRectWH(X - 66, 11, 66, 34); X := X - 66 - 8;
  RTopFont := UIRectWH(X - 56, 11, 56, 34); X := X - 56 - 8;
  RTopAuto := UIRectWH(X - 78, 11, 78, 34); X := X - 78 - 6;
  RTopAI := UIRectWH(X - 66, 11, 66, 34); X := X - 66 - 6;
  RTopSD := UIRectWH(X - 66, 11, 66, 34); X := X - 66 - 8;
  RTopPopout := UIRectWH(X - 78, 11, 78, 34); X := X - 78 - 8;
  RTopLayout := UIRectWH(X - 88, 11, 88, 34); X := X - 88 - 12;
  RTopPanel := UIRectWH(226, 12, 32, 32);

  { search box and clear button inside library panel }
  RSearchBox := UIRectWH(ST_RAIL_W + 12, WorkY + 56, Max(40, LibW - 24), 34);
  RSearchClear := UIRectWH(ST_RAIL_W + LibW - 38, WorkY + 62, 22, 22);

  { editor }
  REditorTabBar := UIRectWH(RX0(REditor), WorkY, RWid(REditor), 36);
  RDiagBar := UIRectWH(RX0(REditor), RY1(REditor) - 28, RWid(REditor), 28);
  FEditorTextX := RX0(REditor) + 58;
  FEditorTextTop := RY0(REditorTabBar) + 36 + 10;
  FEditorTextBottom := RY0(RDiagBar) - 4;
  FEditorTextW := RWid(REditor) - 58 - 16;
  if FEditorTextW < 120 then FEditorTextW := 120;

  { preview (follows RPreview so stacked / focus layouts work too) }
  FPrevX := RX0(RPreview);
  FPrevY := RY0(RPreview);
  RPrevToolbar := UIRectWH(FPrevX, FPrevY, RWid(RPreview), 42);
  RPrevCorner := UIRectWH(FPrevX, FPrevY + 42, 26, 26);
  RPrevRulerH := UIRectWH(FPrevX + 26, FPrevY + 42, RWid(RPreview) - 26, 26);
  RPrevRulerV := UIRectWH(FPrevX, FPrevY + 42 + 26, 26, RHei(RPreview) - 42 - 26);
  RCanvas := UIRectWH(FPrevX + 26, FPrevY + 42 + 26,
    RWid(RPreview) - 26, RHei(RPreview) - 42 - 26);

  X := RX1(RPrevToolbar) - 10;
  RPrevBtnChecker := UIRectWH(X - 48, FPrevY + 8, 48, 26); X := X - 48 - 6;
  RPrevBtnGrid := UIRectWH(X - 44, FPrevY + 8, 44, 26); X := X - 44 - 6;
  RPrevBtnRulers := UIRectWH(X - 44, FPrevY + 8, 44, 26); X := X - 44 - 12;
  RPrevBtnFit := UIRectWH(X - 46, FPrevY + 8, 46, 26); X := X - 46 - 6;
  RPrevBtnPlus := UIRectWH(X - 28, FPrevY + 8, 28, 26); X := X - 28 - 2;
  RPrevBtn100 := UIRectWH(X - 50, FPrevY + 8, 50, 26); X := X - 50 - 2;
  RPrevBtnMinus := UIRectWH(X - 28, FPrevY + 8, 28, 26);

  { inspector content (supports vertical scroll) }
  X := RX0(RInspector) + 16;
  CW := RWid(RInspector) - 32;
  Y := WorkY + 16 - FInspScroll;
  CellW := (CW - 16) / 3;
  CellH := 52;
  Y := Y + 34; { leave the section title at scroll-adjusted Y + 16 }
  for J := 0 to 2 do
    for I := 0 to 2 do
      RInspFmt[J * 3 + I] := UIRectWH(X + I * (CellW + 8), Y + J * (CellH + 8), CellW, CellH);
  Y := Y + 3 * CellH + 16 + 8;

  RInspQualityHit := UIRectWH(X, Y + 22, CW - 42, 28);
  RInspQualityTrack := UIRectWH(X, Y + 33, CW - 46, 6);
  Y := Y + 58;

  RInspSwatch := UIRectWH(X, Y + 21, 36, 36);
  RInspMatteText := UIRectWH(X + 46, Y + 18, CW - 46 - 78, 42);
  RInspPick := UIRectWH(X + CW - 70, Y + 23, 70, 32);
  Y := Y + 68;

  QS := 22;
  Gap := (CW - 9 * QS) / 8;
  for I := 0 to 8 do
    RInspQuick[I] := UIRectWH(X + I * (QS + Gap), Y, QS, QS);
  Y := Y + QS + 12;

  RInspAlphaHint := UIRectWH(X, Y, CW, 46);
  Y := Y + 56;
  RInspExport := UIRectWH(X, Y, CW, 34);
  Y := Y + 42;
  RInspExportAll := UIRectWH(X, Y, CW, 34);
  Y := Y + 56; { leaves space for section 2 header }

  Y := Y + 26;
  TW := (CW - 8) / 2;
  for I := 0 to 3 do
    RInspToggles[I] := UIRectWH(X + (I mod 2) * (TW + 8), Y + (I div 2) * 38, TW, 32);
  Y := Y + 76 + 8;
  ZW := (CW - 18) / 4;
  for I := 0 to 3 do
    RInspZoom[I] := UIRectWH(X + I * (ZW + 6), Y, ZW, 28);
  Y := Y + 28 + 24;
  RInspDoc := UIRectWH(X, Y + 24, CW, 86);

  { colour picker modal }
  RModal := UIRectWH((W - ST_MODAL_COLOR_W) / 2, (H - ST_MODAL_COLOR_H) / 2,
    ST_MODAL_COLOR_W, ST_MODAL_COLOR_H);
  MX := RX0(RModal); MY := RY0(RModal);
  RColorSV := UIRectWH(MX + 26, MY + 66, 280, 180);
  RColorHue := UIRectWH(MX + 26, MY + 262, 280, 14);
  RColorAlpha := UIRectWH(MX + 26, MY + 294, 280, 14);
  RColorOld := UIRectWH(MX + 330, MY + 88, 92, 44);
  RColorNew := UIRectWH(MX + 432, MY + 88, 92, 44);
  RColorHex := UIRectWH(MX + 330, MY + 162, 196, 34);
  for I := 0 to 19 do
    RColorPresets[I] := UIRectWH(MX + 26 + (I mod 10) * 30, MY + 350 + (I div 10) * 30, 24, 24);
  RColorApply := UIRectWH(MX + ST_MODAL_COLOR_W - 26 - 118, MY + ST_MODAL_COLOR_H - 24 - 34, 118, 34);
  RColorCancel := UIRectWH(RX0(RColorApply) - 10 - 86, MY + ST_MODAL_COLOR_H - 24 - 34, 86, 34);
  RColorClose := UIRectWH(MX + ST_MODAL_COLOR_W - 44, MY + 12, 30, 30);

  { learning centre modal }
  ModalW := Min(1040, Max(760, W - 200));
  ModalH := Min(720, Max(520, H - 140));
  RLearnModal := UIRectWH((W - ModalW) / 2, (H - ModalH) / 2, ModalW, ModalH);
  RLearnClose := UIRectWH(RX1(RLearnModal) - 46, RY0(RLearnModal) + 12, 32, 32);
  RLearnUse := UIRectWH(RX0(RLearnClose) - 8 - 120, RY0(RLearnModal) + 12, 120, 32);
  RLearnBody := UIRectWH(RX0(RLearnModal) + 224 + 28, RY0(RLearnModal) + 74,
    ModalW - 224 - 56, ModalH - 74 - 40);

  { help modal }
  RHelpModal := UIRectWH((W - 820) / 2, (H - 600) / 2, 820, 600);
  RHelpClose := UIRectWH(RX1(RHelpModal) - 44, RY0(RHelpModal) + 12, 30, 30);

  { diagnostics modal }
  RDiagsModal := UIRectWH((W - 680) / 2, (H - 440) / 2, 680, 440);
  RDiagsClose := UIRectWH(RX1(RDiagsModal) - 44, RY0(RDiagsModal) + 12, 30, 30);

  { style/template mode tabs inside library header }
  FStyleTabRects[0] := UIRectWH(RX0(RLib) + 78, ST_TOP_H + 29, 78, 18);
  FStyleTabRects[1] := UIRectWH(RX0(RLib) + 160, ST_TOP_H + 29, 78, 18);

  { style category chips inside library panel: 8 chips in two rows of 4 }
  CW := (RWid(RLib) - 24 - 18) / 4;
  for I := 0 to 7 do
    if FStyleMode = 0 then
      FStyleCatRects[I] := UIRectWH(RX0(RLib) + 12 + (I mod 4) * (CW + 6),
        ST_TOP_H + 194 + (I div 4) * 30, CW, 24)
    else
      FStyleCatRects[I] := UIRectWH(RX0(RLib) + 12 + (I mod 4) * (CW + 6),
        ST_TOP_H + 64 + (I div 4) * 30, CW, 24);

  { style form modal }
  ModalW := 640;
  ModalH := EnsureRange(160 + Length(FStyleFieldNames) * 40, 360, Max(380, H - 80));
  RStyleModal := UIRectWH((W - ModalW) / 2, (H - ModalH) / 2, ModalW, ModalH);
  RStyleClose := UIRectWH(RX1(RStyleModal) - 44, RY0(RStyleModal) + 12, 30, 30);
  RStyleInsert := UIRectWH(RX1(RStyleModal) - 24 - 152, RY1(RStyleModal) - 24 - 36, 152, 36);
  RStyleReset := UIRectWH(RX0(RStyleInsert) - 10 - 96, RY1(RStyleModal) - 24 - 36, 96, 36);
  SetLength(FSFFieldRects, Length(FStyleFieldNames));
  for I := 0 to High(FStyleFieldNames) do
    FSFFieldRects[I] := UIRectWH(RX0(RStyleModal) + 152, RY0(RStyleModal) + 92 + I * 40,
      ModalW - 180, 32);

  { AI / zSD integration modal }
  ModalW := 680;
  ModalH := 340;
  RAIModal := UIRectWH((W - ModalW) / 2, (H - ModalH) / 2, ModalW, ModalH);
  RAIClose := UIRectWH(RX1(RAIModal) - 44, RY0(RAIModal) + 12, 30, 30);
  RAIPrompt := UIRectWH(RX0(RAIModal) + 24, RY0(RAIModal) + 120, ModalW - 48, 72);
  RAISD := UIRectWH(RX0(RAIModal) + 24, RY1(RAIModal) - 64, 190, 38);
  RAICompose := UIRectWH(RX1(RAIModal) - 24 - 220, RY1(RAIModal) - 64, 220, 38);

  { auto match modal (v1.10) }
  ModalW := Min(840, Max(720, W - 120));
  ModalH := Min(620, Max(520, H - 100));
  RAutoModal := UIRectWH((W - ModalW) / 2, (H - ModalH) / 2, ModalW, ModalH);
  X := RX0(RAutoModal); Y := RY0(RAutoModal);
  RAutoClose := UIRectWH(X + ModalW - 44, Y + 12, 30, 30);
  RAutoPath := UIRectWH(X + 24, Y + 122, ModalW - 48 - 182, 34);
  RAutoDir := UIRectWH(RX1(RAutoPath) + 8, Y + 122, 82, 34);
  RAutoFile := UIRectWH(RX1(RAutoDir) + 6, Y + 122, 82, 34);
  RAutoText := UIRectWH(X + 24, Y + 184, ModalW - 48, 86);
  RAutoIntent := UIRectWH(X + 24, Y + 298, ModalW - 48, 34);
  RAutoResultBox := UIRectWH(X + 24, Y + 346, ModalW - 48, ModalH - 346 - 70);
  RAutoInsert := UIRectWH(X + ModalW - 24 - 184, Y + ModalH - 54, 184, 38);
  RAutoRun := UIRectWH(RX0(RAutoInsert) - 10 - 152, Y + ModalH - 54, 152, 38);

  { font library / Z-FontStudio modal }
  ModalW := Min(940, Max(760, W - 100));
  ModalH := Min(660, Max(540, H - 110));
  RFontModal := UIRectWH((W - ModalW) / 2, (H - ModalH) / 2, ModalW, ModalH);
  X := RX0(RFontModal); Y := RY0(RFontModal);
  RFontClose := UIRectWH(X + ModalW - 46, Y + 12, 30, 30);
  RFontTabLib := UIRectWH(X + 160, Y + 14, 132, 34);
  RFontTabGen := UIRectWH(X + 298, Y + 14, 132, 34);
  RFontRescan := UIRectWH(X + ModalW - 24 - 96, Y + 66, 96, 34);
  RFontSearch := UIRectWH(X + 24, Y + 66, ModalW - 48 - 106, 34);
  RFontSearchClear := UIRectWH(RX1(RFontSearch) - 34, Y + 70, 28, 26);
  CW := Floor((ModalW - 48) * 0.46);
  CH := Y + ModalH - 88 - (Y + 114) - 8;
  RFontList := UIRectWH(X + 24, Y + 114, CW, CH);
  RFontDetail := UIRectWH(X + 24 + CW + 16, Y + 114, ModalW - 48 - CW - 16, CH);
  RFontPrimary := UIRectWH(X + ModalW - 24 - 224, Y + ModalH - 58, 224, 38);
  CW := (RWid(RFontDetail) - 20 - 18) / 4;
  for I := 0 to 3 do
    RFontAliasBtn[I] := UIRectWH(RX0(RFontDetail) + 10 + I * (CW + 6),
      RY1(RFontDetail) - 48, CW, 32);
  X := RX0(RFontDetail) + 10;
  Y := RY0(RFontDetail) + 158;
  CW := (RWid(RFontDetail) - 20 - 10) / 2;
  for I := 0 to 5 do
    RFontPresetBtn[I] := UIRectWH(X + (I mod 2) * (CW + 10),
      Y + (I div 2) * 68, CW, 58);
end;

function StudioQuote(const S: string): string;
begin
  Result := '"' + StringReplace(StringReplace(S, '\', '\\', [rfReplaceAll]),
    '"', '\"', [rfReplaceAll]) + '"';
end;

function StudioJsonReadQuoted(const J: string; var P: Integer; out V: string): Boolean;
var
  C: Char;
  H: string;
  Code: Integer;
begin
  Result := False;
  V := '';
  if (P > Length(J)) or (J[P] <> '"') then Exit;
  Inc(P);
  while P <= Length(J) do
    begin
      C := J[P];
      if C = '"' then
        begin
          Inc(P);
          Exit(True);
        end;
      if C = '\' then
        begin
          Inc(P);
          if P > Length(J) then Exit;
          C := J[P];
          case C of
            'n': V := V + #10;
            'r': V := V + #13;
            't': V := V + #9;
            'b': V := V + #8;
            'f': V := V + #12;
            'u':
              begin
                if P + 4 <= Length(J) then
                  begin
                    H := Copy(J, P + 1, 4);
                    Code := StrToIntDef('$' + H, -1);
                    if Code >= 0 then
                        V := V + UTF8Encode(UnicodeString(WideChar(Code)));
                    Inc(P, 4);
                  end;
              end;
          else
            V := V + C;
          end;
        end
      else
          V := V + C;
      Inc(P);
    end;
end;

function StudioJsonValuePos(const J, Key: string; out P: Integer): Boolean;
var
  K: string;
  Q: Integer;
begin
  Result := False;
  K := '"' + Key + '"';
  Q := Pos(K, J);
  if Q <= 0 then Exit;
  Inc(Q, Length(K));
  while (Q <= Length(J)) and (J[Q] in [' ', #9, #10, #13]) do Inc(Q);
  if (Q > Length(J)) or (J[Q] <> ':') then Exit;
  Inc(Q);
  while (Q <= Length(J)) and (J[Q] in [' ', #9, #10, #13]) do Inc(Q);
  P := Q;
  Result := True;
end;

function StudioJsonGetStr(const J, Key: string): string;
var
  P: Integer;
begin
  Result := '';
  if not StudioJsonValuePos(J, Key, P) then Exit;
  if (P <= Length(J)) and (J[P] = '"') then
      StudioJsonReadQuoted(J, P, Result);
end;

procedure StudioJsonGetStrArray(const J, Key: string; L: TStringList);
var
  P, Q: Integer;
  V: string;
  K: string;
begin
  if L = nil then Exit;
  K := '"' + Key + '"';
  Q := Pos(K, J);
  if Q <= 0 then Exit;
  Inc(Q, Length(K));
  while (Q <= Length(J)) and (J[Q] in [' ', #9, #10, #13]) do Inc(Q);
  if (Q > Length(J)) or (J[Q] <> ':') then Exit;
  Inc(Q);
  while (Q <= Length(J)) and (J[Q] in [' ', #9, #10, #13]) do Inc(Q);
  if (Q > Length(J)) or (J[Q] <> '[') then Exit;
  Inc(Q);
  while Q <= Length(J) do
    begin
      while (Q <= Length(J)) and (J[Q] in [' ', #9, #10, #13, ',']) do Inc(Q);
      if Q > Length(J) then Break;
      if J[Q] = ']' then Break;
      if J[Q] <> '"' then
        begin
          Inc(Q);
          Continue;
        end;
      P := Q;
      if not StudioJsonReadQuoted(J, P, V) then Break;
      L.Add(V);
      Q := P;
    end;
end;

function StudioFormatBytes(B: Int64): string;
begin
  if B >= 1024 * 1024 then
      Result := Format('%.1f MB', [B / (1024 * 1024)])
  else if B >= 1024 then
      Result := Format('%.0f KB', [B / 1024])
  else
      Result := IntToStr(B) + ' B';
end;

function StudioFileBytes(const FN: string): Int64;
var
  F: TFileStream;
begin
  Result := 0;
  try
    F := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
    try
      Result := F.Size;
    finally
      F.Free;
    end;
  except
    Result := 0;
  end;
end;

function StudioTrimUTF8Last(const S: string): string;
var
  L: Integer;
begin
  Result := S;
  L := Length(Result);
  if L = 0 then Exit;
  while (L > 1) and ((Ord(Result[L]) and $C0) = $80) do Dec(L);
  Delete(Result, L, MaxInt);
end;

function StudioDefaultField(const Field, Style, DataDir: string): string;
begin
  Result := ImStyleSampleField(Style, Field, DataDir);
  if Result = '' then
    begin
      if LowerCase(Trim(Field)) = 'theme' then Result := 'ocean'
      else if LowerCase(Trim(Field)) = 'out' then Result := Style + '_card.png';
    end;
end;

procedure TImLangStudioView.AppendScriptSnippet(const Src, Msg: string);
begin
  PushUndo;
  if (FCode <> '') and (FCode[Length(FCode)] <> #10) then
      FCode := FCode + #10;
  if FCode <> '' then
      FCode := FCode + #10;
  FCode := FCode + Src + #10;
  FCaret := Length(FCode) + 1;
  FSelAnchor := -1;
  AfterCodeChange;
  RenderNow(False);
  AddToast('已插入脚本', Msg, 1);
end;

procedure TImLangStudioView.CopyLivePreview(const P: string);
var
  SrcS, DstS: TFileStream;
begin
  try
    SrcS := TFileStream.Create(P, fmOpenRead or fmShareDenyNone);
    try
      DstS := TFileStream.Create(FLivePreviewFile, fmCreate);
      try
        if SrcS.Size > 0 then
            DstS.CopyFrom(SrcS, 0);
      finally
        DstS.Free;
      end;
    finally
      SrcS.Free;
    end;
  except
    { pop-out preview is optional; never let a copy failure break rendering }
  end;
end;

function StudioExtractCode(const S: string): string;
var
  P, Q: Integer;
  T: string;
begin
  T := S;
  P := Pos('```', T);
  if P > 0 then
    begin
      Inc(P, 3);
      Q := Pos('```', Copy(T, P, Length(T)));
      if Q > 0 then
          T := Copy(T, P, Q - 1)
      else
          T := Copy(T, P, Length(T));
      P := Pos(#10, T);
      if P > 0 then T := Copy(T, P + 1, Length(T));
    end;
  T := StringReplace(T, #13#10, #10, [rfReplaceAll]);
  T := StringReplace(T, #13, #10, [rfReplaceAll]);
  Result := Trim(T);
end;

procedure TImLangStudioView.OpenAIModal(Kind: Integer);
var
  Info, Err: string;
begin
  FAIKind := Kind;
  FAIPrompt := '';
  FAIBusy := False;
  FAIOk := False;
  Info := '';
  Err := '';
  if ImSDHealth('', '', Info, Err) then
      FAIStatus := 'zSD 在线 · ' + Info
  else
      FAIStatus := 'zSD 离线 · ' + Err + '（请先启动 zSD Studio，端口 8795）';
  Info := '';
  Err := '';
  if ImLLMHealth('', '', Info, Err) then
      FAIStatus := FAIStatus + '   |   LLM 在线 · ' + Info
  else
      FAIStatus := FAIStatus + '   |   LLM 未发现';
  FDrag := drNone;
  FModal := smAI;
  UpdateLayout;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.AIModalAction(Compose: Boolean);
var
  Prompt, Src, Err, Info: string;
  Cfg: TImLLMConfig;
  LLMRes: TImLLMResult;
  Sys: string;
begin
  if FAIBusy then Exit;
  Prompt := Trim(FAIPrompt);
  if Prompt = '' then
    begin
      FAIStatus := '请先输入提示词';
      FAIOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
  if not Compose then
    begin
      Src := 'sd_image "' + StudioQuote(Prompt) + '" out="sd_image.png" model=sd-turbo width=512 height=512 steps=4 draw=false';
      CloseModal;
      AppendScriptSnippet(Src, '已调用 zSD 生成图片，见实时预览');
      if not FLastOK then
        begin
          FAIOk := False;
          FAIStatus := 'zSD 调用失败：' + FLastMsg;
        end;
      Exit;
    end;

  FAIBusy := True;
  FAIOk := False;
  FAIStatus := '正在请求 LLM 编排脚本…';
  if Scene <> nil then Repaint;
  if not ImLLMResolveConfig(Cfg, Err) then
    begin
      FAIBusy := False;
      FAIStatus := 'LLM 未连接：' + Err;
      if Scene <> nil then Repaint;
      Exit;
    end;
  Sys := ImComposeSystemPrompt('', '', 1200, 630);
  if not ImLLMChat(Cfg, Sys, Prompt, 1200, LLMRes) then
    begin
      FAIBusy := False;
      FAIStatus := 'LLM 调用失败：' + Copy(LLMRes.Error, 1, 120);
      if Scene <> nil then Repaint;
      Exit;
    end;
  Src := StudioExtractCode(LLMRes.Text);
  if Src = '' then
    begin
      FAIBusy := False;
      FAIStatus := 'LLM 返回了空脚本';
      if Scene <> nil then Repaint;
      Exit;
    end;
  FAIBusy := False;
  FAIOk := True;
  Info := LLMRes.Model;
  CloseModal;
  PushUndo;
  FCode := Src + #10;
  FCaret := Length(FCode) + 1;
  FSelAnchor := -1;
  AfterCodeChange;
  RenderNow(False);
  AddToast('AI 编排完成', '模型 ' + Info + ' 已生成 ImLang 脚本并渲染', 1);
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.OpenAutoModal;
begin
  FAutoPath := '';
  FAutoText := '';
  FAutoIntent := '';
  FAutoStatus := '选择数据文件夹或文件，或粘贴文本 / 数据，然后点击「开始匹配」';
  FAutoFocus := 0;
  FAutoBusy := False;
  FAutoOk := False;
  FAutoResult := Default(TImAutoResult);
  FDrag := drNone;
  FModal := smAuto;
  UpdateLayout;
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.AutoRunMatching;
var
  Ok: Boolean;
begin
  if FAutoBusy then Exit;
  if (Trim(FAutoPath) = '') and (Trim(FAutoText) = '') then
    begin
      FAutoStatus := '请先选择数据文件夹/文件，或粘贴一段文本 / 数据';
      FAutoOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
  FAutoBusy := True;
  FAutoOk := False;
  FAutoStatus := '正在分析数据画像并匹配 ' + IntToStr(ImTemplateCount) + ' 个模板…';
  if Scene <> nil then Repaint;
  try
    Ok := ImAutoRun(Trim(FAutoPath), FAutoText, Trim(FAutoIntent), '',
      ExcludeTrailingPathDelimiter(FPreviewDir), 'auto_match', 3, True, FAutoResult);
  except
    on E: Exception do
      begin
        Ok := False;
        FAutoResult := Default(TImAutoResult);
        FAutoResult.Error := E.Message;
      end;
  end;
  FAutoBusy := False;
  FAutoOk := Ok and FAutoResult.Ok;
  if FAutoOk then
    FAutoStatus := '已匹配 ' + FAutoResult.Selected.Template + ' · 得分 ' +
      IntToStr(FAutoResult.Selected.Score) + ' · 已生成脚本和预览'
  else
    begin
      if FAutoResult.Error <> '' then
        FAutoStatus := '匹配失败：' + FAutoResult.Error
      else
        FAutoStatus := '匹配失败：未找到可用模板';
    end;
  UpdateLayout;
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.AutoInsertResult;
var
  Src: string;
begin
  if not FAutoOk then
    begin
      FAutoStatus := '请先点击「开始匹配」生成候选脚本';
      if Scene <> nil then Repaint;
      Exit;
    end;
  Src := FAutoResult.Script;
  if Trim(Src) = '' then Exit;
  CloseModal;
  PushUndo;
  FCode := Src;
  FCaret := Length(FCode) + 1;
  FSelAnchor := -1;
  if FAutoResult.ScriptPath <> '' then
    begin
      FCurrentFile := FAutoResult.ScriptPath;
      FDisplayName := ExtractFileName(FCurrentFile);
      FDirty := False;
    end;
  AfterCodeChange;
  RenderNow(False);
  AddToast('自动匹配完成', '已插入 ' + FAutoResult.Selected.Template + ' 脚本并渲染', 1);
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.AutoBrowseDir;
var
  Dlg: TSelectDirectoryDialog;
begin
  if OwnerForm = nil then Exit;
  Dlg := TSelectDirectoryDialog.Create(OwnerForm);
  try
    Dlg.Title := '选择数据文件夹（图片 / 文本 / CSV / JSON）';
    if Trim(FAutoPath) <> '' then
      begin
        if DirectoryExists(FAutoPath) then Dlg.InitialDir := FAutoPath
        else if DirectoryExists(ExtractFileDir(FAutoPath)) then Dlg.InitialDir := ExtractFileDir(FAutoPath);
      end
    else if DirectoryExists(FDataDir) then
      Dlg.InitialDir := FDataDir;
    if Dlg.Execute then
      begin
        FAutoPath := Dlg.FileName;
        FAutoFocus := 0;
      end;
  finally
    Dlg.Free;
  end;
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.AutoBrowseFile;
var
  Dlg: TOpenDialog;
begin
  if OwnerForm = nil then Exit;
  Dlg := TOpenDialog.Create(OwnerForm);
  try
    Dlg.Title := '选择数据文件（图片 / 文本 / CSV / JSON）';
    Dlg.Filter := '支持的数据 (*.png;*.jpg;*.jpeg;*.webp;*.md;*.txt;*.csv;*.tsv;*.json)|*.png;*.jpg;*.jpeg;*.webp;*.md;*.txt;*.csv;*.tsv;*.json|所有文件 (*.*)|*.*';
    Dlg.Options := [ofFileMustExist, ofEnableSizing];
    if (Trim(FAutoPath) <> '') and DirectoryExists(ExtractFileDir(FAutoPath)) then
      Dlg.InitialDir := ExtractFileDir(FAutoPath)
    else if DirectoryExists(FDataDir) then
      Dlg.InitialDir := FDataDir;
    if Dlg.Execute then
      begin
        FAutoPath := Dlg.FileName;
        FAutoFocus := 0;
      end;
  finally
    Dlg.Free;
  end;
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.OpenTemplateForm(Idx: Integer);
var
  I, J, StyleIdx: Integer;
  F: TImStringArray;
  SName, SN, TplTheme: string;
begin
  if (Idx < 0) or (Idx >= ImTemplateCount) then
      Exit;
  SN := ImTemplateStyle(Idx);
  StyleIdx := -1;
  for J := 0 to ImCardStyleCount - 1 do
    if ImCardStyleName(J) = SN then
      begin
        StyleIdx := J;
        Break;
      end;
  if StyleIdx < 0 then
      Exit;
  FStyleFormIdx := StyleIdx;
  FStyleFormTemplate := Idx;
  SName := ImCardStyleName(StyleIdx);
  TplTheme := ImTemplateTheme(Idx);
  F := ImSplit(ImCardStyleFields(StyleIdx), ',');
  SetLength(FStyleFieldNames, 0);
  SetLength(FStyleFieldVals, 0);
  for I := 0 to High(F) do
    if Trim(F[I]) <> '' then
      begin
        SetLength(FStyleFieldNames, Length(FStyleFieldNames) + 1);
        SetLength(FStyleFieldVals, Length(FStyleFieldVals) + 1);
        FStyleFieldNames[High(FStyleFieldNames)] := LowerCase(Trim(F[I]));
        FStyleFieldVals[High(FStyleFieldVals)] := StudioDefaultField(Trim(F[I]), SName, FDataDir);
        if (LowerCase(Trim(F[I])) = 'theme') and (TplTheme <> '') then
            FStyleFieldVals[High(FStyleFieldVals)] := TplTheme;
      end;
  FStyleFocusField := 0;
  if Length(FStyleFieldNames) = 0 then
      FStyleFocusField := -1;
  FTemplateIndex := Idx;
  FDrag := drNone;
  FModal := smStyleForm;
  UpdateLayout;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.OpenStyleForm(Idx: Integer);
var
  I: Integer;
  F: TImStringArray;
  SName: string;
begin
  if (Idx < 0) or (Idx >= ImCardStyleCount) then
      Exit;
  FStyleFormTemplate := -1;
  FStyleFormIdx := Idx;
  SName := ImCardStyleName(Idx);
  F := ImSplit(ImCardStyleFields(Idx), ',');
  SetLength(FStyleFieldNames, 0);
  SetLength(FStyleFieldVals, 0);
  for I := 0 to High(F) do
    if Trim(F[I]) <> '' then
      begin
        SetLength(FStyleFieldNames, Length(FStyleFieldNames) + 1);
        SetLength(FStyleFieldVals, Length(FStyleFieldVals) + 1);
        FStyleFieldNames[High(FStyleFieldNames)] := LowerCase(Trim(F[I]));
        FStyleFieldVals[High(FStyleFieldVals)] := StudioDefaultField(Trim(F[I]), SName, FDataDir);
        if LowerCase(Trim(F[I])) = 'theme' then
          if (FPaletteIndex >= 0) and (FPaletteIndex <= High(FPaletteNames)) then
              FStyleFieldVals[High(FStyleFieldVals)] := FPaletteNames[FPaletteIndex];
      end;
  FStyleFocusField := 0;
  if Length(FStyleFieldNames) = 0 then
      FStyleFocusField := -1;
  FStyleIndex := Idx;
  FDrag := drNone;
  FModal := smStyleForm;
  UpdateLayout;
  if Scene <> nil then
      Repaint;
end;

procedure TImLangStudioView.InsertStyleForm;
var
  Src, SName, Fld, Val, ThemeName, OutName: string;
  I: Integer;
  HasTheme, HasOut, HasWH: Boolean;
begin
  if (FStyleFormIdx < 0) or (FStyleFormIdx >= ImCardStyleCount) then
      Exit;
  SName := ImCardStyleName(FStyleFormIdx);
  if (FStyleFormTemplate >= 0) and (FStyleFormTemplate < ImTemplateCount) then
    begin
      SName := ImTemplateName(FStyleFormTemplate);
      Src := 'card template=' + SName;
    end
  else
      Src := 'card style=' + SName;
  HasTheme := False;
  HasOut := False;
  HasWH := False;
  for I := 0 to High(FStyleFieldNames) do
    begin
      Fld := FStyleFieldNames[I];
      Val := Trim(FStyleFieldVals[I]);
      if Fld = 'theme' then
        begin
          HasTheme := True;
          if Val <> '' then
              Src := Src + ' theme=' + Val;
        end
      else if Fld = 'out' then
        begin
          HasOut := True;
          if Val <> '' then
              Src := Src + ' out=' + StudioQuote(Val);
        end
      else if (Fld = 'w') or (Fld = 'h') or (Fld = 'width') or (Fld = 'height') then
        begin
          HasWH := True;
          if Val <> '' then
              Src := Src + ' ' + Fld + '=' + Val;
        end
      else if Val <> '' then
          Src := Src + ' ' + Fld + '=' + StudioQuote(Val);
    end;
  if not HasTheme then
    begin
      if (FStyleFormTemplate >= 0) and (FStyleFormTemplate < ImTemplateCount) then
          ThemeName := ImTemplateTheme(FStyleFormTemplate)
      else
          ThemeName := 'ocean';
      if (ThemeName = '') and (FPaletteIndex >= 0) and (FPaletteIndex <= High(FPaletteNames)) then
          ThemeName := FPaletteNames[FPaletteIndex];
      Src := Src + ' theme=' + ThemeName;
    end;
  if not HasWH then
    begin
      if (FStyleFormTemplate >= 0) and (FStyleFormTemplate < ImTemplateCount) then
          Src := Src + ' w=' + IntToStr(ImTemplateWidth(FStyleFormTemplate)) +
            ' h=' + IntToStr(ImTemplateHeight(FStyleFormTemplate))
      else
          Src := Src + ' w=' + IntToStr(ImCardStyleDefaultW(FStyleFormIdx)) +
            ' h=' + IntToStr(ImCardStyleDefaultH(FStyleFormIdx));
    end;
  if not HasOut then
    begin
      OutName := SName + '_card.png';
      Src := Src + ' out=' + StudioQuote(OutName);
    end;
  CloseModal;
  FStyleIndex := FStyleFormIdx;
  AppendScriptSnippet(Src, SName + ' · 已写入编辑器，可继续微调');
  FModal := smNone;
  if Scene <> nil then Repaint;
end;

function TImLangStudioView.StudioFontLibraryDir: string;
var
  D, LocalApp: string;
  Probe: Integer;
begin
  if FFontLibraryDir <> '' then
      Exit(FFontLibraryDir);
  D := IncludeTrailingPathDelimiter(FDataDir) + 'fonts';
  try
    ForceDirectories(D);
    Probe := FileCreate(D + PathDelim + '.imlang_write_probe');
    if Probe >= 0 then
      begin
        FileClose(Probe);
        DeleteFile(D + PathDelim + '.imlang_write_probe');
        Result := ExcludeTrailingPathDelimiter(D);
        Exit;
      end;
  except
  end;
  LocalApp := GetEnvironmentVariable('LOCALAPPDATA');
  if LocalApp = '' then LocalApp := GetEnvironmentVariable('HOME');
  if LocalApp = '' then LocalApp := FDataDir;
  Result := IncludeTrailingPathDelimiter(LocalApp) + 'Z.ImLang' + PathDelim + 'fonts';
  try
    ForceDirectories(Result);
  except
  end;
end;

function TImLangStudioView.StudioFindFontStudioCLI: string;
var
  ExeDir: string;
  Cands: array[0..5] of string;
  I: Integer;
begin
  if (FFontCLI <> '') and FileExists(FFontCLI) then
      Exit(FFontCLI);
  ExeDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  Cands[0] := ExeDir + 'tools' + PathDelim + 'zfontstudio-cli.exe';
  Cands[1] := ExeDir + 'z-fontstudio' + PathDelim + 'zfontstudio-cli.exe';
  Cands[2] := ExeDir + 'zfontstudio-cli.exe';
  Cands[3] := ExeDir + '..' + PathDelim + '..' + PathDelim + '..' + PathDelim +
    '..' + PathDelim + 'Z-FontStudio' + PathDelim + 'demos' + PathDelim +
    'lazarus' + PathDelim + 'Binary' + PathDelim + 'zfontstudio-cli.exe';
  Cands[4] := ExeDir + '..' + PathDelim + '..' + PathDelim + '..' + PathDelim +
    '..' + PathDelim + 'Z-FontStudio' + PathDelim + 'release' + PathDelim +
    'stage' + PathDelim + 'Z-FontStudio-1.0.0' + PathDelim + 'zfontstudio-cli.exe';
  Cands[5] := GetEnvironmentVariable('Z_FONTSTUDIO_CLI');
  FFontCLI := '';
  for I := 0 to 5 do
    if (Cands[I] <> '') and FileExists(Cands[I]) then
      begin
        FFontCLI := Cands[I];
        Break;
      end;
  Result := FFontCLI;
end;

procedure TImLangStudioView.RefreshFontRows(KeepPath: Boolean);
var
  I, Idx, Want, Row: Integer;
  LSearch, Keep: string;
begin
  Keep := '';
  if KeepPath and (FFontRowSel >= 0) and (FFontRowSel < Length(FFontRows)) then
    begin
      Idx := FFontRows[FFontRowSel];
      if FFontTab = 0 then
        begin
          if (Idx >= 0) and (Idx < Length(FFontLib)) then
              Keep := FFontLib[Idx].Path;
        end
      else if (Idx >= 0) and (Idx < FFontNames.Count) then
          Keep := FFontNames[Idx];
    end;
  LSearch := LowerCase(Trim(FFontSearch));
  SetLength(FFontRows, 0);
  if FFontTab = 0 then
    begin
      for I := 0 to High(FFontLib) do
        if (LSearch = '') or (Pos(LSearch, LowerCase(FFontLib[I].Name)) > 0) or
           (Pos(LSearch, LowerCase(FFontLib[I].FontInfo)) > 0) then
          begin
            SetLength(FFontRows, Length(FFontRows) + 1);
            FFontRows[High(FFontRows)] := I;
          end;
    end
  else
    begin
      for I := 0 to FFontNames.Count - 1 do
        if (LSearch = '') or (Pos(LSearch, LowerCase(FFontNames[I])) > 0) then
          begin
            SetLength(FFontRows, Length(FFontRows) + 1);
            FFontRows[High(FFontRows)] := I;
          end;
    end;
  Want := -1;
  if Keep <> '' then
    begin
      if FFontTab = 0 then
        begin
          for I := 0 to High(FFontRows) do
            if SameText(FFontLib[FFontRows[I]].Path, Keep) then
              begin Want := I; Break; end;
        end
      else
        begin
          for I := 0 to High(FFontRows) do
            if FFontNames[FFontRows[I]] = Keep then
              begin Want := I; Break; end;
        end;
    end;
  if Want >= 0 then
    begin
      FFontRowSel := Want;
      if (not KeepPath) then FFontScroll := 0;
    end
  else
    begin
      FFontRowSel := 0;
      FFontScroll := 0;
    end;
  Row := Length(FFontRows);
  if FFontRowSel >= Row then FFontRowSel := Max(0, Row - 1);
  if FFontRowSel < 0 then FFontRowSel := 0;
  FFontScroll := EnsureRange(FFontScroll, 0, Max(0, Row - 1));
end;

procedure TImLangStudioView.ScanFontLibrary(const SelectPath: string);
var
  Dirs: array[0..3] of string;
  PrevPath, WantPath, D, Full, Nm: string;
  SR: TSearchRec;
  Di, I, J, Idx, Row: Integer;
  Ent, Tmp: TStudioFontEntry;
  FR: TFontRaster;
  DupeDir: Boolean;
begin
  if FFontLibraryDir = '' then
      FFontLibraryDir := StudioFontLibraryDir;
  PrevPath := '';
  if (FFontTab = 0) and (FFontRowSel >= 0) and (FFontRowSel < Length(FFontRows)) then
    begin
      Idx := FFontRows[FFontRowSel];
      if (Idx >= 0) and (Idx < Length(FFontLib)) then
          PrevPath := FFontLib[Idx].Path;
    end;
  WantPath := SelectPath;
  if WantPath = '' then
      WantPath := PrevPath;
  SetLength(FFontLib, 0);

  Dirs[0] := FFontLibraryDir;
  Dirs[1] := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'fonts';
  Dirs[2] := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'data' + PathDelim + 'fonts';
  { Development tree: FDataDir is demos/lazarus/_343_ImLangWorkbench/data and
    the repository sample fonts live in demos/fonts (three levels up). }
  Dirs[3] := IncludeTrailingPathDelimiter(FDataDir) + '..' + PathDelim + '..' + PathDelim + '..' + PathDelim + 'fonts';
  for Di := 0 to 3 do
    begin
      D := Dirs[Di];
      if (D = '') or (not DirectoryExists(D)) then Continue;
      D := ExcludeTrailingPathDelimiter(ExpandFileName(D));
      DupeDir := False;
      for J := 0 to Di - 1 do
        if (Dirs[J] <> '') and DirectoryExists(Dirs[J]) and
           SameText(ExpandFileName(Dirs[J]), D) then
          DupeDir := True;
      if DupeDir then Continue;
      if FindFirst(IncludeTrailingPathDelimiter(D) + '*.zFont',
        faAnyFile, SR) = 0 then
        begin
          try
            repeat
              if ((SR.Attr and faDirectory) = 0) and (SR.Name <> '') and
                 (SR.Name <> '.') and (SR.Name <> '..') then
                begin
                  Nm := LowerCase(SR.Name);
                  if Copy(Nm, Length(Nm) - 5, 6) = '.zfont' then
                    begin
                      DupeDir := False;
                      for J := 0 to High(FFontLib) do
                        if SameText(FFontLib[J].Name, SR.Name) then
                          begin DupeDir := True; Break; end;
                      if not DupeDir then
                        begin
                          Full := IncludeTrailingPathDelimiter(D) + SR.Name;
                          Ent.Path := Full;
                          Ent.Name := SR.Name;
                          Ent.FontInfo := '';
                          Ent.SizePt := 0;
                          Ent.Glyphs := 0;
                          Ent.Bytes := SR.Size;
                          Ent.Bundled := not SameText(D, ExpandFileName(FFontLibraryDir));
                          FR := TFontRaster.Create;
                          try
                            try
                              FR.LoadFromFile(Full);
                              Ent.FontInfo := FR.FontInfo.Text;
                              Ent.SizePt := FR.FontSize;
                              Ent.Glyphs := FR.ActivtedWord;
                            except
                              Ent.FontInfo := '无法读取字体元数据';
                            end;
                          finally
                            FR.Free;
                          end;
                          SetLength(FFontLib, Length(FFontLib) + 1);
                          FFontLib[High(FFontLib)] := Ent;
                        end;
                    end;
                end;
            until FindNext(SR) <> 0;
          finally
            FindClose(SR);
          end;
        end;
    end;

  { simple insertion sort by family info, then file name }
  for I := 1 to High(FFontLib) do
    begin
      Tmp := FFontLib[I];
      J := I - 1;
      while (J >= 0) and
        ((LowerCase(FFontLib[J].FontInfo + ' ' + FFontLib[J].Name)) >
         (LowerCase(Tmp.FontInfo + ' ' + Tmp.Name))) do
        begin
          FFontLib[J + 1] := FFontLib[J];
          Dec(J);
        end;
      FFontLib[J + 1] := Tmp;
    end;

  RefreshFontRows(False);
  Row := -1;
  if WantPath <> '' then
    begin
      for I := 0 to High(FFontLib) do
        if SameText(ExpandFileName(FFontLib[I].Path), ExpandFileName(WantPath)) then
          begin
            Idx := I;
            for J := 0 to High(FFontRows) do
              if FFontRows[J] = Idx then
                begin Row := J; Break; end;
            if (Row < 0) and (FFontSearch <> '') then
              begin
                FFontSearch := '';
                RefreshFontRows(False);
                for J := 0 to High(FFontRows) do
                  if FFontRows[J] = Idx then
                    begin Row := J; Break; end;
              end;
            Break;
          end;
    end;
  if Row >= 0 then
    begin
      FFontRowSel := Row;
      FFontScroll := Max(0, Row - 5);
    end;
  if FFontTab = 0 then
    FFontStatus := Format('字库：%d 个 .zFont · 用户库 %s',
      [Length(FFontLib), FFontLibraryDir]);
  FFontOk := False;
end;

procedure TImLangStudioView.LoadSystemFonts;
var
  CLI, OutS, Buf: string;
  P: TProcess;
  N: LongInt;
begin
  FFontNames.Clear;
  CLI := StudioFindFontStudioCLI;
  if CLI <> '' then
    begin
      try
        P := TProcess.Create(nil);
        try
          P.Executable := CLI;
          P.Parameters.Add('fonts');
          P.Parameters.Add('--json');
          P.Parameters.Add('--limit=400');
          { Do not use poWaitOnExit with piped output: TProcess would wait
            before we drain stdout, and a >4KB font list deadlocks the pipe. }
          P.Options := [poUsePipes, poNoConsole];
          P.Execute;
          OutS := '';
          SetLength(Buf, 65536);
          repeat
            N := P.Output.Read(Buf[1], Length(Buf));
            if N > 0 then
                OutS := OutS + Copy(Buf, 1, N);
          until N <= 0;
          P.WaitOnExit;
          StudioJsonGetStrArray(OutS, 'fonts', FFontNames);
        finally
          P.Free;
        end;
      except
        FFontNames.Clear;
      end;
    end;
  if FFontNames.Count = 0 then
    try
      FFontNames.AddStrings(Screen.Fonts);
      FFontNames.Sort;
    except
      FFontNames.Clear;
    end;
  FFontSystemLoaded := True;
end;

procedure TImLangStudioView.OpenFontModal;
var
  I: Integer;
  SavedLib, SavedSys: string;
begin
  FFontLibraryDir := StudioFontLibraryDir;
  SavedLib := FFontSearch;
  FFontTab := 0;
  FFontSearch := '';
  ScanFontLibrary('');
  if not FFontSystemLoaded then
      LoadSystemFonts;
  FFontTab := 0;
  FFontSearch := '';
  RefreshFontRows(False);
  if (Length(FFontRows) > 0) and (SavedLib <> '') then
      FFontSearch := '';
  FFontStatus := '字库中选择 .zFont，选中别名后应用到脚本；保存工程会自动把字体内联到工程目录';
  FFontOk := False;
  FDrag := drNone;
  FModal := smFont;
  UpdateLayout;
  I := Max(1, Floor(RHei(RFontList) / 34));
  if FFontRowSel >= I then
      FFontScroll := FFontRowSel - I + 1
  else
      FFontScroll := 0;
  if Scene <> nil then Repaint;
end;

function TImLangStudioView.SelectedLibraryFont: Integer;
var
  Idx: Integer;
begin
  Result := -1;
  if (FFontTab <> 0) or (FFontRowSel < 0) or (FFontRowSel >= Length(FFontRows)) then
      Exit;
  Idx := FFontRows[FFontRowSel];
  if (Idx >= 0) and (Idx < Length(FFontLib)) then
      Result := Idx;
end;

function TImLangStudioView.StudioUpsertFontFileLine(const Src, Alias, FontPath: string): string;
var
  P, Q, L, N, K: Integer;
  Line, Indent, NewLine, A: string;
  Lines: TStringList;
  Dir: TImFontDirective;
  Replaced: Boolean;
begin
  A := LowerCase(Trim(Alias));
  if A = '' then A := 'title';
  NewLine := MakeImFontFileLine(FontPath, A);
  Lines := TStringList.Create;
  try
    Replaced := False;
    P := 1;
    L := Length(Src);
    while P <= L do
      begin
        Q := P;
        while (Q <= L) and (Src[Q] <> #10) do Inc(Q);
        Line := Copy(Src, P, Q - P);
        if (Line <> '') and (Line[Length(Line)] = #13) then
            Delete(Line, Length(Line), 1);
        P := Q + 1;
        Dir := ImParseFontFileDirective(Line);
        if Dir.IsFontFile and (LowerCase(Trim(Dir.Alias)) = A) then
          begin
            if not Replaced then
              begin
                Indent := '';
                K := 1;
                while (K <= Length(Line)) and ((Line[K] = ' ') or (Line[K] = #9)) do
                  Inc(K);
                Indent := Copy(Line, 1, K - 1);
                Lines.Add(Indent + NewLine);
                Replaced := True;
              end;
          end
        else
            Lines.Add(Line);
      end;
    if not Replaced then
        Lines.Insert(0, NewLine);
    Result := '';
    for N := 0 to Lines.Count - 1 do
      begin
        if N > 0 then Result := Result + #10;
        Result := Result + Lines[N];
      end;
    if (Src = '') or ((Src <> '') and (Src[Length(Src)] = #10)) then
        Result := Result + #10;
  finally
    Lines.Free;
  end;
end;

procedure TImLangStudioView.ApplyLibraryFont;
var
  Idx: Integer;
  Path, Alias, NewCode: string;
begin
  Idx := SelectedLibraryFont;
  if Idx < 0 then
    begin
      FFontStatus := '字库中还没有可应用的 .zFont，请切到「生成字体」';
      FFontOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
  Alias := LowerCase(Trim(FFontAlias));
  if Alias = '' then Alias := 'title';
  Path := StringReplace(FFontLib[Idx].Path, '\', '/', [rfReplaceAll]);
  NewCode := StudioUpsertFontFileLine(FCode, Alias, Path);
  if NewCode <> FCode then
    begin
      PushUndo;
      FCode := NewCode;
      FCaret := 1;
      FSelAnchor := -1;
      AfterCodeChange;
    end;
  CloseModal;
  RenderNow(False);
  AddToast('字体已应用到脚本',
    FFontLib[Idx].Name + ' → font="' + Alias + '" · 保存工程时自动内联', 1);
end;

procedure TImLangStudioView.BuildSelectedFont;
var
  CLI, OutDir, FontName, Preset, OutPath, OutS, Buf, Msg: string;
  Idx, EC, I, Row: Integer;
  P: TProcess;
  N: Int64;
  Vis: Integer;
begin
  if FFontBusy then Exit;
  if (FFontTab <> 1) or (FFontRowSel < 0) or (FFontRowSel >= Length(FFontRows)) then
    begin
      FFontStatus := '先在「生成字体」列表中选择一个系统字体';
      FFontOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
  Idx := FFontRows[FFontRowSel];
  if (Idx < 0) or (Idx >= FFontNames.Count) then
    begin
      FFontStatus := '没有可用系统字体';
      FFontOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
  FontName := FFontNames[Idx];
  Preset := FFontPresetId;
  if Preset = '' then Preset := FontPresetIds[0];
  CLI := StudioFindFontStudioCLI;
  if CLI = '' then
    begin
      FFontStatus := '未找到 zfontstudio-cli.exe（Z-FontStudio），请安装 Z-FontStudio 或放到 tools 目录';
      FFontOk := False;
      if Scene <> nil then Repaint;
      Exit;
    end;
  OutDir := StudioFontLibraryDir;
  ForceDirectories(OutDir);
  FFontBusy := True;
  FFontStatus := 'Z-FontStudio 正在构建「' + FontName + '」(' + Preset + ')，请稍候…';
  if Scene <> nil then Repaint;
  OutPath := '';
  EC := -1;
  try
    P := TProcess.Create(nil);
    try
      P.Executable := CLI;
      P.Parameters.Add('build');
      P.Parameters.Add(FontName);
      P.Parameters.Add('--preset=' + Preset);
      P.Parameters.Add('--out=' + OutDir);
      P.Parameters.Add('--overwrite');
      P.Parameters.Add('--json');
      { Drain stdout before waiting; poWaitOnExit here can deadlock on pipes. }
      P.Options := [poUsePipes, poNoConsole];
      P.Execute;
      OutS := '';
      SetLength(Buf, 65536);
      repeat
        N := P.Output.Read(Buf[1], Length(Buf));
        if N > 0 then
            OutS := OutS + Copy(Buf, 1, N);
      until N <= 0;
      P.WaitOnExit;
      EC := P.ExitStatus;
      OutPath := StudioJsonGetStr(OutS, 'file');
      if (OutPath = '') then
        begin
          Msg := StudioJsonGetStr(OutS, 'name');
          if Msg <> '' then
              OutPath := IncludeTrailingPathDelimiter(OutDir) + Msg;
        end;
      if (EC <> 0) and (Msg = '') then
          Msg := StudioJsonGetStr(OutS, 'message');
    finally
      P.Free;
    end;
    if (EC = 0) and (OutPath <> '') and FileExists(OutPath) then
      begin
        FFontResultPath := OutPath;
        ScanFontLibrary(OutPath);
        FFontTab := 0;
        FFontSearch := '';
        RefreshFontRows(False);
        for Row := 0 to High(FFontRows) do
          if SameText(ExpandFileName(FFontLib[FFontRows[Row]].Path),
                      ExpandFileName(OutPath)) then
            begin
              FFontRowSel := Row;
              Break;
            end;
        FFontOk := True;
        UpdateLayout;
        Vis := Max(1, Floor(RHei(RFontList) / 34));
        FFontScroll := EnsureRange(FFontRowSel - Vis div 2, 0,
          Max(0, Length(FFontRows) - Vis));
        FFontStatus := '已入库 ' + ExtractFileName(OutPath) + '（' +
          StudioFormatBytes(StudioFileBytes(OutPath)) + '）· 点击「应用到脚本」';
        AddToast('字体已入库', ExtractFileName(OutPath) + ' · Z-FontStudio 1.0', 1);
      end
    else
      begin
        if OutPath <> '' then
            ScanFontLibrary(OutPath);
        if Msg = '' then
            Msg := '退出码 ' + IntToStr(EC);
        FFontOk := False;
        FFontStatus := '构建失败：' + Msg;
      end;
  except
    on E: Exception do
      begin
        FFontOk := False;
        FFontStatus := '构建异常：' + E.Message;
      end;
  end;
  FFontBusy := False;
  if Scene <> nil then Repaint;
end;
procedure TImLangStudioView.PopOutPreview;
var
  P: TProcess;
  Exe: string;
begin
  if not FileExists(FLivePreviewFile) then
      RenderNow(False);
  Exe := ParamStr(0);
  try
    P := TProcess.Create(nil);
    try
      P.Executable := Exe;
      P.Parameters.Add('--preview-window');
      P.Parameters.Add('--watch=' + FLivePreviewFile);
      P.Options := [poNoConsole];
      P.Execute;
    finally
      P.Free;
    end;
    FPopoutLaunched := True;
    AddToast('独立预览窗口已打开', '可拖到其他显示器并自由缩放窗口', 1);
  except
    on E: Exception do
        AddToast('无法打开独立预览', E.Message, 2);
  end;
end;

procedure TImLangStudioView.SetLayoutMode(M: Integer);
begin
  FLayoutMode := EnsureRange(M, 0, 3);
  FNeedFit := True;
  FFitMode := True;
  UpdateLayout;
  if Scene <> nil then Repaint;
end;

procedure TImLangStudioView.CycleLayout;
begin
  SetLayoutMode((FLayoutMode + 1) mod 4);
  case FLayoutMode of
    0: AddToast('布局：标准', '左库 · 编辑器 · 预览 · 检查器', 0);
    1: AddToast('布局：宽预览', '缩窄编辑区与样式库，预留更多预览空间', 0);
    2: AddToast('布局：上下分栏', '编辑器在上、预览在下，可拖动分界线', 0);
    3: AddToast('布局：专注预览', '隐藏库与检查器，全屏专注创作', 0);
  end;
end;

function TImLangStudioView.EditorPointToPos(X, Y: TDEFloat): Integer;
var
  Ln, L, P, N: Integer;
  LineText, Prefix: string;
  TargetX, Acc, DummyH, DummyT: TDEFloat;
begin
  Ln := FEditorScroll + Floor((Y - FEditorTextTop) / FLineH);
  Ln := EnsureRange(Ln, 0, FCodeLines.Count - 1);
  LineText := FCodeLines[Ln];
  N := Length(LineText);
  TargetX := X - FEditorTextX;
  if TargetX <= 0 then
  begin
    Result := FLineStarts[Ln];
    Exit;
  end;
  P := 1;
  while P <= N do
    begin
      L := Utf8NextPos(LineText, P) - P;
      Prefix := Copy(LineText, 1, P - 1 + L);
      Acc := 0;
      FCodeRenderer.Measure(Prefix, ST_EDITOR_FONT, Acc, DummyH, DummyT);
      if Acc > TargetX then
      begin
        Result := FLineStarts[Ln] + (P - 1);
        Exit;
      end;
      P := P + L;
    end;
  Result := FLineStarts[Ln] + N;
end;
