program _345_ImLangFontBuilder;

{
  Z.ImLang system font extractor (v1.5).

  Reads an installed Windows font with GDI and writes a Z .zFont atlas that
  Z.MemoryRaster / Z.ImLang can rasterise at any size.

  Usage:
    _345_ImLangFontBuilder --family "Microsoft YaHei" --out fonts\msyh.zFont
                           [--size 44] [--weight 400] [--charset cjk|latin|ascii]
    _345_ImLangFontBuilder --build "Microsoft YaHei" --output msyh.zFont

  Charsets:
    ascii   U+0020..U+007E
    latin   ascii + U+00A0..U+00FF
    cjk     latin + general punctuation + CJK symbols + kana + U+4E00..U+9FA5
}

{$MODE DELPHI}{$H+}
{$APPTYPE CONSOLE}
{$R '..\..\..\assets\imlang.res'}

uses
  SysUtils, Classes, Math, Windows,
  Z.Core, Z.Geometry2D, Z.MemoryRaster, Z.PascalStrings, Z.UPascalStrings;

type
  PByteArr = ^TByteArr;
  TByteArr = array[0..0] of Byte;
  TCharRange = record
    Lo, Hi: Integer;
  end;

var
  GFamily: string = 'Microsoft YaHei';
  GOut: string = '';
  GSize: Integer = 0;
  GWeight: Integer = 400;
  GCharset: string = 'cjk';
  GVerbose: Boolean = True;

function ArgValue(const Name: string; const Def: string = ''): string;
var
  I: Integer;
  A: string;
begin
  Result := Def;
  for I := 1 to ParamCount do
    begin
      A := ParamStr(I);
      if (A = Name) and (I < ParamCount) then
          Exit(ParamStr(I + 1));
      if Copy(A, 1, Length(Name) + 1) = Name + '=' then
          Exit(Copy(A, Length(Name) + 2, MaxInt));
    end;
end;

function HasArg(const Name: string): Boolean;
var
  I: Integer;
begin
  for I := 1 to ParamCount do
      if ParamStr(I) = Name then
          Exit(True);
  Result := False;
end;

procedure Usage;
begin
  WriteLn('Z.ImLang Font Builder 1.5');
  WriteLn('Usage: _345_ImLangFontBuilder --family "<Font Name>" --out <file.zFont>');
  WriteLn('       [--size 44] [--weight 400] [--charset cjk|latin|ascii] [--quiet]');
  WriteLn('       _345_ImLangFontBuilder --build "<Font Name>" --output <file.zFont>');
end;

function BuildRanges(const Cs: string; out Ranges: array of TCharRange): Integer;
var
  N: Integer;

  procedure Add(Lo, Hi: Integer);
  begin
    Ranges[N].Lo := Lo;
    Ranges[N].Hi := Hi;
    Inc(N);
  end;

begin
  N := 0;
  if Cs = 'ascii' then
    begin
      Add($20, $7E);
    end
  else if Cs = 'latin' then
    begin
      Add($20, $7E);
      Add($A0, $FF);
      Add($2013, $2014);
      Add($2018, $201D);
      Add($2022, $2022);
      Add($2026, $2026);
      Add($20AC, $20AC);
    end
  else
    begin
      Add($20, $7E);
      Add($A0, $FF);
      Add($2000, $206F);
      Add($20AC, $20AC);
      Add($2100, $214F);
      Add($2190, $21FF);
      Add($2200, $22FF);
      Add($2460, $24FF);
      Add($2500, $257F);
      Add($25A0, $25FF);
      Add($2600, $26FF);
      Add($3000, $303F);
      Add($3040, $30FF);
      Add($4E00, $9FA5);
      Add($FF00, $FFEF);
    end;
  Result := N;
end;

function MakeDib(DC: HDC; W, H: Integer; out Bits: Pointer): HBITMAP;
var
  BI: BITMAPINFO;
begin
  FillChar(BI, SizeOf(BI), 0);
  BI.bmiHeader.biSize := SizeOf(BITMAPINFOHEADER);
  BI.bmiHeader.biWidth := W;
  BI.bmiHeader.biHeight := -H; { top-down }
  BI.bmiHeader.biPlanes := 1;
  BI.bmiHeader.biBitCount := 32;
  BI.bmiHeader.biCompression := BI_RGB;
  Bits := nil;
  Result := CreateDIBSection(DC, BI, DIB_RGB_COLORS, Bits, 0, 0);
end;

function BuildFont: Boolean;
var
  ScreenDC, MemDC: HDC;
  OldFont, Font, OldBits: QWord;
  LF: LOGFONTW;
  CellW, CellH, SizePx, RangeCount, R, Code, Advance, X, Y, W, H: Integer;
  Ranges: array[0 .. 15] of TCharRange;
  Bits: Pointer;
  Bmp: HBITMAP;
  Ch: WideChar;
  Sz: TSize;
  DrawR: TRect;
  RasArr: array of TMRaster;
  CodesArr: array of Word;
  FR: TFontRaster;
  P: PByte;
  V, MaxV: Byte;
  Count, I, State: Integer;
  Px: PByteArr;
  Pix: Integer;
  Rr, Gg, Bb: Byte;
  GX, GY, GW, GH: Integer;
  WRas: TMRaster;
  Path: string;
  Info: string;
  UFace: UnicodeString;
begin
  Result := False;
  if GSize <= 0 then
    begin
      if GCharset = 'cjk' then
          GSize := 40
      else
          GSize := 64;
    end;
  SizePx := GSize;
  CellW := Max(8, Round(SizePx * 1.5));
  CellH := Max(10, Round(SizePx * 1.32));
  RangeCount := BuildRanges(LowerCase(GCharset), Ranges);

  ScreenDC := GetDC(0);
  MemDC := CreateCompatibleDC(ScreenDC);
  Bmp := MakeDib(MemDC, CellW, CellH, Bits);
  if (Bmp = 0) or (Bits = nil) then
    begin
      WriteLn('ERROR: CreateDIBSection failed');
      ReleaseDC(0, ScreenDC);
      DeleteDC(MemDC);
      Exit;
    end;
  OldBits := SelectObject(MemDC, Bmp);

  FillChar(LF, SizeOf(LF), 0);
  LF.lfHeight := -SizePx;
  LF.lfWidth := 0;
  LF.lfWeight := GWeight;
  LF.lfItalic := 0;
  LF.lfUnderline := 0;
  LF.lfStrikeOut := 0;
  LF.lfCharSet := DEFAULT_CHARSET;
  LF.lfOutPrecision := OUT_TT_PRECIS;
  LF.lfClipPrecision := CLIP_DEFAULT_PRECIS;
  LF.lfQuality := ANTIALIASED_QUALITY;
  LF.lfPitchAndFamily := DEFAULT_PITCH or FF_DONTCARE;
  UFace := UTF8Decode(GFamily);
  for I := 1 to Length(UFace) do
      LF.lfFaceName[I - 1] := UFace[I];
  if Length(UFace) > 31 then
      LF.lfFaceName[31] := #0
  else
      LF.lfFaceName[Length(UFace)] := #0;
  Font := CreateFontIndirectW(LF);
  if Font = 0 then
    begin
      WriteLn('ERROR: CreateFontIndirectW failed for ', GFamily);
      Exit;
    end;
  OldFont := SelectObject(MemDC, Font);
  SetBkMode(MemDC, TRANSPARENT);
  SetTextColor(MemDC, $00FFFFFF);
  SetTextAlign(MemDC, TA_LEFT or TA_TOP or TA_NOUPDATECP);

  FR := TFontRaster.Create;
  SetLength(RasArr, 0);
  SetLength(CodesArr, 0);
  Count := 0;
  try
    for R := 0 to RangeCount - 1 do
      begin
        Code := Ranges[R].Lo;
        while Code <= Ranges[R].Hi do
          begin
            { skip surrogate area }
            if (Code >= $D800) and (Code <= $DFFF) then
              begin
                Inc(Code);
                Continue;
              end;
            Ch := WideChar(Code);
            Sz.cx := 0;
            Sz.cy := 0;
            if GetTextExtentPoint32W(MemDC, @Ch, 1, Sz) and (Sz.cx > 0) then
              begin
                Advance := Sz.cx;
                if Advance > 250 then
                    Advance := 250;
                FillChar(Bits^, CellW * CellH * 4, 0);
                DrawR.Left := 0; DrawR.Top := 0; DrawR.Right := CellW; DrawR.Bottom := CellH;
                DrawTextW(MemDC, @Ch, 1, DrawR,
                  DT_LEFT or DT_TOP or DT_SINGLELINE or DT_NOPREFIX);
                GdiFlush;
                { measure bounding box of actual ink inside the cell }
                GX := CellW;
                GY := CellH;
                GW := 0;
                GH := 0;
                Px := PByteArr(Bits);
                for Y := 0 to CellH - 1 do
                  for X := 0 to CellW - 1 do
                    begin
                      Pix := 0;
                      I := (Y * CellW + X) * 4;
                      if (Px^[I] <> 0) or (Px^[I + 1] <> 0) or (Px^[I + 2] <> 0) then
                        Pix := 1;
                      if (Pix and $00FFFFFF) <> 0 then
                        begin
                          if X < GX then GX := X;
                          if Y < GY then GY := Y;
                          if X + 1 > GW then GW := X + 1;
                          if Y + 1 > GH then GH := Y + 1;
                        end;
                    end;
                { keep fixed cell height for baseline alignment; crop only width
                  to the advance so raster fonts stay proportional. }
                W := Max(1, Min(Advance + 1, 255));
                H := CellH;
                if H > 255 then H := 255;
                WRas := TMRaster.Create;
                WRas.SetSize(W, H, RColor(0, 0, 0, 0));
                Px := PByteArr(Bits);
                MaxV := 0;
                for Y := 0 to H - 1 do
                  for X := 0 to W - 1 do
                    begin
                      I := (Y * CellW + X) * 4;
                      Rr := Px^[I];
                      Gg := Px^[I + 1];
                      Bb := Px^[I + 2];
                      V := Rr;
                      if Gg > V then V := Gg;
                      if Bb > V then V := Bb;
                      if V > MaxV then MaxV := V;
                      WRas.Pixel[X, Y] := RColor(V, V, V, 255);
                    end;
                                if MaxV = 0 then
                  begin
                    { blank glyph (space, ideographic space): keep a 1/255
                      marker so its width is preserved in the atlas. }
                    if (W >= 1) and (H >= 1) then
                        WRas.Pixel[0, 0] := RColor(1, 1, 1, 255);
                  end;
                SetLength(RasArr, Count + 1);
                SetLength(CodesArr, Count + 1);
                RasArr[Count] := WRas;
                CodesArr[Count] := Word(Code);
                Inc(Count);
              end;
            Inc(Code);
            if GVerbose and ((Code and $7FF) = 0) then
              begin
                Write(#13, '  ', GFamily, ' ', GCharset, ' ', Code, ' / ', Ranges[R].Hi, '   ');
                Flush(Output);
              end;
          end;
      end;
    if GVerbose then
      begin
        WriteLn;
        WriteLn('  glyphs: ', Count, '  packing atlas...');
      end;
    for I := 0 to Count - 1 do
      begin
        FR.Add(WideChar(CodesArr[I]), RasArr[I]);
        RasArr[I] := nil;
      end;
    Info := GFamily + ' ' + IntToStr(SizePx) + ' ' + GCharset;
    FR.Build(TUPascalString(Info), SizePx, False);
    Path := GOut;
    ForceDirectories(ExtractFileDir(Path));
    FR.SaveToFile(TUPascalString(Path));
    if GVerbose then
      WriteLn('  saved: ', Path, '  (', GSize, 'px, glyphs=', Count, ')');
    Result := FileExists(Path);
  finally
    FR.Free;
    for I := 0 to High(RasArr) do
      if RasArr[I] <> nil then
          RasArr[I].Free;
    SelectObject(MemDC, OldFont);
    DeleteObject(Font);
    SelectObject(MemDC, OldBits);
    DeleteObject(Bmp);
    DeleteDC(MemDC);
    ReleaseDC(0, ScreenDC);
  end;
end;

var
  I: Integer;
  A: string;
begin
  if (ParamCount = 0) or HasArg('--help') or HasArg('-h') or HasArg('/?') then
    begin
      Usage;
      if ParamCount = 0 then Halt(0) else Halt(0);
    end;
  GFamily := ArgValue('--family', ArgValue('--build', ArgValue('--font', GFamily)));
  GOut := ArgValue('--out', ArgValue('--output', ArgValue('-o', GOut)));
  GSize := StrToIntDef(ArgValue('--size', '0'), 0);
  GWeight := StrToIntDef(ArgValue('--weight', '400'), 400);
  GCharset := LowerCase(ArgValue('--charset', GCharset));
  GVerbose := not (HasArg('--quiet') or HasArg('-q'));
  if GFamily = '' then
    begin
      WriteLn('ERROR: --family is required');
      Usage;
      Halt(2);
    end;
  if GOut = '' then
    begin
      GOut := LowerCase(GFamily);
      GOut := StringReplace(GOut, ' ', '_', [rfReplaceAll]);
      GOut := ChangeFileExt(GOut, '.zFont');
    end;
  if not BuildFont then
    Halt(1);
end.