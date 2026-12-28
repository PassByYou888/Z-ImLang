unit Z.ImLang.Industries;

{ v1.13.0: Industry keyword taxonomy used by AutoMatch and the CLI / MCP.
  70 verticals with Chinese + English keyword aliases are generated into
  Z.ImLang.Industries.Data.inc by scripts/industry_pack.py. }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Z.ImLang.Types;

type
  TImIndustryRec = record
    Code: string;
    Name: string;
    Keywords: string;
  end;

  TImIndustryMatch = record
    Code: string;
    Name: string;
    Score: Integer;
    Matched: string;
  end;

  TImIndustryMatchArray = array of TImIndustryMatch;

function ImIndustryCount: Integer;
function ImIndustryRecAt(Idx: Integer): TImIndustryRec;
function ImIndustryNameOf(const Code: string): string;
function ImDetectIndustries(const Text: string; MaxCount: Integer;
  out Matches: TImIndustryMatchArray): Integer;
function ImIndustryLine(const Matches: TImIndustryMatchArray): string;
function ImIndustryCatalogText: string;

implementation

const
  ImIndustryCountConst = 70;

{$I Z.ImLang.Industries.Data.inc}

function ImIndustryCount: Integer;
begin
  Result := ImIndustryCountConst;
end;

function ImIndustryRecAt(Idx: Integer): TImIndustryRec;
begin
  if (Idx >= 0) and (Idx < ImIndustryCountConst) then
    Result := ImIndustryData[Idx]
  else
    begin
      Result.Code := '';
      Result.Name := '';
      Result.Keywords := '';
    end;
end;

function ImIndustryNameOf(const Code: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to ImIndustryCountConst - 1 do
    if SameText(ImIndustryData[I].Code, Code) then
      begin
        Result := ImIndustryData[I].Name;
        Exit;
      end;
end;

function IsAsciiOnly(const S: string): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 1 to Length(S) do
    if Ord(S[I]) > 127 then
      begin
        Result := False;
        Exit;
      end;
end;

function IsAsciiWordChar(C: Char): Boolean;
begin
  Result := (C in ['a'..'z', '0'..'9']);
end;

function KeywordHit(const LowerText, KW: string): Boolean;
var
  P, Start, N: Integer;
  PrevOk, NextOk: Boolean;
begin
  Result := False;
  if (KW = '') or (LowerText = '') then Exit;
  { Chinese and other non-ASCII keywords use plain substring matching. }
  if not IsAsciiOnly(KW) then
    begin
      Result := Pos(KW, LowerText) > 0;
      Exit;
    end;
  { ASCII keywords require token boundaries so "ai" does not hit "email". }
  Start := 1;
  while Start <= Length(LowerText) do
    begin
      P := Pos(KW, Copy(LowerText, Start, MaxInt));
      if P <= 0 then Exit;
      P := Start + P - 1;
      PrevOk := (P = 1) or (not IsAsciiWordChar(LowerText[P - 1]));
      N := P + Length(KW);
      NextOk := (N > Length(LowerText)) or (not IsAsciiWordChar(LowerText[N]));
      if PrevOk and NextOk then
        begin
          Result := True;
          Exit;
        end;
      Start := P + 1;
    end;
end;

function ImDetectIndustries(const Text: string; MaxCount: Integer;
  out Matches: TImIndustryMatchArray): Integer;
var
  LowerText, KW, HitLine: string;
  I, K, Score, Hits: Integer;
  Kws: TImStringArray;
  M: TImIndustryMatch;
  Tmp: TImIndustryMatch;
  A, B: Integer;
begin
  SetLength(Matches, 0);
  LowerText := LowerCase(Text);
  if (LowerText = '') or (MaxCount <= 0) then
    begin
      Result := 0;
      Exit;
    end;
  { Limit scan to a useful prefix so huge data dumps stay cheap. }
  if Length(LowerText) > 16000 then
    LowerText := Copy(LowerText, 1, 16000);

  for I := 0 to ImIndustryCountConst - 1 do
    begin
      Score := 0;
      HitLine := '';
      Hits := 0;
      Kws := ImSplit(ImIndustryData[I].Keywords, '|');
      for K := 0 to High(Kws) do
        begin
          KW := LowerCase(Trim(Kws[K]));
          if KW = '' then Continue;
          if KeywordHit(LowerText, KW) then
            begin
              Inc(Score, 10);
              Inc(Hits);
              if HitLine = '' then HitLine := Kws[K]
              else if Hits <= 4 then
                HitLine := HitLine + '/' + Kws[K];
            end;
        end;
      if KeywordHit(LowerText, LowerCase(ImIndustryData[I].Name)) then
        Inc(Score, 12);
      if KeywordHit(LowerText, LowerCase(ImIndustryData[I].Code)) then
        Inc(Score, 8);
      if Score >= 10 then
        begin
          if Score > 100 then Score := 100;
          M.Code := ImIndustryData[I].Code;
          M.Name := ImIndustryData[I].Name;
          M.Score := Score;
          M.Matched := HitLine;
          SetLength(Matches, Length(Matches) + 1);
          Matches[High(Matches)] := M;
        end;
    end;

  { stable insertion sort: descending score, original order on ties }
  for A := 1 to High(Matches) do
    begin
      Tmp := Matches[A];
      B := A - 1;
      while (B >= 0) and (Matches[B].Score < Tmp.Score) do
        begin
          Matches[B + 1] := Matches[B];
          Dec(B);
        end;
      Matches[B + 1] := Tmp;
    end;

  if Length(Matches) > MaxCount then
    SetLength(Matches, MaxCount);
  Result := Length(Matches);
end;

function ImIndustryLine(const Matches: TImIndustryMatchArray): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Matches) do
    begin
      if Result <> '' then Result := Result + ' > ';
      Result := Result + Matches[I].Name + '(' + IntToStr(Matches[I].Score);
      if Matches[I].Matched <> '' then
        Result := Result + ':' + Matches[I].Matched;
      Result := Result + ')';
    end;
end;

function ImIndustryCatalogText: string;
var
  I: Integer;
  L: TStringList;
begin
  L := TStringList.Create;
  try
    L.Add(Format('Z.ImLang industries (%d):', [ImIndustryCountConst]));
    for I := 0 to ImIndustryCountConst - 1 do
      L.Add(Format('%-14s %-10s %s',
        [ImIndustryData[I].Code, ImIndustryData[I].Name, ImIndustryData[I].Keywords]));
    Result := L.Text;
  finally
    L.Free;
  end;
end;

initialization
  SetMultiByteConversionCodePage(CP_UTF8);

end.