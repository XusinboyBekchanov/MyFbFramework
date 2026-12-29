Attribute VB_Name = "modComVB6"
'==============================================================================
' modComVB6.bas - VB6 declarations of ComVB6DLL.dll and samples
' Add it to a VB6 project (Project -> Add Module) or try it in the Immediate window.
' ComVB6DLL.dll (32-bit) must be next to the EXE, no Regsvr32 registration.
'==============================================================================
Option Explicit

' ---- General ----
Private Declare Function VBComVersion Lib "ComVB6DLL.dll" () As String
Private Declare Function VBComLastErrorText Lib "ComVB6DLL.dll" () As String

' ---- Excel ----
Private Declare Function XlSessionNew Lib "ComVB6DLL.dll" () As Long
Private Declare Function XlSessionOpenFile Lib "ComVB6DLL.dll" (ByVal path As String) As Long
Private Declare Function XlSessionClose Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal bDoSave As Long) As Long
Private Declare Function XlVisible Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal bShow As Long) As Long
Private Declare Function XlSheetAdd Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String) As Long
Private Declare Function XlSheetCount Lib "ComVB6DLL.dll" (ByVal h As Long) As Long
Private Declare Function XlCellSetText Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal addr As String, ByVal sVal As String) As Long
Private Declare Function XlCellSetNum Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal addr As String, ByVal numVal As Double) As Long
Private Declare Function XlCellSetFormula Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal addr As String, ByVal formula As String) As Long
Private Declare Function XlCellGetText Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal addr As String) As String
Private Declare Function XlCellGetNum Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal addr As String) As Double
Private Declare Function XlRangeFormat Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal addr As String, ByVal bBold As Long, ByVal backColor As Long) As Long
Private Declare Function XlChartAdd Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sheetName As String, ByVal srcRange As String, ByVal title As String, ByVal chartType As Long) As Long
Private Declare Function XlSaveBook Lib "ComVB6DLL.dll" (ByVal h As Long) As Long
Private Declare Function XlSaveBookAs Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal path As String) As Long

' ---- Word ----
Private Declare Function WdSessionNew Lib "ComVB6DLL.dll" () As Long
Private Declare Function WdSessionOpenFile Lib "ComVB6DLL.dll" (ByVal path As String) As Long
Private Declare Function WdSessionClose Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal bDoSave As Long) As Long
Private Declare Function WdParaAddStyle Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sText As String, ByVal styleId As Long) As Long
Private Declare Function WdParaCount Lib "ComVB6DLL.dll" (ByVal h As Long) As Long
Private Declare Function WdParaText Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal idx As Long) As String
Private Declare Function WdReplaceAll Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal sFind As String, ByVal sRepl As String) As Long
Private Declare Function WdTableAdd Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal nRows As Long, ByVal nCols As Long) As Long
Private Declare Function WdTableCellSet Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal sVal As String) As Long
Private Declare Function WdTableCellColor Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal backColor As Long) As Long
Private Declare Function WdTableBorders Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal tbl As Long, ByVal bOn As Long) As Long
Private Declare Function WdSaveDoc Lib "ComVB6DLL.dll" (ByVal h As Long) As Long
Private Declare Function WdSaveDocAs Lib "ComVB6DLL.dll" (ByVal h As Long, ByVal path As String) As Long

' Built-in styles of Word (WdBuiltinStyle, the same in every language)
Public Const wdStyleNormal As Long = -1
Public Const wdStyleHeading1 As Long = -2
Public Const wdStyleHeading2 As Long = -3
' Chart types of Excel (XlChartType)
Public Const xlColumnClustered As Long = 51
Public Const xlLine As Long = 4

'==============================================================================
' Excel sample: workbook -> data/formulas/format -> chart -> save -> open again, change, save
'==============================================================================
Public Sub Demo_Excel()
    Dim h As Long
    h = XlSessionNew()
    If h = 0 Then MsgBox "Could not start Excel: " & VBComLastErrorText: Exit Sub

    XlSheetAdd h, "Scores"
    XlCellSetText h, "Scores", "A1", "Name"
    XlCellSetText h, "Scores", "B1", "Language"
    XlCellSetText h, "Scores", "C1", "Math"
    XlRangeFormat h, "Scores", "A1:C1", 1, RGB(200, 220, 255)   ' bold + back color

    XlCellSetText h, "Scores", "A2", "Alice"
    XlCellSetNum h, "Scores", "B2", 88
    XlCellSetNum h, "Scores", "C2", 79
    XlCellSetText h, "Scores", "A3", "Bob"
    XlCellSetNum h, "Scores", "B3", 92
    XlCellSetNum h, "Scores", "C3", 85

    XlCellSetFormula h, "Scores", "B4", "=SUM(B2:B3)"
    XlCellSetFormula h, "Scores", "C4", "=AVERAGE(C2:C3)"

    ' Read the results of the formulas
    MsgBox "Total = " & XlCellGetNum(h, "Scores", "B4") & vbCrLf & _
           "Average = " & XlCellGetNum(h, "Scores", "C4")

    ' Column chart
    XlChartAdd h, "Scores", "A1:C3", "Score comparison", xlColumnClustered

    XlSaveBookAs h, App.path & "\demo.xlsx"
    XlSessionClose h, 0          ' saved already, do not save again

    ' Open again -> change -> save
    h = XlSessionOpenFile(App.path & "\demo.xlsx")
    If h <> 0 Then
        MsgBox "A2 = " & XlCellGetText(h, "Scores", "A2")
        XlCellSetNum h, "Scores", "B2", 100
        XlSaveBook h
        XlSessionClose h, 0
    End If
End Sub

'==============================================================================
' Word sample: paragraphs/styles -> table -> replace -> save -> open again and add
'==============================================================================
Public Sub Demo_Word()
    Dim h As Long
    h = WdSessionNew()
    If h = 0 Then MsgBox "Could not start Word: " & VBComLastErrorText: Exit Sub

    WdParaAddStyle h, "Quarterly sales report", wdStyleHeading1
    WdParaAddStyle h, "1. Summary", wdStyleHeading2
    WdParaAddStyle h, "This report was made by VB6 through the COM DLL of MyFBFramework.", wdStyleNormal

    ' A 3x2 table
    Dim tbl As Long
    tbl = WdTableAdd(h, 3, 2)
    If tbl > 0 Then
        WdTableBorders h, tbl, 1
        WdTableCellColor h, tbl, 1, 1, RGB(200, 220, 255)
        WdTableCellSet h, tbl, 1, 1, "Quarter"
        WdTableCellSet h, tbl, 1, 2, "Sales"
        WdTableCellSet h, tbl, 2, 1, "Quarter 1"
        WdTableCellSet h, tbl, 2, 2, "120.5"
        WdTableCellSet h, tbl, 3, 1, "Quarter 2"
        WdTableCellSet h, tbl, 3, 2, "158.2"
    End If

    ' Replace in the whole text
    WdReplaceAll h, "VB6", "Visual Basic 6"

    MsgBox "Paragraphs = " & WdParaCount(h) & vbCrLf & _
           "Title = " & WdParaText(h, 2)

    WdSaveDocAs h, App.path & "\demo.docx"
    WdSessionClose h, 0

    ' Open again -> read -> add -> save
    h = WdSessionOpenFile(App.path & "\demo.docx")
    If h <> 0 Then
        MsgBox "Paragraphs after opening = " & WdParaCount(h)
        WdParaAddStyle h, "3. Conclusion", wdStyleHeading2
        WdParaAddStyle h, "Checked: write, read, change and save work.", wdStyleNormal
        WdSaveDoc h
        WdSessionClose h, 0
    End If
End Sub

'==============================================================================
' Version
'==============================================================================
Public Sub Demo_Version()
    MsgBox VBComVersion
End Sub


