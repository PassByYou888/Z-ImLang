(*
MIT License

Copyright (c) 2026 ?? (PassByYou888)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
*)
unit Z.ImLang.MCP;{$CODEPAGE UTF8}

{
  Z.ImLang MCP (Model Context Protocol) server core.

  Exposes the Z.ImLang image generation language as standard MCP tools over:
    * stdio  - one JSON-RPC 2.0 message per line (newline delimited)
    * HTTP   - Streamable HTTP endpoint POST /mcp plus GET /health

  Tools (v1.8 baseline + v1.9 AI chain):
    imlang_capabilities      version, formats, styles, palettes, limits
    imlang_render            run a full Z.ImLang script (inline or file)
    imlang_render_card       build and render one styled card from fields
    imlang_render_pack       build and render a card pack from item objects
    imlang_fuse_images       fuse several images with a layout/blend recipe
    imlang_list_styles       list built-in card styles
    imlang_list_templates    list scene template presets
    imlang_list_industries   list 70 industry verticals with keyword aliases
    imlang_list_palettes     list built-in palettes
    imlang_list_examples     list bundled example scripts
    imlang_get_example       read a bundled example script
    imlang_language_reference  cheat sheet or full language reference
    imlang_sd_status         check local zSD Studio /health
    imlang_sd_generate       generate one image through zSD Studio
    imlang_ai_compose        LLM natural language -> ImLang script (+render)

  All source text in this unit is ASCII for maximum compiler/codepage safety.
}

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

uses
  SysUtils, Classes, Math,
  Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Syntax, Z.ImLang.Surface, Z.ImLang.Catalog,
  Z.ImLang.Engine, Z.ImLang.Export, Z.ImLang.Integrations, Z.ImLang.AutoMatch, Z.ImLang.Industries, Z.ImLang;

const
  C_IMLANG_MCP_PROTOCOL_DEFAULT = '2025-06-18';
  C_IMLANG_MCP_SERVER_DEFAULT = 'imlang-mcp';
  C_IMLANG_MCP_VERSION = '1.14.0';
  C_IMLANG_MCP_HTTP_PATH = '/mcp';
  C_IMLANG_MCP_MAX_BODY = 8 * 1024 * 1024;
  C_IMLANG_MCP_TOOL_COUNT = 16;

  ScenePrimitives: array [0 .. 43] of string = (
    'canvas', 'font', 'image', 'sd_image', 'text', 'para', 'pill', 'roundrect', 'rect',
    'ellipse', 'circle', 'line', 'polyline', 'polygon', 'star', 'arrow',
    'callout', 'hud', 'fade', 'vignette', 'noise', 'blur', 'stripes',
    'grid', 'dots', 'rings', 'card', 'pack', 'fuse', 'export', 'exportall',
    'diagram', 'node', 'edge', 'lane', 'blueprint', 'room', 'wall', 'door', 'window',
    'kline', 'chart', 'llm', 'llm_script');

type
  TShellJsonKind = (jkNull, jkBool, jkNumber, jkString, jkArray, jkObject);

  TShellJson = class
  public
    Kind: TShellJsonKind;
    BoolVal: Boolean;
    NumVal: Double;
    StrVal: string;
    Keys: TStringList;
    Values: TList;
    constructor Create(AKind: TShellJsonKind);
    destructor Destroy; override;
    function AddArrayItem(AKind: TShellJsonKind): TShellJson;
    function AddObjectItem(const AKey: string; AKind: TShellJsonKind): TShellJson;
    function Find(const AKey: string): TShellJson;
    function Has(const AKey: string): Boolean;
    function GetString(const AKey, ADefault: string): string;
    function GetInt(const AKey: string; ADefault: Int64): Int64;
    function GetBool(const AKey: string; ADefault: Boolean): Boolean;
    function AsJson: string;
  end;

function JsonParse(const S: string; out Root: TShellJson; out Err: string): Boolean;
function JsonQuote(const S: string): string;
function JsonEscape(const S: string): string;
function JsonObj: TShellJson;
function JsonArr: TShellJson;
function JsonStrVal(const S: string): TShellJson;
function JsonIntVal(const N: Int64): TShellJson;
function JsonBoolVal(const B: Boolean): TShellJson;
function JsonNullVal: TShellJson;
function JoinUrlPath(const BaseUrl, RelPath: string): string;
function ParseHostPort(const Addr: string; out Host: string; out Port: Integer): Boolean;

type
  TImMCPCore = class
  private
    FServerName: string;
    FWorkspace: string;
    FToolCallCount: Int64;
    FLastError: string;
    function MakeError(const AIdJson: string; ACode: Integer; const AMsg: string): string;
    function MakeResult(const AIdJson, AResult: string): string;
    function ToolDefinitions: string;
    function ExecuteTool(const AName: string; Args: TShellJson; out AText: string;
      out AIsError: Boolean): Boolean;
    function ResolvePath(const APath: string): string;
    function RunOptionsFor(Args: TShellJson; const DefaultOut: string): TImRunOptions;
    function RunAndReport(const Src: string; const Opt: TImRunOptions): string;
    function ResultEnvelope(const AText: string; AIsError: Boolean): string;
    function ToolCapabilities(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolRender(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolRenderCard(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolRenderPack(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolFuseImages(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolListStyles(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolListPalettes(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolListTemplates(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolListIndustries(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolListExamples(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolGetExample(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolLanguageReference(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolSDStatus(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolSDGenerate(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolAICompose(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
    function ToolAutoCompose(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
  public
    constructor Create(const AServerName, AWorkspace: string);
    function HandleJson(const AReqText: string; out ARespText: string): Boolean;
    function HandleHttp(const ABody: string; out AHttpStatus: Integer;
      out ARespBody: string): Boolean;
    property ServerName: string read FServerName;
    property Workspace: string read FWorkspace;
    property ToolCallCount: Int64 read FToolCallCount;
    property LastError: string read FLastError;
  end;

type
  TImMCPHttpServer = class
  private
    FCore: TImMCPCore;
    FBindHost: string;
    FPort: Integer;
    FPath: string;
    FToken: string;
    FListenSocket: Integer;
    FThread: TObject;
    FStarted: Boolean;
    FStopping: Boolean;
    FLastError: string;
    FRequestCount: Int64;
    procedure HandleClient(ASock: Integer);
  public
    constructor Create(ACore: TImMCPCore; const ABindAddr: string;
      const APath: string = C_IMLANG_MCP_HTTP_PATH; const AToken: string = '');
    destructor Destroy; override;
    function Start: Boolean;
    procedure Stop;
    property BindHost: string read FBindHost;
    property Port: Integer read FPort;
    property Path: string read FPath;
    property LastError: string read FLastError;
    property RequestCount: Int64 read FRequestCount;
  end;

function ImMCPPortParse(const Addr: string; out Host: string; out Port: Integer): Boolean;

implementation

uses
  {$IFDEF MSWINDOWS}
  Windows, Winsock
  {$ELSE}
  Sockets, BaseUnix
  {$ENDIF};

const
  C_TOOL_OK = 'ok';
// ---------------------------------------------------------------------------
// JSON tree
// ---------------------------------------------------------------------------

constructor TShellJson.Create(AKind: TShellJsonKind);
begin
  inherited Create;
  Kind := AKind;
  BoolVal := False;
  NumVal := 0;
  StrVal := '';
  Keys := nil;
  Values := nil;
  if AKind = jkObject then
    begin
      Keys := TStringList.Create;
      Values := TList.Create;
    end
  else if AKind = jkArray then
    Values := TList.Create;
end;

destructor TShellJson.Destroy;
var
  I: Integer;
begin
  if Values <> nil then
    begin
      for I := 0 to Values.Count - 1 do
        TShellJson(Values[I]).Free;
      FreeAndNil(Values);
    end;
  FreeAndNil(Keys);
  inherited Destroy;
end;

function TShellJson.AddArrayItem(AKind: TShellJsonKind): TShellJson;
begin
  Result := TShellJson.Create(AKind);
  Values.Add(Result);
end;

function TShellJson.AddObjectItem(const AKey: string; AKind: TShellJsonKind): TShellJson;
begin
  Result := TShellJson.Create(AKind);
  Keys.Add(AKey);
  Values.Add(Result);
end;

function TShellJson.Find(const AKey: string): TShellJson;
var
  I: Integer;
begin
  Result := nil;
  if (Kind <> jkObject) or (Keys = nil) then
    Exit;
  for I := 0 to Keys.Count - 1 do
    if Keys[I] = AKey then
      Exit(TShellJson(Values[I]));
end;

function TShellJson.Has(const AKey: string): Boolean;
begin
  Result := Find(AKey) <> nil;
end;

function TShellJson.GetString(const AKey, ADefault: string): string;
var
  N: TShellJson;
begin
  N := Find(AKey);
  if (N <> nil) and (N.Kind = jkString) then
    Result := N.StrVal
  else
    Result := ADefault;
end;

function TShellJson.GetInt(const AKey: string; ADefault: Int64): Int64;
var
  N: TShellJson;
begin
  N := Find(AKey);
  if (N <> nil) and (N.Kind = jkNumber) then
    Result := Trunc(N.NumVal)
  else
    Result := ADefault;
end;

function TShellJson.GetBool(const AKey: string; ADefault: Boolean): Boolean;
var
  N: TShellJson;
begin
  N := Find(AKey);
  if (N <> nil) and (N.Kind = jkBool) then
    Result := N.BoolVal
  else
    Result := ADefault;
end;

function JsonQuote(const S: string): string;
begin
  Result := '"' + JsonEscape(S) + '"';
end;

function FloatToJsonStr(V: Double): string;
var
  FS: TFormatSettings;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  FS.ThousandSeparator := #0;
  if Abs(V - Round(V)) < 1e-9 then
    Result := IntToStr(Round(V))
  else
    Result := FloatToStr(V, FS);
end;

function TShellJson.AsJson: string;
var
  I: Integer;
begin
  case Kind of
    jkNull: Result := 'null';
    jkBool: if BoolVal then Result := 'true' else Result := 'false';
    jkNumber: Result := FloatToJsonStr(NumVal);
    jkString: Result := JsonQuote(StrVal);
    jkArray:
      begin
        Result := '[';
        for I := 0 to Values.Count - 1 do
          begin
            if I > 0 then Result := Result + ',';
            Result := Result + TShellJson(Values[I]).AsJson;
          end;
        Result := Result + ']';
      end;
    jkObject:
      begin
        Result := '{';
        for I := 0 to Keys.Count - 1 do
          begin
            if I > 0 then Result := Result + ',';
            Result := Result + JsonQuote(Keys[I]) + ':' + TShellJson(Values[I]).AsJson;
          end;
        Result := Result + '}';
      end;
  end;
end;

function JsonObj: TShellJson;
begin
  Result := TShellJson.Create(jkObject);
end;

function JsonArr: TShellJson;
begin
  Result := TShellJson.Create(jkArray);
end;

function JsonStrVal(const S: string): TShellJson;
begin
  Result := TShellJson.Create(jkString);
  Result.StrVal := S;
end;

function JsonIntVal(const N: Int64): TShellJson;
begin
  Result := TShellJson.Create(jkNumber);
  Result.NumVal := N;
end;

function JsonBoolVal(const B: Boolean): TShellJson;
begin
  Result := TShellJson.Create(jkBool);
  Result.BoolVal := B;
end;

function JsonNullVal: TShellJson;
begin
  Result := TShellJson.Create(jkNull);
end;


type
  TJsonParser = class
  private
    S: string;
    P: Integer;
    Len: Integer;
    procedure SkipWs;
    function ParseValue(out Node: TShellJson; out Err: string): Boolean;
    function ParseString(out V: string; out Err: string): Boolean;
    function ParseNumber(out V: Double; out Err: string): Boolean;
    function ParseArray(out Node: TShellJson; out Err: string): Boolean;
    function ParseObject(out Node: TShellJson; out Err: string): Boolean;
    function ParseHex4(out Code: Cardinal): Boolean;
    procedure AppendUtf8(var Dst: string; Code: Cardinal);
  public
    function Parse(const Text: string; out Root: TShellJson; out Err: string): Boolean;
  end;

procedure TJsonParser.SkipWs;
begin
  while (P <= Len) and (S[P] in [' ', #9, #10, #13]) do
    Inc(P);
end;

procedure TJsonParser.AppendUtf8(var Dst: string; Code: Cardinal);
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

function TJsonParser.ParseHex4(out Code: Cardinal): Boolean;
var
  I: Integer;
  Ch: Char;
  V: Integer;
begin
  Code := 0;
  Result := False;
  if P + 3 > Len then
    Exit;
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

function TJsonParser.ParseString(out V: string; out Err: string): Boolean;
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

function TJsonParser.ParseNumber(out V: Double; out Err: string): Boolean;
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

function TJsonParser.ParseArray(out Node: TShellJson; out Err: string): Boolean;
var
  Item: TShellJson;
begin
  Node := nil;
  Result := False;
  Inc(P);
  SkipWs;
  if (P <= Len) and (S[P] = ']') then
    begin
      Inc(P);
      Node := JsonArr;
      Exit(True);
    end;
  while True do
    begin
      SkipWs;
      if not ParseValue(Item, Err) then
        Exit;
      if Node = nil then
        Node := JsonArr;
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

function TJsonParser.ParseObject(out Node: TShellJson; out Err: string): Boolean;
var
  Key: string;
  Item: TShellJson;
begin
  Node := nil;
  Result := False;
  Inc(P);
  SkipWs;
  if (P <= Len) and (S[P] = '}') then
    begin
      Inc(P);
      Node := JsonObj;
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
        Node := JsonObj;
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

function TJsonParser.ParseValue(out Node: TShellJson; out Err: string): Boolean;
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
        Node := TShellJson.Create(jkString);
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
            Node := TShellJson.Create(jkBool);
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
            Node := TShellJson.Create(jkBool);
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
            Node := TShellJson.Create(jkNull);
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
        Node := TShellJson.Create(jkNumber);
        Node.NumVal := V;
        Result := True;
      end;
  else
    Err := 'unexpected character: ' + S[P];
    Result := False;
  end;
end;

function TJsonParser.Parse(const Text: string; out Root: TShellJson; out Err: string): Boolean;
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

function JsonParse(const S: string; out Root: TShellJson; out Err: string): Boolean;
var
  Parser: TJsonParser;
begin
  Parser := TJsonParser.Create;
  try
    Result := Parser.Parse(S, Root, Err);
  finally
    Parser.Free;
  end;
end;

// ---------------------------------------------------------------------------
// Small net helpers
// ---------------------------------------------------------------------------

function ParseHostPort(const Addr: string; out Host: string; out Port: Integer): Boolean;
var
  Txt: string;
  Q: Integer;
begin
  Result := False;
  Host := '';
  Port := 0;
  Txt := Trim(Addr);
  Q := LastDelimiter(':', Txt);
  if Q <= 1 then
    Exit;
  Host := Copy(Txt, 1, Q - 1);
  if (Host <> '') and (Host[1] = '[') and (Host[Length(Host)] = ']') then
    Host := Copy(Host, 2, Length(Host) - 2);
  Port := StrToIntDef(Copy(Txt, Q + 1, MaxInt), 0);
  Result := (Host <> '') and (Port > 0) and (Port <= 65535);
end;

function JoinUrlPath(const BaseUrl, RelPath: string): string;
var
  B, R: string;
begin
  B := Trim(BaseUrl);
  R := RelPath;
  while (B <> '') and (B[Length(B)] = '/') do
    Delete(B, Length(B), 1);
  while (R <> '') and (R[1] = '/') do
    Delete(R, 1, 1);
  if R = '' then
    Result := B
  else
    Result := B + '/' + R;
end;

function BaseNameSlash(const P: string): string;
var
  I: Integer;
begin
  Result := P;
  for I := 1 to Length(Result) do
    if Result[I] = '\' then
      Result[I] := '/';
  I := LastDelimiter('/', Result);
  Result := Copy(Result, I + 1, MaxInt);
end;

function TruncateText(const S: string; MaxLen: Integer): string;
begin
  if Length(S) <= MaxLen then
    Result := S
  else
    Result := Copy(S, 1, MaxLen) + '... [truncated ' + IntToStr(Length(S) - MaxLen) + ' chars]';
end;

function JsonEscape(const S: string): string;
var
  P, Q, Base: PByte;
  I, OutN, Cap, Need, J, CP: Integer;
  B: Byte;
  procedure Put(const Ch: Byte);
  begin
    Q^ := Ch;
    Inc(Q);
    Inc(OutN);
  end;
  procedure PutHex4(V: Integer);
  const Digits: array [0..15] of Byte = ($30,$31,$32,$33,$34,$35,$36,$37,$38,$39,$61,$62,$63,$64,$65,$66);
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
  { Emit pure ASCII JSON.  Non-ASCII UTF-8 input is decoded byte-wise and
    written as \uXXXX escapes so string concatenation in FPC can never
    re-encode multi-byte characters through the system code page. }
  Cap := Length(S) * 12 + 2;
  SetLength(Result, Cap);
  Base := PByte(PChar(Result));
  Q := Base;
  OutN := 0;
  P := PByte(PChar(S));
  I := 0;
  while I < Length(S) do
    begin
      B := P^;
      Inc(P);
      Inc(I);
      case B of
        34: begin Put($5C); Put($22); end;
        92: begin Put($5C); Put($5C); end;
        8: begin Put($5C); Put($62); end;
        9: begin Put($5C); Put($74); end;
        10: begin Put($5C); Put($6E); end;
        12: begin Put($5C); Put($66); end;
        13: begin Put($5C); Put($72); end;
      else
        if B < 32 then
          PutHex4(B)
        else if B < 128 then
          Put(B)
        else
          begin
            if (B and $E0) = $C0 then begin Need := 1; CP := B and $1F; end
            else if (B and $F0) = $E0 then begin Need := 2; CP := B and $0F; end
            else if (B and $F8) = $F0 then begin Need := 3; CP := B and $07; end
            else begin Need := 0; CP := $FFFD; end;
            if (Need > 0) and (I + Need <= Length(S)) then
              begin
                for J := 1 to Need do
                  begin
                    B := P^;
                    Inc(P);
                    Inc(I);
                    if (B and $C0) <> $80 then begin CP := $FFFD; Break; end;
                    CP := (CP shl 6) or (B and $3F);
                  end;
              end
            else if Need > 0 then
              CP := $FFFD;
            PutCodePoint(CP);
          end;
      end;
    end;
  SetLength(Result, OutN);
end;


// ---------------------------------------------------------------------------
// Core helpers
// ---------------------------------------------------------------------------

function ImMCPArg(const S: string): string;
var
  I: Integer;
  C: Char;
begin
  Result := '"';
  for I := 1 to Length(S) do
    begin
      C := S[I];
      case C of
        '\': Result := Result + '\\';
        '"': Result := Result + '\"';
        #10: Result := Result + '\n';
        #13: ;
        #9: Result := Result + '\t';
        '$': Result := Result + '$$';
      else
        Result := Result + C;
      end;
    end;
  Result := Result + '"';
end;

function ImMCPColor(const V: string; const Def: TImRGBA): TImRGBA;
begin
  Result := Def;
  if Trim(V) = '' then
      Exit;
  if not ImHex(V, Result) then
    if not ImNamedColor(V, Result) then
        Result := Def;
end;

function ImMCPJoinPaths(const Items: TImStringArray): string;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Items) do
    begin
      if I > 0 then
          Result := Result + ',';
      Result := Result + Items[I];
    end;
end;

function ImMCPFileSize(const Path: string): Int64;
var
  SR: TSearchRec;
begin
  if FindFirst(Path, faAnyFile, SR) = 0 then
    begin
      Result := SR.Size;
      SysUtils.FindClose(SR);
    end
  else
      Result := -1;
end;

function ImMCPExampleCount: Integer;
begin
  Result := 7;
end;

function ImMCPExampleName(Idx: Integer): string;
begin
  case Idx of
    0: Result := 'hello_card';
    1: Result := 'transparent_game_button';
    2: Result := 'card_pack';
    3: Result := 'fusion_lab';
    4: Result := 'poster_glass';
    5: Result := 'export_all';
    6: Result := 'badge_alpha';
  else
    Result := '';
  end;
end;

function ImMCPExampleTitle(Idx: Integer): string;
begin
  case Idx of
    0: Result := 'One-line hero card';
    1: Result := 'Transparent game button (alpha)';
    2: Result := 'Four-card pack';
    3: Result := 'Generate cards then fuse them';
    4: Result := 'Glass poster with canvas primitives';
    5: Result := 'Export one canvas to all 9 formats';
    6: Result := 'Transparent alpha badge';
  else
    Result := '';
  end;
end;

function ImMCPExampleSource(Idx: Integer): string;
begin
  case Idx of
    0: Result :=
      'card style=hero theme=ocean title="Hello Z.ImLang" subtitle="One line, one card" ' +
      'tag="IMLANG" footer="zpascal.net" out="hello_card.png"';
    1: Result :=
      'canvas 360x110 bg=transparent' + #10 +
      'roundrect 6 6 348 98 r=28 grad=#22d3ee,#6366f1 angle=135 stroke=#ffffff strokew=3 shadow=16' +
      ' shadowcolor=#000000 shadowopacity=0.35' + #10 +
      'text "PLAY" 0 0 size=46 color=#ffffff align=1 maxw=348 shadow=true' + #10 +
      'save out="game_button.png"';
    2: Result :=
      'pack dir="pack" theme=dark prefix=pack_ author="Z-Studio" w=1200 h=630' + #10 +
      'item style=hero title="Card pack" subtitle="Four cards, four styles" tag="PACK" footer="zpascal.net"' + #10 +
      'item style=blog title="Card pack" subtitle="Generated by a pack block" tag="BLOG" footer="zpascal.net"' + #10 +
      'item style=stat title="Card pack" number="4" subtitle="cards in this pack" footer="zpascal.net"' + #10 +
      'item style=quote title="Card pack" subtitle="One recipe, many styles" author="Z-Studio" footer="zpascal.net"' + #10 +
      'endpack';
    3: Result :=
      'card style=blog title="Fusion source A" out="src_a.png"' + #10 +
      'card style=terminal title="Fusion source B" out="src_b.png"' + #10 +
      'card style=stat theme=sunset number="3" out="src_c.png"' + #10 +
      'fuse images="src_a.png,src_b.png,src_c.png" out="fusion_hero.png" w=1200 h=630 layout=hero gap=16 radius=18';
    4: Result :=
      'canvas 1200x630 bg=#0b1020 grad=#111c3d,#070b16 angle=140' + #10 +
      'ellipse 980 130 250 250 grad=#0ea5e9,#7c3aed angle=120 opacity=0.55' + #10 +
      'roundrect 64 64 680 502 r=36 fill=#ffffff opacity=0.10 stroke=#ffffff strokew=2 shadow=24 shadowcolor=#000000 shadowopacity=0.35' + #10 +
      'let title = "PROGRAMMATIC POSTER"' + #10 +
      'text "$title" 104 120 size=52 color=#ffffff shadow=true' + #10 +
      'para "Build posters, cards, covers and UI art from plain text commands." 104 236 w=560 size=26 color=#cbd5e1 lh=1.5' + #10 +
      'pill "Z.ImLang" 104 420 size=24 fill=#22c55e textcolor=#052e16' + #10 +
      'save out="poster_glass.png"';
    5: Result :=
      'canvas 640x360 bg=#0f172a grad=#1e293b,#0f172a angle=135' + #10 +
      'roundrect 40 40 560 280 r=32 grad=#0ea5e9,#7c3aed angle=135 shadow=18' + #10 +
      'text "EXPORT ALL" 0 0 size=52 color=#ffffff align=1 maxw=560' + #10 +
      'exportall "export_demo" quality=92 matte=#ffffff';
    6: Result :=
      'canvas 420x140 bg=transparent' + #10 +
      'roundrect 10 10 400 120 r=34 fill=#f97316 stroke=#fed7aa strokew=3 shadow=14 shadowcolor=#000000 shadowopacity=0.3' + #10 +
      'star 76 70 36 16 n=5 color=#ffffff' + #10 +
      'text "ALPHA" 128 34 size=44 color=#ffffff shadow=true' + #10 +
      'save out="badge_alpha.png"';
  else
    Result := '';
  end;
end;

function ImMCPExampleDescription(Idx: Integer): string;
begin
  case Idx of
    0: Result := 'Smallest card script: style, title, subtitle, tag, footer, output file.';
    1: Result := 'Alpha canvas with gradient rounded button and centered label.';
    2: Result := 'pack/endpack with four item cards in different styles.';
    3: Result := 'Creates three cards then fuses them with the hero layout.';
    4: Result := 'Canvas primitives: gradient, ellipse, glass panel, variables, paragraph, pill.';
    5: Result := 'exportall writes png/png24/webp/webplossy/jpg/bmp/bmp24/gif/tga.';
    6: Result := 'Transparent badge with star and text for game HUD or stickers.';
  else
    Result := '';
  end;
end;

// ---------------------------------------------------------------------------
// TImMCPCore
// ---------------------------------------------------------------------------

constructor TImMCPCore.Create(const AServerName, AWorkspace: string);
begin
  inherited Create;
  if Trim(AServerName) = '' then
      FServerName := C_IMLANG_MCP_SERVER_DEFAULT
  else
      FServerName := Trim(AServerName);
  if Trim(AWorkspace) = '' then
      FWorkspace := GetCurrentDir
  else
      FWorkspace := ExpandFileName(Trim(AWorkspace));
  FToolCallCount := 0;
  FLastError := '';
end;

function TImMCPCore.ResolvePath(const APath: string): string;
var
  P: string;
begin
  P := Trim(APath);
  if P = '' then
      P := '.';
  if not ((Length(P) >= 2) and (P[2] = ':')) and (P[1] <> '\') and (P[1] <> '/') then
      P := IncludeTrailingPathDelimiter(FWorkspace) + P;
  Result := ExpandFileName(P);
end;

function TImMCPCore.MakeError(const AIdJson: string; ACode: Integer; const AMsg: string): string;
begin
  Result := '{"jsonrpc":"2.0","id":' + AIdJson + ',"error":{"code":' +
    IntToStr(ACode) + ',"message":' + JsonQuote(AMsg) + '}}';
end;

function TImMCPCore.MakeResult(const AIdJson, AResult: string): string;
begin
  Result := '{"jsonrpc":"2.0","id":' + AIdJson + ',"result":' + AResult + '}';
end;

function TImMCPCore.ResultEnvelope(const AText: string; AIsError: Boolean): string;
begin
  Result := '{"content":[{"type":"text","text":' + JsonQuote(AText) + '}],"isError":' +
    BoolToStr(AIsError, 'true', 'false') + '}';
end;

function ImMCPFormatIsValid(const S: string): Boolean;
var
  T, L: string;
begin
  Result := True;
  T := Trim(S);
  if T = '' then Exit;
  T := ImExportNormalizeFormat(T);
  L := ',' + LowerCase(StringReplace(ImExportFormatList, ' ', '', [rfReplaceAll])) + ',';
  Result := Pos(',' + LowerCase(T) + ',', L) > 0;
end;

function TImMCPCore.RunOptionsFor(Args: TShellJson; const DefaultOut: string): TImRunOptions;
var
  S: string;
  W, H, Q: Integer;
begin
  Result := ImDefaultOptions;
  Result.OutputFile := DefaultOut;
  S := Trim(Args.GetString('output_dir', ''));
  if S <> '' then
      Result.OutputDir := ResolvePath(S)
  else
      Result.OutputDir := FWorkspace;
  S := Trim(Args.GetString('theme', ''));
  if S <> '' then
      Result.Theme := S;
  S := Trim(Args.GetString('font_file', ''));
  if S <> '' then
      Result.FontFile := ResolvePath(S);
  S := Trim(Args.GetString('font_dir', ''));
  if S <> '' then
      Result.FontDir := ResolvePath(S);
  W := Integer(Args.GetInt('width', 0));
  H := Integer(Args.GetInt('height', 0));
  if (W > 0) and (H > 0) then
    begin
      Result.Width := W;
      Result.Height := H;
    end;
  S := ImExportNormalizeFormat(Args.GetString('format', ''));
  if S <> '' then
      Result.OutputFormat := S;
  Q := Integer(Args.GetInt('quality', 92));
  if (Q < 1) or (Q > 100) then
      Q := 92;
  Result.Quality := Q;
  S := Trim(Args.GetString('matte', ''));
  if S <> '' then
      Result.Matte := ImMCPColor(S, ImRGBA(255, 255, 255, 255));
end;

function TImMCPCore.RunAndReport(const Src: string; const Opt: TImRunOptions): string;
var
  R: TImRunResult;
  Root, Arr, Item, DiagArr: TShellJson;
  I: Integer;
  P: string;
  Sz: Int64;
begin
  R := ImRunScript(Src, Opt);
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := R.Ok;
    Root.AddObjectItem('statements', jkNumber).NumVal := R.StmtCount;
    Arr := Root.AddObjectItem('outputs', jkArray);
    for I := 0 to High(R.Outputs) do
      begin
        P := R.Outputs[I];
        Sz := ImMCPFileSize(P);
        Item := Arr.AddArrayItem(jkObject);
        Item.AddObjectItem('path', jkString).StrVal := P;
        Item.AddObjectItem('bytes', jkNumber).NumVal := Sz;
        Item.AddObjectItem('file', jkString).StrVal := ExtractFileName(P);
      end;
    DiagArr := Root.AddObjectItem('diagnostics', jkArray);
    for I := 0 to High(R.Diags) do
      begin
        Item := DiagArr.AddArrayItem(jkObject);
        Item.AddObjectItem('line', jkNumber).NumVal := R.Diags[I].Line;
        Item.AddObjectItem('col', jkNumber).NumVal := R.Diags[I].Col;
        Item.AddObjectItem('fatal', jkBool).BoolVal := R.Diags[I].Fatal;
        Item.AddObjectItem('message', jkString).StrVal := R.Diags[I].Msg;
      end;
    Root.AddObjectItem('output_count', jkNumber).NumVal := Length(R.Outputs);
    Root.AddObjectItem('diag_count', jkNumber).NumVal := Length(R.Diags);
    Result := Root.AsJson;
  finally
    Root.Free;
  end;
end;

function ToolToJson(const AName, ADesc, ASchema: string): string;
begin
  Result := '{"name":' + JsonQuote(AName) + ',"description":' + JsonQuote(ADesc) +
    ',"inputSchema":' + ASchema + '}';
end;

function TImMCPCore.ToolDefinitions: string;
const
  S_NOARGS = '{"type":"object","properties":{},"additionalProperties":false}';
  S_RENDER =
    '{"type":"object","properties":{' +
    '"script":{"type":"string","description":"Full Z.ImLang script source (inline)."},' +
    '"script_file":{"type":"string","description":"Path to a .ims script file; relative paths resolve against workspace."},' +
    '"font_dir":{"type":"string","description":"Candidate font folder containing .zFont files built by Z-FontStudio. Scripts select fonts by family or alias via font name=/file= and text font=."},' +
    '"font_file":{"type":"string","description":"Default .zFont file loaded for the whole render."},' +
    '"output_file":{"type":"string","description":"Auto-save path for a canvas script that has no out/save statement."},' +
    '"output_dir":{"type":"string","description":"Working folder for relative outputs; defaults to the MCP workspace."},' +
    '"format":{"type":"string","description":"Output format: png, png24, webp, webplossy, jpg, bmp, bmp24, gif, tga."},' +
    '"quality":{"type":"integer","description":"Quality 1-100 for lossy jpg/webplossy.","minimum":1,"maximum":100},' +
    '"matte":{"type":"string","description":"Matte color for formats without alpha, e.g. #ffffff."},' +
    '"theme":{"type":"string","description":"Default palette name (136 palettes; see imlang_list_palettes)."},' +
    '"width":{"type":"integer","description":"Default canvas width."},' +
    '"height":{"type":"integer","description":"Default canvas height."}' +
    '},"additionalProperties":false}';
  S_CARD =
    '{"type":"object","properties":{' +
    '"template":{"type":"string","description":"Scene template preset name from imlang_list_templates (e.g. kpi-dashboard-fhd, keynote-1080, story-cover, slide-720). Sets style, default width/height and recommended theme. Takes precedence over style when both are given."},' +
    '"style":{"type":"string","description":"Card style or template name, default hero. See imlang_list_styles and imlang_list_templates."},' +
    '"title":{"type":"string"},' +
    '"subtitle":{"type":"string"},' +
    '"body":{"type":"string","description":"Body text; lines starting with - become bullets."},' +
    '"tag":{"type":"string"},"author":{"type":"string"},"date":{"type":"string"},' +
    '"footer":{"type":"string"},"number":{"type":"string"},"quote":{"type":"string"},' +
    '"image":{"type":"string","description":"Cover image path."},"image2":{"type":"string","description":"Second image path for before/after and split templates."},"avatar":{"type":"string","description":"Avatar image path."},' +
    '"theme":{"type":"string","description":"Palette name. See imlang_list_palettes."},' +
    '"font":{"type":"string","description":"Font candidate family or alias from font_dir for card text."},' +
    '"font_dir":{"type":"string","description":"Candidate folder with .zFont files."},' +
    '"font_file":{"type":"string","description":"Direct .zFont file for card text."},' +
    '"width":{"type":"integer"},"height":{"type":"integer"},' +
    '"output_file":{"type":"string","description":"Output path; extension selects default format."},' +
    '"format":{"type":"string","description":"Explicit export format."},' +
    '"quality":{"type":"integer","minimum":1,"maximum":100},' +
    '"matte":{"type":"string","description":"Matte color for non-alpha formats."}' +
    '},"required":["title"],"additionalProperties":false}';
  S_PACK =
    '{"type":"object","properties":{' +
    '"items":{"type":"array","description":"Card item objects with style,title,subtitle,body,tag,author,date,footer,number,quote,image,avatar.",' +
    '"items":{"type":"object"}},' +
    '"output_dir":{"type":"string","description":"Leave folder for the pack."},' +
    '"dir":{"type":"string","description":"Pack subfolder relative to output_dir; default imlang_pack."},' +
    '"prefix":{"type":"string","description":"Filename prefix, default card_."},' +
    '"theme":{"type":"string"},"author":{"type":"string"},"tag":{"type":"string"},' +
    '"font":{"type":"string","description":"Font candidate family or alias for all cards in the pack."},' +
    '"font_dir":{"type":"string","description":"Candidate folder with .zFont files."},' +
    '"font_file":{"type":"string","description":"Direct .zFont file for all cards."},' +
    '"width":{"type":"integer"},"height":{"type":"integer"}' +
    '},"required":["items"],"additionalProperties":false}';
  S_FUSE =
    '{"type":"object","properties":{' +
    '"images":{"type":"array","items":{"type":"string"},"description":"Two or more image paths to fuse."},' +
    '"output_file":{"type":"string","description":"Output image path."},' +
    '"layout":{"type":"string","description":"grid,row,column,hero,mosaic,overlay. Default grid."},' +
    '"width":{"type":"integer"},"height":{"type":"integer"},"cols":{"type":"integer"},' +
    '"gap":{"type":"number"},"pad":{"type":"number"},"radius":{"type":"number"},' +
    '"fit":{"type":"string","description":"cover,contain,stretch."},' +
    '"bg":{"type":"string"},"theme":{"type":"string"},"opacity":{"type":"number"},' +
    '"mix":{"type":"number","description":"Overlay mix 0..1."},' +
    '"blend":{"type":"string","description":"normal,multiply,screen,overlay,softlight,plus,darken,lighten,difference."},' +
    '"format":{"type":"string"},"quality":{"type":"integer","minimum":1,"maximum":100},"matte":{"type":"string"}' +
    '},"required":["images","output_file"],"additionalProperties":false}';
  S_EXAMPLE =
    '{"type":"object","properties":{"name":{"type":"string","description":"Example name from imlang_list_examples."}},' +
    '"required":["name"],"additionalProperties":false}';
  S_REF =
    '{"type":"object","properties":{"mode":{"type":"string","enum":["cheatsheet","full"],"description":"Default cheatsheet."}},' +
    '"additionalProperties":false}';
  S_AUTO =
    '{"type":"object","properties":{' +
    '"data_path":{"type":"string","description":"Folder or file path to profile (images, markdown, txt, csv, json, yaml...)."},' +
    '"text":{"type":"string","description":"Inline text/data alternative to data_path."},' +
    '"intent":{"type":"string","description":"Optional intent keywords, e.g. quarterly report dashboard, product poster 1080, vertical story cover."},' +
    '"top":{"type":"integer","description":"Number of candidate templates to return, 1-10, default 3."},' +
    '"theme":{"type":"string","description":"Optional palette override for the selected template."},' +
    '"output_file":{"type":"string","description":"Optional rendered PNG path, relative to workspace; its folder/name also sets the script path."},' +
    '"script_file":{"type":"string","description":"Optional generated .ims path; default auto_match.ims in workspace."},' +
    '"render":{"type":"boolean","description":"Render preview after writing script; default true."}' +
    '},"additionalProperties":false}';
  S_SD_STATS = '{"type":"object","properties":{},"additionalProperties":false}';
  S_SD_GEN =
    '{"type":"object","properties":{' +
    '"prompt":{"type":"string","description":"Positive diffusion prompt."},' +
    '"negative_prompt":{"type":"string","description":"Negative prompt."},' +
    '"model":{"type":"string","description":"zSD model package id, e.g. sd-turbo, sd15."},' +
    '"width":{"type":"integer","description":"Image width, multiple of 64 recommended."},' +
    '"height":{"type":"integer","description":"Image height."},' +
    '"steps":{"type":"integer","description":"Sampling steps; 0 uses model default."},' +
    '"cfg_scale":{"type":"number","description":"CFG scale; 0 uses model default."},' +
    '"seed":{"type":"integer","description":"Seed; -1 random."},' +
    '"timeout_seconds":{"type":"integer","description":"Job timeout, default 300."},' +
    '"output_file":{"type":"string","description":"Output PNG path; relative to workspace."}' +
    '},"required":["prompt","output_file"],"additionalProperties":false}';
  S_AI_COMPOSE =
    '{"type":"object","properties":{' +
    '"prompt":{"type":"string","description":"Natural-language description of the image/card/scene to build."},' +
    '"template":{"type":"string","description":"Optional scene template name to force."},' +
    '"theme":{"type":"string","description":"Optional palette/theme hint."},' +
    '"width":{"type":"integer"},"height":{"type":"integer"},' +
    '"output_file":{"type":"string","description":"Final rendered image path when render=true."},' +
    '"script_file":{"type":"string","description":"Where to save the generated .ims script; default ai_compose.ims in workspace."},' +
    '"render":{"type":"boolean","description":"Render after composing; default true."},' +
    '"endpoint":{"type":"string","description":"Optional OpenAI-compatible base URL override."},' +
    '"model":{"type":"string","description":"Optional LLM model override."},' +
    '"max_tokens":{"type":"integer","description":"LLM max tokens, default 1600."}' +
    '},"required":["prompt"],"additionalProperties":false}';
begin
  Result := '[' +
    ToolToJson('imlang_capabilities',
      'Report Z.ImLang MCP version, supported export formats, card styles, palettes, fusion layouts and workspace.', S_NOARGS) + ',' +
    ToolToJson('imlang_render',
      'Run a full Z.ImLang script (inline script or script_file). Supports canvas, shapes, text, card, pack, fuse, export, exportall, Alpha, candidate fonts (font_dir/file/name), arrows/connectors, callouts, HUD, image layers, blend modes, plus v1.14 graph primitives: diagram (flow/structure/architecture/org/swimlane/economic/logic with node shapes and edges), blueprint (rooms/walls/doors/windows/dimensions), kline (OHLCV candles + volume + MA) and chart (line/area/bar/stacked/hbar/pie/donut/radar/scatter).', S_RENDER) + ',' +
    ToolToJson('imlang_render_card',
      'Render one styled card or scene template (v1.14: 109 styles + 2225 templates, 136 palettes, 70 industries, 720p/1080p/2K/4K/portrait presets) from structured fields (template or style, title, subtitle, body, images, theme, font, output format). No DSL syntax needed.', S_CARD) + ',' +
    ToolToJson('imlang_render_pack',
      'Render a card pack: one item object per card, numbered outputs written into a folder.', S_PACK) + ',' +
    ToolToJson('imlang_fuse_images',
      'Fuse multiple existing images into one collage using grid/row/column/hero/mosaic/overlay layouts, optional blend and mix.', S_FUSE) + ',' +
    ToolToJson('imlang_list_styles', 'List all built-in card style names.', S_NOARGS) + ',' +
    ToolToJson('imlang_list_palettes', 'List all built-in palette names.', S_NOARGS) + ',' +
    ToolToJson('imlang_list_templates', 'List all built-in scene template presets with style, default width/height, theme, scene category and industry code.', S_NOARGS) + ',' +
    ToolToJson('imlang_list_industries', 'List the 70 built-in industry verticals with Chinese names and Chinese/English keyword aliases used by auto-match.', S_NOARGS) + ',' +
    ToolToJson('imlang_list_examples', 'List bundled runnable example scripts with names and descriptions.', S_NOARGS) + ',' +
    ToolToJson('imlang_get_example', 'Get the source of a bundled runnable example script.', S_EXAMPLE) + ',' +
    ToolToJson('imlang_language_reference',
      'Return the one-screen cheat sheet or the full Z.ImLang language reference.', S_REF) + ',' +
    ToolToJson('imlang_sd_status',
      'Check the local zSD Studio (stable-diffusion.cpp) HTTP service at Z_SD_API_URL or http://127.0.0.1:8795/health.', S_SD_STATS) + ',' +
    ToolToJson('imlang_sd_generate',
      'Generate one image with local zSD Studio diffusion and save it to output_file. Use this for photos/illustrations/backgrounds, then embed with imlang_render or imlang_render_card image fields.', S_SD_GEN) + ',' +
    ToolToJson('imlang_ai_compose',
      'Use the local OpenAI-compatible LLM to turn a natural-language request into a Z.ImLang script, save the .ims file, and optionally render it (scripts may call sd_image for diffusion images and sd_image will call zSD Studio).', S_AI_COMPOSE) + ',' +
    ToolToJson('imlang_auto_compose',
      'Auto-match data to a template: profile a folder, file, or inline text (title, body, images, metrics, tables, intent keywords), score all 2225 templates (including 420 industry templates), infer industry keywords from data content, fill the winning slots, write a portable .ims script and optionally render the preview. No LLM required.', S_AUTO) +
    ']';
end;


function TImMCPCore.ToolCapabilities(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, Arr, Item: TShellJson;
  I: Integer;
  L: TImStringArray;
begin
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Root.AddObjectItem('name', jkString).StrVal := FServerName;
    Root.AddObjectItem('version', jkString).StrVal := C_IMLANG_MCP_VERSION;
    Root.AddObjectItem('language_version', jkString).StrVal := ImLangVersion;
    Root.AddObjectItem('protocol', jkString).StrVal := C_IMLANG_MCP_PROTOCOL_DEFAULT;
    Root.AddObjectItem('workspace', jkString).StrVal := FWorkspace;
    Arr := Root.AddObjectItem('formats', jkArray);
    L := ImSplit(ImExportFormatList, ',');
    for I := 0 to High(L) do
      if Trim(L[I]) <> '' then
          Arr.AddArrayItem(jkString).StrVal := Trim(L[I]);
    Arr := Root.AddObjectItem('styles', jkArray);
    for I := 0 to ImCardStyleCount - 1 do
        Arr.AddArrayItem(jkString).StrVal := ImCardStyleName(I);
    Root.AddObjectItem('style_count', jkNumber).NumVal := ImCardStyleCount;
    Arr := Root.AddObjectItem('templates', jkArray);
    for I := 0 to ImTemplateCount - 1 do
        Arr.AddArrayItem(jkString).StrVal := ImTemplateName(I);
    Root.AddObjectItem('template_count', jkNumber).NumVal := ImTemplateCount;
    Root.AddObjectItem('industry_count', jkNumber).NumVal := ImIndustryCount;
    Arr := Root.AddObjectItem('palettes', jkArray);
    L := ImSplit(ImPaletteNames, ',');
    for I := 0 to High(L) do
      if Trim(L[I]) <> '' then
          Arr.AddArrayItem(jkString).StrVal := Trim(L[I]);
    Arr := Root.AddObjectItem('fusion_layouts', jkArray);
    Arr.AddArrayItem(jkString).StrVal := 'grid';
    Arr.AddArrayItem(jkString).StrVal := 'row';
    Arr.AddArrayItem(jkString).StrVal := 'column';
    Arr.AddArrayItem(jkString).StrVal := 'hero';
    Arr.AddArrayItem(jkString).StrVal := 'mosaic';
    Arr.AddArrayItem(jkString).StrVal := 'overlay';
    Arr := Root.AddObjectItem('alpha_formats', jkArray);
    Arr.AddArrayItem(jkString).StrVal := 'png';
    Arr.AddArrayItem(jkString).StrVal := 'webp';
    Arr.AddArrayItem(jkString).StrVal := 'webplossy';
    Arr.AddArrayItem(jkString).StrVal := 'bmp';
    Arr.AddArrayItem(jkString).StrVal := 'gif';
    Arr.AddArrayItem(jkString).StrVal := 'tga';
    Arr := Root.AddObjectItem('scene_primitives', jkArray);
    for I := 0 to High(ScenePrimitives) do
        Arr.AddArrayItem(jkString).StrVal := ScenePrimitives[I];
    Root.AddObjectItem('palette_count', jkNumber).NumVal := Length(ImSplit(ImPaletteNames, ','));
    Root.AddObjectItem('font_system', jkString).StrVal := 'Z-FontStudio .zFont candidates; use font_dir, font_file, font name=family, text font=';
    Root.AddObjectItem('sd_api', jkString).StrVal := ImSDDefaultBaseUrl;
    Root.AddObjectItem('llm_api', jkString).StrVal := ImLLMDefaultBaseUrl;
    Root.AddObjectItem('ai_chain', jkString).StrVal := 'LLM -> Z.ImLang script -> sd_image (zSD Studio) + layout -> final image';
    Root.AddObjectItem('tool_count', jkNumber).NumVal := C_IMLANG_MCP_TOOL_COUNT;
    Root.AddObjectItem('max_http_body', jkNumber).NumVal := C_IMLANG_MCP_MAX_BODY;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolRender(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Src, ScriptFile, OutFile, Ext: string;
  Opt: TImRunOptions;
  SL: TStringList;
  P: string;
begin
  Src := Args.GetString('script', '');
  ScriptFile := Trim(Args.GetString('script_file', ''));
  OutFile := Trim(Args.GetString('output_file', ''));
  if (Trim(Src) = '') and (ScriptFile = '') then
    begin
      AText := '{"ok":false,"error":"imlang_render requires script or script_file"}';
      AIsError := True;
      Exit(False);
    end;
  if not ImMCPFormatIsValid(Args.GetString('format', '')) then
    begin
      AText := '{"ok":false,"error":"unsupported format","format":' +
        JsonQuote(Args.GetString('format', '')) + '}';
      AIsError := True;
      Exit(False);
    end;
  Opt := RunOptionsFor(Args, '');
  if OutFile <> '' then
    begin
      OutFile := ResolvePath(OutFile);
      Ext := ImExportNormalizeFormat(Opt.OutputFormat);
      if Ext <> '' then
        begin
          if (ExtractFileExt(OutFile) = '') then
              OutFile := OutFile + '.' + Ext
          else if LowerCase(ExtractFileExt(OutFile)) <> LowerCase('.' + Ext) then
              OutFile := ChangeFileExt(OutFile, '.' + Ext);
        end;
      Opt.OutputFile := OutFile;
    end
  else if (ScriptFile = '') and (Opt.OutputFormat <> '') then
      Opt.OutputFile := IncludeTrailingPathDelimiter(Opt.OutputDir) + 'imlang_render.' + Opt.OutputFormat;
  if ScriptFile <> '' then
    begin
      P := ResolvePath(ScriptFile);
      if not FileExists(P) then
        begin
          AText := '{"ok":false,"error":"script_file not found","path":' + JsonQuote(P) + '}';
          AIsError := True;
          Exit(False);
        end;
      if (Opt.OutputDir = '') or (Trim(Args.GetString('output_dir', '')) = '') then
          Opt.OutputDir := ExtractFileDir(P);
      SL := TStringList.Create;
      try
        {$IFDEF FPC}
        SL.LoadFromFile(P);
{$ELSE}
        SL.LoadFromFile(P, TEncoding.UTF8);
{$ENDIF}
        Src := SL.Text;
      finally
        SL.Free;
      end;
    end;
  AText := RunAndReport(Src, Opt);
  AIsError := Pos('"ok":false', AText) > 0;
  Result := not AIsError;
end;

procedure ImMCPAddCardField(var S: string; const Key, Val: string; Quoted: Boolean = True);
begin
  if Trim(Val) = '' then
      Exit;
  if Quoted then
      S := S + ' ' + Key + '=' + ImMCPArg(Val)
  else
      S := S + ' ' + Key + '=' + Val;
end;

function TImMCPCore.ToolRenderCard(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  S, Style, CanonStyle, DefTheme, OutFile, Ext, V: string;
  Opt: TImRunOptions;
  W, H, DefW, DefH: Integer;
begin
  Style := LowerCase(Trim(Args.GetString('template', '')));
  if Style = '' then
      Style := LowerCase(Trim(Args.GetString('style', 'hero')));
  if Style = '' then
      Style := 'hero';
  if not ImResolveCardKind(Style, CanonStyle, DefW, DefH, DefTheme) then
    begin
      AText := '{"ok":false,"error":"unknown card style or template","style":' + JsonQuote(Style) + '}';
      AIsError := True;
      Exit(False);
    end;
  if not ImMCPFormatIsValid(Args.GetString('format', '')) then
    begin
      AText := '{"ok":false,"error":"unsupported format","format":' +
        JsonQuote(Args.GetString('format', '')) + '}';
      AIsError := True;
      Exit(False);
    end;
  Opt := RunOptionsFor(Args, '');
  OutFile := Trim(Args.GetString('output_file', ''));
  if OutFile = '' then
    begin
      if ImCanonStyle(Style) <> '' then
          OutFile := 'card_' + ImCanonStyle(Style) + '.png'
      else
          OutFile := 'card_' + LowerCase(Style) + '.png';
    end
  else
      OutFile := ResolvePath(OutFile);
  Ext := ImExportNormalizeFormat(Opt.OutputFormat);
  if Ext <> '' then
    begin
      if ExtractFileExt(OutFile) = '' then
          OutFile := OutFile + '.' + Ext
      else
          OutFile := ChangeFileExt(OutFile, '.' + Ext);
    end;
  S := 'card style=' + Style;
  ImMCPAddCardField(S, 'title', Args.GetString('title', ''));
  ImMCPAddCardField(S, 'subtitle', Args.GetString('subtitle', ''));
  ImMCPAddCardField(S, 'body', Args.GetString('body', ''));
  ImMCPAddCardField(S, 'tag', Args.GetString('tag', ''));
  ImMCPAddCardField(S, 'author', Args.GetString('author', ''));
  ImMCPAddCardField(S, 'date', Args.GetString('date', ''));
  ImMCPAddCardField(S, 'footer', Args.GetString('footer', ''));
  ImMCPAddCardField(S, 'number', Args.GetString('number', ''));
  ImMCPAddCardField(S, 'quote', Args.GetString('quote', ''));
  V := Trim(Args.GetString('image', ''));
  if V <> '' then
      ImMCPAddCardField(S, 'image', ResolvePath(V));
  V := Trim(Args.GetString('image2', ''));
  if V <> '' then
      ImMCPAddCardField(S, 'image2', ResolvePath(V));
  V := Trim(Args.GetString('avatar', ''));
  if V <> '' then
      ImMCPAddCardField(S, 'avatar', ResolvePath(V));
  ImMCPAddCardField(S, 'theme', Args.GetString('theme', ''));
  ImMCPAddCardField(S, 'font', Args.GetString('font', ''));
  W := Integer(Args.GetInt('width', 0));
  H := Integer(Args.GetInt('height', 0));
  if W > 0 then
      S := S + ' w=' + IntToStr(W);
  if H > 0 then
      S := S + ' h=' + IntToStr(H);
  if Opt.OutputFormat <> '' then
      ImMCPAddCardField(S, 'format', Opt.OutputFormat, False);
  if Args.Has('quality') then
      S := S + ' quality=' + IntToStr(Opt.Quality);
  if Trim(Args.GetString('matte', '')) <> '' then
      ImMCPAddCardField(S, 'matte', Trim(Args.GetString('matte', '')));
  S := S + ' out=' + ImMCPArg(OutFile);
  AText := RunAndReport(S, Opt);
  AIsError := Pos('"ok":false', AText) > 0;
  Result := not AIsError;
end;

function TImMCPCore.ToolRenderPack(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Opt: TImRunOptions;
  Items, Obj: TShellJson;
  S, Dir, Prefix, V: string;
  I, W, H: Integer;
begin
  Items := Args.Find('items');
  if (Items = nil) or (Items.Kind <> jkArray) or (Items.Values.Count = 0) then
    begin
      AText := '{"ok":false,"error":"imlang_render_pack requires a non-empty items array"}';
      AIsError := True;
      Exit(False);
    end;
  Opt := RunOptionsFor(Args, '');
  Dir := Trim(Args.GetString('dir', 'imlang_pack'));
  if Dir = '' then
      Dir := 'imlang_pack';
  Prefix := Trim(Args.GetString('prefix', 'card_'));
  if Prefix = '' then
      Prefix := 'card_';
  S := 'pack dir=' + ImMCPArg(Dir) + ' prefix=' + ImMCPArg(Prefix);
  V := Trim(Args.GetString('font', ''));
  if V <> '' then
      S := 'font name=' + ImMCPArg(V) + #10 + S;
  ImMCPAddCardField(S, 'theme', Args.GetString('theme', ''));
  ImMCPAddCardField(S, 'author', Args.GetString('author', ''));
  ImMCPAddCardField(S, 'tag', Args.GetString('tag', ''));
  W := Integer(Args.GetInt('width', 0));
  H := Integer(Args.GetInt('height', 0));
  if W > 0 then
      S := S + ' w=' + IntToStr(W);
  if H > 0 then
      S := S + ' h=' + IntToStr(H);
  for I := 0 to Items.Values.Count - 1 do
    begin
      Obj := TShellJson(Items.Values[I]);
      if Obj.Kind <> jkObject then
        begin
          AText := '{"ok":false,"error":"pack items must be objects","index":' + IntToStr(I) + '}';
          AIsError := True;
          Exit(False);
        end;
      S := S + #10 + 'item style=' + LowerCase(Trim(Obj.GetString('style', 'hero')));
      ImMCPAddCardField(S, 'title', Obj.GetString('title', ''));
      ImMCPAddCardField(S, 'subtitle', Obj.GetString('subtitle', ''));
      ImMCPAddCardField(S, 'body', Obj.GetString('body', ''));
      ImMCPAddCardField(S, 'tag', Obj.GetString('tag', ''));
      ImMCPAddCardField(S, 'author', Obj.GetString('author', ''));
      ImMCPAddCardField(S, 'date', Obj.GetString('date', ''));
      ImMCPAddCardField(S, 'footer', Obj.GetString('footer', ''));
      ImMCPAddCardField(S, 'number', Obj.GetString('number', ''));
      ImMCPAddCardField(S, 'quote', Obj.GetString('quote', ''));
      ImMCPAddCardField(S, 'theme', Obj.GetString('theme', ''));
      V := Trim(Obj.GetString('image', ''));
      if V <> '' then
          ImMCPAddCardField(S, 'image', ResolvePath(V));
      V := Trim(Obj.GetString('avatar', ''));
      if V <> '' then
          ImMCPAddCardField(S, 'avatar', ResolvePath(V));
    end;
  S := S + #10 + 'endpack';
  AText := RunAndReport(S, Opt);
  AIsError := Pos('"ok":false', AText) > 0;
  Result := not AIsError;
end;

function TImMCPCore.ToolFuseImages(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Opt: TImRunOptions;
  ImgsNode, It: TShellJson;
  S, OutFile, ListS, V, Ext: string;
  I, W, H, Cols: Integer;
  Q: Double;
begin
  ImgsNode := Args.Find('images');
  if ImgsNode = nil then
    begin
      AText := '{"ok":false,"error":"imlang_fuse_images requires images"}';
      AIsError := True;
      Exit(False);
    end;
  ListS := '';
  if ImgsNode.Kind = jkArray then
    begin
      for I := 0 to ImgsNode.Values.Count - 1 do
        begin
          It := TShellJson(ImgsNode.Values[I]);
          if It.Kind = jkString then
            begin
              if ListS <> '' then
                  ListS := ListS + ',';
              ListS := ListS + ResolvePath(It.StrVal);
            end;
        end;
    end
  else if ImgsNode.Kind = jkString then
    begin
      V := ImgsNode.StrVal;
      { split on comma / newline / pipe, resolve each path }
      It := nil;
      ListS := '';
      while V <> '' do
        begin
          I := 1;
          while (I <= Length(V)) and (V[I] <> ',') and (V[I] <> #10) and (V[I] <> #13) and (V[I] <> '|') do
              Inc(I);
          if I > 1 then
            begin
              if ListS <> '' then
                  ListS := ListS + ',';
              ListS := ListS + ResolvePath(Trim(Copy(V, 1, I - 1)));
            end;
          if I <= Length(V) then
              Delete(V, 1, I)
          else
              V := '';
        end;
    end;
  if ListS = '' then
    begin
      AText := '{"ok":false,"error":"imlang_fuse_images: no valid image paths"}';
      AIsError := True;
      Exit(False);
    end;
  if not ImMCPFormatIsValid(Args.GetString('format', '')) then
    begin
      AText := '{"ok":false,"error":"unsupported format","format":' +
        JsonQuote(Args.GetString('format', '')) + '}';
      AIsError := True;
      Exit(False);
    end;
  Opt := RunOptionsFor(Args, '');
  OutFile := Trim(Args.GetString('output_file', ''));
  if OutFile = '' then
      OutFile := 'fused.png'
  else
      OutFile := ResolvePath(OutFile);
  Ext := ImExportNormalizeFormat(Opt.OutputFormat);
  if Ext <> '' then
    begin
      if ExtractFileExt(OutFile) = '' then
          OutFile := OutFile + '.' + Ext
      else
          OutFile := ChangeFileExt(OutFile, '.' + Ext);
    end;
  S := 'fuse images=' + ImMCPArg(ListS) + ' out=' + ImMCPArg(OutFile);
  ImMCPAddCardField(S, 'layout', LowerCase(Trim(Args.GetString('layout', 'grid'))), False);
  W := Integer(Args.GetInt('width', 0));
  H := Integer(Args.GetInt('height', 0));
  if W > 0 then
      S := S + ' w=' + IntToStr(W);
  if H > 0 then
      S := S + ' h=' + IntToStr(H);
  Cols := Integer(Args.GetInt('cols', 0));
  if Cols > 0 then
      S := S + ' cols=' + IntToStr(Cols);
  if Args.Has('gap') then
      S := S + ' gap=' + FloatToStr(Args.Find('gap').NumVal);
  if Args.Has('pad') then
      S := S + ' pad=' + FloatToStr(Args.Find('pad').NumVal);
  if Args.Has('radius') then
      S := S + ' radius=' + FloatToStr(Args.Find('radius').NumVal);
  if Args.Has('opacity') then
      S := S + ' opacity=' + FloatToStr(Args.Find('opacity').NumVal);
  if Args.Has('mix') then
      S := S + ' mix=' + FloatToStr(Args.Find('mix').NumVal);
  ImMCPAddCardField(S, 'fit', LowerCase(Trim(Args.GetString('fit', ''))), False);
  ImMCPAddCardField(S, 'bg', Trim(Args.GetString('bg', '')));
  ImMCPAddCardField(S, 'theme', Trim(Args.GetString('theme', '')));
  ImMCPAddCardField(S, 'blend', LowerCase(Trim(Args.GetString('blend', ''))), False);
  if Opt.OutputFormat <> '' then
      ImMCPAddCardField(S, 'format', Opt.OutputFormat, False);
  if Args.Has('quality') then
      S := S + ' quality=' + IntToStr(Opt.Quality);
  if Trim(Args.GetString('matte', '')) <> '' then
      ImMCPAddCardField(S, 'matte', Trim(Args.GetString('matte', '')));
  Q := 0;
  if Q > 0 then ;
  AText := RunAndReport(S, Opt);
  AIsError := Pos('"ok":false', AText) > 0;
  Result := not AIsError;
end;

function TImMCPCore.ToolListStyles(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, Arr: TShellJson;
  I: Integer;
begin
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Arr := Root.AddObjectItem('styles', jkArray);
    for I := 0 to ImCardStyleCount - 1 do
      begin
        Arr.AddArrayItem(jkString).StrVal := ImCardStyleName(I);
      end;
    Root.AddObjectItem('count', jkNumber).NumVal := ImCardStyleCount;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolListPalettes(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, Arr: TShellJson;
  L: TImStringArray;
  I: Integer;
begin
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Arr := Root.AddObjectItem('palettes', jkArray);
    L := ImSplit(ImPaletteNames, ',');
    for I := 0 to High(L) do
      if Trim(L[I]) <> '' then
          Arr.AddArrayItem(jkString).StrVal := Trim(L[I]);
    Root.AddObjectItem('count', jkNumber).NumVal := Arr.Values.Count;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolListTemplates(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, Arr, Item: TShellJson;
  I: Integer;
begin
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Arr := Root.AddObjectItem('templates', jkArray);
    for I := 0 to ImTemplateCount - 1 do
      begin
        Item := Arr.AddArrayItem(jkObject);
        Item.AddObjectItem('name', jkString).StrVal := ImTemplateName(I);
        Item.AddObjectItem('style', jkString).StrVal := ImTemplateStyle(I);
        Item.AddObjectItem('scene', jkString).StrVal := ImTemplateScene(I);
        Item.AddObjectItem('theme', jkString).StrVal := ImTemplateTheme(I);
        Item.AddObjectItem('width', jkNumber).NumVal := ImTemplateWidth(I);
        Item.AddObjectItem('height', jkNumber).NumVal := ImTemplateHeight(I);
        Item.AddObjectItem('industry', jkString).StrVal := ImTemplateIndustry(I);
      end;
    Root.AddObjectItem('count', jkNumber).NumVal := ImTemplateCount;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolListIndustries(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, Arr, Item, KWArr: TShellJson;
  I, K: Integer;
  R: TImIndustryRec;
  Kws: TImStringArray;
begin
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Arr := Root.AddObjectItem('industries', jkArray);
    for I := 0 to ImIndustryCount - 1 do
      begin
        R := ImIndustryRecAt(I);
        Item := Arr.AddArrayItem(jkObject);
        Item.AddObjectItem('code', jkString).StrVal := R.Code;
        Item.AddObjectItem('name', jkString).StrVal := R.Name;
        KWArr := Item.AddObjectItem('keywords', jkArray);
        Kws := ImSplit(R.Keywords, '|');
        for K := 0 to High(Kws) do
          if Trim(Kws[K]) <> '' then
            KWArr.AddArrayItem(jkString).StrVal := Trim(Kws[K]);
      end;
    Root.AddObjectItem('count', jkNumber).NumVal := ImIndustryCount;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolListExamples(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, Arr, Item: TShellJson;
  I: Integer;
begin
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Arr := Root.AddObjectItem('examples', jkArray);
    for I := 0 to ImMCPExampleCount - 1 do
      begin
        Item := Arr.AddArrayItem(jkObject);
        Item.AddObjectItem('name', jkString).StrVal := ImMCPExampleName(I);
        Item.AddObjectItem('title', jkString).StrVal := ImMCPExampleTitle(I);
        Item.AddObjectItem('description', jkString).StrVal := ImMCPExampleDescription(I);
      end;
    Root.AddObjectItem('count', jkNumber).NumVal := ImMCPExampleCount;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolGetExample(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root: TShellJson;
  Name: string;
  I, Found: Integer;
begin
  Name := LowerCase(Trim(Args.GetString('name', '')));
  Found := -1;
  for I := 0 to ImMCPExampleCount - 1 do
    if LowerCase(ImMCPExampleName(I)) = Name then
      begin
        Found := I;
        Break;
      end;
  Root := JsonObj;
  try
    if Found < 0 then
      begin
        Root.AddObjectItem('ok', jkBool).BoolVal := False;
        Root.AddObjectItem('error', jkString).StrVal := 'unknown example: ' + Name;
        AIsError := True;
        Result := False;
      end
    else
      begin
        Root.AddObjectItem('ok', jkBool).BoolVal := True;
        Root.AddObjectItem('name', jkString).StrVal := ImMCPExampleName(Found);
        Root.AddObjectItem('title', jkString).StrVal := ImMCPExampleTitle(Found);
        Root.AddObjectItem('description', jkString).StrVal := ImMCPExampleDescription(Found);
        Root.AddObjectItem('script', jkString).StrVal := ImMCPExampleSource(Found);
        AIsError := False;
        Result := True;
      end;
    AText := Root.AsJson;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolLanguageReference(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root: TShellJson;
  Mode: string;
begin
  Mode := LowerCase(Trim(Args.GetString('mode', 'cheatsheet')));
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := True;
    Root.AddObjectItem('mode', jkString).StrVal := Mode;
    if Mode = 'full' then
        Root.AddObjectItem('text', jkString).StrVal := ImLanguageReference
    else
        Root.AddObjectItem('text', jkString).StrVal := ImCheatSheet;
    AText := Root.AsJson;
    AIsError := False;
    Result := True;
  finally
    Root.Free;
  end;
end;

function ImExtractCodeSnippet(const S: string): string;
var
  T: string;
  P, Q: Integer;
begin
  T := S;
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
  Result := Trim(T);
end;

procedure ImMCPSaveText(const Path, Text: string);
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

function TImMCPCore.ToolSDStatus(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root: TShellJson;
  Base, Tok, Info, Err: string;
  Ok: Boolean;
begin
  Base := ImSDDefaultBaseUrl;
  Tok := ImSDDefaultToken;
  if Trim(Args.GetString('endpoint', '')) <> '' then
      Base := Trim(Args.GetString('endpoint', ''));
  if Trim(Args.GetString('token', '')) <> '' then
      Tok := Trim(Args.GetString('token', ''));
  Ok := ImSDHealth(Base, Tok, Info, Err);
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := Ok;
    Root.AddObjectItem('endpoint', jkString).StrVal := Base;
    Root.AddObjectItem('info', jkString).StrVal := Info;
    Root.AddObjectItem('error', jkString).StrVal := Err;
    AText := Root.AsJson;
    AIsError := not Ok;
    Result := Ok;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolSDGenerate(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root: TShellJson;
  Req: TImSDRequest;
  Res: TImSDResult;
  OutF: string;
  Sz: Int64;
begin
  OutF := Trim(Args.GetString('output_file', ''));
  if OutF = '' then OutF := 'sd_generated.png';
  OutF := ResolvePath(OutF);
  if ExtractFileExt(OutF) = '' then OutF := OutF + '.png';
  Req := ImSDRequestInit;
  Req.Prompt := Args.GetString('prompt', '');
  Req.NegativePrompt := Args.GetString('negative_prompt', '');
  Req.Model := Trim(Args.GetString('model', 'sd-turbo'));
  if Req.Model = '' then Req.Model := 'sd-turbo';
  Req.Width := Integer(Args.GetInt('width', 512));
  Req.Height := Integer(Args.GetInt('height', 512));
  Req.Steps := Integer(Args.GetInt('steps', 0));
  Req.CfgScale := Args.GetInt('cfg_scale', 0);
  Req.Seed := Args.GetInt('seed', -1);
  Req.TimeoutSec := Integer(Args.GetInt('timeout_seconds', 300));
  Req.OutputFile := OutF;
  if Trim(Args.GetString('endpoint', '')) <> '' then
      Req.BaseUrl := Trim(Args.GetString('endpoint', ''));
  if Trim(Args.GetString('token', '')) <> '' then
      Req.Token := Trim(Args.GetString('token', ''));
  ImSDGenerate(Req, Res);
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := Res.Ok;
    Root.AddObjectItem('path', jkString).StrVal := Res.FileName;
    Root.AddObjectItem('file', jkString).StrVal := ExtractFileName(Res.FileName);
    Root.AddObjectItem('job_id', jkString).StrVal := Res.JobId;
    Root.AddObjectItem('width', jkNumber).NumVal := Res.Width;
    Root.AddObjectItem('height', jkNumber).NumVal := Res.Height;
    Root.AddObjectItem('elapsed_ms', jkNumber).NumVal := Res.ElapsedMs;
    Root.AddObjectItem('error', jkString).StrVal := Res.Error;
    Sz := -1;
    if Res.Ok then Sz := ImMCPFileSize(Res.FileName);
    Root.AddObjectItem('bytes', jkNumber).NumVal := Sz;
    AText := Root.AsJson;
    AIsError := not Res.Ok;
    Result := Res.Ok;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ToolAICompose(Args: TShellJson; out AText: string; out AIsError: Boolean): Boolean;
var
  Root, RenderRoot, LlmNode: TShellJson;
  Prompt, Template, Theme, Endpoint, Model, ScriptPath, OutFile, Code, Sys, Err, RenderText: string;
  W, H: Integer;
  Cfg: TImLLMConfig;
  Res: TImLLMResult;
  Opt: TImRunOptions;
  DoRender, RenderOk: Boolean;
begin
  Prompt := Args.GetString('prompt', '');
  Template := Trim(Args.GetString('template', ''));
  Theme := Trim(Args.GetString('theme', ''));
  Endpoint := Trim(Args.GetString('endpoint', ''));
  Model := Trim(Args.GetString('model', ''));
  W := Integer(Args.GetInt('width', 0));
  H := Integer(Args.GetInt('height', 0));
  if W <= 0 then W := 1200;
  if H <= 0 then H := 630;
  ScriptPath := Trim(Args.GetString('script_file', ''));
  if ScriptPath = '' then ScriptPath := 'ai_compose.ims';
  ScriptPath := ResolvePath(ScriptPath);
  if ExtractFileExt(ScriptPath) = '' then ScriptPath := ScriptPath + '.ims';
  DoRender := Args.GetBool('render', True);

  Cfg.BaseUrl := Endpoint;
  Cfg.Model := Model;
  if Cfg.Model = '' then Cfg.Model := SysUtils.GetEnvironmentVariable('Z_IMLANG_LLM_MODEL');
  Cfg.ApiKey := SysUtils.GetEnvironmentVariable('Z_IMLANG_LLM_KEY');
  if Cfg.ApiKey = '' then Cfg.ApiKey := SysUtils.GetEnvironmentVariable('OPENAI_API_KEY');
  Cfg.AutoDiscovered := False;
  if Cfg.BaseUrl = '' then
    begin
      if not ImLLMResolveConfig(Cfg, Err) then
        begin
          AText := '{"ok":false,"error":' + JsonQuote(Err) + '}';
          AIsError := True;
          Exit(False);
        end;
    end
  else if Cfg.Model = '' then
      Cfg.Model := 'local-model';

  Sys := ImComposeSystemPrompt(Template, Theme, W, H);
  if not ImLLMChat(Cfg, Sys, Prompt, Integer(Args.GetInt('max_tokens', 1600)), Res) then
    begin
      AText := '{"ok":false,"error":' + JsonQuote(Res.Error) + ',"endpoint":' +
        JsonQuote(Cfg.BaseUrl) + '}';
      AIsError := True;
      Exit(False);
    end;
  Code := ImExtractCodeSnippet(Res.Text);
  if Trim(Code) = '' then
    begin
      AText := '{"ok":false,"error":"LLM returned empty script","raw":' + JsonQuote(Res.Raw) + '}';
      AIsError := True;
      Exit(False);
    end;
  try
    ImMCPSaveText(ScriptPath, Code);
  except
    on E: Exception do
      begin
        AText := '{"ok":false,"error":' + JsonQuote('cannot write script_file: ' + E.Message) + '}';
        AIsError := True;
        Exit(False);
      end;
  end;

  RenderOk := False;
  RenderText := '';
  if DoRender then
    begin
      Opt := RunOptionsFor(Args, '');
      OutFile := Trim(Args.GetString('output_file', ''));
      if OutFile <> '' then
          Opt.OutputFile := ResolvePath(OutFile);
      RenderText := RunAndReport(Code, Opt);
      RenderOk := Pos('"ok":true', RenderText) > 0;
    end;

  Root := JsonObj;
  RenderRoot := nil;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := (not DoRender) or RenderOk;
    Root.AddObjectItem('script_file', jkString).StrVal := ScriptPath;
    Root.AddObjectItem('script', jkString).StrVal := Code;
    LlmNode := Root.AddObjectItem('llm', jkObject);
    LlmNode.AddObjectItem('endpoint', jkString).StrVal := Res.Endpoint;
    LlmNode.AddObjectItem('model', jkString).StrVal := Res.Model;
    LlmNode.AddObjectItem('elapsed_ms', jkNumber).NumVal := Res.ElapsedMs;
    Root.AddObjectItem('rendered', jkBool).BoolVal := DoRender and RenderOk;
    if DoRender and (RenderText <> '') then
      begin
        if JsonParse(RenderText, RenderRoot, Err) then
          begin
            Root.Keys.Add('render');
            Root.Values.Add(RenderRoot);
            RenderRoot := nil;
          end
        else
            Root.AddObjectItem('render_raw', jkString).StrVal := RenderText;
      end;
    AText := Root.AsJson;
    AIsError := Pos('"ok":false', AText) > 0;
    Result := not AIsError;
  finally
    RenderRoot.Free;
    Root.Free;
  end;
end;

function TImMCPCore.ToolAutoCompose(Args: TShellJson; out AText: string;
  out AIsError: Boolean): Boolean;
var
  DataPath, Text, Intent, Theme, ScriptFile, OutFile, OutDir, OutName: string;
  Top: Integer;
  DoRender, Ok: Boolean;
  Res: TImAutoResult;
  Root, ProfNode, CandArr, Item, SelNode, OutArr, IndArr: TShellJson;
  I: Integer;
begin
  DataPath := Trim(Args.GetString('data_path', ''));
  Text := Args.GetString('text', '');
  Intent := Trim(Args.GetString('intent', ''));
  Theme := Trim(Args.GetString('theme', ''));
  Top := Integer(Args.GetInt('top', 3));
  DoRender := Args.GetBool('render', True);
  ScriptFile := Trim(Args.GetString('script_file', ''));
  OutFile := Trim(Args.GetString('output_file', ''));
  OutDir := FWorkspace;
  OutName := 'auto_match';
  if ScriptFile <> '' then
    begin
      ScriptFile := ResolvePath(ScriptFile);
      if ExtractFileExt(ScriptFile) = '' then ScriptFile := ScriptFile + '.ims';
      OutDir := ExtractFileDir(ScriptFile);
      OutName := ChangeFileExt(ExtractFileName(ScriptFile), '');
    end
  else if OutFile <> '' then
    begin
      OutFile := ResolvePath(OutFile);
      OutDir := ExtractFileDir(OutFile);
      OutName := ChangeFileExt(ExtractFileName(OutFile), '');
    end;

  Ok := ImAutoRun(DataPath, Text, Intent, Theme, OutDir, OutName, Top, DoRender, Res);
  Root := JsonObj;
  try
    Root.AddObjectItem('ok', jkBool).BoolVal := Ok and Res.Ok;
    if Res.Error <> '' then
      Root.AddObjectItem('error', jkString).StrVal := Res.Error;
    Root.AddObjectItem('source_kind', jkString).StrVal := Res.Profile.SourceKind;
    Root.AddObjectItem('source_path', jkString).StrVal := Res.Profile.SourcePath;
    Root.AddObjectItem('summary', jkString).StrVal := Res.Profile.Summary;
    Root.AddObjectItem('industry_line', jkString).StrVal := Res.IndustryLine;
    IndArr := Root.AddObjectItem('industries', jkArray);
    for I := 0 to High(Res.Industries) do
      begin
        Item := IndArr.AddArrayItem(jkObject);
        Item.AddObjectItem('code', jkString).StrVal := Res.Industries[I].Code;
        Item.AddObjectItem('name', jkString).StrVal := Res.Industries[I].Name;
        Item.AddObjectItem('score', jkNumber).NumVal := Res.Industries[I].Score;
        Item.AddObjectItem('matched', jkString).StrVal := Res.Industries[I].Matched;
      end;

    ProfNode := Root.AddObjectItem('profile', jkObject);
    ProfNode.AddObjectItem('title', jkString).StrVal := Res.Profile.Title;
    ProfNode.AddObjectItem('subtitle', jkString).StrVal := Res.Profile.Subtitle;
    ProfNode.AddObjectItem('tag', jkString).StrVal := Res.Profile.Tag;
    ProfNode.AddObjectItem('body', jkString).StrVal := Res.Profile.Body;
    ProfNode.AddObjectItem('number', jkString).StrVal := Res.Profile.Number;
    ProfNode.AddObjectItem('image_count', jkNumber).NumVal := Length(Res.Profile.Images);
    ProfNode.AddObjectItem('text_chars', jkNumber).NumVal := Res.Profile.TextChars;
    ProfNode.AddObjectItem('metric_count', jkNumber).NumVal := Res.Profile.MetricCount;
    ProfNode.AddObjectItem('table_rows', jkNumber).NumVal := Res.Profile.TableRowCount;
    ProfNode.AddObjectItem('bullets', jkNumber).NumVal := Res.Profile.BulletCount;

    CandArr := Root.AddObjectItem('candidates', jkArray);
    for I := 0 to High(Res.Candidates) do
      begin
        Item := CandArr.AddArrayItem(jkObject);
        Item.AddObjectItem('rank', jkNumber).NumVal := I + 1;
        Item.AddObjectItem('template', jkString).StrVal := Res.Candidates[I].Template;
        Item.AddObjectItem('style', jkString).StrVal := Res.Candidates[I].Style;
        Item.AddObjectItem('theme', jkString).StrVal := Res.Candidates[I].Theme;
        Item.AddObjectItem('width', jkNumber).NumVal := Res.Candidates[I].W;
        Item.AddObjectItem('height', jkNumber).NumVal := Res.Candidates[I].H;
        Item.AddObjectItem('score', jkNumber).NumVal := Res.Candidates[I].Score;
        Item.AddObjectItem('reason', jkString).StrVal := Res.Candidates[I].Reason;
        Item.AddObjectItem('selected', jkBool).BoolVal := I = Res.SelectedIndex;
      end;

    SelNode := Root.AddObjectItem('selected', jkObject);
    SelNode.AddObjectItem('template', jkString).StrVal := Res.Selected.Template;
    SelNode.AddObjectItem('style', jkString).StrVal := Res.Selected.Style;
    SelNode.AddObjectItem('theme', jkString).StrVal := Res.Selected.Theme;
    SelNode.AddObjectItem('width', jkNumber).NumVal := Res.Selected.W;
    SelNode.AddObjectItem('height', jkNumber).NumVal := Res.Selected.H;
    SelNode.AddObjectItem('score', jkNumber).NumVal := Res.Selected.Score;
    SelNode.AddObjectItem('reason', jkString).StrVal := Res.Selected.Reason;

    Root.AddObjectItem('script_file', jkString).StrVal := Res.ScriptPath;
    Root.AddObjectItem('script', jkString).StrVal := Res.Script;
    Root.AddObjectItem('image_file', jkString).StrVal := Res.ImagePath;
    Root.AddObjectItem('rendered', jkBool).BoolVal := DoRender and Res.RenderOk;
    OutArr := Root.AddObjectItem('outputs', jkArray);
    for I := 0 to High(Res.Outputs) do
      OutArr.AddArrayItem(jkString).StrVal := Res.Outputs[I];
    AText := Root.AsJson;
    AIsError := not (Ok and Res.Ok);
    Result := not AIsError;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.ExecuteTool(const AName: string; Args: TShellJson; out AText: string;
  out AIsError: Boolean): Boolean;
begin
  AText := '';
  AIsError := False;
  Inc(FToolCallCount);
  try
    if AName = 'imlang_capabilities' then
        Result := ToolCapabilities(Args, AText, AIsError)
    else if AName = 'imlang_render' then
        Result := ToolRender(Args, AText, AIsError)
    else if AName = 'imlang_render_card' then
        Result := ToolRenderCard(Args, AText, AIsError)
    else if AName = 'imlang_render_pack' then
        Result := ToolRenderPack(Args, AText, AIsError)
    else if AName = 'imlang_fuse_images' then
        Result := ToolFuseImages(Args, AText, AIsError)
    else if AName = 'imlang_list_styles' then
        Result := ToolListStyles(Args, AText, AIsError)
    else if AName = 'imlang_list_palettes' then
        Result := ToolListPalettes(Args, AText, AIsError)
    else if AName = 'imlang_list_templates' then
        Result := ToolListTemplates(Args, AText, AIsError)
    else if AName = 'imlang_list_industries' then
        Result := ToolListIndustries(Args, AText, AIsError)
    else if AName = 'imlang_list_examples' then
        Result := ToolListExamples(Args, AText, AIsError)
    else if AName = 'imlang_get_example' then
        Result := ToolGetExample(Args, AText, AIsError)
    else if AName = 'imlang_language_reference' then
        Result := ToolLanguageReference(Args, AText, AIsError)
    else if AName = 'imlang_sd_status' then
        Result := ToolSDStatus(Args, AText, AIsError)
    else if AName = 'imlang_sd_generate' then
        Result := ToolSDGenerate(Args, AText, AIsError)
    else if AName = 'imlang_ai_compose' then
        Result := ToolAICompose(Args, AText, AIsError)
    else if AName = 'imlang_auto_compose' then
        Result := ToolAutoCompose(Args, AText, AIsError)
    else
      begin
        AText := '{"ok":false,"error":' + JsonQuote('unknown tool: ' + AName) + '}';
        AIsError := True;
        Result := False;
      end;
  except
    on E: Exception do
      begin
        FLastError := E.Message;
        AText := '{"ok":false,"error":' + JsonQuote('tool failed: ' + E.Message) + '}';
        AIsError := True;
        Result := False;
      end;
  end;
end;

function TImMCPCore.HandleJson(const AReqText: string; out ARespText: string): Boolean;
var
  Root, Params, ArgsNode, OwnedArgs, IdNode, NameNode: TShellJson;
  Err, Method, ToolName, ToolText, IdJson, Protocol, Res: string;
  HasId, ToolIsError, ToolOk: Boolean;
begin
  ARespText := '';
  FLastError := '';
  Root := nil;
  if not JsonParse(AReqText, Root, Err) then
    begin
      FLastError := 'parse error: ' + Err;
      ARespText := MakeError('null', -32700, FLastError);
      Exit(False);
    end;
  try
    if (Root.Kind <> jkObject) or (Root.Find('method') = nil) or
      (Root.Find('method').Kind <> jkString) then
      begin
        IdNode := Root.Find('id');
        if IdNode <> nil then
            IdJson := IdNode.AsJson
        else
            IdJson := 'null';
        ARespText := MakeError(IdJson, -32600, 'invalid JSON-RPC request');
        Exit(False);
      end;
    Method := Root.Find('method').StrVal;
    IdNode := Root.Find('id');
    HasId := (IdNode <> nil) and (IdNode.Kind <> jkNull);
    if HasId then
        IdJson := IdNode.AsJson
    else
        IdJson := 'null';
    if (not HasId) or (Pos('notifications/', Method) = 1) then
      begin
        if Method = 'notifications/initialized' then
            Exit(True);
        ARespText := '';
        Exit(True);
      end;

    if Method = 'initialize' then
      begin
        Protocol := C_IMLANG_MCP_PROTOCOL_DEFAULT;
        Params := Root.Find('params');
        if (Params <> nil) and (Params.Kind = jkObject) then
          begin
            Err := Params.GetString('protocolVersion', '');
            if (Err = '2025-06-18') or (Err = '2025-03-26') or (Err = '2024-11-05') then
                Protocol := Err;
          end;
        Res := '{"protocolVersion":' + JsonQuote(Protocol) +
          ',"capabilities":{"tools":{"listChanged":false}}' +
          ',"serverInfo":{"name":' + JsonQuote(FServerName) + ',"version":' + JsonQuote(C_IMLANG_MCP_VERSION) + '}' +
          ',"instructions":' + JsonQuote(
            'Z.ImLang MCP server: call imlang_capabilities first, then imlang_render_card / imlang_render_pack / imlang_fuse_images for structured output or imlang_render for full Z.ImLang scripts. For diffusion photos/illustrations use imlang_sd_generate (zSD Studio) and feed the returned path into imlang_render/card; for a fully natural-language request use imlang_ai_compose. Generated files are written to the workspace or the output paths you pass.') + '}';
        ARespText := MakeResult(IdJson, Res);
        Exit(True);
      end;

    if Method = 'ping' then
      begin
        ARespText := MakeResult(IdJson, '{}');
        Exit(True);
      end;

    if Method = 'tools/list' then
      begin
        ARespText := MakeResult(IdJson, '{"tools":' + ToolDefinitions + '}');
        Exit(True);
      end;

    if Method = 'tools/call' then
      begin
        Params := Root.Find('params');
        if (Params = nil) or (Params.Kind <> jkObject) then
          begin
            ARespText := MakeError(IdJson, -32602, 'missing params');
            Exit(False);
          end;
        NameNode := Params.Find('name');
        if (NameNode = nil) or (NameNode.Kind <> jkString) or (Trim(NameNode.StrVal) = '') then
          begin
            ARespText := MakeError(IdJson, -32602, 'missing tool name');
            Exit(False);
          end;
        ToolName := NameNode.StrVal;
        OwnedArgs := nil;
        ArgsNode := Params.Find('arguments');
        if (ArgsNode = nil) or (ArgsNode.Kind <> jkObject) then
          begin
            OwnedArgs := JsonObj;
            ArgsNode := OwnedArgs;
          end;
        try
          ToolOk := ExecuteTool(ToolName, ArgsNode, ToolText, ToolIsError);
        finally
          FreeAndNil(OwnedArgs);
        end;
        if ToolText = '' then
            ToolText := '{}';
        ARespText := '{"jsonrpc":"2.0","id":' + IdJson + ',"result":' +
          ResultEnvelope(ToolText, ToolIsError) + '}';
        Result := ToolOk;
        Exit;
      end;

    if Method = 'resources/list' then
      begin
        ARespText := MakeResult(IdJson, '{"resources":[]}');
        Exit(True);
      end;

    if Method = 'prompts/list' then
      begin
        ARespText := MakeResult(IdJson, '{"prompts":[]}');
        Exit(True);
      end;

    FLastError := 'method not found: ' + Method;
    ARespText := MakeError(IdJson, -32601, FLastError);
    Result := False;
  finally
    Root.Free;
  end;
end;

function TImMCPCore.HandleHttp(const ABody: string; out AHttpStatus: Integer;
  out ARespBody: string): Boolean;
var
  Resp: string;
begin
  ARespBody := '';
  if not HandleJson(ABody, Resp) then
    begin
      if Resp <> '' then
        begin
          AHttpStatus := 200;
          ARespBody := Resp;
          Exit(True);
        end;
      AHttpStatus := 400;
      Exit(False);
    end;
  if Resp = '' then
    begin
      AHttpStatus := 202;
      Exit(True);
    end;
  AHttpStatus := 200;
  ARespBody := Resp;
  Result := True;
end;


// ---------------------------------------------------------------------------
// Small cross-platform socket layer (Windows Winsock / POSIX sockets)
// ---------------------------------------------------------------------------

function McpBufPtr(const Buf): Pointer; inline;
begin
  Result := @Buf;
end;

function McpSockStartup: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := True;
  {$ELSE}
  Result := True;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
var
  GMcpWsaReady: Boolean = False;
  GMcpWsaData: TWSAData;
{$ENDIF}

function McpNewSocket: Integer;
begin
  {$IFDEF MSWINDOWS}
  if not GMcpWsaReady then
    begin
      if WSAStartup($0101, GMcpWsaData) <> 0 then
          Exit(-1);
      GMcpWsaReady := True;
    end;
  Result := Integer(socket(AF_INET, SOCK_STREAM, 0));
  {$ELSE}
  Result := fpSocket(AF_INET, SOCK_STREAM, 0);
  {$ENDIF}
end;

function McpReadable(Sock, TimeoutMS: Integer): Boolean;
var
  tv: TTimeVal;
  fd: TFDSet;
begin
  Result := False;
  FillChar(fd, SizeOf(fd), 0);
  if Sock < 0 then
      Exit;
  tv.tv_sec := TimeoutMS div 1000;
  tv.tv_usec := (TimeoutMS mod 1000) * 1000;
  {$IFDEF MSWINDOWS}
  FD_ZERO(fd);
  FD_SET(Sock, fd);
  Result := select(0, @fd, nil, nil, @tv) > 0;
  {$ELSE}
  fpFD_ZERO(fd);
  fpFD_SET(Sock, fd);
  Result := fpSelect(Sock + 1, @fd, nil, nil, @tv) > 0;
  {$ENDIF}
end;

function McpSendBuf(Sock: Integer; const Buf; Len: Integer): Integer;
begin
  if Len <= 0 then
      Exit(0);
  {$IFDEF MSWINDOWS}
  Result := send(Sock, Buf, Len, 0);
  {$ELSE}
  Result := fpSend(Sock, @Buf, Len, 0);
  {$ENDIF}
end;

function McpRecvBuf(Sock: Integer; var Buf; Len: Integer): Integer;
begin
  {$IFDEF MSWINDOWS}
  Result := recv(Sock, Buf, Len, 0);
  {$ELSE}
  Result := fpRecv(Sock, @Buf, Len, 0);
  {$ENDIF}
end;

procedure McpCloseSock(Sock: Integer);
begin
  if Sock < 0 then
      Exit;
  {$IFDEF MSWINDOWS}
  closesocket(Sock);
  {$ELSE}
  fpClose(Sock);
  {$ENDIF}
end;

function ImMCPPortParse(const Addr: string; out Host: string; out Port: Integer): Boolean;
var
  Txt: string;
  Q: Integer;
begin
  Result := False;
  Host := '';
  Port := 0;
  Txt := Trim(Addr);
  if Pos('http://', LowerCase(Txt)) = 1 then
      Delete(Txt, 1, 7);
  Q := LastDelimiter(':', Txt);
  if Q <= 1 then
      Exit;
  Host := Copy(Txt, 1, Q - 1);
  if (Host <> '') and (Host[1] = '[') and (Host[Length(Host)] = ']') then
      Host := Copy(Host, 2, Length(Host) - 2);
  Port := StrToIntDef(Copy(Txt, Q + 1, MaxInt), 0);
  Result := (Host <> '') and (Port > 0) and (Port <= 65535);
end;

{$IFDEF MSWINDOWS}
type TMcpInetAddr = sockaddr_in;
{$ELSE}
type TMcpInetAddr = TInetSockAddr;
{$ENDIF}

function McpBindSocket(Sock: Integer; const Host: string; Port: Integer): Boolean;
var
  Addr: TMcpInetAddr;
  Opt: Integer;
begin
  Opt := 1;
  {$IFDEF MSWINDOWS}
  setsockopt(Sock, SOL_SOCKET, SO_REUSEADDR, @Opt, SizeOf(Opt));
  {$ELSE}
  fpSetSockOpt(Sock, SOL_SOCKET, SO_REUSEADDR, @Opt, SizeOf(Opt));
  {$ENDIF}
  FillChar(Addr, SizeOf(Addr), 0);
  Addr.sin_family := AF_INET;
  Addr.sin_port := htons(Port);
  {$IFDEF MSWINDOWS}
  Addr.sin_addr.s_addr := inet_addr(PAnsiChar(AnsiString(Host)));
  {$ELSE}
  Addr.sin_addr := StrToNetAddr(Host);
  {$ENDIF}
  {$IFDEF MSWINDOWS}
  Result := bind(Sock, @Addr, SizeOf(Addr)) = 0;
  {$ELSE}
  Result := fpBind(Sock, @Addr, SizeOf(Addr)) = 0;
  {$ENDIF}
end;

function McpListenSocket(Sock: Integer): Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := listen(Sock, 16) = 0;
  {$ELSE}
  Result := fpListen(Sock, 16) = 0;
  {$ENDIF}
end;

function McpAcceptSocket(Sock: Integer): Integer;
begin
  {$IFDEF MSWINDOWS}
  Result := accept(Sock, nil, nil);
  {$ELSE}
  Result := fpAccept(Sock, nil, nil);
  {$ENDIF}
end;

// ---------------------------------------------------------------------------
// Streamable HTTP listener (single JSON response per POST, GET /health)
// ---------------------------------------------------------------------------

type
  TImMCPHttpThread = class(TThread)
  private
    FServer: TImMCPHttpServer;
  protected
    procedure Execute; override;
  public
    constructor Create(AServer: TImMCPHttpServer);
  end;

constructor TImMCPHttpThread.Create(AServer: TImMCPHttpServer);
begin
  FServer := AServer;
  FreeOnTerminate := False;
  inherited Create(False);
end;

procedure TImMCPHttpThread.Execute;
var
  Sock: Integer;
begin
  while (not FServer.FStopping) and (FServer.FListenSocket >= 0) do
    begin
      if not McpReadable(FServer.FListenSocket, 100) then
          Continue;
      Sock := McpAcceptSocket(FServer.FListenSocket);
      if Sock < 0 then
        begin
          if FServer.FStopping then
              Break;
          Sleep(20);
          Continue;
        end;
      try
        FServer.HandleClient(Sock);
      except
      end;
      McpCloseSock(Sock);
    end;
end;

constructor TImMCPHttpServer.Create(ACore: TImMCPCore; const ABindAddr,
  APath: string; const AToken: string);
var
  HostPart, PathPart, Txt: string;
begin
  inherited Create;
  FCore := ACore;
  FBindHost := '127.0.0.1';
  FPort := 19892;
  FPath := C_IMLANG_MCP_HTTP_PATH;
  if Trim(APath) <> '' then
      FPath := Trim(APath);
  FToken := AToken;
  Txt := Trim(ABindAddr);
  if Pos('http://', LowerCase(Txt)) = 1 then
      Delete(Txt, 1, 7);
  if Pos('/', Txt) > 0 then
    begin
      PathPart := Copy(Txt, Pos('/', Txt), MaxInt);
      Txt := Copy(Txt, 1, Pos('/', Txt) - 1);
      if PathPart <> '' then
          FPath := PathPart;
    end;
  if ImMCPPortParse(Txt, HostPart, FPort) then
      FBindHost := HostPart;
  FListenSocket := -1;
  FThread := nil;
  FStarted := False;
  FStopping := False;
  FLastError := '';
  FRequestCount := 0;
end;

destructor TImMCPHttpServer.Destroy;
begin
  Stop;
  inherited Destroy;
end;

function TImMCPHttpServer.Start: Boolean;
var
  Sock: Integer;
begin
  Result := False;
  FLastError := '';
  if FStarted then
      Exit(True);
  try
    Sock := McpNewSocket;
    if Sock < 0 then
      begin
        FLastError := 'socket() failed';
        Exit;
      end;
    if not McpBindSocket(Sock, FBindHost, FPort) then
      begin
        FLastError := Format('bind %s:%d failed', [FBindHost, FPort]);
        McpCloseSock(Sock);
        Exit;
      end;
    if not McpListenSocket(Sock) then
      begin
        FLastError := Format('listen %s:%d failed', [FBindHost, FPort]);
        McpCloseSock(Sock);
        Exit;
      end;
    FListenSocket := Sock;
    FStopping := False;
    FThread := TImMCPHttpThread.Create(Self);
    FStarted := True;
    Result := True;
  except
    on E: Exception do
      begin
        FLastError := E.Message;
        Result := False;
      end;
  end;
end;

procedure TImMCPHttpServer.Stop;
begin
  if not FStarted then
      Exit;
  FStopping := True;
  FStarted := False;
  if FListenSocket >= 0 then
    begin
      try
        McpCloseSock(FListenSocket);
      except
      end;
      FListenSocket := -1;
    end;
  if FThread <> nil then
    begin
      try
        TImMCPHttpThread(FThread).WaitFor;
      except
      end;
      FreeAndNil(FThread);
    end;
end;

function HeaderValue(const Headers, AName: string): string;
var
  Lines: TStringList;
  I, C: Integer;
  L: string;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := Headers;
    for I := 0 to Lines.Count - 1 do
      begin
        L := Lines[I];
        C := Pos(':', L);
        if C > 0 then
          if LowerCase(Trim(Copy(L, 1, C - 1))) = LowerCase(AName) then
              Exit(Trim(Copy(L, C + 1, MaxInt)));
      end;
  finally
    Lines.Free;
  end;
end;

procedure SendHttpResponse(ASock: Integer; AStatus: Integer; const AContentType, ABody: string);
var
  Reason, Head, Resp: string;
begin
  case AStatus of
    200: Reason := 'OK';
    202: Reason := 'Accepted';
    204: Reason := 'No Content';
    400: Reason := 'Bad Request';
    401: Reason := 'Unauthorized';
    404: Reason := 'Not Found';
    405: Reason := 'Method Not Allowed';
  else
    Reason := 'Error';
  end;
  Head := 'HTTP/1.1 ' + IntToStr(AStatus) + ' ' + Reason + #13#10 +
    'Content-Type: ' + AContentType + #13#10 +
    'Content-Length: ' + IntToStr(Length(ABody)) + #13#10 +
    'Connection: close' + #13#10 + #13#10;
  Resp := Head + ABody;
  if Length(Resp) > 0 then
      McpSendBuf(ASock, Resp[1], Length(Resp));
end;

procedure TImMCPHttpServer.HandleClient(ASock: Integer);
var
  Data, Header, Body, RespBody, Auth, TokenGot, Line: string;
  Buf: array[0..8191] of Char;
  N, HeaderEnd, ContentLen, I, Status, LineEnd: Integer;
  Method, Target, PathOnly: string;
  Guard: Integer;
  AuthOk: Boolean;
begin
  Inc(FRequestCount);
  Data := '';
  HeaderEnd := 0;
  Guard := 0;
  while (HeaderEnd <= 0) and (Length(Data) < 65536) and (Guard < 200) do
    begin
      if not McpReadable(ASock, 3000) then
          Break;
      N := McpRecvBuf(ASock, Buf[0], SizeOf(Buf));
      if N <= 0 then
          Break;
      SetLength(Line, N);
      Move(Buf[0], Line[1], N);
      Data := Data + Line;
      HeaderEnd := Pos(#13#10#13#10, Data);
      Inc(Guard);
    end;
  if HeaderEnd <= 0 then
    begin
      SendHttpResponse(ASock, 400, 'application/json', '{"ok":false,"error":"bad request"}');
      Exit;
    end;
  Header := Copy(Data, 1, HeaderEnd - 1);
  Body := Copy(Data, HeaderEnd + 4, MaxInt);

  LineEnd := Pos(#13#10, Header);
  if LineEnd > 0 then
      Line := Copy(Header, 1, LineEnd - 1)
  else
      Line := Header;
  I := Pos(' ', Line);
  Method := Copy(Line, 1, I - 1);
  if I > 0 then
    begin
      Target := Copy(Line, I + 1, MaxInt);
      I := Pos(' ', Target);
      if I > 0 then
          Target := Copy(Target, 1, I - 1);
    end
  else
      Target := '';

  PathOnly := Target;
  if Pos('?', PathOnly) > 0 then
      PathOnly := Copy(PathOnly, 1, Pos('?', PathOnly) - 1);
  if PathOnly = '' then
      PathOnly := '/';

  ContentLen := StrToIntDef(HeaderValue(Header, 'Content-Length'), 0);
  if ContentLen > C_IMLANG_MCP_MAX_BODY then
    begin
      SendHttpResponse(ASock, 400, 'application/json', '{"ok":false,"error":"body too large"}');
      Exit;
    end;
  Guard := 0;
  while (Length(Body) < ContentLen) and (Guard < 500) do
    begin
      if not McpReadable(ASock, 5000) then
          Break;
      N := McpRecvBuf(ASock, Buf[0], SizeOf(Buf));
      if N <= 0 then
          Break;
      SetLength(Line, N);
      Move(Buf[0], Line[1], N);
      Body := Body + Line;
      Inc(Guard);
    end;
  if Length(Body) > ContentLen then
      Body := Copy(Body, 1, ContentLen);

  if (Method = 'GET') and ((PathOnly = '/health') or (PathOnly = '/')) then
    begin
      RespBody := '{"ok":true,"service":' + JsonQuote(FCore.ServerName) +
        ',"transport":"streamable-http","mcp_path":' + JsonQuote(FPath) +
        ',"auth":' + BoolToStr(FToken <> '', 'true', 'false') +
        ',"tools":' + IntToStr(C_IMLANG_MCP_TOOL_COUNT) +
        ',"version":' + JsonQuote(C_IMLANG_MCP_VERSION) + '}';
      SendHttpResponse(ASock, 200, 'application/json', RespBody);
      Exit;
    end;

  if Method = 'OPTIONS' then
    begin
      SendHttpResponse(ASock, 204, 'text/plain', '');
      Exit;
    end;

  if Method <> 'POST' then
    begin
      SendHttpResponse(ASock, 405, 'application/json', '{"ok":false,"error":"use POST /mcp"}');
      Exit;
    end;

  if PathOnly <> FPath then
    begin
      SendHttpResponse(ASock, 404, 'application/json', '{"ok":false,"error":"unknown path"}');
      Exit;
    end;

  if FToken <> '' then
    begin
      Auth := HeaderValue(Header, 'Authorization');
      TokenGot := HeaderValue(Header, 'X-MCP-Token');
      AuthOk := False;
      if (Pos('Bearer ', Auth) = 1) and (Trim(Copy(Auth, 8, MaxInt)) = FToken) then
          AuthOk := True;
      if (TokenGot <> '') and (TokenGot = FToken) then
          AuthOk := True;
      if not AuthOk then
        begin
          RespBody := '{"jsonrpc":"2.0","id":null,"error":{"code":-32001,"message":"unauthorized"}}';
          SendHttpResponse(ASock, 401, 'application/json', RespBody);
          Exit;
        end;
    end;

  if not FCore.HandleHttp(Body, Status, RespBody) then
    begin
      if RespBody = '' then
        begin
          RespBody := '{"jsonrpc":"2.0","id":null,"error":{"code":-32700,"message":"parse error"}}';
          Status := 200;
        end;
      SendHttpResponse(ASock, Status, 'application/json', RespBody);
      Exit;
    end;
  if Status = 202 then
      SendHttpResponse(ASock, 202, 'application/json', '')
  else
      SendHttpResponse(ASock, Status, 'application/json', RespBody);
end;

end.




