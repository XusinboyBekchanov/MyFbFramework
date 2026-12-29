'#################################################################################
'#  ComFlexCell Example.frm                                                       #
'#  This file is an example of MyFBFramework.                                     #
'#  Designer round-trip: open it in VisualFBEditor, the ComControl control sits   #
'#  in the toolbox "Controls" group; double-clicking it generates the OnEvent     #
'#  handler exactly like the code below.                                          #
'#                                                                                #
'#  VB6 "Project > Components" analog: ProgID = FlexCell.Grid (FlexCell.NET ATL   #
'#  grid). It is hosted by the AtlAxWin pipeline of ComControl; the default       #
'#  source (event) interface _IGridEvents is resolved through mff/tlb.bi and      #
'#  connected, so every grid event arrives at ComControl1_Event with its name     #
'#  and ComEventArgs. The buttons exercise grid properties, cell/column/row       #
'#  properties, methods and the 38 events of _IGridEvents.                        #
'#                                                                                #
'#  NOTE the bitness: FlexCell.Grid is registered 32-bit (WOW6432Node), so build  #
'#  this example with fbc32.exe (32-bit).                                         #
'#################################################################################

'#Region "Form"
	#if defined(__FB_MAIN__) AndAlso Not defined(__MAIN_FILE__)
		#define __MAIN_FILE__
		#ifdef __FB_WIN32__
			#cmdline "Form1.rc"
		#endif
		Const _MAIN_FILE_ = __FILE__
	#endif
	#include once "mff/Form.bi"
	#include once "mff/CommandButton.bi"
	#include once "mff/TextBox.bi"
	#include once "mff/ComControl.bi"

	Using My.Sys.Forms

	Type Form1Type Extends Form
		Declare Sub cmdProps_Click(ByRef Sender As Control)
		Declare Sub cmdCells_Click(ByRef Sender As Control)
		Declare Sub cmdMethods_Click(ByRef Sender As Control)
		Declare Sub cmdEvents_Click(ByRef Sender As Control)
		Declare Sub cmdClear_Click(ByRef Sender As Control)
		Declare Sub ComControl1_Event(ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
		Declare Constructor

		Dim As CommandButton cmdProps
		Dim As CommandButton cmdCells
		Dim As CommandButton cmdMethods
		Dim As CommandButton cmdEvents
		Dim As CommandButton cmdClear
		Dim As TextBox txtLog
		Dim As ComControl ComControl1
	End Type

	Constructor Form1Type
		' Form1
		With This
			.Name = "Form1"
			.Text = "ComControl: FlexCell.Grid properties & events"
			.Designer = @This
			.SetBounds 0, 0, 920, 600
		End With
		' cmdProps
		With cmdProps
			.Name = "cmdProps"
			.Text = "1. Grid properties"
			.TabIndex = 0
			.SetBounds 10, 420, 105, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdProps_Click)
			.Parent = @This
		End With
		' cmdCells
		With cmdCells
			.Name = "cmdCells"
			.Text = "2. Cell / Row / Col"
			.TabIndex = 1
			.SetBounds 125, 420, 110, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdCells_Click)
			.Parent = @This
		End With
		' cmdMethods
		With cmdMethods
			.Name = "cmdMethods"
			.Text = "3. Methods"
			.TabIndex = 2
			.SetBounds 245, 420, 100, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdMethods_Click)
			.Parent = @This
		End With
		' cmdEvents
		With cmdEvents
			.Name = "cmdEvents"
			.Text = "4. Event names"
			.TabIndex = 3
			.SetBounds 355, 420, 105, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdEvents_Click)
			.Parent = @This
		End With
		' cmdClear
		With cmdClear
			.Name = "cmdClear"
			.Text = "Clear log"
			.TabIndex = 4
			.SetBounds 470, 420, 90, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdClear_Click)
			.Parent = @This
		End With
		' txtLog
		With txtLog
			.Name = "txtLog"
			.Text = ""
			.TabIndex = 5
			.SetBounds 580, 10, 330, 570
			.Multiline = True
			.Designer = @This
			.Parent = @This
		End With
		' ComControl1
		With ComControl1
			.Name = "ComControl1"
			.ProgID = "FlexCell.Grid"
			.SetBounds 10, 10, 560, 400
			.Designer = @This
			.OnEvent = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs), @ComControl1_Event)
			.Parent = @This
		End With
	End Constructor

	Dim Shared fForm1 As Form1Type

	#ifndef _NOT_AUTORUN_FORMS_
		fForm1.Show
		App.Run
	#endif
'#End Region

' During scripted property/method tests the grid raises events synchronously from
' inside our own COM call. Writing to the TextBox there would re-enter the TextBox
' while FlexCell is still on the stack, so those events are collected here instead
' and dumped after the test finishes.
Dim Shared bTesting As Boolean = False
Dim Shared evtCaptured As WStringList

Private Sub FlexLog(ByRef sLine As WString)
	If fForm1.txtLog.LinesCount > 400 Then fForm1.txtLog.Text = ""
	fForm1.txtLog.AddLine(sLine)
End Sub

Private Sub BeginTest()
	bTesting = True
	evtCaptured.Clear
End Sub

Private Sub EndTest(ByRef caption As WString)
	bTesting = False
	Dim sLine As WString = caption & " -> captured " & Str(evtCaptured.Count) & " events:"
	FlexLog(sLine)
	Dim sEvt As WString
	For i As Long = 0 To evtCaptured.Count - 1
		sEvt = evtCaptured.Item(i)
		sLine = "  " & sEvt
		FlexLog(sLine)
	Next
End Sub

' Borrow the hosted IDispatch (takeOwnership = False): the ComControl owns it.
Private Function FlexGrid() As ComObject
	Dim o As ComObject
	o.Attach(fForm1.ComControl1.Handle2, False)
	Return o
End Function

Private Sub FlexCheckLong(ByRef o As ComObject, ByRef propName As String, ByVal expect As Long)
	Dim sLine As WString = propName & " = " & Str(CLng(o.Get(propName))) & " (set " & Str(expect) & ")"
	FlexLog(sLine)
End Sub

Private Sub Form1Type.cmdProps_Click(ByRef Sender As Control)
	Dim o As ComObject = FlexGrid()
	If o.Handle = NULL Then
		Dim sErr As WString = "FlexCell.Grid is not connected yet."
		FlexLog(sErr)
		Exit Sub
	End If
	Dim sLine As WString = "--- Grid properties ---"
	FlexLog(sLine)
	BeginTest()

	' Structure
	o.Put("Rows", 12) : FlexCheckLong(o, "Rows", 12)
	o.Put("Cols", 6) : FlexCheckLong(o, "Cols", 6)
	o.Put("FixedRows", 1) : FlexCheckLong(o, "FixedRows", 1)
	o.Put("FixedCols", 1) : FlexCheckLong(o, "FixedCols", 1)
	o.Put("DefaultRowHeight", 26) : FlexCheckLong(o, "DefaultRowHeight", 26)
	o.Put("TopRow", 0) : FlexCheckLong(o, "TopRow", 0)
	o.Put("LeftCol", 0) : FlexCheckLong(o, "LeftCol", 0)
	sLine = "BottomRow = " & Str(CLng(o.Get("BottomRow"))) & ", RightCol = " & Str(CLng(o.Get("RightCol")))
	FlexLog(sLine)
	sLine = "hWnd = " & Str(CLng(o.Get("hWnd"))) & ", PageCount = " & Str(CLng(o.Get("PageCount")))
	FlexLog(sLine)

	' Appearance (OLE_COLOR values: &H00BBGGRR)
	o.Put("BackColorBkg", &HF0F0F0) : FlexCheckLong(o, "BackColorBkg", &HF0F0F0)
	o.Put("BackColorFixed", &HD8E4F0) : FlexCheckLong(o, "BackColorFixed", &HD8E4F0)
	o.Put("BackColorSel", &H00E0FF) : FlexCheckLong(o, "BackColorSel", &H00E0FF)
	o.Put("GridColor", &HC0C0C0) : FlexCheckLong(o, "GridColor", &HC0C0C0)
	o.Put("BorderStyle", 1) : FlexCheckLong(o, "BorderStyle", 1)
	o.Put("CellBorderColor", &H808080) : FlexCheckLong(o, "CellBorderColor", &H808080)
	o.Put("ScrollBarColor", &HD0D0D0) : FlexCheckLong(o, "ScrollBarColor", &HD0D0D0)

	' Boolean switches
	o.Put("AutoRedraw", True) : sLine = "AutoRedraw = " & CBool(o.Get("AutoRedraw")) : FlexLog(sLine)
	o.Put("AllowUserResize", True) : sLine = "AllowUserResize = " & CBool(o.Get("AllowUserResize")) : FlexLog(sLine)
	o.Put("AllowUserSort", True) : sLine = "AllowUserSort = " & CBool(o.Get("AllowUserSort")) : FlexLog(sLine)
	o.Put("DisplayRowNumber", True) : sLine = "DisplayRowNumber = " & CBool(o.Get("DisplayRowNumber")) : FlexLog(sLine)
	o.Put("ExtendLastCol", True) : sLine = "ExtendLastCol = " & CBool(o.Get("ExtendLastCol")) : FlexLog(sLine)
	o.Put("HideGridLines", False) : sLine = "HideGridLines = " & CBool(o.Get("HideGridLines")) : FlexLog(sLine)
	o.Put("AllowFilter", True) : sLine = "AllowFilter = " & CBool(o.Get("AllowFilter")) : FlexLog(sLine)

	' Enum properties
	o.Put("SelectionMode", 2) : FlexCheckLong(o, "SelectionMode", 2)
	o.Put("ScrollBars", 3) : FlexCheckLong(o, "ScrollBars", 3)
	o.Put("FixedRowColStyle", 0) : FlexCheckLong(o, "FixedRowColStyle", 0)
	o.Put("DrawMode", 0) : FlexCheckLong(o, "DrawMode", 0)
	sLine = "Enabled = " & CBool(o.Get("Enabled")) & ", Locked = " & CBool(o.Get("Locked"))
	FlexLog(sLine)
	o.Invoke("Refresh")
	EndTest("Grid properties")
End Sub

Private Sub Form1Type.cmdCells_Click(ByRef Sender As Control)
	Dim o As ComObject = FlexGrid()
	If o.Handle = NULL Then
		Dim sErr As WString = "FlexCell.Grid is not connected yet."
		FlexLog(sErr)
		Exit Sub
	End If
	Dim sLine As WString = "--- Cell / Column / Row properties ---"
	FlexLog(sLine)
	BeginTest()

	' Header row
	Dim col As Long
	Dim sText As WString
	For col = 1 To 5
		Dim hc As ComObject = o.Invoke("Cell", 0, col)
		sText = "Column " & Str(col)
		hc.Put("Text", sText)
		hc.Put("FontBold", True)
		hc.Put("BackColor", &HD8E4F0)
		hc.Put("Alignment", 10) ' CenterCenter
	Next
	Dim hc1 As ComObject = o.Invoke("Cell", 0, 1)
	sLine = "Cell(0,1).Text = " & hc1.Get("Text") & ", FontBold = " & CBool(hc1.Get("FontBold"))
	FlexLog(sLine)

	' Data cells: text / numeric / colors / font / alignment / tag / comment
	Dim c As ComObject = o.Invoke("Cell", 1, 1)
	c.Put("Text", "Zhang San")
	c.Put("BackColor", &HFFFFE0)
	c.Put("ForeColor", &H000080)
	c.Put("FontName", "Segoe UI")
	c.Put("FontSize", 10)
	c.Put("Alignment", 6) ' LeftCenter
	c.Put("WrapText", True)
	c.Put("Tag", "row-1-col-1")
	c.Put("Comment", "Editable customer name")
	sLine = "Cell(1,1): Text=" & c.Get("Text") & ", Row=" & Str(CLng(c.Get("Row"))) & ", Col=" & Str(CLng(c.Get("Col")))
	FlexLog(sLine)
	sLine = "  BackColor=" & Str(CLng(c.Get("BackColor"))) & ", ForeColor=" & Str(CLng(c.Get("ForeColor"))) & ", FontSize=" & Str(CLng(c.Get("FontSize")))
	FlexLog(sLine)
	Dim sFontName As WString = c.Get("FontName")
	sLine = "  FontName=" & sFontName & ", FontBold=" & CBool(c.Get("FontBold"))
	FlexLog(sLine)
	sLine = "  Alignment=" & Str(CLng(c.Get("Alignment"))) & ", WrapText=" & CBool(c.Get("WrapText"))
	FlexLog(sLine)
	Dim sTag As WString = c.Get("Tag")
	Dim sComment As WString = c.Get("Comment")
	sLine = "  Tag=" & sTag & ", Comment=" & sComment
	FlexLog(sLine)

	Dim cNum As ComObject = o.Invoke("Cell", 1, 2)
	cNum.Put("CellType", 0) ' cteTextBox
	cNum.Put("Text", "1234.56")
	Dim dNum As Double = cNum.Get("DoubleValue")
	sLine = "Cell(1,2): CellType=" & Str(CLng(cNum.Get("CellType"))) & ", DoubleValue=" & Str(dNum)
	FlexLog(sLine)

	Dim cLock As ComObject = o.Invoke("Cell", 2, 1)
	cLock.Put("Text", "Locked cell")
	cLock.Put("Locked", True)
	sLine = "Cell(2,1): Locked=" & CBool(cLock.Get("Locked")) & ", Printable=" & CBool(cLock.Get("Printable"))
	FlexLog(sLine)

	' Column and row objects
	Dim clm As ComObject = o.Invoke("Column", 1)
	clm.Put("Width", 140)
	sLine = "Column(1).Width = " & Str(CLng(clm.Get("Width")))
	FlexLog(sLine)
	o.Put("RowHeight", 2, 32)
	sLine = "RowHeight(2) = " & Str(CLng(o.Get("RowHeight", 2)))
	FlexLog(sLine)

	' Range, ActiveCell and mouse position
	Dim rng As ComObject = o.Invoke("Range", 1, 1, 3, 2)
	sLine = "Range(1,1,3,2): First=(" & Str(CLng(rng.Get("FirstRow"))) & "," & Str(CLng(rng.Get("FirstCol"))) & ")"
	FlexLog(sLine)
	sLine = "  Last=(" & Str(CLng(rng.Get("LastRow"))) & "," & Str(CLng(rng.Get("LastCol"))) & ")"
	FlexLog(sLine)
	Dim cSel As ComObject = o.Invoke("Cell", 2, 2)
	cSel.Invoke("Select")
	Dim active As ComObject = o.Get("ActiveCell")
	sLine = "ActiveCell = (" & Str(CLng(active.Get("Row"))) & "," & Str(CLng(active.Get("Col"))) & ")"
	FlexLog(sLine)
	Dim nMouseRow As Long = CLng(o.Get("MouseRow"))
	Dim nMouseCol As Long = CLng(o.Get("MouseCol"))
	sLine = "MouseRow = " & Str(nMouseRow) & ", MouseCol = " & Str(nMouseCol)
	FlexLog(sLine)
	o.Invoke("Refresh")
	EndTest("Cell / Row / Col properties")
End Sub

Private Sub Form1Type.cmdMethods_Click(ByRef Sender As Control)
	Dim o As ComObject = FlexGrid()
	If o.Handle = NULL Then
		Dim sErr As WString = "FlexCell.Grid is not connected yet."
		FlexLog(sErr)
		Exit Sub
	End If
	Dim sLine As WString = "--- Methods ---"
	FlexLog(sLine)
	BeginTest()

	o.Invoke("NewFile")
	sLine = "NewFile -> Rows=" & Str(CLng(o.Get("Rows"))) & ", Cols=" & Str(CLng(o.Get("Cols")))
	FlexLog(sLine)

	o.Invoke("InsertRows", 2, 3)
	sLine = "InsertRows(2,3) -> Rows=" & Str(CLng(o.Get("Rows")))
	FlexLog(sLine)
	o.Invoke("InsertCols", 2, 2)
	sLine = "InsertCols(2,2) -> Cols=" & Str(CLng(o.Get("Cols")))
	FlexLog(sLine)

	Dim c1 As ComObject = o.Invoke("Cell", 1, 1)
	Dim c2 As ComObject = o.Invoke("Cell", 2, 1)
	Dim c3 As ComObject = o.Invoke("Cell", 3, 1)
	Dim c4 As ComObject = o.Invoke("Cell", 1, 2)
	Dim c5 As ComObject = o.Invoke("Cell", 2, 2)
	Dim c6 As ComObject = o.Invoke("Cell", 3, 2)
	c1.Put("Text", "Apple")
	c2.Put("Text", "Orange")
	c3.Put("Text", "Banana")
	c4.Put("Text", "30")
	c5.Put("Text", "10")
	c6.Put("Text", "20")
	o.Invoke("Sort", 0, 1) ' sort ascending by column 1
	sLine = "Sort -> Cell(1,1)=" & c1.Get("Text")
	FlexLog(sLine)
	Dim sErrMsg As WString = o.Get("LastErrorMessage")
	sLine = "LastErrorMessage=" & sErrMsg
	FlexLog(sLine)

	Dim sXml As String = o.Invoke("ExportToXMLString")
	sLine = "ExportToXMLString len=" & Str(Len(sXml))
	FlexLog(sLine)
	o.Invoke("Refresh")
	EndTest("Methods")
End Sub

Private Sub Form1Type.cmdEvents_Click(ByRef Sender As Control)
	Dim evtList As WStringList
	fForm1.ComControl1.GetEventNames(evtList)
	Dim sLine As WString = "--- _IGridEvents (" & Str(evtList.Count) & " events) ---"
	FlexLog(sLine)
	Dim sName As WString
	For i As Long = 0 To evtList.Count - 1
		sName = evtList.Item(i)
		sLine = "  " & Str(i + 1) & ". " & sName
		FlexLog(sLine)
	Next
	sLine = "Click / edit / scroll / resize the grid to see live events with arguments."
	FlexLog(sLine)
End Sub

Private Sub Form1Type.cmdClear_Click(ByRef Sender As Control)
	fForm1.txtLog.Text = ""
End Sub

Private Sub Form1Type.ComControl1_Event(ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
	' MouseMove/MouseHover fire on every pixel; skip them so the log stays readable
	Dim sEvLower As String = LCase(EventName)
	If (sEvLower = "mousemove") OrElse (sEvLower = "mousehover") Then Exit Sub

	Dim sEvt As WString = EventName
	Dim sCount As WString = Str(Args.Count())
	If bTesting Then
		Dim sCap As WString = sEvt & " (" & sCount & ")"
		evtCaptured.Add(sCap)
		Exit Sub
	End If

	Dim sArgs As WString = ""
	Dim sVal As WString
	For i As Long = 0 To Args.Count() - 1
		sVal = Args.At(i)
		If i > 0 Then sArgs &= ", "
		sArgs &= sVal
	Next
	Dim sLine As WString = Time & "  " & sEvt & " (" & sCount & "): " & sArgs
	FlexLog(sLine)
End Sub
