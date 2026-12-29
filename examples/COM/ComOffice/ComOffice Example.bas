'####################################################################################
'#  ComOffice Example.bas - 用通用 COM 晚绑定 API 调用 Excel / Word / 其它 COM      #
'#                                                                                  #
'#  只用 mff/com.bi（windows.bi + ole32/oleaut32 + IDispatch::Invoke），            #
'#  不引用 Excel/Word 类型库，不需要 mff64.dll，不依赖 MFF 窗体控件，               #
'#  因此 console 模式编译时也不需要 mff/NoInterface.bi。                            #
'#                                                                                  #
'#  全部 COM 组件都是同一套写法（等价于 VB6 的 CreateObject）：                     #  
'#    Dim obj As ComObject = CreateObject("ProgID")                                 #
'#    obj.Put "Prop", 值                 写属性                                     #
'#    obj.Get("Prop"[, 索引])            读属性 -> ComVal，自动转 String/Double/    #
'#                                      Long/LongInt/Boolean/ComObject              #
'#    obj.Invoke("Method"[, 参数...])    调方法（无返回值的方法也可用）             #
'#    obj.IsNull / obj.Release()         判空 / 提前释放引用（析构也会自动释放）    #
'#    ComLastHResult()                   最近一次调用的 HRESULT（0 = 成功）         #
'#    ComLastError.hr / .description     错误码与服务器错误文本                     #
'#    ComInit() / ComUninit()            进入 / 退出 COM（STA）                     #
'#                                                                                  #
'#  本例流程：                                                                      #
'#    1. Excel：新建工作簿 -> 写表头和成绩 -> 写公式 -> 读回结果 -> 存 .xlsx        #
'#    2. Word ：新建文档 -> 标题/正文 -> 3x2 表格（填入 Excel 读回的统计值）        #
'#              -> 存 .docx                                                         #
'#    3. 其它 COM：Scripting.FileSystemObject / Scripting.Dictionary /              #
'#                 WScript.Shell（系统自带，不需要 Office）                         #
'#    4. 统一的错误处理与释放顺序：Close/Quit -> Release -> ComUninit               #
'#                                                                                  #
'#  未安装 Excel / Word 时对应的段落会打印 SKIP 并自动跳过，其余部分照常运行。      #
'#  想附加到已经运行的 Excel（而不是新开实例）可用：                                #
'#    Dim runningExcel As ComObject = ComGetObject("", "Excel.Application")         #
'#                                                                                  #
'#  另有两种更接近 VBA 语法的写法（同一底层，按需选用）：                           #
'#    mff/ComExcel.bi + mff/ComWord.bi：xlApp.Workbooks.Add() 这样的强类型包装      #
'#    com.bi 的 ComChain：xlApp["Workbooks"].Invoke("Add")["Sheets"][1]             #
'#  对应的完整示例见 examples/ComExcel、examples/ComWord、examples/ComVB6。         #
'#                                                                                  #
'#  编译（64 位控制台程序，在本框架根目录执行）：                                   #
'#    "xxx\compiler\fbc64.exe"                                ^                     #
'#        "examples\ComOffice\ComOffice Example.bas" -s console -i     . ^          #
'#        -x "examples\ComOffice\ComOffice Example.exe"                             #
'#  运行：需本机安装 Microsoft Excel / Word；输出到 exe 同目录的                    #
'#        ComOffice_demo.xlsx、ComOffice_demo.docx、ComOffice_out.txt               #
'####################################################################################

#include once "mff/com.bi"

Dim Shared gLog As Long = 0

Sub LogIt(ByRef logText As String)
	Print logText
	Print #gLog, logText
End Sub

Sub CheckIt(ByVal passed As Boolean, ByRef whatText As String)
	If passed Then
		LogIt "PASS: " & whatText
	Else
		LogIt "FAIL: " & whatText & "  (hr=0x" & Hex(ComLastError.hr) & " " & ComLastError.description & ")"
	End If
End Sub

' 统一创建：CreateObject(ProgID)，创建失败只记录、不终止程序
Function NewComObject(ByRef progId As String) As ComObject
	Dim newObj As ComObject = CreateObject(progId)
	If newObj.IsNull Then
		LogIt "SKIP: 无法创建 " & progId & "（未安装或未注册，hr=0x" & Hex(ComLastError.hr) & "）"
	End If
	Return newObj
End Function

' ---------------------------- Excel 辅助 ----------------------------
Sub SheetSet(ByRef sheetObj As ComObject, ByRef addrText As String, ByVal cellVal As ComArg)
	Dim cellObj As ComObject = sheetObj.Get("Range", addrText)
	cellObj.Put("Value", cellVal)
End Sub

Function SheetNumber(ByRef sheetObj As ComObject, ByRef addrText As String) As Double
	Dim cellObj As ComObject = sheetObj.Get("Range", addrText)
	Return Cast(Double, cellObj.Get("Value"))
End Function

' ---------------------------- Word 辅助 ----------------------------
' 追加一段文字并套内置样式：wdStyleNormal=-1 / wdStyleHeading1=-2
Sub DocAddLine(ByRef docObj As ComObject, ByRef lineText As String, ByVal styleId As Long)
	Dim allText As ComObject = docObj.Get("Content")
	allText.Invoke("InsertParagraphAfter")
	Dim parasObj As ComObject = docObj.Get("Paragraphs")
	Dim paraCount As Long = Cast(Long, parasObj.Get("Count"))
	Dim lastPara As ComObject = parasObj.Get("Item", paraCount)
	Dim paraRng As ComObject = lastPara.Get("Range")
	paraRng.Invoke("InsertAfter", lineText)
	lastPara.Put("Style", styleId)
End Sub

Sub TableSet(ByRef tableObj As ComObject, ByVal rowIdx As Long, ByVal colIdx As Long, ByRef cellText As String)
	Dim cellObj As ComObject = tableObj.Get("Cell", rowIdx, colIdx)
	Dim cellRng As ComObject = cellObj.Get("Range")
	cellRng.Put("Text", cellText)
End Sub

' ===========================================================================
' 1. Excel：写数据、写公式、读回计算结果、另存为 .xlsx
'    返回 B6 的总分，平均分由 avgOut 带回给 Word 用
' ===========================================================================
Function ExcelDemo(ByRef xlsxPath As String, ByRef avgOut As Double) As Double
	avgOut = 0
	Dim xlApp As ComObject = NewComObject("Excel.Application")
	If xlApp.IsNull Then Return 0
	xlApp.Put("DisplayAlerts", False)
	xlApp.Put("Visible", False)

	Dim xlBooks As ComObject = xlApp.Get("Workbooks")
	Dim xlBook As ComObject = xlBooks.Invoke("Add")
	If xlBook.IsNull Then
		LogIt "FAIL: Workbooks.Add"
		xlApp.Invoke("Quit")
		xlApp.Release()
		Return 0
	End If
	CheckIt(ComLastHResult() = 0, "CreateObject(""Excel.Application"") + Workbooks.Add")

	Dim xlSheets As ComObject = xlBook.Get("Sheets")
	Dim xlSheet As ComObject = xlBook.Get("Sheets", 1)   ' 带索引的属性：Sheets(1)
	xlSheet.Put("Name", "成绩")

	SheetSet(xlSheet, "A1", "姓名")
	SheetSet(xlSheet, "B1", "语文")
	SheetSet(xlSheet, "C1", "数学")
	Dim nameArr(1 To 4) As String = {"张三", "李四", "王五", "赵六"}
	Dim chinArr(1 To 4) As Double = {88, 92, 75, 64}
	Dim mathArr(1 To 4) As Double = {79, 85, 90, 71}
	For rowIdx As Long = 1 To 4
		SheetSet(xlSheet, "A" & (rowIdx + 1), nameArr(rowIdx))
		SheetSet(xlSheet, "B" & (rowIdx + 1), chinArr(rowIdx))
		SheetSet(xlSheet, "C" & (rowIdx + 1), mathArr(rowIdx))
	Next

	' 表头加粗 + 底色：子对象同样用 Get 取得
	Dim hdrRng As ComObject = xlSheet.Get("Range", "A1:C1")
	Dim hdrFont As ComObject = hdrRng.Get("Font")
	hdrFont.Put("Bold", True)
	Dim hdrFill As ComObject = hdrRng.Get("Interior")
	hdrFill.Put("Color", RGB(200, 220, 255))   ' OLE 颜色 = &h00BBGGRR
	Dim colRng As ComObject = xlSheet.Get("Range", "A:A")
	colRng.Put("ColumnWidth", 12)

	' 公式写入 Formula，读回 Value 拿到计算结果
	SheetSet(xlSheet, "A6", "总分")
	Dim sumRng As ComObject = xlSheet.Get("Range", "B6")
	sumRng.Put("Formula", "=SUM(B2:B5)")
	SheetSet(xlSheet, "A7", "平均分")
	Dim avgRng As ComObject = xlSheet.Get("Range", "B7")
	avgRng.Put("Formula", "=AVERAGE(B2:B5)")
	Dim sumVal As Double = SheetNumber(xlSheet, "B6")
	avgOut = SheetNumber(xlSheet, "B7")
	LogIt "  Excel 公式读回: SUM=" & sumVal & "  AVERAGE=" & avgOut
	CheckIt(ComLastHResult() = 0 AndAlso sumVal = 319, "Excel 写公式 + 读回结果")

	Dim sheetCount As Long = Cast(Long, xlSheets.Get("Count"))
	LogIt "  工作表数 = " & sheetCount

	xlBook.Invoke("SaveAs", xlsxPath, 51)   ' 51 = xlOpenXMLWorkbook (.xlsx)
	CheckIt(Len(Dir(xlsxPath)) > 0, "Excel SaveAs " & xlsxPath)
	xlBook.Invoke("Close", False)
	xlApp.Invoke("Quit")
	xlBook.Release()
	xlApp.Release()
	Return sumVal
End Function

' ===========================================================================
' 2. Word：把 Excel 的统计结果写成带标题和表格的 .docx 报告
' ===========================================================================
Sub WordDemo(ByRef docxPath As String, ByVal sumVal As Double, ByVal avgVal As Double, ByRef xlsxPath As String)
	Dim wdApp As ComObject = NewComObject("Word.Application")
	If wdApp.IsNull Then Return
	wdApp.Put("DisplayAlerts", False)
	wdApp.Put("Visible", False)

	Dim wdDocs As ComObject = wdApp.Get("Documents")
	Dim wdDoc As ComObject = wdDocs.Invoke("Add")
	If wdDoc.IsNull Then
		LogIt "FAIL: Documents.Add"
		wdApp.Invoke("Quit")
		wdApp.Release()
		Return
	End If
	CheckIt(ComLastHResult() = 0, "CreateObject(""Word.Application"") + Documents.Add")

	DocAddLine(wdDoc, "季度成绩汇总报告", -2)   ' wdStyleHeading1
	DocAddLine(wdDoc, "本报告由 FreeBASIC 经 COM 自动化生成。", -1)
	DocAddLine(wdDoc, "数据源：" & xlsxPath, -1)
	DocAddLine(wdDoc, "语文总分 " & Trim(Str(sumVal)) & "，平均分 " & Trim(Str(avgVal)) & "。", -1)
	DocAddLine(wdDoc, "统计明细：", -1)

	' 在文档末尾段落 collapse 到段末，作为合法的插表位置
	Dim parasObj As ComObject = wdDoc.Get("Paragraphs")
	Dim paraCount As Long = Cast(Long, parasObj.Get("Count"))
	Dim lastPara As ComObject = parasObj.Get("Item", paraCount)
	Dim insRng As ComObject = lastPara.Get("Range")
	insRng.Invoke("Collapse", 0)   ' wdCollapseEnd

	Dim tblsObj As ComObject = wdDoc.Get("Tables")
	' 对象参数要用 ComArg(对象.Handle)：按 VT_BYREF|VT_VARIANT 传给 Word
	tblsObj.Invoke("Add", ComArg(insRng.Handle), 3, 2)
	Dim tableCount As Long = Cast(Long, tblsObj.Get("Count"))
	If tableCount >= 1 Then
		Dim tblObj As ComObject = tblsObj.Get("Item", tableCount)
		Dim bordersObj As ComObject = tblObj.Get("Borders")
		bordersObj.Put("Enable", True)
		TableSet(tblObj, 1, 1, "项目")
		TableSet(tblObj, 1, 2, "数值")
		TableSet(tblObj, 2, 1, "总分")
		TableSet(tblObj, 2, 2, Trim(Str(sumVal)))
		TableSet(tblObj, 3, 1, "平均分")
		TableSet(tblObj, 3, 2, Trim(Str(avgVal)))
	End If
	CheckIt(ComLastHResult() = 0 AndAlso tableCount >= 1, "Word 段落 + 内置样式 + 3x2 表格")

	wdDoc.Invoke("SaveAs", docxPath)
	CheckIt(Len(Dir(docxPath)) > 0, "Word SaveAs " & docxPath)
	wdDoc.Invoke("Close", False)
	wdApp.Invoke("Quit")
	wdDoc.Release()
	wdApp.Release()
End Sub

' ===========================================================================
' 3. 其它 COM：换个 ProgID，调用方式完全一样
' ===========================================================================
Sub OtherComDemo(ByRef logPath As String, ByRef xlsxPath As String)
	' Scripting.FileSystemObject：方法调用 + 返回子对象 + 读属性
	Dim fsoObj As ComObject = NewComObject("Scripting.FileSystemObject")
	If Not fsoObj.IsNull Then
		Dim logExists As Boolean = Cast(Boolean, fsoObj.Invoke("FileExists", logPath))
		CheckIt(logExists, "FSO.FileExists(日志文件)")
		Dim xlsxExists As Boolean = Cast(Boolean, fsoObj.Invoke("FileExists", xlsxPath))
		LogIt "  FSO 检查 Excel 输出文件: " & IIf(xlsxExists, "已生成", "未生成（可能未安装 Excel）")
		If xlsxExists Then
			' Invoke 返回子对象：GetFile -> File.Size
			Dim xlsxFile As ComObject = fsoObj.Invoke("GetFile", xlsxPath)
			Dim xlsxSize As LongInt = Cast(LongInt, xlsxFile.Get("Size"))
			LogIt "  FSO.GetFile(xlsx).Size = " & xlsxSize & " 字节"
		End If
		fsoObj.Release()
	End If

	' Scripting.Dictionary：Add / Count / 索引属性 Item
	Dim dictObj As ComObject = NewComObject("Scripting.Dictionary")
	If Not dictObj.IsNull Then
		dictObj.Invoke("Add", "Excel", "xlsx")
		dictObj.Invoke("Add", "Word", "docx")
		Dim keyCount As Long = Cast(Long, dictObj.Get("Count"))
		Dim wordExt As String = Cast(String, dictObj.Get("Item", "Word"))
		CheckIt(ComLastHResult() = 0 AndAlso keyCount = 2 AndAlso wordExt = "docx", "Dictionary.Add / Count / Item")
		dictObj.Release()
	End If

	' WScript.Shell：带字符串参数的方法，返回字符串
	Dim shellObj As ComObject = NewComObject("WScript.Shell")
	If Not shellObj.IsNull Then
		Dim userName As String = Cast(String, shellObj.Invoke("ExpandEnvironmentStrings", "%USERNAME%"))
		LogIt "  WScript.Shell: USERNAME = " & userName
		CheckIt(ComLastHResult() = 0 AndAlso Len(userName) > 0, "WScript.Shell.ExpandEnvironmentStrings")
		shellObj.Release()
	End If
End Sub

' ============================== 主流程 ==============================
ComInit()
gLog = FreeFile()
Open "ComOffice_out.txt" For Output As #gLog
LogIt "=== ComOffice Example (通用 COM 晚绑定: Excel / Word / 其它 COM) ==="

Dim xlsxPath As String = ExePath & "\ComOffice_demo.xlsx"
Dim docxPath As String = ExePath & "\ComOffice_demo.docx"
Dim logPath As String = CurDir & "\ComOffice_out.txt"
If Len(Dir(xlsxPath)) > 0 Then Kill xlsxPath
If Len(Dir(docxPath)) > 0 Then Kill docxPath

Dim avgVal As Double = 0
Dim sumVal As Double = ExcelDemo(xlsxPath, avgVal)
WordDemo(docxPath, sumVal, avgVal, xlsxPath)
OtherComDemo(logPath, xlsxPath)

LogIt "=== 完成 ==="
Close #gLog
ComUninit()
