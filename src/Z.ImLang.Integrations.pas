unit Z.ImLang.Integrations;

{
  Z.ImLang.Integrations - bridges between Z.ImLang and the surrounding Z
  tool chain.

    * zSD Studio (stable-diffusion.cpp): async local HTTP API at
      Z_SD_API_URL (default http://127.0.0.1:8795).  The language can
      request generated images with `sd_image`, and MCP exposes
      imlang_sd_status / imlang_sd_generate.
    * LLM (OpenAI-compatible chat completions): auto-discovers a local
      endpoint from Z_IMLANG_LLM_URL or common local ports (LM Studio /
      llama.cpp / Z-AgentHub Relay).  Used for natural-language ->
      Z.ImLang script composition (imlang_ai_compose / Studio AI modal).

  No external JSON dependency: a small UTF-8 JSON reader and pure ASCII
  JSON writer are included so Windows code-page handling cannot corrupt
  Chinese responses.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, {$IFDEF FPC}fphttpclient,{$ENDIF} Z.ImLang.Types;

type
  TImHTTPResponse = record
    Ok: Boolean;
    Status: Integer;
    Body: string;
    Error: string;
  end;

  TImSDRequest = record
    BaseUrl: string;
    Token: string;
    Prompt: string;
    NegativePrompt: string;
    Model: string;
    Width: Integer;
    Height: Integer;
    Steps: Integer;
    CfgScale: Double;
    Seed: Int64;
    TimeoutSec: Integer;
    OutputFile: string;
  end;

  TImSDResult = record
    Ok: Boolean;
    FileName: string;
    JobId: string;
    Error: string;
    Raw: string;
    Width: Integer;
    Height: Integer;
    ElapsedMs: Int64;
  end;

  TImLLMConfig = record
    BaseUrl: string;
    Model: string;
    ApiKey: string;
    AutoDiscovered: Boolean;
  end;

  TImLLMResult = record
    Ok: Boolean;
    Text: string;
    Raw: string;
    Error: string;
    Model: string;
    Endpoint: string;
    ElapsedMs: Int64;
  end;

function ImSDDefaultBaseUrl: string;
function ImSDDefaultToken: string;
function ImSDRequestInit: TImSDRequest;
function ImSDHealth(const BaseUrl, Token: string; out Info, Err: string): Boolean;
function ImSDGenerate(const Req: TImSDRequest; out Res: TImSDResult): Boolean;

function ImLLMDefaultBaseUrl: string;
function ImLLMResolveConfig(out Cfg: TImLLMConfig; out Err: string): Boolean;
function ImLLMHealth(const BaseUrl, ApiKey: string; out Info, Err: string): Boolean;
function ImLLMChat(const Cfg: TImLLMConfig; const SystemPrompt, UserPrompt: string;
  MaxTokens: Integer; out Res: TImLLMResult): Boolean;
function ImComposeSystemPrompt(const Template, Theme: string; W, H: Integer): string;

function ImJsonEscape(const S: string): string;
function ImJsonQuote(const S: string): string;
function ImJsonGetStr(const Json, Path: string): string;
function ImJsonGetInt(const Json, Path: string; Def: Int64): Int64;
function ImJsonGetBool(const Json, Path: string; Def: Boolean): Boolean;
function ImJsonHas(const Json, Path: string): Boolean;

implementation

uses
  Math, Z.ImLang.Catalog;

{ --------------------------------------------------------------------------- }
{ minimal UTF-8 JSON tree / parser (same approach as Z.ImLang.MCP)            }
{ --------------------------------------------------------------------------- }

type
  TImJsonKind = (jvNull, jvBool, jvNumber, jvString, jvArray, jvObject);

  TImJson = class
  public
    Kind: TImJsonKind;
    BoolVal: Boolean;
    NumVal: Double;
    StrVal: string;
    Keys: TStringList;
    Values: TList;
    constructor Create(AKind: TImJsonKind);
    destructor Destroy; override;
    function AddObj(const AKey: string; AKind: TImJsonKind): TImJson;
    function AddArr(AKind: TImJsonKind): TImJson;
    function Find(const AKey: string): TImJson;
    function GetStrSafe(const AKey: string): string;
  end;

  TImJsonParser = class
  private
    S: string;
    P: Integer;
    Len: Integer;
    procedure SkipWs;
    function ParseValue(out Node: TImJson; out Err: string): Boolean;
    function ParseString(out V: string; out Err: string): Boolean;
    function ParseNumber(out V: Double; out Err: string): Boolean;
    function ParseArray(out Node: TImJson; out Err: string): Boolean;
    function ParseObject(out Node: TImJson; out Err: string): Boolean;
    function ParseHex4(out Code: Cardinal): Boolean;
    procedure AppendUtf8(var Dst: string; Code: Cardinal);
  public
    function Parse(const Text: string; out Root: TImJson; out Err: string): Boolean;
  end;

constructor TImJson.Create(AKind: TImJsonKind);
begin
  inherited Create;
  Kind := AKind;
  BoolVal := False;
  NumVal := 0;
  StrVal := '';
  Keys := nil;
  Values := nil;
  if AKind = jvObject then
    begin
      Keys := TStringList.Create;
      Values := TList.Create;
    end
  else if AKind = jvArray then
    Values := TList.Create;
end;

destructor TImJson.Destroy;
var
  I: Integer;
begin
  if Values <> nil then
    begin
      for I := 0 to Values.Count - 1 do
        TImJson(Values[I]).Free;
      FreeAndNil(Values);
    end;
  FreeAndNil(Keys);
  inherited Destroy;
end;

function TImJson.AddObj(const AKey: string; AKind: TImJsonKind): TImJson;
begin
  Result := TImJson.Create(AKind);
  Keys.Add(AKey);
  Values.Add(Result);
end;

function TImJson.AddArr(AKind: TImJsonKind): TImJson;
begin
  Result := TImJson.Create(AKind);
  Values.Add(Result);
end;

function TImJson.Find(const AKey: string): TImJson;
var
  I: Integer;
begin
  Result := nil;
  if (Kind <> jvObject) or (Keys = nil) then
      Exit;
  for I := 0 to Keys.Count - 1 do
    if Keys[I] = AKey then
      Exit(TImJson(Values[I]));
end;

function TImJson.GetStrSafe(const AKey: string): string;
var
  N: TImJson;
begin
  Result := '';
  N := Find(AKey);
  if (N <> nil) and (N.Kind = jvString) then
      Result := N.StrVal;
end;

function ImJsonEscape(const S: string): string;
var
  P, Q: PByte;
  OutN, Cap, CP: Integer;
  B: Byte;
  procedure Put(const Ch: Byte);
  begin
    Q^ := Ch;
    Inc(Q);
    Inc(OutN);
  end;
  procedure PutHex4(V: Integer);
  const Digits: array [0..15] of Byte =
    ($30,$31,$32,$33,$34,$35,$36,$37,$38,$39,$61,$62,$63,$64,$65,$66);
  begin
    Put($5C); Put($75);
    Put(Digits[(V shr 12) and 15]); Put(Digits[(V shr 8) and 15]);
    Put(Digits[(V shr 4) and 15]); Put(Digits[V and 15]);
  end;
  procedure PutCodePoint(V: Integer);
  begin
    if V <= $FFFF then
      PutHex4(V)
    else
      begin
        Dec(V, $10000);
        PutHex4($D800 + (V shr 10));
        PutHex4($DC00 + (V and $3FF));
      end;
  end;
begin
  Cap := Length(S) * 12 + 2;
  SetLength(Result, Cap);
  P := PByte(PChar(S));
  Q := PByte(PChar(Result));
  OutN := 0;
  while P^ <> 0 do
    begin
      B := P^;
      if B < $80 then
        begin
          case B of
            8: begin Put($5C); Put($62); end;
            9: begin Put($5C); Put($74); end;
            10: begin Put($5C); Put($6E); end;
            12: begin Put($5C); Put($66); end;
            13: begin Put($5C); Put($72); end;
            Ord('"'): begin Put($5C); Put($22); end;
            Ord('\'): begin Put($5C); Put($5C); end;
          else
            if B < 32 then
              PutHex4(B)
            else
              Put(B);
          end;
          Inc(P);
        end
      else
        begin
          if (B and $E0) = $C0 then
            begin
              CP := (B and $1F) shl 6;
              Inc(P);
              CP := CP or (P^ and $3F);
              Inc(P);
            end
          else if (B and $F0) = $E0 then
            begin
              CP := (B and $0F) shl 12;
              Inc(P);
              CP := CP or ((P^ and $3F) shl 6);
              Inc(P);
              CP := CP or (P^ and $3F);
              Inc(P);
            end
          else if (B and $F8) = $F0 then
            begin
              CP := (B and $07) shl 18;
              Inc(P);
              CP := CP or ((P^ and $3F) shl 12);
              Inc(P);
              CP := CP or ((P^ and $3F) shl 6);
              Inc(P);
              CP := CP or (P^ and $3F);
              Inc(P);
            end
          else
            begin
              CP := B;
              Inc(P);
            end;
          PutCodePoint(CP);
        end;
    end;
  SetLength(Result, OutN);
end;

function ImJsonQuote(const S: string): string;
begin
  Result := '"' + ImJsonEscape(S) + '"';
end;

procedure TImJsonParser.SkipWs;
begin
  while (P <= Len) and (S[P] in [' ', #9, #10, #13]) do
      Inc(P);
end;

procedure TImJsonParser.AppendUtf8(var Dst: string; Code: Cardinal);
begin
  if Code <= $7F then
      Dst := Dst + Chr(Code)
  else if Code <= $7FF then
      Dst := Dst + Chr($C0 or (Code shr 6)) + Chr($80 or (Code and $3F))
  else if Code <= $FFFF then
      Dst := Dst + Chr($E0 or (Code shr 12)) + Chr($80 or ((Code shr 6) and $3F)) +
        Chr($80 or (Code and $3F))
  else
      Dst := Dst + Chr($F0 or (Code shr 18)) + Chr($80 or ((Code shr 12) and $3F)) +
        Chr($80 or ((Code shr 6) and $3F)) + Chr($80 or (Code and $3F));
end;

function TImJsonParser.ParseHex4(out Code: Cardinal): Boolean;
var
  I: Integer;
  Ch: Char;
  V: Integer;
begin
  Code := 0;
  Result := False;
  if P + 3 > Len then Exit;
  for I := 0 to 3 do
    begin
      Ch := S[P + I];
      case Ch of
        '0'..'9': V := Ord(Ch) - Ord('0');
        'a'..'f': V := Ord(Ch) - Ord('a') + 10;
        'A'..'F': V := Ord(Ch) - Ord('A') + 10;
      else
        Exit;
      end;
      Code := (Code shl 4) or Cardinal(V);
    end;
  Inc(P, 4);
  Result := True;
end;

function TImJsonParser.ParseString(out V: string; out Err: string): Boolean;
var
  Ch: Char;
  Code, Low: Cardinal;
begin
  V := '';
  Err := '';
  Result := False;
  if (P > Len) or (S[P] <> '"') then
    begin
      Err := 'expected string';
      Exit;
    end;
  Inc(P);
  while P <= Len do
    begin
      Ch := S[P];
      if Ch = '"' then
        begin
          Inc(P);
          Exit(True);
        end;
      if Ch = '\' then
        begin
          Inc(P);
          if P > Len then
            begin
              Err := 'unterminated escape';
              Exit;
            end;
          Ch := S[P];
          Inc(P);
          case Ch of
            '"': V := V + '"';
            '\': V := V + '\';
            '/': V := V + '/';
            'b': V := V + #8;
            'f': V := V + #12;
            'n': V := V + #10;
            'r': V := V + #13;
            't': V := V + #9;
            'u':
              begin
                if not ParseHex4(Code) then
                  begin
                    Err := 'bad unicode escape';
                    Exit;
                  end;
                if (Code >= $D800) and (Code <= $DBFF) and (P + 1 <= Len) and
                  (S[P] = '\') and (S[P + 1] = 'u') then
                  begin
                    Inc(P, 2);
                    if not ParseHex4(Low) then
                      begin
                        Err := 'bad surrogate escape';
                        Exit;
                      end;
                    Code := $10000 + ((Code - $D800) shl 10) + (Low - $DC00);
                  end;
                AppendUtf8(V, Code);
              end;
          else
            begin
              Err := 'bad escape';
              Exit;
            end;
          end;
        end
      else
        begin
          V := V + Ch;
          Inc(P);
        end;
    end;
  Err := 'unterminated string';
end;

function TImJsonParser.ParseNumber(out V: Double; out Err: string): Boolean;
var
  StartP: Integer;
  Txt: string;
  FS: TFormatSettings;
begin
  StartP := P;
  while (P <= Len) and (S[P] in ['-', '+', '0'..'9', '.', 'e', 'E']) do
      Inc(P);
  Txt := Copy(S, StartP, P - StartP);
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  FS.ThousandSeparator := #0;
  Result := TryStrToFloat(Txt, V, FS);
  if not Result then
      Err := 'bad number: ' + Txt
  else
      Err := '';
end;

function TImJsonParser.ParseArray(out Node: TImJson; out Err: string): Boolean;
var
  Item: TImJson;
begin
  Node := nil;
  Result := False;
  Inc(P);
  SkipWs;
  if (P <= Len) and (S[P] = ']') then
    begin
      Inc(P);
      Node := TImJson.Create(jvArray);
      Exit(True);
    end;
  while True do
    begin
      SkipWs;
      if not ParseValue(Item, Err) then
          Exit;
      if Node = nil then
          Node := TImJson.Create(jvArray);
      Node.Values.Add(Item);
      SkipWs;
      if P > Len then
        begin
          Err := 'unterminated array';
          Exit;
        end;
      if S[P] = ',' then
          Inc(P)
      else if S[P] = ']' then
        begin
          Inc(P);
          Exit(True);
        end
      else
        begin
          Err := 'expected , or ]';
          Exit;
        end;
    end;
end;

function TImJsonParser.ParseObject(out Node: TImJson; out Err: string): Boolean;
var
  Key: string;
  Item: TImJson;
begin
  Node := nil;
  Result := False;
  Inc(P);
  SkipWs;
  if (P <= Len) and (S[P] = '}') then
    begin
      Inc(P);
      Node := TImJson.Create(jvObject);
      Exit(True);
    end;
  while True do
    begin
      SkipWs;
      if not ParseString(Key, Err) then
          Exit;
      SkipWs;
      if (P > Len) or (S[P] <> ':') then
        begin
          Err := 'expected :';
          Exit;
        end;
      Inc(P);
      SkipWs;
      if not ParseValue(Item, Err) then
          Exit;
      if Node = nil then
          Node := TImJson.Create(jvObject);
      Node.Keys.Add(Key);
      Node.Values.Add(Item);
      SkipWs;
      if P > Len then
        begin
          Err := 'unterminated object';
          Exit;
        end;
      if S[P] = ',' then
          Inc(P)
      else if S[P] = '}' then
        begin
          Inc(P);
          Exit(True);
        end
      else
        begin
          Err := 'expected , or }';
          Exit;
        end;
    end;
end;

function TImJsonParser.ParseValue(out Node: TImJson; out Err: string): Boolean;
var
  V: Double;
begin
  Node := nil;
  Err := '';
  SkipWs;
  if P > Len then
    begin
      Err := 'unexpected end of JSON';
      Exit(False);
    end;
  case S[P] of
    '{': Result := ParseObject(Node, Err);
    '[': Result := ParseArray(Node, Err);
    '"':
      begin
        Node := TImJson.Create(jvString);
        if not ParseString(Node.StrVal, Err) then
          begin
            FreeAndNil(Node);
            Exit(False);
          end;
        Result := True;
      end;
    't':
      begin
        if Copy(S, P, 4) = 'true' then
          begin
            Inc(P, 4);
            Node := TImJson.Create(jvBool);
            Node.BoolVal := True;
            Result := True;
          end
        else
          begin
            Err := 'bad literal';
            Result := False;
          end;
      end;
    'f':
      begin
        if Copy(S, P, 5) = 'false' then
          begin
            Inc(P, 5);
            Node := TImJson.Create(jvBool);
            Node.BoolVal := False;
            Result := True;
          end
        else
          begin
            Err := 'bad literal';
            Result := False;
          end;
      end;
    'n':
      begin
        if Copy(S, P, 4) = 'null' then
          begin
            Inc(P, 4);
            Node := TImJson.Create(jvNull);
            Result := True;
          end
        else
          begin
            Err := 'bad literal';
            Result := False;
          end;
      end;
    '-', '0'..'9':
      begin
        if not ParseNumber(V, Err) then
            Exit(False);
        Node := TImJson.Create(jvNumber);
        Node.NumVal := V;
        Result := True;
      end;
  else
    Err := 'unexpected character: ' + S[P];
    Result := False;
  end;
end;

function TImJsonParser.Parse(const Text: string; out Root: TImJson; out Err: string): Boolean;
begin
  S := Text;
  P := 1;
  Len := Length(S);
  Root := nil;
  Result := ParseValue(Root, Err);
  if not Result then
    begin
      FreeAndNil(Root);
      Exit;
    end;
  SkipWs;
  if P <= Len then
    begin
      Err := 'trailing characters';
      FreeAndNil(Root);
      Exit(False);
    end;
end;

function ImJsonParse(const S: string; out Root: TImJson; out Err: string): Boolean;
var
  Parser: TImJsonParser;
begin
  Parser := TImJsonParser.Create;
  try
    Result := Parser.Parse(S, Root, Err);
  finally
    Parser.Free;
  end;
end;

function JsonNodeAt(const Root: TImJson; const Path: string): TImJson;
var
  I, J, N: Integer;
  Part: string;
  Cur: TImJson;
begin
  Result := nil;
  if Root = nil then
      Exit;
  Cur := Root;
  I := 1;
  while I <= Length(Path) do
    begin
      if Path[I] = '.' then
        begin
          Inc(I);
          Continue;
        end;
      J := I;
      while (J <= Length(Path)) and not (Path[J] in ['.', '[']) do
          Inc(J);
      Part := Copy(Path, I, J - I);
      if Part <> '' then
        begin
          if Cur.Kind <> jvObject then
              Exit(nil);
          Cur := Cur.Find(Part);
          if Cur = nil then
              Exit;
        end;
      I := J;
      while (I <= Length(Path)) and (Path[I] = '[') do
        begin
          J := I + 1;
          Part := '';
          while (J <= Length(Path)) and (Path[J] <> ']') do
            begin
              Part := Part + Path[J];
              Inc(J);
            end;
          N := StrToIntDef(Part, -1);
          if (Cur.Kind <> jvArray) or (N < 0) or (N >= Cur.Values.Count) then
              Exit(nil);
          Cur := TImJson(Cur.Values[N]);
          I := J + 1;
        end;
    end;
  Result := Cur;
end;

function ImJsonGetStr(const Json, Path: string): string;
var
  Root, N: TImJson;
  Err: string;
begin
  Result := '';
  if not ImJsonParse(Json, Root, Err) then
      Exit;
  try
    N := JsonNodeAt(Root, Path);
    if (N = nil) then
        Exit;
    case N.Kind of
      jvString: Result := N.StrVal;
      jvNumber: Result := FloatToStr(N.NumVal);
      jvBool: if N.BoolVal then Result := 'true' else Result := 'false';
    end;
  finally
    Root.Free;
  end;
end;

function ImJsonGetInt(const Json, Path: string; Def: Int64): Int64;
var
  Root, N: TImJson;
  Err: string;
begin
  Result := Def;
  if not ImJsonParse(Json, Root, Err) then
      Exit;
  try
    N := JsonNodeAt(Root, Path);
    if (N <> nil) and (N.Kind = jvNumber) then
        Result := Round(N.NumVal);
  finally
    Root.Free;
  end;
end;

function ImJsonGetBool(const Json, Path: string; Def: Boolean): Boolean;
var
  Root, N: TImJson;
  Err: string;
begin
  Result := Def;
  if not ImJsonParse(Json, Root, Err) then
      Exit;
  try
    N := JsonNodeAt(Root, Path);
    if (N <> nil) and (N.Kind = jvBool) then
        Result := N.BoolVal;
  finally
    Root.Free;
  end;
end;

function ImJsonHas(const Json, Path: string): Boolean;
var
  Root, N: TImJson;
  Err: string;
begin
  Result := False;
  if not ImJsonParse(Json, Root, Err) then
      Exit;
  try
    N := JsonNodeAt(Root, Path);
    Result := N <> nil;
  finally
    Root.Free;
  end;
end;

{ --------------------------------------------------------------------------- }
{ HTTP                                                                         }
{ --------------------------------------------------------------------------- }

function TrimTrailingSlash(const U: string): string;
begin
  Result := Trim(U);
  while (Result <> '') and (Result[Length(Result)] = '/') do
      Delete(Result, Length(Result), 1);
end;

function JoinUrl(const Base, Rel: string): string;
var
  B, R: string;
begin
  B := TrimTrailingSlash(Base);
  R := Rel;
  while (R <> '') and (R[1] = '/') do
      Delete(R, 1, 1);
  if R = '' then
      Result := B
  else
      Result := B + '/' + R;
end;

function ImHttpRequest(const Method, Url, BodyJson, Token: string;
  TimeoutMs: Integer): TImHTTPResponse;
{$IFDEF FPC}
var
  Client: TFPHTTPClient;
  ReqStream, RespStream: TMemoryStream;
  RespBytes: RawByteString;
{$ENDIF}
begin
  Result.Ok := False;
  Result.Status := 0;
  Result.Body := '';
  Result.Error := '';
{$IFDEF FPC}
  if TimeoutMs < 1000 then TimeoutMs := 1000;
  Client := TFPHTTPClient.Create(nil);
  ReqStream := nil;
  RespStream := nil;
  try
    Client.ConnectTimeout := Min(TimeoutMs, 15000);
    Client.IOTimeout := TimeoutMs;
    Client.AllowRedirect := True;
    Client.AddHeader('Accept', 'application/json, */*');
    if Token <> '' then
        Client.AddHeader('Authorization', 'Bearer ' + Token);
    if BodyJson <> '' then
      begin
        Client.AddHeader('Content-Type', 'application/json');
        ReqStream := TMemoryStream.Create;
        if Length(BodyJson) > 0 then
          begin
            ReqStream.WriteBuffer(Pointer(PChar(BodyJson))^, Length(BodyJson));
            ReqStream.Position := 0;
          end;
        if GetEnvironmentVariable('Z_IMLANG_DEBUG_HTTP') <> '' then
          begin
            try
              with TFileStream.Create(GetEnvironmentVariable('Z_IMLANG_DEBUG_HTTP'), fmCreate) do
                try
                  if Length(BodyJson) > 0 then
                      WriteBuffer(Pointer(PChar(BodyJson))^, Length(BodyJson));
                finally
                  Free;
                end;
            except
            end;
          end;
        Client.RequestBody := ReqStream;
      end;
    RespStream := TMemoryStream.Create;
    try
      Client.HTTPMethod(Method, Url, RespStream,
        [200, 201, 202, 204, 400, 401, 403, 404, 409, 413, 422, 429, 500, 502, 503]);
      Result.Status := Client.ResponseStatusCode;
      SetLength(RespBytes, RespStream.Size);
      if RespStream.Size > 0 then
        begin
          RespStream.Position := 0;
          RespStream.ReadBuffer(Pointer(PChar(RespBytes))^, RespStream.Size);
        end;
      Result.Body := RespBytes;
      Result.Ok := (Result.Status >= 200) and (Result.Status < 300);
      if not Result.Ok then
        begin
          if Result.Body <> '' then
              Result.Error := 'HTTP ' + IntToStr(Result.Status) + ': ' + Copy(Result.Body, 1, 600)
          else
              Result.Error := 'HTTP ' + IntToStr(Result.Status) + ': ' + Client.ResponseStatusText;
        end;
    except
      on E: Exception do
        begin
          Result.Status := Client.ResponseStatusCode;
          Result.Error := E.Message;
        end;
    end;
  finally
    Client.RequestBody := nil;
    ReqStream.Free;
    RespStream.Free;
    Client.Free;
  end;
{$ELSE}
  Result.Error := 'HTTP integration requires FPC/Lazarus (fphttpclient)';
{$ENDIF}
end;

{ --------------------------------------------------------------------------- }
{ zSD Studio HTTP API                                                          }
{ --------------------------------------------------------------------------- }

function ImSDDefaultBaseUrl: string;
begin
  Result := TrimTrailingSlash(GetEnvironmentVariable('Z_SD_API_URL'));
  if Result = '' then
      Result := 'http://127.0.0.1:8795';
end;

function ImSDDefaultToken: string;
begin
  Result := GetEnvironmentVariable('Z_SD_API_TOKEN');
  if Result = '' then
      Result := GetEnvironmentVariable('ZSDCPP_API_TOKEN');
end;

function ImSDRequestInit: TImSDRequest;
begin
  Result.BaseUrl := ImSDDefaultBaseUrl;
  Result.Token := ImSDDefaultToken;
  Result.Prompt := '';
  Result.NegativePrompt := '';
  Result.Model := 'sd-turbo';
  Result.Width := 512;
  Result.Height := 512;
  Result.Steps := 0;
  Result.CfgScale := 0;
  Result.Seed := -1;
  Result.TimeoutSec := 300;
  Result.OutputFile := '';
end;

function ImSDHealth(const BaseUrl, Token: string; out Info, Err: string): Boolean;
var
  Base: string;
  R: TImHTTPResponse;
  Ver, Backend, Ready, Total: string;
begin
  Result := False;
  Info := '';
  Err := '';
  Base := TrimTrailingSlash(BaseUrl);
  if Base = '' then Base := ImSDDefaultBaseUrl;
  R := ImHttpRequest('GET', JoinUrl(Base, '/health'), '', Token, 4000);
  if not R.Ok then
    begin
      Err := R.Error;
      if Err = '' then Err := 'zSD Studio 未响应';
      Exit;
    end;
  if not ImJsonGetBool(R.Body, 'ok', True) then
    begin
      Err := 'zSD Studio /health 返回 ok=false';
      Exit;
    end;
  Ver := ImJsonGetStr(R.Body, 'version');
  Backend := ImJsonGetStr(R.Body, 'backend');
  Ready := ImJsonGetStr(R.Body, 'workers.ready');
  Total := ImJsonGetStr(R.Body, 'workers.total');
  Info := 'zSD Studio ' + Ver + ' · backend=' + Backend;
  if (Ready <> '') or (Total <> '') then
      Info := Info + ' · workers ' + Ready + '/' + Total;
  Result := True;
end;

function ImSDGenerate(const Req: TImSDRequest; out Res: TImSDResult): Boolean;
var
  Base, Token, Id, Status, DownloadUrl, FileName, ErrorTxt, Msg, Url, JobJson: string;
  Width, Height, Steps, Waited, PollInterval: Integer;
  TimeoutSec, RawTimeout: Integer;
  Seed: Int64;
  Json, Body: string;
  R: TImHTTPResponse;
  FS: TFileStream;
  Fmt: TFormatSettings;
  Started: QWord;
  CfgScale: Double;
begin
  Result := False;
  Res.Ok := False;
  Res.FileName := '';
  Res.JobId := '';
  Res.Error := '';
  Res.Raw := '';
  Res.Width := 0;
  Res.Height := 0;
  Res.ElapsedMs := 0;
  Started := GetTickCount64;

  if Trim(Req.Prompt) = '' then
    begin
      Res.Error := 'zSD: prompt 不能为空';
      Exit;
    end;
  if Trim(Req.OutputFile) = '' then
    begin
      Res.Error := 'zSD: 缺少输出文件路径';
      Exit;
    end;
  Base := TrimTrailingSlash(Req.BaseUrl);
  if Base = '' then Base := ImSDDefaultBaseUrl;
  Token := Req.Token;
  if Token = '' then Token := ImSDDefaultToken;
  Width := Req.Width; if Width <= 0 then Width := 512;
  Height := Req.Height; if Height <= 0 then Height := 512;
  Steps := Req.Steps;
  Seed := Req.Seed;
  CfgScale := Req.CfgScale;
  TimeoutSec := Req.TimeoutSec;
  if TimeoutSec <= 0 then TimeoutSec := 300;

  Json := '{';
  Json := Json + '"prompt":' + ImJsonQuote(Req.Prompt);
  if Req.NegativePrompt <> '' then
      Json := Json + ',"negative_prompt":' + ImJsonQuote(Req.NegativePrompt);
  if Trim(Req.Model) <> '' then
      Json := Json + ',"model":' + ImJsonQuote(Trim(Req.Model));
  Json := Json + ',"width":' + IntToStr(Width);
  Json := Json + ',"height":' + IntToStr(Height);
  if Steps > 0 then
      Json := Json + ',"steps":' + IntToStr(Steps);
  if CfgScale > 0 then
    begin
      Fmt := DefaultFormatSettings;
      Fmt.DecimalSeparator := '.';
      Fmt.ThousandSeparator := #0;
      Json := Json + ',"cfg_scale":' + FloatToStrF(CfgScale, ffGeneral, 6, 4, Fmt);
    end;
  if Seed >= 0 then
      Json := Json + ',"seed":' + IntToStr(Seed);
  Json := Json + ',"n":1,"wait":false,"include_data":false}';

  R := ImHttpRequest('POST', JoinUrl(Base, '/v1/jobs'), Json, Token, 30000);
  Res.Raw := R.Body;
  if (R.Status = 0) and (R.Error <> '') then
    begin
      Res.Error := 'zSD Studio 连接失败（' + Base + '）：' + R.Error;
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  if not R.Ok then
    begin
      ErrorTxt := ImJsonGetStr(R.Body, 'error.message');
      if ErrorTxt = '' then ErrorTxt := ImJsonGetStr(R.Body, 'error');
      if ErrorTxt = '' then ErrorTxt := R.Error;
      Res.Error := 'zSD 提交失败：' + ErrorTxt;
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;

  Id := ImJsonGetStr(R.Body, 'id');
  if Id = '' then Id := ImJsonGetStr(R.Body, 'job_id');
  if Id = '' then
    begin
      Res.Error := 'zSD 返回缺少任务 id';
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  Res.JobId := Id;
  Status := ImJsonGetStr(R.Body, 'status');
  JobJson := R.Body;
  Waited := 0;
  PollInterval := 1;
  { async job: poll the wait endpoint in short chunks so the caller stays informed }
  while (Status <> 'completed') and (Status <> 'failed') and (Status <> 'cancelled') do
    begin
      if Waited >= TimeoutSec then
        begin
          Res.Error := 'zSD 任务超时（' + IntToStr(TimeoutSec) + 's，job=' + Id + '）';
          Res.ElapsedMs := Int64(GetTickCount64 - Started);
          Exit;
        end;
      RawTimeout := Min(10, TimeoutSec - Waited);
      if RawTimeout < 1 then RawTimeout := 1;
      Url := JoinUrl(Base, '/v1/jobs/' + Id + '/wait?timeout_seconds=' + IntToStr(RawTimeout));
      R := ImHttpRequest('GET', Url, '', Token, (RawTimeout + 10) * 1000);
      if R.Status = 0 then
        begin
          Res.Error := 'zSD 等待任务失败：' + R.Error;
          Res.ElapsedMs := Int64(GetTickCount64 - Started);
          Exit;
        end;
      if (not R.Ok) and (R.Status <> 202) then
        begin
          Res.Error := 'zSD 查询任务失败：' + R.Error;
          Res.ElapsedMs := Int64(GetTickCount64 - Started);
          Exit;
        end;
      JobJson := R.Body;
      Status := ImJsonGetStr(JobJson, 'status');
      Inc(Waited, RawTimeout);
      Sleep(200);
    end;

  if Status <> 'completed' then
    begin
      ErrorTxt := ImJsonGetStr(JobJson, 'error');
      if ErrorTxt = '' then ErrorTxt := '任务状态 ' + Status;
      Res.Error := 'zSD 生成失败：' + ErrorTxt;
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;

  Res.Width := ImJsonGetInt(JobJson, 'width', Width);
  Res.Height := ImJsonGetInt(JobJson, 'height', Height);
  DownloadUrl := ImJsonGetStr(JobJson, 'images[0].download_url');
  if DownloadUrl = '' then
      DownloadUrl := '/v1/jobs/' + Id + '/images/0';
  FileName := ImJsonGetStr(JobJson, 'images[0].filename');
  if FileName = '' then FileName := ExtractFileName(Req.OutputFile);

  R := ImHttpRequest('GET', JoinUrl(Base, DownloadUrl), '', Token, 120000);
  if not R.Ok then
    begin
      Res.Error := 'zSD 下载图片失败：' + R.Error;
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  if R.Body = '' then
    begin
      Res.Error := 'zSD 下载图片为空';
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  ForceDirectories(ExtractFileDir(Req.OutputFile));
  try
    FS := TFileStream.Create(Req.OutputFile, fmCreate);
    try
      if Length(R.Body) > 0 then
          FS.WriteBuffer(Pointer(PChar(R.Body))^, Length(R.Body));
    finally
      FS.Free;
    end;
  except
    on E: Exception do
      begin
        Res.Error := '写入生成图片失败：' + E.Message;
        Res.ElapsedMs := Int64(GetTickCount64 - Started);
        Exit;
      end;
  end;
  Res.FileName := Req.OutputFile;
  Res.Ok := True;
  Res.ElapsedMs := Int64(GetTickCount64 - Started);
  Result := True;
end;

{ --------------------------------------------------------------------------- }
{ LLM (OpenAI-compatible)                                                      }
{ --------------------------------------------------------------------------- }

function ImLLMDefaultBaseUrl: string;
begin
  Result := TrimTrailingSlash(GetEnvironmentVariable('Z_IMLANG_LLM_URL'));
  if Result = '' then
      Result := 'http://127.0.0.1:1234/v1';
end;

function CandidateBaseUrls(const Preferred: string): TImStringArray;
const
  Defaults: array[0..3] of string = (
    'http://127.0.0.1:1234/v1',
    'http://127.0.0.1:18080/v1',
    'http://127.0.0.1:19100/v1',
    'http://127.0.0.1:8080/v1');
var
  I: Integer;
  S: string;
  procedure Add(const U: string);
  begin
    if Trim(U) = '' then Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := TrimTrailingSlash(U);
  end;
begin
  SetLength(Result, 0);
  Add(Preferred);
  S := GetEnvironmentVariable('Z_IMLANG_LLM_URL');
  Add(S);
  for I := 0 to High(Defaults) do
    if Pos(LowerCase(Defaults[I]) + '/', LowerCase(TrimTrailingSlash(S)) + '/') = 0 then
        Add(Defaults[I]);
end;

function FirstModelId(const ModelsJson: string): string;
var
  Root, Arr, First: TImJson;
  Err: string;
begin
  Result := '';
  if not ImJsonParse(ModelsJson, Root, Err) then
      Exit;
  try
    Arr := Root.Find('data');
    if (Arr <> nil) and (Arr.Kind = jvArray) and (Arr.Values.Count > 0) then
      begin
        First := TImJson(Arr.Values[0]);
        if First.Kind = jvObject then
          begin
            Result := First.GetStrSafe('id');
            if Result = '' then Result := First.GetStrSafe('name');
          end;
      end;
  finally
    Root.Free;
  end;
end;

function ImLLMResolveConfig(out Cfg: TImLLMConfig; out Err: string): Boolean;
var
  I: Integer;
  Cands: TImStringArray;
  Base, Model, Key, Body: string;
  R: TImHTTPResponse;
begin
  Result := False;
  Err := '';
  Cfg.BaseUrl := '';
  Cfg.Model := '';
  Cfg.ApiKey := GetEnvironmentVariable('Z_IMLANG_LLM_KEY');
  if Cfg.ApiKey = '' then Cfg.ApiKey := GetEnvironmentVariable('OPENAI_API_KEY');
  Cfg.AutoDiscovered := False;
  Model := GetEnvironmentVariable('Z_IMLANG_LLM_MODEL');
  Cands := CandidateBaseUrls('');
  for I := 0 to High(Cands) do
    begin
      Base := Cands[I];
      R := ImHttpRequest('GET', JoinUrl(Base, '/models'), '', Cfg.ApiKey, 2500);
      if R.Ok then
        begin
          Body := R.Body;
          if (Model = '') then
              Model := FirstModelId(Body);
          if (Body <> '') and ((Pos('"data"', Body) > 0) or (Pos('"id"', Body) > 0)) then
            begin
              Cfg.BaseUrl := Base;
              Cfg.Model := Model;
              if Cfg.Model = '' then Cfg.Model := 'local-model';
              Cfg.AutoDiscovered := True;
              Exit(True);
            end;
        end;
    end;
  Err := '未发现可用的本地大语言模型（OpenAI 兼容 /v1/models）。请设置 Z_IMLANG_LLM_URL 或启动 LM Studio / llama.cpp / Z-AgentHub 推理后端。';
end;

function ImLLMHealth(const BaseUrl, ApiKey: string; out Info, Err: string): Boolean;
var
  Base, Model, Key: string;
  Cfg: TImLLMConfig;
  R: TImHTTPResponse;
begin
  Result := False;
  Info := '';
  Err := '';
  if Trim(BaseUrl) <> '' then
    begin
      Base := TrimTrailingSlash(BaseUrl);
      if ApiKey <> '' then Key := ApiKey else Key := GetEnvironmentVariable('OPENAI_API_KEY');
      R := ImHttpRequest('GET', JoinUrl(Base, '/models'), '', Key, 3000);
      if not R.Ok then
        begin
          Err := R.Error;
          Exit;
        end;
      Model := FirstModelId(R.Body);
      if Model = '' then Model := GetEnvironmentVariable('Z_IMLANG_LLM_MODEL');
      Info := 'LLM ' + Base + ' · model=' + Model;
      Exit(True);
    end;
  if not ImLLMResolveConfig(Cfg, Err) then
      Exit;
  Info := 'LLM ' + Cfg.BaseUrl + ' · model=' + Cfg.Model;
  Result := True;
end;

function ImLLMChat(const Cfg: TImLLMConfig; const SystemPrompt, UserPrompt: string;
  MaxTokens: Integer; out Res: TImLLMResult): Boolean;
var
  Base, Key, Model, Json, Content, ErrorTxt: string;
  R: TImHTTPResponse;
  Started: QWord;
begin
  Result := False;
  Res.Ok := False;
  Res.Text := '';
  Res.Raw := '';
  Res.Error := '';
  Res.Model := '';
  Res.Endpoint := '';
  Res.ElapsedMs := 0;
  Started := GetTickCount64;
  if Trim(Cfg.BaseUrl) = '' then
    begin
      Res.Error := 'LLM 未配置 endpoint';
      Exit;
    end;
  Base := TrimTrailingSlash(Cfg.BaseUrl);
  Key := Cfg.ApiKey;
  if Key = '' then Key := GetEnvironmentVariable('Z_IMLANG_LLM_KEY');
  if Key = '' then Key := GetEnvironmentVariable('OPENAI_API_KEY');
  Model := Trim(Cfg.Model);
  if Model = '' then Model := 'local-model';
  Res.Model := Model;
  Res.Endpoint := Base;
  if MaxTokens <= 0 then MaxTokens := 1200;
  Json := '{';
  Json := Json + '"model":' + ImJsonQuote(Model);
  Json := Json + ',"temperature":0.4';
  Json := Json + ',"max_tokens":' + IntToStr(MaxTokens);
  Json := Json + ',"stream":false';
  Json := Json + ',"messages":[';
  Json := Json + '{"role":"system","content":' + ImJsonQuote(SystemPrompt) + '},';
  Json := Json + '{"role":"user","content":' + ImJsonQuote(UserPrompt) + '}]}';
  R := ImHttpRequest('POST', JoinUrl(Base, '/chat/completions'), Json, Key, 180000);
  Res.Raw := R.Body;
  if (R.Status = 0) and (R.Error <> '') then
    begin
      Res.Error := 'LLM 连接失败（' + Base + '）：' + R.Error;
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  if not R.Ok then
    begin
      ErrorTxt := ImJsonGetStr(R.Body, 'error.message');
      if ErrorTxt = '' then ErrorTxt := ImJsonGetStr(R.Body, 'error');
      if ErrorTxt = '' then ErrorTxt := R.Error;
      Res.Error := 'LLM 调用失败：' + ErrorTxt;
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  Content := ImJsonGetStr(R.Body, 'choices[0].message.content');
  if Content = '' then Content := ImJsonGetStr(R.Body, 'choices[0].text');
  if Content = '' then
    begin
      { some servers put content in a plain text field }
      Content := ImJsonGetStr(R.Body, 'content');
    end;
  if Content = '' then
    begin
      Res.Error := 'LLM 返回中没有 choices[0].message.content';
      Res.ElapsedMs := Int64(GetTickCount64 - Started);
      Exit;
    end;
  Res.Text := Content;
  Res.Ok := True;
  Res.ElapsedMs := Int64(GetTickCount64 - Started);
  Result := True;
end;

function ImComposeSystemPrompt(const Template, Theme: string; W, H: Integer): string;
var
  I, J: Integer;
  TplNames, Styles, Pals: string;
begin
  TplNames := '';
  for I := 0 to ImTemplateCount - 1 do
    begin
      if I > 0 then TplNames := TplNames + ', ';
      TplNames := TplNames + ImTemplateName(I);
    end;
  Styles := '';
  for I := 0 to ImCardStyleCount - 1 do
    begin
      if I > 0 then Styles := Styles + ', ';
      Styles := Styles + ImCardStyleName(I);
    end;
  Pals := ImPaletteNames;
  for J := 1 to Length(Pals) do
      if (Pals[J] = ' ') and (J > 1) and (Pals[J - 1] = ',') then
          Pals[J] := #0;
  Pals := StringReplace(Pals, #0, '', [rfReplaceAll]);

  Result :=
    '你是 Z.ImLang 图片描述语言的编排器，把用户的自然语言需求写成可直接运行的 Z.ImLang 脚本。' + #10 +
    '只输出一个代码块（以 ```ims 开头，以 ``` 结束），不要解释，不要输出额外文字。' + #10 +
    '语法要点（每行一条语句）：' + #10 +
    '1) canvas WxH bg=#101827；' + #10 +
    '2) image "file.png" x y w h radius=20 fit=cover blend=normal opacity=1；支持圆角、滤镜（brightness/contrast/saturation/blur/vignette）与 16 种混合模式；' + #10 +
    '3) sd_image "扩散提示词" out="ai_bg.png" model=sd-turbo width=768 height=512 steps=4 seed=42：调用本地 zSD Studio 生成图片，如已有画布会按 x y w h 绘制（默认铺满画布），并设置变量 $sd_file；' + #10 +
    '4) text "文案" x y size=48 color=#fff shadow=true stroke=1 strokecolor=#000 glow=true；' + #10 +
    '5) para "多行文案" x y w=800 size=24 lh=1.5 color=#e2e8f0 shadow=true；' + #10 +
    '6) roundrect/rect/ellipse/circle/line/polygon/star/arrow/connector/callout/hud/pill 等布局与注释原语；' + #10 +
    '7) card template=<模板名> title="..." subtitle="..." body="- 要点1\n- 要点2" out="card.png"（也可 style=<样式名> theme=<色板> w= h=）；' + #10 +
    '8) fuse out="grid.png" images="a.png,b.png,c.png" cols=3 gap=16 radius=18；' + #10 +
    '9) pack dir="pack" ... item ... endpack 批量卡包。' + #10 +
    '可用的场景模板（优先用 card template=...）：' + TplNames + '。' + #10 +
    '可用的卡片样式：' + Styles + '。' + #10 +
    '可用的色板（theme=...）：' + Pals + '。' + #10 +
    '如果用户需要“生成一张照片/插画/背景/主体图”，请在脚本中使用 sd_image 生成图片，再用 image 将其嵌入排版，或直接以 sd_image 铺满画布配合 text/hud 叠字。' + #10 +
    '如果用户只是要求卡片/海报/信息图/数据看板，请优先用 card template=... 加标题、正文、数据要点完成，不要调用 sd_image。' + #10 +
    '画布与模板默认尺寸：' + IntToStr(W) + 'x' + IntToStr(H) + '。';
  if Trim(Template) <> '' then
      Result := Result + #10 + '必须使用模板：' + Template + '。';
  if Trim(Theme) <> '' then
      Result := Result + #10 + '主题/色板倾向：' + Theme + '。';
end;

end.