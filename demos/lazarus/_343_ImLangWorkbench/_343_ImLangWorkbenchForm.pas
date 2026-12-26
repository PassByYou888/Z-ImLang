unit _343_ImLangWorkbenchForm;

{
  _343_ImLangWorkbenchForm - Z.ImLang human workbench.

  A standalone LCL GUI (form design in _343_ImLangWorkbenchForm.lfm):
    * left  : script editor + embedded learning documents
    * center: live rendered preview + diagnostics log
    * right : example library, topic directory, about
  Every control is declared in the .lfm file; this unit only holds logic.

  Rendering goes through the public engine (ImRunScript) into a temp folder,
  then the generated PNG is shown in the preview. Export uses the unified
  Z.ImLang.Export layer so PNG / PNG24 / WebP / WebP lossy / JPG / BMP /
  BMP24 / GIF / TGA are all available, with alpha preserved where supported.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  Classes, SysUtils, Math, Types, Controls, Forms, Graphics, Dialogs,
  StdCtrls, ExtCtrls, ComCtrls, LCLType,
  Z.Core, Z.MemoryRaster, Z.ImLang, Z.ImLang.Types, Z.ImLang.Catalog,
  Z.ImLang.Engine, Z.ImLang.Export,
  ImLangWorkbenchData;

type
  TImLangWorkbenchForm = class(TForm)
    pnlTop: TPanel;
    btnRender: TButton;
    btnExport: TButton;
    btnExportAll: TButton;
    btnOpen: TButton;
    btnSave: TButton;
    chkAuto: TCheckBox;
    lblFmt: TLabel;
    cmbFormat: TComboBox;
    lblQ: TLabel;
    edQuality: TEdit;
    lblMatte: TLabel;
    edMatte: TEdit;
    lblStatus: TLabel;
    pnlLeft: TPanel;
    pcLeft: TPageControl;
    tsCode: TTabSheet;
    MemoCode: TMemo;
    tsLearn: TTabSheet;
    MemoDoc: TMemo;
    Splitter1: TSplitter;
    pnlSide: TPanel;
    pcSide: TPageControl;
    tsExamples: TTabSheet;
    lbExamples: TListBox;
    tsTopics: TTabSheet;
    lbTopics: TListBox;
    tsAbout: TTabSheet;
    MemoAbout: TMemo;
    pnlCenter: TPanel;
    pcMain: TPageControl;
    tsPreview: TTabSheet;
    pnlPreview: TPanel;
    ImagePreview: TImage;
    tsLog: TTabSheet;
    MemoLog: TMemo;
    tmrAuto: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure btnRenderClick(Sender: TObject);
    procedure btnExportClick(Sender: TObject);
    procedure btnExportAllClick(Sender: TObject);
    procedure btnOpenClick(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure MemoCodeChange(Sender: TObject);
    procedure lbExamplesClick(Sender: TObject);
    procedure lbTopicsClick(Sender: TObject);
    procedure tmrAutoTimer(Sender: TObject);
  private
    FPreviewDir: string;
    FLastPreviewFile: string;
    FLoading: Boolean;
    procedure LogLine(const S: string);
    procedure ClearLog;
    procedure LoadExamples;
    procedure LoadTopics;
    procedure LoadExample(Index: Integer);
    procedure LoadTopic(Index: Integer);
    procedure ClearPreviewDir;
    function PickPreviewFile(const Outputs: TImStringArray): string;
    function ParseQuality: Integer;
    function ParseMatte: TImRGBA;
    function SelectedFormat: string;
    function SelectedExt: string;
    procedure RenderCurrent(Quiet: Boolean = False);
    procedure OnFormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
  end;

var
  ImLangWorkbenchForm: TImLangWorkbenchForm;

implementation

{$R *.lfm}

const
  FMT_KEYS: array [0 .. 8] of string = ('png', 'png24', 'webp', 'webplossy',
    'jpg', 'bmp', 'bmp24', 'gif', 'tga');
  FMT_EXTS: array [0 .. 8] of string = ('png', 'png', 'webp', 'webp',
    'jpg', 'bmp', 'bmp', 'gif', 'tga');

procedure TImLangWorkbenchForm.FormCreate(Sender: TObject);
begin
  FLoading := True;
  if FileExists(ExtractFilePath(ParamStr(0)) + 'imlang.ico') then
    try
      Icon.LoadFromFile(ExtractFilePath(ParamStr(0)) + 'imlang.ico');
    except
    end;
  FPreviewDir := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'imlang_workbench';
  ForceDirectories(FPreviewDir);
  FLastPreviewFile := '';
  KeyPreview := True;
  OnKeyDown := OnFormKeyDown;
  LoadExamples;
  LoadTopics;
  MemoAbout.Lines.Text :=
    'Z.ImLang Workbench ' + ZImLangVersion + #10 +
    '图片生成语言 · 人类工作台' + #10 + #10 +
    '左边写脚本，中间实时预览，右边看案例与学习目录。' + #10 + #10 +
    '语法一行一条语句，例如：' + #10 +
    '  canvas 800x450 bg=transparent' + #10 +
    '  roundrect 40 40 720 370 r=36 grad="#0ea5e9,#7c3aed" angle=135' + #10 +
    '  text "Hello" 400 210 size=72 color=#fff align=center' + #10 +
    '  export "art.webp" format=webp' + #10 + #10 +
    '导出格式：PNG / PNG24 / WebP 无损 / WebP 有损 / JPG / BMP32 / BMP24 / GIF / TGA' + #10 +
    'Alpha 通道：canvas bg=transparent，PNG/WebP/BMP/GIF/TGA 保留透明。' + #10 + #10 +
    '完整文档：左侧「学习文档」+ 右侧「学习目录」。' + #10 +
    '开源地址：github.com/PassByYou888/Z-ImLang' + #10 +
    '项目主页：zpascal.net/project.html?id=Z-ImLang';
  LogLine('Z.ImLang Workbench ' + ZImLangVersion + ' 已启动。');
  FLoading := False;
  if lbExamples.Items.Count > 0 then
      lbExamples.ItemIndex := 0;
end;

procedure TImLangWorkbenchForm.FormDestroy(Sender: TObject);
begin
  tmrAuto.Enabled := False;
end;

procedure TImLangWorkbenchForm.FormShow(Sender: TObject);
begin
  LoadExample(0);
end;

procedure TImLangWorkbenchForm.OnFormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_F5 then
    begin
      Key := 0;
      RenderCurrent(False);
    end;
end;

procedure TImLangWorkbenchForm.LogLine(const S: string);
begin
  MemoLog.Lines.Add(S);
  MemoLog.SelStart := Length(MemoLog.Text);
  MemoLog.SelLength := 0;
  MemoLog.Refresh;
end;

procedure TImLangWorkbenchForm.ClearLog;
begin
  MemoLog.Lines.Clear;
end;

procedure TImLangWorkbenchForm.LoadExamples;
var
  I: Integer;
begin
  lbExamples.Items.Clear;
  for I := 0 to High(WbExamples) do
      lbExamples.Items.Add(Format('%.2d  %s', [I + 1, WbExamples[I].Title]));
end;

procedure TImLangWorkbenchForm.LoadTopics;
var
  I: Integer;
begin
  lbTopics.Items.Clear;
  for I := 0 to High(WbDocs) do
      lbTopics.Items.Add(WbDocs[I].Title);
  lbTopics.Items.Add('完整语言参考（内置）');
end;

procedure TImLangWorkbenchForm.ClearPreviewDir;
var
  SR: TSearchRec;
  Exts: array [0 .. 5] of string = ('*.png', '*.jpg', '*.bmp', '*.webp', '*.gif', '*.tga');
  I: Integer;
begin
  for I := 0 to High(Exts) do
    if FindFirst(IncludeTrailingPathDelimiter(FPreviewDir) + Exts[I], faAnyFile, SR) = 0 then
      try
        repeat
          if (SR.Name <> '.') and (SR.Name <> '..') and ((SR.Attr and faDirectory) = 0) then
              DeleteFile(IncludeTrailingPathDelimiter(FPreviewDir) + SR.Name);
        until FindNext(SR) <> 0;
      finally
        FindClose(SR);
      end;
end;

function TImLangWorkbenchForm.PickPreviewFile(const Outputs: TImStringArray): string;
var
  I: Integer;
  Ext: string;
begin
  Result := '';
  { prefer the PNG with the largest file size (usually the composed result) }
  for I := 0 to High(Outputs) do
    if FileExists(Outputs[I]) then
      begin
        Ext := LowerCase(ExtractFileExt(Outputs[I]));
        if (Ext = '.png') and (Result = '') then
            Result := Outputs[I];
      end;
  if Result <> '' then
      Exit;
  for I := High(Outputs) downto 0 do
    if FileExists(Outputs[I]) then
      begin
        Ext := LowerCase(ExtractFileExt(Outputs[I]));
        if (Ext = '.jpg') or (Ext = '.jpeg') or (Ext = '.bmp') or
           (Ext = '.gif') or (Ext = '.webp') then
          begin
            Result := Outputs[I];
            Exit;
          end;
      end;
end;

function TImLangWorkbenchForm.ParseQuality: Integer;
begin
  Result := StrToIntDef(Trim(edQuality.Text), 92);
  Result := EnsureRange(Result, 1, 100);
end;

function TImLangWorkbenchForm.ParseMatte: TImRGBA;
var
  S: string;
begin
  S := Trim(edMatte.Text);
  if (S = '') or (not ImHex(S, Result) and not ImNamedColor(S, Result)) then
      Result := ImRGBA(255, 255, 255, 255)
  else if Result.A = 0 then
      Result.A := 255;
end;

function TImLangWorkbenchForm.SelectedFormat: string;
begin
  if (cmbFormat.ItemIndex >= 0) and (cmbFormat.ItemIndex <= High(FMT_KEYS)) then
      Result := FMT_KEYS[cmbFormat.ItemIndex]
  else
      Result := 'png';
end;

function TImLangWorkbenchForm.SelectedExt: string;
begin
  if (cmbFormat.ItemIndex >= 0) and (cmbFormat.ItemIndex <= High(FMT_EXTS)) then
      Result := FMT_EXTS[cmbFormat.ItemIndex]
  else
      Result := 'png';
end;

procedure TImLangWorkbenchForm.LoadExample(Index: Integer);
begin
  if (Index < 0) or (Index > High(WbExamples)) then
      Exit;
  FLoading := True;
  try
    MemoCode.Clear;
    MemoCode.Lines.Text := WbExamples[Index].Body;
    MemoDoc.Clear;
    MemoDoc.Lines.Text := WbDocs[0].Body;
    pcLeft.ActivePage := tsCode;
  finally
    FLoading := False;
  end;
  RenderCurrent(False);
end;

procedure TImLangWorkbenchForm.LoadTopic(Index: Integer);
begin
  if Index < 0 then
      Exit;
  if Index = lbTopics.Items.Count - 1 then
      MemoDoc.Lines.Text := ImLanguageReference
  else if Index <= High(WbDocs) then
      MemoDoc.Lines.Text := WbDocs[Index].Body;
  pcLeft.ActivePage := tsLearn;
  MemoDoc.SelStart := 0;
  MemoDoc.SelLength := 0;
  lblStatus.Caption := '正在阅读：' + lbTopics.Items[Index];
end;

procedure TImLangWorkbenchForm.lbExamplesClick(Sender: TObject);
begin
  if FLoading then
      Exit;
  LoadExample(lbExamples.ItemIndex);
end;

procedure TImLangWorkbenchForm.lbTopicsClick(Sender: TObject);
begin
  if FLoading then
      Exit;
  LoadTopic(lbTopics.ItemIndex);
end;

procedure TImLangWorkbenchForm.MemoCodeChange(Sender: TObject);
begin
  if FLoading then
      Exit;
  tmrAuto.Enabled := False;
  if chkAuto.Checked then
      tmrAuto.Enabled := True;
  lblStatus.Caption := '代码已修改，等待实时预览...';
end;

procedure TImLangWorkbenchForm.tmrAutoTimer(Sender: TObject);
begin
  tmrAuto.Enabled := False;
  RenderCurrent(True);
end;

procedure TImLangWorkbenchForm.RenderCurrent(Quiet: Boolean);
var
  Opt: TImRunOptions;
  R: TImRunResult;
  Src, P, Diag: string;
  I: Integer;
  HasErr: Boolean;
begin
  Src := MemoCode.Lines.Text;
  if Trim(Src) = '' then
    begin
      lblStatus.Caption := '没有代码可渲染';
      Exit;
    end;
  ClearPreviewDir;
  Opt := ImDefaultOptions;
  Opt.OutputDir := FPreviewDir;
  Opt.OutputFile := IncludeTrailingPathDelimiter(FPreviewDir) + 'canvas_preview.png';
  Opt.Width := 1200;
  Opt.Height := 630;
  Opt.Quiet := True;
  if not Quiet then
    begin
      ClearLog;
      LogLine('--- 渲染开始 ---');
    end;
  R := ImRunScript(Src, Opt);
  HasErr := False;
  for I := 0 to High(R.Diags) do
    begin
      Diag := Format('line %d:%d: %s', [R.Diags[I].Line, R.Diags[I].Col, R.Diags[I].Msg]);
      if R.Diags[I].Fatal then
          HasErr := True;
      if (not Quiet) or R.Diags[I].Fatal then
          LogLine('diag: ' + Diag);
    end;
  if not Quiet then
    for I := 0 to High(R.Outputs) do
        LogLine('out: ' + R.Outputs[I]);
  P := PickPreviewFile(R.Outputs);
  if P <> '' then
    begin
      FLastPreviewFile := P;
      try
        ImagePreview.Picture.LoadFromFile(P);
        ImagePreview.Invalidate;
        if R.Ok and (not HasErr) then
            lblStatus.Caption := '渲染成功：' + ExtractFileName(P)
        else
            lblStatus.Caption := '已渲染（有诊断）：' + ExtractFileName(P);
      except
        on E: Exception do
          begin
            lblStatus.Caption := '预览加载失败：' + E.Message;
            LogLine('preview load failed: ' + E.Message);
          end;
      end;
      if not Quiet then
        LogLine('render ok=' + BoolToStr(R.Ok, True) + ' stmts=' +
          IntToStr(R.StmtCount) + ' outputs=' + IntToStr(Length(R.Outputs)));
    end
  else
    begin
      lblStatus.Caption := '渲染失败：没有生成图片（查看诊断与日志）';
      if Quiet then
          LogLine('diag: 实时预览没有输出，查看代码诊断');
    end;
end;

procedure TImLangWorkbenchForm.btnRenderClick(Sender: TObject);
begin
  RenderCurrent(False);
end;

procedure TImLangWorkbenchForm.btnOpenClick(Sender: TObject);
var
  Dlg: TOpenDialog;
  SL: TStringList;
begin
  Dlg := TOpenDialog.Create(Self);
  SL := TStringList.Create;
  try
    Dlg.Title := '打开 Z.ImLang 脚本';
    Dlg.Filter := 'Z.ImLang 脚本 (*.ims)|*.ims|文本文件 (*.txt)|*.txt|所有文件 (*.*)|*.*';
    if Dlg.Execute then
      begin
        SL.LoadFromFile(Dlg.FileName);
        FLoading := True;
        try
          MemoCode.Lines.Text := SL.Text;
          pcLeft.ActivePage := tsCode;
        finally
          FLoading := False;
        end;
        lblStatus.Caption := '已打开：' + ExtractFileName(Dlg.FileName);
        RenderCurrent(False);
      end;
  finally
    SL.Free;
    Dlg.Free;
  end;
end;

procedure TImLangWorkbenchForm.btnSaveClick(Sender: TObject);
var
  Dlg: TSaveDialog;
begin
  Dlg := TSaveDialog.Create(Self);
  try
    Dlg.Title := '保存 Z.ImLang 脚本';
    Dlg.Filter := 'Z.ImLang 脚本 (*.ims)|*.ims|所有文件 (*.*)|*.*';
    Dlg.DefaultExt := 'ims';
    Dlg.FileName := 'card.ims';
    if Dlg.Execute then
      begin
        MemoCode.Lines.SaveToFile(Dlg.FileName);
        lblStatus.Caption := '已保存：' + ExtractFileName(Dlg.FileName);
        LogLine('saved: ' + Dlg.FileName);
      end;
  finally
    Dlg.Free;
  end;
end;

procedure TImLangWorkbenchForm.btnExportClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Fmt, Ext, Target: string;
  Ras: TMRaster;
  Res: TImExportResult;
  Matte: TImRGBA;
begin
  if (FLastPreviewFile = '') or (not FileExists(FLastPreviewFile)) then
    begin
      RenderCurrent(False);
      if (FLastPreviewFile = '') or (not FileExists(FLastPreviewFile)) then
        begin
          ShowMessage('当前脚本还没有可导出的图片，请先渲染成功。');
          Exit;
        end;
    end;
  Fmt := SelectedFormat;
  Ext := SelectedExt;
  Dlg := TSaveDialog.Create(Self);
  try
    Dlg.Title := '导出图片 - 格式：' + Fmt;
    Dlg.Filter := '当前格式 (*.' + Ext + ')|*.' + Ext + '|所有文件 (*.*)|*.*';
    Dlg.DefaultExt := Ext;
    Dlg.FileName := 'imlang_export.' + Ext;
    if not Dlg.Execute then
        Exit;
    Target := Dlg.FileName;
    Ras := TMRaster.Create;
    try
      try
        Ras.LoadFromFile(FLastPreviewFile);
        Matte := ParseMatte;
        if ImExportRaster(Ras, Target, Fmt, ParseQuality, Matte, Res) then
          begin
            LogLine('export: ' + Target + '  [' + Res.Format + '] ' +
              IntToStr(Res.Bytes) + ' bytes - ' + Res.Note);
            lblStatus.Caption := '已导出：' + ExtractFileName(Target) + ' (' +
              Uppercase(Res.Format) + ')';
          end
        else
          begin
            LogLine('export failed: ' + Res.Note);
            ShowMessage('导出失败：' + Res.Note);
          end;
      except
        on E: Exception do
          begin
            LogLine('export error: ' + E.Message);
            ShowMessage('导出出错：' + E.Message);
          end;
      end;
    finally
      Ras.Free;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TImLangWorkbenchForm.btnExportAllClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  Ras: TMRaster;
  Files: TImStringArray;
  Matte: TImRGBA;
  Base: string;
  N, I: Integer;
begin
  if (FLastPreviewFile = '') or (not FileExists(FLastPreviewFile)) then
    begin
      RenderCurrent(False);
      if (FLastPreviewFile = '') or (not FileExists(FLastPreviewFile)) then
        begin
          ShowMessage('当前脚本还没有可导出的图片，请先渲染成功。');
          Exit;
        end;
    end;
  Dlg := TSaveDialog.Create(Self);
  try
    Dlg.Title := '导出全格式：选择输出基础名（将生成 9 个文件）';
    Dlg.Filter := '基础名任意 (*.png)|*.png|所有文件 (*.*)|*.*';
    Dlg.DefaultExt := 'png';
    Dlg.FileName := 'imlang_export_all.png';
    if not Dlg.Execute then
        Exit;
    Base := ChangeFileExt(Dlg.FileName, '');
    Ras := TMRaster.Create;
    try
      try
        Ras.LoadFromFile(FLastPreviewFile);
        Matte := ParseMatte;
        N := ImExportAll(Ras, Base, ParseQuality, Matte, Files);
        LogLine('exportall: ' + IntToStr(N) + ' files');
        for I := 0 to High(Files) do
            LogLine('  ' + Files[I]);
        lblStatus.Caption := '已导出全格式：' + IntToStr(N) + ' 个文件';
        pcMain.ActivePage := tsLog;
      except
        on E: Exception do
          begin
            LogLine('exportall error: ' + E.Message);
            ShowMessage('导出全格式出错：' + E.Message);
          end;
      end;
    finally
      Ras.Free;
    end;
  finally
    Dlg.Free;
  end;
end;

end.