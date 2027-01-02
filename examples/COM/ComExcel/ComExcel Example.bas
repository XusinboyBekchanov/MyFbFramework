'###############################################################################
'#  ComExcel Example.bas - Excel automation example (mff/ComExcel.bi)          #
'#                                                                              #
'#  Works with Excel in a syntax close to VB6:                                 #
'#    1. start Excel, add a workbook, set the visibility                       #
'#    2. write headers/data, set bold, back color, number format, column width #
'#    3. write formulas (SUM/AVERAGE) and read the calculated results back     #
'#    4. add and rename worksheets, a formula over two sheets                  #
'#    5. put a chart (xlColumnClustered) on the report sheet and set its title #
'#    6. save as .xlsx, close                                                  #
'#    7. open the saved file again -> read -> change -> save                   #
'#    8. VB6 For Each ws In wb.Sheets: GetIterator / MoveNext / Value          #
'#                                                                              #
'#  The general late-bound API            ->  this example:                    #
'#    xlApp.Put("Visible", True)              ->  xlApp.Visible = True          #
'#    Dim b As ComObject = xlApp.Get("Workbooks") -> Dim b As ExcelWorkbooks = xlApp.Workbooks
'#    Dim c As ComObject = s.Get("Range", "A1")  ->  s.Range("A1")               #
'#    c.Put("Value", "Name")                  ->  s.Range("A1").Value = "Name" #
'#    Dim n As Double = c.Get("Value")         ->  Dim n As Double = s.Range("B6").Value
'#    b.Invoke("SaveAs", f, 51)                ->  xlBook.SaveAs(f, 51)           #
'#                                                                              #
'#  VBA forms shown: With blocks, calls without parentheses, named arguments   #
'#    (SaveAsNamed), For Each (_NewEnum/IEnumVARIANT), arr = rng.Value,        #
'#    Cells(row, column), Set a = b / Is / Set Nothing / TypeName.             #
'#                                                                              #
'#  Below is the late binding of com.bi (IDispatch::Invoke, no type library);  #
'#  the wrappers are in mff/ComLate.bi + mff/ComExcel.bi and can be extended.  #
'#  No Afx/WinFBX. Excel must be installed.                                    #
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
' 1. Start Excel, add a workbook
' ---------------------------------------------------------------------------
Dim xlApp As ExcelApplication = CreateExcelApplication()
CheckIt(Not xlApp.IsNothing, "CreateExcelApplication / VBA: If x Is Nothing")
If xlApp.IsNothing Then
	Close #gLog
	ComUninit()
	End 1
End If
LogIt "  TypeName(xlApp) = " & xlApp.TypeName   ' VBA: TypeName(x)

' VBA: Set a = b / If a Is b Then  (Operator Let copies the reference to the same object)
Dim xlAppCopy As ExcelApplication = xlApp
CheckIt(ComLateIs(xlApp, xlAppCopy), "VBA: Set a = b / a Is b")
xlAppCopy.SetNothing()                        ' VBA: Set a = Nothing

xlApp.DisplayAlerts = False   ' no message boxes during the automation
xlApp.Visible = True          ' True shows the Excel window

Dim xlBook As ExcelWorkbook = xlApp.Workbooks.Add()
CheckIt(xlBook.IsNull = False, "Workbooks.Add")

' ---------------------------------------------------------------------------
' 2. Write the score table to Sheet1: headers / data / format / formulas
' ---------------------------------------------------------------------------
Dim xlSheets As ExcelSheets = xlBook.Sheets
Dim xlS1 As ExcelWorksheet = xlBook.Sheets(1)   ' Sheets(1), an indexed property
xlS1.Name = "Scores"                              ' rename the worksheet

' Headers: Range / Cells for the place, a With block for the format, as in VBA
xlS1.Range("A1").Value = "Name"
xlS1.Range("A1:C1").Cells(1, 2).Value = "Language"   ' VBA: Range("A1:C1").Cells(1, 2)
xlS1.Range("C1").Value = "Math"
With xlS1.Range("A1:C1")                          ' VBA: With ... .Prop = ... End With
	.Font.Bold = True
	.Interior.Color = RGB(200, 220, 255)          ' OLE color = &h00BBGGRR
End With

' Data rows
Dim names(1 To 4) As WString * 8 = {"Alice", "Bob", "Carol", "David"}
Dim chin(1 To 4) As Double = {88, 92, 75, 64}
Dim math(1 To 4) As Double = {79, 85, 90, 71}
For i As Long = 1 To 4
	xlS1.Range("A" & (i + 1)).Value = names(i)
	xlS1.Range("B" & (i + 1)).Value = chin(i)
	xlS1.Range("C" & (i + 1)).Value = math(i)
Next

' VBA: arr = Range("A1:C5").Value  (a 2D array in one read, the ComVal elements convert themselves)
Dim cellData(Any, Any) As ComVal
Dim arrayOk As Boolean = xlS1.Range("A1:C5").ReadArray(cellData())
Dim arrayCells As Long = 0
If arrayOk Then
	arrayCells = (UBound(cellData, 1) - LBound(cellData, 1) + 1) * (UBound(cellData, 2) - LBound(cellData, 2) + 1)
	LogIt "  rng.Value array = " & arrayCells & " elements, (1,1) = " & Cast(String, cellData(1, 1))
End If
CheckIt(arrayOk AndAlso arrayCells >= 15, "VBA array read arr = rng.Value")

' Number format and column width
xlS1.Range("B2:C5").NumberFormat = "0.0"
xlS1.Range("A:A").ColumnWidth = 12
xlS1.Range("B:C").ColumnWidth = 10

' Formulas: total and average
xlS1.Range("A6").Value = "Total"
xlS1.Range("B6").Formula = "=SUM(B2:B5)"
xlS1.Range("C6").Formula = "=SUM(C2:C5)"
xlS1.Range("A7").Value = "Average"
xlS1.Range("B7").Formula = "=AVERAGE(B2:B5)"
xlS1.Range("B7").NumberFormat = "0.00"
xlS1.Range("C7").Formula = "=AVERAGE(C2:C5)"
xlS1.Range("C7").NumberFormat = "0.00"

' ---------------------------------------------------------------------------
' 3. Read the results of the formulas
' ---------------------------------------------------------------------------
Dim nSum As Double = xlS1.Range("B6").Value
Dim nAvg As Double = xlS1.Range("C7").Value
LogIt "  B6 total = " & nSum & "   C7 average = " & nAvg
CheckIt(nSum = 88 + 92 + 75 + 64, "Formula SUM(B2:B5) read back = 319")
CheckIt(nAvg > 81.2 AndAlso nAvg < 81.3, "Formula AVERAGE(C2:C5) read back = 81.25")

' ---------------------------------------------------------------------------
' 4. Add a worksheet + formulas over two sheets
' ---------------------------------------------------------------------------
Dim xlRep As ExcelWorksheet = xlSheets.Add()    ' inserted as the first one by default
xlRep.Name = "Report"
xlRep.Range("A1").Value = "Language average"
xlRep.Range("B1").Formula = "=Scores!B7"          ' reference to another sheet
xlRep.Range("A2").Value = "Math average"
xlRep.Range("B2").Formula = "=Scores!C7"
xlRep.Range("A:A").ColumnWidth = 14
Dim sheetCnt As Long = xlSheets.Count
LogIt "  Worksheets = " & sheetCnt
CheckIt(sheetCnt >= 2, "New worksheet [Report]")

' VB6: For Each ws In wb.Sheets. The collection can be a temporary, the iterator holds its own reference
Dim seenNames As String = ""
Dim sheetIter As ComLateIterator = xlBook.Sheets.GetIterator()
While sheetIter.MoveNext()
	Dim oneSheet As ExcelWorksheet = ExcelWorksheet(sheetIter.Value)
	Dim oneName As String = oneSheet.Name
	seenNames &= oneName & " "
Wend
LogIt "  For Each over the worksheets: " & seenNames
CheckIt(InStr(seenNames, "Scores") > 0 AndAlso InStr(seenNames, "Report") > 0, "For Each over the worksheets")

' ---------------------------------------------------------------------------
' 5. Insert a chart (source = Scores!A1:C5)
' ---------------------------------------------------------------------------
Dim repCo As ExcelChartObject = xlRep.ChartObjects.Add(240, 20, 360, 240)  ' Left, Top, Width, Height
Dim repChart As ExcelChart = repCo.Chart
repChart.SetSourceData(xlS1.Range("A1:C5"))    ' a wrapper is passed as an object argument
repChart.ChartType = 51                         ' 51 = xlColumnClustered
repChart.HasTitle = True
repChart.ChartTitle.Text = "Score comparison"
CheckIt(ComLastError.hr = 0, "Chart inserted (columns, title = Score comparison)")

' ---------------------------------------------------------------------------
' 6. Save as / close
' ---------------------------------------------------------------------------
Dim sFile As String = ExePath & "\ComExcel_demo.xlsx"
If Len(Dir(sFile)) > 0 Then Kill sFile
' VBA: wb.SaveAs Filename:=sFile, FileFormat:=51  (named arguments; positional ones when the server has no names)
' Sub calls without parentheses work as in VBA too
xlBook.SaveAsNamed sFile, 51                    ' 51 = xlOpenXMLWorkbook (.xlsx)
CheckIt(Len(Dir(sFile)) > 0, "SaveAs with named arguments " & sFile)
xlBook.Close False
xlApp.Quit
xlBook.SetNothing()                             ' VBA: Set wb = Nothing
CheckIt(xlBook.IsNothing, "Set wb = Nothing / IsNothing")
LogIt "  Workbook closed, Excel quit"

' ---------------------------------------------------------------------------
' 7. Open again -> read -> change -> save
' ---------------------------------------------------------------------------
Dim xlApp2 As ExcelApplication = CreateExcelApplication()
xlApp2.Visible = False
xlApp2.DisplayAlerts = False
Dim xlBook2 As ExcelWorkbook = xlApp2.Workbooks.Open(sFile)
CheckIt(Not xlBook2.IsNothing, "Saved file opened again")

' Read
Dim sh2 As ExcelWorksheet = xlBook2.Sheets("Scores")
Dim vA2 As ComVal = sh2.Range("A2").Value
LogIt "  A2 = " & Cast(String, vA2)
CheckIt(vA2.ToWString() = "Alice", "A2 read back = Alice")

' Change: add a row and a new worksheet
sh2.Range("A8").Value = "New student"
sh2.Range("B8").Value = 100
sh2.Range("C8").Value = 99
Dim xlNew As ExcelWorksheet = xlBook2.Sheets.Add()
xlNew.Name = "Changes"
xlNew.Range("A1").Value = "Changed at"
xlNew.Range("B1").Value = Time
CheckIt(xlNew.IsNull = False, "Change: row added + new worksheet [Changes]")

' Save and quit (Sub calls without parentheses)
xlBook2.Save
xlBook2.Close False
xlApp2.Quit
CheckIt(Len(Dir(sFile)) > 0, "File exists after saving: " & sFile)

LogIt "=== Done (output file: " & sFile & ") ==="
Close #gLog
ComUninit()

Sleep
