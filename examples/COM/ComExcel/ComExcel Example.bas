'###############################################################################
'#  ComExcel Example.bas - Excel 自动化完整示例 (MyFBFramework + mff/ComExcel.bi)  #
'#                                                                              #
'#  用接近 VB6 的语法操作 Excel（属性赋值 / 索引属性 / 链式子对象 / 方法调用）：    #
'#    1. 启动 Excel、新建工作簿、设置可见性                                      #
'#    2. 写入表头/数据、设置加粗、底色、数字格式、列宽                            #
'#    3. 写入公式 (SUM/AVERAGE) 并**读回计算结果**                                #
'#    4. 新建/重命名工作表，跨表公式                                              #
'#    5. 在报表页插入 Chart 图表 (xlColumnClustered) 并设标题                     #
'#    6. 另存为 .xlsx、关闭                                                       #
'#    7. 重新打开已存文件 -> 读取 -> 修改 -> 保存 (读取/修改/保存完整闭环)         #
'#    8. VB6 集合遍历：For Each ws In wb.Sheets（GetIterator / MoveNext / Value）  #
'#                                                                              #
'#  写法对照（旧的通用晚绑定 API -> 本示例）：                                    #
'#    xlApp.Put("Visible", True)              ->  xlApp.Visible = True          #
'#    Dim b As ComObject = xlApp.Get("Workbooks") -> Dim b As ExcelWorkbooks = xlApp.Workbooks
'#    Dim c As ComObject = s.Get("Range", "A1")  ->  s.Range("A1")               #
'#    c.Put("Value", "姓名")                  ->  s.Range("A1").Value = "姓名"   #
'#    Dim n As Double = c.Get("Value")         ->  Dim n As Double = s.Range("B6").Value
'#    b.Invoke("SaveAs", f, 51)                ->  xlBook.SaveAs(f, 51)           #
'#                                                                              #
'#  VBA 兼容写法演示：With 块、无括号 Sub 调用、命名参数 SaveAsNamed、           #
'#    For Each(基于 _NewEnum/IEnumVARIANT)、arr = rng.Value 数组读取、            #
'#    Cells(行,列)、Set a = b / Is / Set Nothing / TypeName。                     #
'#                                                                              #
'#  底层仍是 com.bi 的 IDispatch::Invoke 晚绑定（无需引用 Excel 类型库），        #
'#  包装层见 mff/ComVB6.bi + mff/ComExcel.bi，可为任意 COM 组件照此扩展。         #
'#  零 Afx/WinFBX 依赖。运行需要本机安装 Excel。                                  #
'###############################################################################

#include once "mff/ComExcel.bi"

Dim Shared gLog As Long = 0

Sub LogIt(ByVal s As String)
	Print s
	Print #gLog, s
End Sub

Sub CheckIt(ByVal cond As Boolean, ByVal what As String)
	If cond Then
		LogIt "PASS: " & what
	Else
		LogIt "FAIL: " & what & "  (hr=0x" & Hex(ComLastError.hr) & " " & ComLastError.description & ")"
	End If
End Sub

ComInit()
gLog = FreeFile()
Open "ComExcel_out.txt" For Output As #gLog
LogIt "=== ComExcel Example (VB6 style) ==="

' ---------------------------------------------------------------------------
' 1. 启动 Excel，新建工作簿
' ---------------------------------------------------------------------------
Dim xlApp As ExcelApplication = CreateExcelApplication()
CheckIt(Not xlApp.IsNothing, "CreateExcelApplication / VBA: If x Is Nothing")
If xlApp.IsNothing Then
	Close #gLog
	ComUninit()
	End 1
End If
LogIt "  TypeName(xlApp) = " & xlApp.TypeName   ' VBA: TypeName(x)

' VBA: Set a = b / If a Is b Then  (Operator Let 复制同一 COM 引用)
Dim xlAppCopy As ExcelApplication = xlApp
CheckIt(ComVB6Is(xlApp, xlAppCopy), "VBA: Set a = b / a Is b")
xlAppCopy.SetNothing()                        ' VBA: Set a = Nothing

xlApp.DisplayAlerts = False   ' 自动化期间不弹对话框
xlApp.Visible = True          ' 想看到 Excel 窗口就置 True

Dim xlBook As ExcelWorkbook = xlApp.Workbooks.Add()
CheckIt(xlBook.IsNull = False, "Workbooks.Add")

' ---------------------------------------------------------------------------
' 2. 在 Sheet1 写入成绩表：表头/数据/格式/公式
' ---------------------------------------------------------------------------
Dim xlSheets As ExcelSheets = xlBook.Sheets
Dim xlS1 As ExcelWorksheet = xlBook.Sheets(1)   ' Sheets(1)，索引属性
xlS1.Name = "成绩"                              ' 重命名工作表

' 表头：Range / Cells 定位，With 块设置格式，与 VBA 的写法一致
xlS1.Range("A1").Value = "姓名"
xlS1.Range("A1:C1").Cells(1, 2).Value = "语文"   ' VBA: Range("A1:C1").Cells(1, 2)
xlS1.Range("C1").Value = "数学"
With xlS1.Range("A1:C1")                          ' VBA: With ... .Prop = ... End With
	.Font.Bold = True
	.Interior.Color = RGB(200, 220, 255)          ' OLE 颜色 = &h00BBGGRR
End With

' 数据行
Dim names(1 To 4) As WString * 8 = {"张三", "李四", "王五", "赵六"}
Dim chin(1 To 4) As Double = {88, 92, 75, 64}
Dim math(1 To 4) As Double = {79, 85, 90, 71}
For i As Long = 1 To 4
	xlS1.Range("A" & (i + 1)).Value = names(i)
	xlS1.Range("B" & (i + 1)).Value = chin(i)
	xlS1.Range("C" & (i + 1)).Value = math(i)
Next

' VBA: arr = Range("A1:C5").Value （二维数组一次读回，ComVal 元素自动转型）
Dim cellData(Any, Any) As ComVal
Dim arrayOk As Boolean = xlS1.Range("A1:C5").ReadArray(cellData())
Dim arrayCells As Long = 0
If arrayOk Then
	arrayCells = (UBound(cellData, 1) - LBound(cellData, 1) + 1) * (UBound(cellData, 2) - LBound(cellData, 2) + 1)
	LogIt "  rng.Value 数组 = " & arrayCells & " 个元素, (1,1) = " & Cast(String, cellData(1, 1))
End If
CheckIt(arrayOk AndAlso arrayCells >= 15, "VBA 数组读取 arr = rng.Value")

' 数字格式与列宽
xlS1.Range("B2:C5").NumberFormat = "0.0"
xlS1.Range("A:A").ColumnWidth = 12
xlS1.Range("B:C").ColumnWidth = 10

' 公式：总分与平均分
xlS1.Range("A6").Value = "总分"
xlS1.Range("B6").Formula = "=SUM(B2:B5)"
xlS1.Range("C6").Formula = "=SUM(C2:C5)"
xlS1.Range("A7").Value = "平均分"
xlS1.Range("B7").Formula = "=AVERAGE(B2:B5)"
xlS1.Range("B7").NumberFormat = "0.00"
xlS1.Range("C7").Formula = "=AVERAGE(C2:C5)"
xlS1.Range("C7").NumberFormat = "0.00"

' ---------------------------------------------------------------------------
' 3. 读回公式计算结果 (读取)
' ---------------------------------------------------------------------------
Dim nSum As Double = xlS1.Range("B6").Value
Dim nAvg As Double = xlS1.Range("C7").Value
LogIt "  B6 总分 = " & nSum & "   C7 平均 = " & nAvg
CheckIt(nSum = 88 + 92 + 75 + 64, "公式 SUM(B2:B5) 读回 = 319")
CheckIt(nAvg > 81.2 AndAlso nAvg < 81.3, "公式 AVERAGE(C2:C5) 读回 = 81.25")

' ---------------------------------------------------------------------------
' 4. 新建工作表 + 跨表公式
' ---------------------------------------------------------------------------
Dim xlRep As ExcelWorksheet = xlSheets.Add()    ' 默认插在最前
xlRep.Name = "报表"
xlRep.Range("A1").Value = "语文平均"
xlRep.Range("B1").Formula = "=成绩!B7"          ' 跨表引用
xlRep.Range("A2").Value = "数学平均"
xlRep.Range("B2").Formula = "=成绩!C7"
xlRep.Range("A:A").ColumnWidth = 14
Dim sheetCnt As Long = xlSheets.Count
LogIt "  工作表数 = " & sheetCnt
CheckIt(sheetCnt >= 2, "新建工作表[报表]")

' VB6 的 For Each ws In wb.Sheets：集合直接写成临时表达式，迭代器自行持有引用
Dim seenNames As String = ""
Dim sheetIter As ComVB6Iterator = xlBook.Sheets.GetIterator()
While sheetIter.MoveNext()
	Dim oneSheet As ExcelWorksheet = ExcelWorksheet(sheetIter.Value)
	Dim oneName As String = oneSheet.Name
	seenNames &= oneName & " "
Wend
LogIt "  For Each 遍历工作表: " & seenNames
CheckIt(InStr(seenNames, "成绩") > 0 AndAlso InStr(seenNames, "报表") > 0, "For Each 遍历工作表集合")

' ---------------------------------------------------------------------------
' 5. 插入 Chart 图表 (数据源 = 成绩!A1:C5)
' ---------------------------------------------------------------------------
Dim repCo As ExcelChartObject = xlRep.ChartObjects.Add(240, 20, 360, 240)  ' Left, Top, Width, Height
Dim repChart As ExcelChart = repCo.Chart
repChart.SetSourceData(xlS1.Range("A1:C5"))    ' 对象参数直接传包装类型
repChart.ChartType = 51                         ' 51 = xlColumnClustered 柱形图
repChart.HasTitle = True
repChart.ChartTitle.Text = "成绩对比图"
CheckIt(ComLastError.hr = 0, "插入 Chart(柱形图, 标题=成绩对比图)")

' ---------------------------------------------------------------------------
' 6. 另存为 / 关闭
' ---------------------------------------------------------------------------
Dim sFile As String = ExePath & "\ComExcel_demo.xlsx"
If Len(Dir(sFile)) > 0 Then Kill sFile
' VBA: wb.SaveAs Filename:=sFile, FileFormat:=51  (命名参数；服务器不支持时自动回退位置参数)
' 无括号的 Sub 调用同样与 VBA 一致
xlBook.SaveAsNamed sFile, 51                    ' 51 = xlOpenXMLWorkbook (.xlsx)
CheckIt(Len(Dir(sFile)) > 0, "SaveAs 命名参数 " & sFile)
xlBook.Close False
xlApp.Quit
xlBook.SetNothing()                             ' VBA: Set wb = Nothing
CheckIt(xlBook.IsNothing, "Set wb = Nothing / IsNothing")
LogIt "  工作簿已关闭, Excel 已退出"

' ---------------------------------------------------------------------------
' 7. 重新打开 -> 读取 -> 修改 -> 保存 (读取/修改/保存闭环)
' ---------------------------------------------------------------------------
Dim xlApp2 As ExcelApplication = CreateExcelApplication()
xlApp2.Visible = False
xlApp2.DisplayAlerts = False
Dim xlBook2 As ExcelWorkbook = xlApp2.Workbooks.Open(sFile)
CheckIt(Not xlBook2.IsNothing, "重新打开已存文件")

' 读取
Dim sh2 As ExcelWorksheet = xlBook2.Sheets("成绩")
Dim vA2 As ComVal = sh2.Range("A2").Value
LogIt "  读取 A2 = " & Cast(String, vA2)
CheckIt(vA2.ToWString() = "张三", "读回 A2 = 张三")

' 修改: 追加一行并新增记录表
sh2.Range("A8").Value = "新同学"
sh2.Range("B8").Value = 100
sh2.Range("C8").Value = 99
Dim xlNew As ExcelWorksheet = xlBook2.Sheets.Add()
xlNew.Name = "修改记录"
xlNew.Range("A1").Value = "修改时间"
xlNew.Range("B1").Value = Time
CheckIt(xlNew.IsNull = False, "修改: 追加数据 + 新增[修改记录]表")

' 保存并退出（VBA 无括号 Sub 调用）
xlBook2.Save
xlBook2.Close False
xlApp2.Quit
CheckIt(Len(Dir(sFile)) > 0, "保存后文件仍在: " & sFile)

LogIt "=== 完成 (输出文件: " & sFile & ") ==="
Close #gLog
ComUninit()
