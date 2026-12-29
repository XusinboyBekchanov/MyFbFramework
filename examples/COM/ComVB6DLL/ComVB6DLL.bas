'################################################################################
'#  ComVB6DLL.bas - 一个供 VB6 直接 Declare 调用的自动化 DLL                    #
'#  (MyFBFramework + mff/com.bi + mff/tlb.bi，Windows，零 Afx/WinFBX 依赖)      #
'#                                                                              #
'#  编译 (32 位给 VB6 用！VB6 是 32 位 IDE/进程):                               #
'#    fbc32 -dll ComVB6DLL.bas   ->  ComVB6DLL.dll                              #
'#    fbc64 -dll ComVB6DLL.bas   ->  64 位 (供 64 位宿主/测试)                  #
'#                                                                              #
'#  VB6 调用方式 (普通扁平 DLL，无需 Regsvr32 注册):                            #
'#    Private Declare Function XlSessionNew Lib "ComVB6DLL.dll" () As Long      #
'#    Private Declare Function XlCellSetText Lib "ComVB6DLL.dll" _              #
'#        (ByVal h As Long, ByVal sheet As String, ByVal addr As String, _      #
'#         ByVal sVal As String) As Long                                        #
'#    ...见同目录 VB6Sample\modComVB6.bas                                       #
'#                                                                              #
'#  约定:                                                                       #
'#    - 所有句柄 h 是 1 基的会话号，0 = 失败/无效                               #
'#    - 返回 BSTR 的函数在 VB6 里声明为 As String，VB6 自动接收并释放           #
'#    - Excel/Word 会话各自独立；会话关闭时自动 Quit 后台 Office 进程           #
'#    - 出错细节随时可调 XXLastErrorText() 查询                                 #
'################################################################################
#ifdef __FB_64BIT__
	#cmdline "-dll -x comvb6dll64.dll"
#else
	#cmdline "-dll -x comvb6dll32.dll"
#endif
#include once "mff/tlb.bi"          ' 顺带引入 com.bi 全部能力
' ---------------------------------------------------------------------------
' 会话池
' ---------------------------------------------------------------------------
Const XW_MAX_SESSIONS As Long = 32
Const XW_KIND_EXCEL As Long = 1
Const XW_KIND_WORD As Long = 2

Type XwSession
	inUse As Boolean
	kind As Long
	app As ComObject          ' Excel.Application / Word.Application
	doc As ComObject          ' Workbook / Document
End Type

Dim Shared gSessions(1 To XW_MAX_SESSIONS) As XwSession
Dim Shared gComStarted As Long = 0
Dim Shared gLastError As String

' COM 初始化 (VB6 是 STA；已初始化则跳过)
Sub XwEnsureCom()
	If gComStarted = 0 Then
		Dim hrInit As HRESULT = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED)
		If (hrInit = S_OK) OrElse (hrInit = S_FALSE) OrElse (hrInit = RPC_E_CHANGED_MODE) Then gComStarted = 1
	End If
End Sub

Sub XwSetErr(ByVal sMsg As String)
	gLastError = sMsg
End Sub

' --- STA 消息泵 --------------------------------------------------------------
' Word/Excel 是进程外 COM 服务器：所有调用走跨套间 RPC，STA 线程必须处理消息
' 才能可靠完成调用。VB6 窗体线程自己有泵，但导出函数调用的间隙里滞留的 RPC
' 消息也要清掉 —— 每个导出函数开头调用 XwPump() 清空队列。
Sub XwPump()
	Dim msg As MSG
	While (PeekMessage(@msg, NULL, 0, 0, PM_REMOVE))
		TranslateMessage(@msg)
		DispatchMessage(@msg)
	Wend
End Sub

Function XwAlloc(ByVal kindVal As Long) As Long
	For i As Long = 1 To XW_MAX_SESSIONS
		If gSessions(i).inUse = False Then
			gSessions(i).inUse = True
			gSessions(i).kind = kindVal
			Return i
		End If
	Next
	Return 0
End Function

Function XwValid(ByVal hSess As Long, ByVal kindVal As Long) As Boolean
	If (hSess < 1) OrElse (hSess > XW_MAX_SESSIONS) Then Return False
	If gSessions(hSess).inUse = False Then Return False
	If gSessions(hSess).kind <> kindVal Then Return False
	Return True
End Function

' --- BSTR 互操作辅助 ---
' 输入: VB6 的 ByVal String 传进来就是 BSTR (OLECHAR ptr = UTF-16 指针)，只读
Function XwInStr(ByVal b As BSTR) As String
	If b = NULL Then Return ""
	Return *Cast(WString Ptr, b)
End Function

' 输出: 返回真 BSTR，VB6 的 Declare ... As String 会自动接收并 SysFreeString
Function XwOutBstr(ByRef sOut As String) As BSTR
	If Len(sOut) = 0 Then Return SysAllocStringLen(NULL, 0)
	Return ComImpl.ComToBstr(sOut)
End Function

' 把 Invoke 返回的对象结果移交给会话槽 (AddRef 补偿: temp 析构会 Release 一次)
Sub XwAdopt(ByRef dst As ComObject, ByRef src As ComObject)
	If src.IsNull Then Exit Sub
	src.Handle->lpVtbl->AddRef(src.Handle)
	dst.SetObj(src.Handle, True)
End Sub

' ===========================================================================
' 通用
' ===========================================================================
Function VBComVersion stdcall  Alias "VBComVersion"() As BSTR Export
	XwEnsureCom()
	Return XwOutBstr("ComVB6DLL 1.0 (MyFBFramework COM automation)")
End Function

Function VBComLastErrorText stdcall  Alias "VBComLastErrorText"() As BSTR Export
	Return XwOutBstr(gLastError)
End Function

' ===========================================================================
' Excel 会话
' ===========================================================================
' 新建: Excel + 空工作簿 (隐藏)。返回会话号。
Function XlSessionNew stdcall  Alias "XlSessionNew"() As Long Export
	XwEnsureCom()
	XwSetErr("")
	Dim hSess As Long = XwAlloc(XW_KIND_EXCEL)
	If hSess = 0 Then XwSetErr("no free session"): Return 0
	Dim sPtr As XwSession Ptr = @gSessions(hSess)
	sPtr->app.Create("Excel.Application")
	If sPtr->app.IsNull Then
		XwSetErr("CreateObject(Excel.Application) failed, hr=0x" & Hex(ComLastError.hr))
		sPtr->inUse = False
		Return 0
	End If
	sPtr->app.Put("Visible", False)
	sPtr->app.Put("DisplayAlerts", False)
	Dim books As ComObject = sPtr->app.Get("Workbooks")
	Dim newBook As ComObject = books.Invoke("Add")
	If newBook.IsNull Then
		XwSetErr("Workbooks.Add failed")
		sPtr->app.Invoke("Quit")
		sPtr->inUse = False
		Return 0
	End If
	XwAdopt(sPtr->doc, newBook)
	Return hSess
End Function

' 打开已有文件: Excel + 工作簿。返回会话号。
Function XlSessionOpenFile stdcall  Alias "XlSessionOpenFile"(ByVal path As BSTR) As Long Export
	XwEnsureCom()
	XwSetErr("")
	Dim hSess As Long = XwAlloc(XW_KIND_EXCEL)
	If hSess = 0 Then XwSetErr("no free session"): Return 0
	Dim sPath As String = XwInStr(path)
	Dim sPtr As XwSession Ptr = @gSessions(hSess)
	sPtr->app.Create("Excel.Application")
	If sPtr->app.IsNull Then
		XwSetErr("CreateObject(Excel.Application) failed")
		sPtr->inUse = False
		Return 0
	End If
	sPtr->app.Put("Visible", False)
	sPtr->app.Put("DisplayAlerts", False)
	Dim books As ComObject = sPtr->app.Get("Workbooks")
	Dim openBook As ComObject = books.Invoke("Open", sPath)
	If openBook.IsNull Then
		XwSetErr("Workbooks.Open failed: " & sPath)
		sPtr->app.Invoke("Quit")
		sPtr->inUse = False
		Return 0
	End If
	XwAdopt(sPtr->doc, openBook)
	Return hSess
End Function

' 关闭会话 (bDoSave<>0 先保存)。总是 Quit Excel。
Function XlSessionClose stdcall  Alias "XlSessionClose"(ByVal hSess As Long, ByVal bDoSave As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then XwSetErr("invalid session"): Return 0
	Dim sPtr As XwSession Ptr = @gSessions(hSess)
	If sPtr->doc.IsNull = False Then
		If bDoSave <> 0 Then sPtr->doc.Invoke("Save")
		sPtr->doc.Invoke("Close", False)
	End If
	sPtr->app.Invoke("Quit")
	sPtr->doc.Release()
	sPtr->app.Release()
	sPtr->inUse = False
	Return 1
End Function

Function XlVisible stdcall  Alias "XlVisible"(ByVal hSess As Long, ByVal bShow As Long) As Long Export
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	gSessions(hSess).app.Put("Visible", IIf(bShow <> 0, True, False))
	Return 1
End Function

' 新建工作表并命名，返回 1/0
Function XlSheetAdd stdcall  Alias "XlSheetAdd"(ByVal hSess As Long, ByVal sheetName As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Invoke("Add")
	If sh.IsNull Then XwSetErr("Sheets.Add failed"): Return 0
	sh.Put("Name", XwInStr(sheetName))
	Return 1
End Function

Function XlSheetCount stdcall  Alias "XlSheetCount"(ByVal hSess As Long) As Long Export
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Return Cast(Long, shs.Get("Count"))
End Function

' 写文本/数字 (字符串形如 "123" 会由 Excel 自动转数字)
Function XlCellSetText stdcall  Alias "XlCellSetText"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal sVal As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found: " & XwInStr(sheetName)): Return 0
	Dim rng As ComObject = sh.Get("Range", XwInStr(addr))
	rng.Put("Value", XwInStr(sVal))
	Return 1
End Function

' 写数值 (保证为数字)
Function XlCellSetNum stdcall  Alias "XlCellSetNum"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal numVal As Double) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found"): Return 0
	Dim rng As ComObject = sh.Get("Range", XwInStr(addr))
	rng.Put("Value", numVal)
	Return 1
End Function

' 写公式 (如 "=SUM(B2:B5)")
Function XlCellSetFormula stdcall  Alias "XlCellSetFormula"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal formula As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found"): Return 0
	Dim rng As ComObject = sh.Get("Range", XwInStr(addr))
	rng.Put("Formula", XwInStr(formula))
	Return 1
End Function

' 读单元格文本 (数字会转成文本)
Function XlCellGetText stdcall  Alias "XlCellGetText"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal addr As BSTR) As BSTR Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return XwOutBstr("")
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found"): Return XwOutBstr("")
	Dim rng As ComObject = sh.Get("Range", XwInStr(addr))
	Dim vCell As ComVal = rng.Get("Value")
	Return XwOutBstr(Cast(String, vCell))
End Function

' 读单元格数值
Function XlCellGetNum stdcall  Alias "XlCellGetNum"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal addr As BSTR) As Double Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found"): Return 0
	Dim rng As ComObject = sh.Get("Range", XwInStr(addr))
	Dim vCell As ComVal = rng.Get("Value")
	Return Cast(Double, vCell)
End Function

' 区域格式: bBold<>0 加粗；backColor 为 OLE 颜色 (&h00BBGGRR)，-1 跳过
Function XlRangeFormat stdcall  Alias "XlRangeFormat"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal bBold As Long, ByVal backColor As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found"): Return 0
	Dim rng As ComObject = sh.Get("Range", XwInStr(addr))
	If bBold <> 0 Then
		Dim fnt As ComObject = rng.Get("Font")
		fnt.Put("Bold", True)
	End If
	If backColor <> -1 Then
		Dim fil As ComObject = rng.Get("Interior")
		fil.Put("Color", backColor)
	End If
	Return 1
End Function

' 加图表: chartType = 51 柱形 4 折线 -4100 3D 柱形 ... (xlChartType 常量)
Function XlChartAdd stdcall  Alias "XlChartAdd"(ByVal hSess As Long, ByVal sheetName As BSTR, ByVal srcRange As BSTR, ByVal title As BSTR, ByVal chartType As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	Dim shs As ComObject = gSessions(hSess).doc.Get("Sheets")
	Dim sh As ComObject = shs.Get("Item", XwInStr(sheetName))
	If sh.IsNull Then XwSetErr("sheet not found"): Return 0
	Dim chartObjs As ComObject = sh.Get("ChartObjects")
	Dim chartObj As ComObject = chartObjs.Invoke("Add", 260, 16, 380, 240)
	If chartObj.IsNull Then XwSetErr("ChartObjects.Add failed"): Return 0
	Dim ch As ComObject = chartObj.Get("Chart")
	Dim src As ComObject = sh.Get("Range", XwInStr(srcRange))
	ch.Invoke("SetSourceData", src)
	ch.Put("ChartType", chartType)
	ch.Put("HasTitle", True)
	Dim ti As ComObject = ch.Get("ChartTitle")
	ti.Put("Text", XwInStr(title))
	Return 1
End Function

' 保存/另存为
Function XlSaveBook stdcall  Alias "XlSaveBook"(ByVal hSess As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	gSessions(hSess).doc.Invoke("Save")
	Return 1
End Function

Function XlSaveBookAs stdcall  Alias "XlSaveBookAs"(ByVal hSess As Long, ByVal path As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_EXCEL) = False Then Return 0
	' 51 = xlOpenXMLWorkbook (.xlsx)
	gSessions(hSess).doc.Invoke("SaveAs", XwInStr(path), 51)
	Return 1
End Function

' ===========================================================================
' Word 会话
' ===========================================================================
Function WdSessionNew stdcall  Alias "WdSessionNew"() As Long Export
	XwEnsureCom()
	XwSetErr("")
	Dim hSess As Long = XwAlloc(XW_KIND_WORD)
	If hSess = 0 Then XwSetErr("no free session"): Return 0
	Dim wPtr As XwSession Ptr = @gSessions(hSess)
	wPtr->app.Create("Word.Application")
	If wPtr->app.IsNull Then
		XwSetErr("CreateObject(Word.Application) failed")
		wPtr->inUse = False
		Return 0
	End If
	wPtr->app.Put("Visible", False)
	wPtr->app.Put("DisplayAlerts", False)
	Dim docs As ComObject = wPtr->app.Get("Documents")
	Dim newDoc As ComObject = docs.Invoke("Add")
	If newDoc.IsNull Then
		XwSetErr("Documents.Add failed")
		wPtr->app.Invoke("Quit")
		wPtr->inUse = False
		Return 0
	End If
	XwAdopt(wPtr->doc, newDoc)
	Return hSess
End Function

Function WdSessionOpenFile stdcall  Alias "WdSessionOpenFile"(ByVal path As BSTR) As Long Export
	XwEnsureCom()
	XwSetErr("")
	Dim hSess As Long = XwAlloc(XW_KIND_WORD)
	If hSess = 0 Then XwSetErr("no free session"): Return 0
	Dim sPath As String = XwInStr(path)
	Dim wPtr As XwSession Ptr = @gSessions(hSess)
	wPtr->app.Create("Word.Application")
	If wPtr->app.IsNull Then
		XwSetErr("CreateObject(Word.Application) failed")
		wPtr->inUse = False
		Return 0
	End If
	wPtr->app.Put("Visible", False)
	wPtr->app.Put("DisplayAlerts", False)
	Dim docs As ComObject = wPtr->app.Get("Documents")
	Dim openDoc As ComObject = docs.Invoke("Open", sPath)
	If openDoc.IsNull Then
		XwSetErr("Documents.Open failed: " & sPath)
		wPtr->app.Invoke("Quit")
		wPtr->inUse = False
		Return 0
	End If
	XwAdopt(wPtr->doc, openDoc)
	Return hSess
End Function

Function WdSessionClose StdCall  Alias "WdSessionClose"(ByVal hSess As Long, ByVal bDoSave As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then XwSetErr("invalid session"): Return 0
	Dim wPtr As XwSession Ptr = @gSessions(hSess)
	If wPtr->doc.IsNull = False Then
		If bDoSave <> 0 Then wPtr->doc.Invoke("Save")
		wPtr->doc.Invoke("Close", False)
	End If
	wPtr->app.Invoke("Quit")
	wPtr->doc.Release()
	wPtr->app.Release()
	wPtr->inUse = False
	Return 1
End Function

Function WdVisible StdCall  Alias "WdVisible"(ByVal hSess As Long, ByVal bShow As Long) As Long Export
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	gSessions(hSess).app.Put("Visible", IIf(bShow <> 0, True, False))
	Return 1
End Function

' 追加段落。styleId 为 Word 内置样式常量: -1=Normal -2=Heading1 -3=Heading2 ...
' (传 0 表示 Normal)
Function WdParaAddStyle StdCall  Alias "WdParaAddStyle"(ByVal hSess As Long, ByVal sText As BSTR, ByVal styleId As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	Dim prs As ComObject = gSessions(hSess).doc.Get("Paragraphs")
	Dim para As ComObject = prs.Invoke("Add")
	If styleId <> 0 Then para.Put("Style", styleId)
	Dim prng As ComObject = para.Get("Range")
	prng.Invoke("InsertAfter", XwInStr(sText))
	Return 1
End Function

Function WdParaCount StdCall  Alias "WdParaCount"(ByVal hSess As Long) As Long Export
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	Dim prs As ComObject = gSessions(hSess).doc.Get("Paragraphs")
	Return Cast(Long, prs.Get("Count"))
End Function

' 读第 idx 段文本 (1 基，去尾部段落标记)
Function WdParaText StdCall  Alias "WdParaText"(ByVal hSess As Long, ByVal idx As Long) As BSTR Export
	XwPump()
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return XwOutBstr("")
	Dim prs As ComObject = gSessions(hSess).doc.Get("Paragraphs")
	Dim p As ComObject = prs.Invoke("Item", idx)
	If p.IsNull Then
		XwSetErr("paragraph Item failed, hr=0x" & Hex(ComLastError.hr) & " " & ComLastError.description)
		Return XwOutBstr("")
	End If
	Dim pr As ComObject = p.Get("Range")
	Dim sText As String = pr.Get("Text")
	If Len(sText) > 0 Then
		If Asc(sText, Len(sText)) = 13 Then sText = Mid(sText, 1, Len(sText) - 1)
	End If
	Return XwOutBstr(sText)
End Function

' 全文查找替换 (wdReplaceAll = 2)。返回 1/0
Function WdReplaceAll StdCall  Alias "WdReplaceAll"(ByVal hSess As Long, ByVal sFind As BSTR, ByVal sRepl As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	Dim content As ComObject = gSessions(hSess).doc.Get("Content")
	Dim fnd As ComObject = content.Get("Find")
	fnd.Invoke("ClearFormatting")
	Dim naArgs(1 To 4) As ComNA
	naArgs(1) = ComNA("FindText", ComVal(XwInStr(sFind)))
	naArgs(2) = ComNA("ReplaceWith", ComVal(XwInStr(sRepl)))
	naArgs(3) = ComNA("Replace", ComVal(2))
	naArgs(4) = ComNA("MatchCase", ComVal(False))
	fnd.InvokeNamed("Execute", naArgs())
	If ComLastError.hr <> 0 Then
		XwSetErr("Find.Execute failed, hr=0x" & Hex(ComLastError.hr))
		Return 0
	End If
	Return 1
End Function

' 建表格。返回表序号 (1 基, 可用于 WdTableCellSet)，0 = 失败
Function WdTableAdd StdCall  Alias "WdTableAdd"(ByVal hSess As Long, ByVal nRows As Long, ByVal nCols As Long) As Long Export
	XwPump()
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	' 插入点 = 最后一段段末 (Word 拒绝在故事末尾直接建表)
	Dim prs As ComObject = gSessions(hSess).doc.Get("Paragraphs")
	Dim cnt As ComVal = prs.Get("Count")
	Dim pLast As ComObject = prs.Invoke("Item", Cast(Long, cnt))
	Dim pLastRng As ComObject = pLast.Get("Range")
	pLastRng.Invoke("Collapse", 0)
	Dim tbls As ComObject = gSessions(hSess).doc.Get("Tables")
	tbls.Invoke("Add", pLastRng, nRows, nCols)
	Dim tCnt As ComVal = tbls.Get("Count")
	Dim nRet As Long = Cast(Long, tCnt)
	If nRet = 0 Then XwSetErr("Tables.Add no-op, hr=0x" & Hex(ComLastError.hr))
	Return nRet
End Function

' 填单元格 (tbl = WdTableAdd 的返回值)
Function WdTableCellSet StdCall  Alias "WdTableCellSet"(ByVal hSess As Long, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal sVal As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	Dim tbls As ComObject = gSessions(hSess).doc.Get("Tables")
	Dim t As ComObject = tbls.Invoke("Item", tbl)
	If t.IsNull Then XwSetErr("table index out of range"): Return 0
	Dim cell As ComObject = t.Get("Cell", iRow, iCol)
	Dim cellRng As ComObject = cell.Get("Range")
	cellRng.Put("Text", XwInStr(sVal))
	Return 1
End Function

' 表格底色 (OLE 颜色)
Function WdTableCellColor StdCall  Alias "WdTableCellColor"(ByVal hSess As Long, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal backColor As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	Dim tbls As ComObject = gSessions(hSess).doc.Get("Tables")
	Dim t As ComObject = tbls.Get("Item", tbl)
	If t.IsNull Then Return 0
	Dim cell As ComObject = t.Get("Cell", iRow, iCol)
	Dim cellRng As ComObject = cell.Get("Range")
	Dim shading As ComObject = cellRng.Get("Shading")
	shading.Put("BackgroundPatternColor", backColor)
	Return 1
End Function

' 表格边框开关
Function WdTableBorders StdCall  Alias "WdTableBorders"(ByVal hSess As Long, ByVal tbl As Long, ByVal bOn As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	Dim tbls As ComObject = gSessions(hSess).doc.Get("Tables")
	Dim t As ComObject = tbls.Get("Item", tbl)
	If t.IsNull Then Return 0
	Dim borders As ComObject = t.Get("Borders")
	borders.Put("Enable", IIf(bOn <> 0, True, False))
	Return 1
End Function

' 加图表并填数据 (需要本机 Excel 供图表数据网格)
' chartType: 51=柱形 4=折线 -4100=3D柱形 ...
' cats:      类目，竖线分隔  "Q1|Q2|Q3"
' series:    系列，分号分隔；每个系列 "名称|v1|v2|v3"
'            例 "销售额|10|20|30;成本|5|8|6"
Function WdChartAdd StdCall  Alias "WdChartAdd"(ByVal hSess As Long, ByVal chartType As Long, ByVal cats As BSTR, ByVal series As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	' 插入点 = 最后一段段末
	Dim prs As ComObject = gSessions(hSess).doc.Get("Paragraphs")
	Dim cnt As ComVal = prs.Get("Count")
	Dim pLast As ComObject = prs.Get("Item", Cast(Long, cnt))
	Dim pLastRng As ComObject = pLast.Get("Range")
	pLastRng.Invoke("Collapse", 0)

	Dim shapes As ComObject = gSessions(hSess).doc.Get("InlineShapes")
	Dim ish As ComObject = shapes.Invoke("AddChart2", -1, chartType)
	If ish.IsNull Then XwSetErr("AddChart2 failed"): Return 0

	Dim ch As ComObject = ish.Get("Chart")
	Dim cd As ComObject = ch.Get("ChartData")
	cd.Invoke("Activate")
	Dim wb As ComObject = cd.Get("Workbook")
	Dim wss As ComObject = wb.Get("Worksheets")
	Dim ws As ComObject = wss.Get("Item", 1)

	' 解析数据
	Dim catArr() As String
	Dim nCats As Long = TlbSplitComma(XwInStr(cats), catArr())
	Dim serArr() As String
	Dim nSeriesAll As Long = TlbSplitComma(XwInStr(series), serArr(), ";")
	If (nCats <= 0) OrElse (nSeriesAll <= 0) Then
		XwSetErr("bad cats/series")
		Return 0
	End If
	' 网格是 ListObject "Table1": Resize 到 (类目数+1) 行 x (系列数+1) 列
	Dim nGridRows As Long = nCats + 1
	Dim nGridCols As Long = nSeriesAll + 1
	Dim colLetter As String = ""
	Dim nTmp As Long = nGridCols
	While nTmp > 0
		Dim nRem As Long = (nTmp - 1) Mod 26
		colLetter = Chr(65 + nRem) & colLetter
		nTmp = (nTmp - 1) \ 26
	Wend
	Dim los As ComObject = ws.Get("ListObjects")
	Dim lo As ComObject = los.Get("Item", "Table1")
	Dim newRng As ComObject = ws.Get("Range", "A1:" & colLetter & nGridRows)
	lo.Invoke("Resize", newRng)

	Dim grid As ComObject = ws.Get("Cells")
	' 系列名在第 1 行 + 数值在下方
	For sIdx As Long = 1 To nSeriesAll
		Dim serParts() As String
		Dim nParts As Long = TlbSplitComma(serArr(sIdx), serParts(), "|")
		Dim nameCell As ComObject = grid.Get("Item", 1, sIdx + 1)
		If nParts > 0 Then nameCell.Put("Value", serParts(1))
		For iPt As Long = 2 To nParts
			Dim vCell As ComObject = grid.Get("Item", iPt, sIdx + 1)
			vCell.Put("Value", Val(serParts(iPt)))
		Next
	Next
	' 类目在 A 列
	For iCat As Long = 1 To nCats
		Dim catCell As ComObject = grid.Get("Item", iCat + 1, 1)
		catCell.Put("Value", catArr(iCat))
	Next

	' 数据网格 (ChartData.Activate 拉起的隐藏 Excel) 保持打开: 立即 Quit/Close
	' 会在网格进程退出时间窗内使 Word 图表引用悬空, 导致随后的 SaveAs 崩溃。
	' 网格随 WdSessionClose 的 doc.Close/Quit 自然收尾。

	ch.Put("HasTitle", True)
	Dim ti As ComObject = ch.Get("ChartTitle")
	ti.Put("Text", "图表")
	Return 1
End Function

' 保存/另存为 (默认格式即 .docx)
Function WdSaveDoc StdCall  Alias "WdSaveDoc"(ByVal hSess As Long) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	gSessions(hSess).doc.Invoke("Save")
	Return 1
End Function

Function WdSaveDocAs StdCall  Alias "WdSaveDocAs"(ByVal hSess As Long, ByVal path As BSTR) As Long Export
	XwPump()
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	gSessions(hSess).doc.Invoke("SaveAs", XwInStr(path))
	Return 1
End Function
