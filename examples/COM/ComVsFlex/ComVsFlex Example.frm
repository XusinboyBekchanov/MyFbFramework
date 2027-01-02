'#########################################################################################
'#  ComVsFlex Example.frm                                                                #
'#  This file is an example of MyFBFramework.                                            #
'#                                                                                       #
'#  VB6 "Project > Components" analog: ComControl1.ProgID = VSFlexGrid.VSFlexGrid        #
'#  (VideoSoft / ComponentOne VSFlexGrid). The control is hosted by the AtlAxWin         #
'#  pipeline of mff/ComControl.bi, its events arrive at ComControl1_Event.               #
'#                                                                                       #
'#  VB6 syntax: every member is reached through a typed wrapper generated once           #
'#  from the control's type library by mff/ComLateGen.bi (VSFlexVB6.bi here, run         #
'#  examples/COM/ComVB6/Generate Wrapper.bas to rebuild it):                             #
'#                                                                                       #
'#    VB6                                      FreeBASIC                                 #
'#    With VSFlexGrid1                         With grid                                 #
'#      .Rows = 10                              .Rows = 10                               #
'#      .Row = 1: .Col = 2: .Text = "x"        .Row = 1 : .Col = 2 : .Text = "x"         #
'#      .TextMatrix(1, 1) = "abc"               .TextMatrix(1, 1) = "abc"                #
'#      .Cell(flexcpBackColor,1,1,3,3) = vbYellow                                        #
'#                                          Cell(flexcpBackColor, 1, 1, 3, 3) = vbYellow # 
'#      .AddItem "a|b", 3                      .AddItem("a|b", 3)  (optional)            #
'#      .Select 1, 1, 3, 3                     .Select_(1, 1, 3, 3) (Select is a         #
'#                                              FreeBASIC keyword -> "_" suffix)         #
'#    End With                                End With                                   #
'#    Set node = .GetNode(1)                  Dim node As VSF_IVSFlexNode = _            #
'#                                              grid.GetNode(1)                          #
'#    Private Sub VSFlexGrid1_AfterEdit(...)  ComControl1_Event + Select Case +          #
'#                                              Args.ReadLng / Args.WriteBool            #
'#  flexcpText, flexSortStringAscending, ... are the type library enums emitted          #
'#  as Long constants; no .Put / .Get / .Invoke anywhere.                                #
'#                                                                                       #
'#  The buttons test properties (set -> read back, PASS/FAIL), the indexed and           #
'#  the Cell(flexcp...) properties, methods, the node (outline tree) API and the         #
'#  events. Events raised by the scripted tests are collected and dumped after           #
'#  the test; click / edit / scroll the grid yourself to watch them live.                #
'#  VSF_EventSignature("BeforeEdit") prints the VB6 declaration of an event.             #
'#                                                                                       #
'#  NOTE the bitness: the VSFlexGrid OCXs here are registered 32-bit only                #
'#  (vsflex7L.ocx / vsflex8*.ocx), so build this example with fbc32.exe.                 #
'#                                                                                       #
'#  NOTE DEP: the VSFlexGrid 7 Light and 8 U / N / DAO OCXs install their                #
'#  window procedure as an ATL code thunk on the heap. On x64 Windows DEP is             #
'#  mandatory for 32-bit processes (SetProcessDEPPolicy is refused, the linker           #
'#  flag --disable-nxcompat does not help either), so those builds die with a            #
'#  DEP violation inside their own creation - in any host, a 20-line AtlAxWin            #
'#  program included. VSFlexGrid8.VSFlexGridADO uses a newer ATL and hosts fine;         #
'#  it is the default here. The radio buttons still offer the other builds for           #
'#  machines where DEP is not enforced.                                                  #
'#  Unlicensed builds may show a copyright notice while the control is being             #
'#  created: click OK, the form continues afterwards (the creation call blocks           #
'#  until the notice is closed).                                                         #
'#########################################################################################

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
	#include once "mff/CheckBox.bi"
	#include once "mff/RadioButton.bi"
	#include once "mff/ComControl.bi"
	#include once "VSFlexVB6.bi"

	Using My.Sys.Forms

	'VB6 colour constants (OLE_COLOR = &H00BBGGRR)
	Const vbRed As Long = &HFF
	Const vbYellow As Long = &HFFFF
	Const vbBlue As Long = &HFF0000
	Const vbCyan As Long = &HFFFF00
	Const vbWhite As Long = &HFFFFFF

	Type Form1Type Extends Form
		Declare Sub Form_Show(ByRef Sender As Form)
		Declare Sub cmdProps_Click(ByRef Sender As Control)
		Declare Sub cmdIndex_Click(ByRef Sender As Control)
		Declare Sub cmdCell_Click(ByRef Sender As Control)
		Declare Sub cmdMethods_Click(ByRef Sender As Control)
		Declare Sub cmdNode_Click(ByRef Sender As Control)
		Declare Sub cmdEvents_Click(ByRef Sender As Control)
		Declare Sub cmdReset_Click(ByRef Sender As Control)
		Declare Sub cmdClear_Click(ByRef Sender As Control)
		Declare Sub chkCancel_Click(ByRef Sender As CheckBox)
		Declare Sub chkOwnerDraw_Click(ByRef Sender As CheckBox)
		Declare Sub optProgId_Click(ByRef Sender As RadioButton)
		Declare Sub ComControl1_Event(ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
		Declare Constructor

		Dim As RadioButton opt7
		Dim As RadioButton opt8U
		Dim As RadioButton opt8N
		Dim As RadioButton opt8ADO
		Dim As CommandButton cmdProps
		Dim As CommandButton cmdIndex
		Dim As CommandButton cmdCell
		Dim As CommandButton cmdMethods
		Dim As CommandButton cmdNode
		Dim As CommandButton cmdEvents
		Dim As CommandButton cmdReset
		Dim As CommandButton cmdClear
		Dim As CheckBox chkCancel
		Dim As CheckBox chkMouse
		Dim As CheckBox chkOwnerDraw
		Dim As TextBox txtLog
		Dim As ComControl ComControl1
	End Type

	Constructor Form1Type
		' Form1
		With This
			.Name = "Form1"
			.Text = "ComControl + VSFlexGrid: VB6 syntax properties & events"
			.Designer = @This
			.SetBounds 0, 0, 1180, 650
			.OnShow = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Form), @Form_Show)
		End With
		' opt7 / opt8U / opt8N / opt8ADO: which registered VSFlexGrid to host
		With opt7
			.Name = "opt7"
			.Caption = "VSFlexGrid 7"
			.SetBounds 12, 8, 100, 22
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As RadioButton), @optProgId_Click)
			.Parent = @This
		End With
		With opt8U
			.Name = "opt8U"
			.Caption = "VSFlexGrid 8 U"
			.SetBounds 115, 8, 110, 22
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As RadioButton), @optProgId_Click)
			.Parent = @This
		End With
		With opt8N
			.Name = "opt8N"
			.Caption = "VSFlexGrid 8 N"
			.SetBounds 228, 8, 110, 22
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As RadioButton), @optProgId_Click)
			.Parent = @This
		End With
		With opt8ADO
			.Name = "opt8ADO"
			.Caption = "VSFlexGrid 8 ADO"
			.SetBounds 341, 8, 120, 22
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As RadioButton), @optProgId_Click)
			.Parent = @This
		End With
		' cmdProps
		With cmdProps
			.Name = "cmdProps"
			.Text = "1. Grid properties"
			.TabIndex = 0
			.SetBounds 10, 486, 130, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdProps_Click)
			.Parent = @This
		End With
		' cmdIndex
		With cmdIndex
			.Name = "cmdIndex"
			.Text = "2. Indexed properties"
			.TabIndex = 1
			.SetBounds 145, 486, 140, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdIndex_Click)
			.Parent = @This
		End With
		' cmdCell
		With cmdCell
			.Name = "cmdCell"
			.Text = "3. Cell(flexcp...)"
			.TabIndex = 2
			.SetBounds 290, 486, 120, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdCell_Click)
			.Parent = @This
		End With
		' cmdMethods
		With cmdMethods
			.Name = "cmdMethods"
			.Text = "4. Methods"
			.TabIndex = 3
			.SetBounds 415, 486, 100, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdMethods_Click)
			.Parent = @This
		End With
		' cmdNode
		With cmdNode
			.Name = "cmdNode"
			.Text = "5. Nodes / outline"
			.TabIndex = 4
			.SetBounds 520, 486, 130, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdNode_Click)
			.Parent = @This
		End With
		' cmdEvents
		With cmdEvents
			.Name = "cmdEvents"
			.Text = "6. Events"
			.TabIndex = 5
			.SetBounds 655, 486, 90, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdEvents_Click)
			.Parent = @This
		End With
		' chkCancel
		With chkCancel
			.Name = "chkCancel"
			.Caption = "Cancel = True in edit events"
			.SetBounds 12, 526, 210, 22
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As CheckBox), @chkCancel_Click)
			.Parent = @This
		End With
		' chkMouse
		With chkMouse
			.Name = "chkMouse"
			.Caption = "Log mouse events"
			.SetBounds 225, 526, 130, 22
			.Designer = @This
			.Parent = @This
		End With
		' chkOwnerDraw
		With chkOwnerDraw
			.Name = "chkOwnerDraw"
			.Caption = "Owner draw (DrawCell event)"
			.SetBounds 360, 526, 210, 22
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As CheckBox), @chkOwnerDraw_Click)
			.Parent = @This
		End With
		' cmdReset
		With cmdReset
			.Name = "cmdReset"
			.Text = "Reset data"
			.TabIndex = 6
			.SetBounds 575, 524, 90, 26
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdReset_Click)
			.Parent = @This
		End With
		' cmdClear
		With cmdClear
			.Name = "cmdClear"
			.Text = "Clear log"
			.TabIndex = 7
			.SetBounds 655, 524, 90, 26
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdClear_Click)
			.Parent = @This
		End With
		' txtLog
		With txtLog
			.Name = "txtLog"
			.Text = ""
			.TabIndex = 8
			.SetBounds 752, 8, 412, 605
			.Multiline = True
			.ReadOnly = True
			.Designer = @This
			.Parent = @This
		End With
		' ComControl1
		With ComControl1
			.Name = "ComControl1"
			.ProgID = "VSFlexGrid8.VSFlexGridADO"
			.SetBounds 10, 36, 735, 444
			.Designer = @This
			.OnEvent = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs), @ComControl1_Event)
			.Parent = @This
		End With
		opt8ADO.Checked = True
	End Constructor

	Dim Shared fForm1 As Form1Type

	#ifndef _NOT_AUTORUN_FORMS_
		fForm1.Show
		App.Run
	#endif
'#End Region

' During the scripted tests the grid raises its events synchronously from inside
' our own COM calls. Writing to the TextBox there would re-enter the TextBox while
' VSFlexGrid is still on the stack, so those events are collected and dumped after
' the test instead.
Dim Shared bTesting As Boolean = False
Dim Shared evtCaptured As WStringList
Dim Shared bInited As Boolean = False
Dim Shared bReady As Boolean = False
'The log is a self-drawn TextBox that automation cannot read back: when the
'environment variable COM_EXAMPLE_LOG names a file, every log line is mirrored
'there as well (used by the automated self-test; unset for normal use)
Dim Shared sLogFile As UString
Dim Shared bLogInit As Boolean = False

' VB6: Set g = VSFlexGrid1.Object - hands the hosted control to its typed wrapper
Private Function VsGrid() As VSF_IVSFlexGrid
	Return ComControlWrap(VSF_IVSFlexGrid, fForm1.ComControl1)
End Function

Private Sub VsLog Overload (ByRef sLine As WString)
	If fForm1.txtLog.LinesCount > 500 Then fForm1.txtLog.Text = ""
	fForm1.txtLog.AddLine(sLine)
	If bLogInit = False Then
		bLogInit = True
		Dim sTemp As String = Environ("COM_EXAMPLE_LOG")
		sLogFile = sTemp
	End If
	If Len(sLogFile) > 0 Then
		Dim fNo As Long = FreeFile
		Open sLogFile For Append Encoding "utf-8" As #fNo
		Print #fNo, sLine
		Close #fNo
	End If
End Sub

Private Sub VsLog Overload (ByRef sLine As String)
	Dim wLine As UString = sLine
	VsLog(wLine)
End Sub

Private Sub BeginTest()
	bTesting = True
	evtCaptured.Clear
End Sub

Private Sub EndTest(ByRef caption As WString)
	bTesting = False
	Dim sLine As UString = caption & " -> " & Str(evtCaptured.Count) & " events raised by the test:"
	VsLog(sLine)
	For i As Long = 0 To evtCaptured.Count - 1
		sLine = "    " & evtCaptured.Item(i)
		VsLog(sLine)
	Next
End Sub

' set -> read back checks (PASS when the control returns what was set)
Private Sub VsCheck Overload (ByRef what As String, ByVal actual As Long, ByVal expect As Long)
	Dim sLine As UString = IIf(actual = expect, "PASS ", "FAIL ") & what & " = " & Str(actual)
	If actual <> expect Then sLine &= " (set " & Str(expect) & ")"
	VsLog(sLine)
End Sub

Private Sub VsCheck Overload (ByRef what As String, ByVal actual As Double, ByVal expect As Double)
	Dim sLine As UString = IIf(actual = expect, "PASS ", "FAIL ") & what & " = " & Str(actual)
	If actual <> expect Then sLine &= " (set " & Str(expect) & ")"
	VsLog(sLine)
End Sub

Private Sub VsCheck Overload (ByRef what As String, ByVal actual As Boolean, ByVal expect As Boolean)
	Dim sLine As UString = IIf(actual = expect, "PASS ", "FAIL ") & what & " = " & IIf(actual, "True", "False")
	If actual <> expect Then sLine &= " (set " & IIf(expect, "True", "False") & ")"
	VsLog(sLine)
End Sub

Private Sub VsCheck Overload (ByRef what As String, ByVal actual As String, ByRef expect As String)
	Dim sLine As UString = IIf(actual = expect, "PASS ", "FAIL ") & what & " = " & actual
	If actual <> expect Then sLine &= " (set " & expect & ")"
	VsLog(sLine)
End Sub

' set -> read back with a tolerance (twips are rounded to pixels, font sizes to
' what GDI can render)
Private Sub VsCheckNear(ByRef what As String, ByVal actual As Double, ByVal expect As Double, ByVal tol As Double)
	Dim sLine As UString = IIf(Abs(actual - expect) <= tol, "PASS ", "FAIL ") & what & " = " & Str(actual)
	If Abs(actual - expect) > tol Then sLine &= " (set " & Str(expect) & ")"
	VsLog(sLine)
End Sub

' values of the event arguments: "(1, 2, True[ByRef])" - [ByRef] marks a slot
' the handler can write (Cancel, KeyCode, ...)
Private Sub VsArgsText(ByRef Args As ComEventArgs, ByRef outText As UString)
	outText = "("
	For i As Long = 0 To Args.Count() - 1
		If i > 0 Then outText &= ", "
		Dim argView As ComVal = Args.ReadVal(i)
		outText &= Cast(String, argView)
		If Args.IsByRef(i) Then outText &= "[ByRef]"
	Next
	outText &= ")"
End Sub

' VB6:
'   With VSFlexGrid1
'     .Rows = 8: .Cols = 5: .FixedRows = 1: .FixedCols = 1
'     .FormatString = "|Name|Age|City|Score"
'     .TextMatrix(1, 1) = "Zhang San"
'     .Cell(flexcpBackColor, 2, 1, 2, 4) = vbLightYellow
'   End With
Private Sub VsInit()
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	Dim sLine As UString
	If grid.IsNothing Then
		sLine = fForm1.ComControl1.ProgID & " is not connected (the OCX must be registered for the exe bitness)"
		VsLog(sLine)
		Exit Sub
	End If
	With grid
		' the tests change these: every test starts from the same grid
		.FrozenRows = 0
		.FrozenCols = 0
		.SubtotalPosition = flexSTAbove
		.Rows = 8
		.Cols = 5
		.FixedRows = 1
		.FixedCols = 1
		.FormatString = "|Name|Age|City|Score"
		.ColWidth(0) = 420
		.ColWidth(1) = 1500
		.ColWidth(2) = 900
		.ColWidth(3) = 1300
		.ColWidth(4) = 1000
		For rowIdx As Long = 1 To 7
			.TextMatrix(rowIdx, 0) = rowIdx
			.TextMatrix(rowIdx, 2) = 20 + rowIdx
		Next
		.TextMatrix(1, 1) = "Zhang San"
		.TextMatrix(1, 3) = "Beijing"
		.TextMatrix(1, 4) = 95.5
		.TextMatrix(2, 1) = "Li Si"
		.TextMatrix(2, 3) = "Shanghai"
		.TextMatrix(2, 4) = 88
		.TextMatrix(3, 1) = "Wang Wu"
		.TextMatrix(3, 3) = "Guangzhou"
		.TextMatrix(3, 4) = 76.5
		.TextMatrix(4, 1) = "Zhao Liu"
		.TextMatrix(4, 3) = "Shenzhen"
		.TextMatrix(4, 4) = 91
		.TextMatrix(5, 1) = "Sun Qi"
		.TextMatrix(5, 3) = "Hangzhou"
		.TextMatrix(5, 4) = 69
		.TextMatrix(6, 1) = "Zhou Ba"
		.TextMatrix(6, 3) = "Chengdu"
		.TextMatrix(6, 4) = 84
		.TextMatrix(7, 1) = "Wu Jiu"
		.TextMatrix(7, 3) = "Nanjing"
		.TextMatrix(7, 4) = 80
		.BackColorBkg = &HF0F0F0
		.GridLines = flexGridFlat
		.SelectionMode = flexSelectionByRow
		.Editable = flexEDKbd
		.AllowUserResizing = flexResizeBoth
		.OutlineBar = flexOutlineBarNone
		.MergeCells = flexMergeNever
		.Cell(flexcpAlignment, 0, 0, 0, 4) = flexAlignCenterCenter
		.Cell(flexcpFontBold, 0, 0, 0, 4) = True
		.Cell(flexcpBackColor, 2, 1, 2, 4) = &HFFF8E1
		.Row = 1
		.Col = 1
	End With
	bInited = True
End Sub

Private Sub Form1Type.Form_Show(ByRef Sender As Form)
	If bInited Then Exit Sub
	Dim sLine As UString = "Hosting " & ComControl1.ProgID & " through ComControl - VB6 syntax through the VSF_IVSFlexGrid wrapper"
	VsLog(sLine)
	sLine = VSF_EventSignature("BeforeEdit")
	VsLog(sLine)
	VsInit()
	bReady = True
End Sub

' VB6 "Project > Components" at run time: a new ProgID rehosts the control.
' Checking a radio button in the constructor unchecks the first one, which also
' raises OnClick - those construction-time clicks are ignored until the form is up.
Private Sub Form1Type.optProgId_Click(ByRef Sender As RadioButton)
	If bReady = False Then Exit Sub
	Dim sProgId As UString
	Select Case LCase(Sender.Name)
	Case "opt7"
		sProgId = "VSFlexGrid.VSFlexGrid"
	Case "opt8u"
		sProgId = "VSFlexGrid8.VSFlexGridU"
	Case "opt8n"
		sProgId = "VSFlexGrid8.VSFlexGridN"
	Case Else
		sProgId = "VSFlexGrid8.VSFlexGridADO"
	End Select
	Dim sLine As UString
	If LCase(ComControl1.ProgID) = LCase(sProgId) Then Exit Sub
	ComControl1.ProgID = sProgId
	sLine = "--- ProgID changed to " & ComControl1.ProgID & " ---"
	VsLog(sLine)
	bInited = False
	VsInit()
End Sub

Private Sub Form1Type.chkCancel_Click(ByRef Sender As CheckBox)
	Dim sLine As UString = "BeforeEdit / StartEdit / ValidateEdit handlers set Cancel = True: " & IIf(Sender.Checked, "on", "off")
	VsLog(sLine)
End Sub

' VB6: .OwnerDraw = flexODContent -> DrawCell(hDC, Row, Col, l, t, r, b, Done)
Private Sub Form1Type.chkOwnerDraw_Click(ByRef Sender As CheckBox)
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	If grid.IsNothing Then Exit Sub
	grid.OwnerDraw = IIf(Sender.Checked, flexODContent, flexODNone)
	grid.Refresh()
	Dim sLine As UString = "OwnerDraw = " & Str(grid.OwnerDraw) & " (flexODContent = " & Str(flexODContent) & ", flexODNone = " & Str(flexODNone) & ")"
	VsLog(sLine)
End Sub

' 1. plain properties: typed setter + getter
Private Sub Form1Type.cmdProps_Click(ByRef Sender As Control)
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	If grid.IsNothing Then Exit Sub
	VsLog("--- 1. Grid properties: set -> read back ---")
	BeginTest()
	Dim sLine As UString
	With grid
		sLine = "Version = " & Str(.Version) & ", hWnd = 0x" & Hex(.hWnd) & ", TypeName = " & .TypeName
		VsLog(sLine)
		' structure
		.Rows = 40 : VsCheck("Rows", .Rows, 40)
		.Cols = 6 : VsCheck("Cols", .Cols, 6)
		.FixedRows = 2 : VsCheck("FixedRows", .FixedRows, 2)
		.FixedCols = 2 : VsCheck("FixedCols", .FixedCols, 2)
		.FrozenRows = 1 : VsCheck("FrozenRows", .FrozenRows, 1)
		.FrozenCols = 1 : VsCheck("FrozenCols", .FrozenCols, 1)
		.RowHeightMin = 220 : VsCheck("RowHeightMin", .RowHeightMin, 220)
		.RowHeightMax = 1600 : VsCheck("RowHeightMax", .RowHeightMax, 1600)
		.ColWidthMin = 100 : VsCheck("ColWidthMin", .ColWidthMin, 100)
		.ColWidthMax = 6000 : VsCheck("ColWidthMax", .ColWidthMax, 6000)
		' scrolling: TopRow / LeftCol are writable, the rest is read-only; the
		' first scrollable column is FixedCols + FrozenCols
		.TopRow = 5 : VsCheck("TopRow", .TopRow, 5)
		.LeftCol = .FixedCols + .FrozenCols : VsCheck("LeftCol", .LeftCol, .FixedCols + .FrozenCols)
		sLine = "BottomRow = " & Str(.BottomRow) & ", RightCol = " & Str(.RightCol) & ", ClientWidth = " & Str(.ClientWidth) & ", ClientHeight = " & Str(.ClientHeight)
		VsLog(sLine)
		' colours (OLE_COLOR)
		.BackColor = vbWhite : VsCheck("BackColor", .BackColor, vbWhite)
		.BackColorBkg = &HF0F0F0 : VsCheck("BackColorBkg", .BackColorBkg, &HF0F0F0)
		.BackColorFixed = &HD8E4F0 : VsCheck("BackColorFixed", .BackColorFixed, &HD8E4F0)
		.ForeColorFixed = &H204060 : VsCheck("ForeColorFixed", .ForeColorFixed, &H204060)
		.BackColorSel = &HFFE0C0 : VsCheck("BackColorSel", .BackColorSel, &HFFE0C0)
		.ForeColorSel = &H202020 : VsCheck("ForeColorSel", .ForeColorSel, &H202020)
		.BackColorAlternate = &HF6F8FC : VsCheck("BackColorAlternate", .BackColorAlternate, &HF6F8FC)
		.BackColorFrozen = &HEAF2E6 : VsCheck("BackColorFrozen", .BackColorFrozen, &HEAF2E6)
		.ForeColorFrozen = &H204020 : VsCheck("ForeColorFrozen", .ForeColorFrozen, &H204020)
		.GridColor = &HC0C0C0 : VsCheck("GridColor", .GridColor, &HC0C0C0)
		.GridColorFixed = &HA0A0A0 : VsCheck("GridColorFixed", .GridColorFixed, &HA0A0A0)
		.SheetBorder = &H808080 : VsCheck("SheetBorder", .SheetBorder, &H808080)
		.TreeColor = &H408040 : VsCheck("TreeColor", .TreeColor, &H408040)
		.FloodColor = &HFFC0C0 : VsCheck("FloodColor", .FloodColor, &HFFC0C0)
		' styles: the typelib enums are Long constants (flexGridInset, ...)
		.GridLines = flexGridInset : VsCheck("GridLines", .GridLines, flexGridInset)
		.GridLinesFixed = flexGridRaised : VsCheck("GridLinesFixed", .GridLinesFixed, flexGridRaised)
		.GridLineWidth = 2 : VsCheck("GridLineWidth", Cast(Long, .GridLineWidth), 2)
		.TextStyle = flexTextInsetLight : VsCheck("TextStyle", .TextStyle, flexTextInsetLight)
		.TextStyleFixed = flexTextRaised : VsCheck("TextStyleFixed", .TextStyleFixed, flexTextRaised)
		.FocusRect = flexFocusHeavy : VsCheck("FocusRect", .FocusRect, flexFocusHeavy)
		.HighLight = flexHighlightAlways : VsCheck("HighLight", .HighLight, flexHighlightAlways)
		.ScrollBars = flexScrollBarBoth : VsCheck("ScrollBars", .ScrollBars, flexScrollBarBoth)
		.SelectionMode = flexSelectionByRow : VsCheck("SelectionMode", .SelectionMode, flexSelectionByRow)
		.MergeCells = flexMergeRestrictRows : VsCheck("MergeCells", .MergeCells, flexMergeRestrictRows)
		.MergeCompare = flexMCNoCase : VsCheck("MergeCompare", .MergeCompare, flexMCNoCase)
		.AllowUserResizing = flexResizeColumns : VsCheck("AllowUserResizing", .AllowUserResizing, flexResizeColumns)
		.AllowUserFreezing = flexFreezeNone : VsCheck("AllowUserFreezing", .AllowUserFreezing, flexFreezeNone)
		.OutlineBar = flexOutlineBarNone : VsCheck("OutlineBar", .OutlineBar, flexOutlineBarNone)
		.ExplorerBar = flexExNone : VsCheck("ExplorerBar", .ExplorerBar, flexExNone)
		.TabBehavior = flexTabCells : VsCheck("TabBehavior", .TabBehavior, flexTabCells)
		.Editable = flexEDKbd : VsCheck("Editable", .Editable, flexEDKbd)
		sLine = "DataMode = " & Str(.DataMode) & " (flexDMFree = 0, the bound modes need a data source)"
		VsLog(sLine)
		.AutoSizeMode = flexAutoSizeColWidth : VsCheck("AutoSizeMode", .AutoSizeMode, flexAutoSizeColWidth)
		.SubtotalPosition = flexSTBelow : VsCheck("SubtotalPosition", .SubtotalPosition, flexSTBelow)
		.BorderStyle = flexBorderFlat : VsCheck("BorderStyle", .BorderStyle, flexBorderFlat)
		.Appearance = flex3D : VsCheck("Appearance", .Appearance, flex3D)
		.PictureType = flexPictureColor : VsCheck("PictureType", .PictureType, flexPictureColor)
		.ComboSearch = flexCmbSearchAll : VsCheck("ComboSearch", .ComboSearch, flexCmbSearchAll)
		.AutoSearch = flexSearchNone : VsCheck("AutoSearch", .AutoSearch, flexSearchNone)
		.Ellipsis = flexEllipsisEnd : VsCheck("Ellipsis", .Ellipsis, flexEllipsisEnd)
		' Boolean switches
		.ScrollTrack = True : VsCheck("ScrollTrack", .ScrollTrack, True)
		.AllowBigSelection = False : VsCheck("AllowBigSelection", .AllowBigSelection, False)
		.AllowSelection = True : VsCheck("AllowSelection", .AllowSelection, True)
		.WordWrap = False : VsCheck("WordWrap", .WordWrap, False)
		.ExtendLastCol = False : VsCheck("ExtendLastCol", .ExtendLastCol, False)
		.AutoResize = False : VsCheck("AutoResize", .AutoResize, False)
		.AutoSizeMouse = True : VsCheck("AutoSizeMouse", .AutoSizeMouse, True)
		.MultiTotals = False : VsCheck("MultiTotals", .MultiTotals, False)
		.Enabled = True : VsCheck("Enabled", .Enabled, True)
		.RightToLeft = False : VsCheck("RightToLeft", .RightToLeft, False)
		.PicturesOver = False : VsCheck("PicturesOver", .PicturesOver, False)
		.ScrollTips = False : VsCheck("ScrollTips", .ScrollTips, False)
		.ShowComboButton = flexSBFocus : VsCheck("ShowComboButton", .ShowComboButton, flexSBFocus)
		' Single / String
		.AutoSearchDelay = 1.5 : VsCheck("AutoSearchDelay", CDbl(.AutoSearchDelay), 1.5)
		.ClipSeparators = "|" & Chr(13)    ' column / row separators of the Clip property
		sLine = "ClipSeparators = """ & .ClipSeparators & """ (column |, row CR)"
		VsLog(sLine)
		.ClipSeparators = ""    ' default: Tab / CR
		' font (Single / Boolean / String): GDI rounds the point size to what it can render
		.FontName = "Segoe UI" : VsCheck("FontName", .FontName, "Segoe UI")
		.FontSize = 9.5 : VsCheckNear("FontSize", CDbl(.FontSize), 9.5, 0.25)
		.FontBold = True : VsCheck("FontBold", .FontBold, True)
		.FontItalic = True : VsCheck("FontItalic", .FontItalic, True)
		.FontUnderline = False : VsCheck("FontUnderline", .FontUnderline, False)
		.FontStrikethru = False : VsCheck("FontStrikethru", .FontStrikethru, False)
		.FontWidth = 0
		.FontBold = False
		.FontItalic = False
		' the current cell: Row / Col / Text and the Cell* properties
		.Row = 3 : VsCheck("Row", .Row, 3)
		.Col = 2 : VsCheck("Col", .Col, 2)
		.Text = "current cell" : VsCheck("Text", .Text, "current cell")
		.RowSel = 4 : .ColSel = 3
		sLine = "RowSel / ColSel = " & Str(.RowSel) & " / " & Str(.ColSel) & ", MouseRow / MouseCol = " & Str(.MouseRow) & " / " & Str(.MouseCol)
		VsLog(sLine)
		.Row = 3 : .Col = 2
		.CellBackColor = vbYellow : VsCheck("CellBackColor", .CellBackColor, vbYellow)
		.CellForeColor = vbBlue : VsCheck("CellForeColor", .CellForeColor, vbBlue)
		.CellAlignment = flexAlignRightCenter : VsCheck("CellAlignment", .CellAlignment, flexAlignRightCenter)
		.CellTextStyle = flexTextInset : VsCheck("CellTextStyle", .CellTextStyle, flexTextInset)
		.CellFontName = "Consolas" : VsCheck("CellFontName", .CellFontName, "Consolas")
		.CellFontSize = 11 : VsCheckNear("CellFontSize", CDbl(.CellFontSize), 11, 0.25)
		.CellFontBold = True : VsCheck("CellFontBold", .CellFontBold, True)
		.CellFontItalic = True : VsCheck("CellFontItalic", .CellFontItalic, True)
		.CellFontUnderline = True : VsCheck("CellFontUnderline", .CellFontUnderline, True)
		.CellFontStrikethru = False : VsCheck("CellFontStrikethru", .CellFontStrikethru, False)
		.CellChecked = flexChecked : VsCheck("CellChecked", .CellChecked, flexChecked)
		.CellFloodPercent = 50 : VsCheck("CellFloodPercent", Cast(Long, .CellFloodPercent), 50)
		.CellFloodColor = vbCyan : VsCheck("CellFloodColor", .CellFloodColor, vbCyan)
		.CellPictureAlignment = flexPicAlignCenterCenter : VsCheck("CellPictureAlignment", .CellPictureAlignment, flexPicAlignCenterCenter)
		.ComboList = "|One|Two|Three" : VsCheck("ComboList", .ComboList, "|One|Two|Three")
		sLine = "ComboCount = " & Str(.ComboCount) & ", ComboIndex = " & Str(.ComboIndex) & ", Value = " & Str(.Value)
		VsLog(sLine)
		.EditMask = "###" : VsCheck("EditMask", .EditMask, "###")
		.EditMask = ""
		.EditMaxLength = 20 : VsCheck("EditMaxLength", .EditMaxLength, 20)
		sLine = "EditSelStart / EditSelLength / EditSelText = " & Str(.EditSelStart) & " / " & Str(.EditSelLength) & " / " & .EditSelText & " (a cell is not being edited now), EditWindow = 0x" & Hex(.EditWindow)
		VsLog(sLine)
		sLine = "CellLeft / CellTop / CellWidth / CellHeight = " & Str(.CellLeft) & " / " & Str(.CellTop) & " / " & Str(.CellWidth) & " / " & Str(.CellHeight)
		VsLog(sLine)
		' object-valued properties come back as ComVal (StdFont / StdPicture)
		Dim fontVal As ComVal = .Font
		Dim picVal As ComVal = .Picture
		Dim wallVal As ComVal = .WallPaper
		sLine = "Font is " & fontVal.TypeName() & ", Picture is " & IIf(picVal.IsEmpty(), Str("empty"), picVal.TypeName()) & ", WallPaper is " & IIf(wallVal.IsEmpty(), "empty", "set")
		VsLog(sLine)
		.Redraw = flexRDNone
		sLine = "Redraw = " & Str(.Redraw) & " (flexRDNone = " & Str(flexRDNone) & ")"
		VsLog(sLine)
		.Redraw = flexRDDirect
	End With
	EndTest("Grid properties")
	VsInit()
End Sub

' 2. properties with an index: one index -> Property X(i), two -> ComLatePropRef
Private Sub Form1Type.cmdIndex_Click(ByRef Sender As Control)
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	If grid.IsNothing Then Exit Sub
	VsLog("--- 2. Indexed properties: RowHeight(r), ColWidth(c), TextMatrix(r, c), ... ---")
	BeginTest()
	Dim sLine As UString
	With grid
		.Rows = 10
		.Cols = 6
		.BackColor = vbWhite
		' VB6: .RowHeight(2) = 400 / .ColWidth(3) = 1600 (twips are rounded to
		' whole pixels, a pixel is 15 twips at 96 DPI)
		.RowHeight(2) = 400 : VsCheckNear("RowHeight(2)", CDbl(.RowHeight(2)), 400, 15)
		.ColWidth(3) = 1600 : VsCheckNear("ColWidth(3)", CDbl(.ColWidth(3)), 1600, 15)
		.ColAlignment(1) = flexAlignRightCenter : VsCheck("ColAlignment(1)", .ColAlignment(1), flexAlignRightCenter)
		.FixedAlignment(2) = flexAlignCenterCenter : VsCheck("FixedAlignment(2)", .FixedAlignment(2), flexAlignCenterCenter)
		.ColIndent(1) = 120 : VsCheck("ColIndent(1)", .ColIndent(1), 120)
		.ColFormat(4) = "#,##0.00" : VsCheck("ColFormat(4)", .ColFormat(4), "#,##0.00")
		.ColDataType(3) = flexDTString : VsCheck("ColDataType(3)", .ColDataType(3), flexDTString)
		.ColSort(1) = flexSortStringAscending : VsCheck("ColSort(1)", .ColSort(1), flexSortStringAscending)
		.ColComboList(1) = "|Apple|Banana|Orange" : VsCheck("ColComboList(1)", .ColComboList(1), "|Apple|Banana|Orange")
		.ColComboList(1) = ""
		.ColEditMask(2) = "##" : VsCheck("ColEditMask(2)", .ColEditMask(2), "##")
		.ColEditMask(2) = ""
		.ColKey(2) = "age" : VsCheck("ColKey(2)", .ColKey(2), "age")
		VsCheck("ColIndex(""age"")", .ColIndex("age"), 2)
		' Variant-valued: any value goes in, Cast() / TypeName() read it back
		.ColData(2) = 1234 : VsCheck("ColData(2)", Cast(Long, .ColData(2)), 1234)
		.ColData(3) = "meta"
		Dim dataVal As ComVal = .ColData(3)
		sLine = "ColData(3) = " & Cast(String, dataVal) & " (" & dataVal.TypeName() & ")"
		VsLog(sLine)
		.RowData(3) = "row meta" : VsCheck("RowData(3)", Cast(String, .RowData(3)), "row meta")
		.MergeRow(1) = True : VsCheck("MergeRow(1)", .MergeRow(1), True)
		.MergeCol(1) = True : VsCheck("MergeCol(1)", .MergeCol(1), True)
		.MergeRow(1) = False
		.MergeCol(1) = False
		.IsSelected(1) = True : VsCheck("IsSelected(1)", .IsSelected(1), True)
		.IsSelected(1) = False : VsCheck("IsSelected(1)", .IsSelected(1), False)
		.IsSubtotal(1) = True : VsCheck("IsSubtotal(1)", .IsSubtotal(1), True)
		.IsSubtotal(1) = False
		sLine = "IsCollapsed(2) after flexOutlineCollapsed = " & Str(.IsCollapsed(2)) & " (a plain row stays expanded, outline nodes are tested in 5)"
		VsLog(sLine)
		.RowHidden(1) = True : VsCheck("RowHidden(1)", .RowHidden(1), True)
		.RowHidden(1) = False
		' RowIsVisible / ColIsVisible: is it scrolled into view (a hidden one counts as visible)
		.Rows = 200 : .TopRow = 100
		VsCheck("RowIsVisible(1) after TopRow = 100", .RowIsVisible(1), False)
		.TopRow = 1
		VsCheck("RowIsVisible(1) after TopRow = 1", .RowIsVisible(1), True)
		.Rows = 10
		.ColHidden(5) = True : VsCheck("ColHidden(5)", .ColHidden(5), True)
		.ColHidden(5) = False
		.Cols = 100 : .LeftCol = 50
		VsCheck("ColIsVisible(1) after LeftCol = 50", .ColIsVisible(1), False)
		.LeftCol = 1
		VsCheck("ColIsVisible(1) after LeftCol = 1", .ColIsVisible(1), True)
		.Cols = 6
		.RowOutlineLevel(3) = 1 : VsCheck("RowOutlineLevel(3)", Cast(Long, .RowOutlineLevel(3)), 1)
		.RowOutlineLevel(3) = 0
		.RowStatus(1) = flexrsUpdated : VsCheck("RowStatus(1)", .RowStatus(1), flexrsUpdated)
		.RowStatus(1) = flexrsNew
		' write-only positions: the marker tells where the row / column went
		.TextMatrix(2, 1) = "MOVED"
		.RowPosition(2) = 4
		sLine = "RowPosition(2) = 4 -> FindRow(""MOVED"") = " & Str(.FindRow("MOVED"))
		VsLog(sLine)
		.ColPosition(2) = 4
		sLine = "ColPosition(2) = 4 (column key ""age"") -> ColIndex(""age"") = " & Str(.ColIndex("age"))
		VsLog(sLine)
		.ColPosition(.ColIndex("age")) = 2
		' two indexes: VB6 .TextMatrix(r, c) = "x" / v = .TextMatrix(r, c)
		.TextMatrix(3, 1) = "matrix" : VsCheck("TextMatrix(3, 1)", Cast(String, .TextMatrix(3, 1)), "matrix")
		.TextMatrix(3, 2) = 45 : VsCheck("TextMatrix(3, 2)", Cast(Long, .TextMatrix(3, 2)), 45)
		.TextMatrix(3, 3) = 2.5 : VsCheck("TextMatrix(3, 3)", Cast(Double, .TextMatrix(3, 3)), 2.5)
		.TextMatrix(3, 4) = True
		sLine = "TextMatrix(3, 4) = True stores the text """ & Cast(String, .TextMatrix(3, 4)) & """"
		VsLog(sLine)
		.TextMatrix(4, 4) = 12.75
		sLine = "ValueMatrix(4, 4) = " & Str(.ValueMatrix(4, 4)) & " (numeric value, read-only)"
		VsLog(sLine)
		' one flat index: row * Cols + col
		.TextArray(6) = "array" : VsCheck("TextArray(6)", .TextArray(6), "array")
		' optional index
		sLine = "ComboItem(1) = " & .ComboItem(1) & ", ComboData(1) = " & .ComboData(1)
		VsLog(sLine)
		' selection list
		.Select_(1, 1, 3, 2)
		sLine = "Select_(1, 1, 3, 2) -> SelectedRows = " & Str(.SelectedRows) & ", SelectedRow(0) = " & Str(.SelectedRow(0)) & ", IsSelected(2) = " & IIf(.IsSelected(2), "True", "False")
		VsLog(sLine)
		' geometry (twips)
		sLine = "RowPos(1) / ColPos(1) = " & Str(.RowPos(1)) & " / " & Str(.ColPos(1))
		VsLog(sLine)
	End With
	EndTest("Indexed properties")
	VsInit()
End Sub

' 3. the universal Cell(flexcpSetting, Row1, Col1, Row2, Col2) property
Private Sub Form1Type.cmdCell_Click(ByRef Sender As Control)
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	If grid.IsNothing Then Exit Sub
	VsLog("--- 3. Cell(flexcpSetting, Row1, Col1, Row2, Col2) ---")
	BeginTest()
	Dim sLine As UString
	With grid
		.Rows = 10
		.Cols = 6
		.BackColor = vbWhite
		' a range: the optional Row2 / Col2 close the rectangle
		.Cell(flexcpBackColor, 1, 1, 3, 3) = vbYellow
		VsCheck("Cell(flexcpBackColor, 2, 2)", Cast(Long, .Cell(flexcpBackColor, 2, 2)), vbYellow)
		VsCheck("Cell(flexcpBackColor, 1, 4) outside the range", Cast(Long, .Cell(flexcpBackColor, 1, 4)), 0)    ' 0 = transparent, the grid BackColor shows
		.Cell(flexcpForeColor, 1, 1, 3, 3) = vbRed : VsCheck("Cell(flexcpForeColor, 3, 3)", Cast(Long, .Cell(flexcpForeColor, 3, 3)), vbRed)
		.Cell(flexcpFontBold, 2, 1, 2, 4) = True : VsCheck("Cell(flexcpFontBold, 2, 3)", Cast(Boolean, .Cell(flexcpFontBold, 2, 3)), True)
		.Cell(flexcpFontSize, 3, 1) = 12 : VsCheck("Cell(flexcpFontSize, 3, 1)", Cast(Double, .Cell(flexcpFontSize, 3, 1)), 12)
		.Cell(flexcpFontName, 3, 1) = "Consolas" : VsCheck("Cell(flexcpFontName, 3, 1)", Cast(String, .Cell(flexcpFontName, 3, 1)), "Consolas")
		.Cell(flexcpFontItalic, 3, 2) = True : VsCheck("Cell(flexcpFontItalic, 3, 2)", Cast(Boolean, .Cell(flexcpFontItalic, 3, 2)), True)
		.Cell(flexcpFontUnderline, 3, 3) = True : VsCheck("Cell(flexcpFontUnderline, 3, 3)", Cast(Boolean, .Cell(flexcpFontUnderline, 3, 3)), True)
		.Cell(flexcpFontStrikethru, 3, 4) = True : VsCheck("Cell(flexcpFontStrikethru, 3, 4)", Cast(Boolean, .Cell(flexcpFontStrikethru, 3, 4)), True)
		.Cell(flexcpAlignment, 2, 1, 2, 4) = flexAlignRightCenter : VsCheck("Cell(flexcpAlignment, 2, 2)", Cast(Long, .Cell(flexcpAlignment, 2, 2)), flexAlignRightCenter)
		.Cell(flexcpTextStyle, 4, 1) = flexTextInset : VsCheck("Cell(flexcpTextStyle, 4, 1)", Cast(Long, .Cell(flexcpTextStyle, 4, 1)), flexTextInset)
		.Cell(flexcpChecked, 5, 1) = flexChecked : VsCheck("Cell(flexcpChecked, 5, 1)", Cast(Long, .Cell(flexcpChecked, 5, 1)), flexChecked)
		.Cell(flexcpFloodPercent, 6, 4) = 60 : VsCheck("Cell(flexcpFloodPercent, 6, 4)", Cast(Long, .Cell(flexcpFloodPercent, 6, 4)), 60)
		.Cell(flexcpFloodColor, 6, 4) = vbCyan : VsCheck("Cell(flexcpFloodColor, 6, 4)", Cast(Long, .Cell(flexcpFloodColor, 6, 4)), vbCyan)
		.Cell(flexcpPictureAlignment, 1, 1) = flexPicAlignCenterCenter : VsCheck("Cell(flexcpPictureAlignment, 1, 1)", Cast(Long, .Cell(flexcpPictureAlignment, 1, 1)), flexPicAlignCenterCenter)
		' text / data / value
		.Cell(flexcpText, 7, 1) = "written with Cell(flexcpText)"
		VsCheck("Cell(flexcpText, 7, 1)", Cast(String, .Cell(flexcpText, 7, 1)), "written with Cell(flexcpText)")
		VsCheck("TextMatrix(7, 1) reads the same", Cast(String, .TextMatrix(7, 1)), "written with Cell(flexcpText)")
		.Cell(flexcpData, 7, 2) = 777 : VsCheck("Cell(flexcpData, 7, 2)", Cast(Long, .Cell(flexcpData, 7, 2)), 777)
		.Cell(flexcpValue, 7, 3) = 3.25
		.Cell(flexcpCustomFormat, 7, 3) = "0.00"
		sLine = "Cell(flexcpValue, 7, 3) = 3.25 -> reads " & Str(Cast(Double, .Cell(flexcpValue, 7, 3))) & ", text """ & Cast(String, .Cell(flexcpText, 7, 3)) & """; flexcpCustomFormat reads " & Cast(String, .Cell(flexcpCustomFormat, 7, 3)) & " (whether a custom format is set)"
		VsLog(sLine)
		sLine = "Cell(flexcpTextDisplay, 7, 3) = " & Cast(String, .Cell(flexcpTextDisplay, 7, 3))
		VsLog(sLine)
		' read-only geometry (twips)
		sLine = "Cell(flexcpLeft / Top / Width / Height, 2, 2) = " & Str(Cast(Long, .Cell(flexcpLeft, 2, 2))) & " / " & Str(Cast(Long, .Cell(flexcpTop, 2, 2))) & " / " & Str(Cast(Long, .Cell(flexcpWidth, 2, 2))) & " / " & Str(Cast(Long, .Cell(flexcpHeight, 2, 2)))
		VsLog(sLine)
		' the wrapper always takes the setting and the row: FreeBASIC would parse
		' a single-argument f(x) = v as a comparison, so VB6's .Cell(flexcpText)
		' for the current cell becomes .Cell(flexcpText, .Row, .Col)
		.Row = 1 : .Col = 3
		sLine = "Cell(flexcpText, Row, Col) of the current cell = " & Cast(String, .Cell(flexcpText, .Row, .Col)) & ", Cell(flexcpAlignment, Row, Col) = " & Str(Cast(Long, .Cell(flexcpAlignment, .Row, .Col)))
		VsLog(sLine)
		.Cell(flexcpText, 1, 3) = "current cell rewritten"
		' flexcpRefresh repaints a range
		.Cell(flexcpRefresh, 1, 1, 3, 3) = True
	End With
	EndTest("Cell(flexcp...)")
	VsInit()
End Sub

' 4. methods with optional and ByRef arguments
Private Sub Form1Type.cmdMethods_Click(ByRef Sender As Control)
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	If grid.IsNothing Then Exit Sub
	VsLog("--- 4. Methods: AddItem, RemoveItem, Select, Sort, Aggregate, ... ---")
	BeginTest()
	Dim sLine As UString
	Dim selR1 As Long, selC1 As Long, selR2 As Long, selC2 As Long
	With grid
		Dim nRows As Long = .Rows
		' VB6: .AddItem vbTab & "Kiwi" & vbTab & "2" & vbTab & "Kunming", 3   (fields are tab
		' separated and start from column 0, the fixed one; the row is optional)
		.AddItem(Chr(9) & "Kiwi" & Chr(9) & "2" & Chr(9) & "Kunming", 3)
		VsCheck("AddItem(item, 3) -> Rows", .Rows, nRows + 1)
		VsCheck("TextMatrix(3, 1) after AddItem", Cast(String, .TextMatrix(3, 1)), "Kiwi")
		VsCheck("TextMatrix(3, 3) after AddItem", Cast(String, .TextMatrix(3, 3)), "Kunming")
		.AddItem(Chr(9) & "Peach" & Chr(9) & "3" & Chr(9) & "Fuzhou")            ' appended at the end
		VsCheck("AddItem(item) -> Rows", .Rows, nRows + 2)
		.RemoveItem(.Rows - 1)
		VsCheck("RemoveItem(Rows - 1) -> Rows", .Rows, nRows + 1)
		' selection + the ByRef out parameters of GetSelection
		.Select_(1, 1, 3, 2)
		.GetSelection(selR1, selC1, selR2, selC2)
		sLine = "Select_(1, 1, 3, 2) -> GetSelection = " & Str(selR1) & "," & Str(selC1) & " - " & Str(selR2) & "," & Str(selC2)
		VsLog(sLine)
		sLine = "Row / Col / RowSel / ColSel = " & Str(.Row) & " / " & Str(.Col) & " / " & Str(.RowSel) & " / " & Str(.ColSel)
		VsLog(sLine)
		' auto size: .AutoSize Col1, Col2
		.AutoSize(0, .Cols - 1)
		sLine = "AutoSize(0, Cols - 1) -> ColWidth(1) = " & Str(.ColWidth(1)) & ", RowHeight(1) = " & Str(.RowHeight(1))
		VsLog(sLine)
		' sort: VB6 .Row = 1: .RowSel = .Rows - 1: .Col = 1: .ColSel = 1: .Sort = flexSortStringAscending
		.Row = 1 : .RowSel = .Rows - 1 : .Col = 1 : .ColSel = 1
		.Sort = flexSortStringAscending
		sLine = "Sort = flexSortStringAscending on column 1 -> first data row = " & Cast(String, .TextMatrix(1, 1)) & ", last = " & Cast(String, .TextMatrix(.Rows - 1, 1))
		VsLog(sLine)
		.Row = 1 : .RowSel = .Rows - 1 : .Col = 2 : .ColSel = 2
		.Sort = flexSortNumericDescending
		sLine = "Sort = flexSortNumericDescending on column 2 -> first data row = " & Cast(String, .TextMatrix(1, 1)) & " (age " & Cast(String, .TextMatrix(1, 2)) & ")"
		VsLog(sLine)
		' aggregates over the Age column
		sLine = "Aggregate(Sum / Average / Max / Count, column 2) = " & Str(.Aggregate(flexSTSum, 1, 2, .Rows - 1, 2)) & " / " & Str(.Aggregate(flexSTAverage, 1, 2, .Rows - 1, 2)) & " / " & Str(.Aggregate(flexSTMax, 1, 2, .Rows - 1, 2)) & " / " & Str(.Aggregate(flexSTCount, 1, 2, .Rows - 1, 2))
		VsLog(sLine)
		' find: optional Row / Col / CaseSensitive / FullMatch (ComArg() = omitted); the
		' default column is the current one, so the column is named here
		sLine = "FindRow(""Zhang San"", , 1) = " & Str(.FindRow("Zhang San", ComArg(), 1)) & ", FindRow(""beijing"", ComArg(), 3, False) = " & Str(.FindRow("beijing", ComArg(), 3, False)) & " (case-insensitive)"
		VsLog(sLine)
		' merged cells + GetMergedRange (ByRef)
		Dim sTmp As String = Cast(String, .TextMatrix(4, 3))
		.TextMatrix(5, 3) = sTmp               ' equal neighbours merge in flexMergeFree
		.MergeCells = flexMergeFree
		.Refresh()
		.GetMergedRange(4, 3, selR1, selC1, selR2, selC2)
		sLine = "MergeCells = flexMergeFree, equal cells in column 3 -> GetMergedRange(4, 3) = " & Str(selR1) & "," & Str(selC1) & " - " & Str(selR2) & "," & Str(selC2)
		VsLog(sLine)
		.MergeCells = flexMergeNever
		' borders on the selection
		.Select_(1, 1, 2, 2)
		.CellBorder(vbBlue, 2, 2, 2, 2, 1, 1)
		sLine = "CellBorder(vbBlue, 2, 2, 2, 2, 1, 1) drawn around and inside Select_(1, 1, 2, 2)"
		VsLog(sLine)
		' scrolling
		.ShowCell(.Rows - 1, .Cols - 1)
		sLine = "ShowCell(Rows - 1, Cols - 1) -> TopRow = " & Str(.TopRow) & ", LeftCol = " & Str(.LeftCol)
		VsLog(sLine)
		' Clip: the selected range as delimited text
		.Row = 2 : .RowSel = 3 : .Col = 1 : .ColSel = 3
		Dim sClip As UString = .Clip
		sLine = "Clip of rows 2-3, columns 1-3 (| = column, CR = row separator): " & sClip
		VsLog(sLine)
		' Clear with the enum arguments (both optional)
		.Clear(flexClearText, flexClearScrollable)
		sLine = "Clear(flexClearText, flexClearScrollable) -> TextMatrix(1, 1) = """ & Cast(String, .TextMatrix(1, 1)) & """"
		VsLog(sLine)
		' SaveGrid / LoadGrid round trip
		Dim sTemp As String = Environ("TEMP")
		Dim sFile As UString = sTemp & "\ComVsFlex_test.grd"
		.TextMatrix(1, 1) = "saved"
		.SaveGrid(sFile, flexFileAll, True)
		.Clear()
		.LoadGrid(sFile, flexFileAll, True)
		Kill sFile
		sLine = "SaveGrid + Clear + LoadGrid round trip -> Rows = " & Str(.Rows) & ", Cols = " & Str(.Cols) & ", TextMatrix(1, 1) = " & Cast(String, .TextMatrix(1, 1))
		VsLog(sLine)
		.Refresh()
	End With
	EndTest("Methods")
	VsInit()
End Sub

' 5. the node (outline tree) API
Private Sub Form1Type.cmdNode_Click(ByRef Sender As Control)
	Dim grid As VSF_IVSFlexGrid = VsGrid()
	If grid.IsNothing Then Exit Sub
	VsLog("--- 5. Nodes: GetNode / AddNode / Expanded / Move ---")
	BeginTest()
	Dim sLine As UString
	With grid
		.Rows = 1                               ' drop the rows of the other tests with their outline levels
		.Rows = 6
		.Cols = 5
		.FixedRows = 1
		.FixedCols = 1
		.OutlineBar = flexOutlineBarComplete
		For rowIdx As Long = 1 To 5
			.TextMatrix(rowIdx, 1) = "item " & Str(rowIdx)
		Next
		' only a subtotal row is a node: GetNode of a plain row is Nothing
		' VB6: .IsSubtotal(1) = True: Set n = .GetNode(1): n.Text = "Fruits"
		'      Set c = n.AddNode(flexNTLastChild, "Apple", "kApple")
		.IsSubtotal(1) = True
		.RowOutlineLevel(1) = 0
		Dim fruitNode As VSF_IVSFlexNode = .GetNode(1)
		sLine = "GetNode(1): IsNothing = " & IIf(fruitNode.IsNothing, "True", "False") & ", TypeName = " & fruitNode.TypeName & ", Row = " & Str(fruitNode.Row)
		VsLog(sLine)
		fruitNode.Text = "Fruits"
		Dim appleNode As VSF_IVSFlexNode = fruitNode.AddNode(flexNTLastChild, "Apple", "kApple")
		Dim redNode As VSF_IVSFlexNode = appleNode.AddNode(flexNTLastChild, "Red Delicious", "kRed")
		Dim bananaNode As VSF_IVSFlexNode = fruitNode.AddNode(flexNTLastChild, "Banana", "kBanana")
		Dim drinkNode As VSF_IVSFlexNode = fruitNode.AddNode(flexNTLastSibling, "Drinks", "kDrinks")
		drinkNode.AddNode(flexNTLastChild, "Tea", "kTea")
		sLine = "Fruits: Text = " & fruitNode.Text & ", Level = " & Str(fruitNode.Level) & ", Children = " & Str(fruitNode.Children) & ", Row = " & Str(fruitNode.Row) & ", Key = " & fruitNode.Key
		VsLog(sLine)
		sLine = "Apple: Level = " & Str(appleNode.Level) & ", Children = " & Str(appleNode.Children) & ", Row = " & Str(appleNode.Row) & ", parent = " & appleNode.GetNode(flexNTParent).Text & ", next sibling = " & appleNode.GetNode(flexNTNextSibling).Text
		VsLog(sLine)
		sLine = "Rows = " & Str(.Rows) & " (AddNode inserted the child rows), GetNode(appleNode.Row).Text = " & .GetNode(appleNode.Row).Text & ", GetNodeRow(appleNode.Row, flexNTParent) = " & Str(.GetNodeRow(appleNode.Row, flexNTParent)) & " (the Fruits row)"
		VsLog(sLine)
		' collapse / expand (BeforeCollapse / AfterCollapse / ... events)
		fruitNode.Expanded = False : VsCheck("fruitNode.Expanded = False", fruitNode.Expanded, False)
		VsCheck("IsCollapsed(fruitNode.Row)", .IsCollapsed(fruitNode.Row), flexOutlineCollapsed)
		fruitNode.Expanded = True : VsCheck("fruitNode.Expanded = True", fruitNode.Expanded, True)
		' move inside the parent, sort the children, select, ensure visible
		sLine = "bananaNode.Move(flexNMUp) = " & IIf(bananaNode.Move(flexNMUp), "True", "False") & " -> first child of Fruits = " & fruitNode.GetNode(flexNTFirstChild).Text
		VsLog(sLine)
		fruitNode.Sort(flexSortStringAscending)
		sLine = "fruitNode.Sort(flexSortStringAscending) -> first child = " & fruitNode.GetNode(flexNTFirstChild).Text
		VsLog(sLine)
		redNode.Select_()
		sLine = "redNode.Select_() -> Row = " & Str(.Row) & ", Col = " & Str(.Col) & ", Text = " & .Text
		VsLog(sLine)
		redNode.EnsureVisible()
		sLine = "RowOutlineLevel(1 .. Rows - 1) ="
		For rowIdx As Long = 1 To .Rows - 1
			sLine &= " " & Str(.RowOutlineLevel(rowIdx))
		Next
		VsLog(sLine)
		.Outline(0)
		sLine = "Outline(0) -> IsCollapsed(Fruits) = " & Str(.IsCollapsed(fruitNode.Row)) & " (everything collapsed)"
		VsLog(sLine)
		.Outline(1)
		sLine = "Outline(1) -> IsCollapsed(Fruits) = " & Str(.IsCollapsed(fruitNode.Row)) & " (top level expanded again)"
		VsLog(sLine)
	End With
	EndTest("Nodes")
	VsInit()
End Sub

' 6. the event list with the VB6 declarations
Private Sub Form1Type.cmdEvents_Click(ByRef Sender As Control)
	Dim evtList As WStringList
	ComControl1.GetEventNames(evtList)
	Dim sLine As UString = "--- 6. Events of the hosted grid: " & Str(evtList.Count) & " (VB6 declarations) ---"
	VsLog(sLine)
	For i As Long = 0 To evtList.Count - 1
		Dim sKey As String = evtList.Item(i)
		sLine = "    " & VSF_EventSignature(sKey)
		VsLog(sLine)
	Next
	sLine = "Click, edit, scroll or resize the grid: the events are logged live with their arguments."
	VsLog(sLine)
End Sub

Private Sub Form1Type.cmdReset_Click(ByRef Sender As Control)
	VsLog("--- Reset ---")
	VsInit()
End Sub

Private Sub Form1Type.cmdClear_Click(ByRef Sender As Control)
	txtLog.Text = ""
End Sub

' VB6: Private Sub VSFlexGrid1_DrawCell(ByVal hDC As Long, ByVal Row As Long, ByVal Col As Long, _
'                                       ByVal Left As Long, ByVal Top As Long, _
'                                       ByVal Right As Long, ByVal Bottom As Long, Done As Boolean)
Private Sub VsDrawCell(ByRef Args As ComEventArgs)
	'Dim dcHandle As HDC = Args.ReadLng(0)
	'Dim drawRow As Long = Args.ReadLng(1)
	'Dim drawCol As Long = Args.ReadLng(2)
	'Dim drawRect As Rect
	'drawRect.Left = Args.ReadLng(3)
	'drawRect.Top = Args.ReadLng(4)
	'drawRect.Right = Args.ReadLng(5)
	'drawRect.Bottom = Args.ReadLng(6)
	'Dim grid As VSF_IVSFlexGrid = VsGrid()
	'Dim cellText As WString = Cast(String, grid.TextMatrix(drawRow, drawCol))
	'' banded rows, right aligned numbers
	'Dim brushNew As HBRUSH = CreateSolidBrush(IIf((drawRow Mod 2) = 0, &HFFEFE2, &HF0FAFF))
	'FillRect(dcHandle, @drawRect, brushNew)
	'DeleteObject(brushNew)
	'SetBkMode(dcHandle, TRANSPARENT)
	'SetTextColor(dcHandle, IIf(drawCol = 4, &H2828A0, &H1E1E1E))
	'Dim cellWide As WString * 512 = cellText
	'DrawTextW(dcHandle, cellWide, -1, @drawRect, Cast(UINT, DT_SINGLELINE Or DT_VCENTER Or DT_NOPREFIX Or DT_LEFT))
	'Args.WriteBool(7, True)         ' Done = True: the cell has been drawn
End Sub

' VB6: one Sub per event (VSFlexGrid1_BeforeEdit, VSFlexGrid1_KeyDown, ...).
' Here every event arrives with its name; Select Case picks the handler and
' Args.Read* / Args.Write* give the VB6 argument semantics (Cancel = True).
Private Sub Form1Type.ComControl1_Event(ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
	Dim evtLower As String = LCase(EventName)
	Dim sLine As UString
	Dim sArgs As UString
	VsArgsText(Args, sArgs)
	' Error(ErrorCode, ShowMsgBox): ShowMsgBox = False keeps a script running
	If evtLower = "error" Then
		Args.WriteBool(1, False)
		sLine = "Error event, ErrorCode = " & Str(Args.ReadLng(0)) & " (message box suppressed)"
		If bTesting Then evtCaptured.Add(sLine) Else VsLog(sLine)
		Exit Sub
	End If
	If bTesting Then
		sLine = EventName & sArgs
		evtCaptured.Add(sLine)
		Exit Sub
	End If
	'mouse moves are noisy: log them only when asked
	Select Case evtLower
	Case "mousemove", "beforemousedown"
		If chkMouse.Checked = False Then Exit Sub
	End Select

	Select Case evtLower
	Case "drawcell"
		If chkOwnerDraw.Checked Then VsDrawCell(Args)
		Exit Sub
	Case "beforeedit", "startedit", "validateedit"
		' BeforeEdit / StartEdit / ValidateEdit(Row, Col, Cancel)
		sLine = EventName & sArgs
		If chkCancel.Checked Then
			Args.WriteBool(2, True)
			sLine &= " -> Cancel = True"
		End If
	Case "keydown", "keyup", "keypress", "keydownedit", "keyupedit", "keypressedit"
		' KeyDown(KeyCode, Shift): KeyCode = 0 swallows the key
		sLine = EventName & sArgs
	Case "compare"
		' Compare(Row1, Row2, Cmp): only while .Sort = flexSortCustom
		Dim cmpGrid As VSF_IVSFlexGrid = VsGrid()
		Dim nameA As UString = Cast(String, cmpGrid.TextMatrix(Args.ReadLng(0), 1))
		Dim nameB As UString = Cast(String, cmpGrid.TextMatrix(Args.ReadLng(1), 1))
		Args.WriteInt(2, IIf(nameA < nameB, -1, IIf(nameA > nameB, 1, 0)))
		sLine = "Compare " & Str(Args.ReadLng(0)) & "/" & Str(Args.ReadLng(1)) & " -> Cmp = " & Str(Args.ReadInt(2))
	Case Else
		sLine = EventName & sArgs
	End Select
	VsLog(sLine)
End Sub
