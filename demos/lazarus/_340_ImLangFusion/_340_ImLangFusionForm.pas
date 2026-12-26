unit _340_ImLangFusionForm;

{ _340_ImLangFusion - multi image fusion lab for Z.ImLang.

  FUSE first renders four different source cards (blog, terminal, quote, stat)
  with the text typed on the left, then feeds those four PNG files into the
  `fuse` statement with the selected layout.  grid / row / column / hero /
  mosaic tile the pictures; overlay blends them on top of each other with the
  overlay blend mode.  The result is shown large on the right and the four
  inputs are shown underneath. }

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
    FTitle, FSub: TUIEdit;
    FLayouts: TUIList;
    FGap, FRadius: TUISlider;
    FGapLbl, FRadiusLbl, FStatus: TUILabel;
    FPreview: TUIImage;
    FThumbs: array[0..3] of TUIImage;
    FSrc: array[0..3] of string;
    FOutDir, FOutFile: string;
    procedure LayoutChanged(Sender: TObject);
    procedure SliderChanged(Sender: TObject);
    procedure FuseClick(Sender: TObject);
    function BuildSources: Boolean;
    procedure ShowFusion;
  protected
    procedure BuildScene; override;
  end;

function TDemo.BuildSources: Boolean;
var
  Src, Dir: string;
  R: TImRunResult;
begin
  Dir := FOutDir + PathDelim + 'fusion_src';
  ForceDirectories(Dir);
  FSrc[0] := Dir + PathDelim + 'src0_blog.png';
  FSrc[1] := Dir + PathDelim + 'src1_terminal.png';
  FSrc[2] := Dir + PathDelim + 'src2_quote.png';
  FSrc[3] := Dir + PathDelim + 'src3_stat.png';
  Src :=
    'card style=blog title=' + Q(FTitle.Text) + ' subtitle=' + Q(FSub.Text) + ' tag="SOURCE 1" author="Z-Studio" footer="zpascal.net" theme=dark out="' + ToSlash(FSrc[0]) + '"' + #10 +
    'card style=terminal tag="zsh - imlang" title=' + Q(FTitle.Text) + ' body="# four inputs\n> fuse layout=hero\n> fuse layout=mosaic\n> fuse layout=overlay" author="Z-Studio" out="' + ToSlash(FSrc[1]) + '"' + #10 +
    'card style=quote quote=' + Q(FSub.Text) + ' author="Z-Studio" footer="SOURCE 3" theme=ocean out="' + ToSlash(FSrc[2]) + '"' + #10 +
    'card style=stat tag="SOURCE 4" title=' + Q(FTitle.Text) + ' number="4" subtitle=' + Q(FSub.Text) + ' author="Z-Studio" footer="zpascal.net" theme=sunset out="' + ToSlash(FSrc[3]) + '"';
  R := ImRunText(Src, FOutDir);
  Result := R.Ok and (Length(R.Outputs) >= 4);
  if Result then
    begin
      FSrc[0] := R.Outputs[0];
      FSrc[1] := R.Outputs[1];
      FSrc[2] := R.Outputs[2];
      FSrc[3] := R.Outputs[3];
    end
  else if Length(R.Diags) > 0 then
      Say('source diag: ' + ImDiagText(R.Diags));
end;

procedure TDemo.ShowFusion;
var
  Src, Lay: string;
  R: TImRunResult;
  I: Integer;
begin
  if (FLayouts.ItemIndex < 0) or (FLayouts.ItemIndex >= FLayouts.Items.Count) then
      Exit;
  Lay := FLayouts.Items[FLayouts.ItemIndex];
  Src := 'fuse out="' + ToSlash(FOutFile) + '" w=1200 h=630 layout=' + Lay +
    ' cols=0 gap=' + IntToStr(Round(FGap.Value)) +
    ' pad=24 radius=' + IntToStr(Round(FRadius.Value)) + ' bg=#0f172a fit=cover';
  if Lay = 'overlay' then
      Src := Src + ' mix=0.5 blend=overlay';
  Src := Src + ' images="' + ToSlash(FSrc[0]) + ',' + ToSlash(FSrc[1]) + ',' +
    ToSlash(FSrc[2]) + ',' + ToSlash(FSrc[3]) + '"';
  R := ImRunText(Src, FOutDir);
  if R.Ok and (Length(R.Outputs) > 0) then
    begin
      FPreview.PictureFile := '';
      FPreview.PictureFile := R.Outputs[0];
      FStatus.Color := Scene.Theme.Accent;
      FStatus.Text := Format('OK  layout=%s  gap=%d  radius=%d  %d inputs  ->  %s',
        [Lay, Round(FGap.Value), Round(FRadius.Value), Length(FSrc), ExtractFileName(R.Outputs[0])]);
      Say('fused 4 images with layout ' + Lay);
      for I := 0 to High(R.Diags) do
          Say('diag: ' + ImDiagText(R.Diags));
    end
  else
    begin
      FStatus.Color := Scene.Theme.Danger;
      if Length(R.Diags) > 0 then
          FStatus.Text := 'diag: ' + ImDiagText(R.Diags)
      else
          FStatus.Text := 'fuse failed';
      Say(FStatus.Text);
    end;
end;

procedure TDemo.LayoutChanged(Sender: TObject);
begin
  ShowFusion;
end;

procedure TDemo.SliderChanged(Sender: TObject);
begin
  FGapLbl.Text := Format('gap %d px', [Round(FGap.Value)]);
  FRadiusLbl.Text := Format('radius %d px', [Round(FRadius.Value)]);
end;

procedure TDemo.FuseClick(Sender: TObject);
begin
  ShowFusion;
end;

procedure TDemo.BuildScene;
var
  Sec: TUILabel;
  B: TUIButton;
  I: Integer;
  Cap: TUILabel;
begin
  FOutDir := ExtractFilePath(ParamStr(0)) + 'imlang_out';
  FOutFile := FOutDir + PathDelim + 'fusion_out.png';
  ForceDirectories(FOutDir);

  FWin := NewWindow('Z.ImLang FUSION LAB  /  four pictures, one fuse call', 6, 6, 1180, 760);

  Sec := TUILabel.Create;
  Sec.Text := 'FUSION RECIPE';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(16, 12, 240, 20);
  FWin.Content.Add(Sec);

  Sec := TUILabel.Create;
  Sec.Text := 'title';
  Sec.Size := 12;
  Sec.Color := Scene.Theme.Muted;
  Sec.Bounds := R(16, 46, 60, 20);
  FWin.Content.Add(Sec);
  FTitle := TUIEdit.Create;
  FTitle.Text := 'Fusion Lab';
  FTitle.Bounds := R(80, 42, 280, 26);
  FWin.Content.Add(FTitle);

  Sec := TUILabel.Create;
  Sec.Text := 'subtitle';
  Sec.Size := 12;
  Sec.Color := Scene.Theme.Muted;
  Sec.Bounds := R(16, 80, 60, 20);
  FWin.Content.Add(Sec);
  FSub := TUIEdit.Create;
  FSub.Text := 'Four cards composed into one picture';
  FSub.Bounds := R(80, 76, 280, 26);
  FWin.Content.Add(FSub);

  Sec := TUILabel.Create;
  Sec.Text := 'LAYOUT - click to fuse';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(16, 118, 260, 20);
  FWin.Content.Add(Sec);

  FLayouts := TUIList.Create;
  FLayouts.Bounds := R(16, 142, 180, 148);
  FLayouts.RowHeight := 23;
  FLayouts.Items.Add('grid');
  FLayouts.Items.Add('row');
  FLayouts.Items.Add('column');
  FLayouts.Items.Add('hero');
  FLayouts.Items.Add('mosaic');
  FLayouts.Items.Add('overlay');
  FLayouts.ItemsChanged;
  FLayouts.ItemIndex := 3;
  FLayouts.OnChange := LayoutChanged;
  FWin.Content.Add(FLayouts);

  FGapLbl := TUILabel.Create;
  FGapLbl.Text := 'gap 16 px';
  FGapLbl.Size := 12;
  FGapLbl.Color := Scene.Theme.Muted;
  FGapLbl.Bounds := R(210, 142, 150, 20);
  FWin.Content.Add(FGapLbl);
  FGap := TUISlider.Create;
  FGap.Min := 0;
  FGap.Max := 60;
  FGap.Value := 16;
  FGap.Bounds := R(210, 164, 150, 24);
  FGap.OnChange := SliderChanged;
  FWin.Content.Add(FGap);

  FRadiusLbl := TUILabel.Create;
  FRadiusLbl.Text := 'radius 18 px';
  FRadiusLbl.Size := 12;
  FRadiusLbl.Color := Scene.Theme.Muted;
  FRadiusLbl.Bounds := R(210, 196, 150, 20);
  FWin.Content.Add(FRadiusLbl);
  FRadius := TUISlider.Create;
  FRadius.Min := 0;
  FRadius.Max := 48;
  FRadius.Value := 18;
  FRadius.Bounds := R(210, 218, 150, 24);
  FRadius.OnChange := SliderChanged;
  FWin.Content.Add(FRadius);

  B := TUIButton.Create;
  B.Caption := 'FUSE';
  B.Kind := ubPrimary;
  B.Bounds := R(16, 306, 120, 34);
  B.OnClick := FuseClick;
  FWin.Content.Add(B);

  Sec := TUILabel.Create;
  Sec.Bounds := R(16, 360, 292, 380);
  Sec.Size := 12;
  Sec.Color := Scene.Theme.Muted;
  Sec.Text :=
    'The fuse statement takes any number of pictures:' + #10 + #10 +
    '  fuse images="a.png,b.png,c.png,d.png"' + #10 +
    '       out="fusion_out.png" w=1200 h=630' + #10 +
    '       layout=hero gap=16 radius=18' + #10 + #10 +
    '  grid     even grid, 2/3/4 columns by count' + #10 +
    '  row      one horizontal strip' + #10 +
    '  column   one vertical strip' + #10 +
    '  hero     first picture large, rest as a side rail' + #10 +
    '  mosaic   mixed big / small tiles' + #10 +
    '  overlay  stack and blend (mix= opacity)' + #10 + #10 +
    'FUSE also regenerates the four source cards' + #10 +
    'above (a text script, not bitmaps).';
  FWin.Content.Add(Sec);

  Sec := TUILabel.Create;
  Sec.Text := 'FUSED PICTURE  -  1200 x 630';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(324, 12, 600, 20);
  FWin.Content.Add(Sec);

  FPreview := TUIImage.Create;
  FPreview.Bounds := R(324, 40, 844, 444);
  FPreview.Fit := ifFit;
  FPreview.ShowFrame := True;
  FPreview.Placeholder := 'press FUSE';
  FWin.Content.Add(FPreview);

  FStatus := TUILabel.Create;
  FStatus.Bounds := R(324, 490, 844, 22);
  FStatus.Size := 12;
  FStatus.Color := Scene.Theme.Accent;
  FStatus.Text := 'ready';
  FWin.Content.Add(FStatus);

  Sec := TUILabel.Create;
  Sec.Text := 'SOURCES  -  four generated cards fed to fuse';
  Sec.Size := 13;
  Sec.Color := Scene.Theme.Accent;
  Sec.Bounds := R(324, 520, 600, 20);
  FWin.Content.Add(Sec);

  for I := 0 to 3 do
    begin
      FThumbs[I] := TUIImage.Create;
      FThumbs[I].Bounds := R(324 + I * 214, 546, 196, 103);
      FThumbs[I].Fit := ifFill;
      FThumbs[I].ShowFrame := True;
      FThumbs[I].Placeholder := 'source ' + IntToStr(I + 1);
      FWin.Content.Add(FThumbs[I]);
    end;

  Cap := TUILabel.Create;
  Cap.Bounds := R(324, 664, 844, 84);
  Cap.Size := 12;
  Cap.Color := Scene.Theme.Muted;
  Cap.Text :=
    'Click hero / mosaic / overlay in the LAYOUT list to fuse again.  The four sources are' + #10 +
    'rendered on every FRESH session from the title and subtitle above - edit them and press FUSE.' + #10 +
    'Files: imlang_out\fusion_src\src0..src3.png and imlang_out\fusion_out.png';
  FWin.Content.Add(Cap);

  if BuildSources then
    begin
      for I := 0 to 3 do
          FThumbs[I].PictureFile := FSrc[I];
      ShowFusion;
    end
  else
      FStatus.Text := 'could not build source cards';
  Say('fusion lab ready - pick a layout or press FUSE');
end;

function CreateDemoForm(AOwner: TComponent): TForm;
begin
  Result := TDemo.Create(AOwner);
end;

end.