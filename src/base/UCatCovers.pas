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
 *
 * $URL: https://ultrastardx.svn.sourceforge.net/svnroot/ultrastardx/trunk/src/base/UCatCovers.pas $
 * $Id: UCatCovers.pas 2276 2010-04-22 11:07:24Z whiteshark0 $
 *}

unit UCatCovers;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  UIni,
  UPath;

type
  TCatCovers = class
    protected
      cNames:    array [TSortingType] of array of UTF8String;
      cFiles:    array [TSortingType] of array of IPath;

      function FindCover(Sorting: TSortingType; const Name: UTF8String): IPath; //Returns the Filename of a Cover or PATH_NONE
      function GetLetterCover(Sorting: TSortingType; const Letter: UTF8String): IPath; //Returns a Cover that is drawn by the game or PATH_NONE
    public
      constructor Create;
      procedure Load; //Load Cover aus Cover.ini and Cover Folder
      procedure LoadPath(const CoversPath: IPath);
      procedure Add(Sorting: TSortingType; const Name: UTF8String; const Filename: IPath); //Add a Cover
      function  CoverExists(Sorting: TSortingType; const Name: UTF8String): boolean; //Returns True when a cover with the given Name exists
      function  GetCover(Sorting: TSortingType; const Name: UTF8String): IPath; //Returns the Filename of a Cover
  end;

var
  CatCovers: TCatCovers;

implementation

uses
  IniFiles,
  SysUtils,
  Classes,
  UFilesystem,
  ULetterCovers,
  ULog,
  UMain,
  UUnicodeUtils,
  UPathUtils;

const
  BACKGROUND_NAME = 'Background'; // image behind the drawn letters

constructor TCatCovers.Create;
begin
  inherited;
  Load;
end;

procedure TCatCovers.Load;
var
  I: integer;
  SortType: TSortingType;
begin
  // remove the covers of a previous call
  for SortType := Low(TSortingType) to High(TSortingType) do
  begin
    SetLength(cNames[SortType], 0);
    SetLength(cFiles[SortType], 0);
  end;

  // The first cover with a matching name is used. Start with the last path (user
  // directory), so its covers are preferred to the ones shipped with the game.
  for I := CoverPaths.Count-1 downto 0 do
    LoadPath(CoverPaths[I] as IPath);
end;

(**
 * Load Cover from Cover.ini and Cover Folder
 *)
procedure TCatCovers.LoadPath(const CoversPath: IPath);
var
  Ini: TMemIniFile;
  List: TStringlist;
  I: Integer;
  SortType: TSortingType;
  Filename: IPath;
  Name, TmpName: UTF8String;
  CatCover: IPath;
  Iter: IFileIterator;
  FileInfo: TFileInfo;
begin
  Ini := nil;
  List := nil;

  try
    Ini  := TMemIniFile.Create(CoversPath.Append('covers.ini').ToNative);
    List := TStringlist.Create;

    //Add every Cover in Covers Ini for Every Sorting option
    for SortType := Low(TSortingType) to High(TSortingType) do
    begin
      Ini.ReadSection(ISorting[Ord(SortType)], List);

      for I := 0 to List.Count - 1 do
      begin
        CatCover := Path(Ini.ReadString(ISorting[Ord(SortType)], List.Strings[I], 'NoCover.jpg'));
        Add(SortType, List.Strings[I], CoversPath.Append(CatCover));
      end;
    end;
  finally
    Ini.Free;
    List.Free;
  end;

  //Add Covers from Folder
  Iter := FileSystem.FileFind(CoversPath.Append('*.jpg'), 0);
  while Iter.HasNext do
  begin
    FileInfo := Iter.Next;

    //Add Cover if it doesn't exist for every Section
    Filename := CoversPath.Append(FileInfo.Name);
    Name := FileInfo.Name.SetExtension('').ToUTF8;

    for SortType := Low(TSortingType) to High(TSortingType) do
    begin
      TmpName := Name;
      if (SortType = sTitle) and (UTF8Pos('Title', TmpName) <> 0) then
        UTF8Delete(TmpName, UTF8Pos('Title', TmpName), 5)
      else if (SortType = sArtist) and (UTF8Pos('Artist', TmpName) <> 0) then
        UTF8Delete(TmpName, UTF8Pos('Artist', TmpName), 6);

      if not CoverExists(SortType, TmpName) then
        Add(SortType, TmpName, Filename);
    end;
  end;
end;

  //Add a Cover
procedure TCatCovers.Add(Sorting: TSortingType; const Name: UTF8String; const Filename: IPath);
begin
  if Filename.IsFile then //If Exists -> Add
  begin
    SetLength(CNames[Sorting], Length(CNames[Sorting]) + 1);
    SetLength(CFiles[Sorting], Length(CNames[Sorting]) + 1);

    CNames[Sorting][high(cNames[Sorting])] := UTF8Uppercase(Name);
    CFiles[Sorting][high(cNames[Sorting])] := FileName;
  end;
end;

  //Returns True when a cover with the given Name exists
function TCatCovers.CoverExists(Sorting: TSortingType; const Name: UTF8String): boolean;
var
  I: Integer;
  UpperName: UTF8String;
begin
  Result := False;
  UpperName := UTF8Uppercase(Name); //Case Insensitiv

  for I := 0 to high(cNames[Sorting]) do
  begin
    if (cNames[Sorting][I] = UpperName) then //Found Name
    begin
      Result := true;
      break; //Break For Loop
    end;
  end;
end;

  //Returns a Cover with the letter drawn on the background of this Sorting
function TCatCovers.GetLetterCover(Sorting: TSortingType; const Letter: UTF8String): IPath;
begin
  Result := PATH_NONE;
  if (not (Sorting in [sArtist, sTitle])) or
     (LengthUTF8(Letter) <> 1) or
     (not CoverExists(Sorting, BACKGROUND_NAME)) then
    Exit;

  if (Letter = '#') then // category for numbers and some punctuation chars
    Result := ULetterCovers.GetLetterCover(FindCover(Sorting, BACKGROUND_NAME), '0-9')
  else
    Result := ULetterCovers.GetLetterCover(FindCover(Sorting, BACKGROUND_NAME), Letter);
end;

  //Returns the Filename of a Cover or PATH_NONE
function TCatCovers.FindCover(Sorting: TSortingType; const Name: UTF8String): IPath;
var
  I: Integer;
  UpperName: UTF8String;
begin
  Result := PATH_NONE;
  UpperName := UTF8Uppercase(Name);

  for I := 0 to high(cNames[Sorting]) do
  begin
    if cNames[Sorting][I] = UpperName then
    begin
      Result := cFiles[Sorting][I];
      Break;
    end;
  end;
end;

  //Returns the Filename of a Cover, a drawn letter or the default Cover
function TCatCovers.GetCover(Sorting: TSortingType; const Name: UTF8String): IPath;
var
  I: Integer;
  NoCoverPath: IPath;
begin
  Result := FindCover(Sorting, Name);

  if (Result.IsUnset) then
    Result := GetLetterCover(Sorting, Name);

  //No Cover
  if (Result.IsUnset) then
  begin
    for I := CoverPaths.Count-1 downto 0 do
    begin
      NoCoverPath := (CoverPaths[I] as IPath).Append('NoCover.jpg');
      if (NoCoverPath.IsFile) then
      begin
        Result := NoCoverPath;
        Break;
      end;
    end;
  end;
end;

end.