Unit FormMain;

{$mode objfpc}{$H+}

Interface

Uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls, EditBtn, ExtCtrls,
  CheckLst, ComCtrls;

Type

  { TfrmMain }

  TfrmMain = Class(TForm)
    Bevel1: TBevel;
    btnClean: TButton;
    btnScan: TButton;
    btnManageExclusions: TButton;
    edtRootFolder: TDirectoryEdit;
    Label1: TLabel;
    lvFolders: TListView;
    sbMain: TStatusBar;
    Procedure btnCleanClick(Sender: TObject);
    Procedure btnManageExclusionsClick(Sender: TObject);
    Procedure btnScanClick(Sender: TObject);
    Procedure FormCreate(Sender: TObject);
    Procedure FormDestroy(Sender: TObject);
    Procedure lvFoldersColumnClick(Sender: TObject; Column: TListColumn);
  Private
    FExclude: TStringList;
  Public

  End;

Var
  frmMain: TfrmMain;

Implementation

Uses
  IniFiles, FileSupport;

{$R *.lfm}

{ TfrmMain }

Procedure TfrmMain.FormCreate(Sender: TObject);
Var
  oIni: TIniFile;
Begin
  FExclude := TStringList.Create;
  FExclude.Sorted := True;
  FExclude.Duplicates := dupIgnore;
  FExclude.Delimiter := '<';

  // Load Settings
  oIni := TIniFile.Create(ChangeFileExt(Application.ExeName, '.settings'));
  Try
    edtRootFolder.Directory := IncludeTrailingPathDelimiter(oIni.ReadString(
      'Default', 'Directory', 'B:\'));
    FExclude.DelimitedText := oIni.ReadString('Default', 'Exclude', 'PORTABLEAPPS.COM\DATA\');
  Finally
    oIni.Free;
  End;
End;

Procedure TfrmMain.FormDestroy(Sender: TObject);
Var
  oIni: TIniFile;
Begin
  // Save Settings
  oIni := TIniFile.Create(ChangeFileExt(Application.ExeName, '.settings'));
  Try
    oIni.WriteString('Default', 'Directory', IncludeTrailingPathDelimiter(
      edtRootFolder.Directory));
    oIni.WriteString('Default', 'Exclude', FExclude.DelimitedText);
  Finally
    oIni.Free;
  End;

  FExclude.Free;
End;

Procedure TfrmMain.lvFoldersColumnClick(Sender: TObject; Column: TListColumn);
Begin
  lvFolders.SortColumn := Column.Index;
End;

Procedure TfrmMain.btnScanClick(Sender: TObject);
Var
  oSearchRec: TSearchRec;
  iTemp: Integer;
  sBase: String;
  oTemp: TListItem;
  sDataDir: String;

Begin
  sBase := IncludeTrailingPathDelimiter(edtRootFolder.Directory) + 'PortableApps\';
  If Not DirectoryExists(sBase) Then
  Begin
    ShowMessage('Directory does not exist');
    Exit;
  End;

  lvFolders.BeginUpdate;
  lvFolders.Items.BeginUpdate;
  Cursor := crHourGlass;
  Screen.Cursor := crHourglass;
  sbMain.SimpleText := 'Scanning...';
  Try
    lvFolders.Items.Clear;

    iTemp := FindFirst(sBase + '*.*', faDirectory, oSearchRec);
    Try
      While (iTemp = 0) Do
      Begin
        If ((oSearchRec.Attr And faDirectory) > 0) And (oSearchRec.Name <> '.') And
          (oSearchRec.Name <> '..') Then
        Begin
          sDataDir := oSearchRec.Name + '\Data\';

          If DirectoryExists(sBase + sDataDir) Then
          Begin
            oTemp := lvFolders.Items.Add;
            oTemp.Caption := sDataDir;

            oTemp.SubItems.Add(Format('%d', [FileCount(sBase + oSearchRec.Name + '\Data', '*.*')]));
            oTemp.SubItems.Add(Format('%.3f',
              [FileSize(sBase + oSearchRec.Name + '\Data', '*.*') / (1024 * 1024)]));

            oTemp.Checked := FExclude.IndexOf(UpperCase(sDataDir)) = -1;
          End;
        End;

        iTemp := FindNext(oSearchRec);
      End;
    Finally
      FindClose(oSearchRec);
    End;
  Finally
    Screen.Cursor := crDefault;
    Cursor := crDefault;
    lvFolders.Items.EndUpdate;
    lvFolders.EndUpdate;
    sbMain.SimpleText := Format('%d folders found', [lvFolders.Items.Count]);
  End;
End;

Procedure TfrmMain.btnManageExclusionsClick(Sender: TObject);
Var
  i: Integer;
Begin
  FExclude.Clear;
  // Permanent exclusion, though can still be manually overridden on delete
  FExclude.Add('PORTABLEAPPS.COM\DATA\');

  For i := 0 To lvFolders.Items.Count - 1 Do
    If Not lvFolders.Items[i].Checked Then
      FExclude.Add(UpperCase(lvFolders.Items[i].Caption));
End;

Procedure TfrmMain.btnCleanClick(Sender: TObject);
Var
  sBase: String;
  i: Integer;
  sDataDir: String;
Begin
  sBase := IncludeTrailingPathDelimiter(edtRootFolder.Directory) + 'PortableApps\';

  btnClean.Enabled := False;
  btnScan.Enabled := False;
  btnManageExclusions.Enabled := False;
  edtRootFolder.Enabled := False;
  Screen.Cursor := crHourGlass;
  Cursor := crHourGlass;
  Try
    For i := 0 To lvFolders.Items.Count - 1 Do
      If lvFolders.Items[i].Checked Then
      Begin
        sDataDir := lvFolders.Items[i].Caption;

        sbMain.SimpleText := 'Deleting ' + sBase + sDataDir + '...';
        Application.ProcessMessages;

        If DirectoryExists(sBase + sDataDir) Then
          DeleteDirectoryEx(sBase + sDataDir);
      End;

    btnScan.Click;
  Finally
    btnClean.Enabled := True;
    btnScan.Enabled := True;
    btnManageExclusions.Enabled := True;
    edtRootFolder.Enabled := True;
    Screen.Cursor := crDefault;
    Cursor := crDefault;
  End;
End;

End.
