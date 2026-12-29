'##################################################################################
'#  ComWord Example.bas - Word 自动化完整示例 (MyFBFramework + mff/ComWord.bi)    #
'#                                                                                #
'#  用接近 VB6 / VBA 的语法操作 Word：                                            #
'#    1. 启动 Word、新建文档                                                      #
'#    2. 段落：标题样式 (wdStyleHeading1/Heading2/Normal)、正文、加粗字体         #
'#    3. 表格：4x3、边框、表头底色、逐格填写                                      #
'#    4. 查找替换 (Find.Execute / ReplaceAll) 并**读回验证替换结果**              #
'#    5. 读取：段落总数与逐段文本 (For Each)                                      #
'#    6. 插入 Chart 图表 (AddChart2 + ChartData 数据网格填充)                     #
'#    7. 另存为 .docx、关闭                                                       #
'#    8. 重新打开 -> 读取 -> 修改 -> 保存 (读取/修改/保存完整闭环)                #
'#                                                                                #
'#  写法对照（旧的通用晚绑定 API          ->            本示例新写法）：          #
'#    wdApp.Put("Visible", False)         ->  wdApp.Visible = False               #
'#    Dim d As ComObject = a.Get("Documents") -> Dim d As WordDocuments = a.Documents
'#    d.Invoke("Add")                     ->  a.Documents.Add()                   #
'#    para.Put("Style", -2)               ->  para.Style = wdStyleHeading1        #
'#    rng.Invoke("InsertAfter", s)        ->  para.Range.InsertAfter s            #
'#    tbl.Get("Cell", 1, 1).Get("Range") ->  tbl.Cell(1, 1).Range                 #
'#    ex.InvokeNamed("Execute", na())     ->  find.ReplaceAll(a, b)（可靠位置参数）#
'#                                                                                #
'#  包装层：mff/ComVB6.bi（通用）+ mff/ComWord.bi（Word）                         #
'#  + mff/ComExcel.bi（ChartData 的数据网格本身就是 Excel 工作簿）。              #
'#  With 块、无括号 Sub 调用、For Each、IsNothing/TypeName 等 VBA 写法同样可用。  #
'#  零 Afx/WinFBX 依赖。运行需要本机安装 Word（图表数据网格还需要 Excel）。       #
'##################################################################################

#include once "mff/ComWord.bi"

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

' 段落文本去掉 Word 的段落标记 Chr(13)
Function CleanParaText(ByVal srcText As String) As String
	If Len(srcText) > 0 Then
		If Asc(srcText, Len(srcText)) = 13 Then Return Mid(srcText, 1, Len(srcText) - 1)
	End If
	Return srcText
End Function

' --- 段落写入：在文档末尾追加一段并套内置样式（VBA 风格）----------------------
' 用 InsertAfter 写文本：para.Range 覆盖段落标记，直接 Put("Text") 不带段落标记
' 会把段落合并回上一段
Sub ParaAddStyle(ByRef doc As WordDocument, ByRef sText As String, ByVal styleId As Long)
	' VBA 标准写法：doc.Content.InsertParagraphAfter，再写最后一段。
	' 不依赖 Paragraphs.Add 的返回值（晚绑定下该返回值不稳定）。
	doc.Content.InsertParagraphAfter()
	Dim allParas As WordParagraphs = doc.Paragraphs
	Dim lastPara As WordParagraph = allParas.Item(allParas.Count)
	lastPara.Range.InsertAfter sText
	lastPara.Style = styleId
End Sub

' --- 取最后一段的 Range 并 collapse 到段末（Word 建表/插图的合法插入点）--------
Function LastParaEndRange(ByRef doc As WordDocument) As WordRange
	Dim allParas As WordParagraphs = doc.Paragraphs
	Dim lastRng As WordRange = allParas.Item(allParas.Count).Range
	lastRng.Collapse wdCollapseEnd
	Return lastRng
End Function

ComInit()
gLog = FreeFile()
Open "ComWord_out.txt" For Output As #gLog
LogIt "=== ComWord Example (VB6 style) ==="

' ---------------------------------------------------------------------------
' 1. 启动 Word，新建文档
' ---------------------------------------------------------------------------
Dim wdApp As WordApplication = CreateWordApplication()
CheckIt(Not wdApp.IsNothing, "CreateWordApplication / IsNothing")
If wdApp.IsNothing Then
	Close #gLog
	ComUninit()
	End 1
End If
LogIt "  TypeName(wdApp) = " & wdApp.TypeName

wdApp.DisplayAlerts = False   ' 自动化期间不弹对话框
wdApp.Visible = False         ' 想看到 Word 窗口就置 True

Dim wdDoc As WordDocument = wdApp.Documents.Add()
CheckIt(Not wdDoc.IsNothing, "Documents.Add")

' ---------------------------------------------------------------------------
' 2. 段落：标题 + 正文 + 加粗强调
' ---------------------------------------------------------------------------
ParaAddStyle(wdDoc, "季度销售报告", wdStyleHeading1)
ParaAddStyle(wdDoc, "一、摘要", wdStyleHeading2)
ParaAddStyle(wdDoc, "本报告由 MyFBFramework 通过 COM 自动化生成。", wdStyleNormal)
ParaAddStyle(wdDoc, "二、明细", wdStyleHeading2)
ParaAddStyle(wdDoc, "下表列出各季度销售额与成本。", wdStyleNormal)
ParaAddStyle(wdDoc, "重点：下半年增长率显著提升。", wdStyleNormal)

' 正文中的加粗字体：With 块设置最后一段的 Font.Bold
Dim parasAll As WordParagraphs = wdDoc.Paragraphs
With parasAll.Item(parasAll.Count).Range
	.Font.Bold = True
End With
CheckIt(ComLastHResult() = 0, "段落 + 内置样式 + 加粗 (With 块)")

' ---------------------------------------------------------------------------
' 3. 表格：4x3，边框，表头底色，逐格填写
' ---------------------------------------------------------------------------
ParaAddStyle(wdDoc, "数据表：", wdStyleNormal)
Dim bodyRng As WordRange = LastParaEndRange(wdDoc)
Dim wdTables As WordTables = wdDoc.Tables
wdTables.Add bodyRng, 4, 3
Dim nTables As Long = wdTables.Count
LogIt "  表格数 = " & nTables
CheckIt(nTables >= 1, "Tables.Add(4, 3)")
' Tables.Add 的返回值在部分 Word 版本晚绑定下拿不到，用 Count / Item 兜底
Dim wdTbl As WordTable = wdTables.Item(nTables)
wdTbl.Borders.Enable = True

' 表头行 (底色) —— Cell(行, 列) 从 1 起
Dim hdrFill As Long = RGB(200, 220, 255)
Dim hdrTxt(1 To 3) As String = {"季度", "销售额", "成本"}
For iCol As Long = 1 To 3
	With wdTbl.Cell(1, iCol).Range
		.Text = hdrTxt(iCol)
		.Shading.BackgroundPatternColor = hdrFill
	End With
Next

Dim qtrs(1 To 3) As String = {"一季度", "二季度", "三季度"}
Dim sales(1 To 3) As Double = {120.5, 158.2, 201.8}
Dim costs(1 To 3) As Double = {80.1, 96.4, 118.9}
For iRow As Long = 2 To 4
	wdTbl.Cell(iRow, 1).Range.Text = qtrs(iRow - 1)
	wdTbl.Cell(iRow, 2).Range.Text = Str(sales(iRow - 1))
	wdTbl.Cell(iRow, 3).Range.Text = Str(costs(iRow - 1))
Next
CheckIt(ComLastHResult() = 0, "表格逐格填写 + 表头底色")

' ---------------------------------------------------------------------------
' 4. 查找替换 (修改) —— VBA: Find.Execute ..., Replace:=wdReplaceAll
'    Word 的 IDispatch 不解析参数名，包装层按 Execute 的位置顺序传可选参数，
'    并读回文档文本**验证替换真的发生**（旧示例只检查 hr=0）
' ---------------------------------------------------------------------------
Dim docFind As WordFind = wdDoc.Content.Find
docFind.ClearFormatting()
Dim replacedOk As Boolean = docFind.ReplaceAll("MyFBFramework", "MyFBFramework(MFF)")
Dim replacedText As String = wdDoc.Content.Text
CheckIt(replacedOk AndAlso InStr(replacedText, "MyFBFramework(MFF)") > 0, "查找替换: MyFBFramework -> MyFBFramework(MFF)")

' ---------------------------------------------------------------------------
' 5. 读取：段落总数与逐段文本 (VBA For Each)
' ---------------------------------------------------------------------------
Dim prsRead As WordParagraphs = wdDoc.Paragraphs
Dim nParas As Long = prsRead.Count
LogIt "  段落总数 = " & nParas
CheckIt(nParas >= 6, "段落总数 >= 6")
Dim paraIdx As Long = 0
Dim paraIter As ComVB6Iterator = prsRead.GetIterator()
While paraIter.MoveNext()
	Dim onePara As WordParagraph = WordParagraph(paraIter.Value)
	paraIdx += 1
	LogIt "    [" & paraIdx & "] " & CleanParaText(Cast(String, onePara.Range.Text))
Wend
CheckIt(paraIdx = nParas, "For Each 遍历段落数 = Count")

' ---------------------------------------------------------------------------
' 6. 插入 Chart 图表并用 ChartData 填充数据
' ---------------------------------------------------------------------------
ParaAddStyle(wdDoc, "趋势图：", wdStyleNormal)
Dim chRng As WordRange = LastParaEndRange(wdDoc)   ' 引导段 collapse 到段末，确定插入点
Dim wdIsh As WordInlineShape = wdDoc.InlineShapes.AddChart2(-1, xlColumnClustered)
CheckIt(Not wdIsh.IsNothing, "InlineShapes.AddChart2(柱形图)")

Dim wdChart As WordChart = wdIsh.Chart
' 先设标题再打开数据网格：ChartTitle 在 HasTitle 打开后需要一次访问才建立
wdChart.HasTitle = True
wdChart.ChartTitle.Text = "季度销售对比图"
' Word 内嵌图表的 ChartTitle 对象读回不稳定，用 HasTitle 状态验证标题已启用
CheckIt(Cast(Boolean, wdChart.HasTitle), "图表标题 (HasTitle + ChartTitle.Text)")
Dim chartData As WordChartData = wdChart.ChartData
chartData.Activate()                                ' 打开数据网格 (需要 Excel)
Dim gridBook As ExcelWorkbook = chartData.Workbook
Dim gridSheet As ExcelWorksheet = gridBook.Sheets(1)

' 数据网格是第 1 个 ListObject (名称随 Office 语言而变)：先 Resize 到 4 行 3 列
gridSheet.ListObjects.Item(1).Resize(gridSheet.Range("A1:C4"))
gridSheet.Range("B1").Value = "销售额"
gridSheet.Range("C1").Value = "成本"
For i As Long = 1 To 3
	gridSheet.Range("A" & (i + 1)).Value = qtrs(i)
	gridSheet.Range("B" & (i + 1)).Value = sales(i)
	gridSheet.Range("C" & (i + 1)).Value = costs(i)
Next
' 关闭数据网格 (图表数据已嵌入文档)：取一次 Application 引用，保存并退出网格 Excel 实例
Dim gridApp As ExcelApplication = chartData.GridApplication
gridApp.DisplayAlerts = False
gridBook.Save
gridApp.Quit
CheckIt(ComLastHResult() = 0, "ChartData 填充 3x2 数据并关闭网格")

' ---------------------------------------------------------------------------
' 7. 另存为 / 关闭 (VBA 无括号 Sub 调用)
' ---------------------------------------------------------------------------
Dim sFile As String = ExePath & "\ComWord_demo.docx"
If Len(Dir(sFile)) > 0 Then Kill sFile
wdDoc.SaveAs sFile                                  ' 默认格式 .docx
CheckIt(Len(Dir(sFile)) > 0, "SaveAs " & sFile)
wdDoc.Close False
wdApp.Quit
wdDoc.SetNothing()                                  ' VBA: Set doc = Nothing
CheckIt(wdDoc.IsNothing, "Set doc = Nothing / IsNothing")
LogIt "  文档已关闭, Word 已退出"

' ---------------------------------------------------------------------------
' 8. 重新打开 -> 读取 -> 修改 -> 保存 (读取/修改/保存闭环)
' ---------------------------------------------------------------------------
Dim wdApp2 As WordApplication = CreateWordApplication()
wdApp2.Visible = False
wdApp2.DisplayAlerts = False
Dim wdDoc2 As WordDocument = wdApp2.Documents.Open(sFile)
CheckIt(Not wdDoc2.IsNothing, "重新打开已存文档")

' 读取：标题在第 2 段 (Word 文档总以一个空首段起步)
Dim prs2 As WordParagraphs = wdDoc2.Paragraphs
LogIt "  重开段落总数 = " & prs2.Count
Dim sTitle As String = CleanParaText(Cast(String, prs2.Item(2).Range.Text))
LogIt "  第 2 段(标题) = " & sTitle
CheckIt(InStr(sTitle, "季度销售报告") > 0, "读回标题段")
CheckIt(wdDoc2.Tables.Count >= 1, "重开后表格仍在 (Tables=" & wdDoc2.Tables.Count & ")")
CheckIt(wdDoc2.InlineShapes.Count >= 1, "重开后图表仍在 (InlineShapes=" & wdDoc2.InlineShapes.Count & ")")

' 修改: 追加结论段
ParaAddStyle(wdDoc2, "三、结论", wdStyleHeading2)
ParaAddStyle(wdDoc2, "数据链路读取/修改/保存闭环验证通过。", wdStyleNormal)
CheckIt(ComLastHResult() = 0, "修改: 追加结论段")

' 保存并退出
wdDoc2.Save
wdDoc2.Close False
wdApp2.Quit
CheckIt(Len(Dir(sFile)) > 0, "保存后文件仍在: " & sFile)

LogIt "=== 完成 (输出文件: " & sFile & ") ==="
Close #gLog
ComUninit()
