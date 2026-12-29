'###############################################################################
'#  ComObjectEx.bas - implementation (see ComObjectEx.bi for the overview)     #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'###############################################################################
#include once "ComObjectEx.bi"

Namespace My.Sys.Forms

	'=== event dispatch =========================================================
	'com.bi fallback callback (static member): every unbound event of the
	'source interface arrives here with user = @This; wrapped into ComEventArgs
	'and raised as the MFF-style OnEvent designer event
	Private Static Sub ComObjectEx.EventDispatch(ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr, ByVal user As Any Ptr)
		If (user = NULL) Then Exit Sub
		Cast(ComObjectEx Ptr, user)->DispatchEvent(dispid, nargs, args, pResult)
	End Sub

	'dispid -> event name: the cache filled by Create first (fast), then a live
	'typelib lookup, then "" (the name is empty for events that were bound by
	'raw IID only)
	Private Function ComObjectEx.EventNameOf(ByVal dispid As Long) As String
		For i As Long = 0 To FEventCount - 1
			If (FEventDispids(i) = dispid) Then Return FEventNames(i)
		Next
		Dim s As String = ComEventNameFromDispid(Handle, dispid)
		Return s
	End Function

	Private Sub ComObjectEx.DispatchEvent(ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr)
		Dim ea As ComEventArgs
		ea.nargs = nargs
		ea.args = args
		ea.pResult = pResult
		ea.evtName = EventNameOf(dispid)
		If OnEvent Then OnEvent(*Designer, This, ea.evtName, ea)
	End Sub

	'=== properties =============================================================

	Private Property ComObjectEx.ProgID ByRef As WString
		Return *FProgID
	End Property

	Private Property ComObjectEx.ProgID(ByRef Value As WString)
		WLet(FProgID, Value)
	End Property

	Private Property ComObjectEx.Clsid ByRef As WString
		Return *FClsid
	End Property

	Private Property ComObjectEx.Clsid(ByRef Value As WString)
		WLet(FClsid, Value)
	End Property

	Private Property ComObjectEx.AutoConnect As Boolean
		Return FAutoConnect
	End Property

	Private Property ComObjectEx.AutoConnect(Value As Boolean)
		FAutoConnect = Value
	End Property

	Private Property ComObjectEx.Connected As Boolean
		Return (Handle <> NULL)
	End Property

	Private Property ComObjectEx.Handle As IDispatch Ptr
		Return FObj.Handle
	End Property

	Private Property ComObjectEx.Inner As ComObject Ptr
		Return @FObj
	End Property

	'=== create / release =======================================================

	'Create the COM object: ProgID first, then the CLSID (com.bi's CreateAuto
	'chain; with a CLSID and no ProgID registered instances can still be
	'created, and CreateFromDll covers the registration-free cases through
	'.Inner). On success the default source (event) interface is resolved
	'(tlb.bi) and connected, so OnEvent receives events immediately.
	Private Function ComObjectEx.Create As Boolean
		Release()
		If (DesignMode) Then Return False
		If (Len(*FProgID) = 0) AndAlso (Len(*FClsid) = 0) Then Return False
		If (FObj.CreateAuto(*FClsid, "", @IID_IDispatch, *FProgID) = False) Then Return False
		Dim evtNames() As String
		Dim evtDispids() As Long
		Dim nCount As Long = 0
		Dim srcIid As GUID
		If (ComEventListFromObject(Handle, evtNames(), evtDispids(), nCount, srcIid)) Then
			FSrcIid = srcIid
			FEventCount = nCount
			If (nCount > 0) Then
				ReDim FEventNames(0 To nCount - 1)
				ReDim FEventDispids(0 To nCount - 1)
				For i As Long = 0 To nCount - 1
					FEventNames(i) = evtNames(i)
					FEventDispids(i) = evtDispids(i)
				Next
			Else
				Erase FEventNames
				Erase FEventDispids
			End If
		Else
			FSrcIid = TlbNullGuid()
			FEventCount = 0
		End If
		'connect the source interface, then subscribe a wildcard (-1) route:
		'every event of this connection goes through EventDispatch with
		'user = @This (per-event BindEvent handlers take precedence over it
		'inside com.bi's dispatcher)
		If (FSrcIid.Data1 <> 0) OrElse (FSrcIid.Data2 <> 0) OrElse (FSrcIid.Data3 <> 0) Then
			FObj.BindEvents(@FSrcIid)
			'EventDispatch has the ComEventCallback signature (dispid first)
			FObj.OnEventFull(-1, @EventDispatch, @This)
		End If
		Return True
	End Function

	Private Sub ComObjectEx.Release
		FObj.Release()
		FSrcIid = TlbNullGuid()
		FEventCount = 0
		Erase FEventNames
		Erase FEventDispids
	End Sub

	'VB6 "first use creates it" semantics for AutoConnect
	Private Function ComObjectEx.EnsureCreated As Boolean
		If (Handle <> NULL) Then Return True
		If (FAutoConnect = False) Then Return False
		Return Create()
	End Function

	'=== events =================================================================

	Private Function ComObjectEx.BindEvent(ByRef evtName As String, handler As ComEventHandler, user As Any Ptr = NULL) As Boolean
		If (Handle = NULL) Then
			If (EnsureCreated() = False) Then Return False
		End If
		Return FObj.On(evtName, handler, user)
	End Function

	Private Sub ComObjectEx.GetEventNames(Names As WStringList)
		For i As Long = 0 To FEventCount - 1
			Names.Add(FEventNames(i))
		Next
	End Sub

	Private Function ComObjectEx.EventIndexOf(ByRef evtName As String) As Long
		Dim want As String = LCase(evtName)
		For i As Long = 0 To FEventCount - 1
			If (LCase(FEventNames(i)) = want) Then Return i
		Next
		Return -1
	End Function

	'=== VB6-style member calls =================================================

	Private Function ComObjectEx.Invoke(ByRef mName As String) As ComVal
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return ComVal()
		Return FObj.Invoke(mName)
	End Function

	Private Function ComObjectEx.Invoke(ByRef mName As String, ByRef a As ComArg) As ComVal
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return ComVal()
		Return FObj.Invoke(mName, a)
	End Function

	Private Function ComObjectEx.Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg) As ComVal
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return ComVal()
		Return FObj.Invoke(mName, a, b)
	End Function

	Private Function ComObjectEx.Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg, ByRef c As ComArg) As ComVal
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return ComVal()
		Return FObj.Invoke(mName, a, b, c)
	End Function

	Private Function ComObjectEx.GetMember(ByRef mName As String) As ComVal
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return ComVal()
		Return FObj.Get(mName)
	End Function

	Private Function ComObjectEx.GetMember(ByRef mName As String, ByRef a As ComArg) As ComVal
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return ComVal()
		Return FObj.Get(mName, a)
	End Function

	Private Function ComObjectEx.PutMember(ByRef mName As String, ByRef a As ComArg) As HRESULT
		If (Handle = NULL) AndAlso (EnsureCreated() = False) Then Return E_FAIL
		Return FObj.Put(mName, a)
	End Function

	'=== object plumbing ========================================================

	Private Operator ComObjectEx.Cast As Any Ptr
		Return @This
	End Operator

	Private Constructor ComObjectEx
		WLet(FClassName, "ComObjectEx")
		WLet(FProgID, "")
		WLet(FClsid, "")
		FAutoConnect = False
		FEventCount = 0
	End Constructor

	Private Destructor ComObjectEx
		Release()
		WDeAllocate(FProgID)
		WDeAllocate(FClsid)
	End Destructor

	'=== designer contract (ReadProperty / WriteProperty) =======================

	#ifndef ReadProperty_Off
	Private Function ComObjectEx.ReadProperty(PropertyName As String) As Any Ptr
		Select Case LCase(PropertyName)
		Case "progid": Return FProgID
		Case "clsid": Return FClsid
		Case "autoconnect": Return Cast(Any Ptr, @This.FAutoConnect)
		'"connected" is runtime state (a computed property): it has no field to
		'return a pointer to, so it is deliberately not listed here
		Case "onevent": Return Cast(Any Ptr, This.OnEvent)
		Case Else: Return Base.ReadProperty(PropertyName)
		End Select
		Return 0
	End Function
	#endif

	#ifndef WriteProperty_Off
	Private Function ComObjectEx.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		Select Case LCase(PropertyName)
		Case "progid": This.ProgID = QWString(Value)
		Case "clsid": This.Clsid = QWString(Value)
		Case "autoconnect": This.AutoConnect = QBoolean(Value)
		Case "onevent": This.OnEvent = Value
		Case Else: Return Base.WriteProperty(PropertyName, Value)
		End Select
		Return True
	End Function
	#endif

End Namespace
