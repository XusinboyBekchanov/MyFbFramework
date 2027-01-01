'################################################################################
'# com.bi                                                                       #
'#  This file is part of MyFBFramework, Windows only.                           #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                     #
'# built on windows.bi + com.bi only.                                           # 
'################################################################################
#ifndef __FB_Com_HELPER_BI__
#define __FB_Com_HELPER_BI__

#define WIN_INCLUDEALL
#include once "windows.bi"
#include once "win/ole2.bi" 'before oaidl.bi, which needs its types through msxml.bi
#include once "win/oaidl.bi"
#include once "win/oleauto.bi"
#include once "win/ocidl.bi"
#include once "win/shlwapi.bi"
#include once "win/winreg.bi"
#inclib "ole32"
#inclib "oleaut32"
#inclib "shlwapi"
#inclib "advapi32"

' CoGetActiveObject: get running instance from ROT (real export name is GetActiveObject in oleaut32)
Declare Function CoGetActiveObject Lib "oleaut32" Alias "GetActiveObject"(ByVal rclsid As Const GUID Ptr, ByVal pvReserved As Any Ptr, ByVal ppunk As IUnknown Ptr Ptr) As HRESULT

' RegDeleteTreeW/A is not declared in older advapi32 import libraries, so a recursive RegEnumKeyEx + RegDeleteKey replacement is used
Private Function Com_regDeleteTreeA(ByVal hKey As HKEY, ByVal subKey As LPCSTR) As Long
	Dim hSub As HKEY = NULL
	Dim hr As Long = RegOpenKeyExA(hKey, subKey, 0, KEY_ENUMERATE_SUB_KEYS Or KEY_QUERY_VALUE, @hSub)
	If (hr <> ERROR_SUCCESS) Then Return RegDeleteKeyA(hKey, subKey)
	Dim buf As ZString * 261
	Dim bufLen As DWORD = 261
	Dim index As DWORD = 0
	While (RegEnumKeyExA(hSub, index, @buf, @bufLen, NULL, NULL, NULL, NULL) = ERROR_SUCCESS)
		' a deleted key moves the ones after it down: the index advances only past a key that could not be deleted
		If (Com_regDeleteTreeA(hSub, @buf) <> ERROR_SUCCESS) Then index += 1
		bufLen = 261
	Wend
	RegCloseKey(hSub)
	Return RegDeleteKeyA(hKey, subKey)
End Function

' ==================== String <-> BSTR ====================
' A String holds text in the ANSI code page of the system, like everywhere in FreeBASIC:
' characters outside of that code page need a WString. ComArg/ComVal take a WString
' without a loss, and ComVal.ToWString() reads one back.

' Last HRESULT of the most recent Invoke/Get/Exec/InvokeNamed call. Lets callers that used
' Invoke (which returns a ComVal) still check the call's success code the way Exec() used to.
Dim Shared g_comLastHr As Long = 0
' The locale of the calls. English (US), as in VBA: with the locale of the system
' Excel does not know "=SUM(B2:B5)" on a Windows in another language (#NAME?).
Dim Shared ComLocale As LCID = 1033
Private Function ComLastHResult() As Long
	Return g_comLastHr
End Function

Namespace ComImpl

' String -> BSTR (the caller must SysFreeString the result)
Private Function ComToBstr(ByRef s As String) As BSTR
	If (Len(s) = 0) Then Return SysAllocStringLen(NULL, 0)
	Dim As Integer n = MultiByteToWideChar(CP_ACP, 0, StrPtr(s), Len(s), NULL, 0)
	If (n <= 0) Then Return NULL
	Dim As BSTR r = SysAllocStringLen(NULL, n)
	If (r <> NULL) Then MultiByteToWideChar(CP_ACP, 0, StrPtr(s), Len(s), r, n)
	Return r
End Function

' BSTR -> String (code page of the system)
Private Function ComFromBstr(ByVal b As BSTR) As String
	If (b = NULL) Then Return ""
	Dim As Integer nWide = SysStringLen(b)
	If (nWide <= 0) Then Return ""
	Dim As Integer n = WideCharToMultiByte(CP_ACP, 0, b, nWide, NULL, 0, NULL, NULL)
	If (n <= 0) Then Return ""
	Dim As String s = Space(n)
	WideCharToMultiByte(CP_ACP, 0, b, nWide, StrPtr(s), n, NULL, NULL)
	Return s
End Function

' Is the whole text a number as FreeBASIC writes it: 25, -2.5, 1.5e+3, &hFF
Private Function ComIsPlainNum(ByRef s As String) As Boolean
	Dim As Integer i = 1, n = Len(s), nDigits = 0, nDots = 0
	If (n = 0) Then Return False
	If (s[0] = Asc("&")) Then Return True
	If (s[0] = Asc("-")) OrElse (s[0] = Asc("+")) Then i = 2
	While (i <= n)
		Select Case s[i - 1]
			Case Asc("0") To Asc("9")
				nDigits += 1
			Case Asc(".")
				nDots += 1
				If (nDots > 1) Then Return False
			Case Asc("e"), Asc("E"), Asc("d"), Asc("D")
				Exit While
			Case Else
				Return False
		End Select
		i += 1
	Wend
	If (nDigits = 0) Then Return False
	If (i > n) Then Return True
	' the exponent
	i += 1
	If (i <= n) AndAlso ((s[i - 1] = Asc("-")) OrElse (s[i - 1] = Asc("+"))) Then i += 1
	If (i > n) Then Return False
	While (i <= n)
		If (s[i - 1] < Asc("0")) OrElse (s[i - 1] > Asc("9")) Then Return False
		i += 1
	Wend
	Return True
End Function

' Text -> number. Controls write a number the way Windows is set up ("2,5"), as CStr of
' VB6 does, where Val would stop at the comma: such a text is read with the same settings.
Private Function ComTextToNum(ByVal b As BSTR) As Double
	Dim s As String = Trim(ComFromBstr(b))
	If (Len(s) = 0) Then Return 0
	If (ComIsPlainNum(s) = False) Then
		Dim d As Double = 0
		If (VarR8FromStr(b, LOCALE_USER_DEFAULT, 0, @d) = S_OK) Then Return d
	End If
	Return Val(s)
End Function
Private Function ComStrToNum(ByRef s As String) As Double
	Dim b As BSTR = ComToBstr(s)
	Function = ComTextToNum(b)
	SysFreeString(b)
End Function
End Namespace

' ==================== VARIANT reading ====================

' Forward declaration (needed by VarToStr; FB requires declaration before use)
Declare Function ComTryDefault(ByRef v As VARIANT, ByRef outV As VARIANT) As Boolean
Declare Function ComVarToText(ByRef v As VARIANT) As String

' Get a string (VT_BSTR / VT_BSTR|VT_BYREF, numbers converted to text)
' Fallback: types not handled above, such as VT_DATE/VT_CY/VT_DECIMAL, go through VariantChangeType to BSTR
' (the date string follows the system locale, matching VBA CStr behavior)
Private Function VarToNum(ByRef v As VARIANT) As Double
	' a reference (VT_BYREF, arguments of the events): read the value behind it
	If ((v.vt And VT_BYREF) <> 0) Then
		Dim refVal As VARIANT, refNum As Double = 0
		VariantInit(@refVal)
		If (VariantCopyInd(@refVal, @v) = S_OK) Then refNum = VarToNum(refVal)
		VariantClear(@refVal)
		Return refNum
	End If
	Select Case v.vt
		Case VT_EMPTY, VT_NULL
			Return 0
		Case VT_I1
			Return Cast(Byte, v.bVal)
		Case VT_I2
			Return v.iVal
		Case VT_I4, VT_INT
			Return v.lVal
		Case VT_I8
			Return v.llVal
		Case VT_UI1
			Return v.bVal
		Case VT_UI2
			Return v.uiVal
		Case VT_UI4, VT_UINT
			Return v.ulVal
		Case VT_UI8
			Return v.ullVal
		Case VT_R4
			Return v.fltVal
		Case VT_R8
			Return v.dblVal
		Case VT_BOOL
			Return IIf(v.boolVal <> 0, -1, 0)
		Case VT_BSTR
			Return ComImpl.ComTextToNum(v.bstrVal)
		Case VT_ERROR
			Return v.scode
		Case VT_DATE
			Return v.date
		Case VT_CY
			Return v.cyVal.int64 / 10000.0
		Case VT_DECIMAL
			Dim t As VARIANT, decNum As Double = 0
			VariantInit(@t)
			If (VariantChangeType(@t, @v, 0, VT_R8) = S_OK) Then decNum = t.dblVal
			VariantClear(@t)
			Return decNum
	End Select
	' object result: implicitly evaluate the default member (VBA behavior)
	Dim dv As VARIANT, defNum As Double = 0
	If (ComTryDefault(v, dv)) Then defNum = VarToNum(dv)
	VariantClear(@dv)
	Return defNum
End Function
Private Function VarToStr(ByRef v As VARIANT) As String
	If ((v.vt And VT_BYREF) <> 0) Then
		Dim refVal As VARIANT, refTxt As String
		VariantInit(@refVal)
		If (VariantCopyInd(@refVal, @v) = S_OK) Then refTxt = VarToStr(refVal)
		VariantClear(@refVal)
		Return refTxt
	End If
	Select Case v.vt
		Case VT_BSTR
			Return ComImpl.ComFromBstr(v.bstrVal)
		Case VT_EMPTY, VT_NULL
			Return ""
		Case VT_I2, VT_I4, VT_I8, VT_UI1, VT_UI2, VT_UI4, VT_R4, VT_R8, VT_BOOL, VT_ERROR
			Return Str(VarToNum(v))
	End Select
	' object result: implicitly evaluate the default member (VBA print obj / CStr(obj) behavior)
	Dim dv As VARIANT
	If (ComTryDefault(v, dv)) Then
		Function = VarToStr(dv)
	Else
		Function = ComVarToText(v)
	End If
	VariantClear(@dv)
End Function

' Generic VARIANT -> text: VariantChangeType(VT_BSTR) fallback (DATE/CY/DECIMAL etc.)
Private Function ComVarToText(ByRef v As VARIANT) As String
	Dim t As VARIANT
	VariantInit(@t)
	If (VariantChangeType(@t, @v, 0, VT_BSTR) = S_OK) Then
		If (t.vt = VT_BSTR) AndAlso (t.bstrVal <> NULL) Then
			Function = ComImpl.ComFromBstr(t.bstrVal)
		End If
	End If
	VariantClear(@t)
End Function

' Get a number (numbers / booleans / numeric strings are all converted to double)

' Get an integer
Private Function VarToInt(ByRef v As VARIANT) As Long
	' through LongInt: an unsigned 32-bit value (a color, a handle) keeps its bits
	Return Cast(Long, Cast(LongInt, VarToNum(v)))
End Function

' Get a longint (VT_I8)
Private Function VarToInt64(ByRef v As VARIANT) As LongInt
	If (v.vt = VT_I8) OrElse (v.vt = VT_UI8) Then Return v.llVal
	Return Cast(LongInt, VarToNum(v))
End Function

' Get a boolean
Private Function VarToBool(ByRef v As VARIANT) As Boolean
	If (v.vt = VT_BSTR) Then
		Dim txt As String = LCase(Trim(ComImpl.ComFromBstr(v.bstrVal)))
		If (txt = "true") Then Return True
		Return (ComImpl.ComTextToNum(v.bstrVal) <> 0)
	End If
	Return (VarToNum(v) <> 0)
End Function

' ---- VARIANT accessors: symmetric aliases (the type is obvious at a glance) ----

' Original name kept (backward compatible, returns the raw pointer)
Private Function VarToObj(ByRef v As VARIANT) As IDispatch Ptr
	If (v.vt = VT_DISPATCH) Then Return v.pdispVal
	If (v.vt = VT_UNKNOWN) Then Return Cast(IDispatch Ptr, v.punkVal)
	Return NULL
End Function

' VARIANT type name (for debugging)
Private Function VarTypeName(ByVal v As VARIANT) As String
	Select Case v.vt
		Case VT_EMPTY: Return "EMPTY"
		Case VT_NULL: Return "NULL"
		Case VT_I2: Return "I2"
		Case VT_I4: Return "I4"
		Case VT_I8: Return "I8"
		Case VT_UI1: Return "UI1"
		Case VT_UI4: Return "UI4"
		Case VT_R4: Return "R4"
		Case VT_R8: Return "R8"
		Case VT_BOOL: Return "BOOL"
		Case VT_BSTR: Return "BSTR"
		Case VT_DATE: Return "DATE"
		Case VT_CY: Return "CY"
		Case VT_DECIMAL: Return "DECIMAL"
		Case VT_DISPATCH: Return "DISPATCH"
		Case VT_UNKNOWN: Return "UNKNOWN"
		Case VT_ERROR: Return "ERROR"
		Case VT_BSTR Or VT_BYREF: Return "BSTR|BYREF"
		Case VT_VARIANT Or VT_BYREF: Return "VARIANT|BYREF"
		Case VT_I4 Or VT_BYREF: Return "I4|BYREF"
	End Select
	Return "&h" & Hex(v.vt)
End Function

' ==================== Error information ====================

Type ComErrorInfo
	hr As HRESULT
	scode As HRESULT
	wCode As UShort
	description As String
	source As String
	helpFile As String
End Type

' Result of the most recent call (detailed fields are filled on DISP_E_EXCEPTION)
Dim Shared ComLastError As ComErrorInfo

' ==================== Raising on failure (error callback) ====================
' FB has no exceptions, so raising is implemented as: with ComThrowOnError enabled, every failed call
' (Invoke/Get/Put/named arguments/enumeration returning non-S_OK) invokes ComErrorCallback.
' The callback may inspect ComLastError / hr; by default (no callback registered) failures are only recorded, as in older versions.
' Typical use: after ComSetThrowOnError(true) + ComSetErrorHandler(@onError),
' any failure triggers onError; print inside onError and end the program, much like a VBA Err raise.
Type ComErrorHandler As Sub(ByVal hr As HRESULT, ByRef info As ComErrorInfo, ByVal user As Any Ptr)
Dim Shared ComThrowOnError As Boolean = False
Dim Shared ComErrorCallback As ComErrorHandler = NULL
Dim Shared ComErrorCallbackUser As Any Ptr = NULL

Private Sub ComSetThrowOnError(ByVal enabled As Boolean)
	ComThrowOnError = enabled
End Sub

Private Sub ComSetErrorHandler(ByVal h As ComErrorHandler, ByVal user As Any Ptr = NULL)
	ComErrorCallback = h
	ComErrorCallbackUser = user
End Sub

' ============================================================================
' ComErr: a VBA-like Err object (avoids clashing with the FB built-in Err()) - forward declared for ComRaiseError
' ============================================================================
Type ComErrType
	Number As Long
	Description As String
	Source As String
	Declare Sub Clear()
	Declare Sub Raise(ByVal num As Long, ByVal src As String = "", ByVal desc As String = "")
End Type

Private Sub ComErrType.Clear()
	This.Number = 0
	This.Description = ""
	This.Source = ""
End Sub

Private Sub ComErrType.Raise(ByVal num As Long, ByVal src As String = "", ByVal desc As String = "")
	This.Number = num
	This.Description = desc
	This.Source = src
End Sub

Dim Shared ComErr As ComErrType

Private Sub ComErrRecord(ByVal hr As HRESULT, ByVal src As String = "", ByVal desc As String = "")
	ComErr.Number = hr
	ComErr.Description = desc
	ComErr.Source = src
End Sub

' Fire the failure callback (called by ComImpl and by each failure point; does nothing when disabled)
Private Sub ComRaiseError(ByVal hr As HRESULT)
	If (ComThrowOnError) AndAlso (ComErrorCallback <> NULL) Then
		ComErrorCallback(hr, ComLastError, ComErrorCallbackUser)
	End If
	' in OnErrorResumeNext mode also record into ComErr (for explicit checks)
	If (ComThrowOnError = False) Then
		ComErrRecord(hr, "", "")
	End If
End Sub


' ============================================================================
' OnErrorResumeNext / OnErrorGoto0 macros
'   OnErrorResumeNext: later failures are not raised, they are recorded in ComErr (check ComErr.Number explicitly)
'   OnErrorGoto0: restore the default (failures trigger the callback / ComRaiseError)
Private Sub OnErrorResumeNext()
	ComSetThrowOnError(False)
	ComErr.Clear()
End Sub
Private Sub OnErrorGoto0()
	ComSetThrowOnError(True)
End Sub


' ============================================================================
' Member dispatch: name -> DISPID
' ============================================================================

Namespace ComImpl

' Member name -> DISPID (DISPID_UNKNOWN: no such member).
' The result is not cached by the address of the object: COM gives the address of a
' released object to the next one, which can be of another type.
Private Function Com_memberId(ByVal o As IDispatch Ptr, ByRef pname As String) As DISPID
	Dim As DISPID id = DISPID_UNKNOWN
	If (o = NULL) Then Return id
	Dim As WString * 256 w
	w = pname
	Dim As LPOLESTR names(0) = { @w }
	If (o->lpVtbl->GetIDsOfNames(o, @IID_NULL, @names(0), 1, LOCALE_SYSTEM_DEFAULT, @id) <> S_OK) Then Return DISPID_UNKNOWN
	Return id
End Function

' Generic Invoke (pArgs is already in rgvarg reverse order: the first argument sits at the end of the array)
Private Function Com_invoke(ByVal o As IDispatch Ptr, ByVal memid As DISPID, ByVal flags As UINT, ByVal pArgs As VARIANT Ptr, ByVal nArgs As ULong, ByVal pResult As VARIANT Ptr) As HRESULT
	ComLastError.hr = S_OK
	ComLastError.scode = 0
	ComLastError.wCode = 0
	ComLastError.description = ""
	ComLastError.source = ""
	ComLastError.helpFile = ""
	Dim As DISPPARAMS dp
	dp.cArgs = nArgs
	dp.cNamedArgs = 0
	dp.rgdispidNamedArgs = NULL
	dp.rgvarg = IIf(nArgs > 0, pArgs, Cast(VARIANT Ptr, NULL))
	Dim As DISPID idPut = DISPID_PROPERTYPUT
	If (flags And (DISPATCH_PROPERTYPUT Or DISPATCH_PROPERTYPUTREF)) Then
		dp.cNamedArgs = 1
		dp.rgdispidNamedArgs = @idPut
	End If
	Dim As EXCEPINFO ex
	Dim As UINT uErr
	Dim As HRESULT hr = o->lpVtbl->Invoke(o, memid, @IID_NULL, ComLocale, flags, @dp, pResult, @ex, @uErr)
	If (hr = DISP_E_EXCEPTION) Then
		ComLastError.hr = hr
		ComLastError.scode = ex.scode
		ComLastError.wCode = ex.wCode
		ComLastError.description = ComFromBstr(ex.bstrDescription)
		ComLastError.source = ComFromBstr(ex.bstrSource)
		ComLastError.helpFile = ComFromBstr(ex.bstrHelpFile)
		SysFreeString(ex.bstrDescription)
		SysFreeString(ex.bstrSource)
		SysFreeString(ex.bstrHelpFile)
	End If
	If (hr <> S_OK) Then ComRaiseError(hr)
	Return hr
End Function
End Namespace

' ============================================================================
' Implicit evaluation of an object default member (VBA behavior: print obj / n = obj takes .Value and so on)
'   when v is a VT_DISPATCH/VT_UNKNOWN object it is evaluated once with DISPID_VALUE(0)+PROPERTYGET;
'   on success (non-empty result) it returns true and outV carries the result; otherwise outV is an empty VARIANT.
'   gComDefDepth limits the recursion depth to prevent infinite loops on self-referencing default members.
' ============================================================================
Private Dim Shared gComDefDepth As Long = 0

Private Function ComTryDefault(ByRef v As VARIANT, ByRef outV As VARIANT) As Boolean
	VariantInit(@outV)
	Function = False
	If (gComDefDepth >= 2) Then Exit Function
	Dim d As IDispatch Ptr = NULL
	If ((v.vt = VT_DISPATCH) OrElse (v.vt = VT_UNKNOWN)) Then d = VarToObj(v)
	If (d = NULL) Then Exit Function
	' implicit evaluation must not produce error side effects: save and suppress the error callback/record, then restore
	Dim savedCb As ComErrorHandler = ComErrorCallback
	Dim savedUser As Any Ptr = ComErrorCallbackUser
	Dim savedThrow As Boolean = ComThrowOnError
	ComErrorCallback = NULL : ComThrowOnError = True   ' makes RaiseError a no-op
	gComDefDepth += 1
	ComImpl.Com_invoke(d, 0, DISPATCH_PROPERTYGET, NULL, 0, @outV)
	If ((outV.vt And VT_TYPEMASK) = VT_EMPTY) Then
		' the default member may be a Function: combined flags -> retry step by step with pure METHOD (VBScript-like classes accept only pure METHOD)
		VariantClear(@outV)
		ComImpl.Com_invoke(d, 0, DISPATCH_METHOD Or DISPATCH_PROPERTYGET, NULL, 0, @outV)
		If ((outV.vt And VT_TYPEMASK) = VT_EMPTY) Then
			VariantClear(@outV)
			ComImpl.Com_invoke(d, 0, DISPATCH_METHOD, NULL, 0, @outV)
		End If
	End If
	gComDefDepth -= 1
	ComErrorCallback = savedCb : ComErrorCallbackUser = savedUser : ComThrowOnError = savedThrow
	Dim gotValue As Boolean = ((outV.vt And VT_TYPEMASK) <> VT_EMPTY)
	If (gotValue = False) Then VariantClear(@outV)
	Return gotValue
End Function

' ==================== Object creation / lifetime ====================

Namespace ComImpl

' CLSID -> IDispatch
Private Function ComCreateClsid(ByVal clsid As GUID) As IDispatch Ptr
	Dim As IDispatch Ptr p = NULL
	If (CoCreateInstance(@clsid, NULL, CLSCTX_INPROC_SERVER Or CLSCTX_LOCAL_SERVER, @IID_IDispatch, @p) <> S_OK) Then Return NULL
	Return p
End Function

' ProgID -> IDispatch (e.g. "MSScriptControl.ScriptControl", "Excel.Application")
Private Function ComCreate(ByVal progid As String) As IDispatch Ptr
	Dim As CLSID clsid
	Dim As WString*128 w
	w = progid
	If (CLSIDFromProgID(@w, @clsid) <> S_OK) Then Return NULL
	Return ComCreateClsid(clsid)
End Function

' Release the object
Private Function ComCreateFromClsidStr(ByVal clsidStr As String) As IDispatch Ptr
	If (Len(clsidStr) = 0) Then Return NULL
	Dim c As CLSID
	Dim wsClsid As WString * 64
	wsClsid = clsidStr
	If (CLSIDFromString(@wsClsid, @c) <> S_OK) Then Return NULL
	Return ComCreateClsid(c)
End Function

' Release the object
Private Sub ComRelease(ByVal o As IDispatch Ptr)
	If (o <> NULL) Then o->lpVtbl->Release(o)
End Sub
End Namespace


' True after ComUninit: the servers are unloaded, an object that is still held by a
' ComVal of the main module must not be released any more
Dim Shared gComClosed As Boolean = False

Private Function ComInit() As HRESULT
	gComClosed = False
	Return CoInitializeEx(NULL, COINIT_APARTMENTTHREADED)
End Function

' Release every live ComObject (defined in the generated tail section, see the ComRegNode registry)
Declare Sub ComAutoReleaseAll()
' Release the arguments kept by the [] chains
Declare Sub ComChainArgsClear()

' OCX host cleanup callback (registered automatically when ocxhost.bi loads; NULL and safely skipped when ocxhost.bi is not loaded)
Dim Shared g_Com_ocxCleanup As Sub(ByVal As Any Ptr) = NULL

' --- event adapter registry (used by ComEvtBind/ComEvtBindAll/ComEvtConnect macros) ---
Private Type _ComEvtEntry
	handler As Any Ptr
End Type
Private Dim Shared _comEvtTable(Any) As _ComEvtEntry
Private Dim Shared _comEvtN As Long = 0
Private Dim Shared _comEvtCbTable(Any) As _ComEvtEntry
Private Dim Shared _comEvtCbN As Long = 0

Private Sub ComUninit()
		ComAutoReleaseAll()
		ComChainArgsClear()
		gComClosed = True
		' clean up the event adapter table (prevents memory leaks)
		Erase _comEvtTable
		_comEvtN = 0
		Erase _comEvtCbTable
		_comEvtCbN = 0
		CoUninitialize()
	End Sub


' ============================================================================

' ==================== Events (connection points) ====================
'
' Two binding styles (dispid constants come from the tlb2-generated header, e.g. vsflexgrid.bi):
'
' A. Table driven (recommended): each event gets its own handler, no big select-case
'
'   #include once "com.bi"
'   #include once "vsflexgrid.bi"
'
'   dim shared grid as IDispatch ptr            ' global, for use by the callback
'   declare sub OnClick(byval nargs as long, byval args as VARIANT ptr ptr, _
'                       byval pResult as VARIANT ptr, byval user as any ptr)
'
'   sub OnClick(byval nargs as long, ...)       ' receives only the arguments of Click itself
'       print "Click at row=" & VarToInt(args(0)) & " col=" & VarToInt(args(1))
'   end sub
'
'   dim binds(0 to 1) as ComEventBind
'   binds(0).dispid = DISPID__IVSFlexGridEvents_Click
'   binds(0).handler = @OnClick
'   binds(1).dispid = DISPID__IVSFlexGridEvents_SelChange_
'   binds(1).handler = @OnSelChange
'   dim conn as ComEventConn ptr = ComEventBindAll(grid, @IID__IVSFlexGridEvents, @binds(0), 2)
'   ComEventDisconnect(conn)
'
' B. Single callback: all events go to one function that does its own select case on dispid
'
'   dim conn as ComEventConn ptr = ComEventConnect(grid, @IID__IVSFlexGridEvents, @OnGridEvent, NULL)
'
' Notes:
'   - args(i) points at the i-th argument (natural order, i=0 is the first); arguments are valid only during the callback.
'   - byref arguments (such as Cancel in Before* events) can be written and are passed back to the control.
'   - pResult points at the return value slot (non-NULL when the control expects a result, e.g. Cmp of the Compare event).
'   - the 5th parameter of ComEventBindAll, fallback, takes a ComEventCallback;
'     events that are not in the table are routed to it (pass NULL to ignore unbound events).

' Event callback prototype
Type ComEventCallback As Sub(ByVal DISPID As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr, ByVal user As Any Ptr)

' Handler prototype for a single event: no dispid, it receives only that event's own arguments
Type ComEventHandler As Sub(ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr, ByVal user As Any Ptr)

' Event binding entry: one dispid maps to one handler (+ a user value private to that binding)
Type ComEventBind
	dispid As Long
	handler As ComEventHandler
	user As Any Ptr
End Type

' Event sink (IDispatch implementation): the control calls back here and the call is forwarded to ComEventCallback
Type ComSink As ComSink_
Type ComSinkVtbl
	QueryInterface As Function(ByVal p As ComSink Ptr, ByVal riid As Const GUID Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	AddRef As Function(ByVal p As ComSink Ptr) As ULong
	Release As Function(ByVal p As ComSink Ptr) As ULong
	GetTypeInfoCount As Function(ByVal p As ComSink Ptr, ByVal pct As UINT Ptr) As HRESULT
	GetTypeInfo As Function(ByVal p As ComSink Ptr, ByVal iTInfo As UINT, ByVal lcid As LCID, ByVal ppT As ITypeInfo Ptr Ptr) As HRESULT
	GetIDsOfNames As Function(ByVal p As ComSink Ptr, ByVal riid As Const GUID Ptr, ByVal rgsz As LPOLESTR Ptr, ByVal c As UINT, ByVal lcid As LCID, ByVal rgid As Long Ptr) As HRESULT
	Invoke As Function(ByVal p As ComSink Ptr, ByVal dispid As Long, ByVal riid As Const GUID Ptr, ByVal lcid As LCID, ByVal wFlags As UShort, ByVal dp As DISPPARAMS Ptr, ByVal pvr As VARIANT Ptr, ByVal pex As EXCEPINFO Ptr, ByVal puErr As UINT Ptr) As HRESULT
End Type
Type ComSink_
	vtbl As ComSinkVtbl Ptr
	refs As Long
	cb As ComEventCallback
	user As Any Ptr
	iid As GUID
	binds As ComEventBind Ptr
	nbinds As Long
End Type

' Event connection record
Type ComEventConn
	src As IDispatch Ptr
	cp As IConnectionPoint Ptr
	sink As ComSink Ptr
	cookie As Long
End Type

Namespace ComImpl

' GUID comparison (avoids depending on the IsEqualGUID macro)
Private Function ComGuidEq(ByVal a As Const GUID Ptr, ByVal b As Const GUID Ptr) As Boolean
	If (a = NULL) OrElse (b = NULL) Then Return False
	Return (a->Data1 = b->Data1) AndAlso (a->Data2 = b->Data2) AndAlso (a->Data3 = b->Data3) AndAlso (a->Data4(0) = b->Data4(0)) AndAlso (a->Data4(1) = b->Data4(1)) AndAlso (a->Data4(2) = b->Data4(2)) AndAlso (a->Data4(3) = b->Data4(3)) AndAlso (a->Data4(4) = b->Data4(4)) AndAlso (a->Data4(5) = b->Data4(5)) AndAlso (a->Data4(6) = b->Data4(6)) AndAlso (a->Data4(7) = b->Data4(7))
End Function

Private Function Sink_qi(ByVal p As ComSink Ptr, ByVal riid As Const GUID Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	*ppv = NULL
	If (ComGuidEq(riid, @IID_IUnknown)) OrElse (ComGuidEq(riid, @IID_IDispatch)) OrElse (ComGuidEq(riid, @p->iid)) Then
		p->refs += 1
		*ppv = p
		Return S_OK
	End If
	Return E_NOINTERFACE
End Function

Private Function Sink_addref(ByVal p As ComSink Ptr) As ULong
	p->refs += 1
	Return p->refs
End Function

Private Function Sink_release(ByVal p As ComSink Ptr) As ULong
	p->refs -= 1
	If (p->refs <= 0) Then
		Deallocate(p)
		Return 0
	End If
	Return p->refs
End Function

Private Function Sink_gtc(ByVal p As ComSink Ptr, ByVal pct As UINT Ptr) As HRESULT
	*pct = 0
	Return S_OK
End Function

Private Function Sink_gt(ByVal p As ComSink Ptr, ByVal iTInfo As UINT, ByVal lcid As LCID, ByVal ppT As ITypeInfo Ptr Ptr) As HRESULT
	*ppT = NULL
	Return E_NOTIMPL
End Function

Private Function Sink_gidn(ByVal p As ComSink Ptr, ByVal riid As Const GUID Ptr, ByVal rgsz As LPOLESTR Ptr, ByVal c As UINT, ByVal lcid As LCID, ByVal rgid As Long Ptr) As HRESULT
	Return DISP_E_UNKNOWNNAME
End Function

Private Function Sink_find(ByVal p As ComSink Ptr, ByVal dispid As Long) As ComEventBind Ptr
	If (p->binds = NULL) Then Return NULL
	Dim i As Long
	For i = 0 To p->nbinds - 1
		If (p->binds[i].dispid = dispid) Then Return @p->binds[i]
	Next
	Return NULL
End Function

Private Function Sink_invoke(ByVal p As ComSink Ptr, ByVal dispid As Long, ByVal riid As Const GUID Ptr, ByVal lcid As LCID, ByVal wFlags As UShort, ByVal dp As DISPPARAMS Ptr, ByVal pvr As VARIANT Ptr, ByVal pex As EXCEPINFO Ptr, ByVal puErr As UINT Ptr) As HRESULT
	Dim n As Long = 0
	If (dp <> NULL) Then n = Cast(Long, dp->cArgs)
	Dim b As ComEventBind Ptr = Sink_find(p, dispid)
	If (b <> NULL) Then
		' this event has its own binding: call only its own handler, not the common callback
		If (b->handler <> NULL) Then
			If (n > 0) Then
				' rgvarg is reversed (the last argument is at rgvarg[0]); convert it to a natural-order pointer array
				Dim argp(0 To n - 1) As VARIANT Ptr
				Dim i As Long
				For i = 0 To n - 1
					argp(i) = @dp->rgvarg[n - 1 - i]
				Next
				b->handler(n, @argp(0), pvr, b->user)
			Else
				b->handler(0, NULL, pvr, b->user)
			End If
		End If
		Return S_OK
	End If
	If (p->cb = NULL) Then Return S_OK
	If (n > 0) Then
		' rgvarg is reversed (the last argument is at rgvarg[0]); convert it to a natural-order pointer array
		Dim argp(0 To n - 1) As VARIANT Ptr
		Dim i As Long
		For i = 0 To n - 1
			argp(i) = @dp->rgvarg[n - 1 - i]
		Next
		p->cb(dispid, n, @argp(0), pvr, p->user)
	Else
		p->cb(dispid, 0, NULL, pvr, p->user)
	End If
	Return S_OK
End Function

' sink vtable (filled once at run time)
Dim Shared gComSinkVtbl As ComSinkVtbl
Dim Shared gComSinkVtblInit As Boolean

Private Sub Com_sinkVtblInit()
	If (gComSinkVtblInit) Then Return
	gComSinkVtbl.QueryInterface = @Sink_qi
	gComSinkVtbl.AddRef = @Sink_addref
	gComSinkVtbl.Release = @Sink_release
	gComSinkVtbl.GetTypeInfoCount = @Sink_gtc
	gComSinkVtbl.GetTypeInfo = @Sink_gt
	gComSinkVtbl.GetIDsOfNames = @Sink_gidn
	gComSinkVtbl.Invoke = @Sink_invoke
	gComSinkVtblInit = True
End Sub

' Connect an event source: riid is the source event interface (an IID_* from the tlb2-generated header), cb is the callback
' returns a connection handle on success (pass it to ComEventDisconnect), NULL on failure
Private Function ComEventConnect(ByVal src As IDispatch Ptr, ByVal riid As Const GUID Ptr, ByVal cb As ComEventCallback, ByVal user As Any Ptr = NULL) As ComEventConn Ptr
	If (src = NULL) Then Return NULL
	Dim cpc As IConnectionPointContainer Ptr = NULL
	If (src->lpVtbl->QueryInterface(src, @IID_IConnectionPointContainer, @cpc) <> S_OK) Then Return NULL
	Dim cp As IConnectionPoint Ptr = NULL
	If (cpc->lpVtbl->FindConnectionPoint(cpc, riid, @cp) <> S_OK) Then
		cpc->lpVtbl->Release(cpc)
		Return NULL
	End If
	cpc->lpVtbl->Release(cpc)
	Com_sinkVtblInit()
	Dim s As ComSink Ptr = CAllocate(Len(ComSink))
	s->vtbl = @gComSinkVtbl
	s->refs = 1
	s->cb = cb
	s->user = user
	s->iid = *riid
	Dim dw As Long = 0
	If (cp->lpVtbl->Advise(cp, Cast(IUnknown Ptr, s), @dw) <> S_OK) Then
		Deallocate(s)
		cp->lpVtbl->Release(cp)
		Return NULL
	End If
	Dim c As ComEventConn Ptr = CAllocate(Len(ComEventConn))
	c->src = src
	src->lpVtbl->AddRef(src)
	c->cp = cp
	c->sink = s
	c->cookie = dw
	Return c
End Function

' ============================================================
' Generic event binding (table driven): each event gets its own handler instead of one big callback
'
' Usage:
'   declare sub onGridClick(byval nargs as long, byval args as VARIANT ptr ptr, _
'                           byval pResult as VARIANT ptr, byval user as any ptr)
'
'   sub onGridClick(byval nargs as long, ...)
'       ' args(0..) are that event's own arguments (natural order)
'   end sub
'
'   dim binds(0 to 1) as ComEventBind
'   binds(0).dispid = DISPID__IVSFlexGridEvents_Click
'   binds(0).handler = @onGridClick
'   binds(1).dispid = DISPID__IVSFlexGridEvents_SelChange_
'   binds(1).handler = @onSelChange
'   gConn = ComEventBindAll(disp, @IID__IVSFlexGridEvents, @binds(0), 2, @fallbackCb)
'
' Notes:
'   - a matched event only calls its own handler; unmatched ones (or binds = NULL) go to fallback
'     (a ComEventCallback, pass NULL to ignore them).
'   - each binding entry has its own user value, passed to that handler.
'   - returns a connection handle, disconnect it with ComEventDisconnect (the table is copied internally and freed on disconnect).
' ============================================================

' Copy the binding table into the sink and establish the connection; binds may be NULL, nb is the entry count
Private Function ComEventBindAll(ByVal src As IDispatch Ptr, ByVal riid As Const GUID Ptr, ByVal binds As ComEventBind Ptr, ByVal nb As Long, ByVal fallback As ComEventCallback = NULL) As ComEventConn Ptr
	If (src = NULL) Then Return NULL
	If (binds = NULL) OrElse (nb <= 0) Then
		Return ComEventConnect(src, riid, fallback)
	End If
	Dim cpc As IConnectionPointContainer Ptr = NULL
	If (src->lpVtbl->QueryInterface(src, @IID_IConnectionPointContainer, @cpc) <> S_OK) Then Return NULL
	Dim cp As IConnectionPoint Ptr = NULL
	If (cpc->lpVtbl->FindConnectionPoint(cpc, riid, @cp) <> S_OK) Then
		cpc->lpVtbl->Release(cpc)
		Return NULL
	End If
	cpc->lpVtbl->Release(cpc)
	Com_sinkVtblInit()
	Dim s As ComSink Ptr = CAllocate(Len(ComSink))
	s->vtbl = @gComSinkVtbl
	s->refs = 1
	s->cb = fallback
	s->user = NULL
	s->iid = *riid
	Dim i As Long
	For i = 0 To nb - 1
		If (binds[i].handler <> NULL) Then
			If (s->binds = NULL) Then
				s->binds = CAllocate(nb * Len(ComEventBind))
				s->nbinds = nb
			End If
			s->binds[i] = binds[i]
		End If
	Next
	Dim dw As Long = 0
	If (cp->lpVtbl->Advise(cp, Cast(IUnknown Ptr, s), @dw) <> S_OK) Then
		If (s->binds <> NULL) Then Deallocate(s->binds)
		Deallocate(s)
		cp->lpVtbl->Release(cp)
		Return NULL
	End If
	Dim c As ComEventConn Ptr = CAllocate(Len(ComEventConn))
	c->src = src
	src->lpVtbl->AddRef(src)
	c->cp = cp
	c->sink = s
	c->cookie = dw
	Return c
End Function

' Append or update one event binding on an existing connection (used by ComEventHub.Bind for incremental binding)
Private Function ComEventSinkAddBind(ByVal c As ComEventConn Ptr, ByVal dispid As Long, ByVal handler As ComEventHandler, ByVal user As Any Ptr = NULL) As Boolean
	If (c = NULL) OrElse (c->sink = NULL) OrElse (handler = NULL) Then Return False
	Dim s As ComSink Ptr = c->sink
	Dim i As Long
	For i = 0 To s->nbinds - 1
		If (s->binds[i].dispid = dispid) Then
			s->binds[i].handler = handler
			s->binds[i].user = user
			Return True
		End If
	Next
	Dim ncap As Long = IIf(s->nbinds = 0, 4, s->nbinds * 2)
	Dim nt As ComEventBind Ptr = CAllocate(ncap * Len(ComEventBind))
	If (s->binds <> NULL) Then
		For i = 0 To s->nbinds - 1
			nt[i] = s->binds[i]
		Next
		Deallocate(s->binds)
	End If
	s->binds = nt
	nt[s->nbinds].dispid = dispid
	nt[s->nbinds].handler = handler
	nt[s->nbinds].user = user
	s->nbinds += 1
	Return True
End Function

' Disconnect the event connection and release it
Private Sub ComEventDisconnect(ByVal c As ComEventConn Ptr)
	If (c = NULL) Then Return
	If (c->cp <> NULL) Then
		c->cp->lpVtbl->Unadvise(c->cp, c->cookie)
		c->cp->lpVtbl->Release(c->cp)
	End If
	If (c->src <> NULL) Then c->src->lpVtbl->Release(c->src)
	If (c->sink <> NULL) Then
		If (c->sink->binds <> NULL) Then Deallocate(c->sink->binds)
		Sink_release(c->sink)
	End If
	Deallocate(c)
End Sub
End Namespace

' ============================================================================
' IRecordInfo support (VT_RECORD / UDT marshalling)
' ============================================================================
' Already declared in oaidl.bi / oleauto.bi:
' declare function GetRecordInfoFromTypeInfo lib "oleaut32.dll" alias "GetRecordInfoFromTypeInfo" (byval pTypeInfo as ITypeInfo ptr, byref ppRecInfo as IRecordInfo ptr) as HRESULT
' declare function GetRecordInfoFromGuids lib "oleaut32.dll" alias "GetRecordInfoFromGuids" (byval riid as const GUID ptr, byval lcid as LCID, byval wMajorVer as USHORT, byval wMinorVer as USHORT, byval rguid as const GUID ptr, byref ppRecInfo as IRecordInfo ptr) as HRESULT

Namespace ComImpl

' Get IRecordInfo from ITypeInfo
Private Function ComImpl_GetRecordInfoFromTypeInfo(ByVal pTypeInfo As ITypeInfo Ptr, ByRef ppRecInfo As IRecordInfo Ptr) As HRESULT
	If (pTypeInfo = NULL) Then Return E_INVALIDARG
	Dim hr As HRESULT
	hr = GetRecordInfoFromTypeInfo(pTypeInfo, @ppRecInfo)
	Return hr
End Function

' Get IRecordInfo from a GUID
' Note: GetRecordInfoFromGuids takes 6 parameters: rGuidTypeLib, uVerMajor, uVerMinor, lcid, rGuidTypeInfo, ppRecInfo
Private Function ComImpl_GetRecordInfoFromGuids(ByVal rGuidTypeLib As Const GUID Ptr, ByVal rGuidTypeInfo As Const GUID Ptr, ByVal lcid As LCID, ByVal wMajor As UShort, ByVal wMinor As UShort, ByRef ppRecInfo As IRecordInfo Ptr) As HRESULT
	Dim hr As HRESULT = GetRecordInfoFromGuids(rGuidTypeLib, wMajor, wMinor, lcid, rGuidTypeInfo, @ppRecInfo)
	Return hr
End Function

' ============================================================================
' UDT marshalling helpers
' ============================================================================
' UDT packing: UDT struct -> VARIANT (VT_RECORD)
Private Function ComRecordPut(ByRef recInfo As IRecordInfo Ptr, ByVal pvData As Any Ptr, ByRef v As VARIANT) As HRESULT
	If (recInfo = NULL) OrElse (pvData = NULL) Then Return E_INVALIDARG
	Dim hr As HRESULT
	VariantInit(@v)
	v.vt = VT_RECORD
	v.pvRecord = pvData
	v.pRecInfo = recInfo
	If (recInfo <> NULL) Then
		recInfo->lpVtbl->AddRef(recInfo)
	End If
	Return S_OK
End Function

' UDT unpacking: VARIANT (VT_RECORD) -> UDT struct
Private Function ComRecordGet(ByRef v As VARIANT, ByVal pvData As Any Ptr) As HRESULT
	If (v.vt <> VT_RECORD) OrElse (v.pRecInfo = NULL) OrElse (pvData = NULL) Then Return E_INVALIDARG
	Dim hr As HRESULT
	hr = v.pRecInfo->lpVtbl->RecordCopy(v.pRecInfo, v.pvRecord, pvData)
	Return hr
End Function

' UDT init
Private Function ComRecordInit(ByRef recInfo As IRecordInfo Ptr, ByVal pvData As Any Ptr) As HRESULT
	If (recInfo = NULL) OrElse (pvData = NULL) Then Return E_INVALIDARG
	Return recInfo->lpVtbl->RecordInit(recInfo, pvData)
End Function

' UDT clear
Private Function ComRecordClear(ByRef recInfo As IRecordInfo Ptr, ByVal pvData As Any Ptr) As HRESULT
	If (recInfo = NULL) OrElse (pvData = NULL) Then Return E_INVALIDARG
	Return recInfo->lpVtbl->RecordClear(recInfo, pvData)
End Function

' UDT copy
Private Function ComRecordCopy(ByRef recInfo As IRecordInfo Ptr, ByVal pvExisting As Any Ptr, ByVal pvNew As Any Ptr) As HRESULT
	If (recInfo = NULL) OrElse (pvExisting = NULL) OrElse (pvNew = NULL) Then Return E_INVALIDARG
	Return recInfo->lpVtbl->RecordCopy(recInfo, pvExisting, pvNew)
End Function

' Get a field value
Private Function ComRecordGetField(ByRef recInfo As IRecordInfo Ptr, ByVal pvData As Any Ptr, ByVal fieldName As String, ByRef v As VARIANT) As HRESULT
	If (recInfo = NULL) OrElse (pvData = NULL) Then Return E_INVALIDARG
	Dim bstrName As BSTR = ComToBstr(fieldName)
	Dim hr As HRESULT = recInfo->lpVtbl->GetField(recInfo, pvData, bstrName, @v)
	If (bstrName <> NULL) Then SysFreeString(bstrName)
	Return hr
End Function

' Set a field value
Private Function ComRecordPutField(ByRef recInfo As IRecordInfo Ptr, ByVal pvData As Any Ptr, ByVal fieldName As String, ByVal v As VARIANT) As HRESULT
	If (recInfo = NULL) OrElse (pvData = NULL) Then Return E_INVALIDARG
	Dim bstrName As BSTR = ComToBstr(fieldName)
	Dim hr As HRESULT = recInfo->lpVtbl->PutField(recInfo, 0, pvData, bstrName, @v)
	If (bstrName <> NULL) Then SysFreeString(bstrName)
	Return hr
End Function

End Namespace

' ============================================================================
' Robust connection point management (ComEventManager): a full lifecycle upgrade over ComEventHub
'
' Compared with ComEventHub (single connection / one handler per event), ComEventManager offers:
'   - Multiple connections: one manager can hold different event interface riids of the same source, each managed independently.
'   - Automatic Advise/Unadvise: the destructor Unadvises every connection and releases the source reference;
'     ComObject uses it internally, so Release/destructor unbinds automatically, no manual cleanup.
'   - Multicast events: the same (interface, dispid) can have several Subscribe handlers and all of them fire; pass
'     dispid = -1 to subscribe to every event of that interface (wildcard).
'   - Event filtering: each subscription can carry a filter callback; returning false drops that event.
'   - Event routing: subscriptions can carry a route tag, EnableRoute(route, false) mutes a whole group;
'     routes that were never registered are enabled by default.
'   - Reconnect after a break: CheckAlive/CheckAllAlive probe whether a connection is still alive (it goes stale when
'     the source is rebuilt or destroyed); with AutoReconnect = true a broken link is rebuilt automatically, the
'     subscription table lives in the manager and is replayed after the rebuild, so no re-Subscribe is needed. Connect with a new source also reconnects.
'   - Async event queue: after SetAsync(riid, true) event arguments are deep copied into a queue (it may be
'     signalled from any thread) and the main thread calls DrainAsync() to dispatch them; useful for worker thread callbacks.
'
' Usage:
'   dim mgr as ComEventManager
'   mgr.AutoReconnect = true
'   if (mgr.Connect(grid, @IID__IVSFlexGridEvents, @fallbackCb)) then
'       mgr.Subscribe(@IID__IVSFlexGridEvents, DISPID__IVSFlexGridEvents_Click, @OnClick, user)
'       mgr.Subscribe(@IID__IVSFlexGridEvents, DISPID__IVSFlexGridEvents_Click, @OnClick2)  ' multicast
'       mgr.Subscribe(@IID__IVSFlexGridEvents, -1, @OnAny)                                   ' wildcard
'       mgr.Subscribe(@IID__IVSFlexGridEvents, DISPID_..., @OnSel, 0, @OnlyWhenEditing, 1)    ' filter + route
'   end if
'   ' inside a timer (e.g. WM_TIMER):
'   mgr.CheckAllAlive()      ' reconnect automatically when AutoReconnect = true
'   mgr.DrainAsync()         ' dispatch queued events on the UI thread
'   ' on exit: the destructor calls DisconnectAll automatically (Unadvise first, then release the source); mgr.DisconnectAll() also works explicitly
'
' Notes:
'   - This object owns a critical section, do not copy or assign it as a whole.
'   - Async mode does not support byref write-back (pResult), so byref arguments such as Cancel of Before* events
'     must use sync mode.
'   - args(i) inside a handler is valid only during the callback; arguments in the async queue are released after
'     DrainAsync dispatches them.
' ============================================================================

' Event filter callback: return false and this event is not dispatched to that subscriber
Type ComEventFilter As Function(ByVal DISPID As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr, ByVal user As Any Ptr) As Boolean

' Subscription record (multicast unit); conn is the owning connection (cross reference kept as any ptr, cast when used)
Type ComEvSub
	id As Long
	conn As Any Ptr              ' ComEvConn ptr
	dispid As Long               ' -1 = every event of that interface
	handler As ComEventHandler
	user As Any Ptr
	filter As ComEventFilter
	route As Long
	enabled As Boolean
	wantsDispid As Boolean       ' True: the handler is a ComEventCallback and receives the dispid first (BindFull)
	nxt As ComEvSub Ptr
End Type

' Route switch record (routes that were never registered are enabled by default)
Type ComEvRoute
	route As Long
	enabled As Boolean
	nxt As ComEvRoute Ptr
End Type

' Async event queue item (arguments are deep copied and released with VariantClear after dispatch)
Type ComEvQItem
	nxt As ComEvQItem Ptr
	dispid As Long
	nargs As Long
	args As VARIANT Ptr
End Type

' Connection record: one per (source, event interface riid)
Type ComEvConn
	src As IDispatch Ptr
	riid As GUID
	cp As IConnectionPoint Ptr
	sink As ComSink Ptr
	cookie As Long
	alive As Boolean
	async As Boolean
	fallback As ComEventCallback
	mgr As Any Ptr               ' ComEventManager ptr (for callbacks / the queue)
	subs As ComEvSub Ptr
	qHead As ComEvQItem Ptr
	qTail As ComEvQItem Ptr
	nxt As ComEvConn Ptr
End Type

' ============================================================================
' ComEventManager class
' ============================================================================
' Internal fields are public (FB has no friend, and the sink callbacks / helpers are free functions that need direct access);
' use the public methods and do not poke at the fields directly.
Type ComEventManager
	conns As ComEvConn Ptr
		routes As ComEvRoute Ptr
		nextId As Long
		autoRecon As Boolean
		cs As CRITICAL_SECTION
	Public:
		Declare Constructor()
		Declare Destructor()
		' ---- connection lifecycle (automatic Advise / Unadvise) ----
		Declare Function Connect(ByVal src As IDispatch Ptr, ByVal riid As Const GUID Ptr, ByVal fallback As ComEventCallback = NULL) As Boolean
		Declare Function Reconnect(ByVal riid As Const GUID Ptr) As Boolean
		Declare Sub Disconnect(ByVal riid As Const GUID Ptr)
		Declare Sub DisconnectAll()
		Declare Function IsConnected(ByVal riid As Const GUID Ptr) As Boolean
		Declare Function IsAlive(ByVal riid As Const GUID Ptr) As Boolean
		Declare Function CheckAlive(ByVal riid As Const GUID Ptr) As Boolean
		Declare Function CheckAllAlive() As Long
		Declare Property AutoReconnect() As Boolean
		Declare Property AutoReconnect(ByVal v As Boolean)
		' ---- multicast subscription / filtering / routing ----
		Declare Function Subscribe(ByVal riid As Const GUID Ptr, ByVal dispid As Long, ByVal handler As ComEventHandler, ByVal user As Any Ptr = NULL, ByVal filter As ComEventFilter = NULL, ByVal route As Long = 0, ByVal wantsDispid As Boolean = False) As Long
		Declare Function Bind(ByVal dispid As Long, ByVal handler As ComEventHandler, ByVal user As Any Ptr = NULL) As Boolean
		' like Bind, but the handler is a ComEventCallback: it is called with the
		' event's dispid in front (dispid, nargs, args, pResult, user). BindFull(-1, ...)
		' is the "every event, tell me which one" subscription
		Declare Function BindFull(ByVal dispid As Long, ByVal handler As ComEventCallback, ByVal user As Any Ptr = NULL) As Boolean
		Declare Function Unsubscribe(ByVal subId As Long) As Boolean
		Declare Sub UnsubscribeAll(ByVal riid As Const GUID Ptr, ByVal dispid As Long)
		Declare Function SetSubEnabled(ByVal subId As Long, ByVal enabled As Boolean) As Boolean
		Declare Function EnableRoute(ByVal route As Long, ByVal enabled As Boolean) As Boolean
		' ---- async event queue ----
		Declare Sub SetAsync(ByVal riid As Const GUID Ptr, ByVal enabled As Boolean)
		Declare Function AsyncPending() As Long
		Declare Sub DrainAsync()
		Declare Sub ClearAsync()
End Type

Namespace ComImpl

' ==================== ComEventManager internal helpers ====================

' Find a connection record by riid
Private Function Com_findConn(ByVal m As ComEventManager Ptr, ByVal riid As Const GUID Ptr) As ComEvConn Ptr
	Dim c As ComEvConn Ptr = m->conns
	Do While (c <> NULL)
		If (ComGuidEq(@c->riid, riid)) Then Return c
		c = c->nxt
	Loop
	Return NULL
End Function

' Find a subscription record by subscription id (ppConn returns the owning connection)
Private Function Com_findSub(ByVal m As ComEventManager Ptr, ByVal subId As Long, ByRef ppConn As ComEvConn Ptr) As ComEvSub Ptr
	Dim c As ComEvConn Ptr = m->conns
	Do While (c <> NULL)
		Dim s As ComEvSub Ptr = c->subs
		Do While (s <> NULL)
			If (s->id = subId) Then
				ppConn = c
				Return s
			End If
			s = s->nxt
		Loop
		c = c->nxt
	Loop
	Return NULL
End Function

' Whether a route is enabled (routes that were never registered are enabled by default)
Private Function Com_routeEnabled(ByVal m As ComEventManager Ptr, ByVal route As Long) As Boolean
	Dim r As ComEvRoute Ptr = m->routes
	Do While (r <> NULL)
		If (r->route = route) Then Return r->enabled
		r = r->nxt
	Loop
	Return True
End Function

' Probe whether the source object is still alive: QI back to IUnknown and release.
' QI fails when the source was destroyed normally; a dangling pointer that was already released cannot be fully guarded (calling it crashes), that is the caller's responsibility.
Private Function Com_probeAlive(ByVal src As IDispatch Ptr) As Boolean
	If (src = NULL) Then Return False
	Dim p As IUnknown Ptr = NULL
	If (src->lpVtbl->QueryInterface(src, @IID_IUnknown, @p) <> S_OK) Then Return False
	If (p = NULL) Then Return False
	p->lpVtbl->Release(p)
	Return True
End Function

' Sync dispatch: call every matching subscription (multicast); only when none matched is fallback used
Private Sub Com_dispatchNow(ByVal c As ComEvConn Ptr, ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr)
	Dim m As ComEventManager Ptr = Cast(ComEventManager Ptr, c->mgr)
	Dim matched As Boolean = False
	Dim s As ComEvSub Ptr = c->subs
	Do While (s <> NULL)
		' FB 1.10 emits warning 38 for direct comparisons inside andalso/orelse, so evaluate into a local boolean first
		Dim bOn As Boolean = s->enabled
		Dim bEv As Boolean = ((s->dispid = -1) OrElse (s->dispid = dispid))
		If (bOn AndAlso bEv) Then
			If (Com_routeEnabled(m, s->route)) Then
				Dim bNoFilter As Boolean = (s->filter = NULL)
				If (bNoFilter) OrElse (s->filter(dispid, nargs, args, pResult, s->user)) Then
					If (s->handler <> NULL) Then
						If (s->wantsDispid) Then
							' ComEventCallback signature: the dispid leads (BindFull)
							Dim fullHandler As ComEventCallback = Cast(ComEventCallback, s->handler)
							If (nargs > 0) Then
								fullHandler(dispid, nargs, args, pResult, s->user)
							Else
								fullHandler(dispid, 0, NULL, pResult, s->user)
							End If
						ElseIf (nargs > 0) Then
							s->handler(nargs, args, pResult, s->user)
						Else
							s->handler(0, NULL, pResult, s->user)
						End If
						matched = True
					End If
				End If
			End If
		End If
		s = s->nxt
	Loop
	If (matched = False) AndAlso (c->fallback <> NULL) Then
		If (nargs > 0) Then
			c->fallback(dispid, nargs, args, pResult, NULL)
		Else
			c->fallback(dispid, 0, NULL, pResult, NULL)
		End If
	End If
End Sub

' Free a list of queue items (every deep copied VARIANT must be cleared)
Private Sub Com_evFreeItems(ByVal head As ComEvQItem Ptr)
	Do While (head <> NULL)
		Dim nx As ComEvQItem Ptr = head->nxt
		If (head->args <> NULL) Then
			Dim i As Long
			For i = 0 To head->nargs - 1
				VariantClear(@head->args[i])
			Next
			Deallocate(head->args)
		End If
		Deallocate(head)
		head = nx
	Loop
End Sub

' Detach the connection queue as a whole (the caller must hold the lock)
Private Sub Com_evTakeQueue(ByVal c As ComEvConn Ptr, ByRef pHead As ComEvQItem Ptr)
	pHead = c->qHead
	c->qHead = NULL
	c->qTail = NULL
End Sub

' Dispatch a list of queue items to the subscriptions (called outside the lock; async mode does not support pResult write-back, so NULL is passed)
Private Sub Com_evDispatchItems(ByVal c As ComEvConn Ptr, ByVal head As ComEvQItem Ptr)
	Dim i As Long
	Do While (head <> NULL)
		Dim nx As ComEvQItem Ptr = head->nxt
		Dim n As Long = head->nargs
		If (n > 0) Then
			Dim args(0 To n - 1) As VARIANT Ptr
			For i = 0 To n - 1
				args(i) = @head->args[i]
			Next
			Com_dispatchNow(c, head->dispid, n, @args(0), NULL)
		Else
			Com_dispatchNow(c, head->dispid, 0, NULL, NULL)
		End If
		If (head->args <> NULL) Then
			For i = 0 To n - 1
				VariantClear(@head->args[i])
			Next
			Deallocate(head->args)
		End If
		Deallocate(head)
		head = nx
	Loop
End Sub

' Enqueue (deep copies the arguments; may be called from the event source thread, holds the lock)
Private Sub Com_enqueue(ByVal c As ComEvConn Ptr, ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr)
	Dim m As ComEventManager Ptr = Cast(ComEventManager Ptr, c->mgr)
	Dim it As ComEvQItem Ptr = CAllocate(Len(ComEvQItem))
	it->dispid = dispid
	it->nargs = nargs
	Dim i As Long
	If (nargs > 0) AndAlso (args <> NULL) Then
		it->args = CAllocate(nargs * Len(VARIANT))
		For i = 0 To nargs - 1
			VariantInit(@it->args[i])
			VariantCopyInd(@it->args[i], args[i])
		Next
	End If
	EnterCriticalSection(@m->cs)
	If (c->qTail <> NULL) Then
		c->qTail->nxt = it
	Else
		c->qHead = it
	End If
	c->qTail = it
	LeaveCriticalSection(@m->cs)
End Sub

' sink callback entry (ComEventCallback signature): user = connection record
Private Sub Com_dispatch(ByVal dispid As Long, ByVal nargs As Long, ByVal args As VARIANT Ptr Ptr, ByVal pResult As VARIANT Ptr, ByVal user As Any Ptr)
	Dim c As ComEvConn Ptr = Cast(ComEvConn Ptr, user)
	If (c = NULL) Then Return
	If (c->alive = False) Then Return     ' already disconnected: drop late events
	If (c->async) Then
		Com_enqueue(c, dispid, nargs, args)
		Return
	End If
	Com_dispatchNow(c, dispid, nargs, args, pResult)
End Sub

' Establish a connection: QI CPC -> FindConnectionPoint -> create sink -> Advise
Private Function Com_setupConn(ByVal c As ComEvConn Ptr) As Boolean
	If (c->src = NULL) Then Return False
	Dim cpc As IConnectionPointContainer Ptr = NULL
	If (c->src->lpVtbl->QueryInterface(c->src, @IID_IConnectionPointContainer, @cpc) <> S_OK) Then Return False
	Dim cp As IConnectionPoint Ptr = NULL
	If (cpc->lpVtbl->FindConnectionPoint(cpc, @c->riid, @cp) <> S_OK) Then
		cpc->lpVtbl->Release(cpc)
		Return False
	End If
	cpc->lpVtbl->Release(cpc)
	Com_sinkVtblInit()
	Dim s As ComSink Ptr = CAllocate(Len(ComSink))
	s->vtbl = @gComSinkVtbl
	s->refs = 1
	s->cb = @Com_dispatch
	s->user = c
	s->iid = c->riid
	Dim dw As Long = 0
	If (cp->lpVtbl->Advise(cp, Cast(IUnknown Ptr, s), @dw) <> S_OK) Then
		Deallocate(s)
		cp->lpVtbl->Release(cp)
		Return False
	End If
	c->cp = cp
	c->sink = s
	c->cookie = dw
	c->alive = True
	Return True
End Function

' Disconnect (the record and its subscriptions are kept; if the source is dead a failed Unadvise is not fatal)
Private Sub Com_teardownConn(ByVal c As ComEvConn Ptr)
	If (c->cp <> NULL) Then
		c->cp->lpVtbl->Unadvise(c->cp, c->cookie)
		c->cp->lpVtbl->Release(c->cp)
		c->cp = NULL
	End If
	If (c->sink <> NULL) Then
		Sink_release(c->sink)
		c->sink = NULL
	End If
	c->cookie = 0
	c->alive = False
	' clear the leftover async queue (no new events will arrive)
	Dim m As ComEventManager Ptr = Cast(ComEventManager Ptr, c->mgr)
	Dim head As ComEvQItem Ptr = NULL
	EnterCriticalSection(@m->cs)
	Com_evTakeQueue(c, head)
	LeaveCriticalSection(@m->cs)
	Com_evFreeItems(head)
End Sub

' Free a connection record (including the subscription table and the source reference)
Private Sub Com_freeConn(ByVal c As ComEvConn Ptr)
	Com_teardownConn(c)
	Dim s As ComEvSub Ptr = c->subs
	Do While (s <> NULL)
		Dim nx As ComEvSub Ptr = s->nxt
		Deallocate(s)
		s = nx
	Loop
	c->subs = NULL
	If (c->src <> NULL) Then
		c->src->lpVtbl->Release(c->src)
		c->src = NULL
	End If
	Deallocate(c)
End Sub
End Namespace

' ============================================================================
' ComEventManager implementation
' ============================================================================
Private Constructor ComEventManager()
	conns = NULL
	routes = NULL
	nextId = 1
	autoRecon = False
	InitializeCriticalSection(@cs)
End Constructor

Private Destructor ComEventManager()
	DisconnectAll()
	DeleteCriticalSection(@cs)
End Destructor

' Look up (event interface riid, dispid) by event name
' How it works: source object -> ITypeInfo -> ITypeLib -> walk every dispinterface in the library,
'        trying GetIDsOfNames(event name) on each; a hit identifies the event interface that owns the event.
' This way binding an event no longer requires including a huge tlb2 header just to get the DISPID_xxx constants.
Namespace ComImpl
Private Function Com_findEventByName(ByVal src As IDispatch Ptr, ByVal evtName As String, ByRef outIid As GUID, ByRef outDispid As DISPID) As Boolean
	If (src = NULL) OrElse (Len(evtName) = 0) Then Return False
	Dim pTI As ITypeInfo Ptr = NULL
	If (src->lpVtbl->GetTypeInfo(src, 0, 0, @pTI) <> S_OK) OrElse (pTI = NULL) Then Return False
	Dim pTL As ITypeLib Ptr = NULL
	Dim idx As UINT = 0
	If (pTI->lpVtbl->GetContainingTypeLib(pTI, @pTL, @idx) <> S_OK) OrElse (pTL = NULL) Then
		pTI->lpVtbl->Release(pTI)
		Return False
	End If
	Dim n As Long = Cast(Long, pTL->lpVtbl->GetTypeInfoCount(pTL))
	Dim ws As WString * 256 = evtName
	Dim pnm As WString Ptr = @ws
	Dim found As Boolean = False
	For i As Long = 0 To n - 1
		Dim pT2 As ITypeInfo Ptr = NULL
		If (pTL->lpVtbl->GetTypeInfo(pTL, Cast(UINT, i), @pT2) <> S_OK) OrElse (pT2 = NULL) Then Continue For
		Dim ta As TYPEATTR Ptr = NULL
		If (pT2->lpVtbl->GetTypeAttr(pT2, @ta) <> S_OK) OrElse (ta = NULL) Then
			pT2->lpVtbl->Release(pT2)
			Continue For
		End If
		If (ta->typekind = TKIND_DISPATCH) Then
			Dim d As DISPID = 0
			If (pT2->lpVtbl->GetIDsOfNames(pT2, @pnm, 1, @d) = S_OK) Then
				outIid = ta->guid
				outDispid = d
				found = True
			End If
		End If
		pT2->lpVtbl->ReleaseTypeAttr(pT2, ta)
		pT2->lpVtbl->Release(pT2)
		If (found) Then Exit For
	Next
	pTL->lpVtbl->Release(pTL)
	pTI->lpVtbl->Release(pTI)
	Return found
End Function
End Namespace

Private Function ComEventManager.Connect(ByVal src As IDispatch Ptr, ByVal riid As Const GUID Ptr, ByVal fallback As ComEventCallback = NULL) As Boolean
	If (src = NULL) Then Return False
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c <> NULL) Then
		If (c->src = src) Then
			If (c->alive) Then Return True
			Return Reconnect(riid)
		End If
		' the source changed (e.g. the control was rebuilt): disconnect the old source, reconnect the new one, subscriptions are kept
		ComImpl.Com_teardownConn(c)
		c->src->lpVtbl->Release(c->src)
		c->src = src
		src->lpVtbl->AddRef(src)
		c->fallback = fallback
		Return ComImpl.Com_setupConn(c)
	End If
	c = CAllocate(Len(ComEvConn))
	c->src = src
	src->lpVtbl->AddRef(src)
	c->riid = *riid
	c->fallback = fallback
	c->mgr = @This
	c->nxt = conns
	conns = c
	Return ComImpl.Com_setupConn(c)
End Function

Private Function ComEventManager.Reconnect(ByVal riid As Const GUID Ptr) As Boolean
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return False
	If (c->src = NULL) Then Return False
	ComImpl.Com_teardownConn(c)
	Return ComImpl.Com_setupConn(c)
End Function

Private Sub ComEventManager.Disconnect(ByVal riid As Const GUID Ptr)
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return
	Dim prev As ComEvConn Ptr = NULL
	Dim w As ComEvConn Ptr = conns
	Do While (w <> NULL)
		If (w = c) Then
			If (prev <> NULL) Then prev->nxt = w->nxt Else conns = w->nxt
			Exit Do
		End If
		prev = w
		w = w->nxt
	Loop
	ComImpl.Com_freeConn(c)
End Sub

Private Sub ComEventManager.DisconnectAll()
	Dim c As ComEvConn Ptr = conns
	Do While (c <> NULL)
		Dim nx As ComEvConn Ptr = c->nxt
		ComImpl.Com_freeConn(c)
		c = nx
	Loop
	conns = NULL
	Dim r As ComEvRoute Ptr = routes
	Do While (r <> NULL)
		Dim rn As ComEvRoute Ptr = r->nxt
		Deallocate(r)
		r = rn
	Loop
	routes = NULL
End Sub

Private Function ComEventManager.IsConnected(ByVal riid As Const GUID Ptr) As Boolean
	Return (ComImpl.Com_findConn(@This, riid) <> NULL)
End Function

Private Function ComEventManager.IsAlive(ByVal riid As Const GUID Ptr) As Boolean
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return False
	Return c->alive
End Function

Private Function ComEventManager.CheckAlive(ByVal riid As Const GUID Ptr) As Boolean
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return False
	If (c->alive) AndAlso (ComImpl.Com_probeAlive(c->src) = False) Then
		c->alive = False
	End If
	If (c->alive = False) AndAlso (autoRecon) Then
		Return Reconnect(riid)
	End If
	Return c->alive
End Function

Private Function ComEventManager.CheckAllAlive() As Long
	Dim n As Long = 0
	Dim c As ComEvConn Ptr = conns
	Do While (c <> NULL)
		Dim nx As ComEvConn Ptr = c->nxt
		If (CheckAlive(@c->riid) = False) Then n += 1
		c = nx
	Loop
	Return n   ' returns the number of connections that are still stale (0 = all alive)
End Function

Private Property ComEventManager.AutoReconnect() As Boolean
	Return autoRecon
End Property

Private Property ComEventManager.AutoReconnect(ByVal v As Boolean)
	autoRecon = v
End Property

Private Function ComEventManager.Subscribe(ByVal riid As Const GUID Ptr, ByVal dispid As Long, ByVal handler As ComEventHandler, ByVal user As Any Ptr = NULL, ByVal filter As ComEventFilter = NULL, ByVal route As Long = 0, ByVal wantsDispid As Boolean = False) As Long
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return 0
	If (handler = NULL) Then Return 0
	Dim s As ComEvSub Ptr = CAllocate(Len(ComEvSub))
	s->id = nextId
	nextId += 1
	s->conn = c
	s->dispid = dispid
	s->handler = handler
	s->user = user
	s->filter = filter
	s->route = route
	s->enabled = True
	s->wantsDispid = wantsDispid
	s->nxt = c->subs
	c->subs = s
	Return s->id
End Function

' Bind with the ComEventCallback signature: the handler receives the event's dispid
' in front. BindFull(-1, cb, user) routes every event of the connection to cb.
Private Function ComEventManager.BindFull(ByVal dispid As Long, ByVal handler As ComEventCallback, ByVal user As Any Ptr = NULL) As Boolean
	If (conns = NULL) Then Return False
	Return (Subscribe(@conns->riid, dispid, Cast(ComEventHandler, handler), user, NULL, 0, True) <> 0)
End Function

' Compatible with ComEventHub.Bind: binds to the first connection (binding the same event several times appends a multicast handler)
Private Function ComEventManager.Bind(ByVal dispid As Long, ByVal handler As ComEventHandler, ByVal user As Any Ptr = NULL) As Boolean
	If (conns = NULL) Then Return False
	Return (Subscribe(@conns->riid, dispid, handler, user) <> 0)
End Function

Private Function ComEventManager.Unsubscribe(ByVal subId As Long) As Boolean
	Dim pc As ComEvConn Ptr = NULL
	Dim s As ComEvSub Ptr = ComImpl.Com_findSub(@This, subId, pc)
	If (s = NULL) Then Return False
	Dim prev As ComEvSub Ptr = NULL
	Dim w As ComEvSub Ptr = pc->subs
	Do While (w <> NULL)
		If (w = s) Then
			If (prev <> NULL) Then prev->nxt = w->nxt Else pc->subs = w->nxt
			Exit Do
		End If
		prev = w
		w = w->nxt
	Loop
	Deallocate(s)
	Return True
End Function

Private Sub ComEventManager.UnsubscribeAll(ByVal riid As Const GUID Ptr, ByVal dispid As Long)
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return
	Dim keep As ComEvSub Ptr = NULL
	Dim tail As ComEvSub Ptr = NULL
	Dim s As ComEvSub Ptr = c->subs
	Do While (s <> NULL)
		Dim nx As ComEvSub Ptr = s->nxt
		If (s->dispid = dispid) Then
			Deallocate(s)
		Else
			If (tail <> NULL) Then tail->nxt = s Else keep = s
			tail = s
			s->nxt = NULL
		End If
		s = nx
	Loop
	c->subs = keep
End Sub

Private Function ComEventManager.SetSubEnabled(ByVal subId As Long, ByVal enabled As Boolean) As Boolean
	Dim pc As ComEvConn Ptr = NULL
	Dim s As ComEvSub Ptr = ComImpl.Com_findSub(@This, subId, pc)
	If (s = NULL) Then Return False
	s->enabled = enabled
	Return True
End Function

Private Function ComEventManager.EnableRoute(ByVal route As Long, ByVal enabled As Boolean) As Boolean
	Dim r As ComEvRoute Ptr = routes
	Do While (r <> NULL)
		If (r->route = route) Then
			r->enabled = enabled
			Return True
		End If
		r = r->nxt
	Loop
	r = CAllocate(Len(ComEvRoute))
	r->route = route
	r->enabled = enabled
	r->nxt = routes
	routes = r
	Return True
End Function

Private Sub ComEventManager.SetAsync(ByVal riid As Const GUID Ptr, ByVal enabled As Boolean)
	Dim c As ComEvConn Ptr = ComImpl.Com_findConn(@This, riid)
	If (c = NULL) Then Return
	c->async = enabled
End Sub

Private Function ComEventManager.AsyncPending() As Long
	Dim n As Long = 0
	EnterCriticalSection(@cs)
	Dim c As ComEvConn Ptr = conns
	Do While (c <> NULL)
		Dim q As ComEvQItem Ptr = c->qHead
		Do While (q <> NULL)
			n += 1
			q = q->nxt
		Loop
		c = c->nxt
	Loop
	LeaveCriticalSection(@cs)
	Return n
End Function

Private Sub ComEventManager.DrainAsync()
	Dim c As ComEvConn Ptr = conns
	Do While (c <> NULL)
		Dim head As ComEvQItem Ptr = NULL
		EnterCriticalSection(@cs)
		ComImpl.Com_evTakeQueue(c, head)
		LeaveCriticalSection(@cs)
		ComImpl.Com_evDispatchItems(c, head)
		c = c->nxt
	Loop
End Sub

Private Sub ComEventManager.ClearAsync()
	Dim c As ComEvConn Ptr = conns
	Do While (c <> NULL)
		Dim head As ComEvQItem Ptr = NULL
		EnterCriticalSection(@cs)
		ComImpl.Com_evTakeQueue(c, head)
		LeaveCriticalSection(@cs)
		ComImpl.Com_evFreeItems(head)
		c = c->nxt
	Loop
End Sub

' ============================================================================
' Registration-free COM (1): direct DllGetClassObject (LoadLibrary + factory creation, registry not consulted)
' ============================================================================

Type DllGetClassObjectFn As Function(ByVal CLSID As Const GUID Ptr, ByVal IID As Const GUID Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
' Keep loaded COM DLLs alive so they cannot be unloaded while objects are still living (never unloaded within the process lifetime)
Type ComDllEntry
	hmod As HMODULE
	next As ComDllEntry Ptr
End Type

Namespace ComImpl

Private Dim Shared gComDllHead As ComDllEntry Ptr = NULL

Private Sub Com_keepDll(ByVal h As HMODULE)
	If (h = NULL) Then Return
	Dim e As ComDllEntry Ptr = gComDllHead
	Do While (e <> NULL)
		If (e->hmod = h) Then Return
		e = e->next
	Loop
	Dim n As ComDllEntry Ptr = CAllocate(Len(ComDllEntry))
	n->hmod = h
	n->next = gComDllHead
	gComDllHead = n
End Sub

' Create an object straight from DllGetClassObject of a given DLL/OCX (registration-free, stable)
'   Use the built-in ComObject.CreateFromDll instead (on failure check ComLastError.hr).
'   clsid: CLSID string, e.g. "{3705B4E2-8FCB-4A21-8CCE-5D6A98C32456}"
'   dll: full DLL/OCX path; on success returns S_OK and *ppv holds an object reference
Private Function ComCreateFromDll(ByVal clsidStr As String, ByVal dll As String, ByVal riid As Const GUID Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	*ppv = NULL
	Dim c As CLSID
	Dim wsClsid As WString * 64
	wsClsid = clsidStr
	If (CLSIDFromString(@wsClsid, @c) <> S_OK) Then Return E_INVALIDARG
	Dim h As HMODULE = LoadLibrary(WStr(dll))
	If (h = NULL) Then Return HRESULT_FROM_WIN32(GetLastError())
	Dim pfn As DllGetClassObjectFn = Cast(DllGetClassObjectFn, GetProcAddress(h, "DllGetClassObject"))
	If (pfn = NULL) Then
		FreeLibrary(h)
		Return HRESULT_FROM_WIN32(GetLastError())
	End If
	Dim pcf As IClassFactory Ptr = NULL
	Dim hr As HRESULT = pfn(@c, @IID_IClassFactory, @pcf)
	If (hr <> S_OK) Then
		FreeLibrary(h)
		Return hr
	End If
	hr = pcf->lpVtbl->CreateInstance(pcf, NULL, riid, ppv)
	pcf->lpVtbl->Release(pcf)
	If (hr = S_OK) Then
		Com_keepDll(h)
	Else
		FreeLibrary(h)
	End If
	Return hr
End Function

' ============================================================================
' Registration-free COM (2): manifest + activation context (SxS/reg-free)
' Uses ComActCtxLoad to create a context and calls CoCreateInstance between Activate/Deactivate;
' or simply use ComCreateFromManifest to do it in one step.
' ============================================================================

Type ComActCtx
	hActCtx As HANDLE
	cookie As ULONG_PTR
	active As Boolean
End Type

' Create an activation context from a manifest file; returns NULL on failure (built in, used by ComCreateFromManifest)
'   manifestPath: manifest XML path; asmDir: component directory (relative <file name> entries resolve against it)
Private Function ComActCtxLoad(ByVal manifestPath As String, ByVal asmDir As String = "") As ComActCtx Ptr
	Dim ctx As ComActCtx Ptr = CAllocate(Len(ComActCtx))
	If (ctx = NULL) Then Return NULL
	Dim ac As ACTCTXW
	ac.cbSize = Len(ACTCTXW)
	Dim wsSrc As WString * 1024
	wsSrc = manifestPath
	ac.lpSource = @wsSrc
	If (Len(asmDir) > 0) Then
		ac.dwFlags Or= ACTCTX_FLAG_ASSEMBLY_DIRECTORY_VALID
		Dim wsDir As WString * 1024
		wsDir = asmDir
		ac.lpAssemblyDirectory = @wsDir
	End If
	ctx->hActCtx = CreateActCtxW(@ac)
	If (ctx->hActCtx = INVALID_HANDLE_VALUE) Then
		Deallocate(ctx)
		Return NULL
	End If
	Return ctx
End Function

Private Function ComActCtxActivate(ByVal ctx As ComActCtx Ptr) As Boolean
	If (ctx = NULL) Then Return False
	If (ctx->active) Then Return True
	If (ActivateActCtx(ctx->hActCtx, @ctx->cookie) = 0) Then Return False
	ctx->active = True
	Return True
End Function

Private Sub ComActCtxDeactivate(ByVal ctx As ComActCtx Ptr)
	If (ctx = NULL) OrElse (Not ctx->active) Then Return
	DeactivateActCtx(0, ctx->cookie)
	ctx->active = False
End Sub

Private Sub ComActCtxFree(ByVal ctx As ComActCtx Ptr)
	If (ctx = NULL) Then Return
	ComActCtxDeactivate(ctx)
	ReleaseActCtx(ctx->hActCtx)
	Deallocate(ctx)
End Sub

' One step: load manifest -> activate -> CoCreateInstance -> deactivate -> release
' Creates an object without depending on the registry
'   Use the built-in ComObject.CreateFromManifest instead (on failure check ComLastError.hr).
'   manifestPath: manifest path; clsid: CLSID string; asmDir: component directory (relative resolution inside the manifest)
Private Function ComCreateFromManifest(ByVal manifestPath As String, ByVal clsidStr As String, ByVal riid As Const GUID Ptr, ByVal ppv As Any Ptr Ptr, ByVal asmDir As String = "") As HRESULT
	*ppv = NULL
	Dim c As CLSID
	Dim wsClsid As WString * 64
	wsClsid = clsidStr
	If (CLSIDFromString(@wsClsid, @c) <> S_OK) Then Return E_INVALIDARG
	Dim ctx As ComActCtx Ptr = ComActCtxLoad(manifestPath, asmDir)
	If (ctx = NULL) Then Return E_FAIL
	Dim hr As HRESULT = E_FAIL
	If (ComActCtxActivate(ctx)) Then
		hr = CoCreateInstance(@c, NULL, CLSCTX_INPROC_SERVER, riid, ppv)
		ComActCtxDeactivate(ctx)
	End If
	ComActCtxFree(ctx)
	Return hr
End Function

' Embedded manifest XML string -> write a temporary manifest file -> activation context -> CoCreateInstance
Private Function ComCreateFromEmbeddedXml(ByVal manifestXml As String, ByVal clsidStr As String, _
	ByVal riid As Const GUID Ptr, ByVal ppv As Any Ptr Ptr, ByVal asmDir As String = "") As HRESULT
	*ppv = NULL
	If (Len(manifestXml) = 0) OrElse (Len(clsidStr) = 0) Then Return E_INVALIDARG
	Dim pathA As String = ExePath() & "\_Com_regfree_tmp.xml"
	Dim f As Integer = FreeFile
	If (Open(pathA, For Output, As #f) <> 0) Then Return E_FAIL
	Print #f, manifestXml;
	Close #f
	Dim ctx As ComActCtx Ptr = ComActCtxLoad(pathA, asmDir)
	Kill pathA
	If (ctx = NULL) Then Return E_FAIL
	Dim c As CLSID
	Dim wsClsid2 As WString * 64
	wsClsid2 = clsidStr
	Dim hr As HRESULT = E_FAIL
	If (CLSIDFromString(@wsClsid2, @c) = S_OK) Then
		If (ComActCtxActivate(ctx)) Then
			hr = CoCreateInstance(@c, NULL, CLSCTX_INPROC_SERVER, riid, ppv)
			ComActCtxDeactivate(ctx)
		End If
	End If
	ComActCtxFree(ctx)
	Return hr
End Function

End Namespace

' ============================================================================
' Registration-free COM extras: SxS manifest generation + registry redirection + embedded manifest + unified creation
' ============================================================================

Namespace ComImpl

' Build a single <comClass> element
Private Function Com_buildComClassXml(ByVal clsid As String, ByVal progid As String, _
	ByVal desc As String, ByVal threadingModel As String) As String
	Dim r As String = "    <comClass clsid=""" & clsid & """"
	If (Len(progid) > 0) Then r &= " progid=""" & progid & """"
	If (Len(desc) > 0) Then r &= " description=""" & desc & """"
	If (Len(threadingModel) > 0) Then r &= " threadingModel=""" & threadingModel & """"
	r &= "/>" & !"\r\n"
	Return r
End Function

' Build a <comInterfaceExternalProxyStub> element (optional, for custom interfaces)
Private Function Com_buildIfaceXml(ByVal iid As String, ByVal numMethods As Long, ByVal proxyStubClsid32 As String) As String
	Dim r As String = "    <comInterfaceExternalProxyStub iid=""" & iid & """"
	r &= " numMethods=""" & Str(numMethods) & """"
	If (Len(proxyStubClsid32) > 0) Then r &= " proxyStubClsid32=""" & proxyStubClsid32 & """"
	r &= "/>" & !"\r\n"
	Return r
End Function

Type ComRegOverrideState
	savedHkcr As HKEY
	savedHkcrWOW64 As HKEY
	tempKey As HKEY
	cookie As ULONG_PTR
	hActCtx As HANDLE
	active As Boolean
End Type

Private Dim Shared gRegOverride As ComRegOverrideState

Private Function Com_createTempRegKey(ByVal rootKey As HKEY, ByVal subPath As String) As HKEY
	Dim hKey As HKEY = NULL
	Dim disp As DWORD = 0
	Dim regPath As String = "Software\RegFreeCOM\" & subPath
	Dim hr As Long = RegCreateKeyExA(rootKey, _
		StrPtr(regPath), _
		0, NULL, REG_OPTION_NON_VOLATILE, KEY_ALL_ACCESS, NULL, @hKey, @disp)
	If (hr = ERROR_SUCCESS) Then Return hKey
	Return NULL
End Function

' Strategy A: create an activation context from manifest content generated at run time
Private Function ComActCtxFromXml(ByVal manifestXml As String, ByVal asmDir As String = "") As ComActCtx Ptr
	If (Len(manifestXml) = 0) Then Return NULL
	Dim pathA As String = ExePath() & "\_Com_regfree_tmp.xml"
	Dim f As Integer = FreeFile
	If (Open(pathA, For Output, As #f) <> 0) Then Return NULL
	Print #f, manifestXml;
	Close #f
	Dim ctx As ComActCtx Ptr = ComActCtxLoad(pathA, asmDir)
	Kill pathA
	Return ctx
End Function

End Namespace

' ----------------------------------------------------------------------------
' ComGenManifest: build an SxS manifest XML string from parameters
' ----------------------------------------------------------------------------
Private Function ComGenManifest(ByVal clsid As String, _
	ByVal progid As String = "", _
	ByVal fileName As String = "", _
	ByVal desc As String = "", _
	ByVal threadingModel As String = "Apartment", _
	ByVal asmName As String = "", _
	ByVal asmVersion As String = "1.0.0.0", _
	ByVal processorArch As String = "") As String

	If (Len(processorArch) = 0) Then
		#ifdef __FB_64BIT__
			processorArch = "amd64"
		#else
			processorArch = "x86"
		#endif
	End If

	Dim realAsmName As String = asmName
	If (Len(realAsmName) = 0) Then
		If (Len(progid) > 0) Then
			Dim dotPos As Long = InStr(progid, ".")
			If (dotPos > 0) Then
				realAsmName = Left(progid, dotPos - 1)
			Else
				realAsmName = progid
			End If
		Else
			realAsmName = "RegFree"
		End If
	End If

	Dim realFileName As String = fileName
	If (Len(realFileName) = 0) Then
		realFileName = "component.dll"
	End If

	Dim xml As String
	xml &= "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?>" & !"\r\n"
	xml &= "<assembly xmlns=""urn:schemas-microsoft-com:asm.v1"" manifestVersion=""1.0"">" & !"\r\n"
	xml &= "  <assemblyIdentity type=""win32""" & !"\r\n"
	xml &= "    name=""" & realAsmName & """" & !"\r\n"
	xml &= "    version=""" & asmVersion & """" & !"\r\n"
	xml &= "    processorArchitecture=""" & processorArch & """/>" & !"\r\n"
	xml &= "  <file name=""" & realFileName & """>" & !"\r\n"
	xml &= ComImpl.com_buildComClassXml(clsid, progid, desc, threadingModel)
	xml &= "  </file>" & !"\r\n"
	xml &= "</assembly>" & !"\r\n"

	Return xml
End Function

' ----------------------------------------------------------------------------
' ComGenManifestFile: generate a manifest XML and write it to the given file
' Returns: the path of the file written (empty = failure)
' ----------------------------------------------------------------------------
Private Function ComGenManifestFile(ByVal clsid As String, _
	ByVal progid As String = "", _
	ByVal fileName As String = "", _
	ByVal filePath As String = "", _
	ByVal desc As String = "", _
	ByVal threadingModel As String = "Apartment", _
	ByVal asmName As String = "", _
	ByVal asmVersion As String = "1.0.0.0") As String

	Dim xml As String = ComGenManifest(clsid, progid, fileName, desc, threadingModel, asmName, asmVersion)
	If (Len(xml) = 0) Then Return ""

	Dim realPath As String = filePath
	If (Len(realPath) = 0) Then
		Dim fullPath As String = ExePath()
		Dim lastSlash As Long = InStrRev(fullPath, "\")
		If (lastSlash > 0) Then
			realPath = Left(fullPath, lastSlash)
		End If
		Dim safeClsid As String = clsid
		Dim p1 As Long = InStr(safeClsid, "{")
		If (p1 > 0) Then safeClsid = Mid(safeClsid, p1 + 1)
		Dim p2 As Long = InStr(safeClsid, "}")
		If (p2 > 0) Then safeClsid = Left(safeClsid, p2 - 1)
		realPath &= safeClsid & ".manifest"
	End If

	Dim f As Integer = FreeFile
	If (Open(realPath, For Output, As #f) <> 0) Then Return ""
	Print #f, xml;
	Close #f

	Return realPath
End Function

' ----------------------------------------------------------------------------
' ComGenManifestMulti: a manifest for several COM classes (one DLL exposing multiple CoClasses)
' ----------------------------------------------------------------------------
Private Function ComGenManifestMulti(clsids() As String, _
	progids() As String, _
	ByVal fileName As String, _
	ByVal threadingModel As String = "Apartment", _
	ByVal asmName As String = "", _
	ByVal asmVersion As String = "1.0.0.0") As String

	Dim lo As Long = LBound(clsids)
	Dim hi As Long = UBound(clsids)
	If (hi < lo) Then Return ""

	Dim firstProgId As String = ""
	If (LBound(progids) <= UBound(progids)) Then firstProgId = progids(lo)

	Dim pArch As String
	#ifdef __FB_64BIT__
		pArch = "amd64"
	#else
		pArch = "x86"
	#endif

	Dim realAsmName As String = asmName
	If (Len(realAsmName) = 0) Then
		If (Len(firstProgId) > 0) Then
			Dim dotPos As Long = InStr(firstProgId, ".")
			If (dotPos > 0) Then
				realAsmName = Left(firstProgId, dotPos - 1)
			Else
				realAsmName = firstProgId
			End If
		Else
			realAsmName = "RegFree"
		End If
	End If

	Dim xml As String
	xml &= "<?xml version=""1.0"" encoding=""UTF-8"" standalone=""yes""?>" & !"\r\n"
	xml &= "<assembly xmlns=""urn:schemas-microsoft-com:asm.v1"" manifestVersion=""1.0"">" & !"\r\n"
	xml &= "  <assemblyIdentity type=""win32""" & !"\r\n"
	xml &= "    name=""" & realAsmName & """" & !"\r\n"
	xml &= "    version=""" & asmVersion & """" & !"\r\n"
	xml &= "    processorArchitecture=""" & pArch & """/>" & !"\r\n"
	xml &= "  <file name=""" & fileName & """>" & !"\r\n"
	Dim i As Long
	For i = lo To hi
		Dim pid As String = ""
		If (i - lo <= UBound(progids) - LBound(progids)) Then pid = progids(i - lo + LBound(progids))
		xml &= ComImpl.com_buildComClassXml(clsids(i), pid, "", threadingModel)
	Next i
	xml &= "  </file>" & !"\r\n"
	xml &= "</assembly>" & !"\r\n"

	Return xml
End Function


' ============================================================================
' Registry redirection
' ============================================================================
Private Function ComRegOverride_Begin(ByVal tempSubKey As String = "RegFreeCOM") As Boolean
	Dim st As ComImpl.ComRegOverrideState Ptr = @ComImpl.gRegOverride
	If (st->active) Then Return True
	st->tempKey = ComImpl.com_createTempRegKey(HKEY_CURRENT_USER, tempSubKey)
	If (st->tempKey = NULL) Then Return False
	st->active = True
	Return True
End Function

Private Function ComRegOverride_End() As Boolean
	Dim st As ComImpl.ComRegOverrideState Ptr = @ComImpl.gRegOverride
	If (Not st->active) Then Return True
	If (st->tempKey <> NULL) Then
		RegCloseKey(st->tempKey)
		st->tempKey = NULL
	End If
	Com_regDeleteTreeA(HKEY_CURRENT_USER, "Software\RegFreeCOM")
	If (st->hActCtx <> NULL) Then
		If (st->active) Then DeactivateActCtx(0, st->cookie)
		ReleaseActCtx(st->hActCtx)
		st->hActCtx = NULL
		st->cookie = 0
	End If
	st->active = False
	Return True
End Function

Private Function ComRegOverride_GetTempPath() As String
	Return "HKCU\Software\RegFreeCOM"
End Function

Private Function ComRegOverride_RegisterServer(ByVal clsid As String, _
	ByVal progid As String, _
	ByVal dllPath As String, _
	ByVal desc As String = "", _
	ByVal threadingModel As String = "Apartment") As Boolean

	Dim st As ComImpl.ComRegOverrideState Ptr = @ComImpl.gRegOverride
	If (Not st->active) Then Return False

	Dim basePath As String = "Software\Classes"
	Dim hKey As HKEY = NULL
	Dim disp As DWORD = 0

	Dim isDll As Boolean = True
	Dim ext As String = LCase(Right(dllPath, 4))
	If (ext = ".exe") Then isDll = False

	Dim clsidPath As String = basePath & "\CLSID\{" & clsid & "}"
	If (RegCreateKeyExA(HKEY_CURRENT_USER, StrPtr(clsidPath), 0, NULL, _
		REG_OPTION_NON_VOLATILE, KEY_ALL_ACCESS, NULL, @hKey, @disp) = ERROR_SUCCESS) Then
		If (Len(desc) > 0) Then
			RegSetValueExA(hKey, NULL, 0, REG_SZ, Cast(UByte Ptr, StrPtr(desc)), Len(desc) + 1)
		End If
		RegCloseKey(hKey)
	End If

	Dim serverKey As String = clsidPath & IIf(isDll, "\InprocServer32", "\LocalServer32")
	If (RegCreateKeyExA(HKEY_CURRENT_USER, StrPtr(serverKey), 0, NULL, _
		REG_OPTION_NON_VOLATILE, KEY_ALL_ACCESS, NULL, @hKey, @disp) = ERROR_SUCCESS) Then
		RegSetValueExA(hKey, NULL, 0, REG_SZ, Cast(UByte Ptr, StrPtr(dllPath)), Len(dllPath) + 1)
		If (isDll) Then
			RegSetValueExA(hKey, "ThreadingModel", 0, REG_SZ, _
				Cast(UByte Ptr, StrPtr(threadingModel)), Len(threadingModel) + 1)
		End If
		RegCloseKey(hKey)
	End If

	If (Len(progid) > 0) Then
		Dim progidBase As String = basePath & "\" & progid
		If (RegCreateKeyExA(HKEY_CURRENT_USER, StrPtr(progidBase), 0, NULL, _
			REG_OPTION_NON_VOLATILE, KEY_ALL_ACCESS, NULL, @hKey, @disp) = ERROR_SUCCESS) Then
			Dim clsidVal As String = "CLSID\{" & clsid & "}"
			RegSetValueExA(hKey, NULL, 0, REG_SZ, _
				Cast(UByte Ptr, StrPtr(clsidVal)), Len(clsidVal) + 1)
			RegCloseKey(hKey)
		End If

		Dim progidKey As String = clsidPath & "\ProgID"
		If (RegCreateKeyExA(HKEY_CURRENT_USER, StrPtr(progidKey), 0, NULL, _
			REG_OPTION_NON_VOLATILE, KEY_ALL_ACCESS, NULL, @hKey, @disp) = ERROR_SUCCESS) Then
			RegSetValueExA(hKey, NULL, 0, REG_SZ, Cast(UByte Ptr, StrPtr(progid)), Len(progid) + 1)
			RegCloseKey(hKey)
		End If
	End If

	Return True
End Function

Private Function ComRegOverride_UnregisterServer(ByVal clsid As String, ByVal progid As String = "") As Boolean
	Dim st As ComImpl.ComRegOverrideState Ptr = @ComImpl.gRegOverride
	If (Not st->active) Then Return False

	Dim basePath As String = "Software\Classes"
	Dim clsidPath As String = basePath & "\CLSID\{" & clsid & "}"

	If (Len(progid) > 0) Then
		Dim progidBase As String = basePath & "\" & progid
		Com_regDeleteTreeA(HKEY_CURRENT_USER, StrPtr(progidBase))
		RegDeleteKeyA(HKEY_CURRENT_USER, StrPtr(progidBase))
	End If

	Com_regDeleteTreeA(HKEY_CURRENT_USER, StrPtr(clsidPath))
	Return True
End Function


' ============================================================================
' Create a COM object from an embedded manifest XML string
' ============================================================================
Private Function ComCreateFromEmbedded(ByVal manifestXml As String, _
	ByVal clsid As String, _
	ByVal riid As Const GUID Ptr = @IID_IDispatch, _
	ByVal asmDir As String = "") As IDispatch Ptr

	If (Len(manifestXml) = 0) Then Return NULL

	Dim ctx As ComImpl.ComActCtx Ptr = ComImpl.ComActCtxFromXml(manifestXml, asmDir)
	If (ctx = NULL) Then Return NULL

	Dim c As CLSID
	Dim wsClsid As WString * 64
	wsClsid = clsid
	If (CLSIDFromString(@wsClsid, @c) <> S_OK) Then
		ComImpl.ComActCtxFree(ctx)
		Return NULL
	End If

	Dim ppv As Any Ptr Ptr = NULL
	If (ComImpl.ComActCtxActivate(ctx)) Then
		CoCreateInstance(@c, NULL, CLSCTX_INPROC_SERVER, riid, @ppv)
		ComImpl.ComActCtxDeactivate(ctx)
	End If
	ComImpl.ComActCtxFree(ctx)
	Return Cast(IDispatch Ptr, ppv)
End Function


' ============================================================================
' Unified creation API
' ============================================================================
Private Function Com_isInprocServer(ByVal path As String) As Boolean
	If (Len(path) = 0) Then Return False
	Dim ext As String = LCase(Right(path, 4))
	Return (ext = ".dll") OrElse (ext = ".ocx")
End Function

Private Function Com_isLocalServer(ByVal path As String) As Boolean
	If (Len(path) = 0) Then Return False
	Dim ext As String = LCase(Right(path, 4))
	Return (ext = ".exe")
End Function

' ComCreateAuto: one-shot COM object creation
'   Tries in order: DLL/OCX -> EXE -> system registry -> SxS manifest
Private Function ComCreateAuto(ByVal clsidStr As String, _
	ByVal serverPath As String, _
	ByVal riid As Const GUID Ptr = @IID_IDispatch, _
	ByVal progid As String = "", _
	ByVal asmDir As String = "") As IDispatch Ptr

	ComLastError.hr = S_OK
	ComLastError.description = ""

	Dim c As CLSID
	Dim wsClsid As WString * 64
	Dim hasClsid As Boolean = (Len(clsidStr) > 0)

	If (hasClsid) Then
		wsClsid = clsidStr
		If (CLSIDFromString(@wsClsid, @c) <> S_OK) Then
			ComLastError.hr = E_INVALIDARG
			ComLastError.description = "Invalid CLSID: " & clsidStr
			Return NULL
		End If
	End If

	' path 1: DLL/OCX -> DllGetClassObject
	If (Com_isInprocServer(serverPath)) AndAlso (hasClsid) Then
		Dim p As IDispatch Ptr = NULL
		Dim hr As HRESULT = ComImpl.ComCreateFromDll(clsidStr, serverPath, riid, @p)
		If (hr = S_OK) AndAlso (p <> NULL) Then
			ComLastError.hr = hr
			Return p
		End If
	End If

	' path 2: EXE -> CoCreateInstance (out of process)
	If (Com_isLocalServer(serverPath)) AndAlso (hasClsid) Then
		Dim p As IDispatch Ptr = NULL
		Dim hr As HRESULT = CoCreateInstance(@c, NULL, CLSCTX_LOCAL_SERVER, riid, @p)
		If (hr = S_OK) AndAlso (p <> NULL) Then
			ComLastError.hr = hr
			Return p
		End If
	End If

	' path 3: system registry -> CoCreateInstance
	If (Len(progid) > 0) Then
		Dim p As IDispatch Ptr = NULL
		Dim pid As WString * 128
		pid = progid
		Dim c2 As CLSID
		If (CLSIDFromProgID(@pid, @c2) = S_OK) Then
			p = ComImpl.ComCreateClsid(c2)
			If (p <> NULL) Then
				ComLastError.hr = S_OK
				Return p
			End If
		End If
	End If

	If (hasClsid) Then
		Dim p As IDispatch Ptr = ComImpl.ComCreateClsid(c)
		If (p <> NULL) Then
			ComLastError.hr = S_OK
			Return p
		End If
	End If

	' path 4: SxS generated manifest
	If (Len(serverPath) > 0) AndAlso (hasClsid) Then
		Dim dllName As String = Mid(serverPath, InStrRev(serverPath, "\") + 1)
		Dim manifestXml As String = ComGenManifest(clsidStr, progid, dllName, "", "Apartment")
		If (Len(manifestXml) > 0) Then
			Dim asmDir2 As String = asmDir
			If (Len(asmDir2) = 0) Then
				asmDir2 = left(serverPath, InStrRev(serverPath, "\"))
			End If
			Dim ctx As ComImpl.ComActCtx Ptr = ComImpl.ComActCtxFromXml(manifestXml, asmDir2)
			If (ctx <> NULL) Then
				Dim ppv As Any Ptr Ptr = NULL
				If (ComImpl.ComActCtxActivate(ctx)) Then
					CoCreateInstance(@c, NULL, CLSCTX_INPROC_SERVER, riid, @ppv)
					ComImpl.ComActCtxDeactivate(ctx)
				End If
				ComImpl.ComActCtxFree(ctx)
				If (ppv <> NULL) Then
					ComLastError.hr = S_OK
					Return Cast(IDispatch Ptr, ppv)
				End If
			End If
		End If
	End If

	ComLastError.hr = CO_E_CLASSSTRING
	ComLastError.description = "ComCreateAuto: all creation paths failed"
	Return NULL
End Function

' ComCreateAutoManifest: goes exclusively through the SxS manifest path
Private Function ComCreateAutoManifest(ByVal clsidStr As String, _
	ByVal serverPath As String, _
	ByVal progid As String = "", _
	ByVal riid As Const GUID Ptr = @IID_IDispatch) As IDispatch Ptr

	If (Len(clsidStr) = 0) OrElse (Len(serverPath) = 0) Then Return NULL

	Dim dllName As String = Mid(serverPath, InStrRev(serverPath, "\") + 1)
	Dim asmDir As String = Left(serverPath, InStrRev(serverPath, "\"))
	Dim manifestXml As String = ComGenManifest(clsidStr, progid, dllName, "", "Apartment")

	If (Len(manifestXml) = 0) Then Return NULL
	Return ComCreateFromEmbedded(manifestXml, clsidStr, riid, asmDir)
End Function


' ============================================================================
' ComArg: converts FB types to COM VARIANT automatically (used by ComObject.Put/Get/Invoke)
' ----------------------------------------------------------------------------
' Just pass FB values at the call site, FB picks the matching constructor implicitly and chooses the COM type,
' so wrapping with ComVar(...) is no longer needed:
'   grid.Put "TextMatrix", 1, 0, "Zhang San"       ' VT_I4, VT_I4, VT_BSTR
'   dim n as double = VarToNum(obj.Invoke("Eval", "1+2*3"))   ' VT_BSTR
'   obj.Put "Visible", true                   ' VT_BOOL
'   dim v as VARIANT = obj.Get("TextMatrix", 1, 1)   ' VT_I4, VT_I4
' Supports: integers (VT_I4, longint becomes VT_I8), single/double (VT_R4/VT_R8),
'       boolean (VT_BOOL), string (VT_BSTR), VARIANT (passed through),
'       IDispatch ptr (VT_DISPATCH, AddRef'd automatically).
' Ownership: a ComArg owns its VARIANT (vval) and, when psaOwned is set, its SAFEARRAY
' (parray); copies are deep and the destructor frees them. An IDispatch pointer (kind 8)
' and the pointers of ComRef/ComArgOut are borrowed.
Type ComVal_ As ComVal
Type ComObject_ As ComObject
Type ComChain_ As ComChain
Type ComArg
	Declare Constructor()
	' an object is passed as the object: without these the compiler takes the String of it
	Declare Constructor(ByRef o As ComObject_)
	Declare Operator let(ByRef o As ComObject_)
	Declare Constructor(ByRef cv As ComVal_)
	Declare Operator let(ByRef cv As ComVal_)
	Declare Constructor(ByRef ch As ComChain_)
	Declare Operator let(ByRef ch As ComChain_)
	Declare Constructor(ByRef rhs As ComArg)
	Declare Destructor()
	Declare Operator let(ByRef rhs As ComArg)
	Declare Constructor(ByRef s As WString)
	Declare Operator let(ByRef s As WString)
	Declare Constructor(ByVal v As Long)
	Declare Constructor(ByVal v As LongInt)
	Declare Constructor(ByVal v As Single)
	Declare Constructor(ByVal v As Double)
	Declare Constructor(ByVal v As Boolean)
	Declare Constructor(ByVal s As String)
	Declare Constructor(ByVal v As VARIANT)
	Declare Constructor(ByVal p As IDispatch Ptr)
	Declare Constructor(ByVal v As CURRENCY)
	Declare Constructor(ca() As ComArg)
	Declare Constructor(ByVal psa As SAFEARRAY Ptr)
	Declare Operator let(ByVal v As Long)
	Declare Operator let(ByVal v As LongInt)
	Declare Operator let(ByVal v As Single)
	Declare Operator let(ByVal v As Double)
	Declare Operator let(ByVal v As Boolean)
	Declare Operator let(ByVal s As String)
	Declare Operator let(ByVal v As VARIANT)
	Declare Operator let(ByVal v As CURRENCY)
	kind As Long
	ival As Long
	lval As LongInt
	dval As Double
	bval As Boolean
	sval As String
	oval As IDispatch Ptr
	vval As VARIANT
	parray As SAFEARRAY Ptr
	cyVal As CURRENCY
	psaOwned As Boolean  ' parray was built for this argument and is destroyed with it
	refvt As UShort      ' for kind 13 (typed byref): the VT_xxx of the referenced FB variable
End Type
Private Constructor ComArg()
	kind = 0
End Constructor
Private Constructor ComArg(ByRef rhs As ComArg)
	This = rhs
End Constructor
Private Destructor ComArg()
	Dim isObj As Boolean = (vval.vt = VT_DISPATCH) OrElse (vval.vt = VT_UNKNOWN)
	If (gComClosed = False) OrElse (isObj = False) Then VariantClear(@vval)
	If (psaOwned) AndAlso (parray <> NULL) Then SafeArrayDestroy(parray)
	parray = NULL
End Destructor
Private Operator ComArg.let(ByRef rhs As ComArg)
	If (@This = @rhs) Then Return
	If (psaOwned) AndAlso (parray <> NULL) Then SafeArrayDestroy(parray)
	kind = rhs.kind
	ival = rhs.ival
	lval = rhs.lval
	dval = rhs.dval
	bval = rhs.bval
	sval = rhs.sval
	oval = rhs.oval
	cyVal = rhs.cyVal
	refvt = rhs.refvt
	parray = rhs.parray
	psaOwned = rhs.psaOwned
	If (psaOwned) AndAlso (parray <> NULL) Then
		Dim psaCopy As SAFEARRAY Ptr = NULL
		If (SafeArrayCopy(rhs.parray, @psaCopy) <> S_OK) Then psaCopy = NULL
		parray = psaCopy
	End If
	VariantClear(@vval)
	If (rhs.kind = 7) Then VariantCopy(@vval, @rhs.vval)
End Operator
' the text goes to COM as it is, no code page conversion
Private Constructor ComArg(ByRef s As WString)
	This = s
End Constructor
Private Operator ComArg.let(ByRef s As WString)
	VariantClear(@vval)
	kind = 7
	vval.vt = VT_BSTR
	vval.bstrVal = SysAllocString(@s)
End Operator
Private Constructor ComArg(ByVal v As Long)
	kind = 1
	ival = v
End Constructor
Private Constructor ComArg(ByVal v As LongInt)
	kind = 2
	lval = v
End Constructor
Private Constructor ComArg(ByVal v As Single)
	kind = 3
	dval = v
End Constructor
Private Constructor ComArg(ByVal v As Double)
	kind = 4
	dval = v
End Constructor
Private Constructor ComArg(ByVal v As Boolean)
	kind = 5
	bval = v
End Constructor
Private Constructor ComArg(ByVal s As String)
	kind = 6
	sval = s
End Constructor
Private Constructor ComArg(ByVal v As VARIANT)
	kind = 7
	VariantCopy(@vval, @v)
End Constructor
Private Constructor ComArg(ByVal p As IDispatch Ptr)
	kind = 8
	oval = p
End Constructor
Private Constructor ComArg(ByVal v As CURRENCY)
	kind = 12
	cyVal = v
End Constructor
Private Constructor ComArg(ByVal psa As SAFEARRAY Ptr)
	kind = 9
	parray = psa
End Constructor

' Take over a SAFEARRAY: it is destroyed with the ComArg
Private Function ComArgTakePsa(ByVal psa As SAFEARRAY Ptr) As ComArg
	Dim a As ComArg
	a.kind = 9
	a.parray = psa
	a.psaOwned = True
	Return a
End Function

' Build a byref output ComArg: points at the caller's VARIANT v (the server writes it, read v after the call)
Private Function ComArgOut(ByRef v As VARIANT) As ComArg
	Dim a As ComArg
	a.kind = 11
	a.oval = Cast(IDispatch Ptr, @v)
	Return a
End Function

' ============================================================================
' ComVal: the public unified value type (internally ComArg, the outside never touches VARIANT/ComArg).
'   Usage: use it for both writing and reading mixed arrays -- dim m(1 to 2, 1 to 3) as ComVal, assign elements directly:
'     m(1,1) = 1.5 : m(1,2) = "s12" : m(1,3) = true
'     rng["Value"].Set(m())                  ' write
'     dim rd() as ComVal : rng["Value"].Arr2D(rd())   ' read
'     print rd(1,1)                          ' cast turns it into string/double/... automatically
'   A ComVal element is a native FB value internally (strings are managed), no VariantClear/BSTR needed.
'   Note: a VARIANT is copied, the caller still clears its own one; cast() As VARIANT returns a copy too.
' ============================================================================
Type ComVal
	' ---- in: build from any FB native, object or string pointer ----
	Declare Constructor()
	Declare Constructor(ByVal v As Long)
	Declare Constructor(ByVal v As LongInt)
	Declare Constructor(ByVal v As Single)
	Declare Constructor(ByVal v As Double)
	Declare Constructor(ByVal v As Boolean)
	Declare Constructor(ByVal v As String)
	Declare Constructor(ByRef v As WString)
	Declare Constructor(ByVal v As ZString Ptr)
	Declare Constructor(ByVal v As WString Ptr)
	Declare Constructor(ByVal v As CURRENCY)
	Declare Constructor(ByVal v As VARIANT)
	Declare Constructor(ByVal p As VARIANT Ptr)
	Declare Constructor(ByVal p As IDispatch Ptr)
	Declare Constructor(ByVal psa As SAFEARRAY Ptr)
	' ---- assignment ----
	Declare Operator let(ByVal v As Long)
	Declare Operator let(ByVal v As LongInt)
	Declare Operator let(ByVal v As Single)
	Declare Operator let(ByVal v As Double)
	Declare Operator let(ByVal v As Boolean)
	Declare Operator let(ByVal s As String)
	Declare Operator let(ByVal v As VARIANT)
	Declare Operator let(ByVal v As CURRENCY)
	Declare Operator let(ByVal p As IDispatch Ptr)
	Declare Operator let(ByRef s As WString)
	' ---- out: FB picks the right conversion from the context ----
	Declare Operator cast() As Long
	Declare Operator cast() As LongInt
	Declare Operator cast() As Single
	Declare Operator cast() As Double
	Declare Operator cast() As Boolean
	Declare Operator cast() As String
	Declare Operator cast() As CURRENCY
	Declare Operator cast() As VARIANT
	Declare Operator cast() As IDispatch Ptr
	Declare Operator cast() As ComArg        ' lets a ComVal be passed anywhere a ComArg is expected
	' the text without the loss of a code page conversion; the reference is valid until
	' the next call for the same ComVal or its end
	Declare Function ToWString() ByRef As WString
	' ---- inspection ----
	Declare Function VT() As UShort
	Declare Function TypeName() As String
	Declare Function IsEmpty() As Boolean
	Declare Function IsNull() As Boolean
	Declare Function IsObj() As Boolean
	Declare Function IsArray() As Boolean
	Declare Function Missing() As Boolean
	' ---- pointer interop ----
	Declare Function RawPtr() As Any Ptr       ' raw pointer carried inside (VT_BYREF / VT_DISPATCH / SAFEARRAY data)
	Declare Function Data() As Any Ptr         ' direct pointer to a SAFEARRAY payload, zero copy
	Declare Function Count() As Long           ' element count of a SAFEARRAY
	Declare Function CopyTo(ByVal dst As Any Ptr, ByVal maxBytes As Long = 0) As Long  ' copy a SAFEARRAY into a raw FB buffer
	arg As ComArg
	txt As ComArg                              ' holds the text returned by ToWString
End Type
' Take over the VARIANT returned by a call (v is emptied)
Declare Function ComValTake(ByRef v As VARIANT) As ComVal
' ---- constructors: build from any FB native, object or string pointer ----
Private Constructor ComVal()
End Constructor
Private Constructor ComVal(ByVal v As Long)
	arg.kind = 1
	arg.ival = v
End Constructor
Private Constructor ComVal(ByVal v As LongInt)
	arg.kind = 2
	arg.lval = v
End Constructor
Private Constructor ComVal(ByVal v As Single)
	arg.kind = 3
	arg.dval = v
End Constructor
Private Constructor ComVal(ByVal v As Double)
	arg.kind = 4
	arg.dval = v
End Constructor
Private Constructor ComVal(ByVal v As Boolean)
	arg.kind = 5
	arg.bval = v
End Constructor
Private Constructor ComVal(ByVal v As String)
	arg.kind = 6
	arg.sval = v
End Constructor
Private Constructor ComVal(ByVal v As ZString Ptr)
	arg.kind = 6
	If (v <> NULL) Then arg.sval = *v Else arg.sval = ""
End Constructor
Private Constructor ComVal(ByVal v As WString Ptr)
	arg.kind = 6
	If (v <> NULL) Then arg = *v Else arg.sval = ""
End Constructor
Private Constructor ComVal(ByRef v As WString)
	arg = v
End Constructor
Private Constructor ComVal(ByVal v As CURRENCY)
	arg.kind = 12
	arg.cyVal = v
End Constructor
Private Constructor ComVal(ByVal v As VARIANT)
	arg = v
End Constructor
Private Constructor ComVal(ByVal p As VARIANT Ptr)
	If (p <> NULL) Then
		arg = *p
	End If
End Constructor
Private Constructor ComVal(ByVal p As IDispatch Ptr)
	arg.kind = 8
	arg.oval = p
End Constructor
Private Constructor ComVal(ByVal psa As SAFEARRAY Ptr)
	arg.kind = 9
	arg.parray = psa
End Constructor

Private Operator ComVal.let(ByVal v As Long)
	arg.kind = 1
	arg.ival = v
End Operator
Private Operator ComVal.let(ByVal v As LongInt)
	arg.kind = 2
	arg.lval = v
End Operator
Private Operator ComVal.let(ByVal v As Single)
	arg.kind = 3
	arg.dval = v
End Operator
Private Operator ComVal.let(ByVal v As Double)
	arg.kind = 4
	arg.dval = v
End Operator
Private Operator ComVal.let(ByVal v As Boolean)
	arg.kind = 5
	arg.bval = v
End Operator
Private Operator ComVal.let(ByVal s As String)
	arg.kind = 6
	arg.sval = s
End Operator
Private Operator ComVal.let(ByVal v As VARIANT)
	arg = v
End Operator
Private Operator ComVal.let(ByRef s As WString)
	arg = s
End Operator
Private Operator ComVal.let(ByVal v As CURRENCY)
	arg.kind = 12
	arg.cyVal = v
End Operator
Private Operator ComVal.let(ByVal p As IDispatch Ptr)
	arg.kind = 8
	arg.oval = p
End Operator
Private Operator ComVal.cast() As Long
	Select Case arg.kind
		Case 1 : Return arg.ival
		Case 2 : Return arg.lval
		Case 3, 4 : Return arg.dval
		Case 5 : Return IIf(arg.bval, -1, 0)
		Case 6 : Return ValInt(arg.sval)
		Case 7 : Return VarToInt(arg.vval)
	End Select
	Return 0
End Operator
Private Operator ComVal.cast() As LongInt
	Select Case arg.kind
		Case 1 : Return arg.ival
		Case 2 : Return arg.lval
		Case 3, 4 : Return CLngInt(arg.dval)
		Case 5 : Return IIf(arg.bval, -1, 0)
		Case 6 : Return ValLng(arg.sval)
		Case 7 : Return VarToInt64(arg.vval)
	End Select
	Return 0
End Operator
Private Operator ComVal.cast() As Single
	Select Case arg.kind
		Case 1 : Return arg.ival
		Case 2 : Return arg.lval
		Case 3, 4 : Return arg.dval
		Case 5 : Return IIf(arg.bval, -1, 0)
		Case 6 : Return ComImpl.ComStrToNum(arg.sval)
		Case 7 : Return VarToNum(arg.vval)
	End Select
	Return 0
End Operator
Private Operator ComVal.cast() As Double
	Select Case arg.kind
		Case 1 : Return arg.ival
		Case 2 : Return arg.lval
		Case 3, 4 : Return arg.dval
		Case 5 : Return IIf(arg.bval, -1, 0)
		Case 6 : Return ComImpl.ComStrToNum(arg.sval)
		Case 7 : Return VarToNum(arg.vval)
	End Select
	Return 0
End Operator
Private Operator ComVal.cast() As Boolean
	Select Case arg.kind
		Case 1 : Return (arg.ival <> 0)
		Case 2 : Return (arg.lval <> 0)
		Case 3, 4 : Return (arg.dval <> 0)
		Case 5 : Return arg.bval
		Case 6 : Return (ValInt(arg.sval) <> 0)
		Case 7 : Return VarToBool(arg.vval)
	End Select
	Return False
End Operator
Private Operator ComVal.cast() As String
	Select Case arg.kind
		Case 1 : Return Str(arg.ival)
		Case 2 : Return Str(arg.lval)
		Case 3, 4 : Return Str(arg.dval)
		Case 5 : Return IIf(arg.bval, "true", "false")
		Case 6 : Return arg.sval
		Case 7 : If (arg.vval.vt = VT_BOOL) Then Return IIf(arg.vval.boolVal <> 0, "true", "false") Else Return VarToStr(arg.vval)
		Case 8 : If (arg.oval = NULL) Then Return "Nothing" Else Return "Object"
		Case 9 : Return "Array(" & Count() & ")"
		Case 10 : Return ""
		Case 12 : Return "CURRENCY"
	End Select
	Return ""
End Operator
Private Operator ComVal.cast() As CURRENCY
	Select Case arg.kind
		Case 12 : Return arg.cyVal
	End Select
	Dim zeroCcy As CURRENCY
	Return zeroCcy
End Operator

Private Function ComValTake(ByRef v As VARIANT) As ComVal
	Dim c As ComVal
	c.arg.kind = 7
	c.arg.vval = v
	v.vt = VT_EMPTY
	Return c
End Function

Private Function ComVal.ToWString() ByRef As WString
	Static emptyText As WString * 2
	If (arg.kind = 7) AndAlso (arg.vval.vt = VT_BSTR) Then
		If (arg.vval.bstrVal <> NULL) Then Return *Cast(WString Ptr, arg.vval.bstrVal)
		Return emptyText
	End If
	VariantClear(@txt.vval)
	txt.kind = 7
	If (arg.kind = 7) AndAlso ((arg.vval.vt And VT_BYREF) <> 0) Then
		VariantCopyInd(@txt.vval, @arg.vval)
	End If
	If (txt.vval.vt <> VT_BSTR) Then txt = WStr(Cast(String, This))
	If (txt.vval.bstrVal = NULL) Then Return emptyText
	Return *Cast(WString Ptr, txt.vval.bstrVal)
End Function

' ---- inspection: look at a value without converting it ----
Private Function ComVal.VT() As UShort
	Select Case arg.kind
		Case 1 : Return VT_I4
		Case 2 : Return VT_I8
		Case 3 : Return VT_R4
		Case 4 : Return VT_R8
		Case 5 : Return VT_BOOL
		Case 6 : Return VT_BSTR
		Case 7 : Return arg.vval.vt
		Case 8 : If (arg.oval = NULL) Then Return VT_EMPTY Else Return VT_DISPATCH
		Case 9 : Dim e9 As UShort = VT_VARIANT
			If (arg.parray <> NULL) Then SafeArrayGetVartype(arg.parray, @e9)
			Return VT_ARRAY Or e9
		Case 10 : Return VT_ERROR
		Case 12 : Return VT_CY
	End Select
	Return VT_EMPTY
End Function
Private Function ComVal.TypeName() As String
	If (Missing()) Then Return "Missing"
	If ((VT() And VT_ARRAY) <> 0) Then Return "Array(" & Count() & ")"
	Select Case (VT() And VT_TYPEMASK)
		Case VT_EMPTY : Return "Empty"
		Case VT_NULL : Return "Null"
		Case VT_I2 : Return "Integer"
		Case VT_I4 : Return "Long"
		Case VT_I8 : Return "LongLong"
		Case VT_R4 : Return "Single"
		Case VT_R8 : Return "Double"
		Case VT_BOOL : Return "Boolean"
		Case VT_BSTR : Return "String"
		Case VT_DISPATCH : Return "Object"
		Case VT_UNKNOWN : Return "Object"
		Case VT_CY : Return "Currency"
		Case VT_DATE : Return "Date"
		Case VT_ERROR : Return "Error"
	End Select
	Return "Variant"
End Function
Private Function ComVal.IsEmpty() As Boolean
	If (arg.kind = 7) Then Return ((arg.vval.vt And VT_TYPEMASK) = VT_EMPTY)
	Return (arg.kind = 0)
End Function
Private Function ComVal.IsNull() As Boolean
	If (arg.kind = 7) Then Return ((arg.vval.vt And VT_TYPEMASK) = VT_NULL)
	Return False
End Function
Private Function ComVal.IsObj() As Boolean
	If (arg.kind = 8) Then Return (arg.oval <> NULL)
	If (arg.kind = 7) Then Return ((arg.vval.vt And VT_TYPEMASK) = VT_DISPATCH)
	Return False
End Function
Private Function ComVal.IsArray() As Boolean
	If (arg.kind = 9) Then Return (arg.parray <> NULL)
	If (arg.kind = 7) Then Return ((arg.vval.vt And VT_ARRAY) <> 0)
	Return False
End Function
Private Function ComVal.Missing() As Boolean
	Return (arg.kind = 10)
End Function

' ---- pointer interop ----
' Raw pointer carried inside the value: an object pointer, a byref slot, or SAFEARRAY data.
Private Function ComVal.RawPtr() As Any Ptr
	Select Case arg.kind
		Case 8, 11, 13 : Return arg.oval
		Case 9 : Return Data()
	End Select
	Return NULL
End Function
' Resolve the underlying SAFEARRAY, whether it is held directly (kind 9) or inside a VARIANT (kind 7).
Private Function comval_psa(ByRef c As ComVal) As SAFEARRAY Ptr
	If (c.arg.kind = 9) Then Return c.arg.parray
	If (c.arg.kind = 7) AndAlso ((c.arg.vval.vt And VT_ARRAY) <> 0) Then Return c.arg.vval.parray
	Return NULL
End Function
' Direct pointer to the SAFEARRAY payload -- no copy, valid while this ComVal is alive.
Private Function ComVal.Data() As Any Ptr
	Dim psa As SAFEARRAY Ptr = comval_psa(This)
	If (psa <> NULL) Then Return psa->pvData
	Return NULL
End Function
' Element count of a SAFEARRAY (total across all dimensions).
Private Function ComVal.Count() As Long
	Dim psa As SAFEARRAY Ptr = comval_psa(This)
	If (psa = NULL) Then Return 0
	Dim nd As Long = SafeArrayGetDim(psa)
	If (nd <= 0) Then Return 0
	Dim total As Long = 1
	For d As Long = 1 To nd
		Dim ub As Long = 0, lb As Long = 0
		SafeArrayGetLBound(psa, d, @lb)
		SafeArrayGetUBound(psa, d, @ub)
		total *= (ub - lb + 1)
	Next
	Return total
End Function
' Copy the SAFEARRAY payload into a raw FB buffer -- the pointer bridge out of COM.
'   dim buf(0 to 99) as byte : v.CopyTo(@buf(0), 100)
' Returns the number of bytes copied, or -1 when the value is not an array.
Private Function ComVal.CopyTo(ByVal dst As Any Ptr, ByVal maxBytes As Long = 0) As Long
	Dim psa As SAFEARRAY Ptr = comval_psa(This)
	Dim p As Any Ptr = Data()
	If (p = NULL) OrElse (dst = NULL) OrElse (psa = NULL) Then Return -1
	Dim cb As Long = Count() * psa->cbElements
	If (maxBytes > 0) AndAlso (cb > maxBytes) Then cb = maxBytes
	If (cb > 0) Then memcpy(dst, p, cb)
	Return cb
End Function

' Currency helper functions (disabled for now due to FB type limitations)
' function ComVal_CurrencyToDouble(byval c as CURRENCY) as double
' 	return c / 10000.0
' end function
' function ComVal_DoubleToCurrency(byval d as double) as CURRENCY
' 	return d * 10000
' end function

' Missing argument sentinel: pass ComMiss() to mean "this argument was not supplied" (becomes VT_ERROR/DISP_E_PARAMNOTFOUND).
' Useful to skip a middle optional argument: obj.Invoke("Foo", "a", ComMiss, "c")
Private Function ComMiss() As ComArg
	Dim r As ComArg
	r.kind = 10
	Return r
End Function

' ============================================================================
' ComNA: named arguments (the counterpart of VBA arg:=value).
'   name = "" means a positional argument; name <> "" means a named argument (resolved to a dispid via GetIDsOfNames).
'   Usage (positional first, named last, same as VBA):
'     dim na(1 to 3) as ComNA
'     na(1) = ComNA("Text", "hello")
'     na(2) = ComNA("Number", 42)
'     na(3) = ComNA("Flag", true)
'     obj.InvokeNamed("Foo", na())      ' == VBA  obj.Foo Text:="hello", Number:=42, Flag:=True
'   positional shorthand:
'     na(1) = ComNA("First")            ' positional == ComNA("", "First")
'     obj.InvokeNamed("Foo", na())
'   Omitting optional arguments: simply leave them out (named form naturally supports passing only what you need).
' ============================================================================
Type ComNA
	name As String
	arg As ComArg
	Declare Constructor()
	Declare Constructor(ByVal a As ComArg)
	Declare Constructor(ByVal n As String, ByVal a As ComArg)
End Type
Private Constructor ComNA()
	name = ""
	arg = ComArg()
End Constructor
Private Constructor ComNA(ByVal a As ComArg)
	name = ""
	arg = a
End Constructor
Private Constructor ComNA(ByVal n As String, ByVal a As ComArg)
	name = n
	arg = a
End Constructor

' ============================================================================
' Named: shorthand for a named argument (VBA arg:=value style)
'   Usage:
'     dim na(1 to 3) as ComNA
'     na(1) = Named("Text", "hello")
'     na(2) = Named("Number", 42)
'     na(3) = Named("Flag", true)
'     obj.InvokeNamed("Foo", na())
'   Positional argument: NamedPos("First") or simply ComNA("First")
'   Note: takes a ComArg and passes it straight through, avoiding ambiguous implicit VARIANT conversion
' ============================================================================
Private Function Named(ByVal n As String, ByVal a As ComArg) As ComNA
	Return ComNA(n, a)
End Function
' Positional argument shorthand
Private Function NamedPos(ByVal a As ComArg) As ComNA
	Return ComNA(a)
End Function

' ComArg -> VARIANT (the caller must VariantClear the result; strings/objects are independent references)
Namespace ComImpl

Private Function ComArgToVariant(ByRef a As ComArg) As VARIANT
	Dim v As VARIANT
	VariantInit(@v)
	Select Case a.kind
		Case 1
			v.vt = VT_I4
			v.lVal = a.ival
		Case 2
			v.vt = VT_I8
			v.llVal = a.lval
		Case 3
			v.vt = VT_R4
			v.fltVal = a.dval
		Case 4
			v.vt = VT_R8
			v.dblVal = a.dval
		Case 5
			v.vt = VT_BOOL
			v.boolVal = IIf(a.bval, -1, 0)
		Case 6
			v.vt = VT_BSTR
			v.bstrVal = ComToBstr(a.sval)
		Case 7
			VariantCopy(@v, @a.vval)
		Case 8
			v.vt = VT_DISPATCH
			v.pdispVal = a.oval
			If (a.oval <> NULL) Then a.oval->lpVtbl->AddRef(a.oval)
		Case 9
			If (a.parray <> NULL) Then
				Dim elemVt As VARTYPE = VT_VARIANT
				SafeArrayGetVartype(a.parray, @elemVt)
				v.vt = VT_ARRAY Or elemVt
				' SafeArrayCopy makes sure the VARIANT owns an independent copy, so VariantClear cannot damage the original array
				If (SafeArrayCopy(a.parray, @v.parray) <> S_OK) Then
					v.vt = VT_EMPTY
				End If
			Else
				v.vt = VT_EMPTY
			End If
		Case 12
			v.vt = VT_CY
			v.cyVal = a.cyVal
		Case 10
			' missing argument sentinel: tells the callee "this argument was not supplied" (VT_ERROR/DISP_E_PARAMNOTFOUND)
			v.vt = VT_ERROR
			v.scode = DISP_E_PARAMNOTFOUND
		Case 11
			' byref output argument: pass a VT_BYREF|VT_VARIANT slot pointing at the caller's VARIANT;
			'       the server writes *pvarVal; after the call the caller reads that VARIANT and then VariantClear's it
			v.vt = VT_BYREF Or VT_VARIANT
			v.pvarVal = Cast(VARIANT Ptr, a.oval)
		Case 13
			' typed byref: point straight at a native FB variable (VT_BYREF|VT_I4 / VT_R8 / ...),
			'       so the server writes into the caller's variable with no VARIANT round trip
			v.vt = VT_BYREF Or a.refvt
			v.byref = a.oval
		Case Else
			v.vt = VT_EMPTY
	End Select
	Return v
End Function


' Fixed size ComArg array (natural order) -> reversed VARIANT array -> Invoke
	' pResult: result output (pass NULL for a property write); returns the HRESULT of Invoke
	Private Function Com_invokeArgsId(ByVal o As IDispatch Ptr, ByVal id As DISPID, ByVal flags As UINT, ByVal pArgv As ComArg Ptr, ByVal n As Long, ByVal pResult As VARIANT Ptr) As HRESULT
		If (pResult <> NULL) Then VariantInit(pResult)
		if (n = 0) then

			return Com_invoke(o, id, flags, NULL, 0, pResult)
		end if
		dim args() as VARIANT
		redim args(0 to n - 1)
		' object arguments (kind = 8) are marshalled as VT_BYREF|VT_VARIANT
		' holding a VT_DISPATCH - exactly what VB6/VBA send for their
		' ByRef-by-default object parameters. Word's Tables.Add and friends
		' silently no-op (S_OK, no effect) on the by-value VT_DISPATCH form.
		' The slot must stay alive until Invoke returns, hence the local array.
		dim varSlots() as VARIANT
		redim varSlots(0 to n - 1)
		dim i as long
		for i = 0 to n - 1
			dim idxArg as long = n - 1 - i
			if (pArgv[idxArg].kind = 8) andalso (pArgv[idxArg].oval <> NULL) then
				VariantInit(@varSlots(i))
				varSlots(i).vt = VT_DISPATCH
				varSlots(i).pdispVal = cast(IDispatch ptr, pArgv[idxArg].oval)
				varSlots(i).pdispVal->lpVtbl->AddRef(varSlots(i).pdispVal)
				args(i).vt = VT_BYREF or VT_VARIANT
				args(i).byref = @varSlots(i)
			else
				args(i) = ComArgToVariant(pArgv[idxArg])
			end if
		next
		dim hr as HRESULT = Com_invoke(o, id, flags, @args(0), n, pResult)
		for i = 0 to n - 1
			VariantClear(@args(i))
			VariantClear(@varSlots(i))
		next
		return hr
	end function
	
	' Call a member by its name: resolve the DISPID once, then invoke it
		Private function Com_invokeArgsSmart(byval o as IDispatch ptr, byref pname as string, byval flags as UINT, byval pArgv as ComArg ptr, byval n as long, byval pResult as VARIANT ptr) as HRESULT
			if (o = NULL) then
				if (pResult <> NULL) then VariantInit(pResult)
				ComLastError.hr = E_FAIL
				ComLastError.description = "ComObject is null"
				ComRaiseError(E_FAIL)
				g_comLastHr = E_FAIL
				return E_FAIL
			end if
			dim id as DISPID = Com_memberId(o, pname)
			if (id = DISPID_UNKNOWN) then
				if (pResult <> NULL) then VariantInit(pResult)
				ComLastError.hr = E_FAIL
				ComLastError.description = "Member not found: " & pname
				ComRaiseError(E_FAIL)
				g_comLastHr = E_FAIL
				return E_FAIL
			end if
			' VBA/VB behavior: when a member is not found, retry automatically with other flag combinations
			'   pure METHOD fails -> METHOD|PROPERTYGET (some servers only accept the combined flags)
			'   pure PROPERTYGET fails -> PROPERTYGET|METHOD (the member is really a Function, e.g. VBScript classes)
			'   the snapshot is taken before the first call: if a retry succeeds, all traces of the first failure are erased
			' Word/Office servers raise DISP_E_EXCEPTION ("Item is not a property") for a
			' method-style Item called with a pure PROPERTYGET instead of MEMBERNOTFOUND,
			' so the retry must trigger on EXCEPTION too. A method which raised an
			' exception is not called again: it has already run, e.g. saved a file
			dim saved as ComErrorInfo = ComLastError
			dim savedErrNum as long = ComErr.Number
			dim savedErrDesc as string = ComErr.Description
			dim savedErrSrc as string = ComErr.Source
			dim hr as HRESULT = Com_invokeArgsId(o, id, flags, pArgv, n, pResult)
			if (hr = DISP_E_MEMBERNOTFOUND) orelse ((hr = DISP_E_EXCEPTION) andalso ((flags and (DISPATCH_METHOD or DISPATCH_PROPERTYGET)) = DISPATCH_PROPERTYGET)) then
				dim fl as UINT = (flags and (DISPATCH_METHOD or DISPATCH_PROPERTYGET))
				dim f2 as UINT = 0
				if (fl = DISPATCH_METHOD) then
					f2 = flags or DISPATCH_PROPERTYGET
				elseif (fl = DISPATCH_PROPERTYGET) then
					f2 = flags or DISPATCH_METHOD
				end if
				if (f2 <> 0) then
					hr = Com_invokeArgsId(o, id, f2, pArgv, n, pResult)
					if (hr = S_OK) then
						ComLastError = saved   ' retry succeeded, erase all traces of the first failure
						ComErr.Number = savedErrNum : ComErr.Description = savedErrDesc : ComErr.Source = savedErrSrc
					end if
				end if
			end if
			g_comLastHr = hr
			return hr
		end function
	
	' Named argument call core: na() is a natural order argument array (name = "" positional, the rest named).
' Arrange rgvarg and rgdispidNamedArgs per the COM rules: named arguments go last (lowest index), all reversed.
'   Foo(p0, p1, n0:=v0, n1:=v1) ->?
'     rgvarg[0]=n1, [1]=n0, [2]=p1, [3]=p0; rgdispidNamedArgs=[dispid_n1, dispid_n0]
declare function Com_invokeNamedDp(byval o as IDispatch ptr, byval memid as DISPID, byval flags as UINT, byval pArgs as VARIANT ptr, byval nArgs as ulong, byval pNamedIds as DISPID ptr, byval cNamed as ulong, byval pResult as VARIANT ptr) as HRESULT
declare function Com_invokePutNamed(byval o as IDispatch ptr, byval memid as DISPID, byval pArgs as VARIANT ptr, byval nArgs as ulong, byval pNamedIds as DISPID ptr, byval cNamed as ulong, byval pResult as VARIANT ptr) as HRESULT
private function Com_invokeNamed(byval o as IDispatch ptr, byval pname as string, byval flags as UINT, na() as ComNA, byval pResult as VARIANT ptr) as HRESULT
	if (pResult <> NULL) then VariantInit(pResult)
	if (o = NULL) then
		ComLastError.hr = E_FAIL
		ComLastError.description = "ComObject is null"
		ComRaiseError(E_FAIL)
		return E_FAIL
	end if
	dim id as DISPID = Com_memberId(o, pname)
	if (id = DISPID_UNKNOWN) then
		ComLastError.hr = E_FAIL
		ComLastError.description = "Member not found: " & pname
		ComRaiseError(E_FAIL)
		return E_FAIL
	end if
	dim lo as long = lbound(na)
	dim hi as long = ubound(na)
	dim n as long = hi - lo + 1
		if (n <= 0) then
			dim as HRESULT _hr = Com_invoke(o, id, flags, NULL, 0, pResult)
			g_comLastHr = _hr
			return _hr
		end if
	' resolve the dispid of each named argument first (natural order)
	dim namedid() as DISPID
	dim nnamed as long = 0
	dim i as long
	for i = lo to hi
		if (len(na(i).name) <> 0) then nnamed += 1
	next
	if (nnamed > 0) then redim namedid(0 to nnamed - 1)
	dim nm as long = 0
	dim w as wstring * 256
	for i = lo to hi
		if (len(na(i).name) <> 0) then
			w = na(i).name
			dim lp as LPOLESTR = @w
			dim did as DISPID = DISPID_UNKNOWN
			o->lpVtbl->GetIDsOfNames(o, @IID_NULL, @lp, 1, LOCALE_SYSTEM_DEFAULT, @did)
			namedid(nm) = did
			nm += 1
		end if
	next
	' build rgvarg (reversed) and rgdispidNamedArgs
	dim args() as VARIANT
	redim args(0 to n - 1)
	' object arguments as VT_BYREF|VT_VARIANT (see Com_invokeArgs)
	dim varSlots() as VARIANT
	redim varSlots(0 to n - 1)
	dim rgid() as DISPID
	if (nnamed > 0) then redim rgid(0 to nnamed - 1)
	for i = 0 to n - 1
		dim idxN As long = lo + n - 1 - i
		if (na(idxN).arg.kind = 8) andalso (na(idxN).arg.oval <> NULL) then
			VariantInit(@varSlots(i))
			varSlots(i).vt = VT_DISPATCH
			varSlots(i).pdispVal = cast(IDispatch ptr, na(idxN).arg.oval)
			varSlots(i).pdispVal->lpVtbl->AddRef(varSlots(i).pdispVal)
			args(i).vt = VT_BYREF or VT_VARIANT
			args(i).byref = @varSlots(i)
		else
			args(i) = ComArgToVariant(na(idxN).arg)   ' store values in reverse order
		end if
	next
	' named argument dispids are filled into rgid in reverse order (the last named comes first)
	dim d as long = 0
	for i = n - 1 to 0 step -1
		if (len(na(lo + i).name) <> 0) then
			' the position of that named argument in the natural sequence
			dim idx as long = 0
			dim j as long
			for j = lo to (lo + i)
				if (len(na(j).name) <> 0) then idx += 1
			next
			rgid(d) = namedid(idx - 1)
			d += 1
		end if
	next
	' PROPERTYPUT: the value argument must be tagged DISPID_PROPERTYPUT (even when there are no named arguments)
	dim hr as HRESULT
	if (flags and DISPATCH_PROPERTYPUT) then
		hr = Com_invokePutNamed(o, id, @args(0), n, iif(nnamed > 0, @rgid(0), Cast(DISPID Ptr, NULL)), nnamed, pResult)
	else
		hr = Com_invokeNamedDp(o, id, flags, @args(0), n, iif(nnamed > 0, @rgid(0), Cast(DISPID Ptr, NULL)), nnamed, pResult)
	end if
	for i = 0 to n - 1
		VariantClear(@args(i))
		VariantClear(@varSlots(i))
	next
	g_comLastHr = hr
	return hr
end function

' Generic DISPPARAMS call (reuses the error/event handling of Com_invoke)
private function Com_invokeNamedDp(byval o as IDispatch ptr, byval memid as DISPID, byval flags as UINT, byval pArgs as VARIANT ptr, byval nArgs as ulong, byval pNamedIds as DISPID ptr, byval cNamed as ulong, byval pResult as VARIANT ptr) as HRESULT
	dim dp as DISPPARAMS
	dp.cArgs = nArgs
	dp.cNamedArgs = cNamed
	dp.rgdispidNamedArgs = pNamedIds
	dp.rgvarg = iif(nArgs > 0, pArgs, Cast(VARIANT Ptr, NULL))
	dim as EXCEPINFO ex
	dim as UINT uErr
	dim as HRESULT hr = o->lpVtbl->Invoke(o, memid, @IID_NULL, ComLocale, flags, @dp, pResult, @ex, @uErr)
	if (hr = DISP_E_EXCEPTION) then
		ComLastError.hr = hr
		ComLastError.scode = ex.scode
		ComLastError.wCode = ex.wCode
		ComLastError.description = ComFromBstr(ex.bstrDescription)
		ComLastError.source = ComFromBstr(ex.bstrSource)
		ComLastError.helpFile = ComFromBstr(ex.bstrHelpFile)
		SysFreeString(ex.bstrDescription)
		SysFreeString(ex.bstrSource)
		SysFreeString(ex.bstrHelpFile)
	end if
	if (hr <> S_OK) then ComRaiseError(hr)
	return hr
end function

' PROPERTYPUT + named arguments: the value argument (reversed rgvarg[0]) must have dispid DISPID_PROPERTYPUT,
' and each following index argument carries its own dispid.
private function Com_invokePutNamed(byval o as IDispatch ptr, byval memid as DISPID, byval pArgs as VARIANT ptr, byval nArgs as ulong, byval pNamedIds as DISPID ptr, byval cNamed as ulong, byval pResult as VARIANT ptr) as HRESULT
	dim i as long
	' the value argument is the last one in reverse order = rgvarg[0] (when nArgs > cNamed).
	dim hasval as ulong = iif(nArgs > cNamed, 1, 0)
	' combine: [value -> DISPID_PROPERTYPUT] + the existing named dispid array
	dim total as ulong = cNamed + hasval
	dim full as DISPID ptr = callocate(total * sizeof(DISPID))
	if (full = NULL) then return E_OUTOFMEMORY
	if (hasval = 1) then full[0] = DISPID_PROPERTYPUT
	for i = 0 to cNamed - 1
		full[hasval + i] = pNamedIds[i]
	next
	dim dp as DISPPARAMS
	dp.cArgs = nArgs
	dp.cNamedArgs = total
	dp.rgdispidNamedArgs = full
	dp.rgvarg = iif(nArgs > 0, pArgs, Cast(VARIANT Ptr, NULL))
	dim as EXCEPINFO ex
	dim as UINT uErr
	dim as HRESULT hr = o->lpVtbl->Invoke(o, memid, @IID_NULL, ComLocale, DISPATCH_PROPERTYPUT, @dp, pResult, @ex, @uErr)
	deallocate(full)
	if (hr = DISP_E_EXCEPTION) then
		ComLastError.hr = hr
		ComLastError.scode = ex.scode
		ComLastError.wCode = ex.wCode
		ComLastError.description = ComFromBstr(ex.bstrDescription)
		ComLastError.source = ComFromBstr(ex.bstrSource)
		ComLastError.helpFile = ComFromBstr(ex.bstrHelpFile)
		SysFreeString(ex.bstrDescription)
		SysFreeString(ex.bstrSource)
		SysFreeString(ex.bstrHelpFile)
	end if
	if (hr <> S_OK) then ComRaiseError(hr)
	return hr
end function

end namespace

' ---- ComVal -> VARIANT / IDispatch (needs ComArgToVariant, so defined here) ----
Private operator ComVal.cast() as VARIANT
	' an independent value: the caller clears it with VariantClear
	return ComImpl.ComArgToVariant(arg)
end operator
Private operator ComVal.cast() as IDispatch ptr
	select case arg.kind
		case 8 : return arg.oval
		case 7 : if ((arg.vval.vt and VT_TYPEMASK) = VT_DISPATCH) then return arg.vval.pdispVal
	end select
	return NULL
end operator

' ComVal -> ComArg: lets a unified value be passed anywhere an argument is expected.
Private operator ComVal.cast() as ComArg
	return arg
end operator
Private constructor ComArg(byref cv as ComVal_)
	VariantInit(@vval)
	this = cv.arg
end constructor
Private operator ComArg.let(byref cv as ComVal_)
	this = cv.arg
end operator

' ============================================================================
' Pointer bridge: hand a native FB variable or buffer straight to COM.
'   ComRef(x)  pass x by reference, the server writes into it (a true VT_BYREF out-param)
'   ComWrap(p, n, vt)  publish a raw FB buffer to COM as a SAFEARRAY
' ============================================================================
' ComRef(@x) hands COM a pointer to a native FB variable (a true VT_BYREF out-param):
' the server writes straight into x, with no VARIANT round trip.
'   dim row as long : grid.Invoke("GetRow", ComRef(@row))   ' defaults to VT_I4
'   dim d as double : obj.Invoke("GetVal", ComRef(@d, VT_R8))
' Note: FreeBasic cannot overload on pointer types, so the VT is an explicit argument.
Private function ComRef(byval p as any ptr, byval vt as ushort = VT_I4) as ComArg
	dim a as ComArg
	if (p = NULL) then return a
	if (vt = VT_VARIANT) then
		a.kind = 11
	else
		a.kind = 13
		a.refvt = vt
	end if
	a.oval = cast(IDispatch ptr, p)
	return a
end function

' Publish a raw FB buffer to COM as a one dimensional SAFEARRAY.
'   dim buf(0 to 99) as byte
'   obj.Put("Data", ComWrap(@buf(0), 100, VT_UI1))
Private function ComWrap(byval p as any ptr, byval nElems as long, byval vt as ushort = VT_UI1) as ComVal
	dim r as ComVal
	if (p = NULL) orelse (nElems <= 0) then return r
	dim b as SAFEARRAYBOUND
	b.cElements = nElems
	b.lLbound = 0
	dim psa as SAFEARRAY ptr = SafeArrayCreate(vt, 1, @b)
	if (psa = NULL) then return r
	r.arg.kind = 9
	r.arg.parray = psa
	r.arg.psaOwned = true
	dim dst as any ptr = NULL
	if (SafeArrayAccessData(psa, @dst) = S_OK) then
		memcpy(dst, p, nElems * psa->cbElements)
		SafeArrayUnaccessData(psa)
	end if
	return r
end function

' ---------- FB array -> SAFEARRAY (VT_VARIANT elements) ----------
' One dimensional = one row (writes one Excel row); two dimensional = (row, column) like a VBA array, lower bound normalized to 1.
' All 8 converters are generated from one macro: only the element -> VARIANT step differs per type.
namespace ComImpl


private sub saPut Overload (byval psa as SAFEARRAY ptr, byval idx as long ptr, byref e as ComArg)
	dim v as VARIANT
	VariantInit(@v) : v = ComArgToVariant(e)
	SafeArrayPutElement(psa, idx, @v)
	VariantClear(@v)
end sub

' Build a SAFEARRAY(VT_VARIANT) from an FB array; supports 1-D (one row) and 2-D (rows x columns)
#macro MAKE_PSA_FN(NAME, ATYPE, PUT1D, PUT2D)
Private function NAME Overload (a() as ATYPE) as SAFEARRAY ptr
	dim r1 as long = lbound(a, 1)
	dim r2 as long = ubound(a, 1)
	dim c1 as long = lbound(a, 2)
	dim c2 as long = ubound(a, 2)
	dim dims as long = iif(c2 >= c1, 2, 1)
	dim psa as SAFEARRAY ptr
	if (dims = 1) then
		dim rgs1(0 to 0) as SAFEARRAYBOUND
		rgs1(0).cElements = r2 - r1 + 1
		rgs1(0).lLbound = 1
		psa = SafeArrayCreate(VT_VARIANT, 1, @rgs1(0))
	else
		dim rgs2(0 to 1) as SAFEARRAYBOUND
		rgs2(0).cElements = r2 - r1 + 1
		rgs2(0).lLbound = 1
		rgs2(1).cElements = c2 - c1 + 1
		rgs2(1).lLbound = 1
		psa = SafeArrayCreate(VT_VARIANT, 2, @rgs2(0))
	end if
	if (psa = NULL) then return NULL
	dim i as long, j as long
	if (dims = 1) then
		dim idx1(0 to 0) as long
		for i = r1 to r2
			idx1(0) = i - r1 + 1
			PUT1D
		next
	else
		dim idx2(0 to 1) as long
		for i = r1 to r2
			for j = c1 to c2
				idx2(0) = i - r1 + 1
				idx2(1) = j - c1 + 1
				PUT2D
			next
		next
	end if
	return psa
end function
#endmacro

' one overloaded entry: dispatch happens on the array element kind (FreeBASIC overloading).
' Only ComVal arrays are public ("arrays are ComVal"); the raw ComArg form exists for callers
' who already hold per-element ComArgs. No VARIANT / native-typed (long/double/string/...) overloads.
MAKE_PSA_FN(ComArrToPsa, ComArg, saPut(psa, @idx1(0), a(i)), saPut(psa, @idx2(0), a(i, j)))
' ComVal array -> SAFEARRAY(VT_VARIANT): ComArgToVariant element by element, zero ceremony for mixed types
MAKE_PSA_FN(ComArrToPsa, ComVal, saPut(psa, @idx1(0), a(i).arg), saPut(psa, @idx2(0), a(i, j).arg))

' VARIANT -> ComVal (deep copy, used when reading arrays back; elements hold independent references, no VariantClear needed)
private sub ComValCopyFromVariant(byref c as ComVal, byref v as VARIANT)
	c.arg.kind = 7
	VariantCopy(@c.arg.vval, @v)
end sub

end namespace

' Arrays are unified on the ComVal element kind -- build m() as ComVal and pass it directly.
' The only remaining array constructor is the raw ComArg array (already-marshalled per-element values).
Private constructor ComArg(ca() as ComArg)
	kind = 9
	parray = ComImpl.ComArrToPsa(ca())
	psaOwned = True
end constructor

' ComArg array assignment (zero ceremony mixed writes): m(1,1) = 1.5 / m(1,2) = "s12" / m(1,3) = true ...
' operator let picks the type automatically (same as the matching constructor); an unassigned element is kind 0 = VT_EMPTY.
Private operator ComArg.let(byval v as long)
	kind = 1
	ival = v
end operator
Private operator ComArg.let(byval v as longint)
	kind = 2
	lval = v
end operator
Private operator ComArg.let(byval v as single)
	kind = 3
	dval = v
end operator
Private operator ComArg.let(byval v as double)
	kind = 4
	dval = v
end operator
Private operator ComArg.let(byval v as boolean)
	kind = 5
	bval = v
end operator
Private operator ComArg.let(byval s as string)
	kind = 6
	sval = s
end operator
Private operator ComArg.let(byval v as VARIANT)
	kind = 7
	VariantCopy(@vval, @v)
end operator
Private operator ComArg.let(byval v as CURRENCY)
	kind = 12
	cyVal = v
end operator

' ============================================================================
' ComChain: [] chained object navigation (a lazy proxy that only records the path and resolves it at the end)
' ----------------------------------------------------------------------------
'   dim rng as ComObject = wb["Worksheets"]["item"][1]["Range"]["A1"]
'     resolves to: wb.Get("Worksheets").Get("item", 1).Get("Range", "A1")
'   VBA's Range("A1").Interior.ColorIndex can be written as:
'     dim intc as ComObject = rng["Interior"]
'     dim ci  as long       = intc.Get("ColorIndex")
' Real assignment writes a property (same as CObject: byref operator[] + operator Let, supported by FB 1.10):
'   xl["Visible"] = true             == xl.Put "Visible", true
'   sh["Cells"][3][1] = "x"          == sh.Put "Cells", 3, 1, "x"
'   sh["TextMatrix"][1][0] = "Zhang San"  == sh.Put "TextMatrix", 1, 0, "Zhang San"
'   rng["Value"] = 123.5             == rng.Put "Value", 123.5
'   (or the equivalent explicit .Set(value), all six scalar types are supported)
' Scalar read (operator cast: assigning to long/double/boolean/string resolves the last segment automatically):
'   dim n as long    = grid["Rows"]  == VarToInt(grid.Get("Rows"))
'   dim v as string  = grid["Name"]  == VarToStr(grid.Get("Name"))
'   dim b as boolean = xl["Visible"] == VarToBool(xl.Get("Visible"))
'   print sh["Name"]                 (print/& cast to string automatically)
' Object read is still dim o as ComObject = <chain> (fetches a child object); scalar chains go through cast.
' Background: FB's operator[] takes a single argument, and returning a reference counted type by value in FB 1.10
'   bit-copies it (double release), hence this "lazy proxy holding only a string path" -- copies are safe,
'   and the path is resolved segment by segment only at the final step dim x as ComObject = <chain>.
' Resolution rules:
'   - [s]      read property s (Get)
'   - [n]      a number is appended as an argument of the previous property ([1][2] = two arguments)
'   - [s2]     a string right after the FIRST parameterless property, when it is the last step,
'             becomes that property's string argument (two-step shorthand only:
'             sh["Range"]["A1"] = sh.Get("Range", "A1")). Longer chains keep their
'             final property name; mark intermediate string arguments with .Ix("A1").
'   - [n]      as the first step of a chain is treated as the default member Item(n)
' Notes:
'   - root is a borrowed pointer (no reference held); use a chain only within one expression, do not store it
'     in a variable and resolve it after the original object was destroyed.
'   - it is only for "object" results (resolved into a ComObject); scalar leaves go through the ComVal cast operators
'     (Get returns ComVal, which auto-converts to string / long / double / boolean in context).
'   - plain [] steps are property reads; .Invoke(name[, args]) appends a method step (DISPATCH_METHOD)
'     and returns the same chain byref, so VB6 style object chains can mix properties and methods:
'       dim wb as ComObject = xl["Workbooks"].Invoke("Add")
'       xl["Workbooks"].Invoke("Open", "c:\\x.xlsx")["Sheets"][1]["Name"] = "report"
'   - a chain write resolves every step before the last one into an object first, then sends
'     DISPATCH_PROPERTYPUT to that object (multi-level writes such as
'     xl["ActiveSheet"]["Range"].Ix("A1")["Value"] = "x" therefore work)
'   - reading a chain into ComVal is supported too: dim v as ComVal = xl["Visible"]
'   - .Invoke arguments are kept in a small shared slot table; a chain must live inside one
'     expression (do not nest one chain's argument inside another unfinished chain).
' ============================================================================

' Path encoding: each segment = kind + length + ":" + data (length prefixed, data may contain any character)
private function ComChainTok(byval kind as string, byval txt as string) as string
	function = kind & str(len(txt)) & ":" & txt
end function

' Parse the path into a token array (kinds/vals, at most 32 segments)
private sub ComChainTokens(byval path as string, kinds() as string, vals() as string, byref ntok as long)
	ntok = 0
	dim p as long = 1
	dim n as long = len(path)
	do while (p <= n) andalso (ntok < 32)
		dim k as string = mid(path, p, 1)
		p += 1
		dim q as long = p
		do while (q <= n) andalso (mid(path, q, 1) <> ":")
			q += 1
		loop
		if (q > n) then exit do
		dim dlen as long = valint(mid(path, p, q - p))
		p = q + 1
		vals(ntok) = mid(path, p, dlen)
		kinds(ntok) = k
		ntok += 1
		p += dlen
	loop
end sub

' ==================== ComChain argument slots ====================
' A ComChain is a lightweight byref proxy (its path is a string), so arguments
' passed to .Invoke() are kept in a shared slot table and referenced by a "G"
' token. The table is reset when a new chain starts (ComObject.[]) and after a
' chain is resolved (ComChainExec), i.e. it only lives for one expression.
private dim shared gComChainArg(0 to 31) as ComArg
private dim shared gComChainArgN as long = 0

Private sub ComChainArgsClear()
	for i as long = 0 to 31
		gComChainArg(i) = ComArg()
	next
	gComChainArgN = 0
end sub

private function ComChainIsArgTok(byref k as string) as boolean
	return (k = "A" orelse k = "S" orelse k = "D" orelse k = "B" orelse k = "G" orelse k = "E")
end function

' store a ComArg and return the token that refers to it
private function ComChainArgTok(byval a as ComArg) as string
	if (gComChainArgN > 31) then return ""
	gComChainArg(gComChainArgN) = a
	dim slot as long = gComChainArgN
	gComChainArgN += 1
	return ComChainTok("G", str(slot))
end function

' rebuild a ComArg from a token (A/S/D are the classic [] path, G is an .Invoke argument)
private function ComChainArgFromTok(byref k as string, byref v as string) as ComArg
	select case k
		case "G" : return gComChainArg(valint(v))
		case "A" : return ComArg(valint(v))
		case "S" : return ComArg(v)
		case "D" : return ComArg(val(v))
		case "B" : return ComArg(iif(valint(v) <> 0, true, false))
		case "E" : return ComMiss()
	end select
	dim empty as ComArg
	return empty
end function

type ComChain
	public:
		root as IDispatch ptr
		path as string
		declare operator [](byref s as string) byref as ComChain
		declare operator [](byref n as long) byref as ComChain
		' explicit argument step (as opposed to a ["Name"] property step): intermediate string/float index
		'   xl["Workbooks"].Ix("Book1")["Worksheets"].Ix("Sheet1")["Range"].Ix("A1")
		declare function Ix(byref s as string) byref as ComChain
		declare function Ix(byval n as long) byref as ComChain
		declare function Ix(byval d as double) byref as ComChain
		' VB6 style method step inside a chain (returns the same chain byref, so the
		' result can be read, written, or navigated further):
		'   dim wb as ComObject = xl["Workbooks"].Invoke("Add")
		'   xl["Workbooks"].Invoke("Open", "c:\\x.xlsx")["Sheets"][1]["Name"] = "report"
		declare function Invoke(byref mname as string) byref as ComChain
		declare function Invoke(byref mname as string, byval a as ComArg) byref as ComChain
		declare function Invoke(byref mname as string, byval a as ComArg, byval b as ComArg) byref as ComChain
		declare function Invoke(byref mname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) byref as ComChain
		declare function Invoke(byref mname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg) byref as ComChain
		declare operator let(byval v as long)
		declare operator let(byval v as double)
		declare operator let(byval v as boolean)
		declare operator let(byval v as string)
		declare operator let(byref v as WString)
		declare operator let(byval v as VARIANT)
		declare operator let(byval p as IDispatch ptr)
		declare sub Set(byval v as long)
		declare sub Set(byval v as double)
		declare sub Set(byval v as boolean)
		declare sub Set(byval v as string)
		declare sub Set(byref v as WString)
		declare sub Set(byval v as VARIANT)
		declare sub Set(byval p as IDispatch ptr)
declare sub Set(ca() as ComArg)
declare sub Set(v() as ComVal)
declare sub Arr1D(a() as ComVal)
declare sub Arr2D(a() as ComVal)
		declare operator cast() as long
		declare operator cast() as double
		declare operator cast() as boolean
		declare operator cast() as string
		declare operator cast() as ComVal
		' the result as a ComVal: Dim v As ComVal = <chain> goes through the String
		' conversion, this one keeps the type and the Unicode text
		declare function Value() as ComVal
end type

' ============================================================================
' ComObject class: one object bundles creation + invocation + properties + events,
' the destructor disconnects events and releases the object automatically, no handle/connection/binding table to manage.
'
' Usage (FB direct initialization, no temporaries or copies, no double release):
'
'   dim obj as ComObject = ComObject("MSScriptControl.ScriptControl")
'   obj["Language"] = "VBScript"              ' write property == obj.Put "Language", "VBScript"
'   obj["Timeout"] = 10000
'   dim s as string  = obj["Language"]        ' read property == VarToStr(obj.Get("Language"))
'   obj.Put "AddObject", "d", obj.Handle      ' pass an object (IDispatch, explicit 3 argument Put)
'   dim n as double = VarToNum(obj.Invoke("Eval", "1 + 2 * 3"))
'   dim v as VARIANT = obj.Invoke("Modules")     ' child object: steal it into a new ComObject
'   dim o2 as ComObject = ComObject(v)
'   obj.BindEvents(@IID_..., @fallbackCb)      ' bind events
'   obj.OnEvent dispid, @handler               ' a single event
'   obj.Release()     ' release early (the destructor also disconnects and releases)
'   obj.Detach()      ' hand out ownership (returns IDispatch, the caller must Release it)
'
' Registration-free creation (built into the class, no Attach needed; on failure check ComLastError.hr):
'   dim grid as ComObject
'   if (not grid.CreateFromDll("{3705B4E2-...-325456}", "...vsflex8u.ocx")) then ...
'   dim scr as ComObject
'   if (not scr.CreateFromManifest("scr.manifest", "{0E59F1D5-...}")) then ...
' Only host scenarios (where the host created the control) use Attach(disp, false) to adopt it.
'
' [] chained navigation (lazy proxy, read and write properties in one step, see the ComChain section):
'   - write:  xl["Visible"] = true / sh["Cells"][3][1] = "x" / sh["TextMatrix"][1][0] = "Zhang San"
'   - read scalar:  dim cnt as long = grid["Rows"]   dim nm as string = grid["Name"]
'   - child object: dim wss as ComObject = wb["Worksheets"]  (the chain ends in an object)
'   - the explicit .Set(value) or Get* forms are equivalent (see below), method calls still use Invoke.
'
' Get/Invoke both return a VARIANT, read the result with VarToStr/VarToNum/VarToInt/VarToBool/
' VarToObj (there is no longer a pile of GetVInt/GetVNum/... to memorize):
'   - numbers/booleans can be combined directly: VarToInt(obj.Get("Rows")), VarToBool(obj.Get("On"))
'   - for string/object results use an intermediate variable and VariantClear it when done:
'       dim v as VARIANT = obj.Get("Name")
'       print VarToStr(v)
'       VariantClear(@v)
'   - an object result can also be stolen directly with ComObject(v) (v is emptied, do not VariantClear it afterwards).
'
' Unified value methods (Get/Invoke return ComVal, which auto-converts to any FB native in context):
'   - Get(pname[, a[, b[, c]]])       read a property (0~3 indexes) -> ComVal
'   - Invoke(pname[, ...])            call a method (0~6 arguments) -> ComVal
'        example: print sc.Get("Language")                       ' auto-casts to string
'           dim n as double = xl.Invoke("Eval", "1 + 2 * 3")     ' auto-casts to double
'           dim cnt as long = mods.Get("Count")                  ' auto-casts to long
'           dim b as boolean = xl.Get("Visible")                 ' auto-casts to boolean
'   - Get/Invoke already return a ComVal that auto-casts to ComObject, so there is no
'     separate object-return method:
'        example: dim wb as ComObject = xl.Get("Workbooks")
'           dim ws as ComObject = xl["Workbooks"].Invoke("Add")
'   - Invoke(pname[, ...]) also covers void methods: for a Sub it returns an empty ComVal and records
'     the call HRESULT in ComLastHResult() (there is no separate Exec method):
'        example: sc.Invoke("AddCode", code)   xl.Invoke("Quit")
'   - chained child objects: dim rng as ComObject = xl.Get("Range", "A1")
'
' Only this class, ComInit/ComUninit and ComLastError are public; the VarTo* readers are now
' private helpers used internally by ComVal's auto-cast and are not part of the public API.
' The old free functions (ComPut/ComCallV/ComGetV/ComPutV/ComVar and friends) were replaced by
' methods of this class and removed, they no longer exist in com.bi.
' Notes:
'   - calling anything when not created or already released is safe and returns an empty value (empty VARIANT / 0 / "" / false).
' ============================================================================
' Live object registry: every ComObject registers on construction and unregisters on destruction;
' ComAutoReleaseAll() inside ComUninit releases all live objects in one pass (disp is set to NULL,
' so later destructors become no-ops), which is why you need not Release each one before exiting.
type ComRegNode
	obj as any ptr
	nxt as ComRegNode ptr
end type
private dim shared gComRegHead as ComRegNode ptr = NULL

' Orphan object registry: objects returned by child facades are registered by ComKeepDisp and borrowed to the facade,
' then released together in ComUninit (avoids the premature release caused by FB returning destructor types by value).
private type ComOrphanNode
	disp as IDispatch ptr
	nxt as ComOrphanNode ptr
end type
private dim shared gComOrphanHead as ComOrphanNode ptr = NULL

type ComObject
		private:
			disp as IDispatch ptr
			owned as boolean
			events as ComEventManager
			ch as ComChain
	public:
		' Copy constructor: AddRef shares the underlying reference (safe to return by value, each side releases once on destruction)
		declare constructor(byref rhs as ComObject)
		regnode as ComRegNode ptr
		ocxHostData as any ptr
		declare constructor()
		declare constructor(byval progid as string)
		declare constructor(byval o as IDispatch ptr, byval takeOwnership as boolean = true)
		declare constructor(byref v as VARIANT)
		' build a ComObject straight out of a ComVal (object result): enables
		'   dim wb as ComObject = xl.Get("Workbooks")   /   xl.Invoke("Open", file)
		declare constructor(byref cv as ComVal)
		declare destructor()
		declare function Create(byval progid as string) as boolean
		declare function CreateFromDll(byval clsid as string, byval dll as string, byval riid as const GUID ptr = @IID_IDispatch) as boolean
		declare function CreateFromManifest(byval manifestPath as string, byval clsid as string, byval riid as const GUID ptr = @IID_IDispatch, byval asmDir as string = "") as boolean
		declare function CreateAuto(byval clsid as string, byval serverPath as string = "", byval riid as const GUID ptr = @IID_IDispatch, byval progid as string = "") as boolean
		declare function CreateAutoManifest(byval clsid as string, byval serverPath as string, byval progid as string = "", byval riid as const GUID ptr = @IID_IDispatch) as boolean
		declare function CreateFromEmbeddedXml(byval manifestXml as string, byval clsid as string, byval riid as const GUID ptr = @IID_IDispatch, byval asmDir as string = "") as boolean
		declare function Attach(byval o as IDispatch ptr, byval takeOwnership as boolean = true) as boolean
		declare function Detach() as IDispatch ptr
		declare sub Release()
		declare function Put(byval pname as string, byval a as ComArg) as HRESULT
		declare function Put(byval pname as string, byval a as ComArg, byval b as ComArg) as HRESULT
		declare function Put(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) as HRESULT
		declare function Put(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg) as HRESULT
		declare function Put(byval pname as string, v() as ComVal) as HRESULT

		declare function Get(byval pname as string) as ComVal
		declare function Get(byval pname as string, byval a as ComArg) as ComVal
		declare function Get(byval pname as string, byval a as ComArg, byval b as ComArg) as ComVal
		declare function Get(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) as ComVal

		declare function Invoke(byval pname as string) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg, byval e as ComArg) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg, byval e as ComArg, byval f as ComArg) as ComVal
		declare function Invoke(byval pname as string, v() as ComVal) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, v() as ComVal) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, v() as ComVal) as ComVal
		declare function Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, v() as ComVal) as ComVal


		' ---- object return (returns a ComObject directly, no VARIANT intermediate) ----


		' ---- named / optional arguments (na() as ComNA, see the ComNA notes) ----
		declare function InvokeNamed(byval pname as string, na() as ComNA) as VARIANT
		declare function InvokeNamedStr(byval pname as string, na() as ComNA) as string
		declare function InvokeNamedNum(byval pname as string, na() as ComNA) as double
		declare function InvokeNamedInt(byval pname as string, na() as ComNA) as long
		declare function InvokeNamedBool(byval pname as string, na() as ComNA) as boolean
		declare function GetNamed(byval pname as string, na() as ComNA) as VARIANT
		declare function PutNamed(byval pname as string, na() as ComNA) as HRESULT

		declare function BindEvents(byval riid as const GUID ptr, byval fallback as ComEventCallback = NULL) as boolean
		declare function OnEvent(byval dispid as long, byval handler as ComEventHandler, byval user as any ptr = NULL) as boolean
		' the same, with the ComEventCallback signature (dispid, nargs, args, pResult, user):
		' OnEventFull(-1, cb, user) receives every event together with its dispid
		declare function OnEventFull(byval dispid as long, byval handler as ComEventCallback, byval user as any ptr = NULL) as boolean
		declare function On(byval evtName as string, byval handler as ComEventHandler, byval user as any ptr = NULL) as boolean
		declare sub UnbindEvents()
		declare property Handle() as IDispatch ptr
		declare property IsNull() as boolean
		declare constructor(byref ch as ComChain)
		declare operator [](byref s as string) byref as ComChain
		declare operator [](byref n as long) byref as ComChain
		' default member pass-through (VBA style): obj = x / dim x = obj
		declare operator let(byval v as long)
		declare operator let(byval v as double)
		declare operator let(byval v as boolean)
		declare operator let(byval v as string)
		declare operator let(byref v as WString)
		declare operator let(byval v as VARIANT)
		declare operator let(byval p as IDispatch ptr)
		declare operator cast() as long
		declare operator cast() as double
		declare operator cast() as boolean
		declare operator cast() as string
		' lets a ComObject be passed as an argument to Invoke/Get/Put directly
		' (kind = 8 object reference, marshalled as VT_BYREF|VT_VARIANT - see
		' Com_invokeArgs). Without it a ComObject argument silently converts
		' through cast() As String and COM receives plain text instead of the
		' object reference!
		declare operator cast() as ComArg
		' explicit Set/Let distinction (VBA Set obj = x / Let prop = x)
		declare sub SetObj(byval o as IDispatch ptr, byval takeOwnership as boolean = true)
		declare sub SetObj(byref o as ComObject)
		declare sub LetValue(byval v as VARIANT)
		declare sub LetValue(byval v as long)
		declare sub LetValue(byval v as double)
		declare sub LetValue(byval v as boolean)
		declare sub LetValue(byval v as string)
	end type

	' object reference argument: kind = 8 (marshalled as VT_BYREF|VT_VARIANT)
	Private operator ComObject.cast() as ComArg
		return ComArg(this)
	end operator
	Private constructor ComArg(byref o as ComObject_)
		VariantInit(@vval)
		if (o.Handle = NULL) then return
		kind = 8
		oval = o.Handle
	end constructor
	Private operator ComArg.let(byref o as ComObject_)
		this = ComArg(o)
	end operator
	Private constructor ComArg(byref ch as ComChain_)
		VariantInit(@vval)
		dim v as ComVal = ch.Value()
		this = v.arg
	end constructor
	Private operator ComArg.let(byref ch as ComChain_)
		this = ComArg(ch)
	end operator

' ============================================================================
' VBA style global functions (they need the complete ComObject definition, hence placed after the type)
' ============================================================================

' Take an object - returns a ComObject (steals the pointer out of the VARIANT, v is emptied and no longer owns it)
' Usage: dim obj as ComObject = VarToCom(xl.Get("Workbooks"))
private function VarToCom(byref v as VARIANT) as ComObject
	if (v.vt = VT_DISPATCH) andalso (v.pdispVal <> NULL) then
		dim r as ComObject
		r.Attach(v.pdispVal, true)
		v.pdispVal = NULL : v.vt = VT_EMPTY
		return r
	elseif (v.vt = VT_UNKNOWN) andalso (v.punkVal <> NULL) then
		dim r as ComObject
		r.Attach(cast(IDispatch ptr, v.punkVal), true)
		v.punkVal = NULL : v.vt = VT_EMPTY
		return r
	end if
	dim e as ComObject
	return e
end function

' VBA style: CreateObject(progid) - create a COM object and return a ComObject
' Usage: dim xl as ComObject = CreateObject("Excel.Application")
' Skipped inside the mff.dll build: mff.bi exports its own designer-factory
' CreateObject and two module-level functions may not share the name (standalone
' com.bi users keep the VBA form; define __FB_COM_IN_MFF__ nowhere yourself)
#ifndef __FB_COM_IN_MFF__
Private function CreateObject(byval progid as string) as ComObject
	dim r as ComObject
	r.Create(progid)
	return r
end function
#endif

' VBA style: ComGetObject - attach to a running COM instance or open a file
' (alias GetObject is provided below for VBA compatibility)
' ComGetObject("", "Excel.Application")  -- attach to an already running Excel
' ComGetObject("C:\doc.xlsx")          -- open a file and return the OLE object
' ComGetObject("C:\doc.xlsx", "Excel.Sheet") -- open a file with an explicit class
Private function ComGetObject(byval pathname as string, byval progid as string = "") as ComObject
	dim result as ComObject
	' ProgID only (no path): try to attach to a running instance
	if (len(pathname) = 0) andalso (len(progid) > 0) then
		' look up the running instance in the ROT using a Moniker
		dim wsProgId as wstring * 128
		wsProgId = progid
		dim pMonk as IMoniker ptr = NULL
		dim pCtx as IBindCtx ptr = NULL
		if (CreateBindCtx(0, @pCtx) = S_OK) then
			if (MkParseDisplayName(pCtx, @wsProgId, NULL, @pMonk) = S_OK) then
				dim pDisp as IDispatch ptr = NULL
				if (pMonk->lpVtbl->BindToObject(pMonk, pCtx, NULL, @IID_IDispatch, @pDisp) = S_OK) then
					result.Attach(pDisp, true)
				end if
				pMonk->lpVtbl->Release(pMonk)
			end if
			pCtx->lpVtbl->Release(pCtx)
		end if
		' if the ROT fails, try GetActiveObject (needs oleaut32)
		if result.IsNull then
			dim clsid as CLSID
			if (CLSIDFromProgID(@wsProgId, @clsid) = S_OK) then
				dim pUnk as IUnknown ptr = NULL
				dim hr as HRESULT = CoGetActiveObject(@clsid, NULL, @pUnk)
				if (hr = S_OK) andalso (pUnk <> NULL) then
					dim pDisp2 as IDispatch ptr = NULL
					pUnk->lpVtbl->QueryInterface(pUnk, @IID_IDispatch, @pDisp2)
					pUnk->lpVtbl->Release(pUnk)
					if (pDisp2 <> NULL) then result.Attach(pDisp2, true)
				end if
			end if
		end if
		' still failing, fall back to CreateObject
		if result.IsNull then
			result.Create(progid)
		end if
	elseif (len(pathname) > 0) then
		' a path was given: attach to a running instance first, then open the file with its Open method
		if (len(progid) = 0) then
			' infer the ProgID from the extension
			dim pDot as long = instrrev(pathname, ".")
			if (pDot > 0) then
				dim ext as string = lcase(mid(pathname, pDot))
				if (ext = ".xls") orelse (ext = ".xlsx") orelse (ext = ".xlsm") then
					progid = "Excel.Sheet"
				elseif (ext = ".doc") orelse (ext = ".docx") orelse (ext = ".docm") then
					progid = "Word.Document"
				elseif (ext = ".ppt") orelse (ext = ".pptx") orelse (ext = ".pptm") then
					progid = "PowerPoint.Presentation"
				end if
			end if
		end if
		if (len(progid) > 0) then
			dim running as ComObject = ComGetObject("", progid)
			if (not running.IsNull) then
				running.Invoke("Open", pathname)
				dim pRun as IDispatch ptr = running.Detach()
				result.Attach(pRun, true)
			end if
		end if
	end if
	return result
end function

' VBA-compatible: ComGetObject IS VBA's GetObject (same two arguments: pathname, class).
' It is named ComGetObject only because the bare token "GetObject" is already taken by
' the Windows GDI API, so redefining it would clash. Usage mirrors VBA GetObject exactly:
'   ComGetObject("", "Excel.Application")        ' attach to a running instance by ProgID
'   ComGetObject("C:\test.xlsx")                 ' open a file (class inferred from extension)
'   ComGetObject("C:\test.xlsx", "Excel.Sheet")  ' open a file with an explicit class
'
' ============================================================================
' Event simplification macros: get rid of the verbose ComEventHandler signature
'
' Original signature (verbose):
'   sub handler(byval nargs as long, byval args as VARIANT ptr ptr,
'               byval pResult as VARIANT ptr, byval user as any ptr)
'
' Simplified signature (recommended):
'   sub handler(byval nargs as long, byval args as VARIANT ptr ptr)
'
' Usage:
'   sub myClick(byval nargs as long, byval args as VARIANT ptr ptr)
'       print "clicked"
'   end sub
'
'   ComEvtBind(grid, DISPID_Click, myClick)          ' bind one specific event
'   ComEvtBindAll(grid, myLog)                        ' wildcard: every unbound event
'   ComEvtConnect(grid, @IID_Events, myFallback)     ' connect + wildcard callback
' ============================================================================

' --- correct-binding hook ---
' When tlb.bi is included it installs ComFindEventByName here (its module code
' assigns ComTlbFindEventHook = @ComFindEventByName); ComObject.On then resolves
' event names through the typelib's default *source* interface first, which
' cannot confuse an event interface with an ordinary dispinterface. Without
' tlb.bi the hook stays NULL and the old name-walk heuristic is used.
type ComTlbFindEventFn as function(byval disp as IDispatch ptr, byref evtName as string, byref srcIid as GUID, byref outDispid as long) as boolean
dim shared ComTlbFindEventHook as ComTlbFindEventFn = NULL

' --- event adapter registry ---
' ComEventHandler adapter: user = registry index (offset by 1, 0 = NULL)
' (the index travels as a pointer-sized value; the cast width differs per arch)
private sub _comEvtDispatch(byval nargs as long, byval args as VARIANT ptr ptr, byval pResult as VARIANT ptr, byval user as any ptr)
	if (user = NULL) then exit sub
	#ifdef __FB_64BIT__
		dim idx as long = cast(long, cast(longint, user)) - 1
	#else
		dim idx as long = cast(long, user) - 1
	#endif
	if (idx >= 0) andalso (idx < _comEvtN) then
		dim h as ComEventHandler = cast(ComEventHandler, _comEvtTable(idx).handler)
		if (h <> NULL) then h(nargs, args, pResult, NULL)
	end if
end sub

' ComEventCallback adapter: user = registry index (offset by 1, 0 = NULL)
private sub _comEvtCbDispatch(byval dispid as long, byval nargs as long, byval args as VARIANT ptr ptr, byval pResult as VARIANT ptr, byval user as any ptr)
	if (user = NULL) then exit sub
	#ifdef __FB_64BIT__
		dim idx as long = cast(long, cast(longint, user)) - 1
	#else
		dim idx as long = cast(long, user) - 1
	#endif
	if (idx >= 0) andalso (idx < _comEvtCbN) then
		dim h as ComEventCallback = cast(ComEventCallback, _comEvtCbTable(idx).handler)
		if (h <> NULL) then h(dispid, nargs, args, pResult, NULL)
	end if
end sub

' Register a simplified ComEventHandler, returns the registry slot index
' (offset by 1 so 0 can mean NULL) encoded as a pointer-sized user value
' (Any Ptr does not Cast() from an integer variable on this fbc - CPtr from a
' pointer-sized integer is the portable route)
private function _comEvtReg(byval handler as any ptr) as any ptr
	dim idx as long = _comEvtN
	_comEvtN += 1
	redim preserve _comEvtTable(0 to _comEvtN - 1)
	_comEvtTable(idx).handler = handler
	return cptr(any ptr, cast(uinteger, idx + 1))
end function

' Register a simplified ComEventCallback, returns the registry slot index
' (offset by 1 so 0 can mean NULL) encoded as a pointer-sized user value
private function _comEvtCbReg(byval handler as any ptr) as any ptr
	dim idx as long = _comEvtCbN
	_comEvtCbN += 1
	redim preserve _comEvtCbTable(0 to _comEvtCbN - 1)
	_comEvtCbTable(idx).handler = handler
	return cptr(any ptr, cast(uinteger, idx + 1))
end function

' ComEvtBind(obj, dispid, handler) - bind a simplified signature handler to one event
'   obj:    ComObject (by value or by reference)
'   dispid: the event DISPID
'   handler: sub(byval nargs as long, byval args as VARIANT ptr ptr)
#define ComEvtBind(obj, dispid, handler) _
	(obj).OnEvent(dispid, cast(ComEventHandler, @_comEvtDispatch), cast(any ptr, _comEvtReg(@handler)))

' ComEvtBindAll(obj, handler) - wildcard subscription: every event that was not bound individually goes here
'   handler: sub(byval dispid as long, byval nargs as long, byval args as VARIANT ptr ptr)
#define ComEvtBindAll(obj, handler) _
	(obj).OnEvent(-1, cast(ComEventHandler, @_comEvtDispatch), cast(any ptr, _comEvtReg(@handler)))

' ComEvtConnect(obj, riid, fallback) - connect the event source and install the wildcard callback

'   fallback: sub(byval dispid as long, byval nargs as long, byval args as VARIANT ptr ptr)
#define ComEvtConnect(obj, riid, fallback) _
	(obj).OnEvent(-1, cast(ComEventHandler, @_comEvtDispatch), cast(any ptr, _comEvtReg(@fallback))) : (obj).BindEvents(riid)

' ============================================================================
' ComObject default member pass-through (VBA style): obj = x / dim x = obj
'   calls the default member directly through DISPID_VALUE (0), independent of any name
' ============================================================================
private sub ComObjectTryDefaultPut(byval disp as IDispatch ptr, byval v as ComArg)
	if (disp = NULL) then return
	dim vVar as VARIANT = ComImpl.ComArgToVariant(v)
	dim rv as VARIANT
	VariantInit(@rv)
	ComImpl.Com_invoke(disp, 0, DISPATCH_PROPERTYPUT, @vVar, 1, @rv)
	VariantClear(@vVar)
	VariantClear(@rv)
end sub
private function ComObjectTryDefaultGet(byval disp as IDispatch ptr) as VARIANT
	dim src as VARIANT
	VariantInit(@src)
	src.vt = VT_DISPATCH
	src.pdispVal = disp
	dim r as VARIANT
	ComTryDefault(src, r)   ' includes the PROPERTYGET -> METHOD|PROPERTYGET -> METHOD fallback ladder
	return r
end function
Private operator ComObject.let(byval v as long)
	ComObjectTryDefaultPut(this.Handle, ComArg(v))
end operator
Private operator ComObject.let(byval v as double)
	ComObjectTryDefaultPut(this.Handle, ComArg(v))
end operator
Private operator ComObject.let(byval v as boolean)
	ComObjectTryDefaultPut(this.Handle, ComArg(v))
end operator
Private operator ComObject.let(byval v as string)
	ComObjectTryDefaultPut(this.Handle, ComArg(v))
end operator
Private operator ComObject.let(byref v as WString)
	ComObjectTryDefaultPut(this.Handle, ComArg(v))
end operator
Private operator ComObject.let(byval v as VARIANT)
	ComObjectTryDefaultPut(this.Handle, ComArg(v))
end operator
Private operator ComObject.let(byval p as IDispatch ptr)
	ComObjectTryDefaultPut(this.Handle, ComArg(p))
end operator
Private operator ComObject.cast() as long
	dim v as VARIANT = ComObjectTryDefaultGet(this.Handle)
	dim r as long = VarToInt(v)
	VariantClear(@v)
	return r
end operator
Private operator ComObject.cast() as double
	dim v as VARIANT = ComObjectTryDefaultGet(this.Handle)
	dim r as double = VarToNum(v)
	VariantClear(@v)
	return r
end operator
Private operator ComObject.cast() as boolean
	dim v as VARIANT = ComObjectTryDefaultGet(this.Handle)
	dim r as boolean = VarToBool(v)
	VariantClear(@v)
	return r
end operator
Private operator ComObject.cast() as string
	dim v as VARIANT = ComObjectTryDefaultGet(this.Handle)
	dim r as string = VarToStr(v)
	VariantClear(@v)
	return r
end operator

' ============================================================================
' Explicit Set/Let distinction (VBA Set obj = x / Let prop = x)
'   SetObj: object reference assignment (Set semantics) - adopts/copies the IDispatch pointer
'   LetValue: value assignment (Let semantics) - writes the default member (same as operator let)
' ============================================================================
Private sub ComObject.SetObj(byval o as IDispatch ptr, byval takeOwnership as boolean = true)
	this.Attach(o, takeOwnership)
end sub
Private sub ComObject.SetObj(byref o as ComObject)
	this.Attach(o.Handle, false)  ' copies the reference, ownership is not transferred
end sub
Private sub ComObject.LetValue(byval v as VARIANT)
	this = v  ' reuse the default member operator let(VARIANT)
end sub
Private sub ComObject.LetValue(byval v as long)
	this = v
end sub
Private sub ComObject.LetValue(byval v as double)
	this = v
end sub
Private sub ComObject.LetValue(byval v as boolean)
	this = v
end sub
Private sub ComObject.LetValue(byval v as string)
	this = v
end sub

' ============================================================================
' Runtime diagnostics (VBA style: IsNothing/IsEmpty/VarType/TypeName)
' Skipped inside the IDE/mff build (__FB_COM_IN_MFF__): these module-level names
' collide with same-named parameters of the IDE code (e.g. its TypeName ones),
' the way the VBA CreateObject above is skipped. Standalone com.bi users keep
' them all.
' ============================================================================
#ifndef __FB_COM_IN_MFF__
' IsNothing: the object is empty (NULL IDispatch)
Private function IsNothing(byref o as ComObject) as boolean
	return (o.Handle = NULL)
end function

' IsEmpty: the VARIANT is VT_EMPTY
Private function IsEmpty(byval v as VARIANT) as boolean
	return (v.vt = VT_EMPTY)
end function

' VarType: returns the VARENUM integer (compatible with VBA VarType)
Private function VarType(byval v as VARIANT) as ushort
	return v.vt
end function

' TypeName: returns the type name string (scalar VARIANT)
Private function TypeName(byval v as VARIANT) as string
	select case v.vt
		case VT_EMPTY: return "Empty"
		case VT_NULL: return "Null"
		case VT_I2: return "Integer"
		case VT_I4: return "Long"
		case VT_I8: return "LongLong"
		case VT_R4: return "Single"
		case VT_R8: return "Double"
		case VT_BOOL: return "Boolean"
		case VT_BSTR: return "String"
		case VT_DISPATCH: return "Object"
		case VT_UNKNOWN: return "IUnknown"
		case VT_ERROR: return "Error"
		case VT_ARRAY: return "Array"
		case VT_ARRAY or VT_I2: return "Integer()"
		case VT_ARRAY or VT_I4: return "Long()"
		case VT_ARRAY or VT_R8: return "Double()"
		case VT_ARRAY or VT_BSTR: return "String()"
		case VT_ARRAY or VT_VARIANT: return "Variant()"
		case VT_ARRAY or VT_DISPATCH: return "Object()"
	end select
	return "Unknown"
end function

' TypeNameObj: for a ComObject (returns "Object" or "Nothing")
Private function TypeNameObj(byref o as ComObject) as string
	if (o.Handle = NULL) then return "Nothing"
	return "Object"
end function

' IsObject: the VARIANT holds an object (VT_DISPATCH / VT_UNKNOWN)
Private function IsObject(byval v as VARIANT) as boolean
	return (v.vt = VT_DISPATCH) orelse (v.vt = VT_UNKNOWN)
end function

' IsNull: the VARIANT is VT_NULL
Private function IsNull(byval v as VARIANT) as boolean
	return (v.vt = VT_NULL)
end function

' IsArray: the VARIANT holds an array
Private function IsArray(byval v as VARIANT) as boolean
	return ((v.vt and VT_ARRAY) <> 0)
end function
#endif ' __FB_COM_IN_MFF__ (the VBA-style diagnostics above)

private sub ComRegAdd(byval o as ComObject ptr)
	dim n as ComRegNode ptr = callocate(sizeof(ComRegNode))
	n->obj = o
	n->nxt = gComRegHead
	gComRegHead = n
	o->regnode = n
end sub

private sub ComRegRemove(byval o as ComObject ptr)
	if (o->regnode = NULL) then return
	if (gComRegHead = o->regnode) then
		gComRegHead = o->regnode->nxt
	else
		dim p as ComRegNode ptr = gComRegHead
		do while (p <> NULL) andalso (p->nxt <> o->regnode)
			p = p->nxt
		loop
		if (p <> NULL) then p->nxt = o->regnode->nxt
	end if
	deallocate(o->regnode)
	o->regnode = NULL
end sub

' ==================== Construction / creation / adoption ====================

' Copy constructor: shares the underlying COM reference (AddRef), both sides release once, no double Release

Private constructor ComObject(byref rhs as ComObject)
		disp = rhs.disp
		owned = rhs.owned
		if (owned) andalso (disp <> NULL) then disp->lpVtbl->AddRef(disp)
		ComRegAdd(@this)
end constructor


Private constructor ComObject()
		disp = NULL
		owned = false
		ComRegAdd(@this)
	end constructor
	
	Private constructor ComObject(byval progid as string)
		disp = NULL
		owned = false
		Create(progid)
		ComRegAdd(@this)
	end constructor
	
	Private constructor ComObject(byval o as IDispatch ptr, byval takeOwnership as boolean = true)
		disp = NULL
		owned = false
		Attach(o, takeOwnership)
		ComRegAdd(@this)
	end constructor
	
	' steal the object out of a VARIANT returned by Get/Invoke (takes pdispVal and empties v;
	'   do not VariantClear v afterwards or it is a double release; a non-object result yields an empty ComObject)
	Private constructor ComObject(byref v as VARIANT)
		disp = NULL
		owned = false
		if (v.vt = VT_DISPATCH) andalso (v.pdispVal <> NULL) then
			disp = v.pdispVal
			owned = true
			v.vt = VT_EMPTY
		elseif (v.vt = VT_UNKNOWN) andalso (v.punkVal <> NULL) then
			disp = cast(IDispatch ptr, v.punkVal)
			owned = true
			v.vt = VT_EMPTY
		end if
		ComRegAdd(@this)
	end constructor

	' build a ComObject straight out of a ComVal (object result): steal the dispatch
	'   pointer out of the ComVal and empty it; a non-object ComVal yields an empty ComObject.
	'   dim wb as ComObject = xl.Get("Workbooks")   /   xl.Invoke("Open", file)
	Private constructor ComObject(byref cv as ComVal)
		disp = NULL
		owned = false
		select case cv.arg.kind
			case 8   ' IDispatch / IUnknown pointer carried inside the ComVal
				if (cv.arg.oval <> NULL) then
					' borrowed by the ComVal: take a reference of our own
					cv.arg.oval->lpVtbl->AddRef(cv.arg.oval)
					Attach(cv.arg.oval, true)
				end if
			case 7   ' VARIANT result
				if (cv.arg.vval.vt = VT_DISPATCH) andalso (cv.arg.vval.pdispVal <> NULL) then
					disp = cv.arg.vval.pdispVal
					owned = true
					cv.arg.vval.pdispVal = NULL : cv.arg.vval.vt = VT_EMPTY
				elseif (cv.arg.vval.vt = VT_UNKNOWN) andalso (cv.arg.vval.punkVal <> NULL) then
					disp = cast(IDispatch ptr, cv.arg.vval.punkVal)
					owned = true
					cv.arg.vval.punkVal = NULL : cv.arg.vval.vt = VT_EMPTY
				end if
		end select
		ComRegAdd(@this)
	end constructor

Private destructor ComObject()
	ComRegRemove(@this)
	if (ocxHostData <> NULL) then
		if (g_Com_ocxCleanup <> NULL) then g_Com_ocxCleanup(ocxHostData)
		ocxHostData = NULL
	end if
	Release()
end destructor

Private function ComObject.Create(byval progid as string) as boolean
	Release()
	disp = ComImpl.ComCreate(progid)
	owned = (disp <> NULL)
	return (disp <> NULL)
end function

Private function ComObject.Attach(byval o as IDispatch ptr, byval takeOwnership as boolean = true) as boolean
	if (o = NULL) then return false
	Release()
	disp = o
	owned = takeOwnership
	return true
end function

' Create straight from a DLL/OCX without registration and adopt it (built into the class, no Attach needed):
'   clsid: CLSID string, e.g. "{3705B4E2-8FCB-4A21-8CCE-5D6A98C32456}";
'   dll: full DLL/OCX path; riid defaults to IID_IDispatch.
' Returns false on failure, ComLastError.hr holds the HRESULT; this object stays empty (IsNull = true).
Private function ComObject.CreateFromDll(byval clsid as string, byval dll as string, byval riid as const GUID ptr = @IID_IDispatch) as boolean
	Release()
	dim p as IDispatch ptr = NULL
	dim hr as HRESULT = ComImpl.ComCreateFromDll(clsid, dll, riid, @p)
	if (hr <> S_OK) orelse (p = NULL) then
		ComLastError.hr = hr
		return false
	end if
	disp = p
	owned = true
	return true
end function

' Create straight from a manifest + activation context without registration and adopt it (SxS, built into the class):
'   manifestPath: manifest XML path; clsid: CLSID string;
'   asmDir: component directory (relative <file name> entries resolve against it, may be empty).
' Returns false on failure, ComLastError.hr holds the HRESULT; this object stays empty (IsNull = true).
Private function ComObject.CreateFromManifest(byval manifestPath as string, byval clsid as string, byval riid as const GUID ptr = @IID_IDispatch, byval asmDir as string = "") as boolean
	Release()
	dim p as IDispatch ptr = NULL
	dim hr as HRESULT = ComImpl.ComCreateFromManifest(manifestPath, clsid, riid, @p, asmDir)
	if (hr <> S_OK) orelse (p = NULL) then
		ComLastError.hr = hr
		return false
	end if
	disp = p
	owned = true
	return true
end function

' ============================================================================
' ComObject.CreateAuto: the unified creation entry (DLL/EXE/registry chosen automatically)
'   Order: system registry (ProgID) -> system registry (CLSID) -> DllGetClassObject (DLL/OCX)
' Returns false on failure, ComLastError.hr holds the error.
' ============================================================================
Private function ComObject.CreateAuto(byval clsid as string, byval serverPath as string = "", _
	byval riid as const GUID ptr = @IID_IDispatch, byval progid as string = "") as boolean
	Release()
	if (len(progid) > 0) then
		dim p as IDispatch ptr = ComImpl.ComCreate(progid)
		if (p <> NULL) then
			disp = p
			owned = true
			return true
		end if
	end if
	if (len(clsid) > 0) then
		dim p as IDispatch ptr = ComImpl.ComCreateFromClsidStr(clsid)
		if (p <> NULL) then
			disp = p
			owned = true
			return true
		end if
	end if
	if (len(serverPath) > 0) andalso (len(clsid) > 0) then
		dim p as IDispatch ptr = NULL
		dim hr as HRESULT = ComImpl.ComCreateFromDll(clsid, serverPath, riid, @p)
		if (hr = S_OK) andalso (p <> NULL) then
			disp = p
			owned = true
			return true
		end if
	end if
	ComLastError.hr = E_FAIL
	return false
end function

' ComObject.CreateAutoManifest: the DllGetClassObject path (the full SxS flow is in the global ComCreateAutoManifest)
Private function ComObject.CreateAutoManifest(byval clsid as string, byval serverPath as string, _
	byval progid as string = "", byval riid as const GUID ptr = @IID_IDispatch) as boolean
	Release()
	if (len(clsid) = 0) orelse (len(serverPath) = 0) then
		ComLastError.hr = E_INVALIDARG
		return false
	end if
	dim p as IDispatch ptr = NULL
	dim hr as HRESULT = ComImpl.ComCreateFromDll(clsid, serverPath, riid, @p)
	if (hr = S_OK) andalso (p <> NULL) then
		disp = p
		owned = true
		return true
	end if
	ComLastError.hr = hr
	return false
end function

' ComObject.CreateFromEmbeddedXml: write a temporary manifest file -> activation context -> CoCreateInstance
Private function ComObject.CreateFromEmbeddedXml(byval manifestXml as string, byval clsid as string, _
	byval riid as const GUID ptr = @IID_IDispatch, byval asmDir as string = "") as boolean
	Release()
	dim p as IDispatch ptr = NULL
	dim hr as HRESULT = ComImpl.ComCreateFromEmbeddedXml(manifestXml, clsid, riid, @p, asmDir)
	if (hr <> S_OK) orelse (p = NULL) then
		ComLastError.hr = hr
		return false
	end if
	disp = p
	owned = true
	return true
end function

Private function ComObject.Detach() as IDispatch ptr
	dim p as IDispatch ptr = disp
	events.DisconnectAll()
	disp = NULL
	owned = false
	return p
end function

' Release a ComObject: disconnect events, release the COM object
Private sub ComObject.Release()
		events.DisconnectAll()
		if (ocxHostData <> NULL) then
			if (g_Com_ocxCleanup <> NULL) then g_Com_ocxCleanup(ocxHostData)
			ocxHostData = NULL
		end if
		if (disp <> NULL) andalso (owned) then
			ComImpl.ComRelease(disp)
		end if
		disp = NULL
		owned = false
	end sub

' Release every live ComObject (called by ComUninit): Release each one and set disp to NULL,
' afterwards the destructors are no-ops, so nothing is released twice.
Private sub ComAutoReleaseAll()
	dim n as ComRegNode ptr = gComRegHead
	do while (n <> NULL)
		cast(ComObject ptr, n->obj)->Release()
		n = n->nxt
	loop
	dim p as ComRegNode ptr = gComRegHead
	do while (p <> NULL)
		dim nx as ComRegNode ptr = p->nxt
		cast(ComObject ptr, p->obj)->regnode = NULL
		deallocate(p)
		p = nx
	loop
	gComRegHead = NULL
	' release orphan objects (the borrowed objects returned by child facades)
	dim op as ComOrphanNode ptr = gComOrphanHead
	do while (op <> NULL)
		dim onx as ComOrphanNode ptr = op->nxt
		if (op->disp <> NULL) then op->disp->lpVtbl->Release(op->disp)
		deallocate(op)
		op = onx
	loop
	gComOrphanHead = NULL
end sub

' ==================== Put (write a property, value last) ====================
Private function ComObject.Put(byval pname as string, byval a as ComArg) as HRESULT
	if (disp = NULL) then return E_FAIL
	dim as ComArg aa(1 - 1) = { a }
	return ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYPUT, @aa(0), 1, NULL)
end function
Private function ComObject.Put(byval pname as string, byval a as ComArg, byval b as ComArg) as HRESULT
	if (disp = NULL) then return E_FAIL
	dim as ComArg aa(2 - 1) = { a, b }
	return ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYPUT, @aa(0), 2, NULL)
end function
Private function ComObject.Put(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) as HRESULT
	if (disp = NULL) then return E_FAIL
	dim as ComArg aa(3 - 1) = { a, b, c }
	return ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYPUT, @aa(0), 3, NULL)
end function
Private function ComObject.Put(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg) as HRESULT
	if (disp = NULL) then return E_FAIL
	dim as ComArg aa(4 - 1) = { a, b, c, d }
	return ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYPUT, @aa(0), 4, NULL)
end function
' ComVal array write: rng.Put "Value", m() (the unified public value type, converted to a VT_VARIANT SafeArray)
Private function ComObject.Put(byval pname as string, v() as ComVal) as HRESULT
	if (disp = NULL) then return E_FAIL
	return Put(pname, ComArgTakePsa(ComImpl.ComArrToPsa(v())))
end function
' ==================== Get (read a property, 0~3 indexes, returns a VARIANT) ====================
Private function ComObject.Get(byval pname as string) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYGET, NULL, 0, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Get(byval pname as string, byval a as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(1 - 1) = { a }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYGET, @aa(0), 1, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Get(byval pname as string, byval a as ComArg, byval b as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(2 - 1) = { a, b }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYGET, @aa(0), 2, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Get(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(3 - 1) = { a, b, c }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_PROPERTYGET, @aa(0), 3, @r)
	end if
	return ComValTake(r)
end function
' ==================== Invoke (call a method, 0~6 arguments, returns a VARIANT) ====================
Private function ComObject.Invoke(byval pname as string) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, NULL, 0, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(1 - 1) = { a }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, @aa(0), 1, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(2 - 1) = { a, b }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, @aa(0), 2, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(3 - 1) = { a, b, c }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, @aa(0), 3, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(4 - 1) = { a, b, c, d }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, @aa(0), 4, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg, byval e as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(5 - 1) = { a, b, c, d, e }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, @aa(0), 5, @r)
	end if
	return ComValTake(r)
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg, byval e as ComArg, byval f as ComArg) as ComVal
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then
		dim as ComArg aa(6 - 1) = { a, b, c, d, e, f }
		ComImpl.Com_invokeArgsSmart(disp, pname, DISPATCH_METHOD, @aa(0), 6, @r)
	end if
	return ComValTake(r)
end function
' ============================================================================
' Get / Invoke return ComVal (the unified value type); FB auto-converts it to the
' target native type. Void methods are also called via Invoke (empty ComVal result).
' ============================================================================

' ============================================================================
' ComVal array used directly as an argument (syntactic sugar for ComArgTakePsa(ComImpl.ComArrToPsa(v()))):
'   obj.Invoke("Sum", m())            ' the array is the only argument
'   to mix it with other arguments use ComArr(): obj.Invoke("F", x, ComArr(m()))
' ============================================================================
Private function ComObject.Invoke(byval pname as string, v() as ComVal) as ComVal
	return Invoke(pname, ComArgTakePsa(ComImpl.ComArrToPsa(v())))
end function

' Array last: 1~3 leading scalars plus a ComVal array passed directly (no ComArr wrapper needed)
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, v() as ComVal) as ComVal
	return Invoke(pname, a, ComArgTakePsa(ComImpl.ComArrToPsa(v())))
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, v() as ComVal) as ComVal
	return Invoke(pname, a, b, ComArgTakePsa(ComImpl.ComArrToPsa(v())))
end function
Private function ComObject.Invoke(byval pname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, v() as ComVal) as ComVal
	return Invoke(pname, a, b, c, ComArgTakePsa(ComImpl.ComArrToPsa(v())))
end function


' ==================== ComVal -> ComObject (auto-cast) ====================

' Get/Invoke return a ComVal; assigning it to a ComObject steals the dispatch pointer
' (the ComVal is emptied). No separate object-return method is needed:

'   dim wb as ComObject = xl.Get("Workbooks")

'   dim ws as ComObject = xl["Workbooks"].Invoke("Add")


' ==================== Named / optional arguments (ComNA) ====================
' Syntax mirrors VBA: obj.InvokeNamed("Foo", na()) is VBA's obj.Foo positional..., named:=value
' Optional arguments: the named form naturally supports passing only what you need; positionally use ComMiss() to skip middle items.
Private function ComObject.InvokeNamed(byval pname as string, na() as ComNA) as VARIANT
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then ComImpl.Com_invokeNamed(disp, pname, DISPATCH_METHOD, na(), @r)
	return r
end function
Private function ComObject.InvokeNamedStr(byval pname as string, na() as ComNA) as string
	dim v as VARIANT = InvokeNamed(pname, na())
	dim r as string = VarToStr(v)
	VariantClear(@v)
	return r
end function
Private function ComObject.InvokeNamedNum(byval pname as string, na() as ComNA) as double
	dim v as VARIANT = InvokeNamed(pname, na())
	dim r as double = VarToNum(v)
	VariantClear(@v)
	return r
end function
Private function ComObject.InvokeNamedInt(byval pname as string, na() as ComNA) as long
	dim v as VARIANT = InvokeNamed(pname, na())
	dim r as long = VarToInt(v)
	VariantClear(@v)
	return r
end function
Private function ComObject.InvokeNamedBool(byval pname as string, na() as ComNA) as boolean
	dim v as VARIANT = InvokeNamed(pname, na())
	dim r as boolean = VarToBool(v)
	VariantClear(@v)
	return r
end function
Private function ComObject.GetNamed(byval pname as string, na() as ComNA) as VARIANT
	dim r as VARIANT
	VariantInit(@r)
	if (disp <> NULL) then ComImpl.Com_invokeNamed(disp, pname, DISPATCH_PROPERTYGET, na(), @r)
	return r
end function
Private function ComObject.PutNamed(byval pname as string, na() as ComNA) as HRESULT
	if (disp = NULL) then return E_FAIL
	return ComImpl.Com_invokeNamed(disp, pname, DISPATCH_PROPERTYPUT, na(), NULL)
end function

' ==================== Events / properties ====================

Private function ComObject.BindEvents(byval riid as const GUID ptr, byval fallback as ComEventCallback = NULL) as boolean
	if (disp = NULL) then return false
	return events.Connect(disp, riid, fallback)
end function

Private function ComObject.OnEvent(byval dispid as long, byval handler as ComEventHandler, byval user as any ptr = NULL) as boolean
	return events.Bind(dispid, handler, user)
end function

Private function ComObject.OnEventFull(byval dispid as long, byval handler as ComEventCallback, byval user as any ptr = NULL) as boolean
	return events.BindFull(dispid, handler, user)
end function

' Bind by event name (recommended): locates the event interface and dispid in the type library automatically, no DISPID_xxx constants from a tlb2 header
' With tlb.bi included the name resolves through the coclass's default source
' (event) interface first (ComTlbFindEventHook), otherwise the name-walk
' heuristic below is used.
Private function ComObject.On(byval evtName as string, byval handler as ComEventHandler, byval user as any ptr = NULL) as boolean
	if (disp = NULL) orelse (handler = NULL) orelse (len(evtName) = 0) then return false
	dim iid as GUID
	dim dispid as DISPID = 0
	dim found as boolean = false
	if (ComTlbFindEventHook <> NULL) then
		found = ComTlbFindEventHook(disp, evtName, iid, dispid)
	end if
	if (found = false) then
		found = ComImpl.Com_findEventByName(disp, evtName, iid, dispid)
	end if
	if (found = false) then return false
	if (events.IsConnected(@iid) = false) then
		if (events.Connect(disp, @iid) = false) then return false
	end if
	return (events.Subscribe(@iid, dispid, handler, user) <> 0)
end function

Private sub ComObject.UnbindEvents()
	events.DisconnectAll()
end sub

Private property ComObject.Handle() as IDispatch ptr
	return disp
end property

Private property ComObject.IsNull() as boolean
	return (disp = NULL)
end property
' ==================== [] chained navigation (ComChain) ====================

Private operator ComObject.[](byref s as string) byref as ComChain

	' when disp is NULL root is NULL too, ComChainExec then returns an empty value safely

	ch.root = disp

	ch.path = ComChainTok("P", s)
	gComChainArgN = 0
	operator = ch
end operator

Private operator ComObject.[](byref n as long) byref as ComChain

	' when disp is NULL root is NULL too, ComChainExec then returns an empty value safely

	ch.root = disp

	ch.path = ComChainTok("P", "Item") & ComChainTok("A", str(n))
	gComChainArgN = 0
	operator = ch
end operator

Private operator ComChain.[](byref s as string) byref as ComChain
	path = path & ComChainTok("P", s)
	operator = this
end operator

Private operator ComChain.[](byref n as long) byref as ComChain
	path = path & ComChainTok("A", str(n))
	operator = this
end operator

' Explicit argument step: .Ix(...) produces an S (string) / A (integer) / D (float) argument token,
' and the property step right before it becomes a call with arguments -- this solves intermediate string indexes (VBA Sheets("Sheet1") style)
Private function ComChain.Ix(byref s as string) byref as ComChain
	path = path & ComChainTok("S", s)
	return this
end function

Private function ComChain.Ix(byval n as long) byref as ComChain
	path = path & ComChainTok("A", str(n))
	return this
end function

Private function ComChain.Ix(byval d as double) byref as ComChain
	path = path & ComChainTok("D", str(d))
	return this
end function

' VB6 style method step: append an M token (plus its arguments) and keep the chain
' alive, so the method result can be read, assigned, or navigated further:
'   dim wb as ComObject = xl["Workbooks"].Invoke("Add")
'   xl["Workbooks"].Invoke("Open", "c:\\x.xlsx")["Sheets"][1]["Name"] = "report"
Private function ComChain.Invoke(byref mname as string) byref as ComChain
	path = path & ComChainTok("M", mname)
	return this
end function
Private function ComChain.Invoke(byref mname as string, byval a as ComArg) byref as ComChain
	path = path & ComChainTok("M", mname) & ComChainArgTok(a)
	return this
end function
Private function ComChain.Invoke(byref mname as string, byval a as ComArg, byval b as ComArg) byref as ComChain
	path = path & ComChainTok("M", mname) & ComChainArgTok(a) & ComChainArgTok(b)
	return this
end function
Private function ComChain.Invoke(byref mname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg) byref as ComChain
	path = path & ComChainTok("M", mname) & ComChainArgTok(a) & ComChainArgTok(b) & ComChainArgTok(c)
	return this
end function
Private function ComChain.Invoke(byref mname as string, byval a as ComArg, byval b as ComArg, byval c as ComArg, byval d as ComArg) byref as ComChain
	path = path & ComChainTok("M", mname) & ComChainArgTok(a) & ComChainArgTok(b) & ComChainArgTok(c) & ComChainArgTok(d)
	return this
end function

' Resolve a [] chain and return the VARIANT of the final property Get (object or scalar); the path is consumed, i.e. cleared
' ==================== Unified chain execution ====================
' One parser/executor for both reads and writes:
'   - steps 0 .. n-2 are resolved into intermediate IDispatch objects
'   - the last step is either a property/method read (result), or, when putVal is
'     given, a DISPATCH_PROPERTYPUT with putVal appended as the last argument
' This replaces the old split ComChainGetFinal / ComChainDoPut logic, whose write
' path ignored every step before the last one (multi-level writes failed).
private type ComChainStep
	nm as string
	flags as UINT
	args(0 to 15) as ComArg
	nargs as long
end type

private function ComChainExec(byref c as ComChain, byval putVal as ComArg ptr, byref result as VARIANT) as HRESULT
	VariantInit(@result)
	dim pth as string = c.path
	c.path = ""
	if (c.root = NULL) orelse (len(pth) = 0) then
		gComChainArgN = 0
		return E_FAIL
	end if
	dim kinds(0 to 31) as string
	dim vals(0 to 31) as string
	dim ntok as long
	ComChainTokens(pth, kinds(), vals(), ntok)
	dim steps(0 to 15) as ComChainStep
	dim nstep as long = 0
	dim tokIdx as long = 0
	do while (tokIdx < ntok) andalso (nstep < 16)
		if ComChainIsArgTok(kinds(tokIdx)) then
			tokIdx += 1
			continue do
		end if
		steps(nstep).nm = vals(tokIdx)
		if (kinds(tokIdx) = "M") then
			steps(nstep).flags = DISPATCH_METHOD
		else
			steps(nstep).flags = DISPATCH_PROPERTYGET
		end if
		steps(nstep).nargs = 0
		tokIdx += 1
		do while (tokIdx < ntok) andalso ComChainIsArgTok(kinds(tokIdx))
			if (steps(nstep).nargs < 16) then
				steps(nstep).args(steps(nstep).nargs) = ComChainArgFromTok(kinds(tokIdx), vals(tokIdx))
				steps(nstep).nargs += 1
			end if
			tokIdx += 1
		loop
		' two-step VBA shorthand: obj["Range"]["A1"] means obj.Range("A1").
		' Restricted to the FIRST step so longer property chains keep their last
		' property name (xl["ActiveWorkbook"]["ActiveSheet"]["Name"] used to lose
		' "Name" as a fake argument). Longer chains mark string arguments with .Ix(...).
		if (nstep = 0) andalso (steps(nstep).nargs = 0) andalso (tokIdx < ntok) andalso (kinds(tokIdx) = "P") andalso (tokIdx = ntok - 1) then
			steps(nstep).args(0) = ComArg(vals(tokIdx))
			steps(nstep).nargs = 1
			tokIdx += 1
		end if
		nstep += 1
	loop
	if (nstep = 0) then
		gComChainArgN = 0
		return E_FAIL
	end if
	dim curDisp as IDispatch ptr = c.root
	dim isHeld as boolean = false
	dim hResult as HRESULT = S_OK
	for stepIdx as long = 0 to nstep - 1
		dim isLast as boolean = (stepIdx = nstep - 1)
		dim flags as UINT = steps(stepIdx).flags
		dim nArgs as long = steps(stepIdx).nargs
		if isLast andalso (putVal <> NULL) then
			if (nArgs < 16) then
				steps(stepIdx).args(nArgs) = *putVal
				nArgs += 1
			end if
			flags = DISPATCH_PROPERTYPUT
		end if
		dim pArgs as ComArg ptr = NULL
		if (nArgs > 0) then pArgs = @steps(stepIdx).args(0)
		if isLast then
			hResult = ComImpl.Com_invokeArgsSmart(curDisp, steps(stepIdx).nm, flags, pArgs, nArgs, @result)
			if isHeld then ComImpl.ComRelease(curDisp)
			ComLastError.hr = hResult
			gComChainArgN = 0
			return hResult
		end if
		dim resVar as VARIANT
		VariantInit(@resVar)
		hResult = ComImpl.Com_invokeArgsSmart(curDisp, steps(stepIdx).nm, flags, pArgs, nArgs, @resVar)
		if (hResult <> S_OK) then
			VariantClear(@resVar)
			if isHeld then ComImpl.ComRelease(curDisp)
			ComLastError.hr = hResult
			gComChainArgN = 0
			return hResult
		end if
		dim nextDisp as IDispatch ptr = NULL
		if (resVar.vt = VT_DISPATCH) then
			nextDisp = resVar.pdispVal
			resVar.vt = VT_EMPTY
		elseif (resVar.vt = VT_UNKNOWN) then
			resVar.punkVal->lpVtbl->QueryInterface(resVar.punkVal, @IID_IDispatch, @nextDisp)
		end if
		VariantClear(@resVar)
		if isHeld then ComImpl.ComRelease(curDisp)
		if (nextDisp = NULL) then
			ComLastError.hr = E_FAIL
			gComChainArgN = 0
			return E_FAIL
		end if
		curDisp = nextDisp
		isHeld = true
	next
	ComLastError.hr = E_FAIL
	gComChainArgN = 0
	return E_FAIL
end function

private function ComChainGetFinal(byref c as ComChain) as VARIANT
	dim r as VARIANT
	ComChainExec(c, NULL, r)
	return r
end function

' Resolve a ComObject out of a [] chain: the final object is stolen (a chain must live within a single expression)
Private constructor ComObject(byref ch as ComChain)
	disp = NULL
	owned = false
	dim res as VARIANT = ComChainGetFinal(ch)
	if (res.vt = VT_DISPATCH) andalso (res.pdispVal <> NULL) then
		disp = res.pdispVal
		owned = true
		res.vt = VT_EMPTY
	elseif (res.vt = VT_UNKNOWN) andalso (res.punkVal <> NULL) then
		disp = cast(IDispatch ptr, res.punkVal)
		owned = true
		res.vt = VT_EMPTY
	else
		VariantClear(@res)
	end if
	ComRegAdd(@this)
end constructor

' Put a property from a [] chain: ComChainExec resolves every step before the
' last one into an object, then sends DISPATCH_PROPERTYPUT with the value as the
' last argument. The path is consumed (cleared), so a byref chain does not
' accumulate steps across statements.
private sub ComChainDoPut(byref c as ComChain, byval v as ComArg)
	if (c.root = NULL) orelse (len(c.path) = 0) then
		c.path = ""
		gComChainArgN = 0
		return
	end if
	dim resVar as VARIANT
	ComChainExec(c, @v, resVar)
	VariantClear(@resVar)
end sub

Private sub ComChain.Set(byval v as long)
	ComChainDoPut(this, ComArg(v))
end sub
Private sub ComChain.Set(byval v as double)
	ComChainDoPut(this, ComArg(v))
end sub
Private sub ComChain.Set(byval v as boolean)
	ComChainDoPut(this, ComArg(v))
end sub
Private sub ComChain.Set(byval v as string)
	ComChainDoPut(this, ComArg(v))
end sub
Private sub ComChain.Set(byref v as WString)
	ComChainDoPut(this, ComArg(v))
end sub
Private sub ComChain.Set(byval v as VARIANT)
	ComChainDoPut(this, ComArg(v))
end sub
Private sub ComChain.Set(byval p as IDispatch ptr)
	ComChainDoPut(this, ComArg(p))
end sub

' Array write (VT_VARIANT SafeArray): rng["Value"].Set(m()) with m() as ComVal -- mixed content OK.
' (FB 1.10 operator let does not accept array arguments, so rng["Value"] = arr cannot be written)
' ComArg array write: raw already-built ComArg values (advanced); normally use a ComVal array instead.
Private sub ComChain.Set(ca() as ComArg)
	ComChainDoPut(this, ComArg(ca()))
end sub
' ComVal array write: the unified public value type, m(1,1)=1.5 / m(1,2)="s12" mixed directly
Private sub ComChain.Set(v() as ComVal)
	ComChainDoPut(this, ComArgTakePsa(ComImpl.ComArrToPsa(v())))
end sub

' Array read: rng["Value"].Arr1D(a()) / .Arr2D(a(any,any)) and the standalone ComVariantToArr1D/2D.
' SAFEARRAY(VT_VARIANT) is deep copied element by element into an FB array (1-based ComVal elements);
' both entry points share the saToComValArr1/2 helpers.
private sub saToComValArr1(byval sa as SAFEARRAY ptr, a() as ComVal)
	if (sa = NULL) then return
	if (SafeArrayGetDim(sa) <> 1) then return
	dim l1 as long, u1 as long
	SafeArrayGetLBound(sa, 1, @l1)
	SafeArrayGetUBound(sa, 1, @u1)
	redim a(1 to u1 - l1 + 1)
	dim idx(0 to 0) as long
	dim i as long
	dim el as VARIANT
	VariantInit(@el)
	for i = l1 to u1
		idx(0) = i
		SafeArrayGetElement(sa, @idx(0), @el)
		ComImpl.ComValCopyFromVariant(a(i - l1 + 1), el)
		VariantClear(@el)
	next
end sub

private sub saToComValArr2(byval sa as SAFEARRAY ptr, a() as ComVal)
	if (sa = NULL) then return
	if (SafeArrayGetDim(sa) <> 2) then return
	dim l1 as long, u1 as long, l2 as long, u2 as long
	SafeArrayGetLBound(sa, 1, @l1)
	SafeArrayGetUBound(sa, 1, @u1)
	SafeArrayGetLBound(sa, 2, @l2)
	SafeArrayGetUBound(sa, 2, @u2)
	redim a(1 to u1 - l1 + 1, 1 to u2 - l2 + 1)
	dim idx(0 to 1) as long
	dim i as long, j as long
	dim el as VARIANT
	VariantInit(@el)
	for i = l1 to u1
		for j = l2 to u2
			idx(0) = i
			idx(1) = j
			SafeArrayGetElement(sa, @idx(0), @el)
			ComImpl.ComValCopyFromVariant(a(i - l1 + 1, j - l2 + 1), el)
			VariantClear(@el)
		next
	next
end sub

Private sub ComChain.Arr1D(a() as ComVal)
	dim res as VARIANT = ComChainGetFinal(this)
	if ((res.vt and VT_ARRAY) = 0) orelse ((res.vt and VT_TYPEMASK) <> VT_VARIANT) then
		VariantClear(@res)
		return
	end if
	saToComValArr1(res.parray, a())
	VariantClear(@res)
end sub
Private sub ComChain.Arr2D(a() as ComVal)
	dim res as VARIANT = ComChainGetFinal(this)
	if ((res.vt and VT_ARRAY) = 0) orelse ((res.vt and VT_TYPEMASK) <> VT_VARIANT) then
		VariantClear(@res)
		return
	end if
	saToComValArr2(res.parray, a())
	VariantClear(@res)
end sub

' ============================================================================
' VARIANT array -> FB array (standalone read-back helper): reads the result of any call that returns an array.
'   Equivalent to Arr1D/Arr2D (which need an obj["prop"] chain), but for a result you already hold:
'     dim v as VARIANT = sc.Eval("MakeArr()")     ' a VARIANT holding VT_ARRAY
'     dim rd() as ComVal
'     ComVariantToArr2D(v, rd())                  ' read it into an FB array (normalized to 1-based)
'     print rd(1,1)
'   ComVal elements carry their own cast, no VariantClear/BSTR needed.
' ============================================================================
Private sub ComVariantToArr1D(byval v as VARIANT, a() as ComVal)
	dim sa as SAFEARRAY ptr = NULL
	if ((v.vt and VT_ARRAY) <> 0) then
		sa = v.parray
	elseif ((v.vt and VT_BYREF) <> 0) andalso (v.pparray <> NULL) then
		sa = v.pparray[0]
	end if
	saToComValArr1(sa, a())
end sub
Private sub ComVariantToArr2D(byval v as VARIANT, a() as ComVal)
	dim sa as SAFEARRAY ptr = NULL
	if ((v.vt and VT_ARRAY) <> 0) then
		sa = v.parray
	elseif ((v.vt and VT_BYREF) <> 0) andalso (v.pparray <> NULL) then
		sa = v.pparray[0]
	end if
	saToComValArr2(sa, a())
end sub

' ============================================================================
' ComChain explicit path assignment/read (original semantics): obj["prop"] = x / dim x = obj["prop"]
' ============================================================================
Private operator ComChain.let(byval v as long)
	ComChainDoPut(this, ComArg(v))
end operator
Private operator ComChain.let(byval v as double)
	ComChainDoPut(this, ComArg(v))
end operator
Private operator ComChain.let(byval v as boolean)
	ComChainDoPut(this, ComArg(v))
end operator
Private operator ComChain.let(byval v as string)
	ComChainDoPut(this, ComArg(v))
end operator
Private operator ComChain.let(byref v as WString)
	ComChainDoPut(this, ComArg(v))
end operator
Private operator ComChain.let(byval v as VARIANT)
	ComChainDoPut(this, ComArg(v))
end operator
Private operator ComChain.let(byval p as IDispatch ptr)
	ComChainDoPut(this, ComArg(p))
end operator
Private operator ComChain.cast() as long
	dim v as VARIANT = ComChainGetFinal(this)
	dim r as long = VarToInt(v)
	VariantClear(@v)
	return r
end operator
Private operator ComChain.cast() as double
	dim v as VARIANT = ComChainGetFinal(this)
	dim r as double = VarToNum(v)
	VariantClear(@v)
	return r
end operator
Private operator ComChain.cast() as boolean
	dim v as VARIANT = ComChainGetFinal(this)
	dim r as boolean = VarToBool(v)
	VariantClear(@v)
	return r
end operator
Private operator ComChain.cast() as string
	dim v as VARIANT = ComChainGetFinal(this)
	dim r as string = VarToStr(v)
	VariantClear(@v)
	return r
end operator
private function ComChain.Value() as ComVal
	dim v as VARIANT = ComChainGetFinal(this)
	return ComValTake(v)
end function
' Unified value result: dim v as ComVal = xl["Visible"] / xl["Workbooks"].Invoke("Add")
Private operator ComChain.cast() as ComVal
	dim v as VARIANT = ComChainGetFinal(this)
	return ComValTake(v)
end operator

' ============================================================================
' ComEnum: collection enumeration (the counterpart of VBA For Each).
'
' Usage (walk every element of a collection, v is the element VARIANT):
'   dim e as ComEnum = ComEnum(worksheets)     ' build the enumerator straight from the collection
'   dim v as VARIANT
'   do while e.Next(v)
'       print e.Str(v)                          ' or VarToStr(v), then VariantClear(@v) when done
'       VariantClear(@v)
'   loop
'
'   ' or use a [] chain to reach the child collection first and then enumerate:
'   dim sheets as ComObject = wb["Worksheets"]
'   dim e2 as ComEnum = ComEnum(sheets)
'
' How it works: QI the object for IEnumVARIANT; failing that take the _NewEnum property (dispid -4) and convert it.
' Element type: VARIANT (numbers/strings/objects/... all possible), read them with VarTo*.
' Object elements: steal them with ComObject(v) and keep chaining.
' Note: the enumerator holds a reference to the collection from construction/Start and releases it in the destructor.
' ============================================================================


' Get IEnumVARIANT from a collection object (QI first, otherwise _NewEnum)
Private function ComEnumFromDisp(byval disp as IDispatch ptr) as IEnumVARIANT ptr
	if (disp = NULL) then return NULL
	dim ie as IEnumVARIANT ptr = NULL
	if (disp->lpVtbl->QueryInterface(disp, @IID_IEnumVARIANT, @ie) = S_OK) then return ie
	dim id as DISPID = DISPID_NEWENUM
	dim r as VARIANT
	VariantInit(@r)
	if (ComImpl.Com_invoke(disp, id, DISPATCH_PROPERTYGET, NULL, 0, @r) = S_OK) then
		if (r.vt = VT_DISPATCH) then
			r.pdispVal->lpVtbl->QueryInterface(r.pdispVal, @IID_IEnumVARIANT, @ie)
			VariantClear(@r)
		elseif (r.vt = VT_UNKNOWN) then
			r.punkVal->lpVtbl->QueryInterface(r.punkVal, @IID_IEnumVARIANT, @ie)
			VariantClear(@r)
		else
			VariantClear(@r)
		end if
	end if
	return ie
end function


' ============================================================================

' VBA style convenience functions

' ============================================================================


' IsTypeOf(obj, progid) - type test (VBA TypeOf obj Is ClassName)

' Usage: if IsTypeOf(obj, "Excel.Application") then ...

Private function IsTypeOf(byref obj as ComObject, byval progid as string) as boolean

	if obj.Handle = NULL then return false

	dim clsid As CLSID

	dim wsProgId As WSTRING * 128

	wsProgId = progid

	if CLSIDFromProgID(@wsProgId, @clsid) <> S_OK then return false

	dim pTI as ITypeInfo ptr = NULL

	dim hr as HRESULT = obj.Handle->lpVtbl->GetTypeInfo(obj.Handle, 0, LOCALE_SYSTEM_DEFAULT, @pTI)

	if hr <> S_OK orelse pTI = NULL then return false

	dim attr as TYPEATTR ptr = NULL

	pTI->lpVtbl->GetTypeAttr(pTI, @attr)

	dim result as boolean = false

	if attr <> NULL then

		result = (attr->guid.Data1 = clsid.Data1) andalso (attr->guid.Data2 = clsid.Data2)

		pTI->lpVtbl->ReleaseTypeAttr(pTI, attr)

	end if

	pTI->lpVtbl->Release(pTI)

	return result

end function


' ComTypeName(obj) - get the type name of an object (VBA TypeName(obj))

' Usage: print ComTypeName(obj)  ' prints: Excel.Application

Private function ComTypeName(byref obj as ComObject) as string

	if obj.Handle = NULL then return "Nothing"

	dim pTI as ITypeInfo ptr = NULL

	dim hr as HRESULT = obj.Handle->lpVtbl->GetTypeInfo(obj.Handle, 0, LOCALE_SYSTEM_DEFAULT, @pTI)

	if hr <> S_OK orelse pTI = NULL then return "Object"

	dim bstrName as BSTR = NULL

	pTI->lpVtbl->GetDocumentation(pTI, MEMBERID_NIL, @bstrName, NULL, NULL, NULL)

	dim result as string = ""

	if bstrName <> NULL then

		result = ComImpl.ComFromBstr(bstrName)

		SysFreeString(bstrName)

	end if

	pTI->lpVtbl->Release(pTI)

	return result

end function


type ComEnum
	private:
		ie as IEnumVARIANT ptr
	public:
		declare constructor()
		declare constructor(byref src as ComObject)
		declare destructor()
		declare function Start(byref src as ComObject) as boolean
		declare function MoveNext(byref v as VARIANT) as boolean
		' skip straight to the next object element; adopt its reference into o
		' (o.Attach releases whatever o held before), so no VARIANT juggling:
		'   dim o as ComObject
		'   while e.MoveNextObj(o)
		'       ... use o ...
		'   wend
		declare function MoveNextObj(byref o as ComObject) as boolean
		declare sub Release()
		declare property IsValid() as boolean
		' convenience read (VariantClear handled internally)
		declare function AsStr(byref v as VARIANT) as string
		declare function AsNum(byref v as VARIANT) as double
		declare function AsLong(byref v as VARIANT) as long
		declare function AsBool(byref v as VARIANT) as boolean
end type
Private constructor ComEnum()
	ie = NULL
end constructor
Private constructor ComEnum(byref src as ComObject)
	ie = NULL
	Start(src)
end constructor
Private destructor ComEnum()
	Release()
end destructor
Private function ComEnum.Start(byref src as ComObject) as boolean
	Release()
	ie = ComEnumFromDisp(src.Handle)
	if (ie = NULL) then
		ComLastError.hr = E_FAIL
		ComLastError.description = "Object does not expose IEnumVARIANT"
		ComRaiseError(E_FAIL)
	end if
	return (ie <> NULL)
end function
Private function ComEnum.MoveNext(byref v as VARIANT) as boolean
	VariantInit(@v)
	if (ie = NULL) then return false
	dim fetched as ULONG = 0
	dim hr as HRESULT = ie->lpVtbl->Next(ie, 1, @v, @fetched)
	if (hr <> S_OK) orelse (fetched = 0) then
		VariantClear(@v)
		return false
	end if
	return true
end function
' advance to the next object element and adopt it straight into o (leaves o untouched at end of iteration)
Private function ComEnum.MoveNextObj(byref o as ComObject) as boolean
	dim v as VARIANT
	if (not MoveNext(v)) then return false
	select case v.vt
		case VT_DISPATCH
			if (v.pdispVal = NULL) then
				VariantClear(@v)
				return false
			end if
			v.vt = VT_EMPTY   ' the reference is transferred to o now
			return o.Attach(v.pdispVal, true)
		case VT_UNKNOWN
			if (v.punkVal = NULL) then
				VariantClear(@v)
				return false
			end if
			dim p as IDispatch ptr = cast(IDispatch ptr, v.punkVal)
			v.vt = VT_EMPTY
			return o.Attach(p, true)
		case else
			VariantClear(@v)
			return false
	end select
end function
Private sub ComEnum.Release()
	if (ie <> NULL) then
		ie->lpVtbl->Release(ie)
		ie = NULL
	end if
end sub
Private property ComEnum.IsValid() as boolean
	return (ie <> NULL)
end property
Private function ComEnum.AsStr(byref v as VARIANT) as string
	dim r as string = VarToStr(v)
	VariantClear(@v)
	return r
end function
Private function ComEnum.AsNum(byref v as VARIANT) as double
	dim r as double = VarToNum(v)
	VariantClear(@v)
	return r
end function
Private function ComEnum.AsLong(byref v as VARIANT) as long
	dim r as long = VarToInt(v)
	VariantClear(@v)
	return r
end function
Private function ComEnum.AsBool(byref v as VARIANT) as boolean
	dim r as boolean = VarToBool(v)
	VariantClear(@v)
	return r
end function

' ============================================================================
' Object-pointer steal helpers: take the IDispatch/Unknown pointer out of a VARIANT returned by
' Get/Invoke and empty v (never VariantClear v afterwards - that would double-release).
' Used when a child facade wraps a returned value (see ComTakeDisp / ComKeepDisp).
' ============================================================================
Private function ComTakeDisp(byref v as VARIANT) as IDispatch ptr
	dim d as IDispatch ptr = NULL
	if (v.vt = VT_DISPATCH) andalso (v.pdispVal <> NULL) then
		d = v.pdispVal
		v.vt = VT_EMPTY
	elseif (v.vt = VT_UNKNOWN) andalso (v.punkVal <> NULL) then
		d = cast(IDispatch ptr, v.punkVal)
		v.vt = VT_EMPTY
	end if
	return d
end function

' Steals the object the same way as ComTakeDisp, but registers the reference in the orphan registry so ComUninit releases it.
' Used when a child facade wraps a return value: the facade only borrows (take=false), it does not take ownership, which avoids
' the premature/double release that FB causes when returning destructor types by value; the object lives until ComUninit.
Private function ComKeepDisp(byref v as VARIANT) as IDispatch ptr
	dim d as IDispatch ptr = ComTakeDisp(v)
	if (d = NULL) then return NULL
	dim n as ComOrphanNode ptr = callocate(sizeof(ComOrphanNode))
	n->disp = d
	n->nxt = gComOrphanHead
	gComOrphanHead = n
	return d
end function

' ============================================================================
' ComArr: the unified entry for array arguments -> ComArg, SAFEARRAY(VT_VARIANT)
'
' Usage rule: pass scalars directly. Arrays are ComVal arrays -- pass them directly when
' they are the only argument (`obj.Invoke("Sum", m())`), wrap with ComArr() only when
' other arguments precede the array: `obj.Invoke("F", x, ComArr(m()))`.
'
' Supports: ComVal() only (both one and two dimensional, indexes normalized to 1-based).
'   -- m(1,1) = 1.5 : m(1,2) = "s12" : m(1,3) = true  (mixed content, no native-typed variants)
' ============================================================================
' (the parameter is not named m: the IDE exports a global Sub m, and a
' parameter may not shadow a module-level procedure)
Private function ComArr overload (vals() as ComVal) as ComArg
	return ComArgTakePsa(ComImpl.ComArrToPsa(vals()))
end function

#endif
