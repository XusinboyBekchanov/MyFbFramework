Attribute VB_Name = "modVBA64"
'==============================================================================
' modVBA64.bas - 64 位 Office VBA 调用 ComVB6DLL64.dll 的示例模块
'
' 适用: 64 位 Excel/Word 的 VBA (Office 2010+ 64 位)。
' 关键: Declare 必须带 **PtrSafe**; 指针/句柄用 LongPtr。
'
' 使用: 把 ComVB6DLL64.dll 放到 System32 或本工作簿目录,
'       将本模块导入 VBA 工程 (文件->导入文件), 运行 Demo_Excel64 / Demo_Word64。
'
' 注意: Excel 的 VBA 里驱动的是**另一个** Word 实例 (反之亦然) ——
'       同一进程内嵌套自动化自身是不必要的。
'==============================================================================
Option Explicit

' ---- 通用 ----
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
' Excel VBA 驱动 Word: 生成一份报告文档 (段落+表格+保存)
'==============================================================================
Public Sub Demo_Excel64_MakeWordReport()
    Dim h As LongPtr
    h = WdSessionNew()
    If h = 0 Then MsgBox "启动 Word 失败: " & VBComLastErrorText: Exit Sub

    WdParaAddStyle h, "销售报告 (由 Excel VBA 生成)", wdStyleHeading1
    WdParaAddStyle h, "数据来源: 当前工作簿", wdStyleNormal

    Dim tbl As Long
    tbl = WdTableAdd(h, 3, 2)
    If tbl > 0 Then
        WdTableBorders h, tbl, 1
        WdTableCellColor h, tbl, 1, 1, RGB(200, 220, 255)
        WdTableCellSet h, tbl, 1, 1, "项目"
        WdTableCellSet h, tbl, 1, 2, "金额"
        WdTableCellSet h, tbl, 2, 1, "一季度"
        WdTableCellSet h, tbl, 2, 2, ThisWorkbook.Sheets(1).Range("B2").Text
        WdTableCellSet h, tbl, 3, 1, "二季度"
        WdTableCellSet h, tbl, 3, 2, ThisWorkbook.Sheets(1).Range("B3").Text
    End If

    WdSaveDocAs h, ThisWorkbook.Path & "\VBA64_report.docx"
    WdSessionClose h, 0
    MsgBox "报告已生成: " & ThisWorkbook.Path & "\VBA64_report.docx"
End Sub

'==============================================================================
' Word VBA 驱动 Excel: 建簿写数据+公式+图表+保存
'==============================================================================
Public Sub Demo_Word64_MakeExcelBook()
    Dim h As LongPtr
    h = XlSessionNew()
    If h = 0 Then MsgBox "启动 Excel 失败: " & VBComLastErrorText: Exit Sub

    XlSheetAdd h, "报表"
    XlCellSetText h, "报表", "A1", "项目"
    XlCellSetText h, "报表", "B1", "金额"
    XlRangeFormat h, "报表", "A1:B1", 1, RGB(200, 220, 255)
    XlCellSetText h, "报表", "A2", "一季度"
    XlCellSetNum h, "报表", "B2", 120.5
    XlCellSetText h, "报表", "A3", "二季度"
    XlCellSetNum h, "报表", "B3", 158.2
    XlCellSetFormula h, "报表", "B4", "=SUM(B2:B3)"
    XlChartAdd h, "报表", "A1:B3", "季度金额图", xlColumnClustered

    XlSaveBookAs h, ActiveDocument.Path & "\VBA64_book.xlsx"
    XlSessionClose h, 0
    MsgBox "工作簿已生成: " & ActiveDocument.Path & "\VBA64_book.xlsx"
End Sub

'==============================================================================
' 版本查询
'==============================================================================
Public Sub Demo_Version64()
    MsgBox VBComVersion
End Sub
