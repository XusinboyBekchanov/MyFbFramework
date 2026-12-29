'################################################################################
'#  ComVB6DLL.bas - an automation DLL for the Declare statement of VB6          #
'#  (MyFBFramework + mff/com.bi + mff/tlb.bi, Windows, no Afx/WinFBX)           #
'#                                                                              #
'#  Compile (32-bit for VB6! VB6 is a 32-bit IDE/process):                      #
'#    fbc32 -dll ComVB6DLL.bas   ->  ComVB6DLL.dll                              #
'#    fbc64 -dll ComVB6DLL.bas   ->  64-bit (for 64-bit hosts/tests)            #
'#                                                                              #
'#  Calls from VB6 (a plain DLL, no Regsvr32):                                  #
'#    Private Declare Function XlSessionNew Lib "ComVB6DLL.dll" () As Long      #
'#    Private Declare Function XlCellSetText Lib "ComVB6DLL.dll" _              #
'#        (ByVal h As Long, ByVal sheet As String, ByVal addr As String, _      #
'#         ByVal sVal As String) As Long                                        #
'#    ... see VB6Sample\modComVB6.bas                                           #
'#                                                                              #
'#  Rules:                                                                      #
'#    - every handle h is the number of a session from 1, 0 = failed/invalid    #
'#    - a function with a BSTR result is As String in VB6, which frees it       #
'#    - Excel and Word sessions are separate; closing one quits its process     #
'#    - XXLastErrorText() gives the details of an error                         #
'################################################################################
#ifdef __FB_64BIT__
	#cmdline "-dll -x comvb6dll64.dll"
#else
	#cmdline "-dll -x comvb6dll32.dll"
#endif
#include once "mff/tlb.bi"          ' brings the whole com.bi too
' ---------------------------------------------------------------------------
' The pool of sessions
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

' COM initialization (VB6 is STA; skipped when it is done already)
Sub XwEnsureCom()
	If gComStarted = 0 Then
		Dim hrInit As HRESULT = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED)
		If (hrInit = S_OK) OrElse (hrInit = S_FALSE) OrElse (hrInit = RPC_E_CHANGED_MODE) Then gComStarted = 1
	End If
End Sub

Sub XwSetErr(ByVal sMsg As String)
	gLastError = sMsg
End Sub

' --- STA message pump --------------------------------------------------------
' Word/Excel are out-of-process COM servers: every call is an RPC between apartments and
' an STA thread must handle messages for it. The form thread of VB6 has a pump, but the RPC
' messages left between the exported calls must go too: each export calls XwPump() first.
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

' --- BSTR helpers ---
' In: ByVal String of VB6 arrives as a BSTR (OLECHAR ptr = UTF-16), read only
Function XwInStr(ByVal b As BSTR) As String
	If b = NULL Then Return ""
	Return *Cast(WString Ptr, b)
End Function

' Out: a real BSTR, Declare ... As String of VB6 takes it and calls SysFreeString
Function XwOutBstr(ByRef sOut As String) As BSTR
	If Len(sOut) = 0 Then Return SysAllocStringLen(NULL, 0)
	Return ComImpl.ComToBstr(sOut)
End Function

' Gives the object returned by Invoke to the slot of the session (AddRef: the temporary releases once)
Sub XwAdopt(ByRef dst As ComObject, ByRef src As ComObject)
	If src.IsNull Then Exit Sub
	src.Handle->lpVtbl->AddRef(src.Handle)
	dst.SetObj(src.Handle, True)
End Sub

' ===========================================================================
' General
' ===========================================================================
Function VBComVersion stdcall  Alias "VBComVersion"() As BSTR Export
	XwEnsureCom()
	Return XwOutBstr("ComVB6DLL 1.0 (MyFBFramework COM automation)")
End Function

Function VBComLastErrorText stdcall  Alias "VBComLastErrorText"() As BSTR Export
	Return XwOutBstr(gLastError)
End Function

' ===========================================================================
' Excel session
' ===========================================================================
' New: Excel + an empty workbook (hidden). Returns the number of the session.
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

' Open a file: Excel + the workbook. Returns the number of the session.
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

' Close the session (bDoSave<>0 saves first). Always quits Excel.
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

' Add a worksheet with a name, returns 1/0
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

' Write text/number (Excel turns a string like "123" into a number)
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

' Write a number (always a number)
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

' Write a formula (like "=SUM(B2:B5)")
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

' Read the text of a cell (a number becomes text)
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

' Read the number of a cell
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

' Format of a range: bBold<>0 is bold; backColor is an OLE color (&h00BBGGRR), -1 = leave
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

' Add a chart: chartType = 51 columns, 4 line, -4100 3D columns ... (the xlChartType constants)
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

' Save / save as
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
' Word session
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

' Add a paragraph. styleId is a built-in style of Word: -1=Normal -2=Heading1 -3=Heading2 ...
' (0 is Normal)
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

' Read the text of paragraph idx (from 1, without the paragraph mark)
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

' Replace in the whole text (wdReplaceAll = 2). Returns 1/0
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

' Add a table. Returns its number (from 1, for WdTableCellSet), 0 = failed
Function WdTableAdd StdCall  Alias "WdTableAdd"(ByVal hSess As Long, ByVal nRows As Long, ByVal nCols As Long) As Long Export
	XwPump()
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	' The place = the end of the last paragraph (Word refuses a table at the end of the story)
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

' Fill a cell (tbl = the result of WdTableAdd)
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

' Back color of a table (OLE color)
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

' Borders of a table on/off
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

' Add a chart with data (the data grid of the chart needs Excel)
' chartType: 51=columns 4=line -4100=3D columns ...
' cats:      categories, separated by |  "Q1|Q2|Q3"
' series:    series, separated by ; and each one is "Name|v1|v2|v3"
'            for example "Sales|10|20|30;Cost|5|8|6"
Function WdChartAdd StdCall  Alias "WdChartAdd"(ByVal hSess As Long, ByVal chartType As Long, ByVal cats As BSTR, ByVal series As BSTR) As Long Export
	XwSetErr("")
	If XwValid(hSess, XW_KIND_WORD) = False Then Return 0
	' The place = the end of the last paragraph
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

	' Parse the data (the arrays start from 0)
	Dim catArr() As String
	Dim nCats As Long = TlbSplitComma(XwInStr(cats), catArr())
	Dim serArr() As String
	Dim nSeriesAll As Long = TlbSplitComma(XwInStr(series), serArr(), ";")
	If (nCats <= 0) OrElse (nSeriesAll <= 0) Then
		XwSetErr("bad cats/series")
		Return 0
	End If
	' The grid is ListObject 1 (its name depends on the language of Office): Resize to (categories+1) rows x (series+1) columns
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
	Dim lo As ComObject = los.Get("Item", 1)
	Dim newRng As ComObject = ws.Get("Range", "A1:" & colLetter & nGridRows)
	lo.Invoke("Resize", newRng)

	Dim grid As ComObject = ws.Get("Cells")
	' The names of the series are in row 1, the values below
	For sIdx As Long = 1 To nSeriesAll
		Dim serParts() As String
		Dim nParts As Long = TlbSplitComma(serArr(sIdx - 1), serParts(), "|")
		Dim nameCell As ComObject = grid.Get("Item", 1, sIdx + 1)
		If nParts > 0 Then nameCell.Put("Value", serParts(0))
		For iPt As Long = 1 To nParts - 1
			Dim vCell As ComObject = grid.Get("Item", iPt + 1, sIdx + 1)
			vCell.Put("Value", Val(serParts(iPt)))
		Next
	Next
	' The categories are in column A
	For iCat As Long = 1 To nCats
		Dim catCell As ComObject = grid.Get("Item", iCat + 1, 1)
		catCell.Put("Value", catArr(iCat - 1))
	Next

	' The data grid (the hidden Excel of ChartData.Activate) stays open: with Quit/Close now
	' the chart of Word loses its reference while the process ends and the next SaveAs crashes.
	' The grid ends with doc.Close/Quit of WdSessionClose.

	ch.Put("HasTitle", True)
	Dim ti As ComObject = ch.Get("ChartTitle")
	ti.Put("Text", "Chart")
	Return 1
End Function

' Save / save as (.docx is the default format)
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
