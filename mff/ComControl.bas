'###############################################################################
'#  ComControl.bas - implementation (see ComControl.bi for the overview)       #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'###############################################################################
#include once "ComControl.bi"

Namespace My.Sys.Forms

	'=== handle allocation: fetch + adopt the hosted control ====================

	Private Static Sub ComControl.HandleIsAllocated(ByRef Sender As My.Sys.Forms.Control)
		If Sender.Child Then
			With QComControl(Sender.Child)
				.AttachHostedControl()
			End With
		End If
	End Sub

	'AtlAxGetControl(FHandle) -> IID_IDispatch -> FObj.Attach -> resolve the
	'default source (event) interface (tlb.bi) and connect it
	Private Sub ComControl.AttachHostedControl
		#ifdef __USE_WINAPI__
		FObj.Release()
		FSrcIid = TlbNullGuid()
		FEventCount = 0
		If (hAtl = NULL) OrElse (FHandle = 0) Then Exit Sub
		Dim AtlAxGetControl As Function(ByVal hWin As HWND, ByRef pp As Any Ptr) As Integer
		AtlAxGetControl = Cast(Any Ptr, GetProcAddress(hAtl, "AtlAxGetControl"))
		If (AtlAxGetControl = NULL) Then Exit Sub
		Dim pUnk As Any Ptr = NULL
		If (AtlAxGetControl(FHandle, pUnk) <> 0) OrElse (pUnk = NULL) Then Exit Sub
		Dim pIUnknown As IUnknown Ptr = Cast(IUnknown Ptr, pUnk)
		Dim pDisp As IDispatch Ptr = NULL
		Dim hr As HRESULT = pIUnknown->lpVtbl->QueryInterface(pIUnknown, @IID_IDispatch, @pDisp)
		pIUnknown->lpVtbl->Release(pIUnknown)
		If (hr <> S_OK) OrElse (pDisp = NULL) Then Exit Sub
		FObj.Attach(pDisp, True)
		'resolve + cache the event list of the default source interface
		Dim evtNames() As String
		Dim evtDispids() As Long
		Dim nCount As Long = 0
		Dim srcIid As GUID
		If (ComEventListFromObject(FObj.Handle, evtNames(), evtDispids(), nCount, srcIid)) Then
			FSrcIid = srcIid
			FEventCount = nCount
			If (nCount > 0) Then
				Redim FEventNames(0 To nCount - 1)
				Redim FEventDispids(0 To nCount - 1)
				For i As Long = 0 To nCount - 1
					FEventNames(i) = evtNames(i)
					FEventDispids(i) = evtDispids(i)
				Next
			Else
				Erase FEventNames
				Erase FEventDispids
			End If
			If (FSrcIid.Data1 <> 0) OrElse (FSrcIid.Data2 <> 0) OrElse (FSrcIid.Data3 <> 0) Then
				FObj.BindEvents(@FSrcIid)
				'every event of the connection goes to EventDispatch, which needs the
				'dispid first (ComEventCallback signature): OnEvent would call it with the
				'4-argument ComEventHandler convention and shift every parameter
				FObj.OnEventFull(-1, @EventDispatch, @This)
			End If
		End If
		#endif
	End Sub

	'=== event dispatch =========================================================

	Private Static Sub ComControl.EventDispatch(ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr, ByVal user As Any Ptr)
		If (user = NULL) Then Exit Sub
		Cast(ComControl Ptr, user)->DispatchEvent(dispid, nargs, args, pResult)
	End Sub

	'dispid -> event name: cache first, then a live typelib lookup
	Private Function ComControl.EventNameOf(ByVal dispid As Long) As String
		For i As Long = 0 To FEventCount - 1
			If (FEventDispids(i) = dispid) Then Return FEventNames(i)
		Next
		Dim s As String = ComEventNameFromDispid(FObj.Handle, dispid)
		Return s
	End Function

	Private Sub ComControl.DispatchEvent(ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr)
		Dim ea As ComEventArgs
		ea.nargs = nargs
		ea.args = args
		ea.pResult = pResult
		ea.evtName = EventNameOf(dispid)
		If OnEvent Then OnEvent(*Designer, This, ea.evtName, ea)
	End Sub

	'=== properties =============================================================

	Private Property ComControl.ProgID ByRef As WString
		if FProgID <> 0 then Return *FProgID else return ""          'the inherited Control field (AtlAxWin window text)
	End Property

	Private Property ComControl.ProgID(ByRef Value As WString)
		WLet(FProgID, Value)
		'a ProgID change after creation rehosts the control: RecreateWnd runs
		'the CreateWindowExW chain again (window text = FProgID), and
		'OnHandleIsAllocated re-fetches the control
		#ifdef __USE_WINAPI__
			If (FHandle <> 0) AndAlso (Not FDesignMode) Then
				RecreateWnd()
			End If
		#endif
	End Property

	Private Property ComControl.Connected As Boolean
		Return (FObj.Handle <> NULL)
	End Property

	Private Property ComControl.Handle2 As IDispatch Ptr
		Return FObj.Handle
	End Property

	Private Function ComControl.NewReference As IDispatch Ptr
		Dim pDisp As IDispatch Ptr = FObj.Handle
		If (pDisp <> NULL) Then pDisp->lpVtbl->AddRef(pDisp)
		Return pDisp
	End Function

	Private Property ComControl.Inner As ComObject Ptr
		Return @FObj
	End Property

	'=== events =================================================================

	Private Function ComControl.BindEvent(ByRef evtName As String, handler As ComEventHandler, user As Any Ptr = NULL) As Boolean
		If (FObj.Handle = NULL) Then AttachHostedControl()
		If (FObj.Handle = NULL) Then Return False
		Return FObj.On(evtName, handler, user)
	End Function

	Private Sub ComControl.GetEventNames(Names As WStringList)
		For i As Long = 0 To FEventCount - 1
			Names.Add(FEventNames(i))
		Next
	End Sub

	Private Function ComControl.EventIndexOf(ByRef evtName As String) As Long
		Dim want As String = LCase(evtName)
		For i As Long = 0 To FEventCount - 1
			If (LCase(FEventNames(i)) = want) Then Return i
		Next
		Return -1
	End Function

	'=== raw late-bound member calls (the VB6 way is ComControlWrap + a typed
	'    wrapper from mff/ComLateGen.bi, see ComControl.bi) ======================

	Private Function ComControl.Invoke(ByRef mName As String) As ComVal
		If (FObj.Handle = NULL) Then Return ComVal()
		Return FObj.Invoke(mName)
	End Function

	Private Function ComControl.Invoke(ByRef mName As String, ByRef a As ComArg) As ComVal
		If (FObj.Handle = NULL) Then Return ComVal()
		Return FObj.Invoke(mName, a)
	End Function

	Private Function ComControl.Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg) As ComVal
		If (FObj.Handle = NULL) Then Return ComVal()
		Return FObj.Invoke(mName, a, b)
	End Function

	Private Function ComControl.Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg, ByRef c As ComArg) As ComVal
		If (FObj.Handle = NULL) Then Return ComVal()
		Return FObj.Invoke(mName, a, b, c)
	End Function

	Private Function ComControl.GetMember(ByRef mName As String) As ComVal
		If (FObj.Handle = NULL) Then Return ComVal()
		Return FObj.Get(mName)
	End Function

	Private Function ComControl.GetMember(ByRef mName As String, ByRef a As ComArg) As ComVal
		If (FObj.Handle = NULL) Then Return ComVal()
		Return FObj.Get(mName, a)
	End Function

	Private Function ComControl.PutMember(ByRef mName As String, ByRef a As ComArg) As HRESULT
		If (FObj.Handle = NULL) Then Return E_FAIL
		Return FObj.Put(mName, a)
	End Function

	'=== object plumbing ========================================================

	Private Static Sub ComControl.WndProc(ByRef Message As Message)
	End Sub

	Private Operator ComControl.Cast As Any Ptr
		Return @This
	End Operator

	Private Constructor ComControl
		WLet(FClassName, "ComControl")
	With This
		#ifdef __USE_WINAPI__
			'atl.dll dynamically loaded: AtlAxWinInit registers the AtlAxWin
			'window class, RegisterClass maps this control's class name onto
			'the AtlAxWin ancestor, and the base Create then builds the window
			'with FProgID as its text (Control.bas AtlAxWin branch) - the same
			'pipeline WebBrowser uses
			hAtl = LoadLibrary("atl.dll")
			If hAtl Then
				Dim AtlAxWinInit As Function As Boolean
				AtlAxWinInit = Cast(Any Ptr, GetProcAddress(hAtl, "AtlAxWinInit"))
				If AtlAxWinInit Then
					AtlAxWinInit()
					.RegisterClass "ComControl", "AtlAxWin"
				End If
				WLet(FClassAncestor, "AtlAxWin")
			End If
			.Style   = WS_CHILD
			.ExStyle = WS_EX_CLIENTEDGE
			.ChildProc = @WndProc
			.OnHandleIsAllocated = @HandleIsAllocated
		#elseif defined(__USE_GTK__)
			'GTK has no window for AtlAxWin: an empty place, Connected is False
			widget = gtk_layout_new(NULL, NULL)
			.RegisterClass "ComControl", @This
		#endif
		.Width  = 175
		.Height = 100
		.Child  = @This
	End With
End Constructor

	Private Destructor ComControl
		#ifdef __USE_WINAPI__
			FObj.Release()
			FEventCount = 0
			Erase FEventNames
			Erase FEventDispids
			If FHandle <> 0 Then
				DestroyWindow FHandle
				FHandle = 0
			End If
			If hAtl Then
				FreeLibrary(hAtl)
				hAtl = NULL
			End If
		#endif
	End Destructor

	'=== designer contract (ReadProperty / WriteProperty) =======================

	#ifndef ReadProperty_Off
	Private Function ComControl.ReadProperty(PropertyName As String) As Any Ptr
		Select Case LCase(PropertyName)
		Case "progid": Return FProgID
		'"connected" is runtime state (a computed property): it has no field to
		'return a pointer to, so it is deliberately not listed here
		Case "onevent": Return Cast(Any Ptr, This.OnEvent)
		Case Else: Return Base.ReadProperty(PropertyName)
		End Select
		Return 0
	End Function
	#endif

	#ifndef WriteProperty_Off
	Private Function ComControl.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		Select Case LCase(PropertyName)
		Case "progid": This.ProgID = QWString(Value)
		Case "onevent": This.OnEvent = Value
		Case Else: Return Base.WriteProperty(PropertyName, Value)
		End Select
		Return True
	End Function
	#endif

End Namespace
