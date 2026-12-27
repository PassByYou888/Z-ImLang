program test_project_fonts;

{$MODE DELPHI}{$H+}
{$CODEPAGE UTF8}

uses
  SysUtils, Classes, Z.ImLang.ProjectFonts;

var
  Failures: Integer = 0;

procedure Check(const Name: string; Cond: Boolean; const Detail: string = '');
begin
  if Cond then
    WriteLn('PASS  ', Name)
  else
    begin
      Inc(Failures);
      WriteLn('FAIL  ', Name);
      if Detail <> '' then
        WriteLn('      ', Detail);
    end;
end;

procedure WriteBytes(const FN, Data: string);
var
  F: TFileStream;
begin
  F := TFileStream.Create(FN, fmCreate);
  try
    if Data <> '' then
      F.WriteBuffer(Data[1], Length(Data));
  finally
    F.Free;
  end;
end;

function ReadText(const FN: string): string;
var
  F: TFileStream;
begin
  Result := '';
  F := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, F.Size);
    if F.Size > 0 then
      F.ReadBuffer(Result[1], F.Size);
  finally
    F.Free;
  end;
end;

var
  Root, LibA, LibB, Proj, OldProj, NewProj, Code, Report, S: string;
  Copied, Reused, Missing: Integer;
  OK: Boolean;
  D: TImFontDirective;
begin
  Randomize;
  D := ImParseFontFileDirective('font file="fonts/Bar.zFont" as="title"');
  Check('parse quoted file+as', D.IsFontFile and (D.FilePath = 'fonts/Bar.zFont') and
    (D.Alias = 'title'));
  D := ImParseFontFileDirective('font file=lib/foo.zFont alias=body');
  Check('parse bare file+alias', D.IsFontFile and (D.FilePath = 'lib/foo.zFont') and
    (D.Alias = 'body'));
  D := ImParseFontFileDirective('font "my font.zFont" as="mono"');
  Check('parse positional file', D.IsFontFile and (D.FilePath = 'my font.zFont') and
    (D.Alias = 'mono'));
  D := ImParseFontFileDirective('font dir="fonts"');
  Check('ignore font dir', not D.IsFontFile);
  S := #$E5#$BE#$AE#$E8#$BD#$AF#$E9#$9B#$85#$E9#$BB#$91 + ' 28(CORE).zFont';
  Check('ASCII-safe UTF-8 font stem',
    ImSafeFontFileStem(S) = 'U5FAE_U8F6F_U96C5_U9ED1_28(CORE)',
    'got=' + ImSafeFontFileStem(S));
  Check('project font dir name', ImProjectFontsDirName('work/demo.ims') = 'demo.fonts');

  Root := IncludeTrailingPathDelimiter(GetTempDir(False)) +
    'imlang_projfonts_' + IntToStr(GetProcessID) + '_' + IntToStr(Random(100000));
  LibA := Root + PathDelim + 'liba';
  LibB := Root + PathDelim + 'libb';
  Proj := Root + PathDelim + 'proj';
  ForceDirectories(LibA);
  ForceDirectories(LibB);
  ForceDirectories(Proj);
  WriteBytes(LibA + PathDelim + 'Same.zFont', 'FONT-A');
  WriteBytes(LibB + PathDelim + 'Same.zFont', 'FONT-B');
  WriteBytes(LibA + PathDelim + 'Alpha 28(CORE).zFont', 'FONT-ALPHA');

  Code := 'font file="' + StringReplace(LibA + PathDelim + 'Same.zFont', '\', '/', [rfReplaceAll]) +
    '" as="a"' + #10 +
    'font file="' + StringReplace(LibB + PathDelim + 'Same.zFont', '\', '/', [rfReplaceAll]) +
    '" as="b"' + #10 +
    'font file="' + StringReplace(LibA + PathDelim + 'Same.zFont', '\', '/', [rfReplaceAll]) +
    '" as="c"' + #10 +
    'font file="' + StringReplace(LibA + PathDelim + 'Alpha 28(CORE).zFont', '\', '/', [rfReplaceAll]) +
    '" as="title"' + #10 +
    'canvas 320x160 bg=#0f172a' + #10;
  S := Code;
  OK := ImPackageProjectFonts(S, Proj + PathDelim + 'demo.ims', Proj, [LibA, LibB],
    Report, Copied, Reused, Missing);
  Check('first package returns ok', OK and (Missing = 0));
  Check('first package copy/reuse counts', (Copied = 3) and (Reused = 1), Report);
  Check('same basename remapped to _2',
    Pos('font file="demo.fonts/Same_2.zFont" as="b"', S) > 0);
  Check('same content reused for alias c',
    Pos('font file="demo.fonts/Same.zFont" as="c"', S) > 0);
  Check('ASCII-safe project file name',
    Pos('font file="demo.fonts/Alpha_28(CORE).zFont" as="title"', S) > 0);
  Check('font copied next to project',
    FileExists(Proj + PathDelim + 'demo.fonts' + PathDelim + 'Same.zFont') and
    FileExists(Proj + PathDelim + 'demo.fonts' + PathDelim + 'Same_2.zFont') and
    FileExists(Proj + PathDelim + 'demo.fonts' + PathDelim + 'Alpha_28(CORE).zFont'));
  Check('no fourth collision file',
    not FileExists(Proj + PathDelim + 'demo.fonts' + PathDelim + 'Same_3.zFont'));

  S := Code;
  ImPackageProjectFonts(S, Proj + PathDelim + 'demo.ims', Proj, [LibA, LibB],
    Report, Copied, Reused, Missing);
  Check('second run reuses all', (Copied = 0) and (Reused = 4) and (Missing = 0), Report);

  { Save As to a new directory: relative paths in old project copy across }
  OldProj := Root + PathDelim + 'oldproj';
  NewProj := Root + PathDelim + 'newproj';
  ForceDirectories(OldProj + PathDelim + 'demo.fonts');
  ForceDirectories(NewProj);
  WriteBytes(OldProj + PathDelim + 'demo.fonts' + PathDelim + 'Same.zFont', 'FONT-A');
  S := 'font file="demo.fonts/Same.zFont" as="a"' + #10 + 'canvas 100x100' + #10;
  OK := ImPackageProjectFonts(S, NewProj + PathDelim + 'renamed.ims', OldProj, [],
    Report, Copied, Reused, Missing);
  Check('save-as copies relative font to new project',
    OK and (Copied = 1) and FileExists(NewProj + PathDelim + 'renamed.fonts' +
    PathDelim + 'Same.zFont') and (Pos('font file="renamed.fonts/Same.zFont"', S) > 0));

  S := 'font file="' + StringReplace(LibA + PathDelim + 'missing.zFont', '\', '/', [rfReplaceAll]) +
    '" as="x"' + #10;
  OK := ImPackageProjectFonts(S, Proj + PathDelim + 'warn.ims', Proj, [LibA],
    Report, Copied, Reused, Missing);
  Check('missing font reported and line kept', (not OK) and (Missing = 1) and
    (Pos('missing.zFont', S) > 0), Report);
  { ensure an all-missing project does not create an empty fonts directory }
  Check('no empty fonts directory for missing-only project',
    not DirectoryExists(Proj + PathDelim + 'warn.fonts'));

  if Failures = 0 then
    WriteLn('ALL PASS')
  else
    WriteLn('FAILURES=', Failures);
  if Failures <> 0 then
    Halt(1);
end.