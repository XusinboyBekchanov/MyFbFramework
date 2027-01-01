'################################################################################
'#  TimerComponent.bi                                                           #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov (2018-2019)                                     #
'################################################################################

#include once "TimerComponent.bi"

#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
	Declare Sub TimerComponent_OnTimer(Id As Integer)
#endif

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function TimerComponent.ReadProperty(PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "enabled": Return Cast(Any Ptr, @This.FEnabled)
			Case "interval": Return Cast(Any Ptr, @This.FInterval)
			Case "ontimer": Return Cast(Any Ptr, This.OnTimer)
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function TimerComponent.WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "enabled": This.Enabled = QBoolean(Value)
			Case "interval": This.Interval = QInteger(Value)
			Case "ontimer": This.OnTimer = Value
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
	
	#ifdef __USE_GTK__
		Private Function TimerComponent.TimerProc Cdecl(ByVal user_data As gpointer) As gboolean
			With TimersList
				Dim As TimerComponent Ptr tmr = user_data
				If tmr <> 0 Then
					If tmr->OnTimer Then tmr->OnTimer(*tmr->Designer, *tmr)
				End If
				Return tmr->Enabled
			End With
		End Function
	#elseif defined(__USE_WINAPI__)
		Private Sub TimerComponent.TimerProc(hwnd As HWND, uMsg As UINT, idEvent As Integer, dwTime As DWORD)
			With TimersList
				If .Contains(idEvent) Then
					Var tmr = Cast(TimerComponent Ptr, .Object(.IndexOf(idEvent)))
					If tmr->OnTimer Then tmr->OnTimer(*tmr->Designer, *tmr)
				End If
			End With
		End Sub
	#endif
	
	'Frees the running timer, if any; ID is 0 afterwards, because Windows and GLib hand the number out again
	Private Sub TimerComponent.StopRunning
		#ifdef __USE_GTK__
			If ID Then
				g_source_remove_(ID)
				TimersList.Remove TimersList.IndexOf(ID)
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			StopTimer(@This)
		#elseif defined(__USE_WINAPI__)
			If ID Then
				KillTimer NULL, ID
				TimersList.Remove TimersList.IndexOf(ID)
			End If
		#endif
		ID = 0
	End Sub
	
	'A timer that runs already is stopped first: a second one would never be freed, and an event handler that
	'enables its timer again would double the timers at every tick
	Private Sub TimerComponent.StartRunning
		StopRunning
		If FEnabled AndAlso CBool(FInterval > 0) AndAlso Not FDesignMode Then
			#ifdef __USE_GTK__
				ID = g_timeout_add(FInterval, Cast(GSourceFunc, @TimerProc), Cast(gpointer, @This))
				TimersList.Add ID, @This
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				StartTimer(@This, FInterval)
			#elseif defined(__USE_WINAPI__)
				ID = SetTimer(NULL, 0, FInterval, @TimerProc)
				If ID Then TimersList.Add ID, @This
			#endif
		End If
	End Sub
	
	Private Property TimerComponent.Enabled As Boolean
		Return FEnabled
	End Property
	
	Private Property TimerComponent.Enabled(Value As Boolean)
		FEnabled = Value
		If FEnabled Then StartRunning Else StopRunning
	End Property
	
	Private Property TimerComponent.Interval As Integer
		Return FInterval
	End Property
	
	Private Property TimerComponent.Interval(Value As Integer)
		FInterval = Value
		If FEnabled Then StartRunning
	End Property
	
	Private Operator TimerComponent.Cast As Any Ptr
		Return @This
	End Operator
	
	Private Constructor TimerComponent
		Interval = 10
		WLet(FClassName, "TimerComponent")
		FEnabled = False
		#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
			TimerComponentProc = @TimerComponent_OnTimer
		#endif
	End Constructor
	
	Private Destructor TimerComponent
		Enabled = False
	End Destructor
End Namespace

#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
	'Called by the ONTIMER export of Form.bas (Web), mffOnTimer of Control.bas (macOS, iOS) (setInterval of StartTimer, mff_lib.js)
	Sub TimerComponent_OnTimer(Id As Integer)
		If Id > 0 Then
			Dim As My.Sys.Forms.TimerComponent Ptr tmr = Cast(Any Ptr, Id)
			If tmr->OnTimer Then tmr->OnTimer(*tmr->Designer, *tmr)
		End If
	End Sub
#elseif defined(__USE_JNI__)
	'Called by the Handler of mffActivity.timerStart
	Sub mffActivity_onTimer Alias AddToPackage(Package, mffActivity_onTimer) (ByVal env1 As JNIEnv Ptr, This_ As jobject, Id As jlong) Export
		If Id <> 0 Then
			Dim As My.Sys.Forms.TimerComponent Ptr tmr = Cast(Any Ptr, CInt(Id))
			If tmr->OnTimer Then tmr->OnTimer(*tmr->Designer, *tmr)
		End If
	End Sub
#endif
