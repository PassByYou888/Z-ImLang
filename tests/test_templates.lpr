program test_templates;
{$MODE DELPHI}{$H+}
{$CODEPAGE UTF8}
uses
  SysUtils, Classes, Z.ImLang, Z.ImLang.Engine, Z.ImLang.Catalog;
var
  Failures: Integer = 0;
  OutDir: string;
procedure Check(const Name: string; Cond: Boolean; const Detail: string = '');
begin
  if Cond then WriteLn('PASS  ', Name)
  else begin Inc(Failures); WriteLn('FAIL  ', Name); if Detail <> '' then WriteLn('      ', Detail); end;
end;
function PngSize(const FN: string; out W, H: Integer): Boolean;
var
  F: TFileStream;
  B: array[0..25] of Byte;
begin
  Result := False; W := 0; H := 0;
  if not FileExists(FN) then Exit;
  F := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    if F.Size < 26 then Exit;
    F.ReadBuffer(B[0], 26);
    if (B[0] <> $89) or (B[1] <> $50) or (B[2] <> $4E) or (B[3] <> $47) then Exit;
    W := (B[16] shl 24) or (B[17] shl 16) or (B[18] shl 8) or B[19];
    H := (B[20] shl 24) or (B[21] shl 16) or (B[22] shl 8) or B[23];
    Result := True;
  finally F.Free; end;
end;
function Render(const Script, OutFile: string; out W, H: Integer): Boolean;
var
  Opt: TImRunOptions;
  R: TImRunResult;
  FN: string;
begin
  DeleteFile(OutDir + OutFile);
  Opt := ImDefaultOptions;
  Opt.OutputDir := OutDir;
  R := ImRunScript(Script, Opt);
  FN := OutDir + OutFile;
  Result := R.Ok and PngSize(FN, W, H);
end;
var
  Canon, Theme, S: string;
  DW, DH, W, H, N, I: Integer;
  Parts: TStringList;
  Ok: Boolean;
begin
  OutDir := GetEnvironmentVariable('TEMP');
  if OutDir = '' then OutDir := '.';
  OutDir := IncludeTrailingPathDelimiter(OutDir) + 'imlang180_tpl_test' + PathDelim;
  ForceDirectories(OutDir);

  Check('catalog: 109 styles', ImCardStyleCount = 109, IntToStr(ImCardStyleCount));
  Check('catalog: 2225 templates', ImTemplateCount = 2225, IntToStr(ImTemplateCount));
  Parts := TStringList.Create;
  try
    Parts.StrictDelimiter := True; Parts.Delimiter := ','; Parts.DelimitedText := ImPaletteNames;
    for I := 0 to Parts.Count - 1 do Parts[I] := Trim(Parts[I]);
    N := 0;
    for I := 0 to Parts.Count - 1 do if Parts[I] <> '' then Inc(N);
    Check('catalog: 136 palettes', N = 136, IntToStr(N));
    Check('palettes include new names', (Parts.IndexOf('cobalt') >= 0) and (Parts.IndexOf('paperink') >= 0) and (Parts.IndexOf('festival') >= 0) and (Parts.IndexOf('hdr') >= 0) and (Parts.IndexOf('agentblue') >= 0) and (Parts.IndexOf('report') >= 0) and (Parts.IndexOf('medcare') >= 0) and (Parts.IndexOf('agrigreen') >= 0) and (Parts.IndexOf('nonprofit') >= 0));
  finally Parts.Free; end;

  Ok := ImResolveCardKind('kpi-dashboard-fhd', Canon, DW, DH, Theme);
  Check('resolve kpi-dashboard-fhd', Ok and (Canon = 'data-dashboard') and (DW = 1920) and (DH = 1080) and (Theme = 'cobalt'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('story-cover', Canon, DW, DH, Theme);
  Check('resolve story-cover', Ok and (Canon = 'story-cover') and (DW = 1080) and (DH = 1920) and (Theme = 'sunset'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('tpl-hero-classic', Canon, DW, DH, Theme);
  Check('resolve tpl-hero-classic preset', Ok and (Canon = 'hero') and (DW = 1200) and (DH = 630) and (Theme = 'cobalt'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('tpl-hero-2k-linen', Canon, DW, DH, Theme);
  Check('resolve tpl-hero-2k-linen preset (2K QHD)', Ok and (Canon = 'hero') and (DW = 2560) and (DH = 1440) and (Theme = 'linen'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('tpl-hero-4k-meadow', Canon, DW, DH, Theme);
  Check('resolve tpl-hero-4k-meadow preset (4K UHD)', Ok and (Canon = 'hero') and (DW = 3840) and (DH = 2160) and (Theme = 'meadow'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('tpl-hero-classic-agentblue', Canon, DW, DH, Theme);
  Check('resolve tpl-hero-classic-agentblue preset (new ordinary theme)',
    Ok and (Canon = 'hero') and (DW = 1200) and (DH = 630) and (Theme = 'agentblue'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('ind-healthcare-report', Canon, DW, DH, Theme);
  Check('resolve ind-healthcare-report industry template',
    Ok and (Canon = 'data-dashboard') and (DW = 1920) and (DH = 1080) and (Theme = 'medcare'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('ind-ai-2k', Canon, DW, DH, Theme);
  Check('resolve ind-ai-2k industry template (2K)',
    Ok and (Canon = 'data-report') and (DW = 2560) and (DH = 1440) and (Theme = 'cyber'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('ind-restaurant-story', Canon, DW, DH, Theme);
  Check('resolve ind-restaurant-story industry template (story)',
    Ok and (DW = 1080) and (DH = 1920), Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('compact-og', Canon, DW, DH, Theme);
  Check('resolve compact-og', Ok and (Canon = 'wide-slide') and (DW = 640) and (DH = 360) and (Theme = 'dark'),
    Format('%s %s %dx%d %s', [BoolToStr(Ok, True), Canon, DW, DH, Theme]));
  Ok := ImResolveCardKind('data-dashboard', Canon, DW, DH, Theme);
  Check('resolve style data-dashboard', Ok and (Canon = 'data-dashboard') and (DW = 1600) and (DH = 900),
    Format('%s %s %dx%d', [BoolToStr(Ok, True), Canon, DW, DH]));
  Check('unknown template rejected', not ImResolveCardKind('no-such-template-xyz', Canon, DW, DH, Theme));
  Check('sample field title/body for data-dashboard',
    (Trim(ImStyleSampleField('data-dashboard', 'title', OutDir)) <> '') and (Trim(ImStyleSampleField('data-dashboard', 'body', OutDir)) <> ''));

  S := 'card template=kpi-dashboard-fhd title="Test KPI" subtitle="S" out="tpl_kpi.png"';
  Check('render template kpi-dashboard-fhd auto 1920x1080', Render(S, 'tpl_kpi.png', W, H) and (W = 1920) and (H = 1080), Format('%dx%d', [W, H]));
  S := 'card template=story-cover title="Test Story" subtitle="S" out="tpl_story.png"';
  Check('render template story-cover auto 1080x1920', Render(S, 'tpl_story.png', W, H) and (W = 1080) and (H = 1920), Format('%dx%d', [W, H]));
  S := 'card template=kpi-dashboard-fhd w=1280 h=720 title="Override" out="tpl_kpi_720.png"';
  Check('render template explicit size override 1280x720', Render(S, 'tpl_kpi_720.png', W, H) and (W = 1280) and (H = 720), Format('%dx%d', [W, H]));
  S := 'card style=skin-neon title="Neon" out="style_neon.png"';
  Check('render style skin-neon auto 1600x900', Render(S, 'style_neon.png', W, H) and (W = 1600) and (H = 900), Format('%dx%d', [W, H]));
  S := 'card template=compact-og title="Compact" out="tpl_compact.png"';
  Check('render template compact-og auto 640x360', Render(S, 'tpl_compact.png', W, H) and (W = 640) and (H = 360), Format('%dx%d', [W, H]));

  if Failures = 0 then WriteLn('ALL TESTS PASSED') else WriteLn(Failures, ' TEST(S) FAILED');
  if Failures <> 0 then Halt(1);
end.
