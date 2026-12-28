unit ImLangStudioView;

{
  Z.ImLang Studio 2.0 - full-window procedural workbench view.

  One TUIView paints the entire IDE (top bar, activity rail, library panel,
  code editor, live preview with rulers and adaptive grid, inspector with a
  colour picker modal, learning centre, help sheet) and handles all pointer,
  keyboard and text input.  The only LCL widget on the form is the
  TDrawEngine_OpenGL host declared in the .lfm; every other pixel is drawn by
  Z.DrawEngine.  See docs/UI_PRODUCT_DESIGN.md and docs/UI_DESIGN.md.
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  SysUtils, Classes, Math, Forms, Dialogs, Process,
  Z.Core, Z.Geometry2D, Z.MemoryRaster, Z.DrawEngine,
  Z.DrawEngine.UI.Types, Z.DrawEngine.UI.Theme, Z.DrawEngine.UI.Core,
  Z.DrawEngine.UI.Text,
  Z.PascalStrings,
  ZUIDemo.Host, ZUIDemo.GDIText,
  Z.ImLang.Types, Z.ImLang.Catalog, Z.ImLang.Engine, Z.ImLang.Export, Z.ImLang,
  Z.ImLang.Integrations, Z.ImLang.AutoMatch, Z.ImLang.ProjectFonts, ImLangWorkbenchData;

type
  TStudioPanel = (spExamples, spStyles, spEffects, spAbout);
  TStudioModal = (smNone, smColor, smLearn, smHelp, smDiags, smFont, smStyleForm, smAI, smAuto);
  TStudioDrag = (drNone, drSelect, drPan, drQuality, drSV, drHue, drAlpha,
    drSplitEditor, drSplitLibrary, drSplitInspector, drSplitStack);

  TStudioSnap = record
    Code: string;
    Caret: Integer;
  end;

  TStudioLine = record
    Text: string;
    Kind: Byte;     // 0 body, 1 title, 2 section, 3 code, 4 blank
    H: TDEFloat;
  end;

  TStudioFontEntry = record
    Path: string;
    Name: string;
    FontInfo: string;
    SizePt: Integer;
    Glyphs: Integer;
    Bytes: Int64;
    Bundled: Boolean;
  end;

  TImLangStudioView = class(TUIView)
  public
    OwnerForm: TForm;
  private
    { ---- document & editor ---- }
    FCode: string;
    FCodeLines: TStringList;
    FLineStarts: array of Integer;
    FDisplayName, FCurrentFile: string;
    FDirty: Boolean;
    FCaret, FSelAnchor: Integer;
    FEditorFocused, FBlinkOn: Boolean;
    FCaretTime: Double;
    FEditorScroll: Integer;
    FEditorTextX, FEditorTextTop, FEditorTextBottom, FEditorTextW: TDEFloat;
    FCodeRenderer: TGDITextRenderer;
    FCodeInkTop: TDEFloat;
    FLineH: TDEFloat;
    FUndo, FRedo: array of TStudioSnap;
    FUndoCount, FRedoCount: Integer;

    { ---- render / preview ---- }
    FPreviewDir, FDataDir: string;
    FPreviewRaster: TMRaster;
    FPreviewW, FPreviewH: Integer;
    FPreviewFile: string;
    FPendingUiState: string;
    FPreviewHasAlpha: Boolean;
    FNeedFit, FRenderFailed, FFitMode: Boolean;
    FZoom, FOriginX, FOriginY: Double;
    FPanStartX, FPanStartY, FPanOriginX, FPanOriginY: TDEFloat;
    FShowRulers, FShowGrid, FShowChecker: Boolean;
    FLive, FRenderPending: Boolean;
    FNextRenderAt: QWord;
    FLastStmtCount: Integer;
    FLastRenderMs: Int64;
    FLastOK: Boolean;
    FLastMsg, FLastOutName: string;
    FDiagLines: TStringList;
    FDiagHasError: Boolean;

    { ---- panels & library ---- }
    FPanel: TStudioPanel;
    FPanelOpen: Boolean;
    FExampleFilter: array of Integer;
    FCat, FSearchText: string;
    FSearchActive: Boolean;
    FExampleSel, FExampleScroll: Integer;
    FChipRects: array of TUIRect;
    FChipLabels: array of string;
    FStyleIndex, FPaletteIndex, FPalettePage, FStyleScroll: Integer;
    FPaletteNames: TImStringArray;
    FThumbs: array of TMRaster;
    FThumbsTried: Boolean;
    FStyleRects, FPalRects: array of TUIRect;
    FStyleVisible: array of Integer;
    FStyleCatFilter: string;
    FStyleCatRects: array[0..7] of TUIRect;
    FStyleCatLabels: array[0..7] of string;
    { v1.11 template library mode }
    FStyleMode: Integer;
    FStyleTabRects: array[0..1] of TUIRect;
    FTemplateVisible: array of Integer;
    FTemplateRects: array of TUIRect;
    FTemplateIndex, FTemplateScroll: Integer;

    { ---- style form modal ---- }
    FStyleFormIdx, FStyleFormTemplate, FStyleFocusField: Integer;
    FStyleFieldNames, FStyleFieldVals: TImStringArray;
    FSFFieldRects: array of TUIRect;
    RStyleModal, RStyleClose, RStyleInsert, RStyleReset: TUIRect;

    { ---- font library / Z-FontStudio modal ---- }
    FFontNames: TStringList;
    FFontLib: array of TStudioFontEntry;
    FFontRows: array of Integer;
    FFontTab, FFontRowSel, FFontScroll: Integer;
    FFontPresetId, FFontAlias, FFontSearch, FFontLibraryDir, FFontCLI: string;
    FFontStatus, FFontResultPath: string;
    FFontBusy, FFontOk, FFontSystemLoaded: Boolean;
    RFontModal, RFontClose, RFontTabLib, RFontTabGen, RFontSearch,
      RFontSearchClear, RFontRescan, RFontList, RFontDetail,
      RFontPrimary: TUIRect;
    RFontAliasBtn: array[0..3] of TUIRect;
    RFontPresetBtn: array[0..5] of TUIRect;

    { ---- AI / zSD integration modal ---- }
    FAIKind: Integer; // 0 zSD image, 1 LLM compose
    FAIPrompt, FAIStatus: string;
    FAIBusy, FAIOk: Boolean;
    RAIModal, RAIClose, RAIPrompt, RAISD, RAICompose: TUIRect;

    { ---- auto match modal (v1.10) ---- }
    FAutoPath, FAutoText, FAutoIntent, FAutoStatus: string;
    FAutoFocus: Integer;
    FAutoBusy, FAutoOk: Boolean;
    FAutoResult: TImAutoResult;
    RAutoModal, RAutoClose, RAutoPath, RAutoDir, RAutoFile, RAutoText,
      RAutoIntent, RAutoRun, RAutoInsert, RAutoResultBox: TUIRect;

    { ---- effects panel ---- }
    FEffectRects: array of TUIRect;

    { ---- flexible layout / pop-out preview ---- }
    FLayoutMode: Integer;
    FLibW, FInspW, FEditorRatio, FStackRatio: TDEFloat;
    FPrevX, FPrevY: TDEFloat;
    FLivePreviewFile: string;
    FPopoutLaunched: Boolean;

    { ---- learning centre ---- }
    FModal: TStudioModal;
    FLearnIndex: Integer;
    FLearnScroll: Double;
    FLearnDirty: Boolean;
    FLearnLines: array of TStudioLine;
    FLearnTotalH: TDEFloat;
    FLearnTocRects: array of TUIRect;
    FLearnTocLabels: array of string;

    { ---- export / colour picker ---- }
    FFormatIndex, FQuality: Integer;
    FMatte: TImRGBA;
    FInspScroll: Double;
    FPickH, FPickS, FPickV: Double;
    FPickA: Byte;
    FPickOld: TImRGBA;
    FColorHexEdit: string;
    FColorHexFocus, FColorHexBad: Boolean;

    { ---- input / toast ---- }
    FDrag: TStudioDrag;
    FMouseX, FMouseY: TDEFloat;
    FToastTitle, FToastMsg: string;
    FToastKind: Byte;
    FToastUntil: QWord;

    { ---- built-in MCP HTTP status pill ---- }
    FMcpActive: Boolean;
    FMcpUrl, FMcpError: string;

    { ---- layout ---- }
    RW, RH: TDEFloat;
    RTop, RRail, RLib, RPanelBody, REditor, RPreview, RInspector, RStatus: TUIRect;
    RTopRender, RTopLive, RTopExport, RTopExportAll, RTopHelp, RTopOpen,
      RTopSave, RTopPanel, RRailHelp, RTopLayout, RTopPopout, RTopFont, RTopSD, RTopAI,
      RTopAuto: TUIRect;
    RStatusMcp: TUIRect;
    RSearchBox, RSearchClear: TUIRect;
    REditorTabBar, RDiagBar: TUIRect;
    RPrevToolbar, RPrevCorner, RPrevRulerH, RPrevRulerV, RCanvas: TUIRect;
    RPrevBtnMinus, RPrevBtnPlus, RPrevBtnFit, RPrevBtnRulers, RPrevBtnGrid,
      RPrevBtnChecker, RPrevBtn100: TUIRect;
    RInspFmt: array[0..8] of TUIRect;
    RInspQualityTrack, RInspQualityHit, RInspSwatch, RInspMatteText,
      RInspPick, RInspAlphaHint, RInspExport, RInspExportAll, RInspDoc: TUIRect;
    RInspQuick: array[0..8] of TUIRect;
    RInspToggles: array[0..3] of TUIRect;
    RInspZoom: array[0..3] of TUIRect;
    RModal, RColorSV, RColorHue, RColorAlpha, RColorHex, RColorApply,
      RColorCancel, RColorClose, RColorOld, RColorNew: TUIRect;
    RColorPresets: array[0..19] of TUIRect;
    RLearnModal, RLearnBody, RLearnClose, RLearnUse: TUIRect;
    RHelpModal, RHelpClose: TUIRect;
    RDiagsModal, RDiagsClose: TUIRect;

    { ---- helpers implemented in .inc files ---- }
    procedure RebuildLines;
    procedure PushUndo;
    procedure DoUndo;
    procedure DoRedo;
    procedure ScheduleRender;
    procedure ClearPreviewDir;
    function PickPreviewFile(const Outputs: TImStringArray): string;
    function DetectAlpha: Boolean;
    procedure LoadPreviewFile(const P: string);
    procedure SetCaret(Pos: Integer; Extend: Boolean);
    function PosToLine(Pos: Integer): Integer;
    procedure PosToLineCol(Pos: Integer; out Line, ColByte: Integer);
    procedure EnsureCaretVisible;
    procedure ReplaceSelection(const S: string; RecordUndo: Boolean);
    procedure InsertText(const S: string; RecordUndo: Boolean);
    function DeleteSelection: Boolean;
    procedure AfterCodeChange;
    procedure RefreshExampleFilter;
    procedure RefreshChips;
    procedure UpdateLayout;
    procedure AddToast(const T, M: string; Kind: Byte);
    procedure SetPickFromRgba(const C: TImRGBA);
    function PickRgba: TImRGBA;
    procedure SyncPickToHex;
    procedure PickFromSV(X, Y: TDEFloat);
    procedure PickFromHue(X: TDEFloat);
    procedure PickFromAlpha(X: TDEFloat);
    procedure TryApplyHexEdit;
    procedure ApplyColorPick;
    procedure UpdateLearnCache(D: TDrawEngine);
    procedure ClampScrolls;
    procedure SyncThumbs;
    function FindDataDir: string;
    function EditorPointToPos(X, Y: TDEFloat): Integer;
    function QualityEnabled: Boolean;
    procedure SetQualityFromX(X: TDEFloat);
    procedure SetZoomAt(const NewZoom: Double; const PX, PY: TDEFloat);
    procedure ZoomCenter(NewZoom: Double);
    function ActiveModal: Boolean;
    procedure PaintTopButton(D: TDrawEngine; const R: TUIRect; const Caption: string;
      Kind: Byte; Enabled: Boolean = True);
    procedure ApplyUiStateNow(const S: string);

    { ---- painting ---- }
    procedure PaintTopBar(D: TDrawEngine);
    procedure PaintRail(D: TDrawEngine);
    procedure PaintLibrary(D: TDrawEngine);
    procedure PaintExamplesPanel(D: TDrawEngine);
    procedure PaintStylesPanel(D: TDrawEngine);
    procedure PaintAboutPanel(D: TDrawEngine);
    procedure PaintEditor(D: TDrawEngine);
    procedure PaintPreview(D: TDrawEngine);
    procedure PaintRulers(D: TDrawEngine);
    procedure PaintPreviewCanvas(D: TDrawEngine);
    procedure PaintInspector(D: TDrawEngine);
    procedure PaintStatus(D: TDrawEngine);
    procedure PaintToasts(D: TDrawEngine);
    procedure PaintModal(D: TDrawEngine);
    procedure PaintColorModal(D: TDrawEngine);
    procedure PaintLearnModal(D: TDrawEngine);
    procedure PaintHelpModal(D: TDrawEngine);
    procedure PaintDiagsModal(D: TDrawEngine);
    procedure PaintFontModal(D: TDrawEngine);
    procedure PaintAIModal(D: TDrawEngine);
    procedure PaintAutoModal(D: TDrawEngine);
    procedure PaintStyleFormModal(D: TDrawEngine);
    procedure OpenAIModal(Kind: Integer);
    procedure AIModalAction(Compose: Boolean);
    procedure OpenAutoModal;
    procedure AutoRunMatching;
    procedure AutoInsertResult;
    procedure AutoBrowseDir;
    procedure AutoBrowseFile;
    procedure PaintEffectsPanel(D: TDrawEngine);

  protected
    procedure DoPaint(D: TDrawEngine); override;
    procedure DoMouseDown(const P: TUIPointerEvent; var Handled: Boolean); override;
    procedure DoMouseMove(const P: TUIPointerEvent; var Handled: Boolean); override;
    procedure DoMouseUp(const P: TUIPointerEvent; var Handled: Boolean); override;
    procedure DoMouseWheel(const P: TUIPointerEvent; var Handled: Boolean); override;
    procedure DoKeyDown(const K: TUIKeyEvent; var Handled: Boolean); override;
    procedure DoTextInput(const S: SystemString; var Handled: Boolean); override;
    procedure DoTick(const Dt: Double); override;
  public
    { assigned by the host form: click on the status-bar MCP pill toggles the server }
    McpToggle: TNotifyEvent;
    constructor Create; override;
    destructor Destroy; override;
    procedure SetMcpStatus(Active: Boolean; const Url, Err: string);
    procedure ShowToast(const T, M: string; Kind: Byte);
    procedure ApplyUiState(const S: string);
    procedure RenderNow(Notify: Boolean);
    procedure ToggleLive;
    procedure LoadExample(Index: Integer);
    procedure InsertStyle(Idx: Integer);
    procedure OpenLearn(Idx: Integer);
    procedure OpenColorPick;
    procedure OpenDiags;
    procedure OpenHelp;
    procedure CloseModal;
    function HandleEscape: Boolean;
    procedure DoOpenFile;
    function OpenProject(const Path: string): Boolean;
    procedure DoSaveFile(AsNew: Boolean);
    procedure DoExportCurrent;
    procedure DoExportAllFormats;
    procedure ToggleRulers;
    procedure ToggleGrid;
    procedure ToggleChecker;
    procedure FitPreview;
    procedure ZoomStep(Dir: Integer);
    procedure ZoomTo(Z: Double);
    procedure RefreshStyleFilter;
    procedure RefreshTemplateFilter;
    procedure OpenStyleForm(Idx: Integer);
    procedure OpenTemplateForm(Idx: Integer);
    procedure InsertStyleForm;
    procedure OpenFontModal;
    procedure BuildSelectedFont;
    procedure LoadSystemFonts;
    procedure ScanFontLibrary(const SelectPath: string = '');
    procedure RefreshFontRows(KeepPath: Boolean = False);
    function StudioFontLibraryDir: string;
    function StudioFindFontStudioCLI: string;
    function SelectedLibraryFont: Integer;
    procedure ApplyLibraryFont;
    function StudioUpsertFontFileLine(const Src, Alias, FontPath: string): string;
    procedure PopOutPreview;
    procedure CycleLayout;
    procedure SetLayoutMode(M: Integer);
    procedure AppendScriptSnippet(const Src, Msg: string);
    procedure CopyLivePreview(const P: string);
  end;

implementation

{$I ImLangStudioView.Util.inc}
{$I ImLangStudioView.Logic.inc}
{$I ImLangStudioView.Paint.inc}
{$I ImLangStudioView.Input.inc}

end.