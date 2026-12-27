{
  Z.ImLang.ProjectFonts - keep a saved project self-contained.

  A Z.ImLang project can reference .zFont files written by Z-FontStudio.
  When the project is saved, every `font file="..."` target is copied next
  to the project inside `<project-stem>.fonts/`, file names are made
  ASCII-safe, identical files are reused, and name collisions get a numeric
  suffix instead of overwriting another font.  The script lines are rewritten
  to relative `font file="<project-stem>.fonts/<name>.zFont"` paths so the
  project folder can be moved to another platform and rendered unchanged.
}

unit Z.ImLang.ProjectFonts;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes;

type
  TImFontDirective = record
    IsFontFile: Boolean;
    FilePath: string;
    Alias: string;
  end;

{ Parse a `font ...` script line.  Supports file=/src= and a leading quoted
  positional path, with optional as=/alias=. }
function ImParseFontFileDirective(const Line: string): TImFontDirective;
{ `<project-stem>.fonts` (relative directory name next to the project file). }
function ImProjectFontsDirName(const ProjectFile: string): string;
{ ASCII-safe, cross-platform file stem; keeps letters, digits, _ - . ( ). }
function ImSafeFontFileStem(const FileName: string): string;
{ Canonical `font file="..." [as="..."]` line. }
function MakeImFontFileLine(const RelPath, Alias: string): string;

{ Copy every resolved `font file` target into `<project-stem>.fonts/`,
  rewrite the lines to relative paths, and report counts.  Returns True when
  no referenced font is missing or failed to copy. }
function ImPackageProjectFonts(var Code: string; const ProjectFile,
  SourceBaseDir: string; const SearchDirs: array of string; out Report: string;
  out CopiedCount, ReusedCount, MissingCount: Integer): Boolean;

implementation

function IsSpaceChar(C: Char): Boolean; inline;
begin
  Result := (C = ' ') or (C = #9) or (C = #13) or (C = #10);
end;

function LowerKey(const S: string): string; inline;
begin
  Result := LowerCase(Trim(S));
end;

function IsIdentChar(C: Char): Boolean; inline;
begin
  Result := not (IsSpaceChar(C) or (C = '=') or (C = '"') or (C = ''''));
end;

procedure SkipSpaces(const S: string; var P: Integer);
begin
  while (P <= Length(S)) and IsSpaceChar(S[P]) do
    Inc(P);
end;

function ReadQuoted(const S: string; var P: Integer; out Value: string): Boolean;
var
  Q: Char;
begin
  Value := '';
  Result := False;
  if (P > Length(S)) or ((S[P] <> '"') and (S[P] <> '''')) then
    Exit;
  Q := S[P];
  Inc(P);
  while P <= Length(S) do
    begin
      if S[P] = Q then
        begin
          Inc(P);
          Result := True;
          Exit;
        end;
      if (S[P] = '\') and (P < Length(S)) then
        begin
          Inc(P);
          case S[P] of
            'n': Value := Value + #10;
            'r': Value := Value + #13;
            't': Value := Value + #9;
          else
            Value := Value + S[P];
          end;
        end
      else
        Value := Value + S[P];
      Inc(P);
    end;
end;

function ReadRaw(const S: string; var P: Integer): string;
begin
  Result := '';
  while (P <= Length(S)) and (not IsSpaceChar(S[P])) do
    begin
      Result := Result + S[P];
      Inc(P);
    end;
end;

function ImParseFontFileDirective(const Line: string): TImFontDirective;
var
  S, Ident, Val: string;
  P, N: Integer;
  FirstToken: Boolean;
begin
  Result.IsFontFile := False;
  Result.FilePath := '';
  Result.Alias := '';
  S := Trim(Line);
  if (Length(S) < 5) or (LowerCase(Copy(S, 1, 4)) <> 'font') or
     (not IsSpaceChar(S[5])) then
    Exit;
  P := 5;
  SkipSpaces(S, P);
  FirstToken := True;
  while P <= Length(S) do
    begin
      SkipSpaces(S, P);
      if P > Length(S) then
        Break;
      if (S[P] = '"') or (S[P] = '''') then
        begin
          Val := '';
          if not ReadQuoted(S, P, Val) then
            Break;
          if (not Result.IsFontFile) and
             ((Pos('.zfont', LowerCase(Val)) > 0) or FirstToken) then
            Result.FilePath := Val;
          FirstToken := False;
          Continue;
        end;
      Ident := '';
      while (P <= Length(S)) and IsIdentChar(S[P]) do
        begin
          Ident := Ident + S[P];
          Inc(P);
        end;
      if Ident = '' then
        begin
          Inc(P);
          Continue;
        end;
      SkipSpaces(S, P);
      if (P <= Length(S)) and (S[P] = '=') then
        begin
          Inc(P);
          SkipSpaces(S, P);
          Val := '';
          if (P <= Length(S)) and ((S[P] = '"') or (S[P] = '''')) then
            ReadQuoted(S, P, Val)
          else
            Val := ReadRaw(S, P);
          N := 0;
          if Ident <> '' then
            N := 1;
          if (N = 1) and ((LowerKey(Ident) = 'file') or (LowerKey(Ident) = 'src')) then
            Result.FilePath := Val
          else if (N = 1) and ((LowerKey(Ident) = 'as') or (LowerKey(Ident) = 'alias')) then
            Result.Alias := Val;
        end
      else
        begin
          { Positional token: treat the first .zFont-looking token as file. }
          if (not Result.IsFontFile) and
             ((Pos('.zfont', LowerCase(Ident)) > 0) or
              (FirstToken and (LowerKey(Ident) <> 'list'))) then
            Result.FilePath := Ident;
        end;
      FirstToken := False;
    end;
  Result.IsFontFile := Result.FilePath <> '';
end;

function ImProjectFontsDirName(const ProjectFile: string): string;
var
  Stem: string;
begin
  Stem := ChangeFileExt(ExtractFileName(ProjectFile), '');
  if Trim(Stem) = '' then
    Stem := 'project';
  Result := Stem + '.fonts';
end;

function Utf8NextCodePoint(const S: string; var P: Integer): Integer;
var
  B, B2: Byte;
  Need, I: Integer;
begin
  Result := 0;
  if (P < 1) or (P > Length(S)) then
    Exit;
  B := Ord(S[P]);
  if B < $80 then
    begin
      Result := B;
      Inc(P);
      Exit;
    end;
  if (B and $E0) = $C0 then
    begin
      Result := B and $1F;
      Need := 1;
    end
  else if (B and $F0) = $E0 then
    begin
      Result := B and $0F;
      Need := 2;
    end
  else if (B and $F8) = $F0 then
    begin
      Result := B and $07;
      Need := 3;
    end
  else
    begin
      Result := B;
      Inc(P);
      Exit;
    end;
  if P + Need > Length(S) then
    begin
      Result := B;
      Inc(P);
      Exit;
    end;
  for I := 1 to Need do
    begin
      B2 := Ord(S[P + I]);
      if (B2 and $C0) <> $80 then
        begin
          Result := B;
          Inc(P);
          Exit;
        end;
      Result := (Result shl 6) or (B2 and $3F);
    end;
  Inc(P, Need + 1);
end;

function ImSafeFontFileStem(const FileName: string): string;
var
  Base: string;
  I, W: Integer;
begin
  Base := ChangeFileExt(ExtractFileName(FileName), '');
  Result := '';
  I := 1;
  while I <= Length(Base) do
    begin
      W := Utf8NextCodePoint(Base, I);
      if (W >= 0) and (W < 128) then
        begin
          if ((W >= 48) and (W <= 57)) or ((W >= 65) and (W <= 90)) or
             ((W >= 97) and (W <= 122)) or (W = Ord('_')) or
             (W = Ord('-')) or (W = Ord('.')) or (W = Ord('(')) or
             (W = Ord(')')) then
            Result := Result + Char(W)
          else
            Result := Result + '_';
        end
      else
        begin
          if (Result <> '') and (Result[Length(Result)] <> '_') then
            Result := Result + '_';
          Result := Result + 'U' + IntToHex(W, 4);
        end;
    end;
  if Result = '' then
    Result := 'Font';
end;

function EscapeDirectiveValue(const S: string): string;
begin
  Result := StringReplace(S, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
end;

function MakeImFontFileLine(const RelPath, Alias: string): string;
begin
  Result := 'font file="' + EscapeDirectiveValue(RelPath) + '"';
  if Trim(Alias) <> '' then
    Result := Result + ' as="' + EscapeDirectiveValue(Trim(Alias)) + '"';
end;

function NormalizePathForHost(const P: string): string;
begin
  Result := P;
  {$IFDEF MSWINDOWS}
  Result := StringReplace(Result, '/', '\', [rfReplaceAll]);
  {$ENDIF}
  {$IFDEF UNIX}
  Result := StringReplace(Result, '\', '/', [rfReplaceAll]);
  {$ENDIF}
end;

function IsAbsPathText(const P: string): Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := ((Length(P) >= 2) and (P[2] = ':')) or
    ((Length(P) >= 2) and (P[1] = '\') and (P[2] = '\')) or
    ((Length(P) >= 1) and ((P[1] = '\') or (P[1] = '/')));
  {$ELSE}
  Result := (Length(P) >= 1) and (P[1] = '/');
  {$ENDIF}
end;

function ResolveFontSource(const FilePath, BaseDir, ScriptDir: string;
  const SearchDirs: array of string): string;
var
  Raw, P, D: string;
  I: Integer;

  function TryFile(const Q: string): string;
  begin
    Result := '';
    if (Q = '') then
      Exit;
    if FileExists(Q) then
      Result := ExpandFileName(Q);
  end;

begin
  Result := '';
  Raw := Trim(FilePath);
  if Raw = '' then
    Exit;
  P := NormalizePathForHost(Raw);
  if IsAbsPathText(Raw) or IsAbsPathText(P) then
    begin
      Result := TryFile(P);
      if Result = '' then
        Result := TryFile(Raw);
      Exit;
    end;
  if BaseDir <> '' then
    begin
      Result := TryFile(IncludeTrailingPathDelimiter(BaseDir) + P);
      if Result <> '' then Exit;
    end;
  if ScriptDir <> '' then
    begin
      Result := TryFile(IncludeTrailingPathDelimiter(ScriptDir) + P);
      if Result <> '' then Exit;
    end;
  for I := 0 to High(SearchDirs) do
    begin
      D := Trim(SearchDirs[I]);
      if D = '' then Continue;
      D := IncludeTrailingPathDelimiter(NormalizePathForHost(D));
      Result := TryFile(D + P);
      if Result <> '' then Exit;
      Result := TryFile(D + ExtractFileName(P));
      if Result <> '' then Exit;
    end;
  Result := TryFile(P);
end;

function SameFileContent(const A, B: string): Boolean;
var
  FA, FB: TFileStream;
  NA, NB, RA, RB: Int64;
  BA, BB: array[0..65535] of Byte;
begin
  Result := False;
  if (not FileExists(A)) or (not FileExists(B)) then
    Exit;
  try
    FA := TFileStream.Create(A, fmOpenRead or fmShareDenyNone);
  except
    Exit;
  end;
  FB := nil;
  try
    try
      FB := TFileStream.Create(B, fmOpenRead or fmShareDenyNone);
      NA := FA.Size;
      NB := FB.Size;
      if NA <> NB then
        Exit;
      if NA = 0 then
        begin
          Result := True;
          Exit;
        end;
      while FA.Position < FA.Size do
        begin
          RA := FA.Read(BA, SizeOf(BA));
          RB := FB.Read(BB, SizeOf(BB));
          if (RA <> RB) or (RA <= 0) then
            Exit;
          if not CompareMem(@BA[0], @BB[0], RA) then
            Exit;
        end;
      Result := True;
    except
      Result := False;
    end;
  finally
    FA.Free;
    FB.Free;
  end;
end;

function CopyFileBytes(const Src, Dst: string): Boolean;
var
  FS, FD: TFileStream;
  Buf: array[0..65535] of Byte;
  N: Int64;
begin
  Result := False;
  FS := nil;
  FD := nil;
  try
    try
      FS := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
      FD := TFileStream.Create(Dst, fmCreate);
      while FS.Position < FS.Size do
        begin
          N := FS.Read(Buf, SizeOf(Buf));
          if N <= 0 then
            Break;
          FD.WriteBuffer(Buf, N);
        end;
      Result := FD.Size = FS.Size;
    except
      Result := False;
    end;
  finally
    FD.Free;
    FS.Free;
  end;
end;

function LeadingIndent(const S: string): string;
var
  P: Integer;
begin
  P := 1;
  while (P <= Length(S)) and ((S[P] = ' ') or (S[P] = #9)) do
    Inc(P);
  Result := Copy(S, 1, P - 1);
end;

function ImPackageProjectFonts(var Code: string; const ProjectFile,
  SourceBaseDir: string; const SearchDirs: array of string; out Report: string;
  out CopiedCount, ReusedCount, MissingCount: Integer): Boolean;
var
  ProjectDir, FontsRel, DestDir, Line, Indent, Resolved, RelPath: string;
  NewLines, Notes: TStringList;
  P, Q, N, Suffix: Integer;
  HadFinalNL: Boolean;
  Dir: TImFontDirective;
  Stem, Ext, CandidateName, CandidatePath: string;

  procedure AddNote(const S: string);
  begin
    if Notes.Count < 8 then
      Notes.Add(S);
  end;

begin
  CopiedCount := 0;
  ReusedCount := 0;
  MissingCount := 0;
  Report := '';
  if ProjectFile = '' then
    begin
      MissingCount := 1;
      Report := '工程路径为空，未打包字体';
      Result := False;
      Exit;
    end;
  ProjectDir := ExcludeTrailingPathDelimiter(ExtractFileDir(ExpandFileName(ProjectFile)));
  FontsRel := ImProjectFontsDirName(ProjectFile);
  DestDir := IncludeTrailingPathDelimiter(ProjectDir) + FontsRel;
  NewLines := TStringList.Create;
  Notes := TStringList.Create;
  try
    HadFinalNL := (Code <> '') and (Code[Length(Code)] = #10);
    P := 1;
    while P <= Length(Code) do
      begin
        Q := P;
        while (Q <= Length(Code)) and (Code[Q] <> #10) do
          Inc(Q);
        Line := Copy(Code, P, Q - P);
        if (Line <> '') and (Line[Length(Line)] = #13) then
          Delete(Line, Length(Line), 1);
        P := Q + 1;
        Dir := ImParseFontFileDirective(Line);
        if Dir.IsFontFile then
          begin
            Resolved := ResolveFontSource(Dir.FilePath, SourceBaseDir,
              ProjectDir, SearchDirs);
            if Resolved = '' then
              begin
                Inc(MissingCount);
                AddNote('未找到: ' + Dir.FilePath);
              end
            else
              begin
                if not DirectoryExists(DestDir) then
                  ForceDirectories(DestDir);
                if DirectoryExists(DestDir) then
                  begin
                    N := 0;
                    Stem := ImSafeFontFileStem(Resolved);
                    Ext := ExtractFileExt(Resolved);
                    if Ext = '' then Ext := '.zFont';
                    { Reuse an existing identical copy first, then copy to a
                      fresh non-colliding name. }
                    Suffix := 1;
                    while True do
                      begin
                        if Suffix = 1 then
                          CandidateName := Stem + Ext
                        else
                          CandidateName := Stem + '_' + IntToStr(Suffix) + Ext;
                        CandidatePath := IncludeTrailingPathDelimiter(DestDir) + CandidateName;
                        if not FileExists(CandidatePath) then
                          begin
                            if CopyFileBytes(Resolved, CandidatePath) then
                              begin
                                Inc(CopiedCount);
                                Break;
                              end
                            else
                              begin
                                Inc(MissingCount);
                                CandidateName := '';
                                AddNote('复制失败: ' + ExtractFileName(Resolved));
                                Break;
                              end;
                          end
                        else if SameFileContent(Resolved, CandidatePath) then
                          begin
                            Inc(ReusedCount);
                            Break;
                          end;
                        Inc(Suffix);
                      end;
                    if CandidateName <> '' then
                      begin
                        RelPath := FontsRel + '/' + CandidateName;
                        if LowerCase(Trim(Dir.FilePath)) <> LowerCase(Trim(RelPath)) then
                          Line := LeadingIndent(Line) +
                            MakeImFontFileLine(RelPath, Dir.Alias);
                      end;
                  end
                else
                  begin
                    Inc(MissingCount);
                    AddNote('无法创建字体目录: ' + FontsRel);
                  end;
              end;
          end;
        NewLines.Add(Line);
      end;
    if HadFinalNL and (NewLines.Count > 0) then
      Code := NewLines.Text
    else
      begin
        Code := '';
        for N := 0 to NewLines.Count - 1 do
          begin
            if N > 0 then Code := Code + #10;
            Code := Code + NewLines[N];
          end;
      end;
  finally
    NewLines.Free;
  end;

  Report := Format('随工程字体：复制 %d，复用 %d，缺失 %d',
    [CopiedCount, ReusedCount, MissingCount]);
  if Notes.Count > 0 then
    Report := Report + '；' + StringReplace(Notes.Text, #13#10, '; ', [rfReplaceAll]);
  Result := MissingCount = 0;
  Notes.Free;
end;

end.