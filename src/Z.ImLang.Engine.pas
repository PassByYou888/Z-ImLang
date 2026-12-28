unit Z.ImLang.Engine;

{
  Z.ImLang.Engine - interpreter of the image generation language.

  A script is a sequence of one-line statements:

      canvas 1200x630 bg=#0f172a
      let title = "Building with Z.ImLang"
      roundrect 60 150 780 260 r=32 grad=#0ea5e9,#7c3aed angle=135 shadow=18
      text "$title" 100 200 size=64 color=#fff shadow=true
      card style=hero tag="RELEASE" title="$title" subtitle="..." out="hero.png"
      fuse out="grid.png" images="a.png,b.png,c.png" cols=3 gap=16

  Statements cover the full drawing surface, styled cards from
  Z.ImLang.Catalog (`card` / `poster`), card packs (`pack` ... `item` ...
  `endpack`), multi-image fusion (`fuse`), variables (`let`) and includes.

  The engine is deterministic and headless: it only writes PNG files.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, Math,
  Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Syntax, Z.ImLang.Surface, Z.ImLang.Catalog,
  Z.ImLang.Graphs, Z.ImLang.Export, Z.ImLang.Integrations;

type
  TImRunOptions = record
    OutputFile: string;  { where to save when a script drew on the canvas but
                           never named a file ('' = don't auto save) }
    OutputDir: string;   { working folder for relative output paths and pack
                           files; '' = folder of the script }
    Width, Height: Integer; { default canvas size }
    Theme: string;       { default theme for cards }
    Quiet: Boolean;
    OutputFormat: string; { optional auto-save format ('' = infer from extension) }
    Quality: Integer;      { quality 1..100 for lossy formats }
    Matte: TImRGBA;        { matte color for formats without alpha }
    FontFile: string;      { optional .zFont (or candidate name) used for all text in the run }
    FontDir: string;       { optional candidate font folder(s), separated by ';' }
    BaseDir: string;       { optional project/script folder for resolving relative paths;
                             '' = working folder / script folder }
  end;

  TImRunResult = record
    Ok: Boolean;
    Outputs: TImStringArray;
    Diags: TImDiags;
    StmtCount: Integer;
  end;

function ImDefaultOptions: TImRunOptions;
function ImRunScript(const Src: string; const Opt: TImRunOptions): TImRunResult;
function ImRunFile(const FileName: string; const Opt: TImRunOptions): TImRunResult;
{ Convenience wrapper used by demos: renders a script file and reports saved files. }
function ImRunFileSimple(const FileName: string; out Outputs: TImStringArray): Boolean;
{ Language version string. }
function ImLangVersion: string;

implementation

type
  TImPts = array of TVec2;

  TInterp = class
  private
    FOpt: TImRunOptions;
    FOutDir: string;
    FBaseDir: string;
    FSurface: TImSurface;
    HasCanvas: Boolean;
    FSaved: Boolean;
    FDefaultOut: string;
    FTheme: string;
    FVarN: TImStringArray;
    FVarV: TImStringArray;
    FOutputs: TImStringArray;
    FDiags: TImDiags;
    FStmtCount: Integer;
    FDepth: Integer;
    FPack: Boolean;
    FPackDir: string;
    FPackTheme: string;
    FPackAuthor: string;
    FPackPrefix: string;
    FPackTag: string;
    FPackW: Integer;
    FPackH: Integer;
    FPackSeq: Integer;
    FQuiet: Boolean;
    FDiagram: TImDiagram;
    FPlan: TImPlan;
    FActiveFontName: string;
    FActiveFontPath: string;
    FFontDirs: TImStringArray;
    FAliasNames: TImStringArray;
    FAliasPaths: TImStringArray;

    procedure AddOut(const Path: string);
    procedure DoFont(const St: TImStmt);
    procedure AddFontDir(const Dir: string);
    procedure AddFontDirs(const Dirs: string);
    function ResolveFontDir(const Dir: string): string;
    function FindFontCandidate(const Query: string): string;
    function EnsureSurfaceFont(const Query, Alias: string; out UseName, UsePath: string): Boolean;
    procedure PushFont(const Query: string; out PrevName, PrevPath: string);
    procedure PopFont(const PrevName, PrevPath: string);
    function FontArgOf(const A: TImArgs): string;
    procedure DrawArrowCore(X1, Y1, X2, Y2, LW, HeadSize, Curve, Opacity: Single;
      const C: TImRGBA; const Style: string; DoubleEnded, RoundCap: Boolean);
    procedure DoArrow(const St: TImStmt);
    procedure DoCallout(const St: TImStmt);
    procedure DoHud(const St: TImStmt);
    procedure AddDiag(const St: TImStmt; const Msg: string; Fatal: Boolean = False);
    function VarGet(const Name: string; out Val: string): Boolean;
    procedure VarSet(const Name, Val: string);
    function Expand(const S: string): string;
    function ResolveOut(const Path: string): string;
    function EnsureCanvas(W, H: Integer): Boolean;
    procedure SaveCanvas(const Path: string);
    procedure SaveCanvasEx(const Path, Format: string; Quality: Integer; const Matte: TImRGBA);
    function AutoSave: Boolean;

    procedure ExecScript(const Script: TImScript; var Stopped: Boolean);
    procedure ExecStmt(const St: TImStmt; var Stopped: Boolean);
    function DoCard(const St: TImStmt; IsItem: Boolean; var OK: Boolean): string;
    function DoFuse(const St: TImStmt; var OK: Boolean): Boolean;
    procedure DoCanvas(const St: TImStmt);
    procedure DoRect(const St: TImStmt; Round: Boolean);
    procedure DoEllipse(const St: TImStmt; IsCircle: Boolean);
    procedure DoLine(const St: TImStmt);
    procedure DoPoly(const St: TImStmt; Closed: Boolean);
    procedure DoStar(const St: TImStmt);
    procedure DoImage(const St: TImStmt);
    procedure DoSDImage(const St: TImStmt);
    procedure DoLLM(const St: TImStmt);
    procedure DoLLMScript(const St: TImStmt; var Stopped: Boolean);
    procedure DoText(const St: TImStmt);
    procedure DoPara(const St: TImStmt);
    procedure DoPill(const St: TImStmt);
    procedure DoGenerative(const St: TImStmt);
    procedure DoInclude(const St: TImStmt; var Stopped: Boolean);
    procedure RenderOpenBlocks;
    procedure ResolveGraphFonts;
    procedure DoKLine(const St: TImStmt);
    procedure DoChart(const St: TImStmt);
    procedure TmpPackDims(const St: TImStmt);
  public
    constructor Create(const Opt: TImRunOptions; const BaseDir: string);
    destructor Destroy; override;
    function Run(const Src: string): TImRunResult;
  end;

function ImDefaultOptions: TImRunOptions;
begin
  Result.OutputFile := '';
  Result.OutputDir := '';
  Result.Width := 1200;
  Result.Height := 630;
  Result.Theme := 'dark';
  Result.Quiet := True;
  Result.OutputFormat := '';
  Result.Quality := 92;
  Result.Matte := ImRGBA(255, 255, 255, 255);
  Result.FontFile := '';
  Result.FontDir := '';
  Result.BaseDir := '';
end;

function ImLangVersion: string;
begin
  Result := '1.14.0';
end;

{ --------------------------------------------------------------------------- }
{ small parsing helpers                                                        }
{ --------------------------------------------------------------------------- }

function ParseColor(const V: string; const Def: TImRGBA): TImRGBA;
begin
  if V = '' then
      Exit(Def);
  if not ImHex(V, Result) and not ImNamedColor(V, Result) then
      Result := Def;
end;

function AlignOf(const S: string; Def: Integer): Integer;
var
  T: string;
begin
  T := LowerCase(ImTrim(S));
  if (T = 'center') or (T = 'centre') or (T = 'middle') or (T = 'c') then
      Result := 1
  else if (T = 'right') or (T = 'end') or (T = 'r') then
      Result := 2
  else if (T = 'left') or (T = 'start') or (T = 'l') then
      Result := 0
  else
      Result := Def;
end;

function FitOf(const S: string): string;
var
  T: string;
begin
  T := LowerCase(ImTrim(S));
  if (T = 'contain') or (T = 'inside') then
      Result := 'contain'
  else if (T = 'stretch') or (T = 'fill') then
      Result := 'stretch'
  else
      Result := 'cover';
end;

procedure ParseDim(const S: string; out W, H: Integer);
var
  T: string;
  P: TImStringArray;
  I: Integer;
begin
  W := 0;
  H := 0;
  T := ImTrim(S);
  T := StringReplace(T, 'X', 'x', [rfReplaceAll]);
  T := StringReplace(T, '×', 'x', [rfReplaceAll]);
  T := StringReplace(T, ',', 'x', [rfReplaceAll]);
  T := StringReplace(T, ' ', 'x', [rfReplaceAll]);
  P := ImSplit(T, 'x');
  if Length(P) >= 2 then
    begin
      W := ImStrToIntDef(P[0], 0);
      H := ImStrToIntDef(P[1], 0);
    end;
  if (W <= 0) or (H <= 0) then
    begin
      W := 0;
      H := 0;
    end;
  if (Length(P) > 2) and (P[2] <> '') then;
  if I > 0 then;
end;

function ParsePts(const S: string): TImPts;
var
  Toks: TImStringArray;
  I, N: Integer;
  XY: TImStringArray;
  X, Y: Single;
begin
  SetLength(Result, 0);
  Toks := ImSplitAny(S, ';');
  for I := 0 to High(Toks) do
    begin
      XY := ImSplitAny(Toks[I], ', ');
      if Length(XY) >= 2 then
        begin
          X := ImStrToFloatDef(XY[0], 0);
          Y := ImStrToFloatDef(XY[1], 0);
          N := Length(Result);
          SetLength(Result, N + 1);
          Result[N] := Vec2(X, Y);
        end;
    end;
end;

{ Resolves fill/grad: fill=#a grad=#b  or  fill=#a grad=#b,#c  or  grad=#a,#b.
  Returns True and C1,C2 when a gradient should be used. }
function ResolveColors(const A: TImArgs; const Def: TImRGBA; out C1, C2: TImRGBA): Boolean;
var
  F, G, P0, P1: string;
  Parts: TImStringArray;
  HasF: Boolean;
begin
  F := ImArg(A, 'fill', ImArg(A, 'color', ''));
  G := ImArg(A, 'grad', ImArg(A, 'gradient', ''));
  HasF := F <> '';
  C1 := ParseColor(F, Def);
  C2 := C1;
  Result := False;
  if G = '' then
      Exit;
  Parts := ImSplitAny(G, ',>');
  P0 := '';
  P1 := '';
  if Length(Parts) > 0 then
      P0 := ImTrim(Parts[0]);
  if Length(Parts) > 1 then
      P1 := ImTrim(Parts[1]);
  if (P1 = '') and (Length(Parts) = 1) and HasF then
    begin
      { fill=#a grad=#b - second stop }
      C2 := ParseColor(P0, C1);
      Result := True;
    end
  else if P1 <> '' then
    begin
      if not HasF then
          C1 := ParseColor(P0, C1);
      C2 := ParseColor(P1, C2);
      Result := True;
    end;
  if Result then
    begin
      if (C1.R = C2.R) and (C1.G = C2.G) and (C1.B = C2.B) and (C1.A = C2.A) then
          Result := False;
    end;
end;

function PosF(const A: TImArgs; Idx: Integer; const Key: string; Def: Single): Single;
begin
  if ImArgHas(A, Key) then
      Result := ImArgFloat(A, Key, Def)
  else
      Result := ImStrToFloatDef(ImArgAt(A, Idx, ''), Def);
end;

function PosI(const A: TImArgs; Idx: Integer; const Key: string; Def: Integer): Integer;
begin
  if ImArgHas(A, Key) then
      Result := ImArgInt(A, Key, Def)
  else
      Result := ImStrToIntDef(ImArgAt(A, Idx, ''), Def);
end;

function PosS(const A: TImArgs; Idx: Integer; const Key, Def: string): string;
begin
  if ImArgHas(A, Key) then
      Result := ImArg(A, Key, Def)
  else
      Result := ImArgAt(A, Idx, Def);
end;

function IsAbsPath(const P: string): Boolean;
begin
  Result := (Length(P) >= 2) and (P[2] = ':') or (Length(P) > 0) and (P[1] = '\') or (Length(P) > 0) and (P[1] = '/');
end;

{ --------------------------------------------------------------------------- }
{ TInterp                                                                      }
{ --------------------------------------------------------------------------- }

constructor TInterp.Create(const Opt: TImRunOptions; const BaseDir: string);
begin
  inherited Create;
  FOpt := Opt;
  FBaseDir := BaseDir;
  if FBaseDir <> '' then
    begin
      if (FBaseDir[Length(FBaseDir)] = '\') or (FBaseDir[Length(FBaseDir)] = '/') then
          Delete(FBaseDir, Length(FBaseDir), 1);
    end;
  FOutDir := Opt.OutputDir;
  if FOutDir = '' then
      FOutDir := FBaseDir;
  if FOutDir = '' then
      FOutDir := IncludeTrailingPathDelimiter(GetCurrentDir);
  FOutDir := IncludeTrailingPathDelimiter(ExcludeTrailingPathDelimiter(FOutDir));
  FTheme := Opt.Theme;
  if FTheme = '' then
      FTheme := 'dark';
  FQuiet := Opt.Quiet;
  FStmtCount := 0;
  FDepth := 0;
  FPack := False;
  FDefaultOut := Opt.OutputFile;
  ImDiagramInit(FDiagram);
  ImPlanInit(FPlan);
  SetLength(FFontDirs, 0);
  SetLength(FAliasNames, 0);
  SetLength(FAliasPaths, 0);
  FActiveFontName := '';
  FActiveFontPath := '';
  ImBaseDir := FBaseDir;

  { Candidate font folders: explicit option first, then per-run defaults. }
  if ImTrim(Opt.FontDir) <> '' then
      AddFontDirs(Opt.FontDir);
  AddFontDir(FOutDir + 'fonts');
  AddFontDir(FBaseDir + PathDelim + 'fonts');
  AddFontDir(FBaseDir + PathDelim + 'data' + PathDelim + 'fonts');
  AddFontDir(IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'fonts');
  AddFontDir(IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'data' + PathDelim + 'fonts');
  if ImTrim(Opt.FontFile) <> '' then
    begin
      FActiveFontPath := FindFontCandidate(ImTrim(Opt.FontFile));
      if FActiveFontPath <> '' then
        begin
          FActiveFontName := ChangeFileExt(ExtractFileName(FActiveFontPath), '');
          SetLength(FAliasNames, 1);
          SetLength(FAliasPaths, 1);
          FAliasNames[0] := FActiveFontName;
          FAliasPaths[0] := FActiveFontPath;
        end;
    end;
end;

destructor TInterp.Destroy;
begin
  if FSurface <> nil then
      FSurface.Free;
  inherited Destroy;
end;

function NormalizeFontKey(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
    begin
      C := S[I];
      if (C >= 'A') and (C <= 'Z') then
          Result := Result + Chr(Ord(C) + 32)
      else if ((C >= 'a') and (C <= 'z')) or ((C >= '0') and (C <= '9')) then
          Result := Result + C;
    end;
end;

function FontFamilyKeyOfFile(const FileName: string): string;
var
  Stem: string;
  I, Cut: Integer;
begin
  Stem := ChangeFileExt(ExtractFileName(FileName), '');
  Cut := Length(Stem) + 1;
  { Z-FontStudio naming: Family_Size[(FLAGS)].zFont; strip flags then _NN }
  for I := 1 to Length(Stem) do
      if Stem[I] = '(' then
        begin
          Cut := I;
          Break;
        end;
  Stem := Copy(Stem, 1, Cut - 1);
  for I := 2 to Length(Stem) - 1 do
      if (Stem[I] = '_') and (Stem[I + 1] >= '0') and (Stem[I + 1] <= '9') then
        begin
          Stem := Copy(Stem, 1, I - 1);
          Break;
        end;
  while (Stem <> '') and (Stem[Length(Stem)] = '_') do
      Delete(Stem, Length(Stem), 1);
  Result := NormalizeFontKey(Stem);
end;

procedure TInterp.AddFontDir(const Dir: string);
var
  P, I: Integer;
  D: string;
begin
  D := ResolveFontDir(Dir);
  if D = '' then
      Exit;
  for I := 0 to High(FFontDirs) do
      if LowerCase(FFontDirs[I]) = LowerCase(D) then
          Exit;
  P := Length(FFontDirs);
  SetLength(FFontDirs, P + 1);
  FFontDirs[P] := D;
end;

procedure TInterp.AddFontDirs(const Dirs: string);
var
  Parts: TImStringArray;
  I: Integer;
begin
  Parts := ImSplitAny(Dirs, ';|');
  for I := 0 to High(Parts) do
      if ImTrim(Parts[I]) <> '' then
          AddFontDir(ImTrim(Parts[I]));
end;

function TInterp.ResolveFontDir(const Dir: string): string;
var
  D, ExeDir: string;

  function TryDir(const P: string): string;
  begin
    if (P <> '') and DirectoryExists(P) then
        Result := ExcludeTrailingPathDelimiter(ExpandFileName(P))
    else
        Result := '';
  end;

begin
  D := ImTrim(Dir);
  if D = '' then
      Exit('');
  if IsAbsPath(D) then
      Exit(TryDir(D));
  Result := TryDir(FOutDir + D);
  if Result <> '' then Exit;
  Result := TryDir(FBaseDir + PathDelim + D);
  if Result <> '' then Exit;
  ExeDir := ExtractFilePath(ParamStr(0));
  Result := TryDir(ExeDir + D);
  if Result <> '' then Exit;
  if ImFontDir <> '' then
    begin
      Result := TryDir(ImFontDir + D);
      if Result <> '' then Exit;
    end;
  Result := TryDir(D);
end;

function TInterp.FindFontCandidate(const Query: string): string;
var
  Q, QNorm, QFile, D, Mask, Fn, BestPath, Stem, FamNorm, FileNorm: string;
  SR: TSearchRec;
  BestScore, Score: Integer;

  procedure Consider(const FilePath: string);
  var
    FN, StemKey, FamilyKey: string;
  begin
    FN := ExtractFileName(FilePath);
    StemKey := ChangeFileExt(FN, '');
    FamilyKey := FontFamilyKeyOfFile(FN);
    FileNorm := NormalizeFontKey(StemKey);
    Score := -1;
    if (LowerCase(FN) = LowerCase(QFile)) or (LowerCase(StemKey) = LowerCase(Q)) or
       (QNorm <> '') and (FileNorm = QNorm) then
        Score := 0
    else if (FamilyKey <> '') and (FamilyKey = QNorm) then
        Score := 2
    else if (QNorm <> '') and (FamilyKey <> '') and (Pos(QNorm, FamilyKey) > 0) then
        Score := 3;
    if (Score >= 0) and ((BestScore < 0) or (Score < BestScore) or
       ((Score = BestScore) and (LowerCase(FilePath) < LowerCase(BestPath)))) then
      begin
        BestScore := Score;
        BestPath := FilePath;
      end;
  end;

  procedure ScanDir(const Dir: string);
  var
    R: TSearchRec;
    Base: string;
    Sub: string;
  begin
    Base := IncludeTrailingPathDelimiter(Dir);
    if FindFirst(Base + '*.zFont', faAnyFile, R) = 0 then
      begin
        repeat
          if (R.Name <> '.') and (R.Name <> '..') and ((R.Attr and faDirectory) = 0) then
              Consider(Base + R.Name);
        until FindNext(R) <> 0;
        FindClose(R);
      end;
    if FindFirst(Base + '*', faDirectory, R) = 0 then
      begin
        repeat
          if (R.Name <> '.') and (R.Name <> '..') and ((R.Attr and faDirectory) <> 0) then
            begin
              Sub := Base + R.Name + PathDelim;
              if FindFirst(Sub + '*.zFont', faAnyFile, SR) = 0 then
                begin
                  repeat
                    if ((SR.Attr and faDirectory) = 0) then
                        Consider(Sub + SR.Name);
                  until FindNext(SR) <> 0;
                  FindClose(SR);
                end;
            end;
        until FindNext(R) <> 0;
        FindClose(R);
      end;
  end;

var
  I: Integer;
begin
  Result := '';
  Q := ImTrim(Query);
  if Q = '' then
      Exit;
  { 1) direct / existing path }
  if FileExists(Q) then
      Exit(ExpandFileName(Q));
  Result := ImResolveFontFile(Q);
  if (Result <> '') and FileExists(Result) then
      Exit(Result);
  Result := '';
  QFile := ExtractFileName(Q);
  QNorm := NormalizeFontKey(ChangeFileExt(QFile, ''));
  if QNorm = '' then
      QNorm := NormalizeFontKey(Q);
  BestPath := '';
  BestScore := -1;
  for I := 0 to High(FFontDirs) do
      ScanDir(FFontDirs[I]);
  Result := BestPath;
end;

function TInterp.EnsureSurfaceFont(const Query, Alias: string; out UseName, UsePath: string): Boolean;
var
  Q, N, P: string;
  I: Integer;
begin
  Q := ImTrim(Query);
  UseName := '';
  UsePath := '';
  if Q = '' then
      Exit(True);
  if FSurface = nil then
      EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit(False);
  { already registered alias? }
  if FSurface.HasFont(Q) then
    begin
      UseName := Q;
      for I := 0 to High(FAliasNames) do
          if LowerCase(FAliasNames[I]) = LowerCase(Q) then
            begin
              UsePath := FAliasPaths[I];
              Break;
            end;
      if UsePath = '' then
          UsePath := Q;
      Exit(True);
    end;
  P := FindFontCandidate(Q);
  if P = '' then
      Exit(False);
  N := ImTrim(Alias);
  if N = '' then
      N := Q;
  if not FSurface.UseFontAs(N, P) then
      Exit(False);
  UseName := N;
  UsePath := P;
  { remember alias }
  for I := 0 to High(FAliasNames) do
      if LowerCase(FAliasNames[I]) = LowerCase(N) then
        begin
          FAliasPaths[I] := P;
          Exit(True);
        end;
  I := Length(FAliasNames);
  SetLength(FAliasNames, I + 1);
  SetLength(FAliasPaths, I + 1);
  FAliasNames[I] := N;
  FAliasPaths[I] := P;
  Result := True;
end;

procedure TInterp.PushFont(const Query: string; out PrevName, PrevPath: string);
var
  N, P: string;
begin
  PrevName := FActiveFontName;
  PrevPath := FActiveFontPath;
  if ImTrim(Query) = '' then
      Exit;
  if EnsureSurfaceFont(ImTrim(Query), '', N, P) then
    begin
      FActiveFontName := N;
      FActiveFontPath := P;
    end;
end;

procedure TInterp.PopFont(const PrevName, PrevPath: string);
begin
  if (FSurface = nil) then
    begin
      FActiveFontName := PrevName;
      FActiveFontPath := PrevPath;
      Exit;
    end;
  if PrevName <> '' then
    begin
      if (not FSurface.HasFont(PrevName)) and (PrevPath <> '') then
          FSurface.RegisterFont(PrevName, PrevPath, False);
      if FSurface.HasFont(PrevName) then
          FSurface.SelectFont(PrevName)
      else
          FSurface.ResetFont;
    end
  else
      FSurface.ResetFont;
  FActiveFontName := PrevName;
  FActiveFontPath := PrevPath;
end;

function TInterp.FontArgOf(const A: TImArgs): string;
begin
  Result := ImArg(A, 'font', ImArg(A, 'fontname', ImArg(A, 'family', '')));
  if (Result <> '') and (ImArg(A, 'fontdir', '') <> '') then
      AddFontDirs(ImArg(A, 'fontdir', ''));
end;
procedure TInterp.AddOut(const Path: string);
var
  N: Integer;
begin
  if Path = '' then
      Exit;
  N := Length(FOutputs);
  SetLength(FOutputs, N + 1);
  FOutputs[N] := Path;
end;

procedure TInterp.AddDiag(const St: TImStmt; const Msg: string; Fatal: Boolean);
begin
  ImAddDiag(FDiags, St.Line, St.Col, Msg, Fatal);
end;

function TInterp.VarGet(const Name: string; out Val: string): Boolean;
var
  I: Integer;
begin
  for I := High(FVarN) downto 0 do
    if FVarN[I] = Name then
      begin
        Val := FVarV[I];
        Exit(True);
      end;
  Val := '';
  Result := False;
end;

procedure TInterp.VarSet(const Name, Val: string);
var
  I: Integer;
begin
  for I := High(FVarN) downto 0 do
    if FVarN[I] = Name then
      begin
        FVarV[I] := Val;
        Exit;
      end;
  I := Length(FVarN);
  SetLength(FVarN, I + 1);
  SetLength(FVarV, I + 1);
  FVarN[I] := Name;
  FVarV[I] := Val;
end;

function TInterp.Expand(const S: string): string;
var
  I, L, J: Integer;
  C: Char;
  Name, Val, Def: string;
begin
  if Pos('$', S) = 0 then
      Exit(S);
  Result := '';
  I := 1;
  L := Length(S);
  while I <= L do
    begin
      C := S[I];
      if C = '$' then
        begin
          if (I < L) and (S[I + 1] = '$') then
            begin
              Result := Result + '$';
              Inc(I, 2);
              Continue;
            end;
          J := I + 1;
          if (J <= L) and (S[J] = '{') then
            begin
              Inc(J);
              Name := '';
              while (J <= L) and (S[J] <> '}') do
                begin
                  Name := Name + S[J];
                  Inc(J);
                end;
              if J <= L then
                  Inc(J); // skip closing brace
            end
          else if (J <= L) and (S[J] = '(') then
            begin
              Inc(J);
              Name := '';
              while (J <= L) and (S[J] <> ')') do
                begin
                  Name := Name + S[J];
                  Inc(J);
                end;
              if J <= L then
                  Inc(J);
            end
          else
            begin
              Name := '';
              while (J <= L) and (S[J] in ['A' .. 'Z', 'a' .. 'z', '0' .. '9', '_', '.']) do
                begin
                  Name := Name + S[J];
                  Inc(J);
                end;
            end;
          // default value syntax: ${name|default}
          Def := '';
          if Pos('|', Name) > 0 then
            begin
              Def := Copy(Name, Pos('|', Name) + 1, Length(Name));
              Name := Copy(Name, 1, Pos('|', Name) - 1);
            end;
          if (Name <> '') and VarGet(Name, Val) then
              Result := Result + Val
          else if Def <> '' then
              Result := Result + Def
          else
              Result := Result + Copy(S, I, J - I);
          I := J;
        end
      else
        begin
          Result := Result + C;
          Inc(I);
        end;
    end;
end;

function TInterp.ResolveOut(const Path: string): string;
begin
  if Path = '' then
      Exit('');
  if IsAbsPath(Path) then
      Result := Path
  else
      Result := FOutDir + StringReplace(StringReplace(Path, '/', PathDelim, [rfReplaceAll]), '\', PathDelim, [rfReplaceAll]);
end;

function TInterp.EnsureCanvas(W, H: Integer): Boolean;
begin
  if FSurface <> nil then
    begin
      if W <= 0 then
          W := FSurface.W;
      if H <= 0 then
          H := FSurface.H;
    end
  else
    begin
      if W <= 0 then
          W := FOpt.Width;
      if H <= 0 then
          H := FOpt.Height;
    end;
  if (W <= 0) or (H <= 0) then
    begin
      W := 1200;
      H := 630;
    end;
  if (FSurface = nil) or (FSurface.W <> W) or (FSurface.H <> H) then
    begin
      if FSurface <> nil then
          FSurface.Free;
      FSurface := TImSurface.Create(W, H);
      FSurface.Clear(ImRGBA(15, 23, 42, 255));
      if FActiveFontPath <> '' then
          FSurface.UseFontAs(FActiveFontName, FActiveFontPath);
    end;
  HasCanvas := True;
  Result := True;
end;

procedure TInterp.DoFont(const St: TImStmt);
var
  A: TImArgs;
  DirS, FileS, Query, Alias, P, N, UseN, UseP: string;
  I: Integer;
begin
  A := St.Args;
  DirS := ImArg(A, 'dir', ImArg(A, 'folder', ''));
  if DirS <> '' then
      AddFontDirs(DirS);
  { `font list` lists candidate folders (quiet mode keeps stdout clean). }
  if (A.PosCount > 0) and (not ImArgHas(A, 'file')) and
     (LowerCase(ImTrim(A.PosList[0])) = 'list') then
    begin
      if not FQuiet then
        for I := 0 to High(FFontDirs) do
            WriteLn('fonts dir: ', FFontDirs[I]);
      Exit;
    end;
  FileS := PosS(A, 0, 'file', ImArg(A, 'src', ''));
  Query := ImArg(A, 'name', ImArg(A, 'family', ''));
  { `font dir="fonts"` only: just register the candidate folder. }
  if (DirS <> '') and (FileS = '') and (Query = '') then
    begin
      if not FQuiet then
        begin
          Write('fonts dir: ');
          for I := 0 to High(FFontDirs) do
            begin
              if I > 0 then Write('; ');
              Write(FFontDirs[I]);
            end;
          WriteLn;
        end;
      Exit;
    end;
  Alias := ImArg(A, 'as', ImArg(A, 'alias', ''));
  if FileS <> '' then
    begin
      P := FindFontCandidate(FileS);
      if P = '' then
        begin
          AddDiag(St, 'font not found or invalid: ' + FileS, False);
          Exit;
        end;
      if Alias = '' then
          Alias := Query;
      if Alias = '' then
          Alias := ChangeFileExt(ExtractFileName(P), '');
      if EnsureCanvas(0, 0) and (FSurface <> nil) then
        begin
          if FSurface.RegisterFont(Alias, P, True) then
            begin
              FActiveFontName := Alias;
              FActiveFontPath := P;
              if not FQuiet then
                  WriteLn('font: ', Alias, ' -> ', P);
            end
          else
              AddDiag(St, 'font not found or invalid: ' + FileS, False);
        end;
      Exit;
    end;
  if Query = '' then
    begin
      AddDiag(St, 'font: use dir="fonts", name="candidate" or file="x.zFont"', False);
      Exit;
    end;
  N := Alias;
  if N = '' then
      N := Query;
  if not EnsureCanvas(0, 0) then
      Exit;
  if EnsureSurfaceFont(Query, N, UseN, UseP) then
    begin
      if FSurface.SelectFont(UseN) then
        begin
          FActiveFontName := UseN;
          FActiveFontPath := UseP;
          if not FQuiet then
              WriteLn('font: ', UseN, ' -> ', UseP);
        end
      else
          AddDiag(St, 'font not found or invalid: ' + Query, False);
    end
  else
      AddDiag(St, 'font candidate not found: ' + Query + ' (font dirs: ' + IntToStr(Length(FFontDirs)) + ')', False);
end;
procedure TInterp.SaveCanvas(const Path: string);
begin
  SaveCanvasEx(Path, '', 92, ImRGBA(255, 255, 255, 255));
end;

procedure TInterp.SaveCanvasEx(const Path, Format: string; Quality: Integer; const Matte: TImRGBA);
var
  P: string;
  R: TImExportResult;
begin
  if (FSurface = nil) or (Path = '') then
      Exit;
  P := ResolveOut(Path);
  if P = '' then
      Exit;
  ForceDirectories(ExtractFileDir(P));
  FSurface.SaveToFileEx(P, Format, Quality, Matte, R);
  FSaved := True;
  AddOut(P);
end;

function TInterp.AutoSave: Boolean;
begin
  Result := False;
  if HasCanvas and (not FSaved) and (FDefaultOut <> '') and (FSurface <> nil) then
    begin
      SaveCanvasEx(FDefaultOut, FOpt.OutputFormat, FOpt.Quality, FOpt.Matte);
      Result := True;
    end;
end;

{ ---- canvas ---------------------------------------------------------------- }

procedure TInterp.DoCanvas(const St: TImStmt);
var
  A: TImArgs;
  Dim, BG, V, ThemeArg: string;
  W, H: Integer;
  C, C2: TImRGBA;
  P: TImPalette;
  HasGrad, R, HasBG: Boolean;
  Ang: Single;
begin
  A := St.Args;
  Dim := PosS(A, 0, 'size', '');
  if Dim = '' then
    begin
      W := PosI(A, 1, 'w', 0);
      H := PosI(A, 2, 'h', 0);
    end
  else
      ParseDim(Dim, W, H);
  if W <= 0 then
      W := ImArgInt(A, 'w', FOpt.Width);
  if H <= 0 then
      H := ImArgInt(A, 'h', FOpt.Height);
  EnsureCanvas(W, H);
  ThemeArg := ImArg(A, 'theme', '');
  if ThemeArg <> '' then
      FTheme := ThemeArg;
  BG := ImArg(A, 'bg', ImArg(A, 'background', ''));
  HasBG := (BG <> '') or ImArgHas(A, 'grad');
  if FSurface <> nil then
    begin
      if (not HasBG) and (ThemeArg <> '') then
        begin
          P := ImPaletteOf(ThemeArg);
          C := P.Bg1;
          C2 := P.Bg2;
          HasGrad := True;
          FSurface.RoundRect(0, 0, W, H, 0, C, C2, True, ImArgFloat(A, 'angle', 135), 1, 0);
        end
      else
        begin
      if BG = '' then
          BG := '#0f172a';
      HasGrad := ResolveColors(A, ParseColor(BG, ImRGBA(15, 23, 42, 255)), C, C2);
      if HasGrad then
        begin
          Ang := ImArgFloat(A, 'angle', 135);
          FSurface.RoundRect(0, 0, W, H, 0, C, C2, True, Ang, 1, 0);
        end
      else
          FSurface.Clear(ParseColor(BG, ImRGBA(15, 23, 42, 255)));
        end;
      V := ImArg(A, 'vignette', '');
      if V <> '' then
          FSurface.Vignette(ImStrToFloatDef(V, 0.4), ImRGBA(0, 0, 0, 255));
      R := ImArgBool(A, 'noise', False);
      V := ImArg(A, 'noise', '');
      if (V <> '') and (V <> 'true') and (V <> 'false') then
          FSurface.Noise(ImStrToIntDef(V, 6), ImArgInt(A, 'seed', 1));
      V := ImArg(A, 'grid', '');
      if V <> '' then
          FSurface.Grid(0, 0, W, H, ImStrToFloatDef(V, 48), ImRGBA(255, 255, 255, 255), 1, 0.04);
      if R then;
    end;
  FSaved := False;
end;

{ ---- shapes ---------------------------------------------------------------- }

procedure TInterp.DoRect(const St: TImStmt; Round: Boolean);
var
  A: TImArgs;
  X, Y, W, H, R, Ang, Op, Rot, SW, Sh, SDX, SDY: Single;
  C1, C2, StrokeC, ShC: TImRGBA;
  HasGrad: Boolean;
  StrokeS: string;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  X := PosF(A, 0, 'x', 0);
  Y := PosF(A, 1, 'y', 0);
  W := PosF(A, 2, 'w', 0);
  H := PosF(A, 3, 'h', 0);
  if Round then
      R := ImArgFloat(A, 'r', ImArgFloat(A, 'radius', 24))
  else
      R := ImArgFloat(A, 'r', ImArgFloat(A, 'radius', 0));
  Ang := ImArgFloat(A, 'angle', 135);
  Op := ImArgFloat(A, 'opacity', ImArgFloat(A, 'alpha', 1));
  Rot := ImArgFloat(A, 'rotate', 0);
  StrokeS := ImArg(A, 'stroke', '');
  SW := ImArgFloat(A, 'strokew', 2);
  Sh := ImArgFloat(A, 'shadow', 0);
  ShC := ImArgColor(A, 'shadowcolor', ImRGBA(0, 0, 0, 255));
  SDX := ImArgFloat(A, 'shadowdx', 0);
  SDY := ImArgFloat(A, 'shadowdy', 8);
  HasGrad := ResolveColors(A, ImRGBA(255, 255, 255, 255), C1, C2);
  if StrokeS <> '' then
      StrokeC := ParseColor(StrokeS, ImRGBA(255, 255, 255, 255))
  else
      StrokeC := ImRGBA(0, 0, 0, 0);
  FSurface.RoundRectEx(X, Y, W, H, R, C1, C2, HasGrad, Ang, StrokeC, SW, Sh, ShC, SDX, SDY, Op, Rot);
end;

procedure TInterp.DoEllipse(const St: TImStmt; IsCircle: Boolean);
var
  A: TImArgs;
  CX, CY, RX, RY, Op, SW, Sh, SDX, SDY: Single;
  C1, C2, StrokeC, ShC: TImRGBA;
  HasGrad: Boolean;
  StrokeS: string;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  CX := PosF(A, 0, 'cx', 0);
  CY := PosF(A, 1, 'cy', 0);
  if IsCircle then
    begin
      RX := PosF(A, 2, 'r', 0);
      RY := RX;
    end
  else
    begin
      RX := PosF(A, 2, 'rx', 0);
      RY := PosF(A, 3, 'ry', PosF(A, 2, 'rx', 0));
    end;
  Op := ImArgFloat(A, 'opacity', 1);
  StrokeS := ImArg(A, 'stroke', '');
  SW := ImArgFloat(A, 'strokew', 2);
  Sh := ImArgFloat(A, 'shadow', 0);
  ShC := ImArgColor(A, 'shadowcolor', ImRGBA(0, 0, 0, 255));
  SDX := ImArgFloat(A, 'shadowdx', 0);
  SDY := ImArgFloat(A, 'shadowdy', 6);
  HasGrad := ResolveColors(A, ImRGBA(255, 255, 255, 255), C1, C2);
  if Sh > 0 then
      FSurface.ShadowEllipse(CX, CY, RX, RY, Sh, ShC, SDX, SDY);
  FSurface.Ellipse(CX, CY, RX, RY, C1, C2, HasGrad, Op);
  if StrokeS <> '' then
    begin
      StrokeC := ParseColor(StrokeS, ImRGBA(255, 255, 255, 255));
      FSurface.StrokeEllipse(CX, CY, RX, RY, StrokeC, SW, Op);
    end;
end;

procedure TInterp.DoLine(const St: TImStmt);
var
  A: TImArgs;
  X1, Y1, X2, Y2, LW, Op: Single;
  C: TImRGBA;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  X1 := PosF(A, 0, 'x1', 0);
  Y1 := PosF(A, 1, 'y1', 0);
  X2 := PosF(A, 2, 'x2', 0);
  Y2 := PosF(A, 3, 'y2', 0);
  LW := ImArgFloat(A, 'lw', ImArgFloat(A, 'width', 2));
  Op := ImArgFloat(A, 'opacity', 1);
  C := ImArgColor(A, 'color', ImArgColor(A, 'fill', ImRGBA(255, 255, 255, 255)));
  FSurface.Line(X1, Y1, X2, Y2, C, LW, Op, ImArgBool(A, 'round', True));
end;

procedure TInterp.DoPoly(const St: TImStmt; Closed: Boolean);
var
  A: TImArgs;
  Pts: TImPts;
  LW, Op, Ang: Single;
  C1, C2: TImRGBA;
  HasGrad, V: Boolean;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  Pts := ParsePts(PosS(A, 0, 'pts', ImArg(A, 'points', '')));
  if Length(Pts) < 2 then
      Exit;
  LW := ImArgFloat(A, 'lw', 3);
  Op := ImArgFloat(A, 'opacity', 1);
  if Closed then
    begin
      HasGrad := ResolveColors(A, ImRGBA(255, 255, 255, 255), C1, C2);
      Ang := ImArgFloat(A, 'angle', 90);
      FSurface.Polygon(Pts, C1, C2, Op, HasGrad, Ang);
    end
  else
    begin
      C1 := ImArgColor(A, 'color', ImArgColor(A, 'fill', ImRGBA(255, 255, 255, 255)));
      FSurface.Polyline(Pts, C1, LW, Op);
    end;
  V := True;
  if V then;
end;

procedure TInterp.DoStar(const St: TImStmt);
var
  A: TImArgs;
  CX, CY, R1, R2, Rot, Op: Single;
  N: Integer;
  C: TImRGBA;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  CX := PosF(A, 0, 'cx', 0);
  CY := PosF(A, 1, 'cy', 0);
  R1 := PosF(A, 2, 'r', ImArgFloat(A, 'r1', 0));
  R2 := ImArgFloat(A, 'r2', R1 * 0.45);
  N := ImArgInt(A, 'n', ImArgInt(A, 'points', 5));
  Rot := ImArgFloat(A, 'rot', 0);
  Op := ImArgFloat(A, 'opacity', 1);
  C := ImArgColor(A, 'color', ImArgColor(A, 'fill', ImRGBA(250, 204, 21, 255)));
  FSurface.Star(CX, CY, R1, R2, N, Rot, C, Op);
end;

{ ---- connectors, callouts and HUD overlays --------------------------------- }

procedure TInterp.DrawArrowCore(X1, Y1, X2, Y2, LW, HeadSize, Curve, Opacity: Single;
  const C: TImRGBA; const Style: string; DoubleEnded, RoundCap: Boolean);
var
  Pts: TImPts;
  I, N: Integer;
  P0, P2, Pc: TVec2;
  T, Len, Cum, DashLen, GapLen, Phase: Single;
  OnDash: Boolean;

  function Bez(Tt: Single): TVec2;
  begin
    Result[0] := (1 - Tt) * (1 - Tt) * P0[0] + 2 * (1 - Tt) * Tt * Pc[0] + Tt * Tt * P2[0];
    Result[1] := (1 - Tt) * (1 - Tt) * P0[1] + 2 * (1 - Tt) * Tt * Pc[1] + Tt * Tt * P2[1];
  end;

  procedure DrawHead(const Tip, FromPt: TVec2; H: Single);
  var
    DX, DY, HL, NX, NY: Single;
    Tri: TImPts;
  begin
    if H <= 0.5 then
        Exit;
    DX := Tip[0] - FromPt[0];
    DY := Tip[1] - FromPt[1];
    HL := Sqrt(DX * DX + DY * DY);
    if HL < 0.01 then
        Exit;
    DX := DX / HL;
    DY := DY / HL;
    NX := -DY;
    NY := DX;
    SetLength(Tri, 3);
    Tri[0][0] := Tip[0];
    Tri[0][1] := Tip[1];
    Tri[1][0] := Tip[0] - DX * H + NX * H * 0.46;
    Tri[1][1] := Tip[1] - DY * H + NY * H * 0.46;
    Tri[2][0] := Tip[0] - DX * H - NX * H * 0.46;
    Tri[2][1] := Tip[1] - DY * H - NY * H * 0.46;
    FSurface.Polygon(Tri, C, C, Opacity, False, 0);
  end;

var
  DX, DY, PL, NX, NY, H: Single;
  St: string;
begin
  if FSurface = nil then
      Exit;
  P0[0] := X1; P0[1] := Y1;
  P2[0] := X2; P2[1] := Y2;
  DX := X2 - X1;
  DY := Y2 - Y1;
  PL := Sqrt(DX * DX + DY * DY);
  St := LowerCase(ImTrim(Style));
  if St = '' then
      St := 'solid';
  H := HeadSize;
  if H <= 0 then
      H := Max(10, LW * 5);
  { Quadratic Bezier whose midpoint is displaced by Curve pixels. }
  if PL > 0.01 then
    begin
      NX := -DY / PL;
      NY := DX / PL;
    end
  else
    begin
      NX := 0;
      NY := 0;
    end;
  Pc[0] := (X1 + X2) * 0.5 + NX * Curve * 2;
  Pc[1] := (Y1 + Y2) * 0.5 + NY * Curve * 2;

  if Abs(Curve) < 0.01 then
      N := 48
  else
      N := 64;
  SetLength(Pts, N + 1);
  for I := 0 to N do
    begin
      T := I / N;
      Pts[I] := Bez(T);
    end;

  if (St = 'solid') or (St = 'line') then
    begin
      if Abs(Curve) < 0.01 then
          FSurface.Line(Pts[0][0], Pts[0][1], Pts[N][0], Pts[N][1], C, LW, Opacity, RoundCap)
      else
          FSurface.Polyline(Pts, C, LW, Opacity);
    end
  else
    begin
      if St = 'dotted' then
        begin
          DashLen := Max(0.8, LW * 0.35);
          GapLen := Max(5, LW * 2.4);
        end
      else
        begin
          DashLen := Max(10, LW * 4.2);
          GapLen := Max(6, LW * 2.8);
        end;
      Cum := 0;
      for I := 0 to N - 1 do
        begin
          DX := Pts[I + 1][0] - Pts[I][0];
          DY := Pts[I + 1][1] - Pts[I][1];
          Len := Sqrt(DX * DX + DY * DY);
          Phase := Cum - Floor(Cum / (DashLen + GapLen)) * (DashLen + GapLen);
          OnDash := Phase < DashLen;
          if OnDash and (Len > 0.001) then
              FSurface.Line(Pts[I][0], Pts[I][1], Pts[I + 1][0], Pts[I + 1][1], C, LW, Opacity, RoundCap);
          Cum := Cum + Len;
        end;
    end;

  { Trim the line slightly so the arrow head sits on the tip cleanly. }
  DrawHead(P2, Pts[N - 1], H);
  if DoubleEnded then
      DrawHead(P0, Pts[1], H);
end;

procedure TInterp.DoArrow(const St: TImStmt);
var
  A: TImArgs;
  P1, P2, Mid: TVec2;
  X1, Y1, X2, Y2, LW, Op, Curve, Head, Sz, TW, PW, PH: Single;
  C, BgC, TxtC: TImRGBA;
  Style, LabelS, PrevN, PrevP, FontQ: string;
  DoubleEnded: Boolean;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  X1 := PosF(A, 0, 'x1', PosF(A, 0, 'fromx', 0));
  Y1 := PosF(A, 1, 'y1', PosF(A, 1, 'fromy', 0));
  X2 := PosF(A, 2, 'x2', PosF(A, 2, 'tox', X1 + 100));
  Y2 := PosF(A, 3, 'y2', PosF(A, 3, 'toy', Y1));
  P1 := ImArgPoint(A, 'from', Vec2(X1, Y1));
  P2 := ImArgPoint(A, 'to', Vec2(X2, Y2));
  LW := ImArgFloat(A, 'lw', ImArgFloat(A, 'width', 3));
  Op := ImArgFloat(A, 'opacity', 1);
  C := ImArgColor(A, 'color', ImArgColor(A, 'fill', ImArgColor(A, 'stroke', ImRGBA(56, 189, 248, 255))));
  Style := ImArg(A, 'style', ImArg(A, 'dash', 'solid'));
  Curve := ImArgFloat(A, 'curve', ImArgFloat(A, 'bend', 0));
  Head := ImArgFloat(A, 'head', ImArgFloat(A, 'arrowhead', 0));
  DoubleEnded := ImArgBool(A, 'double', ImArgBool(A, 'both', False));
  DrawArrowCore(P1[0], P1[1], P2[0], P2[1], LW, Head, Curve, Op, C, Style, DoubleEnded, True);
  LabelS := ImArg(A, 'label', ImArg(A, 'text', ''));
  if LabelS <> '' then
    begin
      FontQ := FontArgOf(A);
      PushFont(FontQ, PrevN, PrevP);
      Sz := ImArgFloat(A, 'size', 20);
      TW := FSurface.TextW(LabelS, Sz);
      PW := TW + Sz * 1.2;
      PH := Sz * 1.9;
      Mid[0] := (P1[0] + P2[0]) * 0.5;
      Mid[1] := (P1[1] + P2[1]) * 0.5;
      if Abs(Curve) > 0.01 then
        begin
          X1 := P2[0] - P1[0];
          Y1 := P2[1] - P1[1];
          LW := Sqrt(X1 * X1 + Y1 * Y1);
          if LW > 0.01 then
            begin
              Mid[0] := Mid[0] + (-Y1 / LW) * Curve;
              Mid[1] := Mid[1] + (X1 / LW) * Curve;
            end;
        end;
      BgC := ImArgColor(A, 'labelbg', ImArgColor(A, 'labelcolor', ImRGBA(15, 23, 42, 255)));
      TxtC := ImArgColor(A, 'textcolor', ImArgColor(A, 'labeltext', ImRGBA(248, 250, 252, 255)));
      FSurface.RoundRect(Mid[0] - PW * 0.5, Mid[1] - PH * 0.5, PW, PH, PH * 0.5, BgC, BgC, False, 0, Op, 0);
      FSurface.Text(LabelS, Mid[0], Mid[1] - (PH - Sz * 0.98) * 0.5, Sz, TxtC, Op, 1, False);
      PopFont(PrevN, PrevP);
    end;
end;

procedure TInterp.DoCallout(const St: TImStmt);
var
  A: TImArgs;
  Txt, FontQ, PrevN, PrevP: string;
  X, Y, W, H, Sz, Pad, R, Op, SW, Shadow, DX, DY, CX, CY: Single;
  Target, Edge: TVec2;
  HasTarget: Boolean;
  FillC, BorderC, AccentC, TxtC, ShadowC: TImRGBA;
  Lines: TImStringArray;
  Tfx: TImTextFx;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  Txt := PosS(A, 0, 'text', ImArg(A, 'value', ''));
  if Txt = '' then
      Exit;
  FontQ := FontArgOf(A);
  PushFont(FontQ, PrevN, PrevP);
  X := PosF(A, 1, 'x', 0);
  Y := PosF(A, 2, 'y', 0);
  Sz := ImArgFloat(A, 'size', 22);
  Pad := ImArgFloat(A, 'pad', ImArgFloat(A, 'padding', 16));
  Op := ImArgFloat(A, 'opacity', 1);
  R := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', 14));
  W := ImArgFloat(A, 'w', 0);
  if W <= 0 then
      W := Max(150, FSurface.TextW(Txt, Sz) + Pad * 2 + 10);
  Lines := FSurface.WrapLines(Txt, Sz, Max(40, W - Pad * 2));
  H := ImArgFloat(A, 'h', 0);
  if H <= 0 then
    begin
      if Length(Lines) < 1 then
          H := Sz * 1.4 + Pad * 2
      else
          H := Length(Lines) * Sz * 1.35 + Pad * 2;
    end;
  FillC := ImArgColor(A, 'fill', ImArgColor(A, 'bg', ImRGBA(15, 23, 42, 255)));
  AccentC := ImArgColor(A, 'accent', ImArgColor(A, 'border', ImRGBA(56, 189, 248, 255)));
  BorderC := ImArgColor(A, 'border', AccentC);
  TxtC := ImArgColor(A, 'textcolor', ImArgColor(A, 'color', ImRGBA(248, 250, 252, 255)));
  SW := ImArgFloat(A, 'strokew', ImArgFloat(A, 'borderw', 2));
  Shadow := ImArgFloat(A, 'shadow', 14);
  ShadowC := ImArgColor(A, 'shadowcolor', ImRGBA(0, 0, 0, 255));
  HasTarget := ImArgHas(A, 'target') or ImArgHas(A, 'to') or ImArgHas(A, 'anchor');
  Target := ImArgPoint(A, 'target', ImArgPoint(A, 'to', Vec2(0, 0)));
  if ImArgHas(A, 'anchor') then
      Target := ImArgPoint(A, 'anchor', Target);
  if HasTarget then
    begin
      CX := X + W * 0.5;
      CY := Y + H * 0.5;
      DX := Target[0] - CX;
      DY := Target[1] - CY;
      { clip the box-centre ray to the callout rectangle edge }
      if Abs(DX) < 0.001 then
        begin
          Edge[0] := CX;
          if DY < 0 then Edge[1] := Y else Edge[1] := Y + H;
        end
      else if Abs(DY) < 0.001 then
        begin
          Edge[1] := CY;
          if DX < 0 then Edge[0] := X else Edge[0] := X + W;
        end
      else
        begin
          if (Abs(DX) / Max(1, W * 0.5)) > (Abs(DY) / Max(1, H * 0.5)) then
            begin
              if DX > 0 then Edge[0] := X + W else Edge[0] := X;
              Edge[1] := CY + DY * ((Edge[0] - CX) / DX);
            end
          else
            begin
              if DY > 0 then Edge[1] := Y + H else Edge[1] := Y;
              Edge[0] := CX + DX * ((Edge[1] - CY) / DY);
            end;
        end;
      DrawArrowCore(Edge[0], Edge[1], Target[0], Target[1], ImArgFloat(A, 'leaderw', 2.5),
        ImArgFloat(A, 'leaderhead', 10), 0, Op, AccentC,
        ImArg(A, 'leaderstyle', 'solid'), False, True);
    end;
  if Shadow > 0.05 then
      FSurface.ShadowRoundRect(X, Y, W, H, R, Shadow, ShadowC, 0, 8);
  FSurface.RoundRectEx(X, Y, W, H, R, FillC, FillC, False, 0, BorderC, SW, 0, ShadowC, 0, 0, Op, 0);
  if ImArgHas(A, 'bar') or (ImArgFloat(A, 'bar', 4) > 0.05) then
    begin
      DX := ImArgFloat(A, 'bar', 4);
      FSurface.RoundRect(X + 4, Y + Pad * 0.55, DX, Max(8, H - Pad * 1.1), DX * 0.5,
        AccentC, AccentC, False, 0, Op, 0);
    end;
  Tfx := ImTextFxInit;
  Tfx.Uppercase := ImArgBool(A, 'uppercase', False);
  FSurface.DrawTextBlockEx(Txt, X + Pad, Y + Pad, W - Pad * 2, Sz, Sz * 1.35, TxtC, 0, Op, Tfx);
  PopFont(PrevN, PrevP);
end;

procedure TInterp.DoHud(const St: TImStmt);
var
  A: TImArgs;
  X, Y, W, H, Op, Thick, Corner, Sz, TitleSz, SubSz, Pad, R, DX, DY: Single;
  C, FillC, AccentC, TitleC, SubC, TxtC, ShadowC: TImRGBA;
  Style, TitleS, SubS, TextS, FontQ, PrevN, PrevP: string;
  I, N: Integer;
  Tfx: TImTextFx;
  Bx, By, Bw, Bh: Single;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  FontQ := FontArgOf(A);
  PushFont(FontQ, PrevN, PrevP);
  X := PosF(A, 0, 'x', 0);
  Y := PosF(A, 1, 'y', 0);
  W := PosF(A, 2, 'w', 300);
  H := PosF(A, 3, 'h', 180);
  Style := LowerCase(ImArg(A, 'style', 'frame'));
  Op := ImArgFloat(A, 'opacity', 1);
  C := ImArgColor(A, 'color', ImArgColor(A, 'accent', ImRGBA(125, 211, 252, 255)));
  AccentC := ImArgColor(A, 'accent', C);
  FillC := ImArgColor(A, 'fill', ImArgColor(A, 'bg', ImRGBA(7, 17, 31, 255)));
  TitleC := ImArgColor(A, 'titlecolor', ImArgColor(A, 'textcolor', ImRGBA(240, 249, 255, 255)));
  SubC := ImArgColor(A, 'subcolor', ImArgColor(A, 'muted', ImRGBA(148, 163, 184, 255)));
  TxtC := ImArgColor(A, 'textcolor', TitleC);
  Thick := ImArgFloat(A, 'thick', ImArgFloat(A, 'lw', 4));
  Corner := ImArgFloat(A, 'corner', 26);
  R := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', 10));
  Pad := ImArgFloat(A, 'pad', 16);
  Sz := ImArgFloat(A, 'size', 20);
  TitleS := ImArg(A, 'title', '');
  SubS := ImArg(A, 'subtitle', ImArg(A, 'sub', ''));
  TextS := ImArg(A, 'text', ImArg(A, 'body', ''));
  ShadowC := ImArgColor(A, 'shadowcolor', ImRGBA(0, 0, 0, 255));

  if Style = 'panel' then
      FSurface.RoundRectEx(X, Y, W, H, R, FillC, FillC, False, 0, AccentC, 1.5,
        ImArgFloat(A, 'shadow', 12), ShadowC, 0, 8, Op, 0)
  else if Style <> 'reticle' then
      FSurface.RoundRect(X, Y, W, H, R, FillC, FillC, False, 0, Op * 0.58, 0);

  if ImArgBool(A, 'scan', Style = 'scan') or ImArgBool(A, 'scanlines', False) then
    begin
      DY := Y + 5;
      while DY < Y + H - 3 do
        begin
          FSurface.Line(X + 4, DY, X + W - 4, DY, AccentC, 1, Op * 0.13, False);
          DY := DY + 5;
        end;
    end;
  if ImArgBool(A, 'grid', False) then
      FSurface.Grid(X + 2, Y + 2, W - 4, H - 4, ImArgFloat(A, 'gridstep', 32), AccentC, 1, Op * 0.12);

  { corner brackets on all four corners }
  if Style <> 'reticle' then
    begin
      Bx := X; By := Y; Bw := W; Bh := H;
      FSurface.Line(Bx, By, Bx + Corner, By, AccentC, Thick, Op, False);
      FSurface.Line(Bx, By, Bx, By + Corner, AccentC, Thick, Op, False);
      FSurface.Line(Bx + Bw, By, Bx + Bw - Corner, By, AccentC, Thick, Op, False);
      FSurface.Line(Bx + Bw, By, Bx + Bw, By + Corner, AccentC, Thick, Op, False);
      FSurface.Line(Bx, By + Bh, Bx + Corner, By + Bh, AccentC, Thick, Op, False);
      FSurface.Line(Bx, By + Bh, Bx, By + Bh - Corner, AccentC, Thick, Op, False);
      FSurface.Line(Bx + Bw, By + Bh, Bx + Bw - Corner, By + Bh, AccentC, Thick, Op, False);
      FSurface.Line(Bx + Bw, By + Bh, Bx + Bw, By + Bh - Corner, AccentC, Thick, Op, False);
    end;

  if ImArgBool(A, 'crosshair', False) or (Style = 'reticle') or (Style = 'crosshair') then
    begin
      DX := X + W * 0.5;
      DY := Y + H * 0.5;
      N := Round(ImArgFloat(A, 'targetr', Min(W, H) * 0.18));
      if N < 8 then N := 8;
      FSurface.StrokeEllipse(DX, DY, N, N, AccentC, 2, Op * 0.9);
      FSurface.StrokeEllipse(DX, DY, N * 0.45, N * 0.45, AccentC, 1.5, Op * 0.75);
      FSurface.Line(DX - N * 1.4, DY, DX - N * 0.25, DY, AccentC, 2, Op, False);
      FSurface.Line(DX + N * 0.25, DY, DX + N * 1.4, DY, AccentC, 2, Op, False);
      FSurface.Line(DX, DY - N * 1.4, DX, DY - N * 0.25, AccentC, 2, Op, False);
      FSurface.Line(DX, DY + N * 0.25, DX, DY + N * 1.4, AccentC, 2, Op, False);
      FSurface.FillRect(DX - 2.5, DY - 2.5, 5, 5, AccentC, Op);
    end;

  if (TitleS <> '') or (SubS <> '') or (TextS <> '') then
    begin
      TitleSz := ImArgFloat(A, 'titlesize', Sz);
      SubSz := ImArgFloat(A, 'subsize', Max(11, Sz * 0.72));
      DY := Y + Pad - 2;
      Tfx := ImTextFxInit;
      if TitleS <> '' then
        begin
          FSurface.TextEx(TitleS, X + Pad + 2, DY, TitleSz, TitleC, Op, 0, Tfx);
          DY := DY + TitleSz * 1.18;
        end;
      if SubS <> '' then
        begin
          FSurface.TextEx(SubS, X + Pad + 2, DY, SubSz, SubC, Op, 0, Tfx);
          DY := DY + SubSz * 1.4;
        end;
      if TextS <> '' then
        begin
          DY := DY + 2;
          Tfx := ImTextFxInit;
          FSurface.DrawTextBlockEx(TextS, X + Pad + 2, DY, Max(20, W - Pad * 2 - 4),
            Min(Sz, SubSz + 1), Min(Sz, SubSz + 1) * 1.35, TxtC, 0, Op, Tfx);
        end;
    end;
  PopFont(PrevN, PrevP);
end;
procedure TInterp.DoImage(const St: TImStmt);
var
  A: TImArgs;
  FileS: string;
  X, Y, W, H, R, Op, Gray, FX, FY: Single;
  FitS: string;
  Circle, HasTint: Boolean;
  Blend: TImBlendMode;
  Tint: TImRGBA;
  Focus: TVec2;
  P: string;
  IFx: TImImageFx;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  FileS := PosS(A, 0, 'file', ImArg(A, 'src', ''));
  if FileS = '' then
    begin
      AddDiag(St, 'image: missing file=', False);
      Exit;
    end;
  P := ImResolvePath(FileS);
  if not FileExists(P) then
    begin
      AddDiag(St, 'image not found: ' + FileS, False);
      Exit;
    end;
  X := PosF(A, 1, 'x', 0);
  Y := PosF(A, 2, 'y', 0);
  W := PosF(A, 3, 'w', 0);
  H := PosF(A, 4, 'h', 0);
  if W <= 0 then
      W := FSurface.W;
  if H <= 0 then
      H := FSurface.H;
  FitS := FitOf(ImArg(A, 'fit', 'cover'));
  R := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', 0));
  Circle := ImArgBool(A, 'circle', False);
  Op := ImArgFloat(A, 'opacity', 1);
  Blend := ImBlendOf(ImArg(A, 'blend', ImArg(A, 'mode', 'normal')));
  Gray := ImArgFloat(A, 'gray', 0);
  HasTint := ImArgHas(A, 'tint');
  Tint := ImArgColor(A, 'tint', ImRGBA(0, 0, 0, 0));
  Focus := ImArgPoint(A, 'focus', Vec2(0.5, 0.5));
  FX := Focus[0];
  FY := Focus[1];
  IFx := ImImageFxInit;
  IFx.Brightness := ImArgFloat(A, 'brightness', ImArgFloat(A, 'bright', 1));
  IFx.Contrast := ImArgFloat(A, 'contrast', 1);
  IFx.Saturation := ImArgFloat(A, 'saturation', ImArgFloat(A, 'sat', 1));
  IFx.Hue := ImArgFloat(A, 'hue', 0);
  IFx.Blur := ImArgFloat(A, 'blur', 0);
  IFx.Sharpen := ImArgFloat(A, 'sharpen', 0);
  IFx.Pixelate := ImArgInt(A, 'pixelate', 0);
  IFx.Vignette := ImArgFloat(A, 'vignette', 0);
  IFx.Grain := ImArgInt(A, 'grain', 0);
  IFx.Invert := ImArgBool(A, 'invert', False);
  IFx.Sepia := ImArgFloat(A, 'sepia', 0);
  if ImArgBool(A, 'duotone', False) or ImArgHas(A, 'duodark') or ImArgHas(A, 'duolight') then
    begin
      IFx.Duotone := True;
      IFx.DuoDark := ImArgColor(A, 'duodark', ImRGBA(15, 23, 42, 255));
      IFx.DuoLight := ImArgColor(A, 'duolight', ImRGBA(248, 250, 252, 255));
    end;
  IFx.FlipX := ImArgBool(A, 'flipx', ImArgBool(A, 'flipx', False));
  IFx.FlipY := ImArgBool(A, 'flipy', False);
  if not FSurface.DrawImageEx(FileS, X, Y, W, H, FitS, R, Circle, Op, Blend, Gray, Tint, HasTint, FX, FY, IFx) then
      AddDiag(St, 'image failed to load: ' + FileS, False);
end;

procedure SaveUtf8Text(const Path, Text: string);
var
  FS: TFileStream;
begin
  ForceDirectories(ExtractFileDir(Path));
  FS := TFileStream.Create(Path, fmCreate);
  try
    if Length(Text) > 0 then
        FS.WriteBuffer(Pointer(PChar(Text))^, Length(Text));
  finally
    FS.Free;
  end;
end;

function ExtractLLMCode(const S: string): string;
var
  T, Blk: string;
  P, Q, L: Integer;
begin
  T := S;
  { strip ```ims ... ``` or generic fenced block }
  P := Pos('```', T);
  if P > 0 then
    begin
      Delete(T, 1, P + 2);
      while (T <> '') and (T[1] <> #10) and (T[1] <> #13) do
          Delete(T, 1, 1);
      while (T <> '') and ((T[1] = #10) or (T[1] = #13)) do
          Delete(T, 1, 1);
      Q := Pos('```', T);
      if Q > 0 then
          T := Copy(T, 1, Q - 1);
    end;
  T := ImTrim(T);
  { drop common prose before first known statement keyword }
  Blk := T;
  for L := 1 to Length(Blk) do
    begin
      if Copy(Blk, L, 5) = 'unit ' then
        begin
          Blk := Copy(Blk, L, MaxInt);
          Break;
        end;
    end;
  Result := T;
end;

procedure TInterp.DoSDImage(const St: TImStmt);
var
  A: TImArgs;
  Req: TImSDRequest;
  Res: TImSDResult;
  Prompt, OutArg, P, VarName: string;
  X, Y, W, H, R, Op, Gray: Single;
  Blend: TImBlendMode;
  Circle: Boolean;
  IFx: TImImageFx;
begin
  A := St.Args;
  Prompt := PosS(A, 0, 'prompt', ImArg(A, 'text', ''));
  if ImTrim(Prompt) = '' then
    begin
      AddDiag(St, 'sd_image: missing prompt', False);
      Exit;
    end;
  OutArg := ImArg(A, 'out', ImArg(A, 'file', 'sd_generated.png'));
  P := ResolveOut(OutArg);
  Req := ImSDRequestInit;
  Req.Prompt := Prompt;
  Req.NegativePrompt := ImArg(A, 'negative', ImArg(A, 'negative_prompt', ''));
  Req.Model := ImArg(A, 'model', 'sd-turbo');
  Req.Width := ImArgInt(A, 'width', 512);
  Req.Height := ImArgInt(A, 'height', 512);
  Req.Steps := ImArgInt(A, 'steps', 0);
  Req.CfgScale := ImArgFloat(A, 'cfg', ImArgFloat(A, 'cfg_scale', 0));
  Req.Seed := ImArgInt(A, 'seed', -1);
  Req.TimeoutSec := ImArgInt(A, 'timeout', 300);
  Req.OutputFile := P;
  if ImArgHas(A, 'endpoint') then Req.BaseUrl := ImArg(A, 'endpoint', '');
  if ImArgHas(A, 'token') then Req.Token := ImArg(A, 'token', '');

  if not FQuiet then
      WriteLn('sd_image: requesting ', Req.Model, ' ', Req.Width, 'x', Req.Height, ' ...');
  if not ImSDGenerate(Req, Res) then
    begin
      AddDiag(St, 'sd_image: ' + Res.Error, False);
      Exit;
    end;
  VarName := ImArg(A, 'var', ImArg(A, 'name', 'sd_file'));
  VarSet(VarName, Res.FileName);

  if not ImArgBool(A, 'draw', True) then
    begin
      AddOut(Res.FileName);
      Exit;
    end;
  if FSurface = nil then
      EnsureCanvas(Res.Width, Res.Height);
  if FSurface = nil then
      Exit;
  X := PosF(A, 1, 'x', 0);
  Y := PosF(A, 2, 'y', 0);
  W := PosF(A, 3, 'w', FSurface.W);
  H := PosF(A, 4, 'h', FSurface.H);
  R := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', 0));
  Circle := ImArgBool(A, 'circle', False);
  Op := ImArgFloat(A, 'opacity', 1);
  Blend := ImBlendOf(ImArg(A, 'blend', ImArg(A, 'mode', 'normal')));
  Gray := ImArgFloat(A, 'gray', 0);
  IFx := ImImageFxInit;
  IFx.Brightness := ImArgFloat(A, 'brightness', ImArgFloat(A, 'bright', 1));
  IFx.Contrast := ImArgFloat(A, 'contrast', 1);
  IFx.Saturation := ImArgFloat(A, 'saturation', ImArgFloat(A, 'sat', 1));
  IFx.Hue := ImArgFloat(A, 'hue', 0);
  IFx.Blur := ImArgFloat(A, 'blur', 0);
  IFx.Sharpen := ImArgFloat(A, 'sharpen', 0);
  IFx.Pixelate := ImArgInt(A, 'pixelate', 0);
  IFx.Vignette := ImArgFloat(A, 'vignette', 0);
  IFx.Grain := ImArgInt(A, 'grain', 0);
  IFx.Invert := ImArgBool(A, 'invert', False);
  IFx.Sepia := ImArgFloat(A, 'sepia', 0);
  if not FSurface.DrawImageEx(Res.FileName, X, Y, W, H,
    FitOf(ImArg(A, 'fit', 'cover')), R, Circle, Op, Blend, Gray,
    ImRGBA(0, 0, 0, 0), False, 0.5, 0.5, IFx) then
      AddDiag(St, 'sd_image: generated image failed to load: ' + Res.FileName, False);
end;

procedure TInterp.DoLLM(const St: TImStmt);
var
  A: TImArgs;
  Cfg: TImLLMConfig;
  Res: TImLLMResult;
  Prompt, SystemS, OutArg, VarName, P, Err: string;
begin
  A := St.Args;
  Prompt := PosS(A, 0, 'prompt', ImArg(A, 'text', ''));
  if ImTrim(Prompt) = '' then
    begin
      AddDiag(St, 'llm: missing prompt', false);
      Exit;
    end;
  Cfg.BaseUrl := ImArg(A, 'endpoint', '');
  Cfg.Model := ImArg(A, 'model', GetEnvironmentVariable('Z_IMLANG_LLM_MODEL'));
  Cfg.ApiKey := ImArg(A, 'key', GetEnvironmentVariable('Z_IMLANG_LLM_KEY'));
  if Cfg.ApiKey = '' then Cfg.ApiKey := GetEnvironmentVariable('OPENAI_API_KEY');
  Cfg.AutoDiscovered := False;
  if Cfg.BaseUrl = '' then
    begin
      if not ImLLMResolveConfig(Cfg, Err) then
        begin
          AddDiag(St, 'llm: ' + Err, False);
          Exit;
        end;
    end;
  SystemS := ImArg(A, 'system', '你是 Z 系工具链中的写作与提示词助手，只输出用户要求的正文，不要额外解释。');
  if not ImLLMChat(Cfg, SystemS, Prompt, ImArgInt(A, 'maxtokens', 800), Res) then
    begin
      AddDiag(St, 'llm: ' + Res.Error, False);
      Exit;
    end;
  VarName := ImArg(A, 'var', ImArg(A, 'name', 'ai'));
  VarSet(VarName, Res.Text);
  OutArg := ImArg(A, 'out', '');
  if OutArg <> '' then
    begin
      P := ResolveOut(OutArg);
      SaveUtf8Text(P, Res.Text);
      if ImArgBool(A, 'emit', False) then
          AddOut(P);
    end;
end;

procedure TInterp.DoLLMScript(const St: TImStmt; var Stopped: Boolean);
var
  A: TImArgs;
  Cfg: TImLLMConfig;
  Res: TImLLMResult;
  Req, OutArg, P, Sys, Code, Err: string;
  SL: TStringList;
  Sub: TImScript;
  D: TImDiags;
  I: Integer;
begin
  A := St.Args;
  Req := PosS(A, 0, 'prompt', ImArg(A, 'request', ''));
  if ImTrim(Req) = '' then
    begin
      AddDiag(St, 'llm_script: missing request text', False);
      Exit;
    end;
  Cfg.BaseUrl := ImArg(A, 'endpoint', '');
  Cfg.Model := ImArg(A, 'model', GetEnvironmentVariable('Z_IMLANG_LLM_MODEL'));
  Cfg.ApiKey := ImArg(A, 'key', GetEnvironmentVariable('Z_IMLANG_LLM_KEY'));
  if Cfg.ApiKey = '' then Cfg.ApiKey := GetEnvironmentVariable('OPENAI_API_KEY');
  Cfg.AutoDiscovered := False;
  if Cfg.BaseUrl = '' then
    begin
      if not ImLLMResolveConfig(Cfg, Err) then
        begin
          AddDiag(St, 'llm_script: ' + Err, False);
          Exit;
        end;
    end;
  Sys := ImComposeSystemPrompt(ImArg(A, 'template', ''), ImArg(A, 'theme', ''),
    ImArgInt(A, 'w', FOpt.Width), ImArgInt(A, 'h', FOpt.Height));
  if not ImLLMChat(Cfg, Sys, Req, ImArgInt(A, 'maxtokens', 1600), Res) then
    begin
      AddDiag(St, 'llm_script: ' + Res.Error, False);
      Exit;
    end;
  Code := ExtractLLMCode(Res.Text);
  OutArg := ImArg(A, 'out', 'ai_script.ims');
  P := ResolveOut(OutArg);
  SaveUtf8Text(P, Code);
  if not ImArgBool(A, 'run', True) then
    begin
      AddOut(P);
      Exit;
    end;
  if FDepth >= 8 then
    begin
      AddDiag(St, 'llm_script: nesting too deep', False);
      Exit;
    end;
  SL := TStringList.Create;
  try
    SL.Text := Code;
    ImParseScript(SL.Text, Sub, D);
    for I := 0 to High(D) do
        ImAddDiag(FDiags, D[I].Line, D[I].Col, 'llm_script: ' + D[I].Msg, D[I].Fatal);
    Inc(FDepth);
    try
      ExecScript(Sub, Stopped);
    finally
      Dec(FDepth);
    end;
  finally
    SL.Free;
  end;
end;

procedure TInterp.DoText(const St: TImStmt);
var
  A: TImArgs;
  Txt: string;
  X, Y, Sz, Op, MaxW, ShOp, SDX, SDY: Single;
  C: TImRGBA;
  Al: Integer;
  Sh: Boolean;
  Tfx: TImTextFx;
  V, PrevN, PrevP: string;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  PushFont(FontArgOf(A), PrevN, PrevP);
  Txt := PosS(A, 0, 'text', ImArg(A, 'value', ''));
  X := PosF(A, 1, 'x', 0);
  Y := PosF(A, 2, 'y', 0);
  Sz := ImArgFloat(A, 'size', ImArgFloat(A, 'sz', 48));
  C := ImArgColor(A, 'color', ImArgColor(A, 'fill', ImRGBA(255, 255, 255, 255)));
  Al := AlignOf(ImArg(A, 'align', 'left'), 0);
  Op := ImArgFloat(A, 'opacity', 1);
  Sh := ImArgBool(A, 'shadow', False);
  ShOp := ImArgFloat(A, 'shadowopacity', 0.55);
  SDX := ImArgFloat(A, 'shadowdx', 2);
  SDY := ImArgFloat(A, 'shadowdy', 3);
  MaxW := ImArgFloat(A, 'maxw', 0);
  if MaxW > 0 then
      Sz := FSurface.FitLineSize(Txt, MaxW, Sz, ImArgFloat(A, 'minsize', 12));
  Tfx := ImTextFxInit;
  Tfx.Shadow := Sh;
  Tfx.ShadowOpacity := ShOp;
  Tfx.ShadowDX := SDX;
  Tfx.ShadowDY := SDY;
  Tfx.ShadowColor := ImArgColor(A, 'shadowcolor', ImRGBA(0, 0, 0, 255));
  V := ImArg(A, 'stroke', '');
  if V <> '' then
    begin
      if (LowerCase(V) = 'true') or (LowerCase(V) = 'yes') then
          Tfx.StrokeW := 2.5
      else
          Tfx.StrokeW := ImStrToFloatDef(V, 0);
    end;
  if ImArgHas(A, 'strokewidth') then
      Tfx.StrokeW := ImArgFloat(A, 'strokewidth', Tfx.StrokeW);
  Tfx.StrokeColor := ImArgColor(A, 'strokecolor', ImRGBA(0, 0, 0, 255));
  V := ImArg(A, 'glow', '');
  if V <> '' then
    begin
      if (LowerCase(V) = 'true') or (LowerCase(V) = 'yes') then
          Tfx.GlowW := Max(4, Sz * 0.12)
      else
          Tfx.GlowW := ImStrToFloatDef(V, 0);
    end;
  if ImArgHas(A, 'glowwidth') then
      Tfx.GlowW := ImArgFloat(A, 'glowwidth', Tfx.GlowW);
  Tfx.GlowColor := ImArgColor(A, 'glowcolor', ImRGBA(255, 255, 255, 255));
  Tfx.Spacing := ImArgFloat(A, 'spacing', 0);
  Tfx.Uppercase := ImArgBool(A, 'uppercase', False);
  FSurface.TextEx(Txt, X, Y, Sz, C, Op, Al, Tfx);
  PopFont(PrevN, PrevP);
end;

procedure TInterp.DoPara(const St: TImStmt);
var
  A: TImArgs;
  Txt: string;
  X, Y, W, Sz, LH, Op, ShOp, MaxH: Single;
  C: TImRGBA;
  Al: Integer;
  Sh: Boolean;
  Tfx: TImTextFx;
  V, PrevN, PrevP: string;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  PushFont(FontArgOf(A), PrevN, PrevP);
  Txt := PosS(A, 0, 'text', ImArg(A, 'value', ''));
  X := PosF(A, 1, 'x', 0);
  Y := PosF(A, 2, 'y', 0);
  W := PosF(A, 3, 'w', ImArgFloat(A, 'maxw', 0));
  if W <= 0 then
      W := FSurface.W;
  Sz := ImArgFloat(A, 'size', 26);
  LH := ImArgFloat(A, 'lh', 1.5);
  C := ImArgColor(A, 'color', ImArgColor(A, 'fill', ImRGBA(255, 255, 255, 255)));
  Al := AlignOf(ImArg(A, 'align', 'left'), 0);
  Op := ImArgFloat(A, 'opacity', 1);
  Sh := ImArgBool(A, 'shadow', False);
  ShOp := ImArgFloat(A, 'shadowopacity', 0.4);
  MaxH := ImArgFloat(A, 'maxh', 0);
  if MaxH > 0 then
      Sz := FSurface.FitBlockSize(Txt, W, MaxH, Sz, ImArgFloat(A, 'minsize', 12));
  Tfx := ImTextFxInit;
  Tfx.Shadow := Sh;
  Tfx.ShadowOpacity := ShOp;
  Tfx.ShadowColor := ImArgColor(A, 'shadowcolor', ImRGBA(0, 0, 0, 255));
  Tfx.ShadowDX := ImArgFloat(A, 'shadowdx', 2);
  Tfx.ShadowDY := ImArgFloat(A, 'shadowdy', 3);
  V := ImArg(A, 'stroke', '');
  if V <> '' then
    begin
      if (LowerCase(V) = 'true') or (LowerCase(V) = 'yes') then
          Tfx.StrokeW := 2.0
      else
          Tfx.StrokeW := ImStrToFloatDef(V, 0);
    end;
  if ImArgHas(A, 'strokewidth') then
      Tfx.StrokeW := ImArgFloat(A, 'strokewidth', Tfx.StrokeW);
  Tfx.StrokeColor := ImArgColor(A, 'strokecolor', ImRGBA(0, 0, 0, 255));
  V := ImArg(A, 'glow', '');
  if V <> '' then
    begin
      if (LowerCase(V) = 'true') or (LowerCase(V) = 'yes') then
          Tfx.GlowW := Max(4, Sz * 0.12)
      else
          Tfx.GlowW := ImStrToFloatDef(V, 0);
    end;
  Tfx.GlowColor := ImArgColor(A, 'glowcolor', ImRGBA(255, 255, 255, 255));
  Tfx.Spacing := ImArgFloat(A, 'spacing', 0);
  FSurface.DrawTextBlockEx(Txt, X, Y, W, Sz, Sz * LH, C, Al, Op, Tfx);
  PopFont(PrevN, PrevP);
end;

procedure TInterp.DoPill(const St: TImStmt);
var
  A: TImArgs;
  Txt: string;
  X, Y, Sz, TW, PW, PH, Op: Single;
  FillC, TxtC, StrokeC: TImRGBA;
  Al: Integer;
  PrevN, PrevP, StrokeS: string;
  SW, PadX, PadY, R: Single;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  Txt := PosS(A, 0, 'text', ImArg(A, 'value', ''));
  if Txt = '' then
      Exit;
  PushFont(FontArgOf(A), PrevN, PrevP);
  X := PosF(A, 1, 'x', 0);
  Y := PosF(A, 2, 'y', 0);
  Sz := ImArgFloat(A, 'size', 22);
  FillC := ImArgColor(A, 'fill', ImArgColor(A, 'color', ImRGBA(56, 189, 248, 255)));
  TxtC := ImArgColor(A, 'textcolor', ImArgColor(A, 'fg', ImRGBA(255, 255, 255, 255)));
  Al := AlignOf(ImArg(A, 'align', 'left'), 0);
  Op := ImArgFloat(A, 'opacity', 1);
  PadX := ImArgFloat(A, 'padx', ImArgFloat(A, 'pad', Sz * 0.75));
  PadY := ImArgFloat(A, 'pady', ImArgFloat(A, 'pad', Sz * 0.45));
  TW := FSurface.TextW(Txt, Sz);
  PW := TW + PadX * 2;
  PH := Sz * 1.08 + PadY * 2;
  R := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', PH * 0.5));
  if ImArgHas(A, 'w') then PW := ImArgFloat(A, 'w', PW);
  if ImArgHas(A, 'h') then PH := ImArgFloat(A, 'h', PH);
  if Al = 1 then
      X := X - PW * 0.5
  else if Al = 2 then
      X := X - PW;
  StrokeS := ImArg(A, 'stroke', '');
  SW := ImArgFloat(A, 'strokew', 1.5);
  if StrokeS <> '' then
      StrokeC := ParseColor(StrokeS, ImRGBA(255, 255, 255, 255))
  else
      StrokeC := ImRGBA(0, 0, 0, 0);
  FSurface.RoundRectEx(X, Y, PW, PH, R, FillC, FillC, False, 0, StrokeC, SW, 0, ImRGBA(0, 0, 0, 255), 0, 0, Op, 0);
  FSurface.Text(Txt, X + PW * 0.5, Y + (PH - Sz * 0.98) * 0.5, Sz, TxtC, Op, 1, False);
  PopFont(PrevN, PrevP);
end;

procedure TInterp.DoGenerative(const St: TImStmt);
var
  A: TImArgs;
  K: string;
  C: TImRGBA;
  X, Y, W, H, V1, V2, V3, V4, V5, Op, LW: Single;
  N: Integer;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then
      Exit;
  K := St.Kw;
  if K = 'vignette' then
    begin
      V1 := PosF(A, 0, 'strength', ImArgFloat(A, 'amount', 0.45));
      C := ImArgColor(A, 'color', ImRGBA(0, 0, 0, 255));
      FSurface.Vignette(V1, C);
    end
  else if K = 'noise' then
    begin
      N := Round(PosF(A, 0, 'amount', 8));
      FSurface.Noise(N, ImArgInt(A, 'seed', 1));
    end
  else if K = 'blur' then
    begin
      V1 := PosF(A, 0, 'sigma', 6);
      FSurface.BlurAll(V1);
    end
  else if K = 'stripes' then
    begin
      X := PosF(A, 0, 'x', 0);
      Y := PosF(A, 1, 'y', 0);
      W := PosF(A, 2, 'w', FSurface.W);
      H := PosF(A, 3, 'h', FSurface.H);
      V1 := ImArgFloat(A, 'gap', 36);
      V2 := ImArgFloat(A, 'thick', 12);
      V3 := ImArgFloat(A, 'angle', -30);
      C := ImArgColor(A, 'color', ImRGBA(255, 255, 255, 255));
      Op := ImArgFloat(A, 'opacity', 0.1);
      FSurface.Stripes(X, Y, W, H, V1, V2, V3, C, Op);
    end
  else if K = 'grid' then
    begin
      X := PosF(A, 0, 'x', 0);
      Y := PosF(A, 1, 'y', 0);
      W := PosF(A, 2, 'w', FSurface.W);
      H := PosF(A, 3, 'h', FSurface.H);
      V1 := ImArgFloat(A, 'step', ImArgFloat(A, 'gap', 48));
      C := ImArgColor(A, 'color', ImRGBA(255, 255, 255, 255));
      LW := ImArgFloat(A, 'lw', 1);
      Op := ImArgFloat(A, 'opacity', 0.06);
      FSurface.Grid(X, Y, W, H, V1, C, LW, Op);
    end
  else if K = 'dots' then
    begin
      X := PosF(A, 0, 'x', 0);
      Y := PosF(A, 1, 'y', 0);
      W := PosF(A, 2, 'w', FSurface.W);
      H := PosF(A, 3, 'h', FSurface.H);
      V1 := ImArgFloat(A, 'gap', 30);
      V2 := ImArgFloat(A, 'radius', ImArgFloat(A, 'r', 2));
      C := ImArgColor(A, 'color', ImRGBA(255, 255, 255, 255));
      Op := ImArgFloat(A, 'opacity', 0.1);
      FSurface.Dots(X, Y, W, H, V1, V2, C, Op);
    end
  else if K = 'rings' then
    begin
      X := PosF(A, 0, 'cx', 0);
      Y := PosF(A, 1, 'cy', 0);
      V1 := ImArgFloat(A, 'r0', ImArgFloat(A, 'r', 100));
      V2 := ImArgFloat(A, 'rstep', ImArgFloat(A, 'step', 40));
      N := ImArgInt(A, 'count', 4);
      C := ImArgColor(A, 'color', ImRGBA(255, 255, 255, 255));
      LW := ImArgFloat(A, 'lw', 2);
      Op := ImArgFloat(A, 'opacity', 0.2);
      FSurface.Rings(X, Y, V1, V2, N, C, LW, Op);
    end
  else if K = 'fade' then
    begin
      X := PosF(A, 0, 'x', 0);
      Y := PosF(A, 1, 'y', 0);
      W := PosF(A, 2, 'w', FSurface.W);
      H := PosF(A, 3, 'h', FSurface.H);
      C := ImArgColor(A, 'color', ImRGBA(0, 0, 0, 255));
      Op := ImArgFloat(A, 'opacity', 0.4);
      FSurface.FillRect(X, Y, W, H, C, Op);
    end;
  V4 := 0;
  V5 := 0;
end;

{ ---- styled cards ---------------------------------------------------------- }

function TInterp.DoCard(const St: TImStmt; IsItem: Boolean; var OK: Boolean): string;
var
  A: TImArgs;
  F: TImCardFields;
  Style, StyleIn, Theme, DefTheme, OutS, TitleS, FmtS: string;
  W, H, Q, DefW, DefH: Integer;
  Matte: TImRGBA;
  ExpRes: TImExportResult;
  Surf: TImSurface;
  P: TImPalette;
  FontQ, FontP: string;
begin
  Result := '';
  OK := False;
  A := St.Args;
  Style := ImArg(A, 'style', ImArg(A, 'template', ''));
  if Style = '' then
      Style := 'hero';
  if not ImResolveCardKind(Style, StyleIn, DefW, DefH, DefTheme) then
    begin
      AddDiag(St, 'unknown card style/template "' + Style + '" (see --list-styles / --list-templates)', False);
      Exit;
    end;
  F := ImCardFieldsInit;
  F.Title := ImArg(A, 'title', ImArg(A, 'heading', ''));
  F.Subtitle := ImArg(A, 'subtitle', ImArg(A, 'sub', ''));
  F.Body := ImArg(A, 'body', ImArg(A, 'text', ''));
  F.Tag := ImArg(A, 'tag', ImArg(A, 'label', ''));
  F.Author := ImArg(A, 'author', ImArg(A, 'by', ''));
  F.Date := ImArg(A, 'date', ImArg(A, 'issue', ''));
  F.Footer := ImArg(A, 'footer', ImArg(A, 'cta', ''));
  F.Number := ImArg(A, 'number', ImArg(A, 'num', ''));
  F.Quote := ImArg(A, 'quote', '');
  F.Image := ImArg(A, 'image', ImArg(A, 'img', ''));
  F.Image2 := ImArg(A, 'image2', ImArg(A, 'img2', ''));
  F.Avatar := ImArg(A, 'avatar', '');
  if IsItem then
    begin
      if F.Author = '' then
          F.Author := FPackAuthor;
      if F.Tag = '' then
          F.Tag := FPackTag;
    end;
  Theme := ImArg(A, 'theme', '');
  if Theme = '' then
    begin
      if IsItem and (FPackTheme <> '') then
          Theme := FPackTheme
      else if (DefTheme <> '') and ((FTheme = '') or (FTheme = 'dark')) then
          Theme := DefTheme
      else
          Theme := FTheme;
    end;
  W := ImArgInt(A, 'w', 0);
  H := ImArgInt(A, 'h', 0);
  if (W <= 0) or (H <= 0) then
    begin
      if IsItem and (FPackW > 0) then
        begin
          if W <= 0 then
              W := FPackW;
          if H <= 0 then
              H := FPackH;
        end;
    end;
  if W <= 0 then
    begin
      if DefW > 0 then W := DefW else W := 1200;
    end;
  if H <= 0 then
    begin
      if DefH > 0 then H := DefH else H := 630;
    end;
  P := ImPaletteOf(Theme);
  P := ImApplyPaletteOverride(P, ImArg(A, 'bg', ImArg(A, 'background', '')),
    ImArg(A, 'accent', ImArg(A, 'primary', ImArg(A, 'fill', ''))), ImArg(A, 'accent2', ''));
  Surf := TImSurface.Create(W, H);
  try
    FontQ := FontArgOf(A);
    if FontQ = '' then
        FontQ := FActiveFontName;
    if FontQ <> '' then
      begin
        if (FActiveFontName = FontQ) and (FActiveFontPath <> '') then
            FontP := FActiveFontPath
        else
            FontP := FindFontCandidate(FontQ);
        if FontP <> '' then
            Surf.RegisterFont(FontQ, FontP, True);
      end;
    if not ImDrawCardWithPalette(Surf, StyleIn, F, P) then
      begin
        AddDiag(St, 'card style failed: ' + Style, False);
        Exit;
      end;
    OutS := ImArg(A, 'out', ImArg(A, 'output', ''));
    if OutS = '' then
      begin
        if IsItem and FPack and (FPackDir <> '') then
          begin
            Inc(FPackSeq);
            TitleS := F.Title;
            if TitleS = '' then
                TitleS := F.Tag;
            if TitleS = '' then
                TitleS := Style;
            OutS := FPackDir + '/' + FPackPrefix + Format('%.2d', [FPackSeq]) + '_' + ImSlug(TitleS) + '.png';
          end
        else if FDefaultOut <> '' then
            OutS := FDefaultOut
        else
            OutS := 'card_' + ImCanonStyle(StyleIn) + '.png';
      end;
    OutS := ResolveOut(OutS);
    ForceDirectories(ExtractFileDir(OutS));
    if (ImArg(A, 'format', ImArg(A, 'as', '')) <> '') or
       (ImArgIndex(A, 'quality') >= 0) or (ImArgIndex(A, 'matte') >= 0) then
      begin
        FmtS := ImArg(A, 'format', ImArg(A, 'as', ''));
        Q := ImArgInt(A, 'quality', 92);
        Matte := ParseColor(ImArg(A, 'matte', ''), ImRGBA(255, 255, 255, 255));
        Surf.SaveToFileEx(OutS, FmtS, Q, Matte, ExpRes);
      end
    else
      Surf.SaveToFile(OutS);
    AddOut(OutS);
    Result := OutS;
    OK := True;
  finally
    Surf.Free;
  end;
end;

{ ---- multi-image fusion ---------------------------------------------------- }

function TInterp.DoFuse(const St: TImStmt; var OK: Boolean): Boolean;
var
  A, Imgs: TImStringArray;
  A1: TImArgs;
  Raw, Layout, OutS, FitS, BgS, P, FmtS: string;
  Q: Integer;
  Matte: TImRGBA;
  ExpRes: TImExportResult;
  W, H, Pad, Gap, R, Op: Single;
  Cols, N, I, J, Col, Row, Rows: Integer;
  C1, C2, BgC: TImRGBA;
  Surf: TImSurface;
  CellX, CellY, CellW, CellH: Single;
  ImgPath: string;
  HeroW, HeroH, HeroY: Single;
  RestN: Integer;
  RCols: Integer;
begin
  Result := False;
  OK := False;
  A1 := St.Args;
  A := ImSplitAny(StringReplace(PosS(A1, 0, 'images', ImArg(A1, 'files', '')), #10, ';', [rfReplaceAll]), ',;|');
  SetLength(Imgs, 0);
  for I := 0 to High(A) do
    if ImTrim(A[I]) <> '' then
      begin
        P := ImTrim(A[I]);
        if (FOutDir <> '') and (not FileExists(P)) and
           (FileExists(FOutDir + PathDelim + P)) then
            P := FOutDir + PathDelim + P;
        N := Length(Imgs);
        SetLength(Imgs, N + 1);
        Imgs[N] := P;
      end;
  N := Length(Imgs);
  if N = 0 then
    begin
      AddDiag(St, 'fuse: no images given (images="a.png,b.png")', False);
      Exit;
    end;
  W := ImArgFloat(A1, 'w', 1200);
  H := ImArgFloat(A1, 'h', 630);
  if (W < 16) or (H < 16) then
    begin
      W := 1200;
      H := 630;
    end;
  Layout := LowerCase(ImArg(A1, 'layout', ImArg(A1, 'mode', 'grid')));
  Pad := ImArgFloat(A1, 'pad', 24);
  Gap := ImArgFloat(A1, 'gap', 16);
  R := ImArgFloat(A1, 'radius', ImArgFloat(A1, 'r', 16));
  FitS := FitOf(ImArg(A1, 'fit', 'cover'));
  Op := ImArgFloat(A1, 'opacity', 1);
  Cols := ImArgInt(A1, 'cols', 0);
  BgS := ImArg(A1, 'bg', '');
  if BgS = '' then
      BgC := ImPaletteOf(ImArg(A1, 'theme', FTheme)).Bg1
  else
      BgC := ParseColor(BgS, ImRGBA(15, 23, 42, 255));
  OutS := ImArg(A1, 'out', ImArg(A1, 'output', ''));
  if OutS = '' then
      OutS := 'fuse.png';
  OutS := ResolveOut(OutS);
  Surf := TImSurface.Create(Round(W), Round(H));
  try
    Surf.Clear(BgC);
    if ResolveColors(A1, BgC, C1, C2) then
        Surf.RoundRect(0, 0, W, H, 0, C1, C2, True, ImArgFloat(A1, 'angle', 135), 1, 0);
    if N = 1 then
      begin
        if not Surf.DrawImage(Imgs[0], Pad, Pad, W - Pad * 2, H - Pad * 2, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
            AddDiag(St, 'fuse: image not found: ' + Imgs[0], False);
      end
    else if Layout = 'row' then
      begin
        CellW := (W - Pad * 2 - Gap * (N - 1)) / N;
        CellH := H - Pad * 2;
        for I := 0 to N - 1 do
          begin
            CellX := Pad + I * (CellW + Gap);
            if not Surf.DrawImage(Imgs[I], CellX, Pad, CellW, CellH, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                AddDiag(St, 'fuse: image not found: ' + Imgs[I], False);
          end;
      end
    else if Layout = 'column' then
      begin
        CellW := W - Pad * 2;
        CellH := (H - Pad * 2 - Gap * (N - 1)) / N;
        for I := 0 to N - 1 do
          begin
            CellY := Pad + I * (CellH + Gap);
            if not Surf.DrawImage(Imgs[I], Pad, CellY, CellW, CellH, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                AddDiag(St, 'fuse: image not found: ' + Imgs[I], False);
          end;
      end
    else if (Layout = 'hero') or (Layout = 'mosaic') then
      begin
        RestN := N - 1;
        if RestN = 1 then
            RCols := 1
        else if RestN <= 4 then
            RCols := 1
        else
            RCols := 2;
        { keep a single right-hand column at 16:9 so its cards are not cropped }
        if RCols = 1 then
          begin
            CellH := (H - Pad * 2 - Gap * (RestN - 1)) / RestN;
            CellW := CellH * 16 / 9;
            if CellW > (W - Pad * 2 - Gap) * 0.42 then
                CellW := (W - Pad * 2 - Gap) * 0.42;
            HeroW := W - Pad * 2 - Gap - CellW;
          end
        else
            HeroW := (W - Pad * 2 - Gap) * 0.62;
        HeroH := HeroW * 9 / 16;
        if HeroH > H - Pad * 2 then
            HeroH := H - Pad * 2;
        HeroY := Pad + ((H - Pad * 2) - HeroH) * 0.5;
        if not Surf.DrawImage(Imgs[0], Pad, HeroY, HeroW, HeroH, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
            AddDiag(St, 'fuse: image not found: ' + Imgs[0], False);
        if RCols = 1 then
          begin
            Rows := RestN;
            CellW := W - Pad * 2 - HeroW - Gap;
            CellH := (H - Pad * 2 - Gap * (Rows - 1)) / Rows;
            for I := 0 to RestN - 1 do
              begin
                CellX := Pad + HeroW + Gap;
                CellY := Pad + I * (CellH + Gap);
                if not Surf.DrawImage(Imgs[I + 1], CellX, CellY, CellW, CellH, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                    AddDiag(St, 'fuse: image not found: ' + Imgs[I + 1], False);
              end;
          end
        else
          begin
            Cols := 2;
            Rows := (RestN + Cols - 1) div Cols;
            CellW := (W - Pad * 2 - HeroW - Gap - Gap) / 2;
            CellH := (H - Pad * 2 - Gap * (Rows - 1)) / Rows;
            for I := 0 to RestN - 1 do
              begin
                Col := I mod Cols;
                Row := I div Cols;
                CellX := Pad + HeroW + Gap + Col * (CellW + Gap);
                CellY := Pad + Row * (CellH + Gap);
                if not Surf.DrawImage(Imgs[I + 1], CellX, CellY, CellW, CellH, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                    AddDiag(St, 'fuse: image not found: ' + Imgs[I + 1], False);
              end;
          end;
      end
    else if Layout = 'overlay' then
      begin
        { blend all pictures on top of each other as a soft cross-fade }
        for I := 0 to N - 1 do
          begin
            ImgPath := Imgs[I];
            if I = 0 then
              begin
                if not Surf.DrawImage(ImgPath, 0, 0, W, H, FitS, 0, False, 1, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                    AddDiag(St, 'fuse: image not found: ' + ImgPath, False);
              end
            else
              begin
                if not Surf.DrawImage(ImgPath, 0, 0, W, H, FitS, 0, False, ImArgFloat(A1, 'mix', 0.5), ImBlendOf(ImArg(A1, 'blend', 'overlay')), 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                    AddDiag(St, 'fuse: image not found: ' + ImgPath, False);
              end;
          end;
      end
    else
      begin
        { grid }
        if Cols <= 0 then
          begin
            if N <= 1 then
                Cols := 1
            else if N <= 4 then
                Cols := 2
            else if N <= 9 then
                Cols := 3
            else
                Cols := 4;
          end;
        Rows := (N + Cols - 1) div Cols;
        CellW := (W - Pad * 2 - Gap * (Cols - 1)) / Cols;
        CellH := (H - Pad * 2 - Gap * (Rows - 1)) / Rows;
        for I := 0 to N - 1 do
          begin
            Col := I mod Cols;
            Row := I div Cols;
            CellX := Pad + Col * (CellW + Gap);
            CellY := Pad + Row * (CellH + Gap);
            if not Surf.DrawImage(Imgs[I], CellX, CellY, CellW, CellH, FitS, R, False, Op, ibmNormal, 0, ImRGBA(0, 0, 0, 255), False, 0.5, 0.5) then
                AddDiag(St, 'fuse: image not found: ' + Imgs[I], False);
          end;
      end;
    ForceDirectories(ExtractFileDir(OutS));
    if (ImArg(A1, 'format', ImArg(A1, 'as', '')) <> '') or
       (ImArgIndex(A1, 'quality') >= 0) or (ImArgIndex(A1, 'matte') >= 0) then
      begin
        FmtS := ImArg(A1, 'format', ImArg(A1, 'as', ''));
        Q := ImArgInt(A1, 'quality', 92);
        Matte := ParseColor(ImArg(A1, 'matte', ''), ImRGBA(255, 255, 255, 255));
        Surf.SaveToFileEx(OutS, FmtS, Q, Matte, ExpRes);
      end
    else
      Surf.SaveToFile(OutS);
    AddOut(OutS);
    Result := True;
    OK := True;
    J := 0;
  finally
    Surf.Free;
  end;
end;

{ ---- include --------------------------------------------------------------- }

procedure TInterp.DoInclude(const St: TImStmt; var Stopped: Boolean);
var
  FileS, P: string;
  SL: TStringList;
  Sub: TImScript;
  D: TImDiags;
  I: Integer;
begin
  FileS := PosS(St.Args, 0, 'file', ImArg(St.Args, 'src', ''));
  if FileS = '' then
    begin
      AddDiag(St, 'include: missing file', False);
      Exit;
    end;
  P := ImResolvePath(FileS);
  if not FileExists(P) then
    begin
      AddDiag(St, 'include: file not found: ' + FileS, False);
      Exit;
    end;
  if FDepth >= 8 then
    begin
      AddDiag(St, 'include: nesting too deep', False);
      Exit;
    end;
  SL := TStringList.Create;
  try
    {$IFDEF FPC}
    SL.LoadFromFile(P);
{$ELSE}
    SL.LoadFromFile(P, TEncoding.UTF8);
{$ENDIF}
    ImParseScript(SL.Text, Sub, D);
    for I := 0 to High(D) do
        ImAddDiag(FDiags, D[I].Line, D[I].Col, FileS + ': ' + D[I].Msg, D[I].Fatal);
    Inc(FDepth);
    try
      ExecScript(Sub, Stopped);
    finally
      Dec(FDepth);
    end;
  finally
    SL.Free;
  end;
end;

{ ---- statement execution --------------------------------------------------- }

procedure TInterp.ExecStmt(const St: TImStmt; var Stopped: Boolean);
var
  LSt: TImStmt;
  A: TImArgs;
  I, J, Q: Integer;
  K, V, OutS, StyleS, FmtS, PrevFN, PrevFP: string;
  Matte: TImRGBA;
  ExpFiles: TImStringArray;
  ExpRes: TImExportResult;
  OK: Boolean;
begin
  { expand $variables in every argument value }
  LSt := St;
  ImArgsInit(LSt.Args);
  for I := 0 to St.Args.Count - 1 do
      ImArgsAdd(LSt.Args, St.Args.Items[I].Key, Expand(St.Args.Items[I].Value));
  for I := 0 to St.Args.PosCount - 1 do
      ImArgsAddPos(LSt.Args, Expand(St.Args.PosList[I]));
  A := LSt.Args;
  K := LSt.Kw;
  Inc(FStmtCount);

  if K = 'canvas' then
      DoCanvas(LSt)
  else if (K = 'size') or (K = 'reset') then
      DoCanvas(LSt)
  else if K = 'out' then
    begin
      OutS := PosS(A, 0, 'file', ImArg(A, 'path', ''));
      if OutS <> '' then
          FDefaultOut := OutS;
      FSaved := False;
    end
  else if K = 'save' then
    begin
      OutS := PosS(A, 0, 'file', ImArg(A, 'out', ''));
      if OutS = '' then
          OutS := FDefaultOut;
      FmtS := ImArg(A, 'format', ImArg(A, 'as', ''));
      Q := ImArgInt(A, 'quality', 92);
      Matte := ParseColor(ImArg(A, 'matte', ImArg(A, 'bg', '')), ImRGBA(255, 255, 255, 255));
      if OutS = '' then
          AddDiag(LSt, 'save: no output path (use out "file.png")', False)
      else
        begin
          if (FmtS <> '') and (ExtractFileExt(OutS) = '') then
              OutS := OutS + '.' + ImExportNormalizeFormat(FmtS);
          SaveCanvasEx(OutS, FmtS, Q, Matte);
        end;
    end
  else if (K = 'export') or (K = 'exportall') then
    begin
      OutS := PosS(A, 0, 'file', ImArg(A, 'out', ImArg(A, 'to', '')));
      FmtS := ImArg(A, 'format', ImArg(A, 'as', ''));
      Q := ImArgInt(A, 'quality', 92);
      Matte := ParseColor(ImArg(A, 'matte', ImArg(A, 'bg', '')), ImRGBA(255, 255, 255, 255));
      if FSurface = nil then
          AddDiag(LSt, K + ': nothing to export (draw on canvas first)', False)
      else if OutS = '' then
          AddDiag(LSt, K + ': no output path (export "card.webp")', False)
      else if K = 'exportall' then
        begin
          OutS := ResolveOut(OutS);
          ForceDirectories(ExtractFileDir(OutS));
          J := ImExportAll(FSurface.Ras, ChangeFileExt(OutS, ''), Q, Matte, ExpFiles);
          for I := 0 to High(ExpFiles) do
              AddOut(ExpFiles[I]);
          FSaved := True;
          if J = 0 then
              AddDiag(LSt, 'exportall: no formats written', False);
        end
      else
        begin
          FmtS := ImExportNormalizeFormat(FmtS);
          if FmtS = '' then
              FmtS := ImExportNormalizeFormat(ExtractFileExt(OutS));
          if FmtS = '' then
              FmtS := 'png';
          if ExtractFileExt(OutS) = '' then
              OutS := OutS + '.' + FmtS;
          OutS := ResolveOut(OutS);
          ForceDirectories(ExtractFileDir(OutS));
          if not FSurface.SaveToFileEx(OutS, FmtS, Q, Matte, ExpRes) then
              AddDiag(LSt, 'export failed: ' + ExpRes.Note, False);
          FSaved := True;
          AddOut(OutS);
        end;
    end
  else if (K = 'let') or (K = 'var') or (K = 'set') then
    begin
      if (A.Count >= 1) and (A.PosCount = 0) then
        begin
          K := A.Items[0].Key;
          V := A.Items[0].Value;
          if Copy(K, 1, 1) = '$' then
              Delete(K, 1, 1);
          VarSet(K, V);
        end
      else if A.PosCount >= 2 then
        begin
          K := A.PosList[0];
          if Copy(K, 1, 1) = '$' then
              Delete(K, 1, 1);
          V := '';
          for I := 1 to A.PosCount - 1 do
            begin
              if I > 1 then
                  V := V + ' ';
              V := V + A.PosList[I];
            end;
          VarSet(K, V);
        end
      else if (A.Count >= 1) then
        begin
          K := A.Items[0].Key;
          V := A.Items[0].Value;
          if Copy(K, 1, 1) = '$' then
              Delete(K, 1, 1);
          VarSet(K, V);
        end;
    end
  else if K = 'theme' then
    begin
      FTheme := PosS(A, 0, 'name', 'dark');
    end
  else if K = 'echo' then
    begin
      if not FQuiet then
          WriteLn(PosS(A, 0, 'text', ''));
    end
  else if K = 'include' then
      DoInclude(LSt, Stopped)
  else if K = 'font' then
      DoFont(LSt)
  else if (K = 'rect') or (K = 'box') then
      DoRect(LSt, False)
  else if (K = 'roundrect') or (K = 'rrect') or (K = 'panel') then
      DoRect(LSt, True)
  else if K = 'ellipse' then
      DoEllipse(LSt, False)
  else if K = 'circle' then
      DoEllipse(LSt, True)
  else if K = 'line' then
      DoLine(LSt)
  else if K = 'polyline' then
      DoPoly(LSt, False)
  else if K = 'polygon' then
      DoPoly(LSt, True)
  else if K = 'star' then
      DoStar(LSt)
  else if (K = 'arrow') or (K = 'connector') then
      DoArrow(LSt)
  else if (K = 'callout') or (K = 'bubble') then
      DoCallout(LSt)
  else if (K = 'hud') or (K = 'overlay') then
      DoHud(LSt)
  else if (K = 'image') or (K = 'img') or (K = 'photo') then
      DoImage(LSt)
  else if (K = 'sd_image') or (K = 'ai_image') then
      DoSDImage(LSt)
  else if (K = 'llm') or (K = 'ai_text') then
      DoLLM(LSt)
  else if (K = 'llm_script') or (K = 'ai_script') then
      DoLLMScript(LSt, Stopped)
  else if (K = 'para') or (K = 'paragraph') or (K = 'block') then
      DoPara(LSt)
  else if (K = 'pill') or (K = 'badge') or (K = 'chip') then
      DoPill(LSt)
  else if (K = 'vignette') or (K = 'noise') or (K = 'blur') or (K = 'stripes') or (K = 'grid')
    or (K = 'dots') or (K = 'rings') or (K = 'fade') then
      DoGenerative(LSt)
  else if (K = 'card') or (K = 'poster') then
    begin
      DoCard(LSt, False, OK);
    end
  else if K = 'pack' then
    begin
      FPack := True;
      FPackDir := ImArg(A, 'dir', ImArg(A, 'folder', 'pack'));
      FPackTheme := ImArg(A, 'theme', '');
      FPackAuthor := ImArg(A, 'author', '');
      FPackPrefix := ImArg(A, 'prefix', '');
      FPackTag := ImArg(A, 'tag', '');
      V := ImArg(A, 'font', '');
      if V <> '' then
          PushFont(V, PrevFN, PrevFP);
      TmpPackDims(LSt);
    end
  else if (K = 'item') or (K = 'carditem') then
    begin
      if not FPack then
        begin
          FPackDir := '';
          DoCard(LSt, False, OK);
        end
      else
          DoCard(LSt, True, OK);
    end
  else if K = 'endpack' then
    begin
      FPack := False;
    end
  else if K = 'diagram' then
    begin
      EnsureCanvas(0, 0);
      if FDiagram.Active then
          AddDiag(LSt, 'diagram: a diagram block is already open (missing enddiagram?)', False)
      else
        begin
          if FSurface <> nil then
            begin
              V := '';
              if not ImDiagramBegin(FDiagram, A, FSurface.W, FSurface.H, FTheme, V) then
                  AddDiag(LSt, 'diagram: ' + V, False);
            end
          else
              AddDiag(LSt, 'diagram: no canvas', False);
        end;
    end
  else if (K = 'node') or (K = 'diagram_node') then
    begin
      if FDiagram.Active then ImDiagramAddNode(FDiagram, A)
      else AddDiag(LSt, 'node: must appear inside diagram ... enddiagram', False);
    end
  else if (K = 'edge') or (K = 'diagram_edge') then
    begin
      if FDiagram.Active then ImDiagramAddEdge(FDiagram, A)
      else AddDiag(LSt, 'edge: must appear inside diagram ... enddiagram', False);
    end
  else if (K = 'lane') or (K = 'swimlane') then
    begin
      if FDiagram.Active then ImDiagramAddLane(FDiagram, A)
      else AddDiag(LSt, K + ': must appear inside diagram ... enddiagram', False);
    end
  else if (K = 'enddiagram') or (K = 'endflow') then
    begin
      if FDiagram.Active then RenderOpenBlocks
      else AddDiag(LSt, 'enddiagram: no diagram block is open', False);
    end
  else if (K = 'blueprint') or (K = 'floorplan') then
    begin
      EnsureCanvas(0, 0);
      if FPlan.Active then
          AddDiag(LSt, 'blueprint: a blueprint block is already open (missing endblueprint?)', False)
      else
        begin
          if FSurface <> nil then
            begin
              V := '';
              if not ImPlanBegin(FPlan, A, FSurface.W, FSurface.H, FTheme, V) then
                  AddDiag(LSt, 'blueprint: ' + V, False);
            end
          else
              AddDiag(LSt, 'blueprint: no canvas', False);
        end;
    end
  else if (K = 'wall') or (K = 'room') or (K = 'door') or (K = 'window') or (K = 'dim') or (K = 'dimension') then
    begin
      if FPlan.Active then
        begin
          if K = 'dimension' then ImPlanAddItem(FPlan, 'dim', A)
          else ImPlanAddItem(FPlan, K, A);
        end
      else
          AddDiag(LSt, K + ': must appear inside blueprint ... endblueprint', False);
    end
  else if (K = 'text') and FPlan.Active then
      ImPlanAddItem(FPlan, 'text', A)
  else if (K = 'note') and FPlan.Active then
      ImPlanAddItem(FPlan, 'text', A)
  else if (K = 'endblueprint') or (K = 'endplan') then
    begin
      if FPlan.Active then RenderOpenBlocks
      else AddDiag(LSt, 'endblueprint: no blueprint block is open', False);
    end
  else if K = 'text' then
      DoText(LSt)
  else if K = 'kline' then
      DoKLine(LSt)
  else if (K = 'chart') or (K = 'linechart') or (K = 'barchart') or (K = 'piechart') or (K = 'areachart') or (K = 'radarchart') then
    begin
      if (K = 'chart') and (LowerCase(ImTrim(ImArg(A, 'type', ''))) = 'kline') then
          DoKLine(LSt)
      else
          DoChart(LSt);
    end
  else if (K = 'fuse') or (K = 'collage') or (K = 'combine') then
    begin
      DoFuse(LSt, OK);
    end
  else if (K = 'end') or (K = 'stop') then
      Stopped := True
  else if K = 'style' then
    begin
      StyleS := PosS(A, 0, 'name', '');
      if StyleS <> '' then
        begin
          if ImStyleExists(StyleS) then
              WriteLn('style: ', ImCanonStyle(StyleS))
          else
              AddDiag(LSt, 'unknown style: ' + StyleS, False);
        end;
    end
  else
      AddDiag(LSt, 'unknown command "' + LSt.KwRaw + '"', False);
end;

procedure TInterp.ResolveGraphFonts;
var
  I: Integer;
  N, P: string;
  PrevN, PrevP: string;
begin
  if FSurface = nil then Exit;
  PrevN := FActiveFontName;
  PrevP := FActiveFontPath;
  if FDiagram.Active then
    begin
      if ImTrim(FDiagram.Query) <> '' then
        begin
          if EnsureSurfaceFont(FDiagram.Query, '', N, P) then FDiagram.FontAlias := N
          else ImAddDiag(FDiags, 1, 1, 'diagram font not found: ' + FDiagram.Query, False);
        end;
      for I := 0 to High(FDiagram.Nodes) do
          if ImTrim(FDiagram.Nodes[I].Query) <> '' then
            begin
              if EnsureSurfaceFont(FDiagram.Nodes[I].Query, '', N, P) then
                  FDiagram.Nodes[I].FontAlias := N
              else
                  ImAddDiag(FDiags, 1, 1, 'diagram node font not found: ' + FDiagram.Nodes[I].Query, False);
            end;
      for I := 0 to High(FDiagram.Edges) do
          if ImTrim(FDiagram.Edges[I].Query) <> '' then
            begin
              if EnsureSurfaceFont(FDiagram.Edges[I].Query, '', N, P) then
                  FDiagram.Edges[I].FontAlias := N
              else
                  ImAddDiag(FDiags, 1, 1, 'diagram edge font not found: ' + FDiagram.Edges[I].Query, False);
            end;
    end;
  if FPlan.Active then
      if ImTrim(FPlan.Query) <> '' then
        begin
          if EnsureSurfaceFont(FPlan.Query, '', N, P) then FPlan.FontAlias := N
          else ImAddDiag(FDiags, 1, 1, 'blueprint font not found: ' + FPlan.Query, False);
        end;
  PopFont(PrevN, PrevP);
end;

procedure TInterp.RenderOpenBlocks;
var
  PrevN, PrevP, Err: string;
begin
  EnsureCanvas(0, 0);
  if FSurface = nil then Exit;
  if FDiagram.Active then
    begin
      ResolveGraphFonts;
      PushFont(FDiagram.Query, PrevN, PrevP);
      if not ImDiagramRender(FSurface, FDiagram, Err) then
          ImAddDiag(FDiags, 1, 1, 'diagram: ' + Err, False);
      PopFont(PrevN, PrevP);
    end;
  if FPlan.Active then
    begin
      ResolveGraphFonts;
      PushFont(FPlan.Query, PrevN, PrevP);
      if not ImPlanRender(FSurface, FPlan, Err) then
          ImAddDiag(FDiags, 1, 1, 'blueprint: ' + Err, False);
      PopFont(PrevN, PrevP);
    end;
end;

procedure TInterp.DoKLine(const St: TImStmt);
var
  A: TImArgs;
  X, Y, W, H, Err: string;
  PrevN, PrevP: string;
begin
  A := St.Args;
  EnsureCanvas(0, 0);
  if FSurface = nil then Exit;
  X := ImArg(A, 'x', '0');
  Y := ImArg(A, 'y', '0');
  W := ImArg(A, 'w', '0');
  H := ImArg(A, 'h', '0');
  PrevN := FActiveFontName;
  PrevP := FActiveFontPath;
  PushFont(FontArgOf(A), PrevN, PrevP);
  if not ImRenderKLine(FSurface, A, FTheme, Err) then
      AddDiag(St, 'kline: ' + Err, False);
  PopFont(PrevN, PrevP);
end;

procedure TInterp.DoChart(const St: TImStmt);
var
  A: TImArgs;
  PrevN, PrevP, Err, Ty: string;
begin
  A := St.Args;
  if not ImArgHas(A, 'type') then
    begin
      Ty := LowerCase(St.Kw);
      if Ty = 'linechart' then Ty := 'line'
      else if Ty = 'barchart' then Ty := 'bar'
      else if Ty = 'piechart' then Ty := 'pie'
      else if Ty = 'areachart' then Ty := 'area'
      else if Ty = 'radarchart' then Ty := 'radar';
      ImArgsAdd(A, 'type', Ty);
    end;
  EnsureCanvas(0, 0);
  if FSurface = nil then Exit;
  PrevN := FActiveFontName;
  PrevP := FActiveFontPath;
  PushFont(FontArgOf(A), PrevN, PrevP);
  if not ImRenderChart(FSurface, A, FTheme, Err) then
      AddDiag(St, 'chart: ' + Err, False);
  PopFont(PrevN, PrevP);
end;

procedure TInterp.TmpPackDims(const St: TImStmt);
begin
  FPackW := ImArgInt(St.Args, 'w', 1200);
  FPackH := ImArgInt(St.Args, 'h', 630);
  FPackSeq := 0;
end;

procedure TInterp.ExecScript(const Script: TImScript; var Stopped: Boolean);
var
  I: Integer;
begin
  for I := 0 to Script.Count - 1 do
    begin
      ExecStmt(Script.Stmts[I], Stopped);
      if Stopped then
          Break;
    end;
end;

function TInterp.Run(const Src: string): TImRunResult;
var
  Script: TImScript;
  D: TImDiags;
  I: Integer;
  Stopped: Boolean;
  HasError: Boolean;
begin
  ImParseScript(Src, Script, D);
  for I := 0 to High(D) do
      ImAddDiag(FDiags, D[I].Line, D[I].Col, D[I].Msg, D[I].Fatal);
  Stopped := False;
  ExecScript(Script, Stopped);
  if FDiagram.Active or FPlan.Active then
      RenderOpenBlocks;
  AutoSave;
  HasError := False;
  for I := 0 to High(FDiags) do
      if FDiags[I].Fatal then
          HasError := True;
  if (Length(FOutputs) = 0) and (not HasError) then
      ImAddDiag(FDiags, 1, 1, 'script produced no output (draw on canvas or use card/fuse)', False);
  Result.Ok := (not HasError) and (Length(FOutputs) > 0);
  Result.Outputs := FOutputs;
  Result.Diags := FDiags;
  Result.StmtCount := FStmtCount;
end;

{ --------------------------------------------------------------------------- }
{ public entry points                                                          }
{ --------------------------------------------------------------------------- }

function ImRunScript(const Src: string; const Opt: TImRunOptions): TImRunResult;
var
  T: TInterp;
begin
  T := TInterp.Create(Opt, Opt.BaseDir);
  try
    Result := T.Run(Src);
  finally
    T.Free;
  end;
end;

function ImRunFile(const FileName: string; const Opt: TImRunOptions): TImRunResult;
var
  SL: TStringList;
  Base: string;
  T: TInterp;
begin
  if not FileExists(FileName) then
    begin
      Result.Ok := False;
      SetLength(Result.Outputs, 0);
      SetLength(Result.Diags, 0);
      ImAddDiag(Result.Diags, 0, 0, 'script file not found: ' + FileName, True);
      Result.StmtCount := 0;
      Exit;
    end;
  Base := ExtractFileDir(ExpandFileName(FileName));
  SL := TStringList.Create;
  T := nil;
  try
    {$IFDEF FPC}
    SL.LoadFromFile(FileName);
{$ELSE}
    SL.LoadFromFile(FileName, TEncoding.UTF8);
{$ENDIF}
    T := TInterp.Create(Opt, Base);
    Result := T.Run(SL.Text);
  finally
    T.Free;
    SL.Free;
  end;
end;

function ImRunFileSimple(const FileName: string; out Outputs: TImStringArray): Boolean;
var
  Opt: TImRunOptions;
  R: TImRunResult;
begin
  Opt := ImDefaultOptions;
  R := ImRunFile(FileName, Opt);
  Outputs := R.Outputs;
  Result := R.Ok;
end;

end.
