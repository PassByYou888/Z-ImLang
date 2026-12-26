unit Z.ImLang.Types;

{
  Z.ImLang.Types - shared value types for the image generation language.

  The language is a small text script ("imlang") that draws a picture.  This
  unit owns the pieces every other Z.ImLang unit needs:

    * colors   - RGBA records parsed from #rgb / #rrggbb / #rrggbbaa / names
    * args     - ordered key=value pairs plus positional arguments
    * diags    - diagnostics with line and column
    * strings  - UTF-8 helpers (length, copy, codepoint walk, slug)

  No platform API is used here, so the unit compiles on every FPC/Delphi
  target.  All text is UTF-8; conversion to the raster engine's native text
  goes through ImTextOf (see Z.ImLang.Surface).
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, Math,
  Z.Core, Z.Geometry2D, Z.MemoryRaster;

type
  TImRGBA = record
    R, G, B, A: Byte;
  end;

  TImPair = record
    Key: string;
    Value: string;
  end;

  { An ordered option bag.  Positional arguments are kept both in PosList and
    under the keys '#1', '#2', ... so callers can address either way. }
  TImArgs = record
    Items: array of TImPair;
    PosList: array of string;
    Count: Integer;
    PosCount: Integer;
  end;

  TImDiag = record
    Line, Col: Integer;
    Msg: string;
    Fatal: Boolean;
  end;
  TImDiags = array of TImDiag;

  TImStringArray = array of string;

function ImRGBA(R, G, B: Byte; A: Byte = 255): TImRGBA;
function ImHex(const S: string; out C: TImRGBA): Boolean;
function ImNamedColor(const Name: string; out C: TImRGBA): Boolean;
function ImToRColor(const C: TImRGBA; Opacity: Single = 1.0): TRColor;
function ImWithAlpha(const C: TImRGBA; Opacity: Single): TImRGBA;
function ImMix(const A, B: TImRGBA; T: Single): TImRGBA;
function ImLuminance(const C: TImRGBA): Single;
function ImIsDark(const C: TImRGBA): Boolean;
function ImContrastText(const C: TImRGBA): TImRGBA;

procedure ImArgsInit(var A: TImArgs);
procedure ImArgsAdd(var A: TImArgs; const Key, Value: string);
procedure ImArgsAddPos(var A: TImArgs; const Value: string);
function ImArgIndex(const A: TImArgs; const Key: string): Integer;
function ImArgHas(const A: TImArgs; const Key: string): Boolean;
function ImArg(const A: TImArgs; const Key: string; const Def: string = ''): string;
function ImArgAt(const A: TImArgs; Idx: Integer; const Def: string = ''): string;
function ImArgFloat(const A: TImArgs; const Key: string; Def: Single): Single;
function ImArgInt(const A: TImArgs; const Key: string; Def: Integer): Integer;
function ImArgBool(const A: TImArgs; const Key: string; Def: Boolean): Boolean;
function ImArgColor(const A: TImArgs; const Key: string; const Def: TImRGBA): TImRGBA;
function ImArgPoint(const A: TImArgs; const Key: string; const Def: TVec2): TVec2;

procedure ImAddDiag(var D: TImDiags; Line, Col: Integer; const Msg: string; Fatal: Boolean = False);
function ImDiagText(const D: TImDiags): string;

function ImStrToFloatDef(const S: string; Def: Single): Single;
function ImStrToIntDef(const S: string; Def: Integer): Integer;
function ImStrToBoolDef(const S: string; Def: Boolean): Boolean;

{ UTF-8 helpers }
function ImUtf8Len(const S: string): Integer;
function ImUtf8Next(const S: string; P: Integer): Integer;
function ImUtf8Copy(const S: string; StartChars, CountChars: Integer): string;
function ImUtf8Upper(const S: string): string;
function ImUtf8Snake(const S: string): string;
function ImSlug(const S: string): string;
function ImEscapeText(const S: string): string;
function ImParamPercentOrPx(const S: string; Total: Single; Def: Single): Single;

function ImSplit(const S: string; Sep: Char): TImStringArray;
function ImSplitAny(const S: string; const Seps: string): TImStringArray;
function ImJoin(const A: TImStringArray; Sep: Char): string;
function ImStartsWith(const S, Prefix: string): Boolean;
function ImEndsWith(const S, Suffix: string): Boolean;
function ImTrim(const S: string): string;

implementation

const
  ImNamed: array [0 .. 62] of record Name: string; R, G, B: Byte; end = (
    (Name: 'white'; R: 255; G: 255; B: 255), (Name: 'black'; R: 0; G: 0; B: 0),
    (Name: 'transparent'; R: 0; G: 0; B: 0),
    (Name: 'red'; R: 239; G: 68; B: 68), (Name: 'rose'; R: 244; G: 63; B: 94),
    (Name: 'pink'; R: 236; G: 72; B: 153), (Name: 'fuchsia'; R: 217; G: 70; B: 239),
    (Name: 'purple'; R: 168; G: 85; B: 247), (Name: 'violet'; R: 139; G: 92; B: 246),
    (Name: 'indigo'; R: 99; G: 102; B: 241), (Name: 'blue'; R: 59; G: 130; B: 246),
    (Name: 'sky'; R: 14; G: 165; B: 233), (Name: 'cyan'; R: 6; G: 182; B: 212),
    (Name: 'teal'; R: 20; G: 184; B: 166), (Name: 'emerald'; R: 16; G: 185; B: 129),
    (Name: 'green'; R: 34; G: 197; B: 94), (Name: 'lime'; R: 132; G: 204; B: 22),
    (Name: 'yellow'; R: 250; G: 204; B: 21), (Name: 'amber'; R: 245; G: 158; B: 11),
    (Name: 'orange'; R: 249; G: 115; B: 22), (Name: 'redorange'; R: 239; G: 82; B: 39),
    (Name: 'stone'; R: 120; G: 113; B: 108), (Name: 'zinc'; R: 113; G: 113; B: 122),
    (Name: 'neutral'; R: 115; G: 115; B: 115), (Name: 'gray'; R: 156; G: 163; B: 175),
    (Name: 'grey'; R: 156; G: 163; B: 175), (Name: 'slate'; R: 100; G: 116; B: 139),
    (Name: 'navy'; R: 15; G: 23; B: 42), (Name: 'night'; R: 9; G: 13; B: 26),
    (Name: 'midnight'; R: 13; G: 20; B: 40), (Name: 'ink'; R: 17; G: 24; B: 39),
    (Name: 'cream'; R: 250; G: 246; B: 236), (Name: 'paper'; R: 247; G: 243; B: 232),
    (Name: 'ivory'; R: 255; G: 251; B: 240), (Name: 'sand'; R: 233; G: 221; B: 196),
    (Name: 'gold'; R: 234; G: 179; B: 8), (Name: 'bronze'; R: 180; G: 120; B: 60),
    (Name: 'coral'; R: 255; G: 127; B: 80), (Name: 'peach'; R: 255; G: 190; B: 160),
    (Name: 'lavender'; R: 196; G: 181; B: 253), (Name: 'plum'; R: 126; G: 34; B: 206),
    (Name: 'ocean'; R: 10; G: 80; B: 140), (Name: 'forest'; R: 22; G: 101; B: 52),
    (Name: 'moss'; R: 96; G: 125; B: 70), (Name: 'cherry'; R: 190; G: 24; B: 93),
    (Name: 'wine'; R: 127; G: 29; B: 29), (Name: 'brown'; R: 146; G: 64; B: 14),
    (Name: 'tan'; R: 212; G: 165; B: 116), (Name: 'muted'; R: 148; G: 163; B: 184),
    (Name: 'dim'; R: 100; G: 116; B: 139), (Name: 'light'; R: 226; G: 232; B: 240),
    (Name: 'dark'; R: 15; G: 23; B: 42), (Name: 'brand'; R: 56; G: 189; B: 248),
    (Name: 'brand2'; R: 168; G: 85; B: 247), (Name: 'brand3'; R: 16; G: 185; B: 129),
    (Name: 'mint'; R: 167; G: 243; B: 208), (Name: 'sunset'; R: 251; G: 146; B: 60),
    (Name: 'dusk'; R: 49; G: 46; B: 129), (Name: 'dawn'; R: 244; G: 114; B: 182),
    (Name: 'ice'; R: 224; G: 242; B: 254), (Name: 'steel'; R: 71; G: 85; B: 105),
    (Name: 'graphite'; R: 39; G: 39; B: 42), (Name: 'charcoal'; R: 24; G: 24; B: 27));

function ImRGBA(R, G, B: Byte; A: Byte): TImRGBA;
begin
  Result.R := R;
  Result.G := G;
  Result.B := B;
  Result.A := A;
end;

function HexVal(C: Char): Integer;
begin
  case C of
    '0' .. '9': Result := Ord(C) - Ord('0');
    'a' .. 'f': Result := Ord(C) - Ord('a') + 10;
    'A' .. 'F': Result := Ord(C) - Ord('A') + 10;
  else
    Result := -1;
  end;
end;

function ImHex(const S: string; out C: TImRGBA): Boolean;
var
  T: string;
  I, N, V: Integer;
  R, G, B, A: Byte;
begin
  Result := False;
  C := ImRGBA(0, 0, 0, 255);
  T := ImTrim(S);
  if (Length(T) > 0) and (T[1] = '#') then
      Delete(T, 1, 1)
  else if (Length(T) > 2) and (Copy(T, 1, 2) = '0x') then
      Delete(T, 1, 2);

  N := Length(T);
  if (N <> 3) and (N <> 4) and (N <> 6) and (N <> 8) then
      Exit;
  for I := 1 to N do
    if HexVal(T[I]) < 0 then
        Exit;

  if (N = 3) or (N = 4) then
    begin
      R := HexVal(T[1]) * 17;
      G := HexVal(T[2]) * 17;
      B := HexVal(T[3]) * 17;
      if N = 4 then
          A := HexVal(T[4]) * 17
      else
          A := 255;
    end
  else
    begin
      V := HexVal(T[1]) * 16 + HexVal(T[2]);
      R := Byte(V);
      V := HexVal(T[3]) * 16 + HexVal(T[4]);
      G := Byte(V);
      V := HexVal(T[5]) * 16 + HexVal(T[6]);
      B := Byte(V);
      if N = 8 then
        begin
          V := HexVal(T[7]) * 16 + HexVal(T[8]);
          A := Byte(V);
        end
      else
          A := 255;
    end;
  C := ImRGBA(R, G, B, A);
  Result := True;
end;

function ImNamedColor(const Name: string; out C: TImRGBA): Boolean;
var
  I: Integer;
  N: string;
begin
  Result := False;
  C := ImRGBA(0, 0, 0, 255);
  N := LowerCase(ImTrim(Name));
  if (N = 'transparent') or (N = 'none') or (N = 'alpha') or (N = 'clear') then
    begin
      C := ImRGBA(0, 0, 0, 0);
      Exit(True);
    end;
  for I := 0 to High(ImNamed) do
    if ImNamed[I].Name = N then
      begin
        C := ImRGBA(ImNamed[I].R, ImNamed[I].G, ImNamed[I].B, 255);
        Exit(True);
      end;
end;

function ImToRColor(const C: TImRGBA; Opacity: Single): TRColor;
var
  A: Integer;
begin
  if Opacity < 0 then
      Opacity := 0;
  if Opacity > 1 then
      Opacity := 1;
  A := Round(C.A * Opacity);
  if A < 0 then
      A := 0;
  if A > 255 then
      A := 255;
  Result := RColor(C.R, C.G, C.B, Byte(A));
end;

function ImWithAlpha(const C: TImRGBA; Opacity: Single): TImRGBA;
var
  A: Integer;
begin
  if Opacity < 0 then
      Opacity := 0;
  if Opacity > 1 then
      Opacity := 1;
  A := Round(C.A * Opacity);
  if A < 0 then
      A := 0;
  if A > 255 then
      A := 255;
  Result := C;
  Result.A := Byte(A);
end;

function ImMix(const A, B: TImRGBA; T: Single): TImRGBA;
begin
  if T < 0 then
      T := 0;
  if T > 1 then
      T := 1;
  Result.R := Byte(Round(A.R + (B.R - A.R) * T));
  Result.G := Byte(Round(A.G + (B.G - A.G) * T));
  Result.B := Byte(Round(A.B + (B.B - A.B) * T));
  Result.A := Byte(Round(A.A + (B.A - A.A) * T));
end;

function ImLuminance(const C: TImRGBA): Single;
begin
  Result := (0.2126 * C.R + 0.7152 * C.G + 0.0722 * C.B) / 255.0;
end;

function ImIsDark(const C: TImRGBA): Boolean;
begin
  Result := ImLuminance(C) < 0.5;
end;

function ImContrastText(const C: TImRGBA): TImRGBA;
begin
  if ImIsDark(C) then
      Result := ImRGBA(245, 247, 251, 255)
  else
      Result := ImRGBA(15, 23, 42, 255);
end;

procedure ImArgsInit(var A: TImArgs);
begin
  A.Count := 0;
  A.PosCount := 0;
  SetLength(A.Items, 0);
  SetLength(A.PosList, 0);
end;

procedure ImArgsAdd(var A: TImArgs; const Key, Value: string);
var
  I: Integer;
  K: string;
begin
  K := LowerCase(ImTrim(Key));
  if K = '' then
      Exit;
  for I := 0 to A.Count - 1 do
    if A.Items[I].Key = K then
      begin
        A.Items[I].Value := Value;
        Exit;
      end;
  if A.Count >= Length(A.Items) then
      SetLength(A.Items, A.Count + 8);
  A.Items[A.Count].Key := K;
  A.Items[A.Count].Value := Value;
  Inc(A.Count);
end;

procedure ImArgsAddPos(var A: TImArgs; const Value: string);
begin
  if A.PosCount >= Length(A.PosList) then
      SetLength(A.PosList, A.PosCount + 8);
  A.PosList[A.PosCount] := Value;
  Inc(A.PosCount);
  ImArgsAdd(A, '#' + IntToStr(A.PosCount), Value);
end;

function ImArgIndex(const A: TImArgs; const Key: string): Integer;
var
  I: Integer;
  K: string;
begin
  Result := -1;
  K := LowerCase(Key);
  for I := 0 to A.Count - 1 do
    if A.Items[I].Key = K then
        Exit(I);
end;

function ImArgHas(const A: TImArgs; const Key: string): Boolean;
begin
  Result := ImArgIndex(A, Key) >= 0;
end;

function ImArg(const A: TImArgs; const Key: string; const Def: string): string;
var
  I: Integer;
begin
  I := ImArgIndex(A, Key);
  if I >= 0 then
      Result := A.Items[I].Value
  else
      Result := Def;
end;

function ImArgAt(const A: TImArgs; Idx: Integer; const Def: string): string;
begin
  if (Idx >= 0) and (Idx < A.PosCount) then
      Result := A.PosList[Idx]
  else
      Result := Def;
end;

function ImArgFloat(const A: TImArgs; const Key: string; Def: Single): Single;
var
  S: string;
begin
  S := ImArg(A, Key, '');
  if S = '' then
      Result := Def
  else
      Result := ImStrToFloatDef(S, Def);
end;

function ImArgInt(const A: TImArgs; const Key: string; Def: Integer): Integer;
begin
  Result := Round(ImArgFloat(A, Key, Def));
end;

function ImArgBool(const A: TImArgs; const Key: string; Def: Boolean): Boolean;
var
  S: string;
begin
  S := LowerCase(ImTrim(ImArg(A, Key, '')));
  if S = '' then
      Exit(Def);
  if (S = '1') or (S = 'true') or (S = 'yes') or (S = 'on') or (S = 'y') then
      Result := True
  else if (S = '0') or (S = 'false') or (S = 'no') or (S = 'off') or (S = 'n') then
      Result := False
  else
      Result := Def;
end;

function ImArgColor(const A: TImArgs; const Key: string; const Def: TImRGBA): TImRGBA;
var
  S: string;
begin
  S := ImArg(A, Key, '');
  if S = '' then
      Exit(Def);
  if not ImHex(S, Result) and not ImNamedColor(S, Result) then
      Result := Def;
end;

function ImArgPoint(const A: TImArgs; const Key: string; const Def: TVec2): TVec2;
var
  P: TImStringArray;
begin
  P := ImSplitAny(ImArg(A, Key, ''), ', ');
  if Length(P) >= 2 then
    begin
      Result[0] := ImStrToFloatDef(P[0], Def[0]);
      Result[1] := ImStrToFloatDef(P[1], Def[1]);
    end
  else
      Result := Def;
end;

procedure ImAddDiag(var D: TImDiags; Line, Col: Integer; const Msg: string; Fatal: Boolean);
var
  N: Integer;
begin
  N := Length(D);
  SetLength(D, N + 1);
  D[N].Line := Line;
  D[N].Col := Col;
  D[N].Msg := Msg;
  D[N].Fatal := Fatal;
end;

function ImDiagText(const D: TImDiags): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(D) do
    begin
      if I > 0 then
          Result := Result + #10;
      if D[I].Line > 0 then
        begin
          if D[I].Fatal then
              Result := Result + 'error: '
          else
              Result := Result + 'warning: ';
          Result := Result + Format('line %d:%d: %s', [D[I].Line, D[I].Col, D[I].Msg]);
        end
      else
          Result := Result + D[I].Msg;
    end;
end;

function ImStrToFloatDef(const S: string; Def: Single): Single;
var
  T: string;
  V: Double;
  Code: Integer;
begin
  Result := Def;
  T := ImTrim(S);
  if T = '' then
      Exit;
  { Accept '45%' as 0.45 so specs can express relative sizes. }
  if (Length(T) > 1) and (T[Length(T)] = '%') then
    begin
      T := Copy(T, 1, Length(T) - 1);
      if TryStrToFloat(T, V) then
          Result := V / 100.0;
      Exit;
    end;
  try
    Val(T, V, Code);
    if Code = 0 then
        Result := V;
  except
    Result := Def;
  end;
end;

function ImStrToIntDef(const S: string; Def: Integer): Integer;
begin
  Result := Round(ImStrToFloatDef(S, Def));
end;

function ImStrToBoolDef(const S: string; Def: Boolean): Boolean;
var
  T: string;
begin
  T := LowerCase(ImTrim(S));
  if T = '' then
      Result := Def
  else if (T = '1') or (T = 'true') or (T = 'yes') or (T = 'on') or (T = 'y') then
      Result := True
  else if (T = '0') or (T = 'false') or (T = 'no') or (T = 'off') or (T = 'n') then
      Result := False
  else
      Result := Def;
end;

function ImUtf8Next(const S: string; P: Integer): Integer;
var
  B: Byte;
begin
  if P > Length(S) then
      Exit(P);
  B := Ord(S[P]);
  if B < $80 then
      Result := P + 1
  else if (B and $E0) = $C0 then
      Result := Min(P + 2, Length(S) + 1)
  else if (B and $F0) = $E0 then
      Result := Min(P + 3, Length(S) + 1)
  else if (B and $F8) = $F0 then
      Result := Min(P + 4, Length(S) + 1)
  else
      Result := P + 1;
end;

function ImUtf8Len(const S: string): Integer;
var
  P: Integer;
begin
  Result := 0;
  P := 1;
  while P <= Length(S) do
    begin
      P := ImUtf8Next(S, P);
      Inc(Result);
    end;
end;

function ImUtf8Copy(const S: string; StartChars, CountChars: Integer): string;
var
  P, I, L: Integer;
begin
  P := 1;
  I := 1;
  while (I < StartChars) and (P <= Length(S)) do
    begin
      P := ImUtf8Next(S, P);
      Inc(I);
    end;
  L := P;
  I := 0;
  while (I < CountChars) and (L <= Length(S)) do
    begin
      L := ImUtf8Next(S, L);
      Inc(I);
    end;
  Result := Copy(S, P, L - P);
end;

function ImUtf8Upper(const S: string): string;
begin
  Result := UpperCase(S);
end;

function ImUtf8Snake(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '';
  for I := 1 to Length(S) do
    begin
      C := S[I];
      if (C >= 'A') and (C <= 'Z') then
        begin
          if I > 1 then
              Result := Result + '_';
          Result := Result + Char(Ord(C) + 32);
        end
      else if C = ' ' then
          Result := Result + '_'
      else
          Result := Result + C;
    end;
end;

function IsSlugChar(C: Char): Boolean;
begin
  Result := (C in ['a' .. 'z', 'A' .. 'Z', '0' .. '9', '-', '_']);
end;

function ImSlug(const S: string): string;
var
  I: Integer;
  C: Char;
  PrevDash: Boolean;
begin
  Result := '';
  PrevDash := False;
  for I := 1 to Length(S) do
    begin
      C := S[I];
      if Ord(C) >= 128 then
        begin
          { Non-ASCII text cannot name a file portably; leave it as '_'. }
          if not PrevDash then
            begin
              Result := Result + '_';
              PrevDash := True;
            end;
        end
      else if IsSlugChar(C) then
        begin
          Result := Result + C;
          PrevDash := False;
        end
      else if not PrevDash then
        begin
          Result := Result + '-';
          PrevDash := True;
        end;
    end;
  while (Length(Result) > 0) and (Result[1] = '-') do
      Delete(Result, 1, 1);
  while (Length(Result) > 0) and (Result[Length(Result)] = '-') do
      Delete(Result, Length(Result), 1);
  if Result = '' then
      Result := 'image';
end;

function ImEscapeText(const S: string): string;
begin
  Result := StringReplace(S, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
  Result := StringReplace(Result, #13, '', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '\n', [rfReplaceAll]);
end;

function ImParamPercentOrPx(const S: string; Total: Single; Def: Single): Single;
var
  T: string;
begin
  T := ImTrim(S);
  if T = '' then
      Exit(Def);
  if (Length(T) > 1) and (T[Length(T)] = '%') then
      Result := ImStrToFloatDef(Copy(T, 1, Length(T) - 1), 0) / 100.0 * Total
  else
      Result := ImStrToFloatDef(T, Def);
end;

function ImSplit(const S: string; Sep: Char): TImStringArray;
var
  I, Start, N: Integer;
begin
  SetLength(Result, 0);
  N := 0;
  Start := 1;
  for I := 1 to Length(S) + 1 do
    if (I > Length(S)) or (S[I] = Sep) then
      begin
        SetLength(Result, N + 1);
        Result[N] := ImTrim(Copy(S, Start, I - Start));
        Inc(N);
        Start := I + 1;
      end;
end;

function ImSplitAny(const S: string; const Seps: string): TImStringArray;
var
  I, Start, N: Integer;
  IsSep: Boolean;
begin
  SetLength(Result, 0);
  N := 0;
  Start := 1;
  for I := 1 to Length(S) + 1 do
    begin
      if I > Length(S) then
          IsSep := True
      else
          IsSep := Pos(S[I], Seps) > 0;
      if IsSep then
        begin
          if I > Start then
            begin
              SetLength(Result, N + 1);
              Result[N] := ImTrim(Copy(S, Start, I - Start));
              Inc(N);
            end;
          Start := I + 1;
        end;
    end;
end;

function ImJoin(const A: TImStringArray; Sep: Char): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(A) do
    begin
      if I > 0 then
          Result := Result + Sep;
      Result := Result + A[I];
    end;
end;

function ImStartsWith(const S, Prefix: string): Boolean;
begin
  Result := (Length(Prefix) = 0) or ((Length(S) >= Length(Prefix)) and (Copy(S, 1, Length(Prefix)) = Prefix));
end;

function ImEndsWith(const S, Suffix: string): Boolean;
begin
  Result := (Length(Suffix) = 0) or
    ((Length(S) >= Length(Suffix)) and (Copy(S, Length(S) - Length(Suffix) + 1, Length(Suffix)) = Suffix));
end;

function ImTrim(const S: string): string;
var
  A, B: Integer;
begin
  A := 1;
  B := Length(S);
  while (A <= B) and (S[A] <= ' ') do
      Inc(A);
  while (B >= A) and (S[B] <= ' ') do
      Dec(B);
  Result := Copy(S, A, B - A + 1);
end;

end.
