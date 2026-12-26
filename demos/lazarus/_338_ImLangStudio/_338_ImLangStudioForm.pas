unit _338_ImLangStudioForm;

{ _338_ImLangStudio - live card previewer for the Z.ImLang image generation language.

  Click a style in the list (or NEXT STYLE / NEXT THEME), edit the fields on
  the left and press RENDER (F9).  Every render writes studio_preview.png in
  the imlang_out folder next to the exe and reloads the picture on the right.
  PACK 6 writes a six-card pack with the same text in one go. }

{$MODE DELPHI}{$H+}

interface

uses
  Interfaces, Forms, Controls, Graphics, Classes, SysUtils, Math,
  Z.Core, Z.Geometry2D, Z.MemoryRaster, Z.DrawEngine,
  Z.DrawEngine.UI.Types, Z.DrawEngine.UI.Theme, Z.DrawEngine.UI.Core,
  Z.DrawEngine.UI.Widgets, Z.DrawEngine.UI.Window, Z.DrawEngine.UI.List,
  Z.DrawEngine.UI.Text, Z.DrawEngine.UI.Image, Z.DrawEngine.UI.App,
  ZUIDemo.Host,
  Z.ImLang.Types, Z.ImLang.Catalog, Z.ImLang.Engine, Z.ImLang;

function CreateDemoForm(AOwner: TComponent): TForm;

implementation

{$R *.lfm}

function Q(const S: string): string;
begin
  Result := StringReplace(S, '"', '''', [rfReplaceAll]);
  Result := StringReplace(Result, #13, ' ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' ', [rfReplaceAll]);
  Result := '"' + Result + '"';
end;

type
  TDemo = class(TZUIDemoForm)
  private
    FWin: TUIWindow;
    FStyle, FTheme, FTag, FTitle, FSub, FFooter, FNumber: TUIEdit;
    FPreview: TUIImage;
    FStyleList, FThemeList: TUIList;
    FStatus: TUILabel;
    FOutDir, FOutFile: string;
    FStyleIdx, FThemeIdx: Integer;
    FThemes: TImStringArray;
    procedure AddEdit(const Lbl, Def: string; Y: Integer; out E: TUIEdit);
    procedure RenderCard;
    procedure StyleChanged(Sender: TObject);
    procedure ThemeChanged(Sender: TObject);
    procedure RenderClick(Sender: TObject);
    procedure NextStyle(Sender: TObject);
    procedure NextTheme(Sender: TObject);
    procedure PackClick(Sender: TObject);
  protected
    procedure BuildScene; override;
    procedure ExtraKey(Key: Word; Shift: TShiftState; var Handled: Boolean); override;
  end;

function ToSlash(const S: string): string;
begin
  Result := StringReplace(S, '\', '/', [rfReplaceAll]);
end;

procedure TDemo.AddEdit(const Lbl, Def: string; Y: Integer; out E: TUIEdit);
var
  Lb: TUILabel;
begin
  Lb := TUILabel.Create;
  Lb.Text := Lbl;
  Lb.Size := 12;
  Lb.Color := Scene.Theme.Muted;
  Lb.Bounds := R(16, Y + 4, 78, 20);
  FWin.Content.Add(Lb);
  E := TUIEdit.Create;
  E.Text := Def;
  E.Bounds := R(96, Y, 268, 26);
  FWin.Content.Add(E);
end;

procedure TDemo.RenderCard;
var
  Src: string;
  R: TImRunResult;
  St, Th: string;
  I: Integer;
begin
  St := ImCanonStyle(Trim(FStyle.Text));
  if St = '' then
      St := 'hero';
  Th := Trim(FTheme.Text);
  if Th = '' then
      Th := 'dark';
  Src := 'card style=' + St + ' theme=' + Th +
    ' title=' + Q(FTitle.Text) +
    ' subtitle=' + Q(FSub.Text) +
    ' tag=' + Q(FTag.Text) +
    ' number=' + Q(FNumber.Text) +
    ' author="Z-Studio" date="2026-12-26" footer=' + Q(FFooter.Text) +
    ' w=1200 h=630 out="' + ToSlash(FOutFile) + '"';
  R := ImRunText(Src, FOutDir);
  if R.Ok and (Length(R.Outputs) > 0) then
    begin
      FPreview.PictureFile := '';
      FPreview.PictureFile := R.Outputs[0];
      FStatus.Color := Scene.Theme.Accent;
      FStatus.Text := Format('OK  style=%s  theme=%s  %d stmts  ->  %s',
        [St, Th, R.StmtCount, ExtractFileName(R.Outputs[0])]);
      Say(Format('rendered %s with palette %s', [St, Th]));
    end
  else
    begin
      FStatus.Color := Scene.Theme.Danger;
      if Length(R.Diags) > 0 then
          FStatus.Text := 'diag: ' + ImDiagText(R.Diags)
      else
          FStatus.Text := 'render failed';
      Say('render failed: ' + FStatus.Text);
    end;
  for I := 0 to High(R.Diags) do
      if R.Ok then
          Say('diag: ' + ImDiagText(R.Diags));
end;

procedure TDemo.StyleChanged(Sender: TObject);
begin
  if (FStyleList.ItemIndex < 0) or (FStyleList.ItemIndex >= ImCardStyleCount) then
      Exit;
  FStyleIdx := FStyleList.ItemIndex;
  FStyle.Text := ImCardStyleName(FStyleIdx);
  RenderCard;
end;

procedure TDemo.ThemeChanged(Sender: TObject);
begin
  if (FThemeList.ItemIndex < 0) or (FThemeList.ItemIndex > High(FThemes)) then
      Exit;
  FThemeIdx := FThemeList.ItemIndex;
  FTheme.Text := Trim(FThemes[FThemeIdx]);
  RenderCard;
end;

procedure TDemo.RenderClick(Sender: TObject);
begin
  RenderCard;
end;

procedure TDemo.NextStyle(Sender: TObject);
begin
  FStyleIdx := (FStyleIdx + 1) mod ImCardStyleCount;
  FStyleList.ItemIndex := FStyleIdx;
  FStyle.Text := ImCardStyleName(FStyleIdx);
  RenderCard;
end;

procedure TDemo.NextTheme(Sender: TObject);
begin
  FThemeIdx := (FThemeIdx + 1) mod (High(FThemes) + 1);
  FThemeList.ItemIndex := FThemeIdx;
  FTheme.Text := Trim(FThemes[FThemeIdx]);
  RenderCard;
end;

procedure TDemo.PackClick(Sender: TObject);
var
  Src, Dir: string;
  R: TImRunResult;
  I: Integer;
begin
  Dir := FOutDir + PathDelim + 'pack';
  ForceDirectories(Dir);
  Src := 'pack dir="' + ToSlash(Dir) + '" theme=' + Trim(FTheme.Text) +
    ' author="Z-Studio" w=1200 h=630' + #10 +
    'item style=hero title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' tag=' + Q(FTag.Text) + ' footer=' + Q(FFooter.Text) + #10 +
    'item style=blog title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' tag=' + Q(FTag.Text) + ' footer=' + Q(FFooter.Text) + #10 +
    'item style=stat title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' number=' + Q(FNumber.Text) + ' footer=' + Q(FFooter.Text) + #10 +
    'item style=quote title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' author="Z-Studio" footer=' + Q(FFooter.Text) + #10 +
    'item style=product title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' tag=' + Q(FTag.Text) + ' number=' + Q(FNumber.Text) + ' footer=' + Q(FFooter.Text) + #10 +
    'item style=minimal title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' footer=' + Q(FFooter.Text) + #10 +
    'endpack';
  R := ImRunText(Src, FOutDir);
  if R.Ok then
    begin
      FStatus.Color := Scene.Theme.Accent;
      FStatus.Text := Format('pack: %d cards -> %s', [Length(R.Outputs), Dir]);
      for I := 0 to High(R.Outputs) do
          Say('pack card ' + IntToStr(I + 1) + ': ' + ExtractFileName(R.Outputs[I]));
      if Length(R.Outputs) > 0 then
        begin
          FPreview.PictureFile := '';
          FPreview.PictureFile := R.Outputs[0];
            end;
    end
  else
    begin
      FStatus.Color := Scene.Theme.Danger;
      if Length(R.Diags) > 0 then
          FStatus.Text := 'pack diag: ' + ImDiagText(R.Diags);
      Say('pack failed');
    end;
end;

procedure TDemo.BuildScene;
var
  Sec: TUILabel;
  B: TUIButton;
  I: Integer;
  N: TImStringArray;
begin
  FOutDir := ExtractFilePath(ParamStr(0)) + 'imlang_out';
  ForceDirectories(FOutDir);
  FOutFile := FOutDir + PathDelim + 'studio_preview.png';
  FStyleIdx := 0;
  FThemeIdx := 0;
  FThemes := ImSplit(ImPaletteNames, ',');

  FWin := NewWindow('Z.ImLang STUDIO  /  card previewer', 6, 6, 1180, 760);

  Sec := TUILabel.Create;
  Sec.Text := 'CARD FIELDS';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(16, 12, 240, 20);
  FWin.Content.Add(Sec);

  AddEdit('style', 'hero', 40, FStyle);
  AddEdit('theme', 'dark', 72, FTheme);
  AddEdit('tag', 'FEATURE', 104, FTag);
  AddEdit('title', 'Generate cards from one line', 136, FTitle);
  AddEdit('subtitle', 'A text language for procedural pictures', 168, FSub);
  AddEdit('number', '42', 200, FNumber);
  AddEdit('footer', 'zpascal.net', 232, FFooter);

  B := TUIButton.Create;
  B.Caption := 'RENDER';
  B.Kind := ubPrimary;
  B.Bounds := R(16, 276, 84, 32);
  B.OnClick := RenderClick;
  FWin.Content.Add(B);

  B := TUIButton.Create;
  B.Caption := 'STYLE';
  B.Bounds := R(106, 276, 84, 32);
  B.OnClick := NextStyle;
  FWin.Content.Add(B);

  B := TUIButton.Create;
  B.Caption := 'THEME';
  B.Bounds := R(196, 276, 84, 32);
  B.OnClick := NextTheme;
  FWin.Content.Add(B);

  B := TUIButton.Create;
  B.Caption := 'PACK 6';
  B.Kind := ubGhost;
  B.Bounds := R(286, 276, 74, 32);
  B.OnClick := PackClick;
  FWin.Content.Add(B);

  Sec := TUILabel.Create;
  Sec.Text := 'STYLES - click to preview';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(16, 324, 300, 20);
  FWin.Content.Add(Sec);

  FStyleList := TUIList.Create;
  FStyleList.Bounds := R(16, 348, 356, 250);
  FStyleList.RowHeight := 22;
  for I := 0 to ImCardStyleCount - 1 do
      FStyleList.Items.Add(Format('%.2d  %s', [I, ImCardStyleName(I)]));
  FStyleList.ItemsChanged;
  FStyleList.ItemIndex := 0;
  FStyleList.OnChange := StyleChanged;
  FWin.Content.Add(FStyleList);

  Sec := TUILabel.Create;
  Sec.Text := 'PREVIEW 1200 x 630  /  imlang_out\studio_preview.png';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(396, 12, 600, 20);
  FWin.Content.Add(Sec);

  FPreview := TUIImage.Create;
  FPreview.Bounds := R(396, 40, 772, 406);
  FPreview.Fit := ifFit;
  FPreview.ShowFrame := True;
  FPreview.Placeholder := 'press RENDER';
  FWin.Content.Add(FPreview);

  FStatus := TUILabel.Create;
  FStatus.Bounds := R(396, 456, 772, 44);
  FStatus.Size := 12;
  FStatus.Color := Scene.Theme.Accent;
  FStatus.Text := 'ready';
  FWin.Content.Add(FStatus);

  Sec := TUILabel.Create;
  Sec.Text := 'PALETTES - click to preview';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(396, 512, 300, 20);
  FWin.Content.Add(Sec);

  FThemeList := TUIList.Create;
  FThemeList.Bounds := R(396, 536, 220, 210);
  FThemeList.RowHeight := 22;
  for I := 0 to High(FThemes) do
      FThemeList.Items.Add(Trim(FThemes[I]));
  FThemeList.ItemsChanged;
  FThemeList.ItemIndex := 0;
  FThemeList.OnChange := ThemeChanged;
  FWin.Content.Add(FThemeList);

  Sec := TUILabel.Create;
  Sec.Bounds := R(632, 536, 536, 204);
  Sec.Size := 12;
  Sec.Color := Scene.Theme.Muted;
  Sec.Text :=
    'The studio writes a Z.ImLang card statement and runs it headless:' + #10 +
    '  card style=hero theme=ocean title="..." out="studio_preview.png"' + #10 + #10 +
    'Every style is drawn procedurally - no template bitmaps - so the same' + #10 +
    'script renders at 1200x630, 1080x1080 or 1080x1920.  PACK 6 fills one' + #10 +
    'card pack with six styles using the text in the fields.' + #10 + #10 +
    'F9 = render    F10 = next style    F11 = next theme';
  FWin.Content.Add(Sec);

  RenderCard;
  Say('type text, pick a style, press RENDER');
end;

procedure TDemo.ExtraKey(Key: Word; Shift: TShiftState; var Handled: Boolean);
begin
  Handled := False;
  case Key of
    120: begin NextStyle(nil); Handled := True; end;
    121: begin NextTheme(nil); Handled := True; end;
  end;
end;

function CreateDemoForm(AOwner: TComponent): TForm;
begin
  Result := TDemo.Create(AOwner);
end;

end.




