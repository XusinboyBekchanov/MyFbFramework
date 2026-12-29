Attribute VB_Name = "modComVB6"
'==============================================================================
' modComVB6.bas - ComVB6DLL.dll 的 VB6 声明与使用示例
' 放入 VB6 工程 (工程 -> 添加模块)，或在立即窗口逐句试。
' ComVB6DLL.dll (32 位) 与本工程 EXE 同目录即可，无需 Regsvr32 注册。
'==============================================================================
Option Explicit

' ---- 通用 ----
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

' Word 内置样式常量 (WdBuiltinStyle，与界面语言无关)
Public Const wdStyleNormal As Long = -1
Public Const wdStyleHeading1 As Long = -2
Public Const wdStyleHeading2 As Long = -3
' Excel 图表类型 (XlChartType)
Public Const xlColumnClustered As Long = 51
Public Const xlLine As Long = 4

'==============================================================================
' Excel 示例：建表 -> 写数据/公式/格式 -> 图表 -> 保存 -> 重开修改保存
'==============================================================================
Public Sub Demo_Excel()
    Dim h As Long
    h = XlSessionNew()
    If h = 0 Then MsgBox "启动 Excel 失败: " & VBComLastErrorText: Exit Sub

    XlSheetAdd h, "成绩"
    XlCellSetText h, "成绩", "A1", "姓名"
    XlCellSetText h, "成绩", "B1", "语文"
    XlCellSetText h, "成绩", "C1", "数学"
    XlRangeFormat h, "成绩", "A1:C1", 1, RGB(200, 220, 255)   ' 加粗+底色

    XlCellSetText h, "成绩", "A2", "张三"
    XlCellSetNum h, "成绩", "B2", 88
    XlCellSetNum h, "成绩", "C2", 79
    XlCellSetText h, "成绩", "A3", "李四"
    XlCellSetNum h, "成绩", "B3", 92
    XlCellSetNum h, "成绩", "C3", 85

    XlCellSetFormula h, "成绩", "B4", "=SUM(B2:B3)"
    XlCellSetFormula h, "成绩", "C4", "=AVERAGE(C2:C3)"

    ' 读回公式结果
    MsgBox "总分 = " & XlCellGetNum(h, "成绩", "B4") & vbCrLf & _
           "平均 = " & XlCellGetNum(h, "成绩", "C4")

    ' 柱形图
    XlChartAdd h, "成绩", "A1:C3", "成绩对比图", xlColumnClustered

    XlSaveBookAs h, App.path & "\demo.xlsx"
    XlSessionClose h, 0          ' 已另存，关闭时不重复保存

    ' 重开 -> 修改 -> 保存
    h = XlSessionOpenFile(App.path & "\demo.xlsx")
    If h <> 0 Then
        MsgBox "读回 A2 = " & XlCellGetText(h, "成绩", "A2")
        XlCellSetNum h, "成绩", "B2", 100
        XlSaveBook h
        XlSessionClose h, 0
    End If
End Sub

'==============================================================================
' Word 示例：段落/样式 -> 表格 -> 查找替换 -> 保存 -> 重开追加
'==============================================================================
Public Sub Demo_Word()
    Dim h As Long
    h = WdSessionNew()
    If h = 0 Then MsgBox "启动 Word 失败: " & VBComLastErrorText: Exit Sub

    WdParaAddStyle h, "季度销售报告", wdStyleHeading1
    WdParaAddStyle h, "一、摘要", wdStyleHeading2
    WdParaAddStyle h, "本报告由 VB6 通过 MyFBFramework COM DLL 生成。", wdStyleNormal

    ' 表格 3x2
    Dim tbl As Long
    tbl = WdTableAdd(h, 3, 2)
    If tbl > 0 Then
        WdTableBorders h, tbl, 1
        WdTableCellColor h, tbl, 1, 1, RGB(200, 220, 255)
        WdTableCellSet h, tbl, 1, 1, "季度"
        WdTableCellSet h, tbl, 1, 2, "销售额"
        WdTableCellSet h, tbl, 2, 1, "一季度"
        WdTableCellSet h, tbl, 2, 2, "120.5"
        WdTableCellSet h, tbl, 3, 1, "二季度"
        WdTableCellSet h, tbl, 3, 2, "158.2"
    End If

    ' 全文替换
    WdReplaceAll h, "VB6", "Visual Basic 6"

    MsgBox "段落数 = " & WdParaCount(h) & vbCrLf & _
           "标题 = " & WdParaText(h, 2)

    WdSaveDocAs h, App.path & "\demo.docx"
    WdSessionClose h, 0

    ' 重开 -> 读取 -> 追加 -> 保存
    h = WdSessionOpenFile(App.path & "\demo.docx")
    If h <> 0 Then
        MsgBox "重开段落数 = " & WdParaCount(h)
        WdParaAddStyle h, "三、结论", wdStyleHeading2
        WdParaAddStyle h, "闭环验证通过。", wdStyleNormal
        WdSaveDoc h
        WdSessionClose h, 0
    End If
End Sub

'==============================================================================
' 版本查询
'==============================================================================
Public Sub Demo_Version()
    MsgBox VBComVersion
End Sub


