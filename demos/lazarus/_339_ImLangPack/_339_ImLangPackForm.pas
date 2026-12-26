unit _339_ImLangPackForm;

{ _339_ImLangPack - card pack factory built on the Z.ImLang `pack` statement.

  One click turns the text fields into a six-card pack (hero, blog, stat,
  quote, product, minimal).  The six PNG files land in imlang_out\pack next to
  the exe and every card is shown as a thumbnail on the right.  Click a palette
  to rebuild the whole pack in that colour scheme. }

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

function ToSlash(const S: string): string;
begin
  Result := StringReplace(S, '\', '/', [rfReplaceAll]);
end;

type
  TDemo = class(TZUIDemoForm)
  private
    FWin: TUIWindow;
    FTitle, FSub, FAuthor, FFooter: TUIEdit;
    FThemeList: TUIList;
    FStatus: TUILabel;
    FThumbs: array[0..5] of TUIImage;
    FOutDir, FPackDir: string;
    FThemes: TImStringArray;
    procedure AddEdit(const Lbl, Def: string; Y: Integer; out E: TUIEdit);
    procedure BuildPack(Sender: TObject);
    procedure ThemeChanged(Sender: TObject);
  protected
    procedure BuildScene; override;
  end;

procedure TDemo.AddEdit(const Lbl, Def: string; Y: Integer; out E: TUIEdit);
var
  Lb: TUILabel;
begin
  Lb := TUILabel.Create;
  Lb.Text := Lbl;
  Lb.Size := 12;
  Lb.Color := Scene.Theme.Muted;
  Lb.Bounds := R(16, Y + 4, 70, 20);
  FWin.Content.Add(Lb);
  E := TUIEdit.Create;
  E.Text := Def;
  E.Bounds := R(88, Y, 270, 26);
  FWin.Content.Add(E);
end;

procedure TDemo.BuildPack(Sender: TObject);
var
  Src, St, Th: string;
  Styles: array[0..5] of string;
  I: Integer;
  R: TImRunResult;
  Cur: string;
begin
  Th := Trim(FThemeList.Items[FThemeList.ItemIndex]);
  if Th = '' then
      Th := 'dark';
  Styles[0] := 'hero';
  Styles[1] := 'blog';
  Styles[2] := 'stat';
  Styles[3] := 'quote';
  Styles[4] := 'product';
  Styles[5] := 'minimal';
  Src := 'pack dir="' + ToSlash(FPackDir) + '" theme=' + Th +
    ' author=' + Q(FAuthor.Text) + ' w=1200 h=630' + #10;
  for I := 0 to 5 do
    begin
      St := Styles[I];
      Cur := 'item style=' + St + ' title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) +
        ' footer=' + Q(FFooter.Text);
      if St = 'stat' then
          Cur := Cur + ' number="42" tag="STATS"'
      else if St = 'quote' then
          Cur := Cur + ' author=' + Q(FAuthor.Text)
      else
          Cur := Cur + ' tag="FEATURE"';
      Src := Src + Cur + #10;
    end;
  Src := Src + 'endpack';
  R := ImRunText(Src, FOutDir);
  if R.Ok and (Length(R.Outputs) >= 6) then
    begin
      for I := 0 to 5 do
        begin
          FThumbs[I].PictureFile := '';
          FThumbs[I].PictureFile := R.Outputs[I];
        end;
      FStatus.Color := Scene.Theme.Accent;
      FStatus.Text := Format('OK  %d cards  palette=%s  ->  %s', [Length(R.Outputs), Th, FPackDir]);
      Say(Format('built a %d card pack in palette %s', [Length(R.Outputs), Th]));
      for I := 0 to High(R.Outputs) do
          Say('  ' + ExtractFileName(R.Outputs[I]));
    end
  else
    begin
      FStatus.Color := Scene.Theme.Danger;
      if Length(R.Diags) > 0 then
          FStatus.Text := 'pack diag: ' + ImDiagText(R.Diags)
      else
          FStatus.Text := 'pack failed';
      Say(FStatus.Text);
    end;
end;

procedure TDemo.ThemeChanged(Sender: TObject);
begin
  BuildPack(nil);
end;

procedure TDemo.BuildScene;
var
  Sec: TUILabel;
  B: TUIButton;
  I, Col, Row: Integer;
  Cap: string;
begin
  FOutDir := ExtractFilePath(ParamStr(0)) + 'imlang_out';
  FPackDir := FOutDir + PathDelim + 'pack';
  ForceDirectories(FPackDir);
  FThemes := ImSplit(ImPaletteNames, ',');

  FWin := NewWindow('Z.ImLang PACK FACTORY  /  six styles, one text', 6, 6, 1180, 760);

  Sec := TUILabel.Create;
  Sec.Text := 'PACK RECIPE';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(16, 12, 240, 20);
  FWin.Content.Add(Sec);

  AddEdit('title', 'Build a whole card pack', 42, FTitle);
  AddEdit('subtitle', 'Six styles from one short recipe', 74, FSub);
  AddEdit('author', 'Z-Studio', 106, FAuthor);
  AddEdit('footer', 'zpascal.net', 138, FFooter);

  B := TUIButton.Create;
  B.Caption := 'BUILD PACK';
  B.Kind := ubPrimary;
  B.Bounds := R(16, 180, 132, 32);
  B.OnClick := BuildPack;
  FWin.Content.Add(B);

  Sec := TUILabel.Create;
  Sec.Text := 'PALETTE - click to rebuild';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(16, 228, 300, 20);
  FWin.Content.Add(Sec);

  FThemeList := TUIList.Create;
  FThemeList.Bounds := R(16, 252, 200, 300);
  FThemeList.RowHeight := 22;
  for I := 0 to High(FThemes) do
      FThemeList.Items.Add(Trim(FThemes[I]));
  FThemeList.ItemsChanged;
  FThemeList.ItemIndex := 0;
  FThemeList.OnChange := ThemeChanged;
  FWin.Content.Add(FThemeList);

  FStatus := TUILabel.Create;
  FStatus.Bounds := R(16, 570, 342, 78);
  FStatus.Size := 12;
  FStatus.Color := Scene.Theme.Accent;
  FStatus.Text := 'ready';
  FWin.Content.Add(FStatus);

  Sec := TUILabel.Create;
  Sec.Text := 'PACK PREVIEW  -  6 x 1200 x 630 PNG  ->  imlang_out\pack';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(372, 12, 600, 20);
  FWin.Content.Add(Sec);

  for I := 0 to 5 do
    begin
      Col := I mod 3;
      Row := I div 3;
      FThumbs[I] := TUIImage.Create;
      FThumbs[I].Bounds := R(372 + Col * 268, 42 + Row * 162, 258, 136);
      FThumbs[I].Fit := ifFill;
      FThumbs[I].ShowFrame := True;
      FThumbs[I].Placeholder := 'card ' + IntToStr(I + 1);
      FWin.Content.Add(FThumbs[I]);
    end;

  Sec := TUILabel.Create;
  Sec.Bounds := R(372, 372, 788, 360);
  Sec.Size := 12;
  Sec.Color := Scene.Theme.Muted;
  Sec.Text :=
    'The pack is one Z.ImLang `pack` block:' + #10 + #10 +
    '  pack dir="imlang_out/pack" theme=ocean author="Z-Studio" w=1200 h=630' + #10 +
    '    item style=hero    title="Build a whole card pack" ...' + #10 +
    '    item style=blog    title="Build a whole card pack" ...' + #10 +
    '    item style=stat    title="Build a whole card pack" number="42"' + #10 +
    '    item style=quote   title="Build a whole card pack" ...' + #10 +
    '    item style=product title="Build a whole card pack" ...' + #10 +
    '    item style=minimal title="Build a whole card pack" ...' + #10 +
    '  endpack' + #10 + #10 +
    'Every item inherits the theme, author and size from the pack; the file name' + #10 +
    'is generated as <dir>/<NN>_<slug>.png.  Any of the 30 built-in styles can' + #10 +
    'be used in an item, and a pack can hold as many cards as needed.' + #10 + #10 +
    'Use the CLI for unattended batches:' + #10 +
    '  _337_ImLangCLI -f pack.ims -d out_dir';
  FWin.Content.Add(Sec);

  Cap := 'built pack: ' + ExtractFileName(FPackDir);
  BuildPack(nil);
  Say(Cap);
end;

function CreateDemoForm(AOwner: TComponent): TForm;
begin
  Result := TDemo.Create(AOwner);
end;

end.