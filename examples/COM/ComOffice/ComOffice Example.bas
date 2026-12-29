'####################################################################################
'#  ComOffice Example.bas - Excel / Word / other COM with the general API           #
'#                                                                                  #
'#  Uses only mff/com.bi (windows.bi + ole32/oleaut32 + IDispatch::Invoke):         #
'#  no Excel/Word type library, no mff64.dll, no MFF forms or controls,             #
'#  so a console program does not need mff/NoInterface.bi either.                   #
'#                                                                                  #
'#  Every COM component is used in the same way (as with CreateObject of VB6):      #
'#    Dim obj As ComObject = CreateObject("ProgID")                                 #
'#    obj.Put "Prop", value              write a property                           #
'#    obj.Get("Prop"[, index])           read a property -> ComVal (String/Double/  #
'#                                      Long/LongInt/Boolean/ComObject              #
'#    obj.Invoke("Method"[, args...])    call a method (with or without a result)   #
'#    obj.IsNull / obj.Release()         is empty / release (the destructor too)    #
'#    ComLastHResult()                   HRESULT of the last call (0 = success)     #
'#    ComLastError.hr / .description     error code and the text of the server      #
'#    ComInit() / ComUninit()            enter / leave COM (STA)                    #
'#                                                                                  #
'#  The example:                                                                    #
'#    1. Excel: new workbook -> scores -> formulas -> read the results -> .xlsx     #
'#    2. Word: new document -> title/text -> 3x2 table (with the results of Excel)  #
'#              -> .docx                                                            #
'#    3. Other COM: Scripting.FileSystemObject / Scripting.Dictionary /             #
'#                 WScript.Shell (part of Windows, no Office needed)                #
'#    4. Error handling and the order of release: Close/Quit -> Release -> ComUninit#
'#                                                                                  #
'#  Without Excel / Word their part prints SKIP and the rest runs as usual.         #
'#  To attach to a running Excel (instead of a new one):                            #
'#    Dim runningExcel As ComObject = ComGetObject("", "Excel.Application")         #
'#                                                                                  #
'#  Two other ways, closer to VBA (over the same layer):                            #
'#    mff/ComExcel.bi + mff/ComWord.bi: typed wrappers, xlApp.Workbooks.Add()       #
'#    ComChain of com.bi: xlApp["Workbooks"].Invoke("Add")["Sheets"][1]             #
'#  Examples: examples/COM/ComExcel, ComWord and ComVB6.                            #
'#                                                                                  #
'#  Compile (64-bit console program, in the root folder of the framework):          #
'#    "xxx\compiler\fbc64.exe"                                ^                     #
'#        "examples\ComOffice\ComOffice Example.bas" -s console -i     . ^          #
'#        -x "examples\ComOffice\ComOffice Example.exe"                             #
'#  Run: Microsoft Excel / Word must be installed; the output is next to the exe:   #
'#        ComOffice_demo.xlsx, ComOffice_demo.docx, ComOffice_out.txt               #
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

' Creation: CreateObject(ProgID); a failure is only logged, the program goes on
Function NewComObject(ByRef progId As String) As ComObject
	Dim newObj As ComObject = CreateObject(progId)
	If newObj.IsNull Then
		LogIt "SKIP: cannot create " & progId & " (not installed or not registered, hr=0x" & Hex(ComLastError.hr) & ")"
	End If
	Return newObj
End Function

' ---------------------------- Excel helpers ----------------------------
Sub SheetSet(ByRef sheetObj As ComObject, ByRef addrText As String, ByVal cellVal As ComArg)
	Dim cellObj As ComObject = sheetObj.Get("Range", addrText)
	cellObj.Put("Value", cellVal)
End Sub

Function SheetNumber(ByRef sheetObj As ComObject, ByRef addrText As String) As Double
	Dim cellObj As ComObject = sheetObj.Get("Range", addrText)
	Return Cast(Double, cellObj.Get("Value"))
End Function

' ---------------------------- Word helpers ----------------------------
' Add a line with a built-in style: wdStyleNormal=-1 / wdStyleHeading1=-2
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
' 1. Excel: write data and formulas, read the results, save as .xlsx
'    Returns the total of B6; avgOut gives the average for Word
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
	Dim xlSheet As ComObject = xlBook.Get("Sheets", 1)   ' an indexed property: Sheets(1)
	xlSheet.Put("Name", "Scores")

	SheetSet(xlSheet, "A1", "Name")
	SheetSet(xlSheet, "B1", "Language")
	SheetSet(xlSheet, "C1", "Math")
	Dim nameArr(1 To 4) As String = {"Alice", "Bob", "Carol", "David"}
	Dim chinArr(1 To 4) As Double = {88, 92, 75, 64}
	Dim mathArr(1 To 4) As Double = {79, 85, 90, 71}
	For rowIdx As Long = 1 To 4
		SheetSet(xlSheet, "A" & (rowIdx + 1), nameArr(rowIdx))
		SheetSet(xlSheet, "B" & (rowIdx + 1), chinArr(rowIdx))
		SheetSet(xlSheet, "C" & (rowIdx + 1), mathArr(rowIdx))
	Next

	' Bold headers + color: child objects come from Get too
	Dim hdrRng As ComObject = xlSheet.Get("Range", "A1:C1")
	Dim hdrFont As ComObject = hdrRng.Get("Font")
	hdrFont.Put("Bold", True)
	Dim hdrFill As ComObject = hdrRng.Get("Interior")
	hdrFill.Put("Color", RGB(200, 220, 255))   ' OLE color = &h00BBGGRR
	Dim colRng As ComObject = xlSheet.Get("Range", "A:A")
	colRng.Put("ColumnWidth", 12)

	' Write Formula, read Value for the result
	SheetSet(xlSheet, "A6", "Total")
	Dim sumRng As ComObject = xlSheet.Get("Range", "B6")
	sumRng.Put("Formula", "=SUM(B2:B5)")
	SheetSet(xlSheet, "A7", "Average")
	Dim avgRng As ComObject = xlSheet.Get("Range", "B7")
	avgRng.Put("Formula", "=AVERAGE(B2:B5)")
	Dim sumVal As Double = SheetNumber(xlSheet, "B6")
	avgOut = SheetNumber(xlSheet, "B7")
	LogIt "  Excel formulas read back: SUM=" & sumVal & "  AVERAGE=" & avgOut
	CheckIt(ComLastHResult() = 0 AndAlso sumVal = 319, "Excel formulas written + results read back")

	Dim sheetCount As Long = Cast(Long, xlSheets.Get("Count"))
	LogIt "  Worksheets = " & sheetCount

	xlBook.Invoke("SaveAs", xlsxPath, 51)   ' 51 = xlOpenXMLWorkbook (.xlsx)
	CheckIt(Len(Dir(xlsxPath)) > 0, "Excel SaveAs " & xlsxPath)
	xlBook.Invoke("Close", False)
	xlApp.Invoke("Quit")
	xlBook.Release()
	xlApp.Release()
	Return sumVal
End Function

' ===========================================================================
' 2. Word: a .docx report with a title and a table from the results of Excel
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

	DocAddLine(wdDoc, "Quarterly score report", -2)   ' wdStyleHeading1
	DocAddLine(wdDoc, "This report was made by FreeBASIC through COM automation.", -1)
	DocAddLine(wdDoc, "Data source: " & xlsxPath, -1)
	DocAddLine(wdDoc, "Language total " & Trim(Str(sumVal)) & ", average " & Trim(Str(avgVal)) & ".", -1)
	DocAddLine(wdDoc, "Details:", -1)

	' Collapse the last paragraph to its end: a valid place for the table
	Dim parasObj As ComObject = wdDoc.Get("Paragraphs")
	Dim paraCount As Long = Cast(Long, parasObj.Get("Count"))
	Dim lastPara As ComObject = parasObj.Get("Item", paraCount)
	Dim insRng As ComObject = lastPara.Get("Range")
	insRng.Invoke("Collapse", 0)   ' wdCollapseEnd

	Dim tblsObj As ComObject = wdDoc.Get("Tables")
	' An object argument is ComArg(object.Handle): goes to Word as VT_BYREF|VT_VARIANT
	tblsObj.Invoke("Add", ComArg(insRng.Handle), 3, 2)
	Dim tableCount As Long = Cast(Long, tblsObj.Get("Count"))
	If tableCount >= 1 Then
		Dim tblObj As ComObject = tblsObj.Get("Item", tableCount)
		Dim bordersObj As ComObject = tblObj.Get("Borders")
		bordersObj.Put("Enable", True)
		TableSet(tblObj, 1, 1, "Item")
		TableSet(tblObj, 1, 2, "Value")
		TableSet(tblObj, 2, 1, "Total")
		TableSet(tblObj, 2, 2, Trim(Str(sumVal)))
		TableSet(tblObj, 3, 1, "Average")
		TableSet(tblObj, 3, 2, Trim(Str(avgVal)))
	End If
	CheckIt(ComLastHResult() = 0 AndAlso tableCount >= 1, "Word paragraphs + built-in styles + 3x2 table")

	wdDoc.Invoke("SaveAs", docxPath)
	CheckIt(Len(Dir(docxPath)) > 0, "Word SaveAs " & docxPath)
	wdDoc.Invoke("Close", False)
	wdApp.Invoke("Quit")
	wdDoc.Release()
	wdApp.Release()
End Sub

' ===========================================================================
' 3. Other COM: another ProgID, the calls are the same
' ===========================================================================
Sub OtherComDemo(ByRef logPath As String, ByRef xlsxPath As String)
	' Scripting.FileSystemObject: method calls + a returned object + properties
	Dim fsoObj As ComObject = NewComObject("Scripting.FileSystemObject")
	If Not fsoObj.IsNull Then
		Dim logExists As Boolean = Cast(Boolean, fsoObj.Invoke("FileExists", logPath))
		CheckIt(logExists, "FSO.FileExists(log file)")
		Dim xlsxExists As Boolean = Cast(Boolean, fsoObj.Invoke("FileExists", xlsxPath))
		LogIt "  FSO: output file of Excel: " & IIf(xlsxExists, "exists", "does not exist (Excel may not be installed)")
		If xlsxExists Then
			' Invoke returns an object: GetFile -> File.Size
			Dim xlsxFile As ComObject = fsoObj.Invoke("GetFile", xlsxPath)
			Dim xlsxSize As LongInt = Cast(LongInt, xlsxFile.Get("Size"))
			LogIt "  FSO.GetFile(xlsx).Size = " & xlsxSize & " bytes"
		End If
		fsoObj.Release()
	End If

	' Scripting.Dictionary: Add / Count / the indexed property Item
	Dim dictObj As ComObject = NewComObject("Scripting.Dictionary")
	If Not dictObj.IsNull Then
		dictObj.Invoke("Add", "Excel", "xlsx")
		dictObj.Invoke("Add", "Word", "docx")
		Dim keyCount As Long = Cast(Long, dictObj.Get("Count"))
		Dim wordExt As String = Cast(String, dictObj.Get("Item", "Word"))
		CheckIt(ComLastHResult() = 0 AndAlso keyCount = 2 AndAlso wordExt = "docx", "Dictionary.Add / Count / Item")
		dictObj.Release()
	End If

	' WScript.Shell: a method with a string argument which returns a string
	Dim shellObj As ComObject = NewComObject("WScript.Shell")
	If Not shellObj.IsNull Then
		Dim userName As String = Cast(String, shellObj.Invoke("ExpandEnvironmentStrings", "%USERNAME%"))
		LogIt "  WScript.Shell: USERNAME = " & userName
		CheckIt(ComLastHResult() = 0 AndAlso Len(userName) > 0, "WScript.Shell.ExpandEnvironmentStrings")
		shellObj.Release()
	End If
End Sub

' ============================== Main program ==============================
ComInit()
gLog = FreeFile()
Open "ComOffice_out.txt" For Output As #gLog
LogIt "=== ComOffice Example (late-bound COM: Excel / Word / other COM) ==="

Dim xlsxPath As String = ExePath & "\ComOffice_demo.xlsx"
Dim docxPath As String = ExePath & "\ComOffice_demo.docx"
Dim logPath As String = CurDir & "\ComOffice_out.txt"
If Len(Dir(xlsxPath)) > 0 Then Kill xlsxPath
If Len(Dir(docxPath)) > 0 Then Kill docxPath

Dim avgVal As Double = 0
Dim sumVal As Double = ExcelDemo(xlsxPath, avgVal)
WordDemo(docxPath, sumVal, avgVal, xlsxPath)
OtherComDemo(logPath, xlsxPath)

LogIt "=== Done ==="
Close #gLog
ComUninit()
