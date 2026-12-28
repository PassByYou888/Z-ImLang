unit Z.ImLang.AutoMatch;

{ Z.ImLang.AutoMatch - automatic data profile analysis and template matching.
  Given a folder, an image/text file, or inline text, it profiles the content
  (title, body, images, metrics, tables, intent keywords), scores the full 2225-template
  Z.ImLang catalog (v1.13 adds 70 industry verticals x 6 templates), fills the best-matching template slots, writes a
  reproducible .ims script and optionally renders a preview image. }

{$IFDEF FPC}
{$MODE DELPHI}
{$H+}
{$ENDIF}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes,
  Z.ImLang.Types, Z.ImLang.Catalog, Z.ImLang.Engine, Z.ImLang.Industries;

type
  TImAutoProfile = record
    SourceKind: string;     { directory | file | image | text }
    SourcePath: string;
    Summary: string;
    Title, Subtitle, Body, Tag, Author, Date, Footer, Number, Quote: string;
    Images: TImStringArray;
    Items: TImStringArray;      { bullet / step lines }
    MetricsRows: TImStringArray; { label|value|delta }
    TableRows: TImStringArray;   { normalized cells joined by | }
    TextChars, LineCount, BulletCount, MetricCount, TableRowCount, TableCols: Integer;
    HasTable, HasDataFile, HasNumber, HasQuote, HasAvatar: Boolean;
  end;

  TImAutoCandidate = record
    Template, Style, Theme: string;
    W, H, Score: Integer;
    Reason: string;
  end;
  TImAutoCandidates = array of TImAutoCandidate;

  TImAutoResult = record
    Ok: Boolean;
    Profile: TImAutoProfile;
    Candidates: TImAutoCandidates;
    SelectedIndex: Integer;
    Selected: TImAutoCandidate;
    ScriptPath, ImagePath, Script, Error, Intent: string;
    Industries: TImIndustryMatchArray;
    IndustryLine: string;
    RenderOk: Boolean;
    Outputs: TImStringArray;
  end;

{ Analyze the input and rank templates only (no files written). }
function ImAutoAnalyze(const DataSource, InlineText, Intent: string;
  TopN: Integer; out Res: TImAutoResult): Boolean;

{ Full pipeline: analyze, pick the best template, write <OutName>.ims next to
  copied assets, and optionally render <OutName>.png. }
function ImAutoRun(const DataSource, InlineText, Intent, ThemeOverride,
  OutDir, OutName: string; TopN: Integer; Render: Boolean;
  out Res: TImAutoResult): Boolean;

{ Human-readable one-line profile summary. }
function ImAutoProfileLine(const P: TImAutoProfile): string;

implementation

const
  C_AutoMaxDepth = 3;
  C_AutoMaxTextBytes = 260000;
  C_AutoMaxTotalChars = 420000;
  C_AutoMaxScanFiles = 400;
  C_AutoImageExts: array [0 .. 7] of string = (
    '.png', '.jpg', '.jpeg', '.webp', '.bmp', '.gif', '.tga', '.tif');
  C_AutoTextExts: array [0 .. 15] of string = (
    '.txt', '.md', '.markdown', '.csv', '.tsv', '.json', '.log', '.ini',
    '.cfg', '.yaml', '.yml', '.xml', '.html', '.htm', '.rst', '.text');

type
  TAutoAccum = class
  public
    Title, Subtitle, Tag, Author, Date, Footer, Number, Quote: string;
    Items, Paragraphs, Quotes, Metrics, Tables: TStringList;
    TableCols: Integer;
    TextChars, LineCount, BulletCount, NumberedCount: Integer;
    HasTable, HasDataFile, HasQuote: Boolean;
    constructor Create;
    destructor Destroy; override;
  end;

constructor TAutoAccum.Create;
begin
  inherited Create;
  Items := TStringList.Create;
  Paragraphs := TStringList.Create;
  Quotes := TStringList.Create;
  Metrics := TStringList.Create;
  Tables := TStringList.Create;
  TableCols := 0;
end;

destructor TAutoAccum.Destroy;
begin
  Items.Free;
  Paragraphs.Free;
  Quotes.Free;
  Metrics.Free;
  Tables.Free;
  inherited Destroy;
end;

procedure ArrAdd(var A: TImStringArray; const S: string);
var
  N: Integer;
begin
  if S = '' then Exit;
  N := Length(A);
  SetLength(A, N + 1);
  A[N] := S;
end;

function ArrHas(const A: TImStringArray; const S: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(A) do
    if A[I] = S then Exit(True);
  Result := False;
end;

function AutoLower(const S: string): string;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if Result[I] in ['A' .. 'Z'] then
      Result[I] := Chr(Ord(Result[I]) + 32);
end;

function AutoClip(const S: string; MaxChars: Integer): string;
var
  I, N, PosEnd: Integer;
  B: Byte;
begin
  if MaxChars <= 0 then Exit('');
  N := 0;
  PosEnd := Length(S);
  I := 1;
  while I <= Length(S) do
    begin
      B := Ord(S[I]);
      if (B and $C0) <> $80 then
        begin
          Inc(N);
          if N > MaxChars then
            begin
              PosEnd := I - 1;
              Break;
            end;
        end;
      Inc(I);
    end;
  Result := Copy(S, 1, PosEnd);
end;

function AutoNormalizeNL(const S: string): string;
begin
  Result := StringReplace(S, #13#10, #10, [rfReplaceAll]);
  Result := StringReplace(Result, #13, #10, [rfReplaceAll]);
end;

function AutoContainsDigit(const S: string): Boolean;
var
  I: Integer;
begin
  for I := 1 to Length(S) do
    if S[I] in ['0' .. '9'] then Exit(True);
  Result := False;
end;

function AutoStartsWith(const S, Prefix: string): Boolean;
begin
  Result := (Prefix <> '') and (Length(S) >= Length(Prefix)) and
    (Copy(S, 1, Length(Prefix)) = Prefix);
end;

function AutoEndsWith(const S, Suffix: string): Boolean;
begin
  Result := (Suffix <> '') and (Length(S) >= Length(Suffix)) and
    (Copy(S, Length(S) - Length(Suffix) + 1, Length(Suffix)) = Suffix);
end;

function AutoStripQuotes(const S: string): string;
var
  T: string;
begin
  T := ImTrim(S);
  if Length(T) >= 2 then
    begin
      if ((T[1] = '"') and (T[Length(T)] = '"')) or
         ((T[1] = '''') and (T[Length(T)] = '''')) or
         (AutoStartsWith(T, '“') and AutoEndsWith(T, '”')) or
         (AutoStartsWith(T, '「') and AutoEndsWith(T, '」')) then
        T := Copy(T, 2, Length(T) - 2);
    end;
  Result := ImTrim(T);
end;

function AutoPrettyName(const S: string): string;
var
  T: string;
  I: Integer;
begin
  T := ChangeFileExt(ExtractFileName(S), '');
  T := StringReplace(T, '_', ' ', [rfReplaceAll]);
  T := StringReplace(T, '-', ' ', [rfReplaceAll]);
  Result := '';
  for I := 1 to Length(T) do
    if not (T[I] in [#0 .. #31]) then
      Result := Result + T[I];
  Result := ImTrim(Result);
  if Result = '' then Result := '自动匹配生成';
  Result := AutoClip(Result, 60);
end;

function AutoSlugOf(const S: string): string;
begin
  Result := ImSlug(S);
  if Result = '' then Result := 'auto';
  if Length(Result) > 32 then Result := Copy(Result, 1, 32);
end;

function AutoIsImageExt(const Ext: string): Boolean;
var
  I: Integer;
  E: string;
begin
  E := AutoLower(Ext);
  for I := 0 to High(C_AutoImageExts) do
    if E = C_AutoImageExts[I] then Exit(True);
  Result := False;
end;

function AutoIsTextExt(const Ext: string): Boolean;
var
  I: Integer;
  E: string;
begin
  E := AutoLower(Ext);
  for I := 0 to High(C_AutoTextExts) do
    if E = C_AutoTextExts[I] then Exit(True);
  Result := False;
end;

function AutoReadText(const Path: string; MaxBytes: Integer): string;
var
  FS: TFileStream;
  N: Int64;
  Buf: array of Byte;
begin
  Result := '';
  if not FileExists(Path) then Exit;
  FS := nil;
  try
    FS := TFileStream.Create(Path, fmOpenRead or fmShareDenyNone);
    N := FS.Size;
    if N <= 0 then Exit;
    if N > MaxBytes then N := MaxBytes;
    SetLength(Buf, N);
    FS.ReadBuffer(Buf[0], N);
    SetLength(Result, N);
    Move(Buf[0], Result[1], N);
  except
    Result := '';
  end;
  if FS <> nil then FS.Free;
  { strip UTF-8 BOM }
  if (Length(Result) >= 3) and (Ord(Result[1]) = $EF) and
     (Ord(Result[2]) = $BB) and (Ord(Result[3]) = $BF) then
    Delete(Result, 1, 3);
  Result := AutoNormalizeNL(Result);
end;

procedure AutoWriteUtf8(const Path: string; const Content: string);
var
  FS: TFileStream;
  D: string;
begin
  if ExtractFileDir(Path) <> '' then
    ForceDirectories(ExtractFileDir(Path));
  D := ExtractFileDir(Path);
  if D <> '' then ForceDirectories(D);
  FS := TFileStream.Create(Path, fmCreate);
  try
    if Content <> '' then
      FS.WriteBuffer(Content[1], Length(Content));
  finally
    FS.Free;
  end;
end;

function AutoCopyFile(const Src, Dst: string): Boolean;
var
  A, B: TFileStream;
  N: Int64;
  Buf: array [0 .. 65535] of Byte;
  ReadN: Integer;
begin
  Result := False;
  if not FileExists(Src) then Exit;
  ForceDirectories(ExtractFileDir(Dst));
  A := nil;
  B := nil;
  try
    A := TFileStream.Create(Src, fmOpenRead or fmShareDenyNone);
    B := TFileStream.Create(Dst, fmCreate);
    N := A.Size;
    while N > 0 do
      begin
        if N > SizeOf(Buf) then ReadN := SizeOf(Buf) else ReadN := N;
        A.ReadBuffer(Buf[0], ReadN);
        B.WriteBuffer(Buf[0], ReadN);
        Dec(N, ReadN);
      end;
    Result := True;
  except
    Result := False;
  end;
  if B <> nil then B.Free;
  if A <> nil then A.Free;
end;

function ImClipTitle(const S: string; MaxChars: Integer): string;
begin
  Result := AutoClip(ImTrim(S), MaxChars);
end;

function AutoHasAny(const S, Pats: string): Boolean;
var
  List: TImStringArray;
  I: Integer;
  T: string;
begin
  T := AutoLower(S);
  List := ImSplit(Pats, '|');
  for I := 0 to High(List) do
    if (List[I] <> '') and (Pos(AutoLower(List[I]), T) > 0) then Exit(True);
  Result := False;
end;

function AutoListHas(const CSV, Item: string): Boolean;
begin
  Result := Pos(',' + AutoLower(Item) + ',', ',' + AutoLower(CSV) + ',') > 0;
end;

function AutoIsDashes(const S: string): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 1 to Length(S) do
    if not (S[I] in ['-', ':', '=', ' ', '|', '+']) then Exit(False);
end;

procedure AutoAddMetric(Acc: TAutoAccum; const Row: string);
begin
  if (ImTrim(Row) = '') or (Acc = nil) then Exit;
  if Acc.Metrics.IndexOf(Row) >= 0 then Exit;
  if Acc.Metrics.Count >= 24 then Exit;
  Acc.Metrics.Add(Row);
end;

function AutoJoinCells(const Cells: TImStringArray; MaxCols: Integer): string;
var
  I: Integer;
  S: string;
begin
  S := '';
  for I := 0 to High(Cells) do
    begin
      if (MaxCols > 0) and (I >= MaxCols) then Break;
      if I > 0 then S := S + '|';
      S := S + ImTrim(Cells[I]);
    end;
  Result := S;
end;

function AutoSplitTableLine(const Line: string; Sep: Char): TImStringArray;
var
  Cur: string;
  InQ: Boolean;
  I: Integer;
  Ch: Char;
begin
  Result := nil;
  Cur := '';
  InQ := False;
  for I := 1 to Length(Line) do
    begin
      Ch := Line[I];
      if Ch = '"' then
        InQ := not InQ
      else if (Ch = Sep) and (not InQ) then
        begin
          ArrAdd(Result, AutoStripQuotes(Cur));
          Cur := '';
        end
      else
        Cur := Cur + Ch;
    end;
  ArrAdd(Result, AutoStripQuotes(Cur));
end;

procedure AutoApplyKV(Acc: TAutoAccum; const Key0, Val0: string; ForceKV: Boolean);
var
  K, V, KK: string;
  Cells: TImStringArray;
begin
  K := ImTrim(Key0);
  V := ImTrim(Val0);
  if (K = '') or (V = '') then Exit;
  KK := AutoLower(StringReplace(StringReplace(K, ' ', '', [rfReplaceAll]), '_', '', [rfReplaceAll]));
  if (KK = 'title') or (KK = '标题') or (KK = 'name') or (KK = '名称') or
     (KK = '主题') or (KK = 'headline') then
    begin
      if Acc.Title = '' then Acc.Title := AutoClip(AutoStripQuotes(V), 90);
      Exit;
    end;
  if (KK = 'subtitle') or (KK = '副标题') or (KK = 'sub') or (KK = 'tagline') or
     (KK = 'description') or (KK = 'desc') or (KK = '描述') or (KK = '简介') or
     (KK = 'summary') then
    begin
      if Acc.Subtitle = '' then Acc.Subtitle := AutoClip(AutoStripQuotes(V), 120);
      Exit;
    end;
  if (KK = 'tag') or (KK = '标签') or (KK = 'category') or (KK = '分类') or
     (KK = 'type') or (KK = '类型') then
    begin
      if Acc.Tag = '' then Acc.Tag := AutoClip(AutoStripQuotes(V), 32);
      Exit;
    end;
  if (KK = 'author') or (KK = '作者') or (KK = 'team') or (KK = '团队') or
     (KK = 'by') or (KK = 'owner') then
    begin
      if Acc.Author = '' then Acc.Author := AutoClip(AutoStripQuotes(V), 48);
      Exit;
    end;
  if (KK = 'date') or (KK = '日期') or (KK = 'time') or (KK = '时间') or
     (KK = 'published') or (KK = '发布时间') then
    begin
      if Acc.Date = '' then Acc.Date := AutoClip(AutoStripQuotes(V), 40);
      Exit;
    end;
  if (KK = 'footer') or (KK = '页脚') or (KK = 'url') or (KK = '网址') or
     (KK = 'link') or (KK = '链接') then
    begin
      if Acc.Footer = '' then Acc.Footer := AutoClip(AutoStripQuotes(V), 90);
      Exit;
    end;
  if (KK = 'number') or (KK = '数值') or (KK = '数字') or (KK = 'kpi') or (KK = '指标') then
    begin
      if Acc.Number = '' then Acc.Number := AutoClip(AutoStripQuotes(V), 24);
      if AutoContainsDigit(V) then
        AutoAddMetric(Acc, AutoClip(K, 20) + '|' + AutoClip(AutoStripQuotes(V), 24) + '|—');
      Exit;
    end;
  if (KK = 'quote') or (KK = '引言') or (KK = '金句') or (KK = '引用') then
    begin
      if Acc.Quote = '' then
        begin
          Acc.Quote := AutoClip(AutoStripQuotes(V), 180);
          Acc.HasQuote := True;
        end;
      Exit;
    end;

  { unknown key/value: keep short structured values, metrics when numeric }
  if (not ForceKV) and (Pos(' ', K) > 0) and (Length(K) > 14) then
    begin
      Acc.Paragraphs.Add(AutoClip(K + '：' + V, 260));
      Exit;
    end;
  if AutoContainsDigit(V) and (Length(V) <= 28) then
    begin
      Cells := ImSplit(V, '|');
      AutoAddMetric(Acc, AutoClip(K, 20) + '|' + AutoClip(ImTrim(Cells[0]), 24) + '|—');
      Exit;
    end;
  if Length(V) <= 120 then
    Acc.Items.Add(AutoClip(K + '：' + V, 160))
  else
    Acc.Paragraphs.Add(AutoClip(V, 300));
end;

procedure AutoScanMetric(Acc: TAutoAccum; const Line: string);
var
  I, J, N, NumStart: Integer;
  S, Num, Lbl, Val: string;
  HasDot, HasPct: Boolean;
  Before, After: Char;
begin
  if Acc = nil then Exit;
  S := ImTrim(Line);
  if (S = '') or (Length(S) > 72) or (not AutoContainsDigit(S)) then Exit;
  { skip date-like 2026-12-28 / time 12:30 }
  for I := 1 to Length(S) - 3 do
    if (S[I] in ['0' .. '9']) and (S[I + 1] in ['0' .. '9']) and
       (S[I + 2] in ['0' .. '9']) and (S[I + 3] in ['0' .. '9']) and
       (I + 4 <= Length(S)) and
       ((S[I + 4] in ['-', '/']) or AutoStartsWith(Copy(S, I + 4, 3), '年')) then Exit;
  I := 1;
  while I <= Length(S) do
    begin
      if S[I] in ['0' .. '9'] then
        begin
          NumStart := I;
          Num := '';
          HasDot := False;
          while (I <= Length(S)) and (S[I] in ['0' .. '9', '.', ',']) do
            begin
              if S[I] = '.' then
                begin
                  if HasDot then Break;
                  HasDot := True;
                end;
              if S[I] <> ',' then Num := Num + S[I];
              Inc(I);
            end;
          HasPct := False;
          Val := Num;
          if I <= Length(S) then
            begin
              if S[I] = '%' then
                begin
                  Val := Val + '%';
                  HasPct := True;
                  Inc(I);
                end
              else if (S[I] in ['K', 'M', 'G', 'x', 'X']) or
                      AutoStartsWith(Copy(S, I, 3), '万') or
                      AutoStartsWith(Copy(S, I, 3), '亿') or
                      AutoStartsWith(Copy(S, I, 3), '倍') then
                begin
                  if S[I] in ['K', 'M', 'G', 'x', 'X'] then
                    begin
                      Val := Val + S[I];
                      Inc(I);
                    end
                  else
                    begin
                      Val := Val + Copy(S, I, 3);
                      Inc(I, 3);
                    end;
                end;
            end;
          Before := ' ';
          if I - Length(Val) - 1 >= 1 then
            Before := S[I - Length(Val) - 1];
          if Pos('¥', S) > 0 then Val := '¥' + Val
          else if Pos('$', S) > 0 then Val := '$' + Val;
          After := ' ';
          if I <= Length(S) then After := S[I];
          { reject version-like 1.2.3 and tiny index-like numbers unless percent }
          if (not HasPct) and (Length(Num) <= 1) and (After = '.') then
            Continue;
          if (not HasPct) and (Before = 'v') then Continue;
          Lbl := ImTrim(Copy(S, 1, NumStart - 1));
          if Lbl = '' then
            Lbl := ImTrim(Copy(S, I, 99));
          while (Length(Lbl) > 0) and
            ((Lbl[Length(Lbl)] in [':', '=', '-', '+', ' ', '|', ',']) or
             AutoEndsWith(Lbl, '：') or AutoEndsWith(Lbl, '—')) do
          begin
            if AutoEndsWith(Lbl, '：') then Delete(Lbl, Length(Lbl) - Length('：') + 1, Length('：'))
            else if AutoEndsWith(Lbl, '—') then Delete(Lbl, Length(Lbl) - Length('—') + 1, Length('—'))
            else Delete(Lbl, Length(Lbl), 1);
          end;
          if Lbl = '' then Lbl := '指标';
          Lbl := AutoClip(Lbl, 20);
          AutoAddMetric(Acc, Lbl + '|' + AutoClip(Val, 24) + '|—');
          Exit;
        end;
      Inc(I);
    end;
  { no single numeric token; ignore }
  N := 0;
  J := 0;
  if (N = 0) and (J = 0) then Exit;
end;

procedure AutoParseLine(Acc: TAutoAccum; const RawLine: string);
var
  Line, T, Key, Val: string;
  I, HashN, P, P1, P2, P3: Integer;
  IsBullet, IsNumbered: Boolean;
  Cells: TImStringArray;
begin
  Line := ImTrim(RawLine);
  if Line = '' then Exit;
  if AutoIsDashes(Line) and (Pos('|', Line) > 0) then Exit;
  Inc(Acc.LineCount);
  Inc(Acc.TextChars, Length(Line));

  { URL-only line becomes footer }
  if (Pos('http://', AutoLower(Line)) = 1) or (Pos('https://', AutoLower(Line)) = 1) then
    begin
      if Acc.Footer = '' then Acc.Footer := AutoClip(Line, 90);
      Exit;
    end;

  { markdown heading }
  HashN := 0;
  while (HashN < Length(Line)) and (Line[HashN + 1] = '#') do Inc(HashN);
  if (HashN >= 1) and (HashN <= 6) and (HashN < Length(Line)) and (Line[HashN + 1] = ' ') then
    begin
      T := ImTrim(Copy(Line, HashN + 1, Length(Line)));
      if HashN = 1 then
        begin
          if Acc.Title = '' then Acc.Title := AutoClip(T, 90)
          else Acc.Items.Add(AutoClip(T, 140));
        end
      else if (HashN = 2) and (Acc.Subtitle = '') and (Length(T) <= 64) then
        Acc.Subtitle := AutoClip(T, 120)
      else
        Acc.Items.Add(AutoClip(T, 140));
      Exit;
    end;

  { blockquote }
  if (Length(Line) >= 1) and (Line[1] = '>') then
    begin
      T := AutoStripQuotes(ImTrim(Copy(Line, 2, Length(Line))));
      if T <> '' then
        begin
          Acc.Quotes.Add(AutoClip(T, 180));
          if Acc.Quote = '' then Acc.Quote := AutoClip(T, 180);
          Acc.HasQuote := True;
        end;
      Exit;
    end;

  { pipe table row }
  if Pos('|', Line) > 0 then
    begin
      Cells := ImSplit(Line, '|');
      if Length(Cells) >= 2 then
        begin
          T := AutoJoinCells(Cells, 6);
          if T <> '' then
            begin
              Acc.Tables.Add(T);
              Acc.HasTable := True;
              if Length(Cells) > Acc.TableCols then Acc.TableCols := Length(Cells);
              Exit;
            end;
        end;
    end;

  { bullet / numbered list }
  IsBullet := False;
  IsNumbered := False;
  T := Line;
  if ((Length(T) >= 3) and (T[1] = '-') and (T[2] = ' ')) or
     ((Length(T) >= 3) and (T[1] = '*') and (T[2] = ' ')) or
     ((Length(T) >= 3) and (T[1] = '+') and (T[2] = ' ')) or
     ((Length(T) >= 2) and AutoStartsWith(T, '•')) or
     ((Length(T) >= 2) and AutoStartsWith(T, '·')) then
    begin
      IsBullet := True;
      if AutoStartsWith(T, '•') then Delete(T, 1, Length('•'))
      else Delete(T, 1, Length('·'));
      T := ImTrim(T);
    end
  else if (Length(T) >= 3) and (T[1] in ['0' .. '9']) then
    begin
      I := 1;
      while (I <= Length(T)) and (T[I] in ['0' .. '9']) do Inc(I);
      if (I <= Length(T)) and ((T[I] in ['.', ')']) or AutoStartsWith(Copy(T, I, 3), '、')) then
        begin
          IsNumbered := True;
          IsBullet := True;
          T := ImTrim(Copy(T, I + 1, Length(T)));
        end;
    end;
  if IsBullet and (T <> '') then
    begin
      Inc(Acc.BulletCount);
      if IsNumbered then Inc(Acc.NumberedCount);
      Acc.Items.Add(AutoClip(T, 180));
      AutoScanMetric(Acc, T);
      Exit;
    end;

  { quoted single line }
  if (Length(Line) >= 2) and (((AutoStartsWith(Line, '“') and AutoEndsWith(Line, '”')) or
     ((Line[1] = '"') and (Line[Length(Line)] = '"')))) then
    begin
      T := AutoStripQuotes(Line);
      Acc.Quotes.Add(AutoClip(T, 180));
      if Acc.Quote = '' then Acc.Quote := AutoClip(T, 180);
      Acc.HasQuote := True;
      Exit;
    end;

  { key : value / key = value }
  P1 := Pos('：', Line);
  P2 := Pos(':', Line);
  P3 := Pos(' = ', Line);
  P := 0;
  if (P1 > 0) and ((P = 0) or (P1 < P)) then P := P1;
  if (P2 > 0) and (P2 > 0) and ((P = 0) or (P2 < P)) then P := P2;
  if (P3 > 0) and ((P = 0) or (P3 < P)) then P := P3;
  if (P > 1) and (P < Length(Line)) then
    begin
      Key := ImTrim(Copy(Line, 1, P - 1));
      if P3 = P then Val := ImTrim(Copy(Line, P + 3, Length(Line)))
      else Val := ImTrim(Copy(Line, P + 1, Length(Line)));
      if (Key <> '') and (Val <> '') and (Length(Key) <= 24) then
        begin
          AutoApplyKV(Acc, Key, Val, False);
          Exit;
        end;
    end;

  { plain text line }
  if (Acc.Title = '') and (Length(Line) <= 90) then
    begin
      Acc.Title := AutoClip(Line, 90);
      Exit;
    end;
  if (Acc.Subtitle = '') and (Acc.Items.Count = 0) and (Acc.Paragraphs.Count = 0) and
     (Length(Line) <= 64) and (not AutoContainsDigit(Line)) then
    begin
      Acc.Subtitle := AutoClip(Line, 120);
      Exit;
    end;
  if Length(Line) <= 28 then
    Acc.Items.Add(AutoClip(Line, 140))
  else
    Acc.Paragraphs.Add(AutoClip(Line, 300));
  AutoScanMetric(Acc, Line);
end;

procedure AutoParseJsonText(Acc: TAutoAccum; const Text: string);
var
  I, N, J, K: Integer;
  S, Key, Val: string;
  Ch: Char;

  function ReadJsonString(StartPos: Integer; out EndPos: Integer): string;
  var
    Q: Integer;
    Esc: Boolean;
    C: Char;
  begin
    Result := '';
    Q := StartPos;
    if (Q > N) or (S[Q] <> '"') then
      begin
        EndPos := StartPos;
        Exit;
      end;
    Inc(Q);
    Esc := False;
    while Q <= N do
      begin
        C := S[Q];
        if Esc then
          begin
            if C = 'n' then Result := Result + #10
            else if C = 't' then Result := Result + ' '
            else Result := Result + C;
            Esc := False;
          end
        else if C = '\' then Esc := True
        else if C = '"' then
          begin
            EndPos := Q + 1;
            Exit;
          end
        else
          Result := Result + C;
        Inc(Q);
      end;
    EndPos := Q;
  end;

begin
  S := Text;
  N := Length(S);
  I := 1;
  while I <= N do
    begin
      if S[I] = '"' then
        begin
          Key := ReadJsonString(I, J);
          if Key <> '' then
            begin
              K := J;
              while (K <= N) and (S[K] in [' ', #9, #10, #13]) do Inc(K);
              if (K <= N) and (S[K] = ':') then
                begin
                  Inc(K);
                  while (K <= N) and (S[K] in [' ', #9, #10, #13]) do Inc(K);
                  if (K <= N) and (S[K] = '"') then
                    begin
                      Val := ReadJsonString(K, J);
                      AutoApplyKV(Acc, Key, Val, True);
                    end
                  else
                    begin
                      Val := '';
                      while (K <= N) and not (S[K] in [',', '}', ']', #10, #13]) do
                        begin
                          Val := Val + S[K];
                          Inc(K);
                        end;
                      Val := AutoStripQuotes(ImTrim(Val));
                      if Val <> '' then
                        AutoApplyKV(Acc, Key, Val, True);
                    end;
                  I := K;
                  Continue;
                end;
            end;
          I := J;
          Continue;
        end;
      Inc(I);
    end;
end;

procedure AutoParseCsvText(Acc: TAutoAccum; const Text: string; Sep: Char);
var
  Lines: TImStringArray;
  I, J: Integer;
  Cells: TImStringArray;
  Row: string;
begin
  Lines := ImSplit(Text, #10);
  for I := 0 to High(Lines) do
    begin
      if ImTrim(Lines[I]) = '' then Continue;
      Cells := AutoSplitTableLine(Lines[I], Sep);
      if Length(Cells) < 2 then
        begin
          AutoParseLine(Acc, Lines[I]);
          Continue;
        end;
      Row := AutoJoinCells(Cells, 6);
      if (Row <> '') and (Acc.Tables.IndexOf(Row) < 0) then
        begin
          Acc.Tables.Add(Row);
          Acc.HasTable := True;
          if Length(Cells) > Acc.TableCols then Acc.TableCols := Length(Cells);
        end;
      Inc(Acc.LineCount);
      Inc(Acc.TextChars, Length(Row));
      { header row: title/subtitle hints when first row has no digits }
      if (Acc.Title = '') and (Length(Cells) >= 2) and (not AutoContainsDigit(Row)) then
        Acc.Title := AutoClip(ImTrim(Cells[0]) + ' · ' + ImTrim(Cells[1]), 60);
      J := 0;
      if J = 0 then ;
    end;
end;

procedure AutoParseInlineText(Acc: TAutoAccum; const Text: string);
var
  Lines: TImStringArray;
  I: Integer;
begin
  Lines := ImSplit(AutoNormalizeNL(Text), #10);
  for I := 0 to High(Lines) do
    begin
      if Acc.TextChars > C_AutoMaxTotalChars then Break;
      AutoParseLine(Acc, Lines[I]);
    end;
end;

procedure AutoParseTextFile(Acc: TAutoAccum; const Path: string);
var
  Text, Ext: string;
  Lines: TImStringArray;
  I: Integer;
begin
  Ext := AutoLower(ExtractFileExt(Path));
  Text := AutoReadText(Path, C_AutoMaxTextBytes);
  if Text = '' then Exit;
  if Ext = '.csv' then
    begin
      Acc.HasDataFile := True;
      AutoParseCsvText(Acc, Text, ',');
      Exit;
    end;
  if Ext = '.tsv' then
    begin
      Acc.HasDataFile := True;
      AutoParseCsvText(Acc, Text, #9);
      Exit;
    end;
  if Ext = '.json' then
    begin
      Acc.HasDataFile := True;
      AutoParseJsonText(Acc, Text);
      Exit;
    end;
  if (Ext = '.yaml') or (Ext = '.yml') or (Ext = '.ini') or (Ext = '.cfg') or
     (Ext = '.xml') or (Ext = '.log') then
    Acc.HasDataFile := True;
  Lines := ImSplit(Text, #10);
  for I := 0 to High(Lines) do
    begin
      if Acc.TextChars > C_AutoMaxTotalChars then Break;
      AutoParseLine(Acc, Lines[I]);
    end;
end;

procedure AutoScanDir(const Dir: string; Depth: Integer; Imgs, Texts: TStringList;
  var Scanned: Integer);
var
  SR: TSearchRec;
  Full, Name, Ext: string;
begin
  if (Depth > C_AutoMaxDepth) or (Scanned >= C_AutoMaxScanFiles) then Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile, SR) <> 0 then Exit;
  try
    repeat
      if (SR.Name = '.') or (SR.Name = '..') then Continue;
      if (SR.Name <> '') and (SR.Name[1] = '.') then Continue;
      Full := IncludeTrailingPathDelimiter(Dir) + SR.Name;
      if (SR.Attr and faDirectory) <> 0 then
        begin
          Name := AutoLower(SR.Name);
          if (Name = '.git') or (Name = 'node_modules') or (Name = '__pycache__') or
             (Name = 'release') or (Name = 'demos') or (Name = 'assets') then Continue;
          AutoScanDir(Full, Depth + 1, Imgs, Texts, Scanned);
          Continue;
        end;
      Inc(Scanned);
      Ext := AutoLower(ExtractFileExt(SR.Name));
      if AutoIsImageExt(Ext) then
        Imgs.Add(Full)
      else if AutoIsTextExt(Ext) then
        Texts.Add(Full);
      if Scanned >= C_AutoMaxScanFiles then Break;
    until FindNext(SR) <> 0;
  finally
    FindClose(SR);
  end;
end;

function AutoImagePriority(const Path: string): Integer;
var
  N: string;
begin
  N := AutoLower(ExtractFileName(Path));
  Result := 0;
  if AutoHasAny(N, 'cover|hero|banner|main|封面|主图|首图|poster|key') then Inc(Result, 5);
  if AutoHasAny(N, 'product|产品|商品|shot|场景') then Inc(Result, 4);
  if AutoHasAny(N, 'gallery|photo|view|screenshot|截图|图') then Inc(Result, 2);
  if AutoHasAny(N, 'avatar|portrait|face|headshot|头像|人像|个人') then Dec(Result, 4);
  if AutoHasAny(N, 'logo|icon|标志|图标') then Dec(Result, 5);
  if AutoHasAny(N, 'thumb|thumbnail|缩略') then Dec(Result, 2);
end;

function AutoIsAvatarName(const Path: string): Boolean;
begin
  Result := AutoHasAny(AutoLower(ExtractFileName(Path)),
    'avatar|portrait|face|headshot|头像|人像|个人|teammate|member');
end;

function AutoOrderImages(const Src: TImStringArray): TImStringArray;
var
  A: TImStringArray;
  I, J: Integer;
  PR: array of Integer;
  TmpS: string;
  TmpP: Integer;
begin
  A := Copy(Src, 0, Length(Src));
  SetLength(PR, Length(A));
  for I := 0 to High(A) do PR[I] := AutoImagePriority(A[I]);
  for I := 0 to High(A) - 1 do
    for J := 0 to High(A) - 1 - I do
      if (PR[J] < PR[J + 1]) or ((PR[J] = PR[J + 1]) and (A[J] > A[J + 1])) then
        begin
          TmpS := A[J]; A[J] := A[J + 1]; A[J + 1] := TmpS;
          TmpP := PR[J]; PR[J] := PR[J + 1]; PR[J + 1] := TmpP;
        end;
  Result := A;
end;

procedure AutoFinalize(Acc: TAutoAccum; const DefaultTitle: string; var P: TImAutoProfile);
var
  I, J: Integer;
  Cells: TImStringArray;
  Row, Lbl, Val: string;
  HasDigit: Boolean;
  MetricsFromTables: TStringList;
begin
  if Acc.Title <> '' then P.Title := AutoClip(Acc.Title, 90)
  else P.Title := AutoClip(DefaultTitle, 90);
  P.Subtitle := AutoClip(Acc.Subtitle, 120);
  P.Tag := AutoClip(Acc.Tag, 32);
  P.Author := AutoClip(Acc.Author, 48);
  P.Date := AutoClip(Acc.Date, 40);
  P.Footer := AutoClip(Acc.Footer, 90);
  P.Number := AutoClip(Acc.Number, 24);
  P.Quote := AutoClip(Acc.Quote, 180);
  P.HasQuote := Acc.HasQuote or (P.Quote <> '');
  P.HasTable := Acc.HasTable;
  P.HasDataFile := Acc.HasDataFile;
  P.TextChars := Acc.TextChars;
  P.LineCount := Acc.LineCount;
  P.BulletCount := Acc.BulletCount;
  P.TableCols := Acc.TableCols;
  P.TableRowCount := Acc.Tables.Count;

  { items }
  for I := 0 to Acc.Items.Count - 1 do
    begin
      if Length(P.Items) >= 12 then Break;
      Row := ImTrim(Acc.Items[I]);
      if Row <> '' then ArrAdd(P.Items, AutoClip(Row, 160));
    end;

  { table rows }
  for I := 0 to Acc.Tables.Count - 1 do
    begin
      if Length(P.TableRows) >= 12 then Break;
      Row := ImTrim(Acc.Tables[I]);
      if Row <> '' then ArrAdd(P.TableRows, AutoClip(Row, 240));
    end;

  { metrics from explicit key:value / scan }
  for I := 0 to Acc.Metrics.Count - 1 do
    begin
      if Length(P.MetricsRows) >= 16 then Break;
      ArrAdd(P.MetricsRows, Acc.Metrics[I]);
    end;

  { metrics from table rows (skip header row without digits) }
  MetricsFromTables := TStringList.Create;
  try
    for I := 0 to High(P.TableRows) do
      begin
        Cells := ImSplit(P.TableRows[I], '|');
        if Length(Cells) < 2 then Continue;
        HasDigit := False;
        for J := 0 to High(Cells) do
          if AutoContainsDigit(Cells[J]) then HasDigit := True;
        if not HasDigit then Continue;
        Lbl := ImTrim(Cells[0]);
        Val := ImTrim(Cells[1]);
        Row := AutoClip(Lbl, 20) + '|' + AutoClip(Val, 24) + '|';
        if Length(Cells) >= 3 then
          Row := Row + AutoClip(ImTrim(Cells[2]), 20)
        else
          Row := Row + '—';
        if (Acc.Metrics.IndexOf(Row) < 0) and (MetricsFromTables.IndexOf(Row) < 0) then
          begin
            MetricsFromTables.Add(Row);
            if Length(P.MetricsRows) < 16 then ArrAdd(P.MetricsRows, Row);
          end;
      end;
  finally
    MetricsFromTables.Free;
  end;

  P.MetricCount := Length(P.MetricsRows);
  if (P.Number = '') and (P.MetricCount > 0) then
    begin
      Cells := ImSplit(P.MetricsRows[0], '|');
      if Length(Cells) >= 2 then P.Number := AutoClip(ImTrim(Cells[1]), 24);
    end;
  P.HasNumber := P.Number <> '';

  { normal body }
  Row := '';
  for I := 0 to High(P.Items) do
    begin
      if Row <> '' then Row := Row + #10;
      Row := Row + P.Items[I];
    end;
  if Row = '' then
    begin
      for I := 0 to Acc.Paragraphs.Count - 1 do
        begin
          if (Row <> '') then Row := Row + #10;
          Row := Row + AutoClip(Acc.Paragraphs[I], 200);
          if Length(Row) > 420 then Break;
        end;
    end;
  P.Body := AutoClip(Row, 520);

  { avatar flag }
  P.HasAvatar := False;
  for I := 0 to High(P.Images) do
    if AutoIsAvatarName(P.Images[I]) then
      begin
        P.HasAvatar := True;
        Break;
      end;

  if P.Title = '' then P.Title := '自动匹配生成';
  P.Summary := ImAutoProfileLine(P);
end;

function AutoPadRow(const Row: string; Cols: Integer): string;
var
  Cells: TImStringArray;
  I: Integer;
begin
  Cells := ImSplit(Row, '|');
  Result := '';
  for I := 0 to Cols - 1 do
    begin
      if I > 0 then Result := Result + '|';
      if I <= High(Cells) then Result := Result + ImTrim(Cells[I])
      else if I = Cols - 1 then Result := Result + '—';
    end;
end;

function AutoBodyForStyle(const Style: string; const P: TImAutoProfile): string;
var
  Rows: TImStringArray;
  I, K, Cols: Integer;
  Row, A, B, C, V: string;
  Cells: TImStringArray;
  Lines: TStringList;
  S: string;

  procedure AddRow(const R: string);
  begin
    if (ImTrim(R) <> '') and (Length(Rows) < 10) then ArrAdd(Rows, R);
  end;

  function SourceRows(MinCols: Integer): Boolean;
  var
    R: Integer;
    C: TImStringArray;
  begin
    Result := False;
    for R := 0 to High(P.TableRows) do
      begin
        C := ImSplit(P.TableRows[R], '|');
        if Length(C) >= MinCols then
          begin
            AddRow(AutoPadRow(P.TableRows[R], MinCols));
            Result := True;
          end;
        if Length(Rows) >= 8 then Break;
      end;
  end;

begin
  Result := '';
  Rows := nil;
  Lines := TStringList.Create;
  try
    if (Style = 'data-dashboard') or (Style = 'data-metrics') then
      begin
        if not SourceRows(2) then ;
        if Length(Rows) < 3 then
          for I := 0 to High(P.MetricsRows) do
            begin
              AddRow(AutoPadRow(P.MetricsRows[I], 3));
              if Length(Rows) >= 4 then Break;
            end;
        for I := 0 to High(Rows) do
          Rows[I] := AutoPadRow(Rows[I], 3);
      end
    else if Style = 'data-ranking' then
      begin
        if not SourceRows(2) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.MetricsRows) do
            AddRow(AutoPadRow(P.MetricsRows[I], 2));
        for I := 0 to High(Rows) do
          Rows[I] := AutoPadRow(Rows[I], 2);
      end
    else if Style = 'data-compare' then
      begin
        if not SourceRows(3) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.TableRows) do
            begin
              Cells := ImSplit(P.TableRows[I], '|');
              if Length(Cells) >= 2 then
                AddRow(AutoPadRow(P.TableRows[I], 3));
              if Length(Rows) >= 4 then Break;
            end;
      end
    else if Style = 'data-matrix' then
      begin
        if not SourceRows(3) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.TableRows) do
            begin
              AddRow(AutoPadRow(P.TableRows[I], 4));
              if Length(Rows) >= 6 then Break;
            end;
      end
    else if Style = 'data-progress' then
      begin
        if not SourceRows(2) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.MetricsRows) do
            begin
              AddRow(AutoPadRow(P.MetricsRows[I], 2));
              if Length(Rows) >= 4 then Break;
            end;
        for I := 0 to High(Rows) do
          begin
            Cells := ImSplit(AutoPadRow(Rows[I], 2), '|');
            V := ImTrim(Cells[1]);
            if (AutoContainsDigit(V) and (Pos('%', V) = 0) and
                (Length(V) <= 3) and
                (StrToFloatDef(StringReplace(V, ',', '', [rfReplaceAll]), -1) >= 0)) then
              V := V + '%';
            Rows[I] := ImTrim(Cells[0]) + '|' + V;
          end;
      end
    else if Style = 'data-timeline' then
      begin
        if not SourceRows(3) then ;
        if Length(Rows) < 2 then
          begin
            K := 0;
            for I := 0 to High(P.Items) do
              begin
                Inc(K);
                S := P.Items[I];
                if Pos('：', S) > 0 then
                  begin
                    A := ImTrim(Copy(S, 1, Pos('：', S) - 1));
                    B := ImTrim(Copy(S, Pos('：', S) + 1, Length(S)));
                  end
                else if Pos(':', S) > 0 then
                  begin
                    A := ImTrim(Copy(S, 1, Pos(':', S) - 1));
                    B := ImTrim(Copy(S, Pos(':', S) + 1, Length(S)));
                  end
                else
                  begin
                    A := ImClipTitle(S, 18);
                    B := S;
                  end;
                AddRow('0' + IntToStr(K) + '|' + A + '|' + B);
                if Length(Rows) >= 5 then Break;
              end;
          end;
      end
    else if Style = 'data-report' then
      begin
        for I := 0 to High(P.Items) do
          begin
            S := P.Items[I];
            A := S; B := '';
            if Pos('：', S) > 0 then
              begin
                A := ImTrim(Copy(S, 1, Pos('：', S) - 1));
                B := ImTrim(Copy(S, Pos('：', S) + 1, Length(S)));
              end
            else if Pos(':', S) > 0 then
              begin
                A := ImTrim(Copy(S, 1, Pos(':', S) - 1));
                B := ImTrim(Copy(S, Pos(':', S) + 1, Length(S)));
              end;
            if B <> '' then
              AddRow(ImTrim(A) + '|' + ImTrim(B));
            if Length(Rows) >= 6 then Break;
          end;
        if Length(Rows) = 0 then
          for I := 0 to High(P.MetricsRows) do
            begin
              Cells := ImSplit(P.MetricsRows[I], '|');
              if Length(Cells) >= 2 then
                AddRow(ImTrim(Cells[0]) + '|' + ImTrim(Cells[1]));
              if Length(Rows) >= 6 then Break;
            end;
      end
    else if Style = 'data-scoreboard' then
      begin
        if not SourceRows(2) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.MetricsRows) do
            begin
              AddRow(AutoPadRow(P.MetricsRows[I], 2));
              if Length(Rows) >= 4 then Break;
            end;
      end
    else if Style = 'data-pricing' then
      begin
        if not SourceRows(2) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.MetricsRows) do
            begin
              AddRow(AutoPadRow(P.MetricsRows[I], 3));
              if Length(Rows) >= 3 then Break;
            end;
      end
    else if (Style = 'story-steps') or (Style = 'steps') then
      begin
        if not SourceRows(3) then ;
        if Length(Rows) < 2 then
          begin
            K := 0;
            for I := 0 to High(P.Items) do
              begin
                Inc(K);
                S := P.Items[I];
                A := ''; B := '';
                if Pos('：', S) > 0 then
                  begin
                    A := ImTrim(Copy(S, 1, Pos('：', S) - 1));
                    B := ImTrim(Copy(S, Pos('：', S) + 1, Length(S)));
                  end
                else if Pos(':', S) > 0 then
                  begin
                    A := ImTrim(Copy(S, 1, Pos(':', S) - 1));
                    B := ImTrim(Copy(S, Pos(':', S) + 1, Length(S)));
                  end
                else if Pos(' - ', S) > 0 then
                  begin
                    A := ImTrim(Copy(S, 1, Pos(' - ', S) - 1));
                    B := ImTrim(Copy(S, Pos(' - ', S) + 3, Length(S)));
                  end
                else
                  begin
                    A := ImClipTitle(S, 20);
                    B := S;
                  end;
                if A = '' then A := ImClipTitle(S, 20);
                if B = '' then B := S;
                if K < 10 then Row := '0' + IntToStr(K) + '|' + A + '|' + B
                else Row := IntToStr(K) + '|' + A + '|' + B;
                AddRow(Row);
                if Length(Rows) >= 5 then Break;
              end;
            if Length(Rows) < 2 then
              for I := 0 to High(P.MetricsRows) do
                begin
                  Inc(K);
                  Cells := ImSplit(P.MetricsRows[I], '|');
                  if Length(Cells) >= 2 then
                    begin
                      if K < 10 then Row := '0' + IntToStr(K) + '|' + ImTrim(Cells[0]) + '|' + ImTrim(Cells[1])
                      else Row := IntToStr(K) + '|' + ImTrim(Cells[0]) + '|' + ImTrim(Cells[1]);
                      AddRow(Row);
                    end;
                  if Length(Rows) >= 5 then Break;
                end;
          end;
      end
    else if Style = 'hd-feature' then
      begin
        K := 0;
        for I := 0 to High(P.Items) do
          begin
            S := P.Items[I];
            A := S; B := '';
            if Pos('：', S) > 0 then
              begin
                A := ImTrim(Copy(S, 1, Pos('：', S) - 1));
                B := ImTrim(Copy(S, Pos('：', S) + 1, Length(S)));
              end
            else if Pos(':', S) > 0 then
              begin
                A := ImTrim(Copy(S, 1, Pos(':', S) - 1));
                B := ImTrim(Copy(S, Pos(':', S) + 1, Length(S)));
              end
            else if Pos('，', S) > 0 then
              begin
                A := ImTrim(Copy(S, 1, Pos('，', S) - 1));
                B := ImTrim(Copy(S, Pos('，', S) + 1, Length(S)));
              end;
            if A = '' then A := ImClipTitle(S, 14);
            if B = '' then B := S;
            Inc(K);
            AddRow(Format('%.2d|%s|%s', [K, AutoClip(A, 18), AutoClip(B, 48)]));
            if Length(Rows) >= 3 then Break;
          end;
        if Length(Rows) = 0 then
          for I := 0 to High(P.MetricsRows) do
            begin
              Cells := ImSplit(P.MetricsRows[I], '|');
              if Length(Cells) >= 2 then
                begin
                  Inc(K);
                  AddRow(Format('%.2d|%s|%s', [K, AutoClip(ImTrim(Cells[0]), 18), AutoClip(ImTrim(Cells[1]), 48)]));
                end;
              if Length(Rows) >= 3 then Break;
            end;
      end
    else if (Style = 'wide-stats') or (Style = 'story-stats') or (Style = 'stats') then
      begin
        if not SourceRows(2) then ;
        if Length(Rows) < 2 then
          for I := 0 to High(P.MetricsRows) do
            begin
              AddRow(AutoPadRow(P.MetricsRows[I], 2));
              if Length(Rows) >= 4 then Break;
            end;
        for I := 0 to High(Rows) do
          Rows[I] := AutoPadRow(Rows[I], 2);
      end
    else if (Style = 'wide-agenda') or (Style = 'agenda') then
      begin
        for I := 0 to High(P.Items) do
          Lines.Add(P.Items[I]);
        if Lines.Count = 0 then
          begin
            Cells := ImSplit(P.Body, #10);
            for I := 0 to High(Cells) do
              Lines.Add(Cells[I]);
          end;
      end
    else
      begin
        for I := 0 to High(P.Items) do
          Lines.Add(P.Items[I]);
      end;

    if Length(Rows) > 0 then
      begin
        Result := '';
        for I := 0 to High(Rows) do
          begin
            if Result <> '' then Result := Result + #10;
            Result := Result + Rows[I];
          end;
        Exit;
      end;
    if Lines.Count > 0 then
      begin
        Result := '';
        Cols := 0;
        for I := 0 to Lines.Count - 1 do
          begin
            if ImTrim(Lines[I]) = '' then Continue;
            if Result <> '' then Result := Result + #10;
            Result := Result + ImTrim(Lines[I]);
            Inc(Cols);
            if Cols >= 8 then Break;
          end;
        Exit;
      end;
    Result := P.Body;
  finally
    Lines.Free;
  end;
end;

function AutoScoreTemplate(const Name, Style, Scene, Fields: string; W, H: Integer;
  const P: TImAutoProfile; const Intent: string;
  const IndustryMatches: TImIndustryMatchArray; const TemplateIndustry: string;
  out Reason: string): Integer;
var
  I, ImgN, IndBonus: Integer;
  Why: string;
  LowerI, LowerN: string;
  Vert, Horiz, Square, Compact, DataEv, HasText: Boolean;
  FHasImage, FHasImage2, FHasAvatar, FHasBody, FHasQuote, FHasNumber, FHasTitle: Boolean;
  Data: Boolean;
  SI: TImStringArray;
  Tok: string;
  WordHit: Boolean;

  procedure AddWhy(const S: string);
  begin
    if Pos(S, Why) > 0 then Exit;
    if Why <> '' then Why := Why + ' · ';
    Why := Why + S;
  end;

begin
  LowerI := AutoLower(Intent);
  LowerN := AutoLower(Name) + ' ' + AutoLower(Style) + ' ' + AutoLower(Scene);
  ImgN := Length(P.Images);
  Vert := AutoHasAny(LowerI, '竖屏|竖版|story|小红书|抖音|手机|portrait|vertical|9:16|长图');
  Horiz := AutoHasAny(LowerI, '横屏|横版|宽屏|16:9|ppt|幻灯片|演示|汇报|landscape|wide|banner');
  Square := AutoHasAny(LowerI, '方图|方形|square|1:1|朋友圈|instagram|ins');
  Compact := AutoHasAny(LowerI, 'compact|低清|小图|缩略图|thumb|精简|轻量');
  DataEv := P.HasTable or P.HasDataFile or (P.MetricCount >= 2) or P.HasNumber;
  HasText := (Length(P.Title) > 0) or (Length(P.Body) > 0) or (P.TextChars > 0);
  Data := (Pos('data-', AutoLower(Style)) = 1);
  FHasImage := AutoListHas(Fields, 'image');
  FHasImage2 := AutoListHas(Fields, 'image2');
  FHasAvatar := AutoListHas(Fields, 'avatar');
  FHasBody := AutoListHas(Fields, 'body');
  FHasQuote := AutoListHas(Fields, 'quote');
  FHasNumber := AutoListHas(Fields, 'number');
  FHasTitle := AutoListHas(Fields, 'title');

  Result := 44;
  IndBonus := 0;
  Why := '';
  { v1.13.0: industry evidence bonus for industry-pack templates.
    Accumulated separately so style branches that reset Result (data-*, etc.)
    never wipe the industry match. }
  if (TemplateIndustry <> '') and (TemplateIndustry <> 'general') then
    for I := 0 to High(IndustryMatches) do
      if SameText(IndustryMatches[I].Code, TemplateIndustry) then
        begin
          { Require at least two keyword hits (score >= 20) before a vertical
            gets any boost; a single common word such as "营收"/"交付" must not
            override curated KPI/template ranking. "data" is cross-industry and
            never gets a boost. }
          if (not SameText(IndustryMatches[I].Code, 'data')) and
             (IndustryMatches[I].Score >= 20) then
            begin
              Inc(IndBonus, 36 + IndustryMatches[I].Score);
              AddWhy('行业匹配: ' + IndustryMatches[I].Name);
              if IndustryMatches[I].Matched <> '' then
                AddWhy('关键词 ' + IndustryMatches[I].Matched);
            end;
          Break;
        end;
  if Data or AutoHasAny(LowerN, 'kpi-dashboard|weekly-report|leaderboard|data-') then
    begin
      Result := 42;
      if DataEv then
        begin
          Inc(Result, 28);
          AddWhy('数据特征');
        end
      else
        begin
          Dec(Result, 26);
          AddWhy('缺数据');
        end;
    end;

  { group-specific scoring }
  if Pos('data-', AutoLower(Style)) = 1 then
    begin
      if Style = 'data-dashboard' then
        begin
          if P.MetricCount >= 3 then begin Inc(Result, 12); AddWhy('多指标看板'); end
          else if P.MetricCount = 2 then Inc(Result, 4)
          else Dec(Result, 4);
          if AutoHasAny(LowerI, 'kpi|看板|dashboard|数据总览|数据') then begin Inc(Result, 12); AddWhy('看板意图'); end;
          if FHasImage and (ImgN > 0) then Dec(Result, 6);
        end
      else if Style = 'data-metrics' then
        begin
          if P.MetricCount >= 3 then begin Inc(Result, 10); AddWhy('指标卡'); end;
          if AutoHasAny(LowerI, 'kpi|指标|metrics|数据') then begin Inc(Result, 10); AddWhy('KPI 意图'); end;
        end
      else if Style = 'data-ranking' then
        begin
          if P.TableRowCount >= 3 then begin Inc(Result, 12); AddWhy('排行数据'); end;
          if AutoHasAny(LowerI, '排行|排名|榜单|leaderboard|top|龙虎|best') then begin Inc(Result, 18); AddWhy('排行意图'); end;
        end
      else if Style = 'data-compare' then
        begin
          if P.TableCols >= 3 then begin Inc(Result, 12); AddWhy('对比表格'); end;
          if AutoHasAny(LowerI, '对比|比较|vs|compare|差异|前后|方案') then begin Inc(Result, 16); AddWhy('对比意图'); end;
        end
      else if Style = 'data-matrix' then
        begin
          if (P.TableCols >= 3) and (P.TableRowCount >= 2) then begin Inc(Result, 12); AddWhy('矩阵表格'); end;
          if AutoHasAny(LowerI, '矩阵|功能|规格|matrix|feature|features|套餐对比') then begin Inc(Result, 16); AddWhy('矩阵意图'); end;
        end
      else if Style = 'data-progress' then
        begin
          if AutoHasAny(P.Body + ' ' + ImJoin(P.MetricsRows, ' '), '%') then begin Inc(Result, 12); AddWhy('百分比进度'); end;
          if AutoHasAny(LowerI, '进度|完成|progress|完成率|达成') then begin Inc(Result, 16); AddWhy('进度意图'); end;
        end
      else if Style = 'data-timeline' then
        begin
          if AutoHasAny(LowerI, '路线|里程碑|roadmap|timeline|计划|时间线|规划') then begin Inc(Result, 18); AddWhy('路线图意图'); end;
        end
      else if Style = 'data-report' then
        begin
          if P.BulletCount >= 2 then Inc(Result, 6);
          if AutoHasAny(LowerI, '周报|季报|汇报|报告|总结|report|weekly|quarter|月报') and
             not AutoHasAny(LowerI, '看板|dashboard|kpi|指标卡') then begin Inc(Result, 18); AddWhy('汇报意图'); end;
        end
      else if Style = 'data-scoreboard' then
        begin
          if AutoHasAny(LowerI, '比分|战绩|score|scoreboard|比赛|对局') then begin Inc(Result, 18); AddWhy('比分意图'); end;
        end
      else if Style = 'data-pricing' then
        begin
          if AutoHasAny(LowerI, '报价|价格|套餐|pricing|价目|plan|会员') then begin Inc(Result, 18); AddWhy('报价意图'); end;
        end;
    end
  else if Pos('story-', AutoLower(Style)) = 1 then
    begin
      if Vert then begin Inc(Result, 34); AddWhy('竖屏意图'); end
      else if Horiz then begin Dec(Result, 34); AddWhy('横屏冲突'); end
      else Dec(Result, 8);
      if (Style = 'story-cover') or (Style = 'story-gallery') or
         (AutoHasAny(LowerN, 'story-cover|story-gallery')) then
        begin
          if ImgN >= 1 then begin Inc(Result, 10); AddWhy('主图适用'); end
          else if AutoHasAny(LowerI, '封面|cover|头图|封面图') then
            begin Inc(Result, 4); AddWhy('纯文字封面'); end
          else Dec(Result, 8);
          if ImgN >= 2 then Inc(Result, 4);
          if AutoHasAny(LowerI, '封面|cover|头图|封面图') then
            begin
              if Style = 'story-gallery' then Dec(Result, 16)
              else begin Inc(Result, 14); AddWhy('封面意图'); end;
            end;
          if AutoHasAny(LowerI, '画廊|多图|相册|gallery|拼图|作品集') and (Style = 'story-gallery') then begin Inc(Result, 16); AddWhy('多图意图'); end;
          if (Style = 'story-gallery') and (ImgN < 2) then Dec(Result, 14);
        end
      else if Style = 'story-quote' then
        begin
          if P.HasQuote then begin Inc(Result, 12); AddWhy('引语'); end;
          if AutoHasAny(LowerI, '金句|语录|引语|quote|台词|文案') then begin Inc(Result, 18); AddWhy('金句意图'); end;
          if ImgN > 0 then Inc(Result, 4);
          if AutoHasAny(LowerI, '深色|暗色|黑|dark|night') then Inc(Result, 4);
        end
      else if Style = 'story-steps' then
        begin
          if P.BulletCount >= 2 then begin Inc(Result, 10); AddWhy('步骤列表'); end
          else Dec(Result, 6);
          if AutoHasAny(LowerI, '步骤|教程|流程|steps|howto|指南|攻略') then begin Inc(Result, 18); AddWhy('步骤意图'); end;
        end
      else if Style = 'story-stats' then
        begin
          if P.MetricCount >= 2 then begin Inc(Result, 12); AddWhy('数据指标'); end
          else Dec(Result, 10);
          if AutoHasAny(LowerI, '数据|统计|战报|stats|成绩|盘点') then begin Inc(Result, 12); AddWhy('数据意图'); end;
        end
      else if Style = 'story-product' then
        begin
          if ImgN >= 1 then begin Inc(Result, 12); AddWhy('产品图'); end
          else Dec(Result, 12);
          if AutoHasAny(LowerI, '产品|商品|product|卖点|种草|带货|新品') then begin Inc(Result, 16); AddWhy('产品意图'); end;
        end
      else if Style = 'story-profile' then
        begin
          if P.HasAvatar or (ImgN >= 1) then begin Inc(Result, 8); AddWhy('人像/头像'); end
          else Dec(Result, 10);
          if AutoHasAny(LowerI, '人物|团队|profile|关于|简历|介绍|作者|个人') then begin Inc(Result, 18); AddWhy('人物意图'); end;
        end
      else if Style = 'story-countdown' then
        begin
          if AutoHasAny(LowerI, '倒计时|预告|countdown|即将|发布预告|倒数') then begin Inc(Result, 20); AddWhy('倒计时意图'); end;
          if P.HasNumber then Inc(Result, 6);
        end
      else if Style = 'story-quote-dark' then
        begin
          if AutoHasAny(LowerI, '深色|暗色|黑|dark|night|霓虹') then begin Inc(Result, 10); AddWhy('深色意图'); end;
          if P.HasQuote then Inc(Result, 8);
          if AutoHasAny(LowerI, '金句|语录|引语|quote') then Inc(Result, 14);
        end
      else if Style = 'story-cover-light' then
        begin
          if AutoHasAny(LowerI, '浅色|亮色|白色|light|清新|文艺') then begin Inc(Result, 14); AddWhy('浅色意图'); end;
          if ImgN >= 1 then Inc(Result, 8);
        end
      else if Style = 'story-gallery' then
        begin
          if ImgN >= 3 then begin Inc(Result, 12); AddWhy('多图'); end
          else if ImgN < 2 then Dec(Result, 14);
        end;
    end
  else if Pos('wide-', AutoLower(Style)) = 1 then
    begin
      Inc(Result, 8);
      if AutoHasAny(LowerI, '720|720p|幻灯片|演示|deck|slide|ppt') then begin Inc(Result, 14); AddWhy('720P 演示'); end;
      if Style = 'wide-showcase' then
        begin
          if ImgN >= 1 then begin Inc(Result, 12); AddWhy('大图展示'); end
          else Dec(Result, 12);
          if ImgN >= 2 then Inc(Result, 4);
        end
      else if Style = 'wide-stats' then
        begin
          if P.MetricCount >= 2 then begin Inc(Result, 12); AddWhy('数据指标'); end
          else Dec(Result, 10);
        end
      else if Style = 'wide-agenda' then
        begin
          if P.BulletCount >= 2 then begin Inc(Result, 10); AddWhy('列表'); end;
          if AutoHasAny(LowerI, '目录|议程|agenda|outline|章节|要点') then begin Inc(Result, 16); AddWhy('议程意图'); end;
        end
      else if Style = 'wide-compare' then
        begin
          if ImgN >= 2 then begin Inc(Result, 14); AddWhy('双图对比'); end
          else if ImgN < 2 then Dec(Result, 14);
          if AutoHasAny(LowerI, '对比|比较|before|after|前后|vs|compare') then begin Inc(Result, 14); AddWhy('对比意图'); end;
        end
      else if Style = 'wide-quote' then
        begin
          if P.HasQuote then begin Inc(Result, 12); AddWhy('引语'); end;
          if AutoHasAny(LowerI, '金句|语录|引语|quote|台词') then begin Inc(Result, 16); AddWhy('金句意图'); end;
          if ImgN >= 1 then Inc(Result, 4);
        end
      else if Style = 'wide-team' then
        begin
          if AutoHasAny(LowerI, '团队|人物|team|profile|关于|成员|人物介绍') then begin Inc(Result, 18); AddWhy('团队意图'); end
          else Dec(Result, 6);
          if P.HasAvatar then Inc(Result, 6);
        end
      else if Style = 'wide-poster' then
        begin
          if AutoHasAny(LowerI, '促销|活动|海报|poster|sale|折扣|优惠|推广') then begin Inc(Result, 16); AddWhy('促销意图'); end;
          if P.HasNumber then Inc(Result, 6);
        end
      else if Style = 'wide-slide' then
        begin
          if P.BulletCount >= 2 then begin Inc(Result, 8); AddWhy('要点列表'); end;
          if ImgN = 0 then Inc(Result, 4);
        end;
    end
  else if Pos('compact-', AutoLower(Style)) = 1 then
    begin
      if Compact then begin Inc(Result, 32); AddWhy('低清意图'); end
      else begin Dec(Result, 28); AddWhy('非低清'); end;
      if Vert and AutoHasAny(LowerN, 'story') then Inc(Result, 12)
      else if Vert and not AutoHasAny(LowerN, 'story') then Dec(Result, 10);
      if AutoHasAny(LowerN, 'square') and Square then Inc(Result, 12);
      if AutoHasAny(LowerN, 'quote') and (P.HasQuote or AutoHasAny(LowerI, 'quote|金句|引语')) then Inc(Result, 10);
    end
  else if AutoHasAny(LowerN, 'poster|cover') and
          (AutoHasAny(LowerN, 'neon|glass|paper|brutal|mesh|cinema')) then
    begin
      { skin posters }
      Result := 48;
      if AutoHasAny(LowerI, '皮肤|skin|创意|艺术|风格|海报|poster|炫酷|酷') then begin Inc(Result, 12); AddWhy('风格海报'); end;
      if (Pos('neon', LowerN) > 0) and AutoHasAny(LowerI, '霓虹|neon|赛博|cyber|夜') then begin Inc(Result, 24); AddWhy('霓虹命中'); end;
      if (Pos('glass', LowerN) > 0) and AutoHasAny(LowerI, '玻璃|glass|毛玻璃|磨砂|透明') then begin Inc(Result, 24); AddWhy('玻璃命中'); end;
      if (Pos('paper', LowerN) > 0) and AutoHasAny(LowerI, '剪纸|paper|便签|手账|纸|拼贴') then begin Inc(Result, 24); AddWhy('纸感命中'); end;
      if (Pos('brutal', LowerN) > 0) and AutoHasAny(LowerI, '粗野|brutal|瑞士|锐利|swiss') then begin Inc(Result, 24); AddWhy('粗野命中'); end;
      if (Pos('mesh', LowerN) > 0) and AutoHasAny(LowerI, '渐变|mesh|流体|aurora|极光|柔和') then begin Inc(Result, 24); AddWhy('渐变命中'); end;
      if (Pos('cinema', LowerN) > 0) and AutoHasAny(LowerI, '电影|cinema|胶片|宽幅|大片|史诗') then begin Inc(Result, 24); AddWhy('电影命中'); end;
      if ImgN >= 1 then Inc(Result, 5) else Dec(Result, 6);
      if AutoHasAny(LowerI, '霓虹|玻璃|剪纸|粗野|渐变|电影|皮肤|skin|艺术|创意') then
        begin end;
    end
  else if AutoHasAny(LowerN, 'keynote|gallery|split|product|event|quote|feature|cta|social-square|og-cover|story-cover-1080') then
    begin
      { Full HD showcase }
      Inc(Result, 8);
      if Pos('story-cover-1080', LowerN) > 0 then
        begin
          if Vert then begin Inc(Result, 22); AddWhy('竖屏封面'); end
          else if Horiz then Dec(Result, 30);
        end;
      if AutoHasAny(LowerN, 'social-square') then
        begin
          if Square then begin Inc(Result, 24); AddWhy('方图意图'); end
          else if Vert or Horiz then Dec(Result, 18);
          if AutoHasAny(LowerN, 'dark') and AutoHasAny(LowerI, '深色|暗色|dark|night') then Inc(Result, 10);
          if Pos('social-square-dark', LowerN) > 0 then ;
        end;
      if AutoHasAny(LowerN, 'keynote') then
        begin
          if AutoHasAny(LowerI, 'keynote|演讲|发布会|主视觉|hero|封面|演讲') then begin Inc(Result, 12); AddWhy('主视觉意图'); end;
          if ImgN = 0 then Inc(Result, 8);
          if AutoHasAny(LowerN, 'keynote-light') then
            begin
              if AutoHasAny(LowerI, '浅色|亮色|白色|light|清新') then begin Inc(Result, 14); AddWhy('浅色意图'); end
              else Dec(Result, 4);
            end
          else
            begin
              if AutoHasAny(LowerI, '深色|暗色|黑|dark|科技|night') then Inc(Result, 6);
            end;
        end
      else if AutoHasAny(LowerN, 'gallery') then
        begin
          if ImgN >= 3 then begin Inc(Result, 16); AddWhy('多图画廊'); end
          else if ImgN = 2 then begin Inc(Result, 8); AddWhy('双图画廊'); end
          else Dec(Result, 16);
          if AutoHasAny(LowerI, '画廊|多图|相册|gallery|拼图|作品集') then begin Inc(Result, 16); AddWhy('画廊意图'); end
          else if AutoHasAny(LowerI, '产品|product|主视觉|hero|封面|cover|发布|keynote|演讲') then
            begin Dec(Result, 18); AddWhy('非多图意图'); end;
        end
      else if AutoHasAny(LowerN, 'split') then
        begin
          if ImgN >= 1 then begin Inc(Result, 12); AddWhy('图文分栏'); end
          else Dec(Result, 14);
          if Length(P.Body) >= 40 then Inc(Result, 5);
        end
      else if AutoHasAny(LowerN, 'product') then
        begin
          if ImgN >= 1 then begin Inc(Result, 12); AddWhy('产品主图'); end
          else Dec(Result, 14);
          if AutoHasAny(LowerI, '产品|product|商品|新品|卖点|带货|高端|lux|奢华') then begin Inc(Result, 16); AddWhy('产品意图'); end;
          if AutoHasAny(LowerI, '主视觉|hero|发布|keynote|封面') then begin Inc(Result, 10); AddWhy('主视觉意图'); end;
          if Pos('product-lux', LowerN) > 0 then
            begin
              if AutoHasAny(LowerI, '高端|lux|奢华|尊享|gold|golden|黑金') then begin Inc(Result, 14); AddWhy('高端意图'); end
              else Dec(Result, 4);
            end;
        end
      else if AutoHasAny(LowerN, 'event') then
        begin
          if AutoHasAny(LowerI, '活动|event|发布会|科技|tech|峰会|大会|论坛') then begin Inc(Result, 14); AddWhy('活动意图'); end;
          if ImgN >= 1 then Inc(Result, 6) else Dec(Result, 4);
          if Pos('event-tech', LowerN) > 0 then
            begin
              if AutoHasAny(LowerI, '科技|tech|未来|赛博|数字') then begin Inc(Result, 12); AddWhy('科技意图'); end
              else Dec(Result, 3);
            end;
        end
      else if AutoHasAny(LowerN, 'quote') then
        begin
          if P.HasQuote then begin Inc(Result, 12); AddWhy('引语'); end;
          if AutoHasAny(LowerI, '金句|语录|引语|quote|台词|slogan') then begin Inc(Result, 16); AddWhy('金句意图'); end;
          if ImgN >= 1 then Inc(Result, 4);
        end
      else if AutoHasAny(LowerN, 'feature') then
        begin
          if P.BulletCount >= 3 then begin Inc(Result, 12); AddWhy('特性列表'); end;
          if AutoHasAny(LowerI, '特性|功能|feature|features|三栏|核心') then begin Inc(Result, 16); AddWhy('特性意图'); end;
          if Pos('feature-dark', LowerN) > 0 then
            begin
              if AutoHasAny(LowerI, '深色|暗色|黑|dark') then Inc(Result, 10)
              else Dec(Result, 2);
            end;
        end
      else if AutoHasAny(LowerN, 'cta') then
        begin
          if AutoHasAny(LowerI, 'cta|结尾|结束|致谢|thanks|行动|关注') then begin Inc(Result, 20); AddWhy('CTA 意图'); end
          else Dec(Result, 8);
        end
      else if AutoHasAny(LowerN, 'og-cover') then
        begin
          if (not Vert) and (not Square) then Inc(Result, 4);
          if AutoHasAny(LowerI, 'og|分享卡|链接|公众号') then begin Inc(Result, 12); AddWhy('OG 意图'); end;
        end;
    end;

  { generic keyword affinity: helps the large preset catalog (1805 templates)
    surface scene-appropriate layouts beyond the hand-curated branches }
  if AutoHasAny(LowerI, '人物|团队|简历|个人|作者|关于|成员|profile|resume|about|team|member') and
     AutoHasAny(LowerN, 'profile|team|testimonial|photo-badge|人物|团队|证言|徽章|头像') then
    if (not Data) and (Pos('story-', AutoLower(Style)) <> 1) then
      begin Inc(Result, 8); AddWhy('人物/团队意图'); end;
  if AutoHasAny(LowerI, '报价|价格|套餐|价目|优惠|促销|折扣|优惠券|pricing|price|coupon|promo|sale') and
     AutoHasAny(LowerN, 'pricing|coupon|promo|价目|报价|优惠|促销|折扣|套餐') then
    if not Data then
      begin Inc(Result, 10); AddWhy('价格促销意图'); end;
  if AutoHasAny(LowerI, '金句|语录|引语|名言|证言|评价|台词|quote|testimonial|slogan') and
     AutoHasAny(LowerN, 'quote|testimonial|金句|引语|名言|证言') then
    if (Pos('data-', AutoLower(Style)) <> 1) then
      begin Inc(Result, 8); AddWhy('引语意图'); end;
  if AutoHasAny(LowerI, '清单|步骤|流程|目录|议程|时间线|路线图|计划|checklist|steps|agenda|timeline|roadmap') and
     AutoHasAny(LowerN, 'checklist|steps|agenda|timeline|summary|清单|步骤|目录|议程|时间线|总结') then
    if (Pos('data-', AutoLower(Style)) <> 1) and (Pos('story-', AutoLower(Style)) <> 1) then
      begin Inc(Result, 8); AddWhy('列表/步骤意图'); end;
  if AutoHasAny(LowerI, '代码|终端|命令|脚本|code|terminal|console|snippet') and
     AutoHasAny(LowerN, 'code|terminal|代码|终端|命令行') then
    if (Pos('data-', AutoLower(Style)) <> 1) then
      begin Inc(Result, 10); AddWhy('代码/终端意图'); end;
  if AutoHasAny(LowerI, '公告|通知|更新|发布说明|日志|changelog|announce|notice|release') and
     AutoHasAny(LowerN, 'changelog|announce|newsletter|公告|通知|更新|发布') then
    if (Pos('data-', AutoLower(Style)) <> 1) then
      begin Inc(Result, 8); AddWhy('公告/更新意图'); end;
  if AutoHasAny(LowerI, '简历|海报|封面|邀请|活动|新品|直播|播客|视频|音乐|书|课程|菜单|食谱') and
     (ImgN >= 1) and (Pos('photo-', AutoLower(Style)) = 1) then
    begin Inc(Result, 6); AddWhy('摄影图文意图'); end;
  if (AutoHasAny(LowerI, '叠图|拼图|双图|多图|图层|混合|叠放|抠图|镜像|棱镜|collage|layer|stack|overlay|duo|cutout')) and
     ((AutoLower(Style) = 'stack') or (AutoLower(Style) = 'layers') or (AutoLower(Style) = 'duo') or
      (AutoLower(Style) = 'pop') or (AutoLower(Style) = 'window') or (AutoLower(Style) = 'mirror') or
      (AutoLower(Style) = 'cutout') or (AutoLower(Style) = 'prism') or (AutoLower(Style) = 'collage') or
      (AutoLower(Style) = 'filmstrip')) then
    begin
      if ImgN >= 2 then Inc(Result, 12) else if ImgN >= 1 then Inc(Result, 4) else Dec(Result, 8);
      AddWhy('叠图/拼贴意图');
    end;

  { generic size/aspect adjustment }
  if (not Compact) and (W >= 1920) then Inc(Result, 3);
  if (W = 1280) and (H = 720) then Inc(Result, 1);
  if (not Compact) and (W <= 800) then Dec(Result, 8);
  if (W < H) and (not Vert) then
    begin
      if Horiz then Dec(Result, 16)
      else Dec(Result, 6);
    end;
  if (W > H) and Vert then Dec(Result, 24);
  if (W = H) and (not Square) and (Vert or Horiz) then Dec(Result, 8);
  if (W = H) and Square then Inc(Result, 12);

  { field-fit adjustments }
  if FHasTitle and (P.Title <> '') then Inc(Result, 3);
  if FHasImage then
    begin
      if ImgN >= 1 then begin Inc(Result, 10); AddWhy('含图片'); end
      else Dec(Result, 12);
      if ImgN >= 2 then Inc(Result, 2);
    end
  else if ImgN >= 1 then
    begin
      Dec(Result, 10);
    end;
  if FHasImage2 then
    begin
      if ImgN >= 2 then begin Inc(Result, 8); AddWhy('双图'); end
      else Dec(Result, 7);
    end;
  if FHasAvatar then
    begin
      if P.HasAvatar or (ImgN >= 2) then begin Inc(Result, 8); AddWhy('头像位'); end
      else if ImgN = 1 then Inc(Result, 2)
      else Dec(Result, 10);
    end;
  if FHasBody then
    begin
      if Length(P.Body) > 0 then begin Inc(Result, 6); end
      else if not Data then Dec(Result, 8);
      if P.BulletCount >= 3 then Inc(Result, 4);
    end;
  if FHasQuote then
    begin
      if P.HasQuote then begin Inc(Result, 8); end
      else Dec(Result, 10);
    end;
  if FHasNumber then
    begin
      if P.HasNumber then begin Inc(Result, 5); end
      else Dec(Result, 2);
    end;

  { generic intent keyword hit on template/style/scene (ASCII tokens) }
  SI := ImSplit(LowerI, ' ');
  WordHit := False;
  for I := 0 to High(SI) do
    begin
      Tok := ImTrim(SI[I]);
      if Length(Tok) >= 3 then
        if Pos(Tok, LowerN) > 0 then
          begin
            WordHit := True;
            Break;
          end;
    end;
  if WordHit then
    begin
      Inc(Result, 5);
      AddWhy('词命中');
    end;

  if Pos('720', LowerI) > 0 then
    begin
      { explicit 720p request: favor 1280x720 templates }
      if (W = 1280) and (H = 720) then begin Inc(Result, 12); AddWhy('720P'); end
      else if (W = 1920) and (H = 1080) then Dec(Result, 4);
    end
  else if AutoHasAny(LowerI, '1080|全高清|fullhd|fhd') then
    begin
      if (W = 1920) and (H = 1080) then begin Inc(Result, 10); AddWhy('1080P'); end;
    end;
  { explicit 2K / 4K request; otherwise keep 1080P as the default landscape size }
  if (W = 2560) and (H = 1440) then
    begin
      if AutoHasAny(LowerI, '2k|1440|qhd|2。5k|2.5k') then begin Inc(Result, 14); AddWhy('2K'); end
      else Dec(Result, 12);
    end
  else if (W = 3840) and (H = 2160) then
    begin
      if AutoHasAny(LowerI, '4k|2160|uhd|超清') then begin Inc(Result, 14); AddWhy('4K'); end
      else Dec(Result, 10);
    end;

  Inc(Result, IndBonus);
  Reason := ImTrim(Scene);
  if Reason = '' then Reason := ImTrim(Style);
  if Why <> '' then Reason := Reason + ' · ' + Why;
end;

function ImAutoProfileLine(const P: TImAutoProfile): string;
begin
  Result := Format('文本 %d 字符 · 图片 %d 张 · 指标 %d 项 · 表格 %d 行',
    [P.TextChars, Length(P.Images), P.MetricCount, P.TableRowCount]);
end;

function AutoIndustryText(const P: TImAutoProfile): string;
var
  I: Integer;
begin
  Result := P.Title + ' ' + P.Subtitle + ' ' + P.Body + ' ' + P.Tag + ' ' +
            P.Author + ' ' + P.Footer + ' ' + P.Quote + ' ' +
    ExtractFileName(P.SourcePath);
  for I := 0 to High(P.Items) do
    Result := Result + ' ' + P.Items[I];
  for I := 0 to High(P.MetricsRows) do
    Result := Result + ' ' + P.MetricsRows[I];
  for I := 0 to High(P.TableRows) do
    Result := Result + ' ' + P.TableRows[I];
  for I := 0 to High(P.Images) do
    Result := Result + ' ' + ExtractFileName(P.Images[I]);
end;

function ImAutoAnalyze(const DataSource, InlineText, Intent: string;
  TopN: Integer; out Res: TImAutoResult): Boolean;
var
  Acc: TAutoAccum;
  Imgs, Texts: TStringList;
  I, Scanned, P: Integer;
  Src, Ext, DefaultTitle, Reason: string;
  Score: Integer;
  SrcKind: string;
  Prof: TImAutoProfile;
  Cand: TImAutoCandidate;
  Cands, Picked: TImAutoCandidates;
  Seen, Used: TStringList;
  I2, Pass: Integer;

  procedure SortCandidates;
  var
    A, B: Integer;
    Tmp: TImAutoCandidate;
  begin
    for A := 0 to High(Cands) - 1 do
      for B := 0 to High(Cands) - 1 - A do
        if Cands[B].Score < Cands[B + 1].Score then
          begin
            Tmp := Cands[B];
            Cands[B] := Cands[B + 1];
            Cands[B + 1] := Tmp;
          end;
  end;

begin
  Res := Default(TImAutoResult);
  Res.Selected := Default(TImAutoCandidate);
  Res.Profile := Default(TImAutoProfile);
  Res.Ok := False;
  Res.Error := '';
  Res.Candidates := nil;
  Res.SelectedIndex := -1;
  Res.Intent := Intent;
  Res.Industries := nil;
  Res.IndustryLine := '';
  Res.Script := '';
  Res.ScriptPath := '';
  Res.ImagePath := '';
  Res.RenderOk := False;
  Res.Outputs := nil;
  Prof := Default(TImAutoProfile);

  if TopN <= 0 then TopN := 3;
  if TopN > 10 then TopN := 10;

  Acc := TAutoAccum.Create;
  Imgs := TStringList.Create;
  Texts := TStringList.Create;
  try
    Imgs.Sorted := True;
    Imgs.Duplicates := dupIgnore;
    Texts.Sorted := True;
    Texts.Duplicates := dupIgnore;
    Src := ImTrim(DataSource);
    SrcKind := '';
    DefaultTitle := '自动匹配生成';
    if Src <> '' then
      begin
        Src := ExpandFileName(Src);
        if DirectoryExists(Src) then
          begin
            SrcKind := 'directory';
            DefaultTitle := AutoPrettyName(Src);
            Scanned := 0;
            AutoScanDir(Src, 0, Imgs, Texts, Scanned);
          end
        else if FileExists(Src) then
          begin
            SrcKind := 'file';
            DefaultTitle := AutoPrettyName(Src);
            Ext := AutoLower(ExtractFileExt(Src));
            if AutoIsImageExt(Ext) then
              begin
                SrcKind := 'image';
                Imgs.Add(Src);
              end
            else if AutoIsTextExt(Ext) then
              Texts.Add(Src)
            else
              Texts.Add(Src);
          end
        else
          begin
            Res.Error := 'data source not found: ' + DataSource;
            Exit(False);
          end;
      end
    else if ImTrim(InlineText) <> '' then
      begin
        SrcKind := 'text';
        DefaultTitle := '自动匹配生成';
      end
    else
      begin
        Res.Error := 'data_path or text is required';
        Exit(False);
      end;

    { parse text files }
    for I := 0 to Texts.Count - 1 do
      AutoParseTextFile(Acc, Texts[I]);
    if ImTrim(InlineText) <> '' then
      begin
        SrcKind := 'text';
        AutoParseInlineText(Acc, InlineText);
      end;

    { images }
    for I := 0 to Imgs.Count - 1 do
      ArrAdd(Prof.Images, Imgs[I]);

    AutoFinalize(Acc, DefaultTitle, Prof);
    Prof.SourceKind := SrcKind;
    if Src <> '' then Prof.SourcePath := Src;

    Res.Profile := Prof;
    { v1.13.0: infer industries from intent + profile content (title/body/tables/
      metrics/file names/images) so users can just drop data without writing intent. }
    ImDetectIndustries(Intent + ' ' + AutoIndustryText(Prof), 3, Res.Industries);
    Res.IndustryLine := ImIndustryLine(Res.Industries);

    { score all templates }
    Cands := nil;
    for I := 0 to ImTemplateCount - 1 do
      begin
        Cand.Template := ImTemplateName(I);
        Cand.Style := ImTemplateStyle(I);
        Cand.Theme := ImTemplateTheme(I);
        Cand.W := ImTemplateWidth(I);
        Cand.H := ImTemplateHeight(I);
        Score := AutoScoreTemplate(Cand.Template, Cand.Style, ImTemplateScene(I),
          ImTemplateFields(I), Cand.W, Cand.H, Prof, Intent, Res.Industries,
          ImTemplateIndustry(I), Reason);
        Cand.Score := Score;
        Cand.Reason := Reason;
        SetLength(Cands, Length(Cands) + 1);
        Cands[High(Cands)] := Cand;
      end;
    SortCandidates;
    { Keep the TopN list diverse: prefer the best preset of each style first,
      then fill any remaining slots with the next best overall candidates. }
    Seen := TStringList.Create;
    Used := TStringList.Create;
    Picked := nil;
    try
      Seen.Sorted := True; Seen.Duplicates := dupIgnore;
      Used.Sorted := True; Used.Duplicates := dupIgnore;
      for Pass := 0 to 1 do
        for I2 := 0 to High(Cands) do
          begin
            if Length(Picked) >= TopN then Break;
            if Used.IndexOf(Cands[I2].Template) >= 0 then Continue;
            if (Pass = 0) and (Seen.IndexOf(Cands[I2].Style) >= 0) then Continue;
            Seen.Add(Cands[I2].Style);
            Used.Add(Cands[I2].Template);
            SetLength(Picked, Length(Picked) + 1);
            Picked[High(Picked)] := Cands[I2];
          end;
    finally
      Seen.Free;
      Used.Free;
    end;
    Cands := Picked;
    Res.Candidates := Cands;
    if Length(Cands) > 0 then
      begin
        Res.SelectedIndex := 0;
        Res.Selected := Cands[0];
      end;
    Res.Ok := True;
    Result := True;
  finally
    Texts.Free;
    Imgs.Free;
    Acc.Free;
  end;
end;

function AutoSelectImageSlots(const P: TImAutoProfile; const Fields: string;
  out Img1, Img2, Img3: string): Boolean;
var
  Ord: TImStringArray;
  I, N: Integer;
  HasImage, HasImage2, HasAvatar: Boolean;
  Used: TStringList;
  Av: string;
begin
  Result := False;
  Img1 := ''; Img2 := ''; Img3 := '';
  HasImage := AutoListHas(Fields, 'image');
  HasImage2 := AutoListHas(Fields, 'image2');
  HasAvatar := AutoListHas(Fields, 'avatar');
  Ord := AutoOrderImages(P.Images);
  N := Length(Ord);
  if N = 0 then Exit;

  Used := TStringList.Create;
  try
    if HasImage then
      begin
        Img1 := Ord[0];
        Used.Add(Img1);
      end;
    if HasImage2 and (N >= 2) then
      begin
        for I := 0 to N - 1 do
          if Used.IndexOf(Ord[I]) < 0 then
            begin
              Img2 := Ord[I];
              Used.Add(Img2);
              Break;
            end;
      end;
    Av := '';
    for I := 0 to N - 1 do
      if AutoIsAvatarName(Ord[I]) then
        begin
          Av := Ord[I];
          Break;
        end;
    if HasAvatar then
      begin
        if Av <> '' then
          Img3 := Av
        else
          begin
            for I := N - 1 downto 0 do
              if Used.IndexOf(Ord[I]) < 0 then
                begin
                  Img3 := Ord[I];
                  Break;
                end;
            if (Img3 = '') and (N >= 2) then
              begin
                for I := N - 1 downto 0 do
                  if Ord[I] <> Img1 then
                    begin
                      Img3 := Ord[I];
                      Break;
                    end;
              end;
          end;
      end;
    Result := (Img1 <> '') or (Img2 <> '') or (Img3 <> '');
  finally
    Used.Free;
  end;
end;

function AutoUniqueAssetName(const AssetsDir: string; Idx: Integer;
  const Src: string): string;
var
  Ext, Base, Name: string;
  K: Integer;
begin
  Ext := ExtractFileExt(Src);
  Base := AutoSlugOf(ChangeFileExt(ExtractFileName(Src), ''));
  Name := 'img' + IntToStr(Idx) + '_' + Base + Ext;
  K := 2;
  while FileExists(IncludeTrailingPathDelimiter(AssetsDir) + Name) do
    begin
      Name := 'img' + IntToStr(Idx) + '_' + Base + '_' + IntToStr(K) + Ext;
      Inc(K);
    end;
  Result := Name;
end;

function AutoQuoteAttr(const S: string): string;
begin
  Result := '"' + ImEscapeText(S) + '"';
end;

function ImAutoRun(const DataSource, InlineText, Intent, ThemeOverride,
  OutDir, OutName: string; TopN: Integer; Render: Boolean;
  out Res: TImAutoResult): Boolean;
var
  OkAnalyze: Boolean;
  Base, ScriptDir, AssetsDir, AssetsRel, BaseTitle, ScriptPath, ScriptSrc,
    Line, Style, Theme: string;
  Img1, Img2, Img3, Rel1, Rel2, Rel3, Name, Body: string;
  Fields: string;
  I, K: Integer;
  Opt: TImRunOptions;
  RR: TImRunResult;
  OutFile: string;
  Cand: TImAutoCandidate;
  Prof: TImAutoProfile;
begin
  Result := False;
  OkAnalyze := ImAutoAnalyze(DataSource, InlineText, Intent, TopN, Res);
  if (not OkAnalyze) or (not Res.Ok) or (Length(Res.Candidates) = 0) then
    begin
      Res.Ok := False;
      if Res.Error = '' then Res.Error := 'no matching template';
      Exit(False);
    end;

  Prof := Res.Profile;
  Cand := Res.Selected;
  Fields := '';
  for I := 0 to ImTemplateCount - 1 do
    if ImTemplateName(I) = Cand.Template then
      begin
        Fields := ImTemplateFields(I);
        Break;
      end;

  ScriptDir := ImTrim(OutDir);
  if ScriptDir = '' then ScriptDir := GetCurrentDir;
  ScriptDir := ExpandFileName(ScriptDir);
  ForceDirectories(ScriptDir);
  BaseTitle := ImTrim(OutName);
  if BaseTitle <> '' then
    BaseTitle := ChangeFileExt(ExtractFileName(BaseTitle), '');
  if BaseTitle = '' then
    begin
      if Prof.SourcePath <> '' then
        BaseTitle := AutoSlugOf(ExtractFileName(Prof.SourcePath))
      else
        BaseTitle := 'auto';
      if BaseTitle = '' then BaseTitle := 'auto';
      BaseTitle := 'auto_' + BaseTitle;
    end;
  Base := BaseTitle;
  AssetsDir := IncludeTrailingPathDelimiter(ScriptDir) + Base + '.assets';
  AssetsRel := Base + '.assets';
  ScriptPath := IncludeTrailingPathDelimiter(ScriptDir) + Base + '.ims';

  { copy used images next to the script so the project is portable }
  Rel1 := ''; Rel2 := ''; Rel3 := '';
  AutoSelectImageSlots(Prof, Fields, Img1, Img2, Img3);
  try
    if Img1 <> '' then
      begin
        Name := AutoUniqueAssetName(AssetsDir, 1, Img1);
        ForceDirectories(AssetsDir);
        AutoCopyFile(Img1, IncludeTrailingPathDelimiter(AssetsDir) + Name);
        Rel1 := AssetsRel + '/' + Name;
      end;
    if Img2 <> '' then
      begin
        Name := AutoUniqueAssetName(AssetsDir, 2, Img2);
        ForceDirectories(AssetsDir);
        AutoCopyFile(Img2, IncludeTrailingPathDelimiter(AssetsDir) + Name);
        Rel2 := AssetsRel + '/' + Name;
      end;
    if Img3 <> '' then
      begin
        Name := AutoUniqueAssetName(AssetsDir, 3, Img3);
        ForceDirectories(AssetsDir);
        AutoCopyFile(Img3, IncludeTrailingPathDelimiter(AssetsDir) + Name);
        Rel3 := AssetsRel + '/' + Name;
      end;
  except
    on E: Exception do
      begin
        Res.Ok := False;
        Res.Error := 'cannot copy assets: ' + E.Message;
        Exit(False);
      end;
  end;

  Style := Cand.Style;
  if Pos('data-', AutoLower(Style)) = 1 then
    Body := AutoBodyForStyle(Style, Prof)
  else if (Pos('story-', AutoLower(Style)) = 1) or (Style = 'wide-agenda') or
          (Style = 'wide-steps') then
    Body := AutoBodyForStyle(Style, Prof)
  else
    Body := AutoBodyForStyle(Style, Prof);

  Theme := ImTrim(ThemeOverride);
  if Theme = '' then Theme := Cand.Theme;

  Line := 'card template=' + Cand.Template;
  if Theme <> '' then Line := Line + ' theme=' + AutoQuoteAttr(Theme);
  if Prof.Title <> '' then Line := Line + ' title=' + AutoQuoteAttr(Prof.Title);
  if Prof.Subtitle <> '' then Line := Line + ' subtitle=' + AutoQuoteAttr(Prof.Subtitle);
  if Body <> '' then Line := Line + ' body=' + AutoQuoteAttr(Body);
  if Prof.Tag <> '' then Line := Line + ' tag=' + AutoQuoteAttr(Prof.Tag);
  if Prof.Author <> '' then Line := Line + ' author=' + AutoQuoteAttr(Prof.Author);
  if Prof.Date <> '' then Line := Line + ' date=' + AutoQuoteAttr(Prof.Date);
  if Prof.Footer <> '' then Line := Line + ' footer=' + AutoQuoteAttr(Prof.Footer);
  if Prof.Number <> '' then Line := Line + ' number=' + AutoQuoteAttr(Prof.Number);
  if Prof.Quote <> '' then Line := Line + ' quote=' + AutoQuoteAttr(Prof.Quote);
  if Rel1 <> '' then Line := Line + ' image=' + AutoQuoteAttr(Rel1);
  if Rel2 <> '' then Line := Line + ' image2=' + AutoQuoteAttr(Rel2);
  if Rel3 <> '' then Line := Line + ' avatar=' + AutoQuoteAttr(Rel3);
  if (Cand.W > 0) and (Cand.H > 0) then
    Line := Line + ' w=' + IntToStr(Cand.W) + ' h=' + IntToStr(Cand.H);
  Line := Line + ' out=' + AutoQuoteAttr(Base + '.png');

  ScriptSrc := '# Z.ImLang AutoMatch script' + #10 +
    '# template=' + Cand.Template + ' style=' + Cand.Style +
    ' score=' + IntToStr(Cand.Score) + #10 +
    '# ' + ImAutoProfileLine(Prof) + #10 +
    Line + #10;

  AutoWriteUtf8(ScriptPath, ScriptSrc);
  Res.Script := ScriptSrc;
  Res.ScriptPath := ScriptPath;
  Res.ImagePath := IncludeTrailingPathDelimiter(ScriptDir) + Base + '.png';

  if Render then
    begin
      Opt := ImDefaultOptions;
      Opt.Quiet := True;
      RR := ImRunFile(ScriptPath, Opt);
      Res.RenderOk := RR.Ok and (Length(RR.Outputs) > 0);
      Res.Outputs := RR.Outputs;
      if not RR.Ok then
        begin
          Res.Ok := False;
          if Length(RR.Diags) > 0 then
            Res.Error := RR.Diags[0].Msg
          else
            Res.Error := 'render failed';
          Exit(False);
        end;
      if Length(RR.Outputs) > 0 then
        Res.ImagePath := RR.Outputs[0];
    end
  else
    begin
      Res.RenderOk := False;
      Res.Ok := True;
    end;
  Result := True;
end;

initialization
  SetMultiByteConversionCodePage(CP_UTF8);

end.