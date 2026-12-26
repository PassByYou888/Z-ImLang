unit _343_ImLangWorkbenchForm;

{
  Z.ImLang Studio 2.0 - host form.

  The .lfm declares only the form and the TDrawEngine_OpenGL surface.  Every
  visible control is painted and handled by TImLangStudioView (procedural UI,
  see docs/UI_DESIGN.md).  This form wires global shortcuts, applies
  --ui-state=... for screenshot batches, and creates the view in BuildScene.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  Interfaces, Forms, Classes, SysUtils,
  Z.DrawEngine.UI.Core, Z.DrawEngine.UI.Types,
  ZUIDemo.Host, ImLangStudioView;

type
  TImLangWorkbenchForm = class(TZUIDemoForm)
  private
    FStudio: TImLangStudioView;
    procedure ApplyCliState;
  protected
    procedure BuildScene; override;
    procedure ExtraKey(Key: Word; Shift: TShiftState; var Handled: Boolean); override;
  end;

function CreateStudioForm(AOwner: TComponent): TForm;

implementation

{$R *.lfm}

procedure TImLangWorkbenchForm.BuildScene;
begin
  FStudio := TImLangStudioView.Create;
  FStudio.OwnerForm := Self;
  FStudio.Bounds := Scene.Root.ClientRect;
  FStudio.Anchors := [akLeft, akTop, akRight, akBottom];
  FStudio.Visible := True;
  FStudio.Enabled := True;
  FStudio.Focusable := True;
  FStudio.TabStop := True;
  FStudio.HitTestable := True;
  FStudio.ShowFocusRing := False;
  Scene.Root.Add(FStudio);
  FStudio.Focus;
  ApplyCliState;
end;

procedure TImLangWorkbenchForm.ApplyCliState;
var
  I: Integer;
  P, V: string;
begin
  if FStudio = nil then
      Exit;
  for I := 1 to ParamCount do
    begin
      P := ParamStr(I);
      if Copy(P, 1, 11) = '--ui-state=' then
      begin
        V := Copy(P, 12, MaxInt);
        FStudio.ApplyUiState(V);
      end
      else if (P = '--ui-state') and (I < ParamCount) then
          FStudio.ApplyUiState(ParamStr(I + 1));
    end;
end;

procedure TImLangWorkbenchForm.ExtraKey(Key: Word; Shift: TShiftState;
  var Handled: Boolean);
begin
  Handled := False;
  if FStudio = nil then
      Exit;

  { F1 help, F5 render }
  if Key = 112 then
  begin
    FStudio.OpenHelp;
    Handled := True;
    Exit;
  end;
  if Key = 116 then
  begin
    FStudio.RenderNow(True);
    Handled := True;
    Exit;
  end;
  if Key = 27 then
  begin
    if FStudio.HandleEscape then
        Handled := True;
    Exit;
  end;
  if (ssCtrl in Shift) and (not (ssAlt in Shift)) then
  begin
    if (Key = Ord('S')) or (Key = 83) then
    begin
      FStudio.DoSaveFile(ssShift in Shift);
      Handled := True;
    end
    else if (Key = Ord('O')) or (Key = 79) then
    begin
      FStudio.DoOpenFile;
      Handled := True;
    end
    else if (Key = Ord('E')) or (Key = 69) then
    begin
      if ssShift in Shift then
          FStudio.DoExportAllFormats
      else
          FStudio.DoExportCurrent;
      Handled := True;
    end
    else if (Key = Ord('R')) or (Key = 82) then
    begin
      FStudio.ToggleRulers;
      Handled := True;
    end
    else if (Key = Ord('G')) or (Key = 71) then
    begin
      FStudio.ToggleGrid;
      Handled := True;
    end
    else if (Key = Ord('0')) or (Key = 48) then
    begin
      FStudio.FitPreview;
      Handled := True;
    end
    else if (Key = Ord('=')) or (Key = Ord('+')) or (Key = 187) or (Key = 61) then
    begin
      FStudio.ZoomStep(1);
      Handled := True;
    end
    else if (Key = Ord('-')) or (Key = Ord('_')) or (Key = 189) or (Key = 109) then
    begin
      FStudio.ZoomStep(-1);
      Handled := True;
    end
    else if Key = 13 then
    begin
      FStudio.RenderNow(True);
      Handled := True;
    end;
  end;
end;

function CreateStudioForm(AOwner: TComponent): TForm;
begin
  Result := TImLangWorkbenchForm.Create(AOwner);
end;

end.