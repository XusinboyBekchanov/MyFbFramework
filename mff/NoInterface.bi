'################################################################################
'#  NoInterface.bi
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                     #
'#   Version: 1.0.0                                                             #
'################################################################################
'Avoid using another Msgbox in SimpleVariantPlus.bi
'Function MsgBox cdecl Overload (ByVal Msg As LPCWSTR, ByVal Flags As Long = MB_ICONINFORMATION) As Long'

#define APP_TITLE "Visual FB Editor"
#include once "UString.bi"
Private Enum MessageType
	mtInfo
	mtWarning
	mtQuestion
	mtError
	mtOther 
End Enum

Private Enum ButtonsTypes
	btNone
	btOK
	btYesNo
	btYesNoCancel
	btOkCancel
End Enum

Private Enum MessageResult
	mrAbort
	mrCancel
	mrIgnore
	mrNo
	mrOK
	mrRetry
	mrYes
End Enum

Enum FileEncodings
	PlainText
	Utf8
	Utf8BOM
	Utf16BOM
	Utf32BOM
End Enum

Enum NewLineTypes
	WindowsCRLF
	LinuxLF
	MacOSCR
End Enum
Declare Function MsgBox Alias "MsgBox" (ByRef MsgStr As WString, ByRef Caption As WString = "", MsgType As MessageType = MessageType.mtInfo, ButtonsType As ButtonsTypes = ButtonsTypes.btOK) As MessageResult
Namespace Debug
	Declare Sub Print Overload(ByRef Msg As String, bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
	Declare Sub Print(ByVal MSG As Integer, ByVal Msg1 As Integer = -1, ByVal Msg2 As Integer = -1, ByVal Msg3 As Integer = -1, ByVal Msg4 As Integer = -1, bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
	Declare Sub Print(ByRef MSG As WString, ByRef Msg1 As Const WString = "", ByRef Msg2 As Const WString = "", ByRef Msg3 As Const WString = "", ByRef Msg4 As Const WString = "", bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
	Declare Sub Print(ByRef MSG As String, ByRef Msg1 As Const String = "", ByRef Msg2 As Const String = "", ByRef Msg3 As Const String = "", ByRef Msg4 As Const String = "", bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
	Declare Sub Print(ByRef MSG As ZString, ByRef Msg1 As Const ZString = "", ByRef Msg2 As Const ZString = "", ByRef Msg3 As Const ZString = "", ByRef Msg4 As Const ZString = "", bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
	
	#ifndef Debug_Assert_Off
		#define AssertError(expression) _Assert(__FILE__, __LINE__, __FUNCTION__, __FB_QUOTE__(expression), expression, 0)
		#define AssertWarning(expression) _Assert(__FILE__, __LINE__, __FUNCTION__, __FB_QUOTE__(expression), expression, 1)
		
		Private Sub _Assert(ByRef sFile As WString, iLine As Integer, ByRef sFunction As WString, ByRef sExpression As WString, expression As Boolean, iType As Integer)
			#ifdef __FB_DEBUG__
				If Not expression Then .Print sFile & "(" & Str(iLine) & "): assertion failed at " & sFunction & ": " & sExpression
				If iType = 0 Then End
			#endif
		End Sub
	#endif
	
	#ifndef Debug_Clear_Off
		Private Sub Clear
			#ifdef __USE_WINAPI__
				If IsWindow(DebugWindowHandle) Then SendMessage(DebugWindowHandle, WM_SETTEXT, Cast(WPARAM, 0), Cast(LPARAM, @""))
			#elseif defined(__USE_GTK__) AndAlso defined(GTK_IS_TEXT_VIEW)
				If GTK_IS_TEXT_VIEW(DebugWindowHandle) Then gtk_text_buffer_set_text(gtk_text_view_get_buffer(GTK_TEXT_VIEW(DebugWindowHandle)), !"\0", -1)
			#endif
		End Sub
	#endif
	
	Private Sub Print (ByVal MSG As Integer, ByVal Msg1 As Integer = -1, ByVal Msg2 As Integer = -1, ByVal Msg3 As Integer = -1, ByVal Msg4 As Integer = -1, bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
		Dim As WString Ptr tMsgPtr
		WLet(tMsgPtr, Str(MSG))
		If Msg1 <> -1 Then WAdd(tMsgPtr, Chr(9) & Msg1)
		If Msg2 <> -1 Then WAdd(tMsgPtr, Chr(9) & Msg2)
		If Msg3 <> -1 Then WAdd(tMsgPtr, Chr(9) & Msg3)
		If Msg4 <> -1 Then WAdd(tMsgPtr, Chr(9) & Msg4)
		Print(*tMsgPtr, bWriteLog, bPrintMsg, bShowMsg, bPrintToDebugWindow)
		_Deallocate((tMsgPtr))
	End Sub
	
	Private Sub Print(ByRef MSG As WString, ByRef Msg1 As Const WString = "", ByRef Msg2 As Const WString = "", ByRef Msg3 As Const WString = "", ByRef Msg4 As Const WString = "", bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
		Dim As WString Ptr tMsgPtr
		WLet(tMsgPtr, MSG)
		If Msg1 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg1)
		If Msg2 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg2)
		If Msg3 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg3)
		If Msg4 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg4)
		Print(*tMsgPtr, bWriteLog, bPrintMsg, bShowMsg, bPrintToDebugWindow)
		_Deallocate((tMsgPtr))
	End Sub
	
	Private Sub Print(ByRef MSG As String, ByRef Msg1 As Const String = "", ByRef Msg2 As Const String = "", ByRef Msg3 As Const String = "", ByRef Msg4 As Const String = "", bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
		Dim As WString Ptr tMsgPtr
		WLet(tMsgPtr, MSG)
		If Msg1 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg1)
		If Msg2 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg2)
		If Msg3 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg3)
		If Msg4 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg4)
		Print(*tMsgPtr, bWriteLog, bPrintMsg, bShowMsg, bPrintToDebugWindow)
		_Deallocate((tMsgPtr))
	End Sub
	
	Private Sub Print(ByRef MSG As ZString, ByRef Msg1 As Const ZString = "", ByRef Msg2 As Const ZString = "", ByRef Msg3 As Const ZString = "", ByRef Msg4 As Const ZString = "", bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
		Dim As WString Ptr tMsgPtr
		WLet(tMsgPtr, MSG)
		If Msg1 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg1)
		If Msg2 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg2)
		If Msg3 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg3)
		If Msg4 <> "" Then WAdd(tMsgPtr, Chr(9) & Msg4)
		Print(*tMsgPtr, bWriteLog, bPrintMsg, bShowMsg, bPrintToDebugWindow)
		_Deallocate((tMsgPtr))
	End Sub
	
	Private Sub Print Overload(ByRef Msg As String, bWriteLog As Boolean = False, bPrintMsg As Boolean = True, bShowMsg As Boolean = False, bPrintToDebugWindow As Boolean = True)
		If bWriteLog Then
			Dim As Integer Result, Fn = FreeFile
			Result = Open(ExePath & "/DebugInfo.log" For Append As #Fn) 'Encoding "utf-8" Can not be using in the same mode
			If Result = 0 Then
				.Print #Fn, __DATE_ISO__ & " " & Time & Chr(9) & Msg & Space(20) 'cut some word if some unicode inside.
			End If
			Close #Fn
		End If
		If bPrintMsg Then .Print Msg
		If bShowMsg Then MsgBox Msg, APP_TITLE
		If bPrintToDebugWindow Then
			#ifdef __USE_WINAPI__
				If IsWindow(DebugWindowHandle) Then
					Dim As HWND TabPageHandle = GetParent(DebugWindowHandle)
					Dim As HWND TabControlHandle = GetParent(TabPageHandle)
					Dim As Integer Index = Cast(Integer, GetProp(TabPageHandle, "@@@Index"))
					If SendMessage(TabControlHandle, TCM_GETCURSEL, 0, 0) <> Index Then
						SendMessage(TabControlHandle, TCM_SETCURSEL, Index, 0)
						ShowWindow(TabPageHandle, SW_SHOW)
						BringWindowToTop(TabPageHandle)
					End If
					Dim As WString Ptr SelText
					WLet(SelText, Msg & Chr(13, 10))
					SendMessage(DebugWindowHandle, EM_REPLACESEL, 0, CInt(SelText))
					WDeAllocate(SelText)
				End If
			#elseif defined(__USE_GTK__) AndAlso defined(GTK_IS_TEXT_VIEW)
				If GTK_IS_TEXT_VIEW(DebugWindowHandle) Then
					Dim As GtkWidget Ptr TabPageHandle = gtk_widget_get_parent(DebugWindowHandle)
					Dim As GtkWidget Ptr TabControlHandle = gtk_widget_get_parent(TabPageHandle)
					Dim As Integer Index = gtk_notebook_page_num(GTK_NOTEBOOK(TabControlHandle), TabPageHandle)
					If gtk_notebook_get_current_page(GTK_NOTEBOOK(gtk_widget_get_parent(gtk_widget_get_parent(DebugWindowHandle)))) <> Index Then
						gtk_notebook_set_current_page(GTK_NOTEBOOK(gtk_widget_get_parent(gtk_widget_get_parent(DebugWindowHandle))), Index)
					End If
					Dim As GtkTextIter _start, _end
					gtk_text_buffer_insert_at_cursor(gtk_text_view_get_buffer(GTK_TEXT_VIEW(DebugWindowHandle)), ToUtf8(Msg & Chr(13, 10)), -1)
					gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(DebugWindowHandle)), @_start, @_end)
					Dim As GtkTextMark Ptr ptextmark = gtk_text_buffer_create_mark(gtk_text_view_get_buffer(GTK_TEXT_VIEW(DebugWindowHandle)), NULL, @_end, False)
					gtk_text_view_scroll_to_mark(GTK_TEXT_VIEW(DebugWindowHandle), ptextmark, 0., False, 0., 0.)
					While gtk_events_pending()
						gtk_main_iteration()
					Wend
				End If
			#endif
		End If
	End Sub
End Namespace

Public Function MsgBox Alias "MsgBox" (ByRef MsgStr As WString, ByRef Caption As WString = "", MsgType As MessageType = MessageType.mtInfo, ButtonsType As ButtonsTypes = ButtonsTypes.btOK) As MessageResult
	#if defined(__USE_WINAPI__) OrElse defined(__FB_WIN32__)
		Dim As Integer Result = -1
		Dim As WString Ptr FCaption = _CAllocate((Len(Caption) + 1) * SizeOf(WString))
		Dim As WString Ptr FMsgStr = _CAllocate((Len(MsgStr) + 1) * SizeOf(WString))
		*FCaption = Caption
		*FMsgStr = MsgStr
		Dim As Integer MsgTypeIn, ButtonsTypeIn
		Dim As Long Wnd
		Select Case MsgType
		Case mtInfo: MsgTypeIn = MB_ICONINFORMATION
		Case mtWarning: MsgTypeIn = MB_ICONEXCLAMATION
		Case mtQuestion: MsgTypeIn = MB_ICONQUESTION
		Case mtError: MsgTypeIn = MB_ICONERROR
		Case mtOther: MsgTypeIn = 0
		End Select
		Select Case ButtonsType
		Case btNone: ButtonsTypeIn = 0
		Case btOK: ButtonsTypeIn = MB_OK
		Case btYesNo: ButtonsTypeIn = MB_YESNO
		Case btYesNoCancel: ButtonsTypeIn = MB_YESNOCANCEL
		Case btOkCancel: ButtonsTypeIn = MB_OKCANCEL
		End Select
		Result = MessageBox(0, *FMsgStr, *FCaption, MsgTypeIn Or ButtonsTypeIn Or MB_TOPMOST Or MB_TASKMODAL)
		Select Case Result
		Case IDABORT: Result = mrAbort
		Case IDCANCEL: Result = mrCancel
		Case IDIGNORE: Result = mrIgnore
		Case IDNO: Result = mrNo
		Case IDOK: Result = mrOK
		Case IDRETRY: Result = mrRetry
		Case IDYES: Result = mrYes
		End Select
		Return Result
	#else
		'without an interface the message is shown in the terminal
		If Len(Caption) Then .Print Caption & ": " & MsgStr Else .Print MsgStr
		Return mrOK
	#endif
End Function

#ifndef MFF_TIMERHIRES_DEFINED
#define MFF_TIMERHIRES_DEFINED
Private Function TimerHiRes() As Double
    Static initialized As Long = 0
    #ifdef __FB_WIN32__
        Static freq As LARGE_INTEGER
        If initialized = 0 Then
            QueryPerformanceFrequency(@freq)
            initialized = 1
        End If
        Dim cnt As LARGE_INTEGER
        QueryPerformanceCounter(@cnt)
        Return cnt.QuadPart / freq.QuadPart
    #elseif defined(__FB_LINUX__)
        '' 频率固定为 10^9
        'Static freq As ULongInt = 1000000000ULL
        'initialized = 1  ' 实际上只需设置一次，这里直接标记
        'Dim ts As timespec
        '#define CLOCK_MONOTONIC_RAW 4
        'clock_gettime(CLOCK_MONOTONIC_RAW, @ts)
        'Return (ts.tv_sec * 1000000000ULL + ts.tv_nsec) / 1e9
        Return Timer
    #else
        '#error Unsupported platform
        Return Timer
    #endif
End Function
#endif

Private Function CheckUTF8NoBOM(ByRef SourceStr As String, ByVal SampleSize As Long = 0) As Boolean
	
	Dim As Integer byte_class_table(0 To 255) = { _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, _
	1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1, _
	2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2, _
	3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3, _
	3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3, _
	4,4,5,5,5,5,5,5,5,5,5,5,5,5,5,5, _
	5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5, _
	6,7,7,7,7,7,7,7,7,7,7,7,7,8,7,7, _
	9,10,10,10,11,4,4,4,4,4,4,4,4,4,4,4 _
	}
	
	Dim As Integer state_table(0 To 107) = { _
	0, 8, 8, 8, 8, 8, 8, 8, 8, _
	8, 0, 1, 8, 1, 2, 8, 2, 8, _
	8, 0, 1, 8, 1, 2, 2, 8, 8, _
	8, 0, 1, 1, 8, 2, 2, 8, 8, _
	8, 8, 8, 8, 8, 8, 8, 8, 8, _
	1, 8, 8, 8, 8, 8, 8, 8, 8, _
	3, 8, 8, 8, 8, 8, 8, 8, 8, _
	2, 8, 8, 8, 8, 8, 8, 8, 8, _
	4, 8, 8, 8, 8, 8, 8, 8, 8, _
	6, 8, 8, 8, 8, 8, 8, 8, 8, _
	5, 8, 8, 8, 8, 8, 8, 8, 8, _
	7, 8, 8, 8, 8, 8, 8, 8, 8 _
	}
	Dim As Integer Offset, iEnd = IIf(SampleSize= 0, Len(SourceStr) - 1, SampleSize)
	Dim As Boolean  bHasUnicode
	Dim As UInteger UnicodeCP, current = 0
	For i As Integer  = 0 To iEnd
		If Not bHasUnicode AndAlso CBool(SourceStr[i] < 0 OrElse SourceStr[i] > 126) Then bHasUnicode = True
		Offset = byte_class_table(SourceStr[i])
		current = state_table(Offset * 9 + current)
		If current = 8 Then Exit For
		'If current <> 0 AndAlso i < iEnd - 1 AndAlso (SourceStr[i] And &h80) = &h80 Then ' 非ASCII字符 Then
		'	UnicodeCP = ((SourceStr[i] And &h0F) Shl 12) Or ((SourceStr[i + 1] And &H3F) Shl 6) Or ((SourceStr[i + 2] And &H3F))
		'	Print "UnicodeCP=" & UnicodeCP & " Hex=" & Hex(UnicodeCP)
		'	If (UnicodeCP < CUInt(&HE0)) OrElse (UnicodeCP > CUInt(&HEF)) Then current = 0 : i += 3
		'End If
	Next
	Return IIf(current = 0, IIf(bHasUnicode, True, False), False)
	
End Function

#ifndef LoadFromFile_Off
	Private Function LoadFromFile(ByRef FileName As WString, ByRef FileEncoding As FileEncodings = FileEncodings.Utf8BOM, ByRef NewLineType As NewLineTypes = NewLineTypes.WindowsCRLF, ByVal nCodePage As Integer = -1) As WString Ptr
		Dim As String Buff, EncodingStr, NewLineStr
		Dim As Integer Result = -1, Fn, FileSize, MaxChars
		Dim As Boolean FileLoaded
		Fn = FreeFile_
		If Open(FileName For Binary Access Read As #Fn) = 0 Then
			FileSize = LOF(Fn) + 1
			FileLoaded = IIf(FileSize > 65536, False, True)
			MaxChars = IIf(FileSize > 65536, 65536, FileSize)
			Buff = String(MaxChars, 0)
			Get #Fn, , Buff
			If (Buff[0] = &HFF AndAlso Buff[1] = &HFE AndAlso Buff[2] = 0 AndAlso Buff[3] = 0) OrElse (Buff[0] = 0 AndAlso Buff[1] = 0 AndAlso Buff[2] = &HFE AndAlso Buff[3] = &HFF) Then 'Little Endian , Big Endian
				FileEncoding = FileEncodings.Utf32BOM
				EncodingStr = "utf-32"
			ElseIf (Buff[0] = &HFF AndAlso Buff[1] = &HFE) OrElse (Buff[0] = &HFE AndAlso Buff[1] = &HFF) Then 'Little Endian
				FileEncoding = FileEncodings.Utf16BOM
				EncodingStr = "utf-16"
			ElseIf Buff[0] = &HEF AndAlso Buff[1] = &HBB AndAlso Buff[2] = &HBF Then
				FileEncoding = FileEncodings.Utf8BOM
				EncodingStr = "utf-8"
			Else
				If (CheckUTF8NoBOM(Buff)) Then
					FileEncoding = FileEncodings.Utf8
					EncodingStr = "ascii"
				Else
					FileEncoding = FileEncodings.PlainText
					EncodingStr = "ascii"
				End If
			End If
			NewLineStr = Chr(13, 10)
			NewLineType= NewLineTypes.WindowsCRLF
			For i As Integer = 0 To MaxChars
				Select Case Buff[i]
				Case 13
					If i < MaxChars AndAlso Buff[i + 1] = 10  Then
						NewLineType= NewLineTypes.WindowsCRLF
						NewLineStr = Chr(13, 10)
					Else
						NewLineType= NewLineTypes.MacOSCR
						NewLineStr = Chr(13)
					End If
					Exit For
				Case 10
					If i = 0 OrElse Buff[i - 1] <> 13 Then
						NewLineType= NewLineTypes.LinuxLF
						NewLineStr = Chr(10)
					End If
					Exit For
				End Select
			Next
			CloseFile_(Fn)
		Else
			CloseFile_(Fn)
			Debug.Print Date + " " + Time + Chr(9) + __FUNCTION__ +  " Line: " + Str( __LINE__) + Chr(9) + "Open file failure: " + FileName, True
			Return 0
		End If
		Fn = FreeFile_
		If FileEncoding = FileEncodings.Utf8 OrElse FileEncoding = FileEncodings.PlainText Then
			If FileLoaded Then
				Result = 0
			Else
				Result = Open(FileName For Binary Access Read As #Fn)
			End If
		Else
			Result = Open(FileName For Input Encoding EncodingStr As #Fn)
		End If
		If Result = 0 Then
			If FileEncoding = FileEncodings.Utf8 OrElse FileEncoding = FileEncodings.PlainText Then
				If FileLoaded Then
					#ifdef __USE_GTK__
						Return FromUtf8(StrPtr(Buff))
					#else
						Dim CodePage As Integer = IIf(nCodePage= -1, GetACP(), nCodePage)
						Dim As Integer m_BufferLen = MultiByteToWideChar(CodePage, 0, StrPtr(Buff), -1, NULL, 0) - 1
						Dim As WString Ptr pBuff = _CAllocate(m_BufferLen * 2 + 2)
						MultiByteToWideChar(CodePage, 0, StrPtr(Buff), -1, pBuff, m_BufferLen)
						Return pBuff
					#endif
				Else
					Buff = String(FileSize, 0)
					Get #Fn, , Buff
					CloseFile_(Fn)
					#ifdef __USE_GTK__
						Return FromUtf8(StrPtr(Buff))
					#else
						Dim CodePage As Integer = IIf(nCodePage= -1, GetACP(), nCodePage)
						Dim As Integer m_BufferLen = MultiByteToWideChar(CodePage, 0, StrPtr(Buff), -1, NULL, 0) - 1
						Dim As WString Ptr pBuff = _CAllocate(m_BufferLen * 2 + 2)
						MultiByteToWideChar(CodePage, 0, StrPtr(Buff), -1, pBuff, m_BufferLen)
						Return pBuff
					#endif
				End If
			Else
				Dim As WString Ptr pBuff
				WLet(pBuff, WInput(FileSize, #Fn))
				CloseFile_(Fn)
				Return pBuff
			End If
		Else
			CloseFile_(Fn)
			Debug.Print Date + " " + Time + Chr(9) + __FUNCTION__ +  " Line: " + Str( __LINE__) + Chr(9) + "Open file failure: " + FileName, True
			Return 0
		End If
	End Function
#endif

#ifndef SaveToFile_Off
	Private Function SaveToFile(ByRef FileName As WString, ByRef wData As WString, ByRef FileEncoding As FileEncodings = FileEncodings.Utf8BOM, ByRef NewLineType As NewLineTypes = NewLineTypes.WindowsCRLF, ByVal nCodePage As Integer = -1) As Boolean
		Dim As Integer Fn = FreeFile_
		Dim As Integer Result, MaxChars = Len(wData) - 1
		Dim As String FileEncodingText, NewLineStr, OldLineStr
		If FileEncoding = FileEncodings.Utf8 Then
			FileEncodingText = "ascii"
		ElseIf FileEncoding = FileEncodings.Utf8BOM Then
			FileEncodingText = "utf-8"
		ElseIf FileEncoding = FileEncodings.Utf16BOM Then
			FileEncodingText = "utf-16"
		ElseIf FileEncoding = FileEncodings.Utf32BOM Then
			FileEncodingText = "utf-32"
		Else
			FileEncodingText = "ascii"
		End If
		OldLineStr = Chr(13, 10)
		For i As Integer = 0 To MaxChars
			Select Case wData[i]
			Case 13
				If i < MaxChars AndAlso wData[i + 1] = 10  Then
					OldLineStr = Chr(13, 10)
				Else
					OldLineStr = Chr(13)
				End If
				Exit For
			Case 10
				If i = 0 OrElse wData[i - 1] <> 13 Then
					OldLineStr = Chr(10)
				End If
				Exit For
			End Select
		Next
		If NewLineType = NewLineTypes.LinuxLF Then
			NewLineStr = Chr(10)
		ElseIf NewLineType = NewLineTypes.MacOSCR Then
			NewLineStr = Chr(13)
		Else
			NewLineStr = Chr(13, 10)
		End If
		If FileEncoding = FileEncodings.Utf8 OrElse FileEncoding = FileEncodings.PlainText Then
			Result = Open(FileName For Binary Access Write As #Fn)
		Else
			Result = Open(FileName For Output Encoding FileEncodingText As #Fn)
		End If
		If  Result = 0 Then
			If FileEncoding = FileEncodings.Utf8 OrElse FileEncoding = FileEncodings.PlainText Then
				#ifdef __USE_GTK__
					If NewLineStr <> OldLineStr Then
						Put #Fn, , ToUtf8(Replace(wData, OldLineStr, NewLineStr))
					Else
						Put #Fn, , ToUtf8(wData)
					End If
				#else
					Dim CodePage As Integer = IIf(nCodePage= -1, GetACP(), nCodePage)
					If NewLineStr <> OldLineStr AndAlso NewLineStr <> Chr(13, 10) Then
						wData = Replace(wData, OldLineStr, NewLineStr)
					End If
					Dim As Integer m_BufferLen = WideCharToMultiByte(CodePage, 0, StrPtr(wData), -1, NULL, 0, NULL, NULL) - 1
					Dim As ZString Ptr pBuff = _CAllocate(m_BufferLen * 2 + 2)
					WideCharToMultiByte(CodePage, 0, StrPtr(wData), m_BufferLen, pBuff, m_BufferLen, NULL, NULL)
					Put #Fn, , *pBuff
					_Deallocate((pBuff))
				#endif
			'ElseIf FileEncoding = FileEncodings.PlainText Then
			'	'To prevent right truncation due to the differing lengths of String and WString. THis is ANSI only
			'	Dim As String bufferOut
			'	If NewLineStr <> OldLineStr Then
			'		bufferOut = Replace(wData, OldLineStr, NewLineStr);  'Automaticaly add a Cr LF to the ends of file for each time without ";"
			'	Else
			'		bufferOut = wData
			'	End If
			'	Print #Fn, bufferOut;
			Else
				If NewLineStr <> OldLineStr Then
					Print #Fn, Replace(wData, OldLineStr, NewLineStr);  'Automaticaly add a Cr LF to the ends of file for each time without ";"
				Else
					Print #Fn, wData;
				End If
			End If
			CloseFile_(Fn)
			Return True
		Else
			Debug.Print Date + " " + Time + Chr(9) + __FUNCTION__ +  " Line: " + Str( __LINE__) + Chr(9) + "Save file failure: " + FileName, True
			CloseFile_(Fn)
			Return False
		End If
	End Function
#endif