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

unit UScreenFileEncodingList;

interface

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{$I switches.inc}

uses
  sdl2,
  SysUtils,
  UFileEncoding,
  UMenu,
  UMusic,
  UPath,
  UThemes;

type
  { Shows the files found by the file encoding tool or its backups. }
  TScreenFileEncodingList = class(TMenu)
    private
      Backups:      TEncodingBackupArray;
      BackupMode:   boolean;
      ReturnScreen: PMenu;
      ShownFiles:   array of integer; // indices of the files that match the filter
      Filter:       integer;          // 0: only found files, 1: all files
      Selected:     integer;          // selected entry of the list
      Offset:       integer;          // entry shown in the first row
      TextTitle:    integer;
      TextPosition: integer;
      TextDetails:  integer;

      function  GetCount: integer;
      function  GetFile(Index: integer): TEncodingFile;
      function  OnRow: boolean;
      procedure UpdateFilter;
      procedure SelectEntry(Index: integer);
      procedure UpdateRows;
      procedure Navigate(Down: boolean);
      procedure Choose;
      procedure ToggleAll;
      procedure ChangeEncoding(Step: integer);
      procedure Continue;
      procedure Leave;
    public
      constructor Create; override;
      function ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean; override;
      function ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean; override;
      procedure SetInteraction(Num: integer); override;
      procedure OnShow; override;

      // the parameter is the screen that is shown after "cancel"
      procedure ShowFiles(AReturnScreen: PMenu);
      // false if there is no backup
      function  ShowBackups(const BaseDir: IPath): boolean;

      procedure Convert;
      procedure RestoreSelected;
  end;

const
  ID='ID_084';   //for help system

implementation

uses
  UCommon,
  UGraphic,
  UHelp,
  UIni,
  ULanguage,
  ULog,
  UScreenFileEncoding;

const
  ROW_COUNT          = 7;
  ROW_DISTANCE       = 44;
  MAX_CAPTION_LENGTH = 46;
  MAX_DETAIL_LENGTH  = 80;

  // interactions
  INT_FILTER   = 0;
  INT_ROW      = 1; // first row
  INT_CONTINUE = INT_ROW + ROW_COUNT;
  INT_CANCEL   = INT_CONTINUE + 1;

  // buttons
  BUTTON_CONTINUE = ROW_COUNT;
  BUTTON_CANCEL   = BUTTON_CONTINUE + 1;

procedure OnRestorePopup(Value: boolean; Data: Pointer);
begin
  if Value then
    ScreenFileEncodingList.RestoreSelected;
end;

procedure OnConvertPopup(Value: boolean; Data: Pointer);
begin
  if Value then
    ScreenFileEncodingList.Convert;
end;

constructor TScreenFileEncodingList.Create;
var
  I, Row: integer;
begin
  inherited Create;

  Offset := 0;
  Selected := 0;
  Filter := 0;
  BackupMode := false;
  ReturnScreen := @ScreenFileEncoding;

  LoadFromTheme(Theme.FileEncodingList);
  TextTitle    := AddText(Theme.FileEncodingList.TextTitle);
  TextPosition := AddText(Theme.FileEncodingList.TextPosition);
  TextDetails  := AddText(Theme.FileEncodingList.TextDetails);

  // the order has to match the constants above
  AddSelectSlide(Theme.FileEncodingList.SelectFilter, Filter,
    [Language.Translate('FILE_ENCODING_FILTER_FOUND'), Language.Translate('FILE_ENCODING_FILTER_ALL')]);
  for I := 0 to ROW_COUNT - 1 do
  begin
    Row := AddButton(Theme.FileEncodingList.ButtonRow);
    Button[Row].Y := Theme.FileEncodingList.ButtonRow.Y + I * ROW_DISTANCE;
  end;
  AddButton(Theme.FileEncodingList.ButtonContinue);
  AddButton(Theme.FileEncodingList.ButtonCancel);

  Interaction := INT_ROW;
end;

function TScreenFileEncodingList.ParseInput(PressedKey: cardinal; CharCode: UCS4Char; PressedDown: boolean): boolean;
begin
  Result := true;
  if not PressedDown then
    Exit;

  case PressedKey of
    SDLK_Q:
      Result := false;

    SDLK_ESCAPE,
    SDLK_BACKSPACE:
      Leave;

    SDLK_TAB:
      ScreenPopupHelp.ShowPopup();

    SDLK_RETURN:
      begin
        if OnRow then
          Choose
        else if (Interaction = INT_CONTINUE) then
          Continue
        else if (Interaction = INT_CANCEL) then
          Leave;
      end;

    SDLK_SPACE:
      if OnRow then
        Choose;

    SDLK_A:
      ToggleAll;

    SDLK_DOWN: Navigate(true);
    SDLK_UP:   Navigate(false);

    SDLK_RIGHT,
    SDLK_LEFT:
      begin
        if (Interaction = INT_FILTER) then
        begin
          AudioPlayback.PlaySound(SoundLib.Option);
          if (PressedKey = SDLK_RIGHT) then
            InteractInc
          else
            InteractDec;
          UpdateFilter;
        end
        else if OnRow then
        begin
          if (PressedKey = SDLK_RIGHT) then
            ChangeEncoding(1)
          else
            ChangeEncoding(-1);
        end
        else if (Interaction = INT_CONTINUE) then
          Interaction := INT_CANCEL
        else if Button[BUTTON_CONTINUE].Visible then
          Interaction := INT_CONTINUE;
      end;

    SDLK_PAGEDOWN:
      if OnRow and (Selected = GetCount - 1) then
        Navigate(true)
      else
        SelectEntry(Selected + ROW_COUNT);
    SDLK_PAGEUP: SelectEntry(Selected - ROW_COUNT);
    SDLK_HOME:   SelectEntry(0);
    SDLK_END:    SelectEntry(GetCount - 1);
  end;
end;

// The list can be longer than the screen, so the default navigation is not
// possible.
procedure TScreenFileEncodingList.Navigate(Down: boolean);
begin
  if OnRow then
  begin
    if Down and (Selected < GetCount - 1) then
      SelectEntry(Selected + 1)
    else if not Down and (Selected > 0) then
      SelectEntry(Selected - 1)
    else if Down and Button[BUTTON_CONTINUE].Visible then
      Interaction := INT_CONTINUE
    else if not Down and SelectsS[0].Visible then
      Interaction := INT_FILTER
    else
      Interaction := INT_CANCEL;
  end
  else if (Interaction = INT_FILTER) then
  begin
    if Down and (GetCount > 0) then
      SelectEntry(0)
    else if Button[BUTTON_CONTINUE].Visible then
      Interaction := INT_CONTINUE
    else
      Interaction := INT_CANCEL;
  end
  else // continue and cancel are next to each other
  begin
    if not Down and (GetCount > 0) then
      SelectEntry(GetCount - 1)
    else if SelectsS[0].Visible then
      Interaction := INT_FILTER
    else
      SelectEntry(0);
  end;
end;

function TScreenFileEncodingList.ParseMouse(MouseButton: integer; BtnDown: boolean; X, Y: integer): boolean;
begin
  if BtnDown and (MouseButton = SDL_BUTTON_WHEELDOWN) then
  begin
    Result := true;
    SelectEntry(Selected + 1);
  end
  else if BtnDown and (MouseButton = SDL_BUTTON_WHEELUP) then
  begin
    Result := true;
    SelectEntry(Selected - 1);
  end
  else
    Result := inherited ParseMouse(MouseButton, BtnDown, X, Y);
end;

function TScreenFileEncodingList.OnRow: boolean;
begin
  Result := (Interaction >= INT_ROW) and (Interaction < INT_ROW + ROW_COUNT);
end;

// also called if the mouse moves to another row
procedure TScreenFileEncodingList.SetInteraction(Num: integer);
begin
  inherited SetInteraction(Num);
  // not while the screen is created
  if (Length(Button) > BUTTON_CANCEL) and OnRow and (Selected <> Offset + Num - INT_ROW) and
     (Offset + Num - INT_ROW < GetCount) then
  begin
    Selected := Offset + Num - INT_ROW;
    UpdateRows;
  end;
end;

procedure TScreenFileEncodingList.OnShow;
begin
  inherited;

  if not Help.SetHelpID(ID) then
    Log.LogWarn('No Entry for Help-ID ' + ID, 'ScreenFileEncodingList');
end;

procedure TScreenFileEncodingList.ShowFiles(AReturnScreen: PMenu);
begin
  BackupMode := false;
  ReturnScreen := AReturnScreen;
  Text[TextTitle].Text := Language.Translate('FILE_ENCODING_LIST_FILES');
  SelectsS[0].Visible := true;
  SelectsS[0].SelectedOption := 0;
  Filter := 0;
  Button[BUTTON_CONTINUE].Visible := true;
  UpdateFilter;
  SelectEntry(0);
end;

function TScreenFileEncodingList.ShowBackups(const BaseDir: IPath): boolean;
begin
  Backups := FindBackups(BaseDir);
  Result := (Length(Backups) > 0);
  if Result then
  begin
    BackupMode := true;
    ReturnScreen := @ScreenFileEncoding;
    Text[TextTitle].Text := Language.Translate('FILE_ENCODING_LIST_BACKUPS');
    SelectsS[0].Visible := false;
    Button[BUTTON_CONTINUE].Visible := false;
    SelectEntry(0);
  end;
end;

procedure TScreenFileEncodingList.UpdateFilter;
var
  I, Count: integer;
begin
  SetLength(ShownFiles, ScreenFileEncoding.Tool.FileCount);
  Count := 0;
  for I := 0 to High(ShownFiles) do
  begin
    if (Filter = 1) or (ScreenFileEncoding.Tool.Files[I].Info.Status in [fsConvert, fsUncertain]) then
    begin
      ShownFiles[Count] := I;
      Inc(Count);
    end;
  end;
  SetLength(ShownFiles, Count);
  Selected := 0;
  Offset := 0;
  UpdateRows;
end;

function TScreenFileEncodingList.GetCount: integer;
begin
  if BackupMode then
    Result := Length(Backups)
  else
    Result := Length(ShownFiles);
end;

function TScreenFileEncodingList.GetFile(Index: integer): TEncodingFile;
begin
  Result := ScreenFileEncoding.Tool.Files[ShownFiles[Index]];
end;

procedure TScreenFileEncodingList.SelectEntry(Index: integer);
begin
  if (Index > GetCount - 1) then
    Index := GetCount - 1;
  if (Index < 0) then
    Index := 0;

  // scroll as little as possible
  if (Index < Offset) then
    Offset := Index
  else if (Index >= Offset + ROW_COUNT) then
    Offset := Index - ROW_COUNT + 1;

  Selected := Index;
  Interaction := INT_ROW + Index - Offset;
  UpdateRows;
end;

procedure TScreenFileEncodingList.UpdateRows;
var
  I, Index: integer;
  Item: TEncodingFile;
  Mark, Encoding, Details: UTF8String;
begin
  for I := 0 to ROW_COUNT - 1 do
  begin
    Index := Offset + I;
    Button[I].Visible := (Index < GetCount);
    if not Button[I].Visible or (Length(Button[I].Text) < 2) then
      System.Continue;

    if BackupMode then
    begin
      Button[I].Text[0].Text := StringReplace(Backups[Index].Dir.GetName().ToUTF8(), '_', '   ', []);
      Button[I].Text[1].Text := Format(Language.Translate('FILE_ENCODING_FILE_COUNT'), [Backups[Index].Count]);
    end
    else
    begin
      Item := GetFile(Index);
      Mark := '[  ] ';
      Encoding := FileEncodingName(Item.Encoding);
      case Item.Info.Status of
        fsOK:
          begin
            Mark := '';
            Encoding := 'OK';
          end;
        fsUnreadable:
          begin
            Mark := '';
            Encoding := Language.Translate('FILE_ENCODING_ROW_UNREADABLE');
          end;
        fsUncertain:
          Encoding := Encoding + ' ?';
        else
          // only a detail is wrong
          if (Item.Info.WrongTag <> '') then
            Encoding := '#ENCODING:' + ShortenText(Item.Info.WrongTag, 12)
          else if (Item.Encoding = feUTF8) then
            Encoding := 'UTF-8 BOM';
      end;
      if Item.Selected then
        Mark := '[x] ';
      if (Item.Text.Artist <> '') then
        Details := Item.Text.Artist + ' - ' + Item.Text.Title
      else
        Details := Item.Text.Title;
      Button[I].Text[0].Text := Mark + ShortenText(Details, MAX_CAPTION_LENGTH);
      Button[I].Text[1].Text := Encoding;
    end;
  end;

  if BackupMode then
    Text[TextPosition].Text := Format('%d/%d', [Selected + 1, GetCount])
  else
    Text[TextPosition].Text := Format(Language.Translate('FILE_ENCODING_POSITION'),
      [Selected + 1, GetCount, ScreenFileEncoding.Tool.SelectedCount]);

  Details := '';
  if (GetCount > 0) then
  begin
    if BackupMode then
      Details := ShortenPath(Backups[Selected].Dir, MAX_DETAIL_LENGTH) + '\n' +
        Language.Translate('FILE_ENCODING_HINT_RESTORE')
    else
    begin
      Item := GetFile(Selected);
      Details := ShortenPath(Item.Filename, MAX_DETAIL_LENGTH);
      if (Item.Text.Sample <> '') then
        Details := StringReplace(Item.Text.Sample, '\n', '', [rfReplaceAll]) + '\n' + Details;
      if (Item.Info.Status in [fsConvert, fsUncertain]) then
        Details := Details + '\n' + Language.Translate('FILE_ENCODING_HINT_CHOOSE');
    end;
  end;
  Text[TextDetails].Text := Details;
end;

procedure TScreenFileEncodingList.Choose;
var
  Item: TEncodingFile;
begin
  if (GetCount = 0) then
    Exit;

  if BackupMode then
  begin
    ScreenPopupCheck.ShowPopup(Format(Language.Translate('FILE_ENCODING_ASK_RESTORE'),
      [Backups[Selected].Count]), OnRestorePopup, nil, false);
    Exit;
  end;

  Item := GetFile(Selected);
  if not (Item.Info.Status in [fsConvert, fsUncertain]) then
    Exit;
  AudioPlayback.PlaySound(SoundLib.Option);
  if Item.Selected then
    Item.Selected := false
  else if (Item.Info.Status = fsUncertain) then
    // the user agrees with the guess
    ScreenFileEncoding.Tool.SetEncoding(ShownFiles[Selected], Item.Encoding)
  else
    Item.Selected := true;
  UpdateRows;
end;

procedure TScreenFileEncodingList.ToggleAll;
var
  I: integer;
begin
  if BackupMode then
    Exit;
  AudioPlayback.PlaySound(SoundLib.Option);
  if (ScreenFileEncoding.Tool.SelectedCount > 0) then
  begin
    for I := 0 to ScreenFileEncoding.Tool.FileCount - 1 do
      ScreenFileEncoding.Tool.Files[I].Selected := false;
  end
  else
    ScreenFileEncoding.Tool.SelectDefault;
  UpdateRows;
end;

procedure TScreenFileEncodingList.ChangeEncoding(Step: integer);
var
  Item: TEncodingFile;
  Encoding: integer;
begin
  if BackupMode or (GetCount = 0) then
    Exit;
  Item := GetFile(Selected);
  // there is nothing to choose for Unicode files
  if not (Item.Info.Status in [fsConvert, fsUncertain]) or not (Item.Encoding in [feCP1250..feCP1251]) then
    Exit;

  AudioPlayback.PlaySound(SoundLib.Option);
  Encoding := Ord(Item.Encoding) + Step;
  if (Encoding > Ord(feCP1251)) then
    Encoding := Ord(feCP1250)
  else if (Encoding < Ord(feCP1250)) then
    Encoding := Ord(feCP1251);
  ScreenFileEncoding.Tool.SetEncoding(ShownFiles[Selected], TFileEncoding(Encoding));
  UpdateRows;
end;

procedure TScreenFileEncodingList.Continue;
begin
  if (ScreenFileEncoding.Tool.SelectedCount = 0) then
    ScreenPopupInfo.ShowPopup(Language.Translate('FILE_ENCODING_NOTHING'))
  else if (Ini.FileEncodingBackup = 0) then
    ScreenPopupCheck.ShowPopup(Format(Language.Translate('FILE_ENCODING_ASK_NO_BACKUP'),
      [ScreenFileEncoding.Tool.SelectedCount]), OnConvertPopup, nil, false)
  else
    Convert;
end;

procedure TScreenFileEncodingList.Convert;
begin
  FadeTo(@ScreenFileEncoding, SoundLib.Start);
  ScreenFileEncoding.StartConvert;
end;

procedure TScreenFileEncodingList.RestoreSelected;
begin
  FadeTo(@ScreenFileEncoding, SoundLib.Start);
  ScreenFileEncoding.StartRestore(Backups[Selected].Dir, false);
end;

procedure TScreenFileEncodingList.Leave;
begin
  AudioPlayback.PlaySound(SoundLib.Back);
  FadeTo(ReturnScreen);
end;

end.
