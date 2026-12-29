Attribute VB_Name = "modVBA64"
'==============================================================================
' modVBA64.bas - a sample module: 64-bit Office VBA calls ComVB6DLL64.dll
'
' For the VBA of 64-bit Excel/Word (Office 2010+ 64-bit).
' Important: Declare must have **PtrSafe**; pointers/handles are LongPtr.
'
' Use: put ComVB6DLL64.dll into System32 or the folder of this workbook,
'       import this module (File->Import File), run Demo_Excel64 / Demo_Word64.
'
' Note: the VBA of Excel drives **another** process, Word (and the other way round):
'       an application does not need this to automate itself.
'==============================================================================
Option Explicit

' ---- General ----
Private Declare PtrSafe Function VBComVersion Lib "ComVB6DLL64.dll" () As String
Private Declare PtrSafe Function VBComLastErrorText Lib "ComVB6DLL64.dll" () As String

' ---- Excel ----
Private Declare PtrSafe Function XlSessionNew Lib "ComVB6DLL64.dll" () As LongPtr
Private Declare PtrSafe Function XlSessionOpenFile Lib "ComVB6DLL64.dll" (ByVal path As String) As LongPtr
Private Declare PtrSafe Function XlSessionClose Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal bDoSave As Long) As Long
Private Declare PtrSafe Function XlVisible Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal bShow As Long) As Long
Private Declare PtrSafe Function XlSheetAdd Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String) As Long
Private Declare PtrSafe Function XlSheetCount Lib "ComVB6DLL64.dll" (ByVal h As LongPtr) As Long
Private Declare PtrSafe Function XlCellSetText Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal addr As String, ByVal sVal As String) As Long
Private Declare PtrSafe Function XlCellSetNum Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal addr As String, ByVal numVal As Double) As Long
Private Declare PtrSafe Function XlCellSetFormula Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal addr As String, ByVal formula As String) As Long
Private Declare PtrSafe Function XlCellGetText Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal addr As String) As String
Private Declare PtrSafe Function XlCellGetNum Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal addr As String) As Double
Private Declare PtrSafe Function XlRangeFormat Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal addr As String, ByVal bBold As Long, ByVal backColor As Long) As Long
Private Declare PtrSafe Function XlChartAdd Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sheetName As String, ByVal srcRange As String, ByVal title As String, ByVal chartType As Long) As Long
Private Declare PtrSafe Function XlSaveBook Lib "ComVB6DLL64.dll" (ByVal h As LongPtr) As Long
Private Declare PtrSafe Function XlSaveBookAs Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal path As String) As Long

' ---- Word ----
Private Declare PtrSafe Function WdSessionNew Lib "ComVB6DLL64.dll" () As LongPtr
Private Declare PtrSafe Function WdSessionOpenFile Lib "ComVB6DLL64.dll" (ByVal path As String) As LongPtr
Private Declare PtrSafe Function WdSessionClose Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal bDoSave As Long) As Long
Private Declare PtrSafe Function WdVisible Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal bShow As Long) As Long
Private Declare PtrSafe Function WdParaAddStyle Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sText As String, ByVal styleId As Long) As Long
Private Declare PtrSafe Function WdParaCount Lib "ComVB6DLL64.dll" (ByVal h As LongPtr) As Long
Private Declare PtrSafe Function WdParaText Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal idx As Long) As String
Private Declare PtrSafe Function WdReplaceAll Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal sFind As String, ByVal sRepl As String) As Long
Private Declare PtrSafe Function WdTableAdd Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal nRows As Long, ByVal nCols As Long) As Long
Private Declare PtrSafe Function WdTableCellSet Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal sVal As String) As Long
Private Declare PtrSafe Function WdTableCellColor Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal backColor As Long) As Long
Private Declare PtrSafe Function WdTableBorders Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal tbl As Long, ByVal bOn As Long) As Long
Private Declare PtrSafe Function WdChartAdd Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal chartType As Long, ByVal cats As String, ByVal series As String) As Long
Private Declare PtrSafe Function WdSaveDoc Lib "ComVB6DLL64.dll" (ByVal h As LongPtr) As Long
Private Declare PtrSafe Function WdSaveDocAs Lib "ComVB6DLL64.dll" (ByVal h As LongPtr, ByVal path As String) As Long

Public Const wdStyleNormal As Long = -1
Public Const wdStyleHeading1 As Long = -2
Public Const wdStyleHeading2 As Long = -3
Public Const xlColumnClustered As Long = 51

'==============================================================================
' Excel VBA drives Word: makes a report (paragraphs + table + save)
'==============================================================================
Public Sub Demo_Excel64_MakeWordReport()
    Dim h As LongPtr
    h = WdSessionNew()
    If h = 0 Then MsgBox "Could not start Word: " & VBComLastErrorText: Exit Sub

    WdParaAddStyle h, "Sales report (made by Excel VBA)", wdStyleHeading1
    WdParaAddStyle h, "Data source: the current workbook", wdStyleNormal

    Dim tbl As Long
    tbl = WdTableAdd(h, 3, 2)
    If tbl > 0 Then
        WdTableBorders h, tbl, 1
        WdTableCellColor h, tbl, 1, 1, RGB(200, 220, 255)
        WdTableCellSet h, tbl, 1, 1, "Item"
        WdTableCellSet h, tbl, 1, 2, "Amount"
        WdTableCellSet h, tbl, 2, 1, "Quarter 1"
        WdTableCellSet h, tbl, 2, 2, ThisWorkbook.Sheets(1).Range("B2").Text
        WdTableCellSet h, tbl, 3, 1, "Quarter 2"
        WdTableCellSet h, tbl, 3, 2, ThisWorkbook.Sheets(1).Range("B3").Text
    End If

    WdSaveDocAs h, ThisWorkbook.Path & "\VBA64_report.docx"
    WdSessionClose h, 0
    MsgBox "Report created: " & ThisWorkbook.Path & "\VBA64_report.docx"
End Sub

'==============================================================================
' Word VBA drives Excel: a workbook with data + formula + chart + save
'==============================================================================
Public Sub Demo_Word64_MakeExcelBook()
    Dim h As LongPtr
    h = XlSessionNew()
    If h = 0 Then MsgBox "Could not start Excel: " & VBComLastErrorText: Exit Sub

    XlSheetAdd h, "Report"
    XlCellSetText h, "Report", "A1", "Item"
    XlCellSetText h, "Report", "B1", "Amount"
    XlRangeFormat h, "Report", "A1:B1", 1, RGB(200, 220, 255)
    XlCellSetText h, "Report", "A2", "Quarter 1"
    XlCellSetNum h, "Report", "B2", 120.5
    XlCellSetText h, "Report", "A3", "Quarter 2"
    XlCellSetNum h, "Report", "B3", 158.2
    XlCellSetFormula h, "Report", "B4", "=SUM(B2:B3)"
    XlChartAdd h, "Report", "A1:B3", "Amount per quarter", xlColumnClustered

    XlSaveBookAs h, ActiveDocument.Path & "\VBA64_book.xlsx"
    XlSessionClose h, 0
    MsgBox "Workbook created: " & ActiveDocument.Path & "\VBA64_book.xlsx"
End Sub

'==============================================================================
' Version
'==============================================================================
Public Sub Demo_Version64()
    MsgBox VBComVersion
End Sub
