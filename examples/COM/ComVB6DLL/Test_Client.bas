'###############################################################################
'#  Test_Client.bas - smoke test of ComVB6DLL.dll                              #
'#  Finds the exports with DyLibLoad/DyLibSymbol, the same as Declare of VB6   #
'#  at run time (LoadLibrary/GetProcAddress), so the test is worth the same.   #
'#  The real VB6 calls are in VB6Sample\modComVB6.bas (Declare).               #
'#  Compile: fbc64 -d TEST64 Test_Client.bas   -> with ComVB6DLL64.dll         #
'#           fbc32 Test_Client.bas            -> with ComVB6DLL.dll (as VB6)   #
'###############################################################################

Type BSTR As WString Ptr
#inclib "oleaut32"
Declare Sub SysFreeString Lib "oleaut32" Alias "SysFreeString" (ByVal b As BSTR)
Declare Function SysAllocStringLen Lib "oleaut32" Alias "SysAllocStringLen" (ByVal s As WString Ptr, ByVal n As Long) As BSTR

#define RGBm(rC, gC, bC) ((bC) * 65536 + (gC) * 256 + (rC))

' --- load the DLL ---
Dim Shared gDll As Any Ptr = 0

Function DllFn(ByVal fname As String) As Any Ptr
	If gDll = 0 Then
		#ifdef TEST64
			gDll = DyLibLoad(ExePath & "\ComVB6DLL64.dll")
		#else
			gDll = DyLibLoad(ExePath & "\ComVB6DLL.dll")
		#endif
		If gDll = 0 Then
			Print "FATAL: cannot load the DLL"
			End 1
		End If
	End If
	Return DyLibSymbol(gDll, fname)
End Function

' --- types of the exported functions ---
Dim Shared pVBComLastErrorText As Function() As BSTR
Dim Shared pXlSessionNew As Function() As Long
Dim Shared pXlSessionOpenFile As Function(ByVal path As BSTR) As Long
Dim Shared pXlSessionClose As Function(ByVal h As Long, ByVal bDoSave As Long) As Long
Dim Shared pXlSheetAdd As Function(ByVal h As Long, ByVal sheetName As BSTR) As Long
Dim Shared pXlSheetCount As Function(ByVal h As Long) As Long
Dim Shared pXlCellSetText As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal sVal As BSTR) As Long
Dim Shared pXlCellSetNum As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal numVal As Double) As Long
Dim Shared pXlCellSetFormula As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal formula As BSTR) As Long
Dim Shared pXlCellGetText As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal addr As BSTR) As BSTR
Dim Shared pXlCellGetNum As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal addr As BSTR) As Double
Dim Shared pXlRangeFormat As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal addr As BSTR, ByVal bBold As Long, ByVal backColor As Long) As Long
Dim Shared pXlChartAdd As Function(ByVal h As Long, ByVal sheetName As BSTR, ByVal srcRange As BSTR, ByVal title As BSTR, ByVal chartType As Long) As Long
Dim Shared pXlSaveBook As Function(ByVal h As Long) As Long
Dim Shared pXlSaveBookAs As Function(ByVal h As Long, ByVal path As BSTR) As Long
Dim Shared pWdSessionNew As Function() As Long
Dim Shared pWdSessionOpenFile As Function(ByVal path As BSTR) As Long
Dim Shared pWdSessionClose As Function(ByVal h As Long, ByVal bDoSave As Long) As Long
Dim Shared pWdParaAddStyle As Function(ByVal h As Long, ByVal sText As BSTR, ByVal styleId As Long) As Long
Dim Shared pWdParaCount As Function(ByVal h As Long) As Long
Dim Shared pWdParaText As Function(ByVal h As Long, ByVal idx As Long) As BSTR
Dim Shared pWdReplaceAll As Function(ByVal h As Long, ByVal sFind As BSTR, ByVal sRepl As BSTR) As Long
Dim Shared pWdTableAdd As Function(ByVal h As Long, ByVal nRows As Long, ByVal nCols As Long) As Long
Dim Shared pWdTableCellSet As Function(ByVal h As Long, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal sVal As BSTR) As Long
Dim Shared pWdTableCellColor As Function(ByVal h As Long, ByVal tbl As Long, ByVal iRow As Long, ByVal iCol As Long, ByVal backColor As Long) As Long
Dim Shared pWdTableBorders As Function(ByVal h As Long, ByVal tbl As Long, ByVal bOn As Long) As Long
Dim Shared pWdChartAdd As Function(ByVal h As Long, ByVal chartType As Long, ByVal cats As BSTR, ByVal series As BSTR) As Long
Dim Shared pWdSaveDoc As Function(ByVal h As Long) As Long
Dim Shared pWdSaveDocAs As Function(ByVal h As Long, ByVal path As BSTR) As Long

Sub LoadAllFns()
	pVBComLastErrorText = DllFn("VBComLastErrorText")
	pXlSessionNew = DllFn("XlSessionNew")
	pXlSessionOpenFile = DllFn("XlSessionOpenFile")
	pXlSessionClose = DllFn("XlSessionClose")
	pXlSheetAdd = DllFn("XlSheetAdd")
	pXlSheetCount = DllFn("XlSheetCount")
	pXlCellSetText = DllFn("XlCellSetText")
	pXlCellSetNum = DllFn("XlCellSetNum")
	pXlCellSetFormula = DllFn("XlCellSetFormula")
	pXlCellGetText = DllFn("XlCellGetText")
	pXlCellGetNum = DllFn("XlCellGetNum")
	pXlRangeFormat = DllFn("XlRangeFormat")
	pXlChartAdd = DllFn("XlChartAdd")
	pXlSaveBook = DllFn("XlSaveBook")
	pXlSaveBookAs = DllFn("XlSaveBookAs")
	pWdSessionNew = DllFn("WdSessionNew")
	pWdSessionOpenFile = DllFn("WdSessionOpenFile")
	pWdSessionClose = DllFn("WdSessionClose")
	pWdParaAddStyle = DllFn("WdParaAddStyle")
	pWdParaCount = DllFn("WdParaCount")
	pWdParaText = DllFn("WdParaText")
	pWdReplaceAll = DllFn("WdReplaceAll")
	pWdTableAdd = DllFn("WdTableAdd")
	pWdTableCellSet = DllFn("WdTableCellSet")
	pWdTableCellColor = DllFn("WdTableCellColor")
	pWdTableBorders = DllFn("WdTableBorders")
	pWdChartAdd = DllFn("WdChartAdd")
	pWdSaveDoc = DllFn("WdSaveDoc")
	pWdSaveDocAs = DllFn("WdSaveDocAs")
End Sub

' --- test helpers ---
Dim Shared gLog As Long = 0
Dim Shared gFails As Long = 0

Declare Function TakeBstr(ByVal b As BSTR) As String

Sub LogIt(ByVal s As String)
	Print s
	Print #gLog, s
End Sub

Sub CheckIt(ByVal cond As Boolean, ByVal what As String)
	If cond Then
		LogIt "PASS: " & what
	Else
		gFails += 1
		LogIt "FAIL: " & what
		LogIt "      lastError = " & TakeBstr(pVBComLastErrorText())
	End If
End Sub

' BSTR -> String (a copy) + free
Function TakeBstr(ByVal b As BSTR) As String
	If b = 0 Then Return ""
	Dim s As String = *Cast(WString Ptr, b)
	SysFreeString(b)
	Return s
End Function

Function ToB(ByRef sTxt As String) As BSTR
	Return SysAllocStringLen(sTxt, Len(sTxt))
End Function

gLog = FreeFile()
Open "Test_Client_out.txt" For Output As #gLog
LogIt "=== Test_Client (VB6-equivalent dynamic calls) ==="
LoadAllFns()

' ===========================================================================
' Excel
' ===========================================================================
LogIt ""
LogIt "--- Excel ---"
Dim hXl As Long = pXlSessionNew()
CheckIt(hXl <> 0, "XlSessionNew -> " & hXl)

Dim bSheet As BSTR = ToB("Data")
Dim bData As BSTR = ToB("ComExcelDemo")

CheckIt(pXlSheetAdd(hXl, bSheet) = 1, "XlSheetAdd(Data)")
CheckIt(pXlCellSetText(hXl, bSheet, ToB("A1"), ToB("Name")) = 1, "XlCellSetText A1")
CheckIt(pXlCellSetText(hXl, bSheet, ToB("B1"), ToB("Score")) = 1, "XlCellSetText B1")
CheckIt(pXlCellSetText(hXl, bSheet, ToB("A2"), ToB("ZhangSan")) = 1, "XlCellSetText A2")
CheckIt(pXlCellSetNum(hXl, bSheet, ToB("B2"), 96.5) = 1, "XlCellSetNum B2=96.5")
CheckIt(pXlCellSetFormula(hXl, bSheet, ToB("B3"), ToB("=B2*2")) = 1, "XlCellSetFormula B3")
CheckIt(pXlRangeFormat(hXl, bSheet, ToB("A1:B1"), 1, RGBm(200, 220, 255)) = 1, "XlRangeFormat header")
Dim dAvg As Double = pXlCellGetNum(hXl, bSheet, ToB("B3"))
LogIt "  B3 = " & dAvg
CheckIt(dAvg = 193, "formula result 193")
Dim sBack As String = TakeBstr(pXlCellGetText(hXl, bSheet, ToB("A2")))
CheckIt(sBack = "ZhangSan", "XlCellGetText A2 = ZhangSan")
CheckIt(pXlSheetCount(hXl) >= 1, "XlSheetCount")
CheckIt(pXlChartAdd(hXl, bSheet, ToB("A1:B2"), ToB("ScoreChart"), 51) = 1, "XlChartAdd")

Dim sXlFile As String = ExePath & "\ComVB6DLL_demo.xlsx"
If Len(Dir(sXlFile)) > 0 Then Kill sXlFile
Dim bXlPath As BSTR = ToB(sXlFile)
CheckIt(pXlSaveBookAs(hXl, bXlPath) = 1, "XlSaveBookAs")
CheckIt(pXlSessionClose(hXl, 0) = 1, "XlSessionClose")
CheckIt(Len(Dir(sXlFile)) > 0, "xlsx file exists")

' Open again, read, change, save
Dim hXl2 As Long = pXlSessionOpenFile(bXlPath)
CheckIt(hXl2 <> 0, "XlSessionOpenFile")
Dim sA2 As String = TakeBstr(pXlCellGetText(hXl2, bSheet, ToB("A2")))
CheckIt(sA2 = "ZhangSan", "reopen read A2")
CheckIt(pXlCellSetNum(hXl2, bSheet, ToB("B2"), 99) = 1, "reopen modify B2=99")
CheckIt(pXlSaveBook(hXl2) = 1, "reopen XlSaveBook")
CheckIt(pXlSessionClose(hXl2, 0) = 1, "reopen XlSessionClose")

' ===========================================================================
' Word
' ===========================================================================
LogIt ""
LogIt "--- Word ---"
Dim hWd As Long = pWdSessionNew()
CheckIt(hWd <> 0, "WdSessionNew -> " & hWd)

CheckIt(pWdParaAddStyle(hWd, ToB("Quarterly Report"), -2) = 1, "WdParaAddStyle title(-2)")
CheckIt(pWdParaAddStyle(hWd, ToB("Generated by MyFBFramework COM DLL."), -1) = 1, "WdParaAddStyle body")
CheckIt(pWdParaAddStyle(hWd, ToB("OldWord"), -1) = 1, "WdParaAddStyle to-be-replaced")

Dim iTbl As Long = pWdTableAdd(hWd, 3, 3)
LogIt "  table index = " & iTbl
CheckIt(iTbl >= 1, "WdTableAdd(3,3)")
CheckIt(pWdTableCellSet(hWd, iTbl, 1, 1, ToB("Q")) = 1, "WdTableCellSet 1,1")
CheckIt(pWdTableCellSet(hWd, iTbl, 1, 2, ToB("Sales")) = 1, "WdTableCellSet 1,2")
CheckIt(pWdTableCellSet(hWd, iTbl, 2, 1, ToB("Q1")) = 1, "WdTableCellSet 2,1")
CheckIt(pWdTableCellColor(hWd, iTbl, 1, 1, RGBm(200, 220, 255)) = 1, "WdTableCellColor")
CheckIt(pWdTableBorders(hWd, iTbl, 1) = 1, "WdTableBorders")

CheckIt(pWdReplaceAll(hWd, ToB("OldWord"), ToB("NewWord")) = 1, "WdReplaceAll OldWord->NewWord")

Dim nParas As Long = pWdParaCount(hWd)
LogIt "  paragraphs = " & nParas
CheckIt(nParas >= 3, "WdParaCount >= 3")
' A new Word document starts with an empty paragraph: the title is paragraph 2; the count includes the cells of a table
Dim sT As String = TakeBstr(pWdParaText(hWd, 2))
LogIt "  para(2) = " & sT
CheckIt(InStr(sT, "Quarterly Report") > 0, "WdParaText(2) title")

Dim sWdFile As String = ExePath & "\ComVB6DLL_demo.docx"
If Len(Dir(sWdFile)) > 0 Then Kill sWdFile
Dim bWdPath As BSTR = ToB(sWdFile)
CheckIt(pWdSaveDocAs(hWd, bWdPath) = 1, "WdSaveDocAs")
CheckIt(pWdSessionClose(hWd, 0) = 1, "WdSessionClose")
CheckIt(Len(Dir(sWdFile)) > 0, "docx file exists")

' Open again, read, change, save
Dim hWd2 As Long = pWdSessionOpenFile(bWdPath)
CheckIt(hWd2 <> 0, "WdSessionOpenFile")
Dim nParas2 As Long = pWdParaCount(hWd2)
CheckIt(nParas2 >= 4, "reopen WdParaCount >= 4")
Dim sT2 As String = TakeBstr(pWdParaText(hWd2, 2))
CheckIt(InStr(sT2, "Quarterly Report") > 0, "reopen read title")
CheckIt(pWdParaAddStyle(hWd2, ToB("Closing line."), -1) = 1, "reopen append para")
CheckIt(pWdSaveDoc(hWd2) = 1, "reopen WdSaveDoc")
CheckIt(pWdSessionClose(hWd2, 0) = 1, "reopen WdSessionClose")

' The chart has its own session (the ChartData grid is the heaviest part, a crash stays apart)
' Note: in 32-bit Word the ChartData grid can crash (on the side of Office), 64-bit is tested
#ifdef TEST64
	Dim hWd3 As Long = pWdSessionNew()
	CheckIt(hWd3 <> 0, "WdSessionNew (chart)")
	CheckIt(pWdParaAddStyle(hWd3, ToB("Chart demo"), -1) = 1, "chart session para")
	CheckIt(pWdChartAdd(hWd3, 51, ToB("Q1|Q2|Q3"), ToB("Sales|10|20|30;Cost|5|8|6")) = 1, "WdChartAdd")
	Dim sWdChart As String = ExePath & "\ComVB6DLL_chart.docx"
	If Len(Dir(sWdChart)) > 0 Then Kill sWdChart
	Dim bWdChart As BSTR = ToB(sWdChart)
	CheckIt(pWdSaveDocAs(hWd3, bWdChart) = 1, "chart WdSaveDocAs")
	CheckIt(pWdSessionClose(hWd3, 0) = 1, "chart WdSessionClose")
	CheckIt(Len(Dir(sWdChart)) > 0, "chart docx exists")
#else
	LogIt "SKIP: WdChartAdd on 32-bit (Office ChartData grid instability)"
#endif

LogIt ""
If gFails = 0 Then
	LogIt "RESULT: ALL PASS"
Else
	LogIt "RESULT: " & gFails & " FAILURES"
End If
Close #gLog
