'#################################################################################
'#  ComControl Example.frm                                                        #
'#  This file is an example of MyFBFramework.                                     #
'#  Designer round-trip: open it in VisualFBEditor, the ComControl control sits   #
'#  in the toolbox "Controls" group; double-clicking it generates the OnEvent     #
'#  handler exactly like the code below.                                          #
'#                                                                                #
'#  VB6 "Project > Components" analog: ProgID = WMPlayer.OCX - the AtlAxWin       #
'#  pipeline (atl.dll loaded dynamically) hosts the OCX as this control's         #
'#  window, the default source (event) interface is resolved through              #
'#  mff/tlb.bi and connected, and every COM event arrives at                      #
'#  ComControl1_Event with its name and ComEventArgs.                             #
'#  NOTE the bitness: the OCX must match the exe bitness (build 32-bit for        #
'#  32-bit players, 64-bit for 64-bit ones).                                      #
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
		Declare Sub cmdList_Click(ByRef Sender As Control)
		Declare Sub ComControl1_Event(ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
		Declare Constructor
		
		Dim As CommandButton cmdList
		Dim As TextBox txtLog
		Dim As ComControl ComControl1
	End Type
	
	Constructor Form1Type
		' Form1
		With This
			.Name = "Form1"
			.Text = "ComControl: WMPlayer.OCX host + events"
			.Designer = @This
			.SetBounds 0, 0, 560, 460
		End With
		' cmdList
		With cmdList
			.Name = "cmdList"
			.Text = "List events"
			.TabIndex = 0
			.SetBounds 10, 10, 88, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdList_Click)
			.Parent = @This
		End With
		' txtLog
		With txtLog
			.Name = "txtLog"
			.Text = ""
			.TabIndex = 1
			.SetBounds 110, 10, 430, 150
			.Multiline = True
			.Designer = @This
			.Parent = @This
		End With
		' ComControl1
		With ComControl1
			.Name = "ComControl1"
			.ProgID = "WMPlayer.OCX"
			.SetBounds 10, 168, 530, 250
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

Private Sub Form1Type.cmdList_Click(ByRef Sender As Control)
	'list the hosted control's event interface (resolved through tlb.bi)
	Dim evtList As WStringList
	fForm1.ComControl1.GetEventNames(evtList)
	fForm1.txtLog.AddLine(Time & "  events: " & evtList.Count)
	For i As Long = 0 To evtList.Count - 1
		fForm1.txtLog.AddLine("  " & i + 1 & ". " & evtList.Item(i))
	Next
End Sub

Private Sub Form1Type.ComControl1_Event(ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
	Dim sLine As String = Time & "  " & EventName & " (" & Args.Count() & " args)"
	fForm1.txtLog.AddLine(sLine)
End Sub
