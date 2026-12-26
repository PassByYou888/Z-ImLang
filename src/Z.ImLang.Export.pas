unit Z.ImLang.Export;

{
  Z.ImLang.Export - unified multi-format image export for the image language.

  One entry point, ImExportRaster(), writes a TMRaster to any supported
  format.  Formats that can carry an alpha channel keep the canvas alpha:
  png, webp, webp-lossy, bmp (32-bit), gif (1-bit transparent) and tga
  (32-bit).  Formats without alpha (jpg, png24, bmp24) are composited over
  an opaque matte colour (white by default) so transparent areas never turn
  black.

  GIF and TGA writers are implemented here in pure Pascal so every target
  (Windows / Linux / macOS, FPC / Delphi) gets the same format set without
  external libraries.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, Math,
  Z.Core, Z.MemoryRaster, Z.MemoryRaster.JPEG.Type_LIB, Z.ImLang.Types;

type
  TImExportResult = record
    Ok: Boolean;
    Format: string;
    Bytes: Int64;
    Note: string;
  end;

{ Canonical names: png, png24, webp, webplossy, jpg, bmp, bmp24, gif, tga. }
function ImExportNormalizeFormat(const S: string): string;
function ImExportFormatList: string;
function ImExportKeepsAlpha(const Format: string): Boolean;

{ Write Ras to FileName. FormatStr empty -> infer from extension.
  Quality 1..100 (used by jpg / webplossy). Matte is used when the format
  has no alpha channel; pass A=0 to accept the default white matte. }
function ImExportRaster(Ras: TMRaster; const FileName: string;
  const FormatStr: string; Quality: Integer;
  const Matte: TImRGBA; out Res: TImExportResult): Boolean; overload;
function ImExportRaster(Ras: TMRaster; const FileName: string;
  const FormatStr: string; Quality: Integer; out Res: TImExportResult): Boolean; overload;

{ Export the same raster to every format: <BaseNoExt>.<ext> for each of the
  nine formats.  Returns the number of files written. }
function ImExportAll(Ras: TMRaster; const BaseNoExt: string; Quality: Integer;
  const Matte: TImRGBA; out Files: TImStringArray): Integer;

implementation

function ImExportNormalizeFormat(const S: string): string;
var
  T: string;
begin
  T := LowerCase(Trim(S));
  if (T <> '') and (T[1] = '.') then
      Delete(T, 1, 1);
  if (T = 'jpeg') or (T = 'jpe') or (T = 'jfif') then
      T := 'jpg'
  else if (T = 'png32') or (T = 'png-rgba') then
      T := 'png'
  else if (T = 'png-rgb') or (T = 'png24bit') then
      T := 'png24'
  else if (T = 'webp-lossy') or (T = 'webploss') or (T = 'wp-lossy') then
      T := 'webplossy'
  else if (T = 'webp-lossless') or (T = 'webplossless') then
      T := 'webp'
  else if (T = 'bmp32') or (T = 'bmp-alpha') then
      T := 'bmp'
  else if (T = 'bmp24bit') or (T = 'bmp-rgb') then
      T := 'bmp24'
  else if (T = 'targa') or (T = 'tga32') then
      T := 'tga';
  Result := T;
end;

function ImExportFormatList: string;
begin
  Result := 'png, png24, webp, webplossy, jpg, bmp, bmp24, gif, tga';
end;

function ImExportKeepsAlpha(const Format: string): Boolean;
var
  F: string;
begin
  F := ImExportNormalizeFormat(Format);
  Result := (F = 'png') or (F = 'webp') or (F = 'webplossy') or
    (F = 'bmp') or (F = 'gif') or (F = 'tga');
end;

procedure EnsureOpaqueMatte(var M: TImRGBA);
begin
  if M.A = 0 then
    begin
      M.R := 255; M.G := 255; M.B := 255; M.A := 255;
    end
  else
      M.A := 255;
end;

{ Composite Ras over an opaque matte; result has alpha 255 everywhere. }
function FlattenRaster(Ras: TMRaster; const Matte: TImRGBA): TMRaster;
var
  X, Y, W, H: Integer;
  SrcRow, DstRow: PRColorEntryArray;
  S, D: TRColorEntry;
  A, InvA: Integer;
begin
  W := Ras.Width;
  H := Ras.Height;
  Result := TMRaster.Create;
  Result.SetSize(W, H, RColor(Matte.R, Matte.G, Matte.B, 255));
  for Y := 0 to H - 1 do
    begin
      SrcRow := PRColorEntryArray(Ras.ScanLine[Y]);
      DstRow := PRColorEntryArray(Result.ScanLine[Y]);
      for X := 0 to W - 1 do
        begin
          S := SrcRow^[X];
          if S.A = 255 then
            begin
              D.B := S.B; D.G := S.G; D.R := S.R; D.A := 255;
            end
          else if S.A = 0 then
            begin
              D.B := Matte.B; D.G := Matte.G; D.R := Matte.R; D.A := 255;
            end
          else
            begin
              A := S.A;
              InvA := 255 - A;
              D.R := Byte((S.R * A + Matte.R * InvA + 127) div 255);
              D.G := Byte((S.G * A + Matte.G * InvA + 127) div 255);
              D.B := Byte((S.B * A + Matte.B * InvA + 127) div 255);
              D.A := 255;
            end;
          DstRow^[X] := D;
        end;
    end;
end;

{ --------------------------------------------------------------------------- }
{ TGA (uncompressed 32-bit BGRA, top-left origin)                             }
{ --------------------------------------------------------------------------- }
procedure WriteTGA(Ras: TMRaster; const FileName: string);
var
  FS: TFileStream;
  Hdr: array [0 .. 17] of Byte;
  Buf: array of Byte;
  X, Y, W, H, RowBytes: Integer;
  Row: PRColorEntryArray;
  P: Integer;
  E: TRColorEntry;
begin
  W := Ras.Width;
  H := Ras.Height;
  FillChar(Hdr, SizeOf(Hdr), 0);
  Hdr[2] := 2;                      { uncompressed true-color }
  Hdr[12] := Byte(W and $FF);
  Hdr[13] := Byte((W shr 8) and $FF);
  Hdr[14] := Byte(H and $FF);
  Hdr[15] := Byte((H shr 8) and $FF);
  Hdr[16] := 32;                    { 32 bits per pixel }
  Hdr[17] := $28;                   { top-left origin + 8 alpha bits }
  FS := TFileStream.Create(FileName, fmCreate);
  try
    FS.WriteBuffer(Hdr, SizeOf(Hdr));
    RowBytes := W * 4;
    SetLength(Buf, RowBytes);
    for Y := 0 to H - 1 do
      begin
        Row := PRColorEntryArray(Ras.ScanLine[Y]);
        P := 0;
        for X := 0 to W - 1 do
          begin
            E := Row^[X];
            Buf[P] := E.B;
            Buf[P + 1] := E.G;
            Buf[P + 2] := E.R;
            Buf[P + 3] := E.A;
            Inc(P, 4);
          end;
        FS.WriteBuffer(Buf[0], RowBytes);
      end;
  finally
    FS.Free;
  end;
end;

{ --------------------------------------------------------------------------- }
{ GIF89a single frame, 6x7x6 adaptive web cube + 1-bit transparency           }
{ --------------------------------------------------------------------------- }
type
  TGifWriter = class
  private
    FStream: TStream;
    FAcc: Cardinal;
    FBits: Integer;
    FBlock: array [0 .. 254] of Byte;
    FBlockLen: Integer;
    procedure PutByte(B: Byte);
    procedure PutWord(W: Word);
    procedure PutCode(Code, CodeSize: Integer);
    procedure FlushBits;
    procedure FlushBlock;
  public
    constructor Create(AStream: TStream);
    destructor Destroy; override;
    procedure FinishData;
  end;

constructor TGifWriter.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
  FAcc := 0;
  FBits := 0;
  FBlockLen := 0;
end;

destructor TGifWriter.Destroy;
begin
  inherited Destroy;
end;

procedure TGifWriter.PutByte(B: Byte);
begin
  FBlock[FBlockLen] := B;
  Inc(FBlockLen);
  if FBlockLen = 255 then
      FlushBlock;
end;

procedure TGifWriter.FlushBlock;
var
  L: Byte;
begin
  if FBlockLen = 0 then
      Exit;
  L := Byte(FBlockLen);
  FStream.WriteBuffer(L, 1);
  FStream.WriteBuffer(FBlock[0], FBlockLen);
  FBlockLen := 0;
end;

procedure TGifWriter.PutWord(W: Word);
var
  Lo, Hi: Byte;
begin
  Lo := Byte(W and $FF);
  Hi := Byte((W shr 8) and $FF);
  FStream.WriteBuffer(Lo, 1);
  FStream.WriteBuffer(Hi, 1);
end;

procedure TGifWriter.PutCode(Code, CodeSize: Integer);
begin
  FAcc := FAcc or (Cardinal(Code) shl FBits);
  Inc(FBits, CodeSize);
  while FBits >= 8 do
    begin
      PutByte(Byte(FAcc and $FF));
      FAcc := FAcc shr 8;
      Dec(FBits, 8);
    end;
end;

procedure TGifWriter.FlushBits;
begin
  if FBits > 0 then
    begin
      PutByte(Byte(FAcc and $FF));
      FAcc := 0;
      FBits := 0;
    end;
end;

procedure TGifWriter.FinishData;
begin
  FlushBits;
  FlushBlock;
  PutByte(0);   { block terminator already emitted as its own byte: collapse }
end;

procedure WriteGIF(Ras: TMRaster; const FileName: string);
const
  TRANSPARENT_IDX = 255;
  CLEAR_CODE = 256;
  EOI_CODE = 257;
  HASH_SIZE = 8192;
var
  FS: TFileStream;
  Gw: TGifWriter;
  W, H, X, Y, I: Integer;
  Row: PRColorEntryArray;
  E: TRColorEntry;
  Pixels: array of Byte;
  Pal: array [0 .. 255, 0 .. 2] of Byte;
  R, G, B, Idx: Integer;
  PrefixTbl, SuffixTbl, CodeTbl: array [0 .. 4095] of Integer;
  HashKey: array [0 .. HASH_SIZE - 1] of Int64;
  HashVal: array [0 .. HASH_SIZE - 1] of Integer;
  CodeSize, NextCode, CurCode, NewCode: Integer;
  K: Byte;
  HIdx, Mask, Found, FirstByte: Integer;
  Key: Int64;
  procedure PutFSByte(B: Byte);
  begin
    FS.WriteBuffer(B, 1);
  end;
  procedure ResetDict;
  var
    J: Integer;
  begin
    for J := 0 to HASH_SIZE - 1 do
        HashKey[J] := -1;
    FillChar(PrefixTbl, SizeOf(PrefixTbl), 0);
    FillChar(SuffixTbl, SizeOf(SuffixTbl), 0);
    NextCode := 258;
    CodeSize := 9;
  end;
  function FindCode(Prefix: Integer; Suffix: Byte): Integer;
  var
    Hh: Integer;
    KK: Int64;
  begin
    KK := (Int64(Prefix) shl 8) or Int64(Suffix);
    Hh := Integer(((KK * 2654435761) shr 13) and (HASH_SIZE - 1));
    while HashKey[Hh] <> -1 do
      begin
        if HashKey[Hh] = KK then
          begin
            Result := HashVal[Hh];
            Exit;
          end;
        Hh := (Hh + 1) and (HASH_SIZE - 1);
      end;
    Result := -1;
  end;
  procedure AddCode(Prefix: Integer; Suffix: Byte; Code: Integer);
  var
    Hh: Integer;
    KK: Int64;
  begin
    KK := (Int64(Prefix) shl 8) or Int64(Suffix);
    Hh := Integer(((KK * 2654435761) shr 13) and (HASH_SIZE - 1));
    while HashKey[Hh] <> -1 do
        Hh := (Hh + 1) and (HASH_SIZE - 1);
    HashKey[Hh] := KK;
    HashVal[Hh] := Code;
  end;
  procedure EmitClear;
  begin
    Gw.PutCode(CLEAR_CODE, CodeSize);
    ResetDict;
  end;
begin
  W := Ras.Width;
  H := Ras.Height;
  { Build the global palette: 6 x 7 x 6 RGB cube + reserved transparent slot. }
  for R := 0 to 5 do
      for G := 0 to 6 do
          for B := 0 to 5 do
            begin
              Idx := R + 6 * (G + 7 * B);
              Pal[Idx, 0] := Byte(R * 51);
              Pal[Idx, 1] := Byte(Round(G * 255 / 6));
              Pal[Idx, 2] := Byte(B * 51);
            end;
  for I := 252 to 255 do
    begin
      Pal[I, 0] := 0; Pal[I, 1] := 0; Pal[I, 2] := 0;
    end;

  { Quantize frame to palette indices. }
  SetLength(Pixels, W * H);
  I := 0;
  for Y := 0 to H - 1 do
    begin
      Row := PRColorEntryArray(Ras.ScanLine[Y]);
      for X := 0 to W - 1 do
        begin
          E := Row^[X];
          if E.A < 128 then
              Pixels[I] := TRANSPARENT_IDX
          else
            begin
              R := (E.R + 26) div 51;
              if R > 5 then R := 5;
              G := (E.G * 6 + 127) div 255;
              if G > 6 then G := 6;
              B := (E.B + 26) div 51;
              if B > 5 then B := 5;
              Pixels[I] := Byte(R + 6 * (G + 7 * B));
            end;
          Inc(I);
        end;
    end;

  FS := TFileStream.Create(FileName, fmCreate);
  try
    Gw := TGifWriter.Create(FS);
    try
      { Header + logical screen descriptor }
      PutFSByte(Byte(Ord('G')));
      PutFSByte(Byte(Ord('I')));
      PutFSByte(Byte(Ord('F')));
      PutFSByte(Byte(Ord('8')));
      PutFSByte(Byte(Ord('9')));
      PutFSByte(Byte(Ord('a')));
      Gw.PutWord(Word(W));
      Gw.PutWord(Word(H));
      PutFSByte(Byte($F7));   { global table, 8-bit color, 256 entries }
      PutFSByte(Byte(0));     { background index }
      PutFSByte(Byte(0));     { pixel aspect }
      for I := 0 to 255 do
        begin
          PutFSByte(Pal[I, 0]);
          PutFSByte(Pal[I, 1]);
          PutFSByte(Pal[I, 2]);
        end;

      { Graphic control extension: transparent colour index }
      PutFSByte(Byte($21));
      PutFSByte(Byte($F9));
      PutFSByte(Byte(4));
      PutFSByte(Byte($01));   { transparent colour flag }
      Gw.PutWord(0);                  { delay }
      PutFSByte(Byte(TRANSPARENT_IDX));
      PutFSByte(Byte(0));

      { Image descriptor }
      PutFSByte(Byte($2C));
      Gw.PutWord(0);
      Gw.PutWord(0);
      Gw.PutWord(Word(W));
      Gw.PutWord(Word(H));
      PutFSByte(Byte(0));     { no local table, not interlaced }
      PutFSByte(Byte(8));     { LZW minimum code size }

      { LZW encode }
      ResetDict;
      Gw.PutCode(CLEAR_CODE, CodeSize);
      if Length(Pixels) > 0 then
        begin
          CurCode := Pixels[0];
          for I := 1 to High(Pixels) do
            begin
              K := Pixels[I];
              NewCode := FindCode(CurCode, K);
              if NewCode >= 0 then
                  CurCode := NewCode
              else
                begin
                  Gw.PutCode(CurCode, CodeSize);
                  if NextCode < 4096 then
                    begin
                      PrefixTbl[NextCode] := CurCode;
                      SuffixTbl[NextCode] := K;
                      AddCode(CurCode, K, NextCode);
                      Inc(NextCode);
                      if (NextCode > (1 shl CodeSize)) and (CodeSize < 12) then
                          Inc(CodeSize);
                    end
                  else
                    begin
                      Gw.PutCode(CLEAR_CODE, CodeSize);
                      ResetDict;
                    end;
                  CurCode := K;
                end;
            end;
          Gw.PutCode(CurCode, CodeSize);
        end;
      Gw.PutCode(EOI_CODE, CodeSize);
      Gw.FlushBits;
      Gw.FlushBlock;
      PutFSByte(Byte(0));     { block terminator }
      PutFSByte(Byte($3B));   { trailer }
    finally
      Gw.Free;
    end;
  finally
    FS.Free;
  end;
end;

{ --------------------------------------------------------------------------- }
{ public export                                                               }
{ --------------------------------------------------------------------------- }
function ImExportRaster(Ras: TMRaster; const FileName: string;
  const FormatStr: string; Quality: Integer; const Matte: TImRGBA;
  out Res: TImExportResult): Boolean;
var
  Fmt: string;
  M: TImRGBA;
  Flat: TMRaster;
  Q: Integer;
  Note: string;
begin
  Res.Ok := False;
  Res.Format := '';
  Res.Bytes := 0;
  Res.Note := '';
  if (Ras = nil) or Ras.IsEmpty then
    begin
      Res.Note := 'empty raster';
      Exit(False);
    end;
  Fmt := ImExportNormalizeFormat(FormatStr);
  if Fmt = '' then
      Fmt := ImExportNormalizeFormat(ExtractFileExt(FileName));
  if Fmt = '' then
      Fmt := 'png';
  Q := EnsureRange(Quality, 1, 100);
  M := Matte;
  EnsureOpaqueMatte(M);
  Flat := nil;
  Note := '';
  try
    try
      if Fmt = 'png' then
        begin
          Ras.SaveToPNGFile(FileName);
          Note := 'RGBA 32-bit PNG with alpha';
        end
      else if Fmt = 'png24' then
        begin
          Flat := FlattenRaster(Ras, M);
          Flat.SaveToPNG24File(FileName);
          Note := 'RGB 24-bit PNG (flattened over matte)';
        end
      else if Fmt = 'webp' then
        begin
          Ras.SaveToWebPFile(FileName);
          Note := 'lossless WebP with alpha';
        end
      else if Fmt = 'webplossy' then
        begin
          Ras.SaveToWebPLossyFile(FileName, Q);
          Note := 'lossy WebP with alpha (quality ' + IntToStr(Q) + ')';
        end
      else if Fmt = 'jpg' then
        begin
          Flat := FlattenRaster(Ras, M);
          Flat.SaveToJpegYCbCrFile(FileName, TJpegQuality(Q));
          Note := 'JPEG (flattened over matte, quality ' + IntToStr(Q) + ')';
        end
      else if Fmt = 'bmp' then
        begin
          Ras.SaveToBmp32File(FileName);
          Note := 'BMP 32-bit with alpha';
        end
      else if Fmt = 'bmp24' then
        begin
          Flat := FlattenRaster(Ras, M);
          Flat.SaveToBmp24File(FileName);
          Note := 'BMP 24-bit (flattened over matte)';
        end
      else if Fmt = 'gif' then
        begin
          WriteGIF(Ras, FileName);
          Note := 'GIF89a (252-colour cube + 1-bit transparency)';
        end
      else if Fmt = 'tga' then
        begin
          WriteTGA(Ras, FileName);
          Note := 'TGA 32-bit BGRA with alpha';
        end
      else
        begin
          Res.Note := 'unsupported export format "' + Fmt + '" (supported: ' + ImExportFormatList + ')';
          Exit(False);
        end;
      Res.Format := Fmt;
      if FileExists(FileName) then
        begin
          with TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone) do
          try
            Res.Bytes := Size;
          finally
            Free;
          end;
        end;
      Res.Note := Note;
      Res.Ok := FileExists(FileName);
      Result := Res.Ok;
    except
      on E: Exception do
        begin
          Res.Ok := False;
          Res.Note := E.Message;
          Result := False;
        end;
    end;
  finally
    if Flat <> nil then
        Flat.Free;
  end;
end;

function ImExportRaster(Ras: TMRaster; const FileName, FormatStr: string;
  Quality: Integer; out Res: TImExportResult): Boolean;
begin
  Result := ImExportRaster(Ras, FileName, FormatStr, Quality,
    ImRGBA(255, 255, 255, 255), Res);
end;

function ImExportAll(Ras: TMRaster; const BaseNoExt: string; Quality: Integer;
  const Matte: TImRGBA; out Files: TImStringArray): Integer;
const
  FMTS: array [0 .. 8] of string = ('png', 'png24', 'webp', 'webplossy',
    'jpg', 'bmp', 'bmp24', 'gif', 'tga');
  SUFFIX: array [0 .. 8] of string = ('png', '24.png', 'webp', 'lossy.webp',
    'jpg', 'bmp', '24.bmp', 'gif', 'tga');
var
  I, N: Integer;
  Fn: string;
  R: TImExportResult;
begin
  SetLength(Files, 0);
  N := 0;
  for I := 0 to High(FMTS) do
    begin
      Fn := BaseNoExt + '.' + SUFFIX[I];
      if ImExportRaster(Ras, Fn, FMTS[I], Quality, Matte, R) then
        begin
          SetLength(Files, N + 1);
          Files[N] := Fn;
          Inc(N);
        end;
    end;
  Result := N;
end;

end.