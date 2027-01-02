'##################################################################################
'#  ComWord Example.bas - Word automation example (mff/ComWord.bi)                #
'#                                                                                #
'#  Works with Word in a syntax close to VB6 / VBA:                               #
'#    1. start Word, add a document                                               #
'#    2. paragraphs: title styles (wdStyleHeading1/Heading2/Normal), text, bold   #
'#    3. a 4x3 table: borders, back color of the header, the cells                #
'#    4. replace (Find.Execute / ReplaceAll) and check the result in the text     #
'#    5. read: the count and the text of the paragraphs (For Each)                #
'#    6. insert a chart (AddChart2 + the data grid of ChartData)                  #
'#    7. save as .docx, close                                                     #
'#    8. open again -> read -> change -> save                                     #
'#                                                                                #
'#  The general late-bound API            ->            this example:             #
'#    wdApp.Put("Visible", False)         ->  wdApp.Visible = False               #
'#    Dim d As ComObject = a.Get("Documents") -> Dim d As WordDocuments = a.Documents
'#    d.Invoke("Add")                     ->  a.Documents.Add()                   #
'#    para.Put("Style", -2)               ->  para.Style = wdStyleHeading1        #
'#    rng.Invoke("InsertAfter", s)        ->  para.Range.InsertAfter s            #
'#    tbl.Get("Cell", 1, 1).Get("Range") ->  tbl.Cell(1, 1).Range                 #
'#    ex.InvokeNamed("Execute", na())     ->  find.ReplaceAll(a, b) (by position) #
'#                                                                                #
'#  Wrappers: mff/ComLate.bi (general) + mff/ComWord.bi (Word)                    #
'#  + mff/ComExcel.bi (the data grid of ChartData is an Excel workbook).          #
'#  With blocks, calls without parentheses, IsNothing/TypeName work as in VBA.    #
'#  No Afx/WinFBX. Word must be installed (and Excel for the data of the chart).  #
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

' The text of a paragraph without the paragraph mark Chr(13)
Function CleanParaText(ByVal srcText As String) As String
	If Len(srcText) > 0 Then
		If Asc(srcText, Len(srcText)) = 13 Then Return Mid(srcText, 1, Len(srcText) - 1)
	End If
	Return srcText
End Function

' --- Add a paragraph with a built-in style at the end of the document (as in VBA) ---
' The text goes in with InsertAfter: para.Range has the paragraph mark, and Put("Text")
' without the mark would join the paragraph to the previous one
Sub ParaAddStyle(ByRef doc As WordDocument, ByRef sText As String, ByVal styleId As Long)
	' As in VBA: doc.Content.InsertParagraphAfter, then write the last paragraph.
	' The result of Paragraphs.Add is not used (it is not reliable with late binding).
	doc.Content.InsertParagraphAfter()
	Dim allParas As WordParagraphs = doc.Paragraphs
	Dim lastPara As WordParagraph = allParas.Item(allParas.Count)
	lastPara.Range.InsertAfter sText
	lastPara.Style = styleId
End Sub

' --- The Range of the last paragraph collapsed to its end (a valid place for a table/chart) ---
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
' 1. Start Word, add a document
' ---------------------------------------------------------------------------
Dim wdApp As WordApplication = CreateWordApplication()
CheckIt(Not wdApp.IsNothing, "CreateWordApplication / IsNothing")
If wdApp.IsNothing Then
	Close #gLog
	ComUninit()
	End 1
End If
LogIt "  TypeName(wdApp) = " & wdApp.TypeName

wdApp.DisplayAlerts = False   ' no message boxes during the automation
wdApp.Visible = False         ' True shows the Word window

Dim wdDoc As WordDocument = wdApp.Documents.Add()
CheckIt(Not wdDoc.IsNothing, "Documents.Add")

' ---------------------------------------------------------------------------
' 2. Paragraphs: titles + text + bold
' ---------------------------------------------------------------------------
ParaAddStyle(wdDoc, "Quarterly sales report", wdStyleHeading1)
ParaAddStyle(wdDoc, "1. Summary", wdStyleHeading2)
ParaAddStyle(wdDoc, "This report was made by MyFBFramework through COM automation.", wdStyleNormal)
ParaAddStyle(wdDoc, "2. Details", wdStyleHeading2)
ParaAddStyle(wdDoc, "The table shows the sales and the cost of every quarter.", wdStyleNormal)
ParaAddStyle(wdDoc, "Important: the growth was much higher in the second half of the year.", wdStyleNormal)

' Bold text: a With block sets Font.Bold of the last paragraph
Dim parasAll As WordParagraphs = wdDoc.Paragraphs
With parasAll.Item(parasAll.Count).Range
	.Font.Bold = True
End With
CheckIt(ComLastHResult() = 0, "Paragraphs + built-in styles + bold (With block)")

' ---------------------------------------------------------------------------
' 3. Table: 4x3, borders, back color of the header, the cells
' ---------------------------------------------------------------------------
ParaAddStyle(wdDoc, "Data:", wdStyleNormal)
Dim bodyRng As WordRange = LastParaEndRange(wdDoc)
Dim wdTables As WordTables = wdDoc.Tables
wdTables.Add bodyRng, 4, 3
Dim nTables As Long = wdTables.Count
LogIt "  Tables = " & nTables
CheckIt(nTables >= 1, "Tables.Add(4, 3)")
' Some versions of Word do not return the table from Tables.Add with late binding: Count / Item give it
Dim wdTbl As WordTable = wdTables.Item(nTables)
wdTbl.Borders.Enable = True

' The header row (back color): Cell(row, column) starts from 1
Dim hdrFill As Long = RGB(200, 220, 255)
Dim hdrTxt(1 To 3) As String = {"Quarter", "Sales", "Cost"}
For iCol As Long = 1 To 3
	With wdTbl.Cell(1, iCol).Range
		.Text = hdrTxt(iCol)
		.Shading.BackgroundPatternColor = hdrFill
	End With
Next

Dim qtrs(1 To 3) As String = {"Quarter 1", "Quarter 2", "Quarter 3"}
Dim sales(1 To 3) As Double = {120.5, 158.2, 201.8}
Dim costs(1 To 3) As Double = {80.1, 96.4, 118.9}
For iRow As Long = 2 To 4
	wdTbl.Cell(iRow, 1).Range.Text = qtrs(iRow - 1)
	wdTbl.Cell(iRow, 2).Range.Text = Str(sales(iRow - 1))
	wdTbl.Cell(iRow, 3).Range.Text = Str(costs(iRow - 1))
Next
CheckIt(ComLastHResult() = 0, "Table cells + back color of the header")

' ---------------------------------------------------------------------------
' 4. Replace - VBA: Find.Execute ..., Replace:=wdReplaceAll
'    IDispatch of Word does not resolve the argument names: the wrapper passes them by
'    position, and the text is read back to **check that it was really replaced**
' ---------------------------------------------------------------------------
Dim docFind As WordFind = wdDoc.Content.Find
docFind.ClearFormatting()
Dim replacedOk As Boolean = docFind.ReplaceAll("MyFBFramework", "MyFBFramework(MFF)")
Dim replacedText As String = wdDoc.Content.Text
CheckIt(replacedOk AndAlso InStr(replacedText, "MyFBFramework(MFF)") > 0, "Replace: MyFBFramework -> MyFBFramework(MFF)")

' ---------------------------------------------------------------------------
' 5. Read: the count and the text of the paragraphs (VBA For Each)
' ---------------------------------------------------------------------------
Dim prsRead As WordParagraphs = wdDoc.Paragraphs
Dim nParas As Long = prsRead.Count
LogIt "  Paragraphs = " & nParas
CheckIt(nParas >= 6, "Paragraphs >= 6")
Dim paraIdx As Long = 0
Dim paraIter As ComLateIterator = prsRead.GetIterator()
While paraIter.MoveNext()
	Dim onePara As WordParagraph = WordParagraph(paraIter.Value)
	paraIdx += 1
	LogIt "    [" & paraIdx & "] " & CleanParaText(Cast(String, onePara.Range.Text))
Wend
CheckIt(paraIdx = nParas, "For Each over the paragraphs = Count")

' ---------------------------------------------------------------------------
' 6. Insert a chart and fill it with ChartData
' ---------------------------------------------------------------------------
ParaAddStyle(wdDoc, "Trend:", wdStyleNormal)
Dim chRng As WordRange = LastParaEndRange(wdDoc)   ' the place: the paragraph collapsed to its end
Dim wdIsh As WordInlineShape = wdDoc.InlineShapes.AddChart2(-1, xlColumnClustered)
CheckIt(Not wdIsh.IsNothing, "InlineShapes.AddChart2(columns)")

Dim wdChart As WordChart = wdIsh.Chart
' The title goes before the data grid: ChartTitle is made at the first access after HasTitle
wdChart.HasTitle = True
wdChart.ChartTitle.Text = "Sales per quarter"
' ChartTitle of a chart in Word is not reliable to read back: HasTitle shows that it is on
CheckIt(Cast(Boolean, wdChart.HasTitle), "Chart title (HasTitle + ChartTitle.Text)")
Dim chartData As WordChartData = wdChart.ChartData
chartData.Activate()                                ' open the data grid (needs Excel)
Dim gridBook As ExcelWorkbook = chartData.Workbook
Dim gridSheet As ExcelWorksheet = gridBook.Sheets(1)

' The data grid is ListObject 1 (its name depends on the language of Office): resize to 4 rows, 3 columns
gridSheet.ListObjects.Item(1).Resize(gridSheet.Range("A1:C4"))
gridSheet.Range("B1").Value = "Sales"
gridSheet.Range("C1").Value = "Cost"
For i As Long = 1 To 3
	gridSheet.Range("A" & (i + 1)).Value = qtrs(i)
	gridSheet.Range("B" & (i + 1)).Value = sales(i)
	gridSheet.Range("C" & (i + 1)).Value = costs(i)
Next
' Close the data grid (the document has the data now): get its Application once, save and quit that Excel
Dim gridApp As ExcelApplication = chartData.GridApplication
gridApp.DisplayAlerts = False
gridBook.Save
gridApp.Quit
CheckIt(ComLastHResult() = 0, "ChartData filled with 3x2 values, grid closed")

' ---------------------------------------------------------------------------
' 7. Save as / close (Sub calls without parentheses)
' ---------------------------------------------------------------------------
Dim sFile As String = ExePath & "\ComWord_demo.docx"
If Len(Dir(sFile)) > 0 Then Kill sFile
wdDoc.SaveAs sFile                                  ' .docx is the default format
CheckIt(Len(Dir(sFile)) > 0, "SaveAs " & sFile)
wdDoc.Close False
wdApp.Quit
wdDoc.SetNothing()                                  ' VBA: Set doc = Nothing
CheckIt(wdDoc.IsNothing, "Set doc = Nothing / IsNothing")
LogIt "  Document closed, Word quit"

' ---------------------------------------------------------------------------
' 8. Open again -> read -> change -> save
' ---------------------------------------------------------------------------
Dim wdApp2 As WordApplication = CreateWordApplication()
wdApp2.Visible = False
wdApp2.DisplayAlerts = False
Dim wdDoc2 As WordDocument = wdApp2.Documents.Open(sFile)
CheckIt(Not wdDoc2.IsNothing, "Saved document opened again")

' Read: the title is paragraph 2 (a Word document always starts with an empty one)
Dim prs2 As WordParagraphs = wdDoc2.Paragraphs
LogIt "  Paragraphs after opening = " & prs2.Count
Dim sTitle As String = CleanParaText(Cast(String, prs2.Item(2).Range.Text))
LogIt "  Paragraph 2 (title) = " & sTitle
CheckIt(InStr(sTitle, "Quarterly sales report") > 0, "Title read back")
CheckIt(wdDoc2.Tables.Count >= 1, "Table is still there (Tables=" & wdDoc2.Tables.Count & ")")
CheckIt(wdDoc2.InlineShapes.Count >= 1, "Chart is still there (InlineShapes=" & wdDoc2.InlineShapes.Count & ")")

' Change: add the conclusion
ParaAddStyle(wdDoc2, "3. Conclusion", wdStyleHeading2)
ParaAddStyle(wdDoc2, "Checked: write, read, change and save work.", wdStyleNormal)
CheckIt(ComLastHResult() = 0, "Change: conclusion added")

' Save and quit
wdDoc2.Save
wdDoc2.Close False
wdApp2.Quit
CheckIt(Len(Dir(sFile)) > 0, "File exists after saving: " & sFile)

LogIt "=== Done (output file: " & sFile & ") ==="
Close #gLog
ComUninit()
