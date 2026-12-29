# ComVB6DLL - an Office automation DLL for VB6

A plain 32-bit Windows DLL (**no Regsvr32 registration**) which gives the COM
automation of MyFBFramework (mff/com.bi + mff/tlb.bi) to the VB6 `Declare` statement as
flat functions: open, read, write, formulas, formats, charts, tables, replace, save for Excel/Word.

## Files

| File | Description |
|---|---|
| `ComVB6DLL.bas` | source of the DLL (FreeBASIC) |
| `ComVB6DLL.dll` | **32-bit** DLL - the one for VB6 (VB6 is a 32-bit process) |
| `ComVB6DLL64.dll` | 64-bit DLL - for 64-bit hosts / Test_Client (TEST64) |
| `Test_Client.bas` | FreeBASIC smoke test (loads the DLL at run time, as VB6 does) |
| `VB6Sample/ComVB6Demo.vbp` | VB6 sample project (two buttons: Excel and Word) |
| `VB6Sample/modComVB6.bas` | **all the Declare statements + two complete samples** (the main reference) |
| `VB6Sample/frmMain.frm` | the sample form |

## Use from VB6 (three steps)

1. Put `ComVB6DLL.dll` into the output folder of the VB6 EXE (or System32).
2. Add `VB6Sample/modComVB6.bas` to the project (Project -> Add Module).
3. Call it (`Demo_Excel` / `Demo_Word` in `modComVB6.bas` are complete samples, call them
   from a button or the Immediate window; if the form of `VB6Sample\ComVB6Demo.vbp` does not
   load in your VB6, make a new form and put `Demo_Version/Demo_Excel/Demo_Word`
   on its buttons, that is all of it):

```vb
Dim h As Long
h = XlSessionNew()                                  ' start Excel + a new workbook
XlSheetAdd h, "Scores"
XlCellSetText h, "Scores", "A1", "Name"
XlCellSetNum h, "Scores", "B2", 88
XlCellSetFormula h, "Scores", "B4", "=SUM(B2:B3)"
MsgBox XlCellGetNum(h, "Scores", "B4")                ' read the result of the formula: 88
XlChartAdd h, "Scores", "A1:B2", "Score comparison", 51     ' columns
XlSaveBookAs h, App.Path & "\demo.xlsx"             ' save as .xlsx
XlSessionClose h, 0                                 ' close and quit Excel
```

Word is the same: `WdSessionNew -> WdParaAddStyle(built-in style -2=Heading 1 -3=Heading 2 -1=Normal) ->
WdTableAdd/WdTableCellSet/WdTableBorders/WdTableCellColor -> WdReplaceAll ->
WdSaveDocAs -> WdSessionClose`, read with `WdParaCount/WdParaText`.

After an error `VBComLastErrorText()` gives its text.

## API

**General**: `VBComVersion`, `VBComLastErrorText`

**Excel** (a session = a process of Excel + one workbook):
`XlSessionNew` / `XlSessionOpenFile(path)` / `XlSessionClose(h, bDoSave)` /
`XlVisible(h, bShow)` / `XlSheetAdd(h, name)` / `XlSheetCount(h)` /
`XlCellSetText(h, sheet, addr, s)` / `XlCellSetNum(h, sheet, addr, dbl)` /
`XlCellSetFormula(h, sheet, addr, f)` / `XlCellGetText(h, sheet, addr) As String` /
`XlCellGetNum(h, sheet, addr) As Double` /
`XlRangeFormat(h, sheet, addr, bBold, backColor)` (backColor -1 leaves the color) /
`XlChartAdd(h, sheet, srcRange, title, chartType)` (51=columns 4=line) /
`XlSaveBook(h)` / `XlSaveBookAs(h, path)` (.xlsx)

**Word** (a session = a process of Word + one document):
`WdSessionNew` / `WdSessionOpenFile(path)` / `WdSessionClose(h, bDoSave)` /
`WdVisible(h, bShow)` / `WdParaAddStyle(h, text, styleId)` /
`WdParaCount(h)` / `WdParaText(h, idx) As String` /
`WdReplaceAll(h, find, repl)` / `WdTableAdd(h, rows, cols)` returns the number of the table /
`WdTableCellSet(h, tbl, r, c, s)` / `WdTableCellColor(h, tbl, r, c, backColor)` /
`WdTableBorders(h, tbl, bOn)` / `WdChartAdd(h, chartType, cats, series)` /
`WdSaveDoc(h)` / `WdSaveDocAs(h, path)`

The data of `WdChartAdd`: categories `"Q1|Q2|Q3"`; series are separated by semicolons, each one is
`"Name|v1|v2|v3"`, for example `"Sales|10|20|30;Cost|5|8|6"`.

## 64-bit Office VBA (the VBA of Excel/Word)

`VBA64\modVBA64.bas` is the 64-bit module: every declaration has **PtrSafe**, handles are **LongPtr**
and Lib is **ComVB6DLL64.dll** (64-bit). To use it:

1. Put `ComVB6DLL64.dll` into `C:\Windows\System32` (64-bit) or next to the workbook/document.
2. VBA editor of Office -> File -> Import File -> `modVBA64.bas`.
3. Run a macro:
   - `Demo_Excel64_MakeWordReport` in **Excel**: reads the current workbook and makes a Word
     report through the DLL (paragraphs + table + save).
   - `Demo_Word64_MakeExcelBook` in **Word**: makes an Excel workbook through the DLL
     (data + formulas + chart + save).
   - The VBA of a 32-bit Office uses the 32-bit `ComVB6DLL.dll` + the declarations of VB6Sample
     (without `PtrSafe`, `Long` instead of `LongPtr`, the DLL name is `ComVB6DLL.dll`).

## 32-bit OCX example (a control for the VB6 toolbox)

`..\ComOcx\` is a **real OCX (ActiveX control)** written by hand in FreeBASIC (32-bit):

- **Register** (once, as administrator or per user):
  `C:\Windows\SysWOW64\regsvr32.exe MffOcX.ocx`
  (32-bit regsvr32; DllRegisterServer of this OCX writes to **HKCU\Software\Classes**,
  a per-user registration which needs no administrator)
- **In VB6**: Project -> Components (Ctrl+T) -> Browse -> `MffOcX.ocx` -> the control is in the toolbox ->
  put it on a form -> code `MffOcX1.Caption = "hello"` / `MffOcX1.Value = 42` /
  `MsgBox MffOcX1.Value` / `MffOcX1.Refresh` / `MffOcX1.AboutBox`
  (late bound through IDispatch; **an empty property window is normal**: there is no typelib.
  For v2: DllRegisterServer can make and register one with ICreateTypeLib2).
- **Unregister**: `C:\Windows\SysWOW64\regsvr32.exe /u MffOcX.ocx`
- Source `MffOcX.bas`: IUnknown/IDispatch by hand (properties Caption/Value, methods
  Refresh/AboutBox) + IOleObject + IOleInPlaceObject + IViewObject2 +
  IPersistPropertyBag + IPersistStreamInit + IClassFactory + self registration,
  with drawing (visible in the VB6 designer).
- Test: `tests\Com_Ocx_Test.bas` (registers with LoadLibrary ->
  `CreateObject("MffOcX.Control")`, writes and reads -> unregisters; 32-bit ALL PASS).

## Compile the DLL

```bat
fbc32 -dll ComVB6DLL.bas   &:: 32-bit (for VB6)
fbc64 -dll ComVB6DLL.bas   &:: 64-bit
```
(fbc is in `VisualFBEditor\compiler\`; the include path is the root folder of MyFbFramework)

## Smoke test

```bat
fbc64 -d TEST64 Test_Client.bas   &:: 64-bit (with ComVB6DLL64.dll)
fbc32 Test_Client.bas             &:: 32-bit (with ComVB6DLL.dll)
Test_Client.exe
```
The results go to the console and to `Test_Client_out.txt`; the current folder gets
`ComVB6DLL_demo.xlsx / .docx`.

## Limits / notes

- **Bitness**: VB6 can load only the 32-bit `ComVB6DLL.dll`; the bitness of Office does not matter
  (Office is an out-of-process server, a 32-bit client can drive a 32 or 64-bit Office).
- **Word charts** (`WdChartAdd`) are tested in a 64-bit host; in 32-bit the data grid of the chart
  (ChartData.Activate) is sometimes unstable: after a crash use a 64-bit host or insert
  the chart by hand in Word.
- The number of a session is an index of a pool, 1..32; a session which was not closed ends when the
  process unloads the DLL, but always close what you open.
- Strings are BSTR: `ByVal s As String` of VB6 arrives as a BSTR and the VB6 runtime calls
  SysFreeString for an `As String` result, so neither side leaks.
