{* UltraStar Deluxe - Karaoke Game
 *
 * Tests of UFileEncoding: detection, conversion, backup and restore.
 * Compile it in the src directory after ./configure, with the unit paths of the
 * libraries that are used by ultrastardx.dpr (-Fubase -Fulib/SDL2 ...).
 *}
program TestFileEncoding;

{$MODE Delphi}
{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  cwstring,
  {$ENDIF}
  Classes,
  SysUtils,
  UDLLManager   in '..\src\base\UDLLManager.pas',
  UFileEncoding in '..\src\base\UFileEncoding.pas',
  UFilesystem   in '..\src\base\UFilesystem.pas',
  UPath         in '..\src\base\UPath.pas';

var
  Failures: integer = 0;

procedure Check(Ok: boolean; const Name: string);
begin
  if Ok then
    WriteLn('ok   ', Name)
  else
  begin
    WriteLn('FAIL ', Name);
    Inc(Failures);
  end;
end;

{ single byte encodings of the RTL are independent of the tables of the unit }
function Encode(const Text: UnicodeString; CodePage: integer): TBytes;
var
  E: TEncoding;
begin
  E := TEncoding.GetEncoding(CodePage);
  Result := E.GetBytes(Text);
  E.Free;
end;

function Join(const A, B: TBytes): TBytes;
begin
  SetLength(Result, Length(A) + Length(B));
  if (Length(A) > 0) then Move(A[0], Result[0], Length(A));
  if (Length(B) > 0) then Move(B[0], Result[Length(A)], Length(B));
end;

function Same(const A, B: TBytes): boolean;
begin
  Result := (Length(A) = Length(B)) and ((Length(A) = 0) or CompareMem(@A[0], @B[0], Length(A)));
end;

function Song(const Title, Lyrics: UnicodeString; const Tags: UnicodeString = ''): UnicodeString;
begin
  Result := '#ARTIST:Test'#13#10'#TITLE:' + Title + #13#10 + Tags + '#MP3:a.mp3'#13#10'#BPM:200'#13#10 +
    ': 0 4 5 ' + Lyrics + #13#10'- 10'#13#10': 12 2 5 la'#13#10'E'#13#10;
end;

procedure Detect(const Name, Text: UnicodeString; CodePage: integer; Expected: TFileEncodingStatus = fsConvert);
var
  Info: TFileEncodingInfo;
  Data, Converted, Wanted: TBytes;
  Ok: boolean;
begin
  Data := Encode(Text, CodePage);
  Info := AnalyzeSongFile(Data);
  Ok := (Info.Status = Expected);
  if Ok and (Expected = fsConvert) then
  begin
    Wanted := Encode(Text, CP_UTF8);
    Ok := ConvertSongFile(Data, Info.Encoding, Converted) and Same(Converted, Wanted);
  end;
  Check(Ok, string(UTF8Encode(Name)) + ' (' + IntToStr(CodePage) + ') -> ' + FileEncodingName(Info.Encoding) +
    ' status ' + IntToStr(Ord(Info.Status)));
end;

procedure TestDetection;
var
  Info: TFileEncodingInfo;
  Data, Converted, BOM, LE: TBytes;
begin
  Detect('Polish', Song('Święta', 'Będę śpiewać całą noc'), 1250);
  Detect('Polish', Song('Święta', 'Będę śpiewać całą noc'), 28592);
  Detect('Polish', Song('Święta', 'Będę śpiewać całą noc'), 852);
  Detect('Polish short', Song('Koń', 'na'), 1250);
  Detect('Polish upper case', Song('ŻÓŁĆ', 'na'), 1250);
  Detect('Polish upper case', Song('ŻÓŁĆ GĘŚLĄ JAŹŃ', 'na'), 28592);
  Detect('Polish punctuation', Song('Sen', '„Będę” – mówi…'), 1250);
  Detect('English', Song('Don’t', 'can’t'), 1252);
  Detect('English', Song('Beyoncé', 'na'), 1252);
  Detect('German', Song('Schöne Grüße', 'über Straßen'), 1252);
  Detect('French', Song('Être là', 'ça va très bien, où es-tu, garçon, cœur'), 1252);
  Detect('Spanish', Song('Mañana', '¿Qué soñó el niño?'), 1252);
  Detect('Swedish', Song('Så skön', 'på väg'), 1252);
  Detect('Russian', Song('Катюша', 'Расцветали яблони и груши'), 1251);
  Detect('Russian short', Song('Я и ты', 'мы с тобой', '#LANGUAGE:Russian'#13#10), 1251);
  Detect('Polish run', Song('Żółć', 'żółć'), 1250);
  Detect('Czech with language', Song('Příliš žluťoučký', 'kůň', '#LANGUAGE:Czech'#13#10), 1250);
  Detect('Greek is only a guess', Song('Μια αγάπη', 'για το καλοκαίρι θα είμαι κι εγώ'), 1253, fsUncertain);
  Detect('Korean is only a guess', Song('사랑해요', '안녕하세요 나는 너를 사랑해'), 949, fsUncertain);
  Detect('UTF-8', Song('Święta', 'Będę'), CP_UTF8, fsOK);
  Detect('ASCII', Song('Plain', 'text'), CP_UTF8, fsOK);
  Detect('ASCII with tag', Song('Plain', 'text', '#ENCODING:CP1250'#13#10), 1250, fsOK);
  Detect('AUTO tag', Song('Święta', 'text', '#ENCODING:Auto'#13#10), CP_UTF8, fsOK);
  Detect('UTF-8 tag', Song('Święta', 'text', '#ENCODING:UTF-8'#13#10), CP_UTF8, fsOK);
  Detect('version 1.0.0 ignores the tag', '#VERSION:1.0.0'#13#10 + Song('Święta', 'text', '#ENCODING:CP1250'#13#10), CP_UTF8, fsOK);
  Detect('not a song', 'Zażółć gęślą jaźń', 1250, fsNoSong);

  // tag is corrected, line breaks stay
  Data := Encode(Song('Święta', 'Będę', '#ENCODING:CP1250'#13#10), 1250);
  Info := AnalyzeSongFile(Data);
  Check((Info.Status = fsConvert) and (Info.Encoding = feCP1250) and ConvertSongFile(Data, feCP1250, Converted) and
    Same(Converted, Encode(Song('Święta', 'Będę', '#ENCODING:UTF8'#13#10), CP_UTF8)), 'tag of a CP1250 file');
  Data := Encode(Song('Święta', 'Będę', '#Encoding: CP1252'#10), CP_UTF8);
  Info := AnalyzeSongFile(Data);
  Check((Info.Status = fsConvert) and (Info.WrongTag = 'CP1252') and ConvertSongFile(Data, feUTF8, Converted) and
    Same(Converted, Encode(Song('Święta', 'Będę', '#Encoding:UTF8'#10), CP_UTF8)), 'wrong tag of an UTF-8 file');
  Data := Encode(Song('Święta', 'Będę śpiewać całą noc', '#ENCODING:CP1252'#13#10), 1250);
  Info := AnalyzeSongFile(Data);
  Check((Info.Status = fsUncertain) and (Info.Encoding = feCP1250), 'tag contradicts the text');

  // BOM
  SetLength(BOM, 3);
  BOM[0] := $EF; BOM[1] := $BB; BOM[2] := $BF;
  Data := Join(BOM, Encode(Song('Święta', 'Będę'), CP_UTF8));
  Info := AnalyzeSongFile(Data);
  Check((Info.Status = fsConvert) and Info.HasBOM and ConvertSongFile(Data, feUTF8, Converted) and
    Same(Converted, Encode(Song('Święta', 'Będę'), CP_UTF8)), 'UTF-8 with BOM');
  SetLength(LE, 2);
  LE[0] := $FF; LE[1] := $FE;
  Data := Join(LE, TEncoding.Unicode.GetBytes(Song('Święta', 'Będę')));
  Info := AnalyzeSongFile(Data);
  Check((Info.Status = fsConvert) and (Info.Encoding = feUTF16LE) and ConvertSongFile(Data, feUTF16LE, Converted) and
    Same(Converted, Encode(Song('Święta', 'Będę'), CP_UTF8)), 'UTF-16 LE');

  // converting twice does not change anything
  Check(AnalyzeSongFile(Converted).Status = fsOK, 'converted file is ok');

  // no crash with broken data
  SetLength(Data, 0);
  Check(AnalyzeSongFile(Data).Status = fsNoSong, 'empty file');
  Data := Join(Encode(Song('A', 'b'), CP_UTF8), Encode(#0#1#2#0, CP_UTF8));
  Check(AnalyzeSongFile(Data).Status = fsUnreadable, 'binary data');
end;

procedure WriteBytes(const Filename: IPath; const Data: TBytes);
var
  Stream: TBinaryFileStream;
begin
  Filename.GetPath().CreateDirectory(true);
  Stream := TBinaryFileStream.Create(Filename, fmCreate);
  if (Length(Data) > 0) then
    Stream.WriteBuffer(Data[0], Length(Data));
  Stream.Free;
end;

function ReadBytes(const Filename: IPath): TBytes;
var
  Stream: TBinaryFileStream;
begin
  Stream := TBinaryFileStream.Create(Filename, fmOpenRead or fmShareDenyNone);
  SetLength(Result, Stream.Size);
  if (Length(Result) > 0) then
    Stream.ReadBuffer(Result[0], Length(Result));
  Stream.Free;
end;

function ToolCheck(Tool: TFileEncodingTool; const Roots: IInterfaceList): integer;
begin
  Tool.StartCheck(Roots);
  while Tool.CheckStep do ;
  Result := Tool.FoundCount;
end;

type
  TRenames = class
    Text: UTF8String;
    procedure OnRename(var Rename: TSongRename);
  end;

procedure TRenames.OnRename(var Rename: TSongRename);
begin
  Text := Text + Rename.OldArtist + '/' + Rename.OldTitle + '/' + Rename.NewArtist + '/' + Rename.NewTitle + '/' +
    Rename.MovedScores + '|';
  Rename.MovedScores := '1,2';
end;

procedure TestFiles;
var
  Base, Songs, A, B, C, D, Backup: IPath;
  Roots: IInterfaceList;
  Tool: TFileEncodingTool;
  DataA, DataB, DataC, Edited: TBytes;
  Backups: TEncodingBackupArray;
  Renames: TRenames;
  I: integer;
  Lock: THandle;
begin
  Base := Path(UTF8String(GetTempDir) + 'usdx_test_' + IntToStr(GetTickCount64)).AppendPathDelim();
  Songs := Base.Append(Path('songs')).AppendPathDelim();
  Roots := TInterfaceList.Create;
  Roots.Add(Songs);
  A := Songs.Append(Path(UTF8String('Zażółć - gęślą')).Append(Path(UTF8String('piosenka ąę.TXT'))));
  B := Songs.Append(Path('B').Append(Path('b.txt')));
  C := Songs.Append(Path('C').Append(Path('c.txt')));
  D := Songs.Append(Path('D').Append(Path('ok.txt')));
  DataA := Encode(Song('Święta', 'Będę śpiewać całą noc'), 1250);
  DataB := Encode(Song('Źródło', 'ścieżka', '#ENCODING:CP1250'#13#10), 1250);
  DataC := Encode(Song('Żaba', 'śpi'), 28592);
  WriteBytes(A, DataA);
  WriteBytes(B, DataB);
  WriteBytes(C, DataC);
  WriteBytes(D, Encode(Song('Święta', 'Będę'), CP_UTF8));
  WriteBytes(Songs.Append(Path('license.txt')), Encode('Zażółć', 1250));

  Check(FindBackupBase(Base, Roots).Equals(Base), 'backup next to the songs');
  Check(FindBackupBase(Songs, Roots).Equals(Base), 'backup never inside of the songs');
  Check(FindBackupBase(Songs.Append(Path('B')), Roots).Equals(Base), 'backup never below the songs');

  Tool := TFileEncodingTool.Create;
  Check((ToolCheck(Tool, Roots) = 3) and (Tool.Checked = 4) and (Tool.SelectedCount = 3), 'check finds the files');
  Check(Same(ReadBytes(A), DataA), 'check does not change files');

  // C was edited since the check
  Edited := Join(DataC, Encode(#13#10, 1250));
  WriteBytes(C, Edited);
  Backups := FindBackups(Base.Append(BACKUP_DIR));
  Check(Length(Backups) = 0, 'no backups yet');
  Backup := Base.Append(BACKUP_DIR).Append(Path(NewBackupName));
  Renames := TRenames.Create;
  Tool.OnRename := Renames.OnRename;
  for I := 0 to Tool.FileCount - 1 do
    if Tool.Files[I].Filename.Equals(A) then
    begin
      Tool.Files[I].OldArtist := 'Test';
      Tool.Files[I].OldTitle := 'Œwiêta';
    end;
  Check(Tool.StartConvert(Backup, PATH_NONE), 'start conversion');
  while Tool.ConvertStep do ;
  Check((Tool.Done = 2) and (Tool.Changed = 1) and (Tool.Failed = 0), 'convert');
  Check(Same(ReadBytes(A), Encode(Song('Święta', 'Będę śpiewać całą noc'), CP_UTF8)), 'file is converted');
  Check(Same(ReadBytes(C), Edited), 'edited file is not touched');
  Check(Backup.Append(Path('log.txt')).IsFile(), 'log exists');
  Check((Tool.FoundCount = 1) and (Tool.FileCount = 4), 'finished files are not found any more');
  Check(ToolCheck(Tool, Roots) = 1, 'second check');

  Check(Renames.Text = 'Test/Œwiêta/Test/Święta/|', 'song is renamed');
  Renames.Text := '';
  Backups := FindBackups(Base.Append(BACKUP_DIR));
  Check((Length(Backups) = 1) and (Backups[0].Count = 2), 'backup is found');

  // B is edited after the conversion
  Edited := Join(ReadBytes(B), Encode(#13#10, 1250));
  WriteBytes(B, Edited);
  Check(Tool.StartRestore(Backup, false), 'start restore');
  while Tool.RestoreStep do ;
  Check((Tool.Done = 1) and (Tool.Changed = 1) and (Tool.Failed = 0), 'restore');
  Check(Same(ReadBytes(A), DataA), 'original is restored');
  Check(Renames.Text = 'Test/Święta/Test/Œwiêta/1,2|', 'song is renamed back');
  Check(Same(ReadBytes(B), Edited), 'later changes are kept');
  Check(Tool.StartRestore(Backup, true), 'start forced restore');
  while Tool.RestoreStep do ;
  Check((Tool.Done = 1) and (Tool.Skipped = 1) and Same(ReadBytes(B), DataB), 'forced restore');
  Check(FileSystem.FileFind(Backup.Append(Path('replaced')).Append('*.txt'), 0).HasNext, 'replaced file is kept');

  // the folder of the song is gone
  A.DeleteFile;
  FileSystem.RemoveDir(A.GetPath());
  Tool.StartRestore(Backup, false);
  while Tool.RestoreStep do ;
  Check((Tool.Done = 0) and (Tool.Skipped = 2) and not A.GetPath().Exists(), 'missing folder is skipped');

  // backup is not possible: nothing is changed
  ToolCheck(Tool, Roots);
  Check(not Tool.StartConvert(D.Append(Path('x')), PATH_NONE) and Same(ReadBytes(B), DataB), 'no conversion without backup');

  // the game keeps the score database open like this (SQLite)
  Lock := FileOpen(D.ToWide(), fmOpenReadWrite or fmShareDenyNone);
  Check(Lock <> THandle(-1), 'open a file twice');
  Check(CopyOpenFile(D, Base.Append(Path('copy.db'))) and Same(ReadBytes(D), ReadBytes(Base.Append(Path('copy.db')))),
    'copy a file that is opened by the game');
  {$IFDEF MSWINDOWS}
  Check(not FileSystem.CopyFile(D, Base.Append(Path('copy2.db')), true), 'the other copy function would fail');
  {$ENDIF}
  FileClose(Lock);

  // without backup
  Check(Tool.StartConvert(PATH_NONE, Base.Append(Path('only.log'))), 'conversion without backup');
  while Tool.ConvertStep do ;
  Check((Tool.Done = 2) and Base.Append(Path('only.log')).IsFile(), 'log without backup');
  Tool.Free;
  Renames.Free;
  WriteLn('files: ', Base.ToUTF8());
end;

begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteFileSystemCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  TestDetection;
  TestFiles;
  WriteLn('Failures: ', Failures);
  if (Failures > 0) then
    Halt(1);
end.
