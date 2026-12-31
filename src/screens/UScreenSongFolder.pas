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
 *}

unit UScreenSongFolder;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  UDisplay,
  UFiles,
  UMenu,
  UMusic,
  USong,
  UThemes,
  sdl2,
  SysUtils;

type
  TSongFolderEntry = record
    Folder:  UTF8String; // value for Ini.SongFolder, empty for all songs
    Caption: UTF8String;
    Count:   integer;
  end;

  { Preselection of the songs by the first folder below the song directory.
    It is shown in front of the song selection, party mode and jukebox. }
  TScreenSongFolder = class(TMenu)
    private
      Entries:      array of TSongFolderEntry; // the first one is "all songs"
      EntriesVersion: cardinal;                // Songs.ListVersion of Entries
      Offset:       integer;                   // entry shown in the first row
      NextScreen:   PMenu;
      TextPosition: integer;

      procedure UpdateEntries;
      procedure UpdateRows;
      function  GetSelected: integer;
      procedure SelectEntry(Index: integer);
      procedure ApplyFolder(const Folder: UTF8String);
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean; override;
      procedure OnShow; override;

      // false if there is nothing to choose from
      function  IsAvailable: boolean;
      // sets the screen that is shown after a folder was chosen and returns
      // the screen to show now: this one, or Target if there is only one folder
      function  Prepare(Target: PMenu): PMenu;
  end;

const
  ID='ID_082';   //for help system

implementation

uses
  Classes,
  UGraphic,
  UHelp,
  UCommon,
  UIni,
  ULanguage,
  ULog,
  UPlaylist,
  UScreenSong,
  USongs,
  UUnicodeUtils;

const
  ROW_COUNT          = 8;
  ROW_DISTANCE       = 50;
  MAX_CAPTION_LENGTH = 45;

function TScreenSongFolder.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if (PressedDown) then
  begin // Key Down
    // check normal keys
    case PressedKey of
      SDLK_Q:
        begin
          Result := false;
          Exit;
        end;
    end;

    // check special keys
    case PressedKey of
      SDLK_ESCAPE,
      SDLK_BACKSPACE:
        begin
          AudioPlayback.PlaySound(SoundLib.Back);
          FadeTo(@ScreenMain);
        end;

      SDLK_TAB:
        begin
          ScreenPopupHelp.ShowPopup();
        end;

      SDLK_RETURN:
        begin
          ApplyFolder(Entries[GetSelected].Folder);
          FadeTo(NextScreen, SoundLib.Start);
        end;

      SDLK_DOWN:
        begin
          if (GetSelected = High(Entries)) then
            SelectEntry(0)
          else
            SelectEntry(GetSelected + 1);
        end;

      SDLK_UP:
        begin
          if (GetSelected = 0) then
            SelectEntry(High(Entries))
          else
            SelectEntry(GetSelected - 1);
        end;

      SDLK_PAGEDOWN: SelectEntry(GetSelected + ROW_COUNT);
      SDLK_PAGEUP:   SelectEntry(GetSelected - ROW_COUNT);
      SDLK_HOME:     SelectEntry(0);
      SDLK_END:      SelectEntry(High(Entries));
    end;
  end;
end;

function TScreenSongFolder.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
begin
  if BtnDown and (MouseButton = SDL_BUTTON_WHEELDOWN) then
  begin
    Result := true;
    SelectEntry(GetSelected + 1);
  end
  else if BtnDown and (MouseButton = SDL_BUTTON_WHEELUP) then
  begin
    Result := true;
    SelectEntry(GetSelected - 1);
  end
  else
    Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

constructor TScreenSongFolder.Create;
var
  I, Row: integer;
begin
  inherited Create;

  NextScreen := @ScreenSong;
  Offset := 0;

  LoadFromTheme(Theme.SongFolder);
  TextPosition := AddText(Theme.SongFolder.TextPosition);

  for I := 0 to ROW_COUNT - 1 do
  begin
    Row := AddButton(Theme.SongFolder.ButtonFolder);
    Button[Row].Y := Theme.SongFolder.ButtonFolder.Y + I * ROW_DISTANCE;
  end;

  Interaction := 0;
end;

// sorts names with a leading underscore first like the file managers do
function CompareCaptions(const A, B: UTF8String): integer;
var
  PrefixA, PrefixB: boolean;
begin
  PrefixA := (Copy(A, 1, 1) = '_');
  PrefixB := (Copy(B, 1, 1) = '_');
  if (PrefixA = PrefixB) then
    Result := UTF8CompareText(A, B)
  else if PrefixA then
    Result := -1
  else
    Result := 1;
end;

procedure TScreenSongFolder.UpdateEntries;
var
  I, KeyIndex, EntryIndex: integer;
  CurSong: TSong;
  Key:     UTF8String;
  Keys:    TStringList; // folder names in upper case, Objects: index in Entries

  procedure SortEntries(Left, Right: integer);
  var
    L, R:  integer;
    Pivot: UTF8String;
    Entry: TSongFolderEntry;
  begin
    while (Left < Right) do
    begin
      L := Left;
      R := Right;
      Pivot := Entries[(Left + Right) div 2].Caption;
      repeat
        while (CompareCaptions(Entries[L].Caption, Pivot) < 0) do
          Inc(L);
        while (CompareCaptions(Entries[R].Caption, Pivot) > 0) do
          Dec(R);
        if (L <= R) then
        begin
          Entry := Entries[L];
          Entries[L] := Entries[R];
          Entries[R] := Entry;
          Inc(L);
          Dec(R);
        end;
      until (L > R);

      // use recursion for the smaller part only
      if (R - Left < Right - L) then
      begin
        SortEntries(Left, R);
        Left := L;
      end
      else
      begin
        SortEntries(L, Right);
        Right := R;
      end;
    end;
  end;

begin
  // the folders only change if the songs are loaded again
  if (Length(Entries) > 0) and (EntriesVersion = Songs.ListVersion) then
    Exit;
  EntriesVersion := Songs.ListVersion;

  SetLength(Entries, 1);
  Entries[0].Folder  := '';
  Entries[0].Caption := Language.Translate('PARTY_PLAYLIST_ALL');
  Entries[0].Count   := Songs.SongList.Count;

  Keys := TStringList.Create;
  try
    Keys.CaseSensitive := true;
    Keys.UseLocale := false;
    Keys.Sorted := true;

    for I := 0 to Songs.SongList.Count - 1 do
    begin
      CurSong := TSong(Songs.SongList[I]);
      Key := UTF8UpperCase(CurSong.Folder);

      if Keys.Find(Key, KeyIndex) then
      begin
        EntryIndex := PtrInt(Keys.Objects[KeyIndex]);
        Inc(Entries[EntryIndex].Count);
        Continue;
      end;

      EntryIndex := Length(Entries);
      SetLength(Entries, EntryIndex + 1);
      Keys.AddObject(Key, TObject(PtrInt(EntryIndex)));

      Entries[EntryIndex].Folder  := CurSong.Folder;
      Entries[EntryIndex].Caption := CurSong.Folder;
      Entries[EntryIndex].Count   := 1;

      // songs directly in the song dir have its full path as folder
      if (Pos(PathDelim, CurSong.Folder) > 0) then
        Entries[EntryIndex].Caption := Language.Translate('SONG_FOLDER_NONE')
      else if (LengthUTF8(CurSong.Folder) > MAX_CAPTION_LENGTH) then
        Entries[EntryIndex].Caption := UTF8Copy(CurSong.Folder, 1, MAX_CAPTION_LENGTH) + '...';
    end;
  finally
    Keys.Free;
  end;

  // the first entry (all songs) stays at the top
  SortEntries(1, High(Entries));
end;

procedure TScreenSongFolder.UpdateRows;
var
  I: integer;
begin
  for I := 0 to High(Button) do
  begin
    Button[I].Visible := (Offset + I <= High(Entries));
    if Button[I].Visible then
    begin
      Button[I].Text[0].Text := Entries[Offset + I].Caption;
      Button[I].Text[1].Text := IntToStr(Entries[Offset + I].Count);
    end;
  end;

  Text[TextPosition].Visible := (Length(Entries) > ROW_COUNT);
  Text[TextPosition].Text := Format('%d/%d', [GetSelected + 1, Length(Entries)]);
end;

function TScreenSongFolder.GetSelected: integer;
begin
  Result := Offset + Interaction;
  if (Result > High(Entries)) then
    Result := High(Entries);
  if (Result < 0) then
    Result := 0;
end;

procedure TScreenSongFolder.SelectEntry(Index: integer);
begin
  if (Index > High(Entries)) then
    Index := High(Entries);
  if (Index < 0) then
    Index := 0;

  // scroll as little as possible
  if (Index < Offset) then
    Offset := Index
  else if (Index >= Offset + ROW_COUNT) then
    Offset := Index - ROW_COUNT + 1;

  Interaction := Index - Offset;
  UpdateRows;
end;

// rebuilds the song selection, similar to UGraphic.ReloadSongsIfRequested
// but without reading the song files again
procedure TScreenSongFolder.ApplyFolder(const Folder: UTF8String);
var
  I: integer;
begin
  if (UTF8CompareText(Folder, CatSongs.ActiveFolder) = 0) then
    Exit;

  Ini.SongFolder := Folder;
  Ini.SaveSongFolder;

  FreeAndNil(ScreenSong);

  // category buttons are only referenced by CatSongs
  for I := 0 to High(CatSongs.Song) do
    if CatSongs.Song[I].Main then
      CatSongs.Song[I].Free;
  SetLength(CatSongs.Song, 0);
  CatSongs.Selected := 0;

  // TScreenSong.Create modifies Theme.Song (list row positions), reset it
  Theme.ThemeSongReload;
  ScreenSong := TScreenSong.Create;
  ScreenSong.Mode := smNormal;

  // the playlists store indices into CatSongs
  if (PlaylistMan <> nil) then
  begin
    PlaylistMan.CurPlayList := -1;
    PlaylistMan.SongListReloaded;
  end;
end;

procedure TScreenSongFolder.OnShow;
var
  I, Target: integer;
begin
  inherited;

  if not Help.SetHelpID(ID) then
    Log.LogWarn('No Entry for Help-ID ' + ID, 'ScreenSongFolder');

  UpdateEntries;

  // select the current folder
  Target := 0;
  for I := 1 to High(Entries) do
  begin
    if (UTF8CompareText(Entries[I].Folder, CatSongs.ActiveFolder) = 0) then
      Target := I;
  end;
  Offset := 0;
  SelectEntry(Target);
end;

function TScreenSongFolder.IsAvailable: boolean;
begin
  // disabled in the options, or missing in a theme that is not based on the
  // default theme
  if (Ini.SongFolderMenu = 0) or
     (Length(Theme.SongFolder.ButtonFolder.Text) < 2) then
  begin
    Result := false;
    Exit;
  end;

  UpdateEntries;
  Result := (Length(Entries) > 2);
end;

function TScreenSongFolder.Prepare(Target: PMenu): PMenu;
begin
  NextScreen := Target;
  if IsAvailable then
    Result := @ScreenSongFolder
  else
    Result := Target;
end;

end.
