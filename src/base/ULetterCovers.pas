{* UltraStar Deluxe - Karaoke Game
 *
 * UltraStar Deluxe is the legal property of its developers, whose names
 * are too numerous to list here. Please refer to the COPYRIGHT
 * file distributed with this source distribution.
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License
 * as published by the Free Software Foundation; either version 2
 * of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; see the file COPYING. If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 *}

unit ULetterCovers;

{*
 * Covers of the categories that consist of a single letter. They are not
 * stored as files: the letter is drawn on a background image with the bold font
 * of the game as soon as the cover is loaded as texture.
 *
 * Such a cover is identified by a name that looks like a path, so it can be used
 * in the same way as the filename of a normal cover.
 *}

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  sdl2,
  UPath;

{**
 * Returns the name of the cover that shows Text on the image Background.
 * The result is PATH_NONE if the fonts of the game do not contain the text.
 *}
function GetLetterCover(const Background: IPath; const Text: UTF8String): IPath;

{** True if Name was returned by GetLetterCover. *}
function IsLetterCover(const Name: IPath): boolean;

{** Draws a cover, nil on errors. The caller has to free the surface. *}
function CreateLetterCover(const Name: IPath): PSDL_Surface;

implementation

uses
  Math,
  SysUtils,
  freetype,
  UFont,
  UImage,
  ULog,
  UText,
  UUnicodeUtils;

const
  NAME_PREFIX = 'lettercover:';

  // sizes relative to the height of the background
  FONT_SIZE     = 0.68;
  EMBOLDEN      = 0.016; // makes the letter more bold
  OUTLINE_WIDTH = 0.018; // white border around the letter
  CENTER_Y      = 0.53;  // vertical center of the capital letters
  MAX_WIDTH     = 0.80;
  MAX_HEIGHT    = 0.86;
  CAP_HEIGHT    = 0.714; // of the font, relative to its size

type
  TLetterCover = record
    Name:       IPath;
    Background: IPath;
    Text:       UTF8String;
  end;

  TPlacedGlyph = record
    Glyph: FT_Glyph;
    X:     integer; // position in 1/64 pixels
  end;

var
  Covers:      array of TLetterCover;
  Faces:       array of TFTFontFace; // released together with the FreeType library
  FacesLoaded: boolean = false;

procedure LoadFaces;
var
  Files: TFontFileArray;
  I: integer;
begin
  if FacesLoaded then
    Exit;
  FacesLoaded := true;

  Files := GetFontFiles(0, ftBold);
  for I := 0 to High(Files) do
  begin
    try
      SetLength(Faces, Length(Faces) + 1);
      Faces[High(Faces)] := TFTFontFace.Create(Files[I], 64);
    except
      on E: EFontError do
      begin
        SetLength(Faces, Length(Faces) - 1);
        Log.LogError(E.Message, 'ULetterCovers.LoadFaces');
      end;
    end;
  end;
end;

// returns the first font that contains the character or nil
function FindFace(Ch: UCS4Char): TFTFontFace;
var
  I: integer;
begin
  LoadFaces;
  for I := 0 to High(Faces) do
  begin
    if (FT_Get_Char_Index(Faces[I].Data, Ch) <> 0) then
    begin
      Result := Faces[I];
      Exit;
    end;
  end;
  Result := nil;
end;

function FindCover(const Name: IPath): integer;
var
  I: integer;
begin
  Result := -1;
  if (Name = nil) then
    Exit;
  for I := 0 to High(Covers) do
  begin
    if Covers[I].Name.Equals(Name) then
    begin
      Result := I;
      Exit;
    end;
  end;
end;

function GetLetterCover(const Background: IPath; const Text: UTF8String): IPath;
var
  Chars: UCS4String;
  I: integer;
  Name: UTF8String;
begin
  Result := PATH_NONE;

  // Note: the last element is the terminating zero
  Chars := UTF8ToUCS4String(Text);
  if (Length(Chars) < 2) then
    Exit;

  // the text itself could contain characters with a special meaning in paths
  Name := NAME_PREFIX;
  for I := 0 to High(Chars) - 1 do
  begin
    if (FindFace(Chars[I]) = nil) then
      Exit;
    Name := Name + IntToHex(Chars[I], 4) + '-';
  end;

  Result := Path(Name + Background.ToUTF8);
  if (FindCover(Result) = -1) then
  begin
    SetLength(Covers, Length(Covers) + 1);
    Covers[High(Covers)].Name := Result;
    Covers[High(Covers)].Background := Background;
    Covers[High(Covers)].Text := Text;
  end;
end;

function IsLetterCover(const Name: IPath): boolean;
begin
  Result := (FindCover(Name) <> -1);
end;

// blends a color into the surface (RGB24) using the glyph as alpha channel
procedure DrawGlyph(Surface: PSDL_Surface; const Source: TPlacedGlyph;
    BaseX, BaseY, Radius: integer; Color: byte);
var
  Glyph: FT_Glyph;
  Stroker: FT_Stroker;
  Bitmap: PFT_Bitmap;
  Origin: FT_Vector;
  X, Y, PosX, PosY, C: integer;
  Alpha: integer;
  Line, Pixel: PByte;
begin
  if (FT_Glyph_Copy(Source.Glyph, Glyph) <> 0) then
    raise EFontError.Create('FT_Glyph_Copy failed');
  try
    if (FT_Stroker_New(TFreeType.GetLibrary(), Stroker) <> 0) then
      raise EFontError.Create('FT_Stroker_New failed');
    try
      FT_Stroker_Set(Stroker, Radius, FT_STROKER_LINECAP_ROUND, FT_STROKER_LINEJOIN_ROUND, 0);
      if (FT_Glyph_StrokeBorder(Glyph, Stroker, FT_FALSE, 1) <> 0) then
        raise EFontError.Create('FT_Glyph_StrokeBorder failed');
    finally
      FT_Stroker_Done(Stroker);
    end;

    Origin.x := BaseX + Source.X;
    Origin.y := 0;
    if (FT_Glyph_To_Bitmap(Glyph, FT_RENDER_MODE_NORMAL, @Origin, 1) <> 0) then
      raise EFontError.Create('FT_Glyph_To_Bitmap failed');

    Bitmap := @FT_BitmapGlyph(Glyph)^.bitmap;
    for Y := 0 to integer(Bitmap.rows) - 1 do
    begin
      PosY := BaseY - FT_BitmapGlyph(Glyph)^.top + Y;
      if (PosY < 0) or (PosY >= Surface.h) then
        Continue;

      Line := PByte(Bitmap.buffer);
      Inc(Line, Y * Bitmap.pitch);
      for X := 0 to integer(Bitmap.width) - 1 do
      begin
        PosX := FT_BitmapGlyph(Glyph)^.left + X;
        if (PosX < 0) or (PosX >= Surface.w) then
          Continue;

        Alpha := Line[X];
        Pixel := PByte(Surface.pixels);
        Inc(Pixel, PosY * Surface.pitch + PosX * 3);
        for C := 0 to 2 do
          Pixel[C] := (Pixel[C] * (255 - Alpha) + Color * Alpha) div 255;
      end;
    end;
  finally
    FT_Done_Glyph(Glyph);
  end;
end;

procedure DrawText(Surface: PSDL_Surface; const Text: UTF8String);
var
  Chars: UCS4String;
  Glyphs: array of TPlacedGlyph;
  Face: TFTFontFace;
  Box, GlyphBox: FT_BBox;
  Size, NewSize, Border, Advance, BaseX, BaseY: integer;
  Pass, I: integer;

  procedure FreeGlyphs;
  var
    J: integer;
  begin
    for J := 0 to High(Glyphs) do
      FT_Done_Glyph(Glyphs[J].Glyph);
    SetLength(Glyphs, 0);
  end;

begin
  Chars := UTF8ToUCS4String(Text);
  Size := Round(Surface.h * FONT_SIZE);
  Border := Round(Surface.h * (EMBOLDEN + OUTLINE_WIDTH) * 64);

  try
    // the second pass is only needed if the text is too large
    for Pass := 1 to 2 do
    begin
      Advance := 0;
      Box.xMin := MaxInt;
      Box.yMin := MaxInt;
      Box.xMax := -MaxInt;
      Box.yMax := -MaxInt;

      for I := 0 to High(Chars) - 1 do
      begin
        Face := FindFace(Chars[I]);
        if (Face = nil) or
           (FT_Set_Pixel_Sizes(Face.Data, 0, Size) <> 0) or
           (FT_Load_Glyph(Face.Data, FT_Get_Char_Index(Face.Data, Chars[I]),
                          FT_LOAD_NO_HINTING or FT_LOAD_NO_BITMAP) <> 0) then
          raise EFontError.Create('Could not load a glyph of "' + Text + '"');

        SetLength(Glyphs, Length(Glyphs) + 1);
        if (FT_Get_Glyph(Face.Data^.glyph, Glyphs[High(Glyphs)].Glyph) <> 0) then
        begin
          SetLength(Glyphs, Length(Glyphs) - 1);
          raise EFontError.Create('FT_Get_Glyph failed');
        end;
        Glyphs[High(Glyphs)].X := Advance;

        FT_Glyph_Get_CBox(Glyphs[High(Glyphs)].Glyph, FT_GLYPH_BBOX_UNSCALED, GlyphBox);
        Box.xMin := Min(Box.xMin, GlyphBox.xMin + Advance);
        Box.xMax := Max(Box.xMax, GlyphBox.xMax + Advance);
        Box.yMin := Min(Box.yMin, GlyphBox.yMin);
        Box.yMax := Max(Box.yMax, GlyphBox.yMax);

        Inc(Advance, Face.Data^.glyph^.advance.x + 2 * Round(Surface.h * EMBOLDEN * 64));
      end;

      if (Pass = 2) or (Box.xMax <= Box.xMin) or (Box.yMax <= Box.yMin) then
        Break;

      NewSize := Floor(Size * Min(
          (Surface.w * MAX_WIDTH  * 64 - 2 * Border) / (Box.xMax - Box.xMin),
          (Surface.h * MAX_HEIGHT * 64 - 2 * Border) / (Box.yMax - Box.yMin)));
      if (NewSize >= Size) then
        Break;
      Size := Max(NewSize, 1);
      FreeGlyphs;
    end;

    BaseX := Surface.w * 32 - (Box.xMin + Box.xMax) div 2;

    // All capital letters have the same baseline. It is only moved if an accent
    // or a descender would be too close to the edge of the image.
    BaseY := Round(Surface.h * CENTER_Y + Size * CAP_HEIGHT / 2);
    BaseY := Max(BaseY, Ceil(Surface.h * (1 - MAX_HEIGHT) / 2 + (Box.yMax + Border) / 64));
    BaseY := Min(BaseY, Floor(Surface.h * (1 + MAX_HEIGHT) / 2 + (Box.yMin - Border) / 64));

    for I := 0 to High(Glyphs) do
      DrawGlyph(Surface, Glyphs[I], BaseX, BaseY, Border, 255);
    for I := 0 to High(Glyphs) do
      DrawGlyph(Surface, Glyphs[I], BaseX, BaseY, Round(Surface.h * EMBOLDEN * 64), 0);
  finally
    FreeGlyphs;
  end;
end;

function CreateLetterCover(const Name: IPath): PSDL_Surface;
var
  Index: integer;
  Image: PSDL_Surface;
begin
  Result := nil;
  Index := FindCover(Name);
  if (Index = -1) then
    Exit;

  Image := LoadImage(Covers[Index].Background);
  if (Image = nil) then
    Exit;
  Result := SDL_ConvertSurfaceFormat(Image, SDL_PIXELFORMAT_RGB24, 0);
  SDL_FreeSurface(Image);
  if (Result = nil) then
    Exit;

  try
    DrawText(Result, Covers[Index].Text);
  except
    // keep the background, the name of the category is shown below the cover
    on E: EFontError do
      Log.LogError(E.Message, 'ULetterCovers.CreateLetterCover');
  end;
end;

end.
