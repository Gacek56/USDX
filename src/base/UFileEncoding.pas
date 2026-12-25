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

{*
 * Checks the encoding of the song files, converts them to UTF-8 (without BOM)
 * and restores them from the backups that were made before.
 *
 * This unit does not depend on any screen. All work that may take longer is
 * split into steps, so the screen can show the progress in between.
 *}
unit UFileEncoding;

interface

{$IFDEF FPC}
  {$MODE Delphi}
  {$H+}
{$ENDIF}

{$I switches.inc}

uses
  Classes,
  SysUtils,
  UPath;

type
  TFileEncoding = (
    feUTF8,
    feUTF16LE,
    feUTF16BE,
    feCP1250,
    feISO88592,
    feCP852,
    feCP1252,
    feCP1251
  );

  TFileEncodingStatus = (
    fsNoSong,     // not an UltraStar song file
    fsOK,         // nothing to do
    fsConvert,    // the encoding was recognized and has to be changed
    fsUncertain,  // has to be changed, but the encoding is only a guess
    fsUnreadable  // cannot be read as text
  );

  TFileEncodingInfo = record
    Status:   TFileEncodingStatus;
    Encoding: TFileEncoding;  // recognized or guessed encoding
    HasBOM:   boolean;
    WrongTag: UTF8String;     // value of an #ENCODING tag that is not correct
  end;

  TSongTextInfo = record
    Artist: UTF8String;
    Title:  UTF8String;
    Sample: UTF8String;       // lyrics around the first special character
  end;

  // The scores and playlists of the game refer to the artist and title. They
  // change if the game showed wrong characters before.
  TSongRename = record
    OldArtist, OldTitle: UTF8String;
    NewArtist, NewTitle: UTF8String;
    MovedScores: UTF8String; // see TDataBaseSystem.RenameSong
  end;
  TSongRenameEvent = procedure(var Rename: TSongRename) of object;

  // a song file
  TEncodingFile = class
    public
      Filename: IPath;
      OldArtist: UTF8String; // as shown by the game before the conversion,
      OldTitle:  UTF8String; // empty if unknown
      Info:     TFileEncodingInfo;
      Text:     TSongTextInfo;
      Encoding: TFileEncoding; // used for the conversion
      Selected: boolean;
      Checksum: UTF8String;
  end;

  TEncodingBackup = record
    Dir:   IPath;
    Count: integer; // number of files
  end;
  TEncodingBackupArray = array of TEncodingBackup;

  TFileEncodingTool = class
    private
      // check
      fFiles:       TList;
      fDirs:        TInterfaceList; // directories left to check
      fSongFiles:   TInterfaceList; // song files left to check
      fChecked:     integer;
      fUnreadable:  integer;

      // conversion and restore
      fIndex:       integer;
      fDone:        integer;
      fSkipped:     integer;
      fFailed:      integer;
      fChanged:     integer;
      fWorkDir:     IPath;   // directory of the backup
      fLogFilename: IPath;
      fLogFile:     TStream;
      fIndexFile:   TStream;
      fRestoreIni:  TStringList;
      fRestoreCount: integer;
      fForce:       boolean;
      fOnRename:    TSongRenameEvent;

      function  GetFile(Index: integer): TEncodingFile;
      function  GetFileCount: integer;
      procedure ClearFiles;
      procedure CheckFile(const Filename: IPath);
      procedure WriteLog(const Line: UTF8String);
      procedure CloseFiles;
      procedure ConvertFile(Item: TEncodingFile);
      procedure RestoreFile(Index: integer);
      function  RestoreValue(Index: integer; const Key: UTF8String): UTF8String;
    public
      constructor Create;
      destructor Destroy; override;

      // Step returns true as long as there is something left to do
      procedure StartCheck(const Roots: IInterfaceList);
      function  CheckStep: boolean;

      // Converts all selected files. BackupDir is PATH_NONE if no backup is
      // wanted. Returns false if a file could not be created, in this case
      // no song is changed.
      function  StartConvert(const BackupDir, LogFilename: IPath): boolean;
      function  ConvertStep: boolean;

      // Files that were changed after the conversion are only replaced if Force
      // is set. A copy of them is stored in the backup then.
      function  StartRestore(const BackupDir: IPath; Force: boolean): boolean;
      function  RestoreStep: boolean;

      procedure Cancel;

      function  SelectedCount: integer;
      function  FoundCount: integer;                    // files that should be converted
      function  UncertainCount: integer;
      procedure SelectDefault;                          // everything that is certain
      procedure SetEncoding(Index: integer; Encoding: TFileEncoding);

      property Files[Index: integer]: TEncodingFile read GetFile;
      property FileCount: integer    read GetFileCount;
      property Checked: integer      read fChecked;     // number of song files
      property Unreadable: integer   read fUnreadable;
      property Position: integer     read fIndex;
      property Done: integer         read fDone;        // converted or restored
      property Skipped: integer      read fSkipped;     // folder missing or nothing to do
      property Failed: integer       read fFailed;
      property Changed: integer      read fChanged;     // changed by someone else in the meantime
      property LogFilename: IPath    read fLogFilename;

      // Called after a file with another artist or title was converted or
      // restored. The names are not changed anywhere if it is not assigned.
      property OnRename: TSongRenameEvent read fOnRename write fOnRename;
  end;

const
  BACKUP_DIR = 'songs_encoding_backup';

function FileEncodingName(Encoding: TFileEncoding): UTF8String;

function AnalyzeSongFile(const Data: TBytes): TFileEncodingInfo;
// returns false if the data contains characters that are not in Encoding
function DecodeSongFile(const Data: TBytes; Encoding: TFileEncoding; out Text: UTF8String): boolean;
// UTF-8 without BOM and with a correct #ENCODING tag, false if it is not possible
function ConvertSongFile(const Data: TBytes; Encoding: TFileEncoding; out Converted: TBytes): boolean;
function GetSongTextInfo(const Text: UTF8String; HeaderOnly: boolean = false): TSongTextInfo;

// name of the directory (without path) for a new backup
function  NewBackupName: UTF8String;
// directory that contains BACKUP_DIR, it is never one of the song directories
function  FindBackupBase(const Preferred: IPath; const SongPaths: IInterfaceList): IPath;
// Copies a file even if it is opened by the game, e.g. the score database.
// FileSystem.CopyFile fails on Windows in this case.
function  CopyOpenFile(const Source, Target: IPath): boolean;
// newest first
function  FindBackups(const BaseDir: IPath): TEncodingBackupArray;

implementation

uses
  {$IFDEF MSWINDOWS}
  Windows,
  {$ELSE}
  BaseUnix,
  {$ENDIF}
  md5,
  UFilesystem;

{$I ..\\encoding\\FileEncodingTables.inc}

const
  INDEX_FILENAME = 'backup.ini';
  LOG_FILENAME   = 'log.txt';
  MAX_FILE_SIZE  = 8 * 1024 * 1024;
  MAX_DEPTH      = 32;

type
  TCodePoints = array of cardinal;

  TSongHeader = record
    IsSong:      boolean;
    Encoding:    UTF8String;  // upper case without '-', empty if missing
    RawEncoding: UTF8String;
    Language:    UTF8String;  // lower case
    Version1:    boolean;     // format 1.0.0 or newer, always UTF-8
  end;

function FileEncodingName(Encoding: TFileEncoding): UTF8String;
const
  NAMES: array[TFileEncoding] of UTF8String = (
    'UTF-8', 'UTF-16 LE', 'UTF-16 BE', 'CP1250', 'ISO-8859-2', 'CP852', 'CP1252', 'CP1251'
  );
begin
  Result := NAMES[Encoding];
end;

{ text helpers, none of them depends on the code page of the system }

function BytesToText(const Data: TBytes; Start: integer): UTF8String;
begin
  SetLength(Result, Length(Data) - Start);
  if (Length(Result) > 0) then
    Move(Data[Start], Result[1], Length(Result));
end;

function TextToBytes(const Text: UTF8String): TBytes;
begin
  SetLength(Result, Length(Text));
  if (Length(Text) > 0) then
    Move(Text[1], Result[0], Length(Text));
end;

function EncodeCodePoints(const Chars: TCodePoints): UTF8String;
var
  I, Len: integer;
  C: cardinal;

  procedure Add(B: cardinal);
  begin
    Inc(Len);
    Result[Len] := AnsiChar(byte(B));
  end;

begin
  SetLength(Result, Length(Chars) * 4);
  Len := 0;
  for I := 0 to High(Chars) do
  begin
    C := Chars[I];
    if (C < $80) then
      Add(C)
    else if (C < $800) then
    begin
      Add($C0 or (C shr 6));
      Add($80 or (C and $3F));
    end
    else if (C < $10000) then
    begin
      Add($E0 or (C shr 12));
      Add($80 or ((C shr 6) and $3F));
      Add($80 or (C and $3F));
    end
    else
    begin
      Add($F0 or (C shr 18));
      Add($80 or ((C shr 12) and $3F));
      Add($80 or ((C shr 6) and $3F));
      Add($80 or (C and $3F));
    end;
  end;
  SetLength(Result, Len);
end;

// strict: no overlong forms, no surrogates. Chars may be incomplete on failure.
function DecodeUTF8(const Data: TBytes; Start: integer; out Chars: TCodePoints): boolean;
var
  I, J, Count, Len: integer;
  C, Min: cardinal;
begin
  Result := false;
  SetLength(Chars, Length(Data) - Start);
  Len := 0;
  I := Start;
  while (I < Length(Data)) do
  begin
    C := Data[I];
    Count := 0;
    Min := 0;
    if (C >= $80) then
    begin
      if (C >= $C2) and (C <= $DF) then
      begin
        Count := 1; C := C and $1F; Min := $80;
      end
      else if (C >= $E0) and (C <= $EF) then
      begin
        Count := 2; C := C and $0F; Min := $800;
      end
      else if (C >= $F0) and (C <= $F4) then
      begin
        Count := 3; C := C and $07; Min := $10000;
      end
      else
        Exit;
    end;
    if (I + Count >= Length(Data)) then
      Exit;
    for J := 1 to Count do
    begin
      if ((Data[I + J] and $C0) <> $80) then
        Exit;
      C := (C shl 6) or (Data[I + J] and $3F);
    end;
    if (C < Min) or (C > $10FFFF) or ((C >= $D800) and (C <= $DFFF)) then
      Exit;
    Chars[Len] := C;
    Inc(Len);
    Inc(I, Count + 1);
  end;
  SetLength(Chars, Len);
  Result := true;
end;

function DecodeUTF16(const Data: TBytes; Start: integer; BigEndian: boolean; out Chars: TCodePoints): boolean;
var
  I, Len: integer;
  C, Low: cardinal;

  function Unit16(Index: integer): cardinal;
  begin
    if BigEndian then
      Result := (cardinal(Data[Index]) shl 8) or Data[Index + 1]
    else
      Result := (cardinal(Data[Index + 1]) shl 8) or Data[Index];
  end;

begin
  Result := false;
  if Odd(Length(Data) - Start) then
    Exit;
  SetLength(Chars, (Length(Data) - Start) div 2);
  Len := 0;
  I := Start;
  while (I < Length(Data)) do
  begin
    C := Unit16(I);
    Inc(I, 2);
    if (C >= $D800) and (C <= $DFFF) then
    begin
      if (C >= $DC00) or (I >= Length(Data)) then
        Exit;
      Low := Unit16(I);
      Inc(I, 2);
      if (Low < $DC00) or (Low > $DFFF) then
        Exit;
      C := $10000 + ((C - $D800) shl 10) + (Low - $DC00);
    end;
    if (C = 0) then
      Exit;
    Chars[Len] := C;
    Inc(Len);
  end;
  SetLength(Chars, Len);
  Result := true;
end;

function HasUTF8BOM(const Data: TBytes): boolean;
begin
  Result := (Length(Data) >= 3) and (Data[0] = $EF) and (Data[1] = $BB) and (Data[2] = $BF);
end;

function DecodeData(const Data: TBytes; Encoding: TFileEncoding; out Chars: TCodePoints): boolean;
var
  I: integer;
  C: cardinal;
begin
  case Encoding of
    feUTF8:
      if HasUTF8BOM(Data) then
        Result := DecodeUTF8(Data, 3, Chars)
      else
        Result := DecodeUTF8(Data, 0, Chars);
    feUTF16LE, feUTF16BE:
      begin
        Result := DecodeUTF16(Data, 0, Encoding = feUTF16BE, Chars);
        if Result and (Length(Chars) > 0) and (Chars[0] = $FEFF) then
          Chars := Copy(Chars, 1, Length(Chars) - 1);
      end;
    else
      begin
        Result := true;
        SetLength(Chars, Length(Data));
        for I := 0 to High(Data) do
        begin
          C := Data[I];
          if (C >= $80) then
          begin
            case Encoding of
              feCP1250:   C := CHARS_CP1250[C];
              feISO88592: C := CHARS_ISO88592[C];
              feCP852:    C := CHARS_CP852[C];
              feCP1251:   C := CHARS_CP1251[C];
              else        C := CHARS_CP1252[C];
            end;
            if (C = 0) then
            begin
              C := $FFFD;
              Result := false;
            end;
          end;
          Chars[I] := C;
        end;
      end;
  end;
end;

function DecodeSongFile(const Data: TBytes; Encoding: TFileEncoding; out Text: UTF8String): boolean;
var
  Chars: TCodePoints;
begin
  Result := DecodeData(Data, Encoding, Chars);
  if Result or not (Encoding in [feUTF8, feUTF16LE, feUTF16BE]) then
    Text := EncodeCodePoints(Chars)
  else
    Text := '';
end;

{ header }

// Returns the line that starts at Pos without line break, Next is the start of
// the next line. All line breaks (CRLF, LF, CR) are supported.
function GetLine(const Text: UTF8String; Pos: integer; out Next: integer): UTF8String;
var
  Stop: integer;
begin
  Stop := Pos;
  while (Stop <= Length(Text)) and not (Text[Stop] in [#10, #13]) do
    Inc(Stop);
  Result := Copy(Text, Pos, Stop - Pos);
  Next := Stop + 1;
  if (Stop < Length(Text)) and (Text[Stop] = #13) and (Text[Stop + 1] = #10) then
    Inc(Next);
end;

// splits '#TAG:value', ValueStart is the index of the value in Line
function SplitTag(const Line: UTF8String; out Tag, Value: UTF8String; out ValueStart: integer): boolean;
var
  Separator: integer;
begin
  Separator := Pos(':', Line);
  Result := (Length(Line) > 1) and (Line[1] = '#') and (Separator > 0);
  if Result then
  begin
    Tag := UpperCase(Trim(Copy(Line, 2, Separator - 2)));
    Value := Trim(Copy(Line, Separator + 1, Length(Line)));
    ValueStart := Separator + 1;
  end;
end;

function NormalizeEncoding(const Value: UTF8String): UTF8String;
begin
  // same as UTextEncoding.ParseEncoding
  Result := UpperCase(StringReplace(Value, '-', '', [rfReplaceAll]));
end;

function ParseHeader(const Text: UTF8String): TSongHeader;
var
  Position, Next, ValueStart: integer;
  Line, Tag, Value: UTF8String;
begin
  Result.Encoding    := '';
  Result.RawEncoding := '';
  Result.Language    := '';
  Result.Version1    := false;
  Result.IsSong      := false;

  Position := 1;
  while (Position <= Length(Text)) do
  begin
    Line := GetLine(Text, Position, Next);
    if (Line = '') or (Line[1] <> '#') then
      Break;
    if SplitTag(Line, Tag, Value, ValueStart) then
    begin
      if (Tag = 'ENCODING') and (Value <> '') then
      begin
        Result.RawEncoding := Value;
        Result.Encoding := NormalizeEncoding(Value);
      end
      else if (Tag = 'LANGUAGE') then
        Result.Language := LowerCase(Value)
      else if (Tag = 'VERSION') then
        Result.Version1 := (Value <> '') and (Value[1] in ['1'..'9'])
      else if (Tag = 'TITLE') or (Tag = 'ARTIST') or (Tag = 'BPM') then
        Result.IsSong := true;
    end;
    Position := Next;
  end;
end;

// true if the game does not read UTF-8 text correctly because of this tag
function IsWrongTag(const Header: TSongHeader): boolean;
begin
  Result := not Header.Version1 and
    ((Header.Encoding = 'CP1250') or (Header.Encoding = 'CP1252') or (Header.Encoding = 'LOCALE'));
end;

function CorrectEncodingTag(const Text: UTF8String): UTF8String;
var
  Position, Next, ValueStart: integer;
  Line, Tag, Value: UTF8String;
begin
  Result := Text;
  Position := 1;
  while (Position <= Length(Result)) do
  begin
    Line := GetLine(Result, Position, Next);
    if (Line = '') or (Line[1] <> '#') then
      Break;
    if SplitTag(Line, Tag, Value, ValueStart) and (Tag = 'ENCODING') and
       (NormalizeEncoding(Value) <> 'UTF8') and (NormalizeEncoding(Value) <> 'AUTO') and
       (Value <> '') then
    begin
      Result := Copy(Result, 1, Position + ValueStart - 2) + 'UTF8' +
        Copy(Result, Position + Length(Line), Length(Result));
      Next := Position; // the length has changed, read the line again
    end;
    Position := Next;
  end;
end;

function GetSongTextInfo(const Text: UTF8String; HeaderOnly: boolean): TSongTextInfo;
const
  BEFORE = 24;
  TOTAL  = 60;
var
  Position, Next, ValueStart, I, Spaces, First: integer;
  Line, Tag, Value, Lyrics: UTF8String;
  Chars: TCodePoints;
begin
  Result.Artist := '';
  Result.Title  := '';
  Result.Sample := '';
  Lyrics := '';

  Position := 1;
  while (Position <= Length(Text)) do
  begin
    Line := GetLine(Text, Position, Next);
    Position := Next;
    if (Line = '') then
      Continue;
    if (Line[1] = '#') then
    begin
      if SplitTag(Line, Tag, Value, ValueStart) then
      begin
        if (Tag = 'ARTIST') then
          Result.Artist := Value
        else if (Tag = 'TITLE') then
          Result.Title := Value;
      end;
    end
    else if HeaderOnly then
      Exit
    else if (Line[1] in [':', '*', 'F', 'R', 'G']) then
    begin
      // ': beat length tone text', the text may start with a space
      Spaces := 0;
      for I := 2 to Length(Line) do
      begin
        if (Line[I] = ' ') and (Line[I-1] <> ' ') then
        begin
          Inc(Spaces);
          if (Spaces = 4) then
          begin
            Lyrics := Lyrics + Copy(Line, I + 1, Length(Line));
            Break;
          end;
        end;
      end;
    end
    else if (Line[1] = '-') and (Lyrics <> '') and (Lyrics[Length(Lyrics)] <> ' ') then
      Lyrics := Lyrics + ' ';

    // enough text behind the first special character?
    if (Length(Lyrics) > 400) then
    begin
      First := 0;
      for I := 1 to Length(Lyrics) - 300 do
        if (Lyrics[I] >= #$80) then
        begin
          First := I;
          Break;
        end;
      if (First > 0) then
        Break;
      Delete(Lyrics, 1, Length(Lyrics) - 330);
      while (Lyrics <> '') and (Ord(Lyrics[1]) and $C0 = $80) do
        Delete(Lyrics, 1, 1);
    end;
  end;

  if not DecodeUTF8(TextToBytes(Lyrics), 0, Chars) then
    Exit;
  First := -1;
  for I := 0 to High(Chars) do
  begin
    if (Chars[I] >= $80) then
    begin
      First := I;
      Break;
    end;
  end;
  if (First < 0) then
    Exit;
  Dec(First, BEFORE);
  if (First < 0) then
    First := 0;
  Result.Sample := Trim(EncodeCodePoints(Copy(Chars, First, TOTAL)));
end;

{ detection }

function IsCyrillic(C: cardinal): boolean;
begin
  Result := (C >= $0400) and (C <= $04FF);
end;

function IsLetter(C: cardinal): boolean;
begin
  Result := ((C >= Ord('a')) and (C <= Ord('z'))) or ((C >= Ord('A')) and (C <= Ord('Z'))) or
    ((C >= $C0) and (C <= $024F) and (C <> $D7) and (C <> $F7)) or IsCyrillic(C);
end;

function IsUpper(C: cardinal): boolean;
begin
  case C of
    $41..$5A, $C0..$D6, $D8..$DE, $0178, $0179, $017B, $017D:
      Result := true;
    $0100..$0137, $014A..$0177:
      Result := not Odd(C);
    $0139..$0148:
      Result := Odd(C);
    $0400..$042F:
      Result := true;
    else
      Result := false;
  end;
end;

function IsVowel(C: cardinal): boolean;
begin
  case C of
    $41, $45, $49, $4F, $55, $59, $61, $65, $69, $6F, $75, $79,
    $C0..$C6, $C8..$CF, $D2..$D6, $D9..$DC, $E0..$E6, $E8..$EF, $F2..$F6, $F9..$FC,
    $0104, $0105, $0118, $0119:
      Result := true;
    else
      Result := false;
  end;
end;

{*
 * Rates how much the decoded text looks like real lyrics. Characters that are
 * common in the languages of an encoding are good, symbols inside of words and
 * capital letters behind small ones are bad.
 *}
function RateText(const Chars: TCodePoints; Encoding: TFileEncoding): integer;
const
  // Words with many special characters in a row are only common in alphabets
  // like Cyrillic. The longest sequence in Polish has 4 of them.
  LONG_RUN = 5;
var
  I, Run, RunEnd: integer;
  C, Prev, Next: cardinal;
begin
  Result := 0;
  Run := 0;
  RunEnd := 0;
  for I := 0 to High(Chars) do
  begin
    C := Chars[I];
    if (C < $80) then
      Continue;

    if (I >= RunEnd) then
    begin
      RunEnd := I + 1;
      while (RunEnd <= High(Chars)) and (Chars[RunEnd] >= $80) do
        Inc(RunEnd);
      Run := RunEnd - I;
    end;
    if (Run >= LONG_RUN) then
    begin
      if IsCyrillic(C) then
        Inc(Result, 3)
      else
        Dec(Result, 3);
      Continue;
    end;

    Prev := 0;
    Next := 0;
    if (I > 0) then
      Prev := Chars[I-1];
    if (I < High(Chars)) then
      Next := Chars[I+1];

    if IsLetter(C) and IsUpper(C) and IsLetter(Prev) and not IsUpper(Prev) then
    begin
      Dec(Result, 3);
      Continue;
    end;

    case C of
      $80..$9F:                         // control characters
        Dec(Result, 6);

      // quotation marks, dashes, ellipsis, non-breaking space, ...
      $A0, $A7, $AB, $BB, $AD, $B0, $B4, $B7, $2013, $2014, $2018..$201E, $2026, $2039, $203A:
        if IsLetter(Prev) and IsLetter(Next) and (C <> $2019) and (C <> $B4) and (C <> $AD) then
          Dec(Result, 2);

      $A1, $BF:                         // inverted ! and ?
        if IsLetter(Next) and not IsLetter(Prev) then
          Inc(Result, 1)
        else
          Dec(Result, 4);

      $0143, $0144:                     // n with acute, never in front of a vowel
        if IsVowel(Next) then
          Dec(Result, 3)
        else
          Inc(Result, 3);

      $017B, $017C:                     // z with dot, the inverted ? of Spanish
        if (C = $017C) and IsLetter(Next) and IsUpper(Next) then
          Dec(Result, 3)
        else
          Inc(Result, 3);

      // the other Polish letters (without o with acute)
      $0104..$0107, $0118, $0119, $0141, $0142, $015A, $015B, $0179, $017A:
        Inc(Result, 3);

      $D1, $F1:                         // n with tilde
        if IsVowel(Next) then
          Inc(Result, 3)
        else
          Dec(Result, 1);

      $0152, $0153:                     // oe
        if (Next = Ord('u')) or (Next = Ord('U')) or (Next = Ord('i')) then
          Inc(Result, 2)
        else
          Dec(Result, 2);

      // letters that are the same in the Central and Western European encodings
      $C1, $C2, $C4, $C7, $C9, $CB, $CD, $CE, $D3, $D4, $D6, $DA, $DC, $DD, $DF,
      $E1, $E2, $E4, $E7, $E9, $EB, $ED, $EE, $F3, $F4, $F6, $FA, $FC, $FD:
        Inc(Result, 1);

      // only Western European
      $C0, $C3, $C5, $C6, $C8, $CA, $CC, $CF, $D2, $D5, $D8, $D9, $DB,
      $E0, $E3, $E5, $E6, $E8, $EA, $EC, $EF, $F2, $F5, $F8, $F9, $FB:
        Inc(Result, 2);

      $0400..$04FF:
        if IsCyrillic(Prev) or IsCyrillic(Next) then
          Inc(Result, 1)
        else if IsLetter(Prev) or IsLetter(Next) then
          Dec(Result, 3);

      else
        if IsLetter(C) then
          Dec(Result, 1)                // Czech, Hungarian, Croatian, Romanian, ...
        else
          Dec(Result, 4);
    end;

    if IsCyrillic(C) and ((Prev < $80) and IsLetter(Prev) or (Next < $80) and IsLetter(Next)) then
      Dec(Result, 3);
  end;
end;

// the #LANGUAGE tag helps to distinguish similar encodings
function RateLanguage(const Language: UTF8String; Encoding: TFileEncoding): integer;

  function Contains(const Names: array of UTF8String): boolean;
  var
    I: integer;
  begin
    Result := false;
    for I := 0 to High(Names) do
      if (Pos(Names[I], Language) > 0) then
        Result := true;
  end;

begin
  Result := 0;
  if (Language = '') then
    Exit;
  if Contains(['polish', 'polski', 'czech', 'slovak', 'hungarian', 'croatian', 'slovenian', 'romanian', 'bosnian']) then
  begin
    if (Encoding in [feCP1250, feISO88592, feCP852]) then
      Result := 10;
  end
  else if Contains(['russian', 'ukrainian', 'bulgarian', 'belarusian']) then
  begin
    if (Encoding = feCP1251) then
      Result := 10;
  end
  else if Contains(['german', 'french', 'spanish', 'italian', 'portuguese', 'dutch', 'swedish', 'norwegian',
                    'danish', 'finnish', 'icelandic', 'catalan', 'galician']) then
  begin
    if (Encoding = feCP1252) then
      Result := 10;
  end;
end;

// Text in other alphabets (Greek, Korean, ...) is also decoded to Cyrillic
// letters, but not to the ones that are common in Russian or Ukrainian.
function LooksCyrillic(const Chars: TCodePoints): boolean;
var
  I, Letters, Common: integer;
begin
  Letters := 0;
  Common := 0;
  for I := 0 to High(Chars) do
  begin
    if (Chars[I] < $80) then
      Continue;
    Inc(Letters);
    case Chars[I] of
      // a, e, i, n, o, t, Ukrainian i
      $0430, $0435, $0438, $043D, $043E, $0442, $0456,
      $0410, $0415, $0418, $041D, $041E, $0422, $0406:
        Inc(Common);
    end;
  end;
  Result := (Common * 100 >= Letters * 33);
end;

procedure DetectSingleByte(const Data: TBytes; const Header: TSongHeader; var Info: TFileEncodingInfo);
const
  CANDIDATES: array[0..4] of TFileEncoding = (feCP1252, feCP1250, feISO88592, feCP852, feCP1251);
  MARGIN = 2;
var
  I, J, Best, Second: integer;
  Rating: array[0..4] of integer;
  Valid:  array[0..4] of boolean;
  Texts:  array[0..4] of UTF8String;
  Chars:  TCodePoints;
  Tagged: integer;
begin
  Best := -1;
  Tagged := -1;
  for I := 0 to High(CANDIDATES) do
  begin
    Valid[I] := DecodeData(Data, CANDIDATES[I], Chars);
    if not Valid[I] then
      Continue;
    Texts[I] := EncodeCodePoints(Chars);
    Rating[I] := RateText(Chars, CANDIDATES[I]) + RateLanguage(Header.Language, CANDIDATES[I]);
    if (CANDIDATES[I] = feCP1251) and (RateLanguage(Header.Language, feCP1251) = 0) and not LooksCyrillic(Chars) then
      Dec(Rating[I], 100000);
    if (Header.Encoding = NormalizeEncoding(FileEncodingName(CANDIDATES[I]))) then
      Tagged := I;
    if (Best < 0) or (Rating[I] > Rating[Best]) then
      Best := I;
  end;

  if (Best < 0) then
  begin
    Info.Status := fsUnreadable;
    Exit;
  end;

  // the tag is right unless the text clearly contradicts
  if (Tagged >= 0) then
  begin
    Info.Encoding := CANDIDATES[Tagged];
    if (Texts[Tagged] = Texts[Best]) or (Rating[Best] - Rating[Tagged] < 6) then
      Info.Status := fsConvert
    else
    begin
      Info.Status := fsUncertain;
      Info.Encoding := CANDIDATES[Best];
    end;
    Exit;
  end;

  // second best result with another text
  Second := -1;
  for J := 0 to High(CANDIDATES) do
  begin
    if Valid[J] and (Texts[J] <> Texts[Best]) and ((Second < 0) or (Rating[J] > Rating[Second])) then
      Second := J;
  end;

  Info.Encoding := CANDIDATES[Best];
  if (Rating[Best] >= 0) and ((Second < 0) or (Rating[Best] - Rating[Second] >= MARGIN)) then
    Info.Status := fsConvert
  else
    Info.Status := fsUncertain;
end;

function AnalyzeSongFile(const Data: TBytes): TFileEncodingInfo;
var
  Chars: TCodePoints;
  Header: TSongHeader;
  I: integer;
  Ascii: boolean;
begin
  Result.Status   := fsNoSong;
  Result.Encoding := feUTF8;
  Result.HasBOM   := false;
  Result.WrongTag := '';

  if (Length(Data) < 4) then
    Exit;

  // UTF-16, the game cannot read these files at all
  if ((Data[0] = $FF) and (Data[1] = $FE)) or ((Data[0] = $FE) and (Data[1] = $FF)) then
  begin
    Result.HasBOM := true;
    if (Data[0] = $FF) then
      Result.Encoding := feUTF16LE
    else
      Result.Encoding := feUTF16BE;
    if not DecodeData(Data, Result.Encoding, Chars) then
      Result.Status := fsUnreadable
    else if ParseHeader(EncodeCodePoints(Chars)).IsSong then
      Result.Status := fsConvert;
    Exit;
  end;

  Result.HasBOM := HasUTF8BOM(Data);
  if Result.HasBOM then
    Header := ParseHeader(BytesToText(Data, 3))
  else
    Header := ParseHeader(BytesToText(Data, 0));
  if not Header.IsSong then
    Exit;

  Ascii := true;
  for I := 0 to High(Data) do
  begin
    if (Data[I] = 0) then
    begin
      Result.Status := fsUnreadable;
      Exit;
    end;
    if (Data[I] >= $80) and ((I > 2) or not Result.HasBOM) then
      Ascii := false;
  end;

  if DecodeData(Data, feUTF8, Chars) then
  begin
    // an ASCII file is read correctly with any tag
    if not Ascii and IsWrongTag(Header) then
      Result.WrongTag := Header.RawEncoding;
    if Result.HasBOM or (Result.WrongTag <> '') then
      Result.Status := fsConvert
    else
      Result.Status := fsOK;
  end
  else if Result.HasBOM then
    Result.Status := fsUnreadable
  else
    DetectSingleByte(Data, Header, Result);
end;

function ConvertSongFile(const Data: TBytes; Encoding: TFileEncoding; out Converted: TBytes): boolean;
var
  Text: UTF8String;
begin
  Result := DecodeSongFile(Data, Encoding, Text);
  if Result then
    Converted := TextToBytes(CorrectEncodingTag(Text));
end;

{ files }

function ReadFile(const Filename: IPath; out Data: TBytes; MaxSize: int64 = MAX_FILE_SIZE): boolean;
var
  Stream: TBinaryFileStream;
begin
  Result := false;
  try
    Stream := TBinaryFileStream.Create(Filename, fmOpenRead or fmShareDenyNone);
    try
      if (Stream.Size > MaxSize) then
        Exit;
      SetLength(Data, Stream.Size);
      if (Length(Data) > 0) then
        Stream.ReadBuffer(Data[0], Length(Data));
      Result := true;
    finally
      Stream.Free;
    end;
  except
    on Exception do
      Result := false;
  end;
end;

function WriteNewFile(const Filename: IPath; const Data: TBytes): boolean;
var
  Stream: TBinaryFileStream;
begin
  Result := false;
  try
    Stream := TBinaryFileStream.Create(Filename, fmCreate);
    try
      if (Length(Data) > 0) then
        Stream.WriteBuffer(Data[0], Length(Data));
      FileFlush(Stream.Handle);
      Result := true;
    finally
      Stream.Free;
    end;
  except
    on Exception do
      Result := false;
  end;
end;

function CopyOpenFile(const Source, Target: IPath): boolean;
var
  Data: TBytes;
begin
  Result := ReadFile(Source, Data, High(longint)) and WriteNewFile(Target, Data);
end;

{*
 * The new content is written to a temporary file first, which replaces the
 * old file afterwards. So there is always a complete file, even if the game
 * or the computer crashes.
 *}
function ReplaceFile(const Filename: IPath; const Data: TBytes): boolean;
var
  Temp: IPath;
  {$IFNDEF MSWINDOWS}
  Info: Stat;
  {$ENDIF}
begin
  Result := false;
  if Filename.Exists() and Filename.IsReadOnly() then
    Exit;

  Temp := Path(Filename.ToUTF8() + '.usdxtmp');
  if WriteNewFile(Temp, Data) then
  begin
    {$IFDEF MSWINDOWS}
    Result := MoveFileExW(PWideChar(UnicodeString(Temp.ToWide())), PWideChar(UnicodeString(Filename.ToWide())),
      MOVEFILE_REPLACE_EXISTING);
    {$ELSE}
    if (fpStat(Filename.ToNative(), Info) = 0) then
      fpChmod(Temp.ToNative(), Info.st_mode and $1FF);
    Result := (fpRename(Temp.ToNative(), Filename.ToNative()) = 0);
    {$ENDIF}
  end;
  if not Result and Temp.Exists() then
    FileSystem.DeleteFile(Temp);
end;

function GetChecksum(const Data: TBytes): UTF8String;
var
  Dummy: byte;
begin
  Dummy := 0;
  if (Length(Data) > 0) then
    Result := MD5Print(MD5Buffer(Data[0], Length(Data)))
  else
    Result := MD5Print(MD5Buffer(Dummy, 0));
end;

procedure WriteText(Stream: TStream; const Text: UTF8String);
begin
  if (Text <> '') then
    Stream.WriteBuffer(Text[1], Length(Text));
end;

function TimeStamp: UTF8String;
begin
  Result := FormatDateTime('yyyy"-"mm"-"dd"_"hh"-"nn"-"ss', Now);
end;

function NewBackupName: UTF8String;
begin
  Result := TimeStamp;
end;

function FindBackupBase(const Preferred: IPath; const SongPaths: IInterfaceList): IPath;
var
  I: integer;
  Moved: boolean;
  SongPath: IPath;
begin
  Result := Preferred.GetAbsolutePath().AppendPathDelim();
  // songs in the backup would be loaded as additional songs
  repeat
    Moved := false;
    for I := 0 to SongPaths.Count - 1 do
    begin
      SongPath := (SongPaths[I] as IPath).GetAbsolutePath().AppendPathDelim();
      if Result.Equals(SongPath) or Result.IsChildOf(SongPath, false) then
      begin
        Result := SongPath.RemovePathDelim().GetParent();
        if Result.IsUnset() then
          Exit;
        Result := Result.AppendPathDelim();
        Moved := not Result.Equals(SongPath);
        if not Moved then
        begin
          Result := PATH_NONE; // the root of a drive
          Exit;
        end;
      end;
    end;
  until not Moved;
end;

function LoadBackupIndex(const BackupDir: IPath): TStringList;
var
  Data: TBytes;
  Text, Line: UTF8String;
  Position, Next: integer;
begin
  Result := nil;
  if not ReadFile(BackupDir.Append(INDEX_FILENAME), Data) then
    Exit;
  Result := TStringList.Create;
  Text := BytesToText(Data, 0);
  Position := 1;
  while (Position <= Length(Text)) do
  begin
    Line := GetLine(Text, Position, Next);
    if (Line <> '') then
      Result.Add(Line);
    Position := Next;
  end;
end;

function CountBackupFiles(Index: TStringList): integer;
var
  I: integer;
begin
  Result := 0;
  for I := 0 to Index.Count - 1 do
    if (Copy(Index[I], 1, 5) = '[File') then
      Inc(Result);
end;

function FindBackups(const BaseDir: IPath): TEncodingBackupArray;
var
  Iter: IFileIterator;
  Info: TFileInfo;
  Index: TStringList;
  Backup: TEncodingBackup;
  I: integer;
begin
  SetLength(Result, 0);
  if BaseDir.IsUnset() then
    Exit;
  Iter := FileSystem.FileFind(BaseDir.Append('*'), faDirectory);
  while Iter.HasNext do
  begin
    Info := Iter.Next;
    if ((Info.Attr and faDirectory) = 0) or Info.Name.Equals('.') or Info.Name.Equals('..') then
      Continue;
    Backup.Dir := BaseDir.Append(Info.Name);
    Index := LoadBackupIndex(Backup.Dir);
    if (Index = nil) then
      Continue;
    Backup.Count := CountBackupFiles(Index);
    Index.Free;
    if (Backup.Count = 0) then
      Continue;

    // the names contain the date, so the newest one has the greatest name
    I := Length(Result);
    SetLength(Result, I + 1);
    while (I > 0) and (CompareStr(Result[I-1].Dir.GetName().ToUTF8(), Info.Name.ToUTF8()) < 0) do
    begin
      Result[I] := Result[I-1];
      Dec(I);
    end;
    Result[I] := Backup;
  end;
end;

{ TFileEncodingTool }

constructor TFileEncodingTool.Create;
begin
  inherited;
  fFiles := TList.Create;
  fDirs := TInterfaceList.Create;
  fSongFiles := TInterfaceList.Create;
  fWorkDir := PATH_NONE;
  fLogFilename := PATH_NONE;
end;

destructor TFileEncodingTool.Destroy;
begin
  CloseFiles;
  ClearFiles;
  fFiles.Free;
  fDirs.Free;
  fSongFiles.Free;
  inherited;
end;

function TFileEncodingTool.GetFile(Index: integer): TEncodingFile;
begin
  Result := TEncodingFile(fFiles[Index]);
end;

function TFileEncodingTool.GetFileCount: integer;
begin
  Result := fFiles.Count;
end;

procedure TFileEncodingTool.ClearFiles;
var
  I: integer;
begin
  for I := 0 to fFiles.Count - 1 do
    TEncodingFile(fFiles[I]).Free;
  fFiles.Clear;
end;

procedure TFileEncodingTool.CloseFiles;
begin
  FreeAndNil(fLogFile);
  FreeAndNil(fIndexFile);
  FreeAndNil(fRestoreIni);
end;

procedure TFileEncodingTool.Cancel;
begin
  if (fLogFile <> nil) then
    WriteLog('Cancelled');
  CloseFiles;
  fDirs.Clear;
  fSongFiles.Clear;
end;

procedure TFileEncodingTool.WriteLog(const Line: UTF8String);
begin
  // a problem with the log must not stop the work on the songs
  try
    if (fLogFile <> nil) then
      WriteText(fLogFile, Line + LineEnding);
  except
    on EStreamError do
      FreeAndNil(fLogFile);
  end;
end;

procedure TFileEncodingTool.StartCheck(const Roots: IInterfaceList);
var
  I: integer;
begin
  Cancel;
  ClearFiles;
  fChecked := 0;
  fUnreadable := 0;
  if (Roots <> nil) then
    for I := Roots.Count - 1 downto 0 do
      fDirs.Add(Roots[I]);
end;

function CompareFiles(Item1, Item2: Pointer): integer;
begin
  Result := CompareText(TEncodingFile(Item1).Filename.ToUTF8(), TEncodingFile(Item2).Filename.ToUTF8());
end;

function TFileEncodingTool.CheckStep: boolean;
var
  Dir: IPath;
  Iter: IFileIterator;
  Info: TFileInfo;
  Name: UTF8String;
begin
  if (fSongFiles.Count > 0) then
  begin
    CheckFile(fSongFiles[fSongFiles.Count - 1] as IPath);
    fSongFiles.Delete(fSongFiles.Count - 1);
  end
  else if (fDirs.Count > 0) then
  begin
    Dir := fDirs[fDirs.Count - 1] as IPath;
    fDirs.Delete(fDirs.Count - 1);

    Iter := FileSystem.FileFind(Dir.Append('*'), faDirectory);
    while Iter.HasNext do
    begin
      Info := Iter.Next;
      Name := Info.Name.ToUTF8();
      if (Name = '') or (Name = '.') or (Name = '..') then
        Continue;
      if ((Info.Attr and faDirectory) <> 0) then
      begin
        // the limit avoids endless loops with symbolic links
        if (Name <> BACKUP_DIR) and (Length(Dir.SplitDirs()) < MAX_DEPTH) then
          fDirs.Add(Dir.Append(Info.Name));
      end
      else if (LowerCase(ExtractFileExt(Name)) = '.txt') then
        fSongFiles.Add(Dir.Append(Info.Name));
    end;
  end;
  Result := (fSongFiles.Count > 0) or (fDirs.Count > 0);
  if not Result then
    fFiles.Sort(CompareFiles);
end;

procedure TFileEncodingTool.CheckFile(const Filename: IPath);
var
  Data: TBytes;
  Info: TFileEncodingInfo;
  Item: TEncodingFile;
  Text: UTF8String;
begin
  if not ReadFile(Filename, Data) then
  begin
    Inc(fUnreadable);
    Exit;
  end;

  Info := AnalyzeSongFile(Data);
  if (Info.Status = fsNoSong) then
    Exit;
  Inc(fChecked);
  if (Info.Status = fsUnreadable) then
    Inc(fUnreadable);

  Item := TEncodingFile.Create;
  Item.Filename := Filename;
  Item.Info := Info;
  Item.Encoding := Info.Encoding;
  Item.Selected := (Info.Status = fsConvert);
  if (Info.Status <> fsUnreadable) then
  begin
    DecodeSongFile(Data, Item.Encoding, Text);
    Item.Text := GetSongTextInfo(Text, Info.Status = fsOK);
  end;
  if (Info.Status in [fsConvert, fsUncertain]) then
    Item.Checksum := GetChecksum(Data);
  if (Item.Text.Title = '') then
    Item.Text.Title := Filename.GetName().ToUTF8();
  fFiles.Add(Item);
end;

function TFileEncodingTool.SelectedCount: integer;
var
  I: integer;
begin
  Result := 0;
  for I := 0 to FileCount - 1 do
    if Files[I].Selected then
      Inc(Result);
end;

function TFileEncodingTool.FoundCount: integer;
var
  I: integer;
begin
  Result := 0;
  for I := 0 to FileCount - 1 do
    if (Files[I].Info.Status in [fsConvert, fsUncertain]) then
      Inc(Result);
end;

function TFileEncodingTool.UncertainCount: integer;
var
  I: integer;
begin
  Result := 0;
  for I := 0 to FileCount - 1 do
    if (Files[I].Info.Status = fsUncertain) then
      Inc(Result);
end;

procedure TFileEncodingTool.SelectDefault;
var
  I: integer;
begin
  for I := 0 to FileCount - 1 do
    Files[I].Selected := (Files[I].Info.Status = fsConvert);
end;

// Chosen by the user, so the file is not uncertain any more
procedure TFileEncodingTool.SetEncoding(Index: integer; Encoding: TFileEncoding);
var
  Data: TBytes;
  Text: UTF8String;
  Item: TEncodingFile;
begin
  Item := Files[Index];
  if not ReadFile(Item.Filename, Data) then
    Exit;
  if DecodeSongFile(Data, Encoding, Text) then
    Item.Info.Status := fsConvert
  else
    Item.Info.Status := fsUncertain; // contains characters that do not exist
  Item.Encoding := Encoding;
  Item.Selected := (Item.Info.Status = fsConvert);
  Item.Text := GetSongTextInfo(Text);
end;

{ conversion }

function TFileEncodingTool.StartConvert(const BackupDir, LogFilename: IPath): boolean;
begin
  Cancel;
  Result := false;
  fIndex := 0;
  fDone := 0;
  fSkipped := 0;
  fFailed := 0;
  fChanged := 0;
  fWorkDir := BackupDir;

  try
    if BackupDir.IsSet() then
    begin
      if BackupDir.Exists() or not BackupDir.Append('files').CreateDirectory(true) then
        Exit;
      fIndexFile := TBinaryFileStream.Create(BackupDir.Append(INDEX_FILENAME), fmCreate);
      WriteText(fIndexFile, '[Backup]' + LineEnding + 'Version=1' + LineEnding +
        'Created=' + FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', Now) + LineEnding);
      fLogFilename := BackupDir.Append(LOG_FILENAME);
    end
    else
      fLogFilename := LogFilename;

    fLogFile := TBinaryFileStream.Create(fLogFilename, fmCreate);
    WriteText(fLogFile, 'UltraStar Deluxe file encoding tool' + LineEnding +
      FormatDateTime('yyyy"-"mm"-"dd hh":"nn":"ss', Now) + LineEnding + LineEnding);
    Result := true;
  except
    on Exception do
      CloseFiles;
  end;
end;

function TFileEncodingTool.ConvertStep: boolean;
begin
  if (fIndex < FileCount) then
  begin
    if Files[fIndex].Selected then
      ConvertFile(Files[fIndex]);
    Inc(fIndex);
  end;

  Result := (fIndex < FileCount);
  if not Result and (fLogFile <> nil) then
  begin
    WriteLog('');
    WriteLog(Format('Converted: %d, changed since the check: %d, failed: %d', [fDone, fChanged, fFailed]));
    CloseFiles;
  end;
end;

procedure TFileEncodingTool.ConvertFile(Item: TEncodingFile);
var
  Data, Converted: TBytes;
  BackupName, Source: UTF8String;
  Rename: TSongRename;
  Renamed: boolean;

  procedure Fail(const Reason: UTF8String);
  begin
    Inc(fFailed);
    WriteLog('FAILED ' + Item.Filename.ToUTF8() + ': ' + Reason);
  end;

begin
  if not ReadFile(Item.Filename, Data) then
  begin
    Fail('file cannot be read');
    Exit;
  end;
  if (GetChecksum(Data) <> Item.Checksum) then
  begin
    Inc(fChanged);
    WriteLog('SKIPPED ' + Item.Filename.ToUTF8() + ': changed since the check');
    Exit;
  end;
  if not ConvertSongFile(Data, Item.Encoding, Converted) then
  begin
    Fail('text does not match the encoding ' + FileEncodingName(Item.Encoding));
    Exit;
  end;

  Source := FileEncodingName(Item.Encoding);
  if (Item.Encoding = feUTF8) and Item.Info.HasBOM then
    Source := Source + ' with BOM';
  if (Item.Info.WrongTag <> '') then
    Source := Source + ' with wrong tag #ENCODING:' + Item.Info.WrongTag;

  Rename.OldArtist := Item.OldArtist;
  Rename.OldTitle := Item.OldTitle;
  Rename.NewArtist := Item.Text.Artist;
  Rename.NewTitle := Item.Text.Title;
  Rename.MovedScores := '';
  Renamed := Assigned(fOnRename) and (Rename.OldTitle <> '') and
    ((Rename.OldArtist <> Rename.NewArtist) or (Rename.OldTitle <> Rename.NewTitle));

  if fWorkDir.IsSet() then
  begin
    // the original has to be safe before the song is touched
    BackupName := Format('%.5d_', [fIndex + 1]) + Item.Filename.GetName().ToUTF8();
    try
      if not WriteNewFile(fWorkDir.Append('files').Append(Path(BackupName)), Data) then
        raise EStreamError.Create('backup');
      WriteText(fIndexFile, LineEnding + Format('[File%d]', [fIndex + 1]) + LineEnding +
        'Original=' + Item.Filename.GetAbsolutePath().ToUTF8() + LineEnding +
        'Backup=' + BackupName + LineEnding +
        'From=' + Source + LineEnding +
        'To=UTF-8' + LineEnding +
        'OriginalMD5=' + Item.Checksum + LineEnding +
        'ConvertedMD5=' + GetChecksum(Converted) + LineEnding);
      if Renamed then
        WriteText(fIndexFile,
          'OldArtist=' + Rename.OldArtist + LineEnding +
          'OldTitle=' + Rename.OldTitle + LineEnding +
          'NewArtist=' + Rename.NewArtist + LineEnding +
          'NewTitle=' + Rename.NewTitle + LineEnding);
      FileFlush((fIndexFile as TBinaryFileStream).Handle);
    except
      on Exception do
      begin
        Fail('backup cannot be written, file is unchanged');
        Exit;
      end;
    end;
  end;

  if ReplaceFile(Item.Filename, Converted) then
  begin
    Inc(fDone);
    Item.Info.Status := fsOK;
    Item.Info.HasBOM := false;
    Item.Info.WrongTag := '';
    Item.Encoding := feUTF8;
    Item.Selected := false;
    WriteLog(Item.Filename.ToUTF8() + ': ' + Source + ' -> UTF-8');
    if Renamed then
    begin
      fOnRename(Rename);
      WriteLog('  scores and playlists: ' + Rename.OldArtist + ' - ' + Rename.OldTitle + ' -> ' +
        Rename.NewArtist + ' - ' + Rename.NewTitle);
      if (fIndexFile <> nil) and (Rename.MovedScores <> '') then
      try
        WriteText(fIndexFile, 'MovedScores=' + Rename.MovedScores + LineEnding);
      except
        on EStreamError do
          WriteLog('  the list of the moved scores cannot be written');
      end;
    end;
  end
  else
    Fail('file cannot be written');
end;

{ restore }

function TFileEncodingTool.StartRestore(const BackupDir: IPath; Force: boolean): boolean;
begin
  Cancel;
  Result := false;
  fIndex := 0;
  fDone := 0;
  fSkipped := 0;
  fFailed := 0;
  fChanged := 0;
  fForce := Force;
  fWorkDir := BackupDir;

  fRestoreIni := LoadBackupIndex(BackupDir);
  if (fRestoreIni = nil) then
    Exit;
  fRestoreCount := CountBackupFiles(fRestoreIni);

  try
    fLogFilename := BackupDir.Append('restore_' + TimeStamp + '.txt');
    fLogFile := TBinaryFileStream.Create(fLogFilename, fmCreate);
    WriteText(fLogFile, 'UltraStar Deluxe file encoding tool' + LineEnding +
      'Restore ' + BackupDir.ToUTF8() + LineEnding + LineEnding);
    Result := true;
  except
    on Exception do
      CloseFiles;
  end;
end;

// Index is the number of the section in the file
function TFileEncodingTool.RestoreValue(Index: integer; const Key: UTF8String): UTF8String;
var
  I: integer;
begin
  Result := '';
  for I := Index + 1 to fRestoreIni.Count - 1 do
  begin
    if (fRestoreIni[I][1] = '[') then
      Exit;
    if (Copy(fRestoreIni[I], 1, Length(Key) + 1) = Key + '=') then
    begin
      Result := Copy(fRestoreIni[I], Length(Key) + 2, Length(fRestoreIni[I]));
      Exit;
    end;
  end;
end;

function TFileEncodingTool.RestoreStep: boolean;
begin
  Result := false;
  if (fRestoreIni = nil) then
    Exit;

  // go to the next [FileX] section
  while (fIndex < fRestoreIni.Count) and (Copy(fRestoreIni[fIndex], 1, 5) <> '[File') do
    Inc(fIndex);
  if (fIndex < fRestoreIni.Count) then
  begin
    RestoreFile(fIndex);
    Inc(fIndex);
    Result := true;
  end
  else
  begin
    WriteLog('');
    WriteLog(Format('Restored: %d, skipped: %d, changed after the conversion: %d, failed: %d',
      [fDone, fSkipped, fChanged, fFailed]));
    CloseFiles;
  end;
end;

procedure TFileEncodingTool.RestoreFile(Index: integer);
var
  Original: IPath;
  BackupName, Current: UTF8String;
  BackupData, Data: TBytes;
  Rename: TSongRename;

  procedure Skip(const Reason: UTF8String);
  begin
    Inc(fSkipped);
    WriteLog('SKIPPED ' + Original.ToUTF8() + ': ' + Reason);
  end;

  procedure Fail(const Reason: UTF8String);
  begin
    Inc(fFailed);
    WriteLog('FAILED ' + Original.ToUTF8() + ': ' + Reason);
  end;

begin
  Original := Path(RestoreValue(Index, 'Original'));
  BackupName := RestoreValue(Index, 'Backup');

  if Original.IsUnset() or not Original.IsAbsolute() or (BackupName = '') or
     not ReadFile(fWorkDir.Append('files').Append(Path(BackupName).GetName()), BackupData) or
     (GetChecksum(BackupData) <> RestoreValue(Index, 'OriginalMD5')) then
  begin
    Fail('backup is missing or damaged');
    Exit;
  end;

  if not Original.GetPath().IsDirectory() then
  begin
    Skip('folder does not exist any more');
    Exit;
  end;

  if Original.IsFile() then
  begin
    if not ReadFile(Original, Data) then
    begin
      Fail('file cannot be read');
      Exit;
    end;
    Current := GetChecksum(Data);
    if (Current = RestoreValue(Index, 'OriginalMD5')) then
    begin
      Skip('already the original file');
      Exit;
    end;
    if (Current <> RestoreValue(Index, 'ConvertedMD5')) then
    begin
      if not fForce then
      begin
        Inc(fChanged);
        WriteLog('SKIPPED ' + Original.ToUTF8() + ': changed after the conversion');
        Exit;
      end;
      // keep the changes of the user
      if not fWorkDir.Append('replaced').CreateDirectory(true) or
         not WriteNewFile(fWorkDir.Append('replaced').Append(Path(TimeStamp + '_' + BackupName)), Data) then
      begin
        Fail('changed file cannot be saved, it is not replaced');
        Exit;
      end;
    end;
  end;

  if ReplaceFile(Original, BackupData) then
  begin
    Inc(fDone);
    WriteLog(Original.ToUTF8() + ': UTF-8 -> ' + RestoreValue(Index, 'From'));

    // the other way round
    Rename.OldArtist := RestoreValue(Index, 'NewArtist');
    Rename.OldTitle := RestoreValue(Index, 'NewTitle');
    Rename.NewArtist := RestoreValue(Index, 'OldArtist');
    Rename.NewTitle := RestoreValue(Index, 'OldTitle');
    Rename.MovedScores := RestoreValue(Index, 'MovedScores');
    if Assigned(fOnRename) and (Rename.NewTitle <> '') then
    begin
      fOnRename(Rename);
      WriteLog('  scores and playlists: ' + Rename.OldArtist + ' - ' + Rename.OldTitle + ' -> ' +
        Rename.NewArtist + ' - ' + Rename.NewTitle);
    end;
  end
  else
    Fail('file cannot be written');
end;

end.
