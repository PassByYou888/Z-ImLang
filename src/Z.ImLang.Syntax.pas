unit Z.ImLang.Syntax;

{
  Z.ImLang.Syntax - tokenizer and statement parser for the image language.

  Grammar (informal):

    script     := statement*
    statement  := keyword { argument }   ( terminated by newline or ';' )
    argument   := key '=' value | value
    key        := [A-Za-z_][A-Za-z0-9_-]*
    value      := '"' ... '"' | '''' ... '''' | '“' ... '”' | '「' ... '」'
                | bare-token
    comment    := '#' ... newline | '//' ... newline

  A quoted value keeps its spaces and understands the escapes \n \t \\ \" \'.
  Several statements may share one line when separated by ';' (inside quotes a
  semicolon is just text).  Full-width Chinese punctuation '，' '；' '＝' is
  accepted as the ASCII separator, because a script typed on a Chinese input
  method should not fail on a punctuation mark.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Z.Core, Z.ImLang.Types;

type
  TImStmt = record
    Kw: string;       { lower-cased verb }
    KwRaw: string;
    Args: TImArgs;
    Line, Col: Integer;
    Raw: string;
  end;
  TImStmtArray = array of TImStmt;

  TImScript = record
    Stmts: TImStmtArray;
    Count: Integer;
  end;

procedure ImScriptInit(var S: TImScript);
function ImParseScript(const Src: string; out Script: TImScript; out Diags: TImDiags): Boolean;
function ImIsQuoteOpen(C: Char): Boolean;
function ImQuoteCloseFor(C: Char): Char;

implementation

function ImIsQuoteOpen(C: Char): Boolean;
begin
  Result := (C = '"') or (C = '''') or (C = '`') or (Ord(C) = $93) or (Ord(C) = $1C)
    or (C = #$E3); { placeholder, real multi-byte openers handled below }
end;

function ImQuoteCloseFor(C: Char): Char;
begin
  case C of
    '"': Result := '"';
    '''': Result := '''';
    '`': Result := '`';
  else
    Result := C;
  end;
end;

function CharAt(const S: string; P: Integer): Char; inline;
begin
  if (P >= 1) and (P <= Length(S)) then
      Result := S[P]
  else
      Result := #0;
end;

function IsIdentStart(C: Char): Boolean; inline;
begin
  Result := (C in ['A' .. 'Z', 'a' .. 'z', '_']);
end;

function IsIdentChar(C: Char): Boolean; inline;
begin
  Result := (C in ['A' .. 'Z', 'a' .. 'z', '0' .. '9', '_', '-']);
end;

function IsSpaceOrComma(C: Char): Boolean; inline;
begin
  Result := (C = ' ') or (C = #9) or (C = ',');
end;

procedure ImScriptInit(var S: TImScript);
begin
  SetLength(S.Stmts, 0);
  S.Count := 0;
end;

procedure AddStmt(var S: TImScript; const St: TImStmt);
begin
  if S.Count >= Length(S.Stmts) then
      SetLength(S.Stmts, S.Count + 16);
  S.Stmts[S.Count] := St;
  Inc(S.Count);
end;

{ Reads a quoted value starting at P (the opening quote).  Returns the end
  position (one past the closing quote). }
function ReadQuoted(const Src: string; var P: Integer; out Value: string; out Closed: Boolean): Boolean;
var
  OpenC, CloseC: Char;
  C: Char;
  Buf: string;
  StartPos: Integer;
  Code: Byte;
begin
  Result := False;
  Value := '';
  Closed := False;
  StartPos := P;
  OpenC := Src[P];
  CloseC := OpenC;
  Code := Ord(OpenC);
  { UTF-8 “ (E2 80 9C) ... ” (E2 80 9D); 「 (E3 80 8C) ... 」 (E3 80 8D) }
  if (Code = $E2) and (Copy(Src, P, 3) = #$E2#$80#$9C) then
    begin
      Inc(P, 3);
      CloseC := #0;
    end
  else if (Code = $E3) and (Copy(Src, P, 3) = #$E3#$80#$8C) then
    begin
      Inc(P, 3);
      CloseC := #0;
    end
  else
      Inc(P);

  Buf := '';
  while P <= Length(Src) do
    begin
      C := Src[P];
      { Multi-byte closing quotes }
      if CloseC = #0 then
        begin
          if (Ord(C) = $E2) and (Copy(Src, P, 3) = #$E2#$80#$9D) then
            begin
              Inc(P, 3);
              Closed := True;
              Break;
            end;
          if (Ord(C) = $E3) and (Copy(Src, P, 3) = #$E3#$80#$8D) then
            begin
              Inc(P, 3);
              Closed := True;
              Break;
            end;
        end
      else if C = CloseC then
        begin
          Inc(P);
          Closed := True;
          Break;
        end;

      if C = '\' then
        begin
          Inc(P);
          C := CharAt(Src, P);
          case C of
            'n': Buf := Buf + #10;
            't': Buf := Buf + #9;
            'r': Buf := Buf + #13;
            '\': Buf := Buf + '\';
            '"': Buf := Buf + '"';
            '''': Buf := Buf + '''';
          else
            Buf := Buf + '\' + C;
          end;
          Inc(P);
        end
      else
        begin
          Buf := Buf + C;
          Inc(P);
        end;
    end;
  Value := Buf;
  Result := True;
  if not Closed then
      P := StartPos; { caller reports the diagnostic }
end;

function ImParseScript(const Src: string; out Script: TImScript; out Diags: TImDiags): Boolean;
var
  P, Line, LineStart, N: Integer;
  St: TImStmt;
  C: Char;
  Key, Val: string;
  Closed: Boolean;
  KWStart: Integer;
  Q, Q2: Integer;

  procedure SkipSpaces;
  begin
    while (P <= N) and ((Src[P] = ' ') or (Src[P] = #9) or (Src[P] = #$E3) and (Copy(Src, P, 3) = #$EF#$BC#$8C)) do
      begin
        if (Ord(Src[P]) = $E3) and (Copy(Src, P, 3) = #$EF#$BC#$8C) then
            Inc(P, 3)
        else
            Inc(P);
      end;
  end;

  function AtComment: Boolean;
  begin
    Result := False;
    if P > N then
        Exit;
    if Src[P] = '#' then
        Exit(True);
    if (Src[P] = '/') and (CharAt(Src, P + 1) = '/') then
        Exit(True);
  end;

  procedure ReadBare(out V: string);
  var
    S0: Integer;
  begin
    S0 := P;
    while P <= N do
      begin
        C := Src[P];
        if (C = ' ') or (C = #9) or (C = ',') or (C = ';') or (C = #13) or (C = #10) then
            Break;
        { Chinese '，' '；' }
        if (Ord(C) = $EF) and ((Copy(Src, P, 3) = #$EF#$BC#$8C) or (Copy(Src, P, 3) = #$EF#$BC#$9B)) then
            Break;
        Inc(P);
      end;
    V := Copy(Src, S0, P - S0);
  end;

  procedure ReadValue(out V: string; out WasQuoted: Boolean);
  begin
    WasQuoted := False;
    if P > N then
      begin
        V := '';
        Exit;
      end;
    C := Src[P];
    if (C = '"') or (C = '''') or (C = '`') or
      ((Ord(C) = $E2) and (Copy(Src, P, 3) = #$E2#$80#$9C)) or
      ((Ord(C) = $E3) and (Copy(Src, P, 3) = #$E3#$80#$8C)) then
      begin
        WasQuoted := True;
        ReadQuoted(Src, P, V, Closed);
        if not Closed then
            ImAddDiag(Diags, Line, P - LineStart + 1, 'unterminated string literal', False);
      end
    else
        ReadBare(V);
  end;

  function PeekKeyEq: Boolean;
  var
    Q: Integer;
    Tmp: Char;
  begin
    Result := False;
    if P > N then
        Exit;
    if not IsIdentStart(Src[P]) then
        Exit;
    Q := P;
    while (Q <= N) and IsIdentChar(Src[Q]) do
        Inc(Q);
    { skip spaces }
    while (Q <= N) and ((Src[Q] = ' ') or (Src[Q] = #9)) do
        Inc(Q);
    if Q > N then
        Exit;
    Tmp := Src[Q];
    { '=' or full-width '＝' (EF BC 9D) }
    if Tmp = '=' then
      begin
        if CharAt(Src, Q + 1) = '=' then
            Exit(False);
        Exit(True);
      end;
    if (Ord(Tmp) = $EF) and (Copy(Src, Q, 3) = #$EF#$BC#$9D) then
        Exit(True);
  end;

begin
  ImScriptInit(Script);
  SetLength(Diags, 0);
  Result := True;
  P := 1;
  Line := 1;
  LineStart := 1;
  N := Length(Src);
  { strip UTF-8 BOM }
  if (N >= 3) and (Copy(Src, 1, 3) = #$EF#$BB#$BF) then
      P := 4;

  while P <= N do
    begin
      C := Src[P];
      if C = #13 then
        begin
          Inc(P);
          Continue;
        end;
      if C = #10 then
        begin
          Inc(P);
          Inc(Line);
          LineStart := P;
          Continue;
        end;
      if (C = ' ') or (C = #9) or (C = ';') or (C = ',') then
        begin
          Inc(P);
          Continue;
        end;
      { Chinese full-width semicolon '；' pretends to be ';' }
      if (Ord(C) = $EF) and (Copy(Src, P, 3) = #$EF#$BC#$9B) then
        begin
          Inc(P, 3);
          Continue;
        end;
      if AtComment then
        begin
          while (P <= N) and (Src[P] <> #10) do
              Inc(P);
          Continue;
        end;

      { New statement }
      St.Kw := '';
      St.KwRaw := '';
      ImArgsInit(St.Args);
      St.Line := Line;
      St.Col := P - LineStart + 1;
      KWStart := P;

      if IsIdentStart(Src[P]) then
        begin
          while (P <= N) and IsIdentChar(Src[P]) do
              Inc(P);
          St.KwRaw := Copy(Src, KWStart, P - KWStart);
          St.Kw := LowerCase(St.KwRaw);
        end
      else
        begin
          { Not a word: report once and skip the token so parsing can go on. }
          Q := P;
          ReadBare(Val);
          if P = Q then Inc(P);
          ImAddDiag(Diags, Line, St.Col, 'unexpected token "' + Val + '"', False);
          Continue;
        end;

      { Arguments }
      while P <= N do
        begin
          { skip spaces and commas }
          while (P <= N) and (IsSpaceOrComma(Src[P]) or (Src[P] = #9)) do
              Inc(P);
          if P > N then
              Break;
          C := Src[P];
          if C = #13 then
            begin
              Inc(P);
              Continue;
            end;
          if C = #10 then
            begin
              { Allow indented continuation lines that begin with a key=value pair. }
              Q := P + 1;
              while (Q <= N) and ((Src[Q] = ' ') or (Src[Q] = #9)) do Inc(Q);
              if (Q <= N) and IsIdentStart(Src[Q]) then
                begin
                  Q2 := Q;
                  while (Q2 <= N) and IsIdentChar(Src[Q2]) do Inc(Q2);
                  while (Q2 <= N) and ((Src[Q2] = ' ') or (Src[Q2] = #9)) do Inc(Q2);
                  if (Q2 <= N) and ((Src[Q2] = '=') or ((Ord(Src[Q2]) = $EF) and (Copy(Src, Q2, 3) = #$EF#$BC#$9D))) then
                    begin
                      Inc(P);
                      Inc(Line);
                      LineStart := P;
                      P := Q;
                      Continue;
                    end;
                end;
              Break;
            end;
          if C = ';' then
            begin
              Inc(P);
              Break;
            end;
          if (Ord(C) = $EF) and (Copy(Src, P, 3) = #$EF#$BC#$9B) then
            begin
              Inc(P, 3);
              Break;
            end;
          if AtComment then
            begin
              while (P <= N) and (Src[P] <> #10) do
                  Inc(P);
              Break;
            end;

          if PeekKeyEq then
            begin
              Key := '';
              while (P <= N) and IsIdentChar(Src[P]) do
                begin
                  Key := Key + Src[P];
                  Inc(P);
                end;
              while (P <= N) and ((Src[P] = ' ') or (Src[P] = #9)) do
                  Inc(P);
              if Src[P] = '=' then
                  Inc(P)
              else if (Ord(Src[P]) = $EF) and (Copy(Src, P, 3) = #$EF#$BC#$9D) then
                  Inc(P, 3);
              while (P <= N) and ((Src[P] = ' ') or (Src[P] = #9)) do
                  Inc(P);
              ReadValue(Val, Closed);
              ImArgsAdd(St.Args, Key, Val);
            end
          else
            begin
              ReadValue(Val, Closed);
              ImArgsAddPos(St.Args, Val);
            end;
        end;

      St.Raw := ImTrim(Copy(Src, KWStart, P - KWStart));
      if P <= N then
        begin
          { consume separator newline so line counter stays right }
          if Src[P] = #10 then
            begin
              Inc(P);
              Inc(Line);
              LineStart := P;
            end;
        end;
      AddStmt(Script, St);
    end;
end;

end.