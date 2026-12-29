'#################################################################################
'#  ComObjectEx Example.frm                                                       #
'#  This file is an example of MyFBFramework.                                     #
'#  Designer round-trip: open it in VisualFBEditor, the ComObjectEx component     #
'#  sits in the toolbox "Components" group; double-clicking it generates the      #
'#  OnEvent handler exactly like the code below.                                  #
'#                                                                                #
'#  VB6 "Project > References + WithEvents" analog: ProgID = SAPI.SpVoice,        #
'#  AutoConnect = True (the first member call creates the object and connects     #
'#  the default source (event) interface resolved through mff/tlb.bi), and every  #
'#  COM event arrives at ComObjectEx1_Event with its name and ComEventArgs.       #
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
	#include once "mff/ComObjectEx.bi"
	
	Using My.Sys.Forms
	
	Type Form1Type Extends Form
		Declare Sub cmdSpeak_Click(ByRef Sender As Control)
		Declare Sub ComObjectEx1_Event(ByRef Sender As ComObjectEx, ByRef EventName As String, ByRef Args As ComEventArgs)
		Declare Constructor
		
		Dim As CommandButton cmdSpeak
		Dim As TextBox txtLog
		Dim As ComObjectEx ComObjectEx1
	End Type
	
	Constructor Form1Type
		' Form1
		With This
			.Name = "Form1"
			.Text = "ComObjectEx: SAPI.SpVoice events"
			.Designer = @This
			.SetBounds 0, 0, 480, 320
		End With
		' cmdSpeak
		With cmdSpeak
			.Name = "cmdSpeak"
			.Text = "Speak"
			.TabIndex = 0
			.SetBounds 10, 10, 88, 28
			.Designer = @This
			.OnClick = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control), @cmdSpeak_Click)
			.Parent = @This
		End With
		' txtLog
		With txtLog
			.Name = "txtLog"
			.Text = ""
			.TabIndex = 1
			.SetBounds 10, 48, 440, 220
			.Multiline = True
			.Designer = @This
			.Parent = @This
		End With
		' ComObjectEx1
		With ComObjectEx1
			.Name = "ComObjectEx1"
			.ProgID = "SAPI.SpVoice"
			.AutoConnect = True
			.SetBounds 110, 14, 16, 16
			.Designer = @This
			.OnEvent = Cast(Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ComObjectEx, ByRef EventName As String, ByRef Args As ComEventArgs), @ComObjectEx1_Event)
			.Parent = @This
		End With
	End Constructor
	
	Dim Shared fForm1 As Form1Type
	
	#ifndef _NOT_AUTORUN_FORMS_
		fForm1.Show		
		App.Run
	#endif
'#End Region

Private Sub Form1Type.cmdSpeak_Click(ByRef Sender As Control)
	'VB6-style call: lazily creates the object (AutoConnect), invokes Speak
	'async (SVSFlagsAsync = 1); StartStream/EndStream then arrive via OnEvent
	fForm1.ComObjectEx1.Invoke("Speak", "Hello from MyFBFramework ComObjectEx.", 1)
End Sub

Private Sub Form1Type.ComObjectEx1_Event(ByRef Sender As ComObjectEx, ByRef EventName As String, ByRef Args As ComEventArgs)
	Dim sLine As String = Time & "  " & EventName & " (" & Args.Count() & " args)"
	fForm1.txtLog.AddLine(sLine)
End Sub
