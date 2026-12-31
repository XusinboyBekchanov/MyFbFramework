'###############################################################################
'#  MffOcX.bas - a 32-bit OCX (ActiveX control) written by hand in FreeBASIC   #
'#  VB6 loads it (Project > Components), puts it on a form and uses it in code.#
'#                                                                             #
'#  Compile (32-bit! VB6 can use only a 32-bit OCX):                           #
'#    fbc32 -dll MffOcX.bas   ->  MffOcX.ocx                                   #
'#                                                                             #
'#  Register / unregister (self-registering, as any OCX):                      #
'#    regsvr32 MffOcX.ocx      /   regsvr32 /u MffcX.ocx                       #
'#                                                                             #
'#  The control has:                                                           #
'#    - drawing (border + Caption + Value), visible in the VB6 designer        #
'#    - properties Caption(String)/Value(Long), methods Refresh()/AboutBox()   #
'#      (late bound through IDispatch: MffOcX1.Caption = "x" works in VB6)     #
'#    - persistence: IPersistPropertyBag (the VB6 .frm) + IPersistStreamInit   #
'#    - self registration: DllRegisterServer / DllUnregisterServer             #
'#    - no events (WithEvents needs a typelib, see "v2" in the README)         #
'###############################################################################
#ifdef __FB_64BIT__
	#cmdline "-dll -x mffocx64.ocx"
#else
	'--kill-at: the names of the exports without @12, else regsvr32 and VB6 do not find them
	#cmdline "-dll -x mffocx32.ocx -Wl --kill-at"
#endif
#include once "windows.bi"
#include once "win/ole2.bi"
#include once "win/ocidl.bi"

' ============================================================================
' Constants
' ============================================================================
Dim Shared CLSID_MffOcX As GUID = (&h8F4B1A90, &h6C2E, &h4F1D, {&h9A, &h55, &h3C, &h7E, &h8D, &h2B, &h10, &h01})
Const CLSID_MffOcX_Text As String = "{8F4B1A90-6C2E-4F1D-9A55-3C7E8D2B1001}"
Const PROGID_MffOcX As String = "MffOcX.Control"
Const VERPROGID_MffOcX As String = "MffOcX.Control"

' The dispids of the control (VB6 late binding resolves them by name)
Const DISPID_CAPTION As Long = 1
Const DISPID_VALUE_X As Long = 2
Const DISPID_REFRESH As Long = 3
Const DISPID_ABOUTBOX As Long = 4

' ============================================================================
' The object of the control (the main interface IDispatch is first; the others are embedded)
' ============================================================================
Type CtrlObj
	lpDisp As IDispatchVtbl Ptr          ' the start of the object = IUnknown/IDispatch
	refs As Long
	'--- the other interfaces (the address is the interface pointer, the methods go back to the object) ---
	oleVtbl As IOleObjectVtbl Ptr
	inplVtbl As IOleInPlaceObjectVtbl Ptr
	viewVtbl As IViewObject2Vtbl Ptr
	pbagVtbl As IPersistPropertyBagVtbl Ptr
	sinitVtbl As IPersistStreamInitVtbl Ptr
	'--- state ---
	pSite As IOleClientSite Ptr
	pIPS As IOleInPlaceSite Ptr
	pAdvise As IOleAdviseHolder Ptr
	extent As SIZEL                      ' the size in 0.01 mm (HIMETRIC)
	bInPlace As Boolean                  ' the container knows that the control is active
	hWndCtrl As HWND
	hLibInst As HMODULE
	sCaption As WString Ptr
	nValue As Long
	bDirty As Boolean
End Type

Dim Shared gCtrlVtblDisp As IDispatchVtbl
Dim Shared gCtrlVtblOle As IOleObjectVtbl
Dim Shared gCtrlVtblInPl As IOleInPlaceObjectVtbl
Dim Shared gCtrlVtblView As IViewObject2Vtbl
Dim Shared gCtrlVtblPBag As IPersistPropertyBagVtbl
Dim Shared gCtrlVtblSInit As IPersistStreamInitVtbl
Dim Shared gClassFactoryVtbl As IClassFactoryVtbl
Dim Shared gVtblInit As Long = 0
Dim Shared gWndClassRegistered As Long = 0
Dim Shared gLockCount As Long = 0
Dim Shared gObjectsAlive As Long = 0

' The module of this OCX: found by an address in it, the name of the file can be any
Function MffOcX_Module() As HMODULE
	Dim hSelf As HMODULE = NULL
	GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS Or GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, Cast(LPCWSTR, @gVtblInit), @hSelf)
	Return hSelf
End Function

Declare Function Ctrl_EnsureWindow(ByVal pThis As CtrlObj Ptr, ByVal hParent As HWND) As HWND

' --- assignment of a WString field (SysAllocStringLen, freed with SysFreeString) ---
Sub OcXSetWStr(ByRef dst As WString Ptr, ByRef s As String)
	SysFreeString(Cast(BSTR, dst))
	dst = NULL
	Dim n As Long = MultiByteToWideChar(CP_ACP, 0, StrPtr(s), Len(s), NULL, 0)
	If n <= 0 Then
		dst = Cast(WString Ptr, SysAllocStringLen(NULL, 0))
	Else
		Dim b As BSTR = SysAllocStringLen(NULL, n)
		MultiByteToWideChar(CP_ACP, 0, StrPtr(s), Len(s), b, n)
		dst = Cast(WString Ptr, b)
	End If
End Sub

' ============================================================================
' Window procedure and drawing
' ============================================================================
Function Ctrl_WndProc(ByVal hWin As HWND, ByVal uMsg As UINT, ByVal wParam As WPARAM, ByVal lParam As LPARAM) As LRESULT
	Select Case uMsg
	Case WM_PAINT
		Dim ps As PAINTSTRUCT
		Dim hdc As HDC = BeginPaint(hWin, @ps)
		Dim pThis As CtrlObj Ptr = Cast(CtrlObj Ptr, GetWindowLongPtr(hWin, GWLP_USERDATA))
		If pThis <> NULL Then
			SetBkMode(hdc, TRANSPARENT)
			FillRect(hdc, @ps.rcPaint, Cast(HBRUSH, COLOR_WINDOW + 1))
			Dim hPen As HPEN = CreatePen(PS_SOLID, 2, RGB(60, 110, 200))
			Dim hOldPen As HPEN = SelectObject(hdc, hPen)
			Rectangle(hdc, 0, 0, ps.rcPaint.right, ps.rcPaint.bottom)
			SelectObject(hdc, hOldPen)
			DeleteObject(hPen)
			SetTextColor(hdc, RGB(20, 40, 90))
			Dim hFont As HFONT = CreateFont(-16, 0, 0, 0, FW_BOLD, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, "Segoe UI")
			Dim hOldFont As HFONT = SelectObject(hdc, hFont)
			Dim sLine1 As String = *pThis->sCaption
			TextOut(hdc, 10, 8, sLine1, Len(sLine1))
			SetTextColor(hdc, RGB(90, 90, 90))
			Dim sLine2 As String = "Value = " & pThis->nValue
			TextOut(hdc, 10, 30, sLine2, Len(sLine2))
			SelectObject(hdc, hOldFont)
			DeleteObject(hFont)
		End If
		EndPaint(hWin, @ps)
		Return 0
	End Select
	Return DefWindowProc(hWin, uMsg, wParam, lParam)
End Function

Sub Ctrl_RegisterWndClass(ByVal hInst As HMODULE)
	If gWndClassRegistered <> 0 Then Exit Sub
	Dim wc As WNDCLASS
	wc.style = CS_HREDRAW Or CS_VREDRAW
	wc.lpfnWndProc = @Ctrl_WndProc
	wc.hInstance = hInst
	wc.hCursor = LoadCursor(NULL, IDC_ARROW)
	wc.hbrBackground = Cast(HBRUSH, COLOR_WINDOW + 1)
	wc.lpszClassName = @"MFFOCXCTRL"
	RegisterClass(@wc)
	gWndClassRegistered = 1
End Sub

Function Ctrl_EnsureWindow(ByVal pThis As CtrlObj Ptr, ByVal hParent As HWND) As HWND
	If pThis->hWndCtrl <> NULL Then Return pThis->hWndCtrl
	Ctrl_RegisterWndClass(pThis->hLibInst)
	pThis->hWndCtrl = CreateWindowExW(0, "MFFOCXCTRL", "", WS_CHILD Or WS_VISIBLE Or WS_CLIPSIBLINGS, _
	0, 0, 140, 64, hParent, NULL, pThis->hLibInst, NULL)
	If pThis->hWndCtrl <> NULL Then
		SetWindowLongPtr(pThis->hWndCtrl, GWLP_USERDATA, Cast(LONG_PTR, pThis))
		InvalidateRect(pThis->hWndCtrl, NULL, False)
	End If
	Return pThis->hWndCtrl
End Function

' ============================================================================
' IUnknown / IDispatch (the main interface, at the start of the object)
' ============================================================================
Function Ctrl_QueryInterface(ByVal pThis As IDispatch Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, pThis)
	*ppv = NULL
	If (memcmp(riid, @IID_IUnknown, Len(GUID)) = 0) OrElse (memcmp(riid, @IID_IDispatch, Len(GUID)) = 0) Then
		p->lpDisp->AddRef(pThis)
		*ppv = pThis
		Return S_OK
	ElseIf (memcmp(riid, @IID_IOleObject, Len(GUID)) = 0) Then
		p->lpDisp->AddRef(pThis)
		*ppv = @p->oleVtbl
		Return S_OK
	ElseIf (memcmp(riid, @IID_IOleInPlaceObject, Len(GUID)) = 0) Then
		p->lpDisp->AddRef(pThis)
		*ppv = @p->inplVtbl
		Return S_OK
	ElseIf (memcmp(riid, @IID_IViewObject, Len(GUID)) = 0) OrElse (memcmp(riid, @IID_IViewObject2, Len(GUID)) = 0) Then
		p->lpDisp->AddRef(pThis)
		*ppv = @p->viewVtbl
		Return S_OK
	ElseIf (memcmp(riid, @IID_IPersistPropertyBag, Len(GUID)) = 0) Then
		p->lpDisp->AddRef(pThis)
		*ppv = @p->pbagVtbl
		Return S_OK
	ElseIf (memcmp(riid, @IID_IPersistStreamInit, Len(GUID)) = 0) Then
		p->lpDisp->AddRef(pThis)
		*ppv = @p->sinitVtbl
		Return S_OK
	End If
	Return E_NOINTERFACE
End Function

Function Ctrl_AddRef(ByVal pThis As IDispatch Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, pThis)
	p->refs += 1
	Return p->refs
End Function

Function Ctrl_Release(ByVal pThis As IDispatch Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, pThis)
	p->refs -= 1
	If p->refs <= 0 Then
		If p->hWndCtrl <> NULL Then
			DestroyWindow(p->hWndCtrl)
			p->hWndCtrl = NULL
		End If
		If p->pSite <> NULL Then p->pSite->lpVtbl->Release(p->pSite)
		If p->pIPS <> NULL Then p->pIPS->lpVtbl->Release(p->pIPS)
		If p->pAdvise <> NULL Then p->pAdvise->lpVtbl->Release(p->pAdvise)
		SysFreeString(Cast(BSTR, p->sCaption))
		Delete(p)
		gObjectsAlive -= 1
		Return 0
	End If
	Return p->refs
End Function

Function Ctrl_GetTypeInfoCount(ByVal pThis As IDispatch Ptr, ByVal pct As UINT Ptr) As HRESULT
	*pct = 0
	Return S_OK
End Function

Function Ctrl_GetTypeInfo(ByVal pThis As IDispatch Ptr, ByVal iTInfo As UINT, ByVal lcid As LCID, ByVal ppTInfo As ITypeInfo Ptr Ptr) As HRESULT
	*ppTInfo = NULL
	Return E_NOTIMPL
End Function

Function Ctrl_FindDispId(ByRef nm As String) As Long
	Dim u As String = UCase(nm)
	If u = "CAPTION" Then Return DISPID_CAPTION
	If u = "VALUE" Then Return DISPID_VALUE_X
	If u = "REFRESH" Then Return DISPID_REFRESH
	If u = "ABOUTBOX" Then Return DISPID_ABOUTBOX
	Return DISPID_UNKNOWN
End Function

Function Ctrl_GetIDsOfNames(ByVal pThis As IDispatch Ptr, ByVal riid As Const IID Const Ptr, ByVal rgszNames As LPOLESTR Ptr, ByVal cNames As UINT, ByVal lcid As LCID, ByVal rgDispId As DISPID Ptr) As HRESULT
	If (cNames = 0) OrElse (rgszNames = NULL) Then Return E_INVALIDARG
	For i As Long = 0 To Cast(Long, cNames) - 1
		Dim nm As String = *Cast(WString Ptr, rgszNames[i])
		rgDispId[i] = Ctrl_FindDispId(nm)
	Next
	Return S_OK
End Function

Function Ctrl_Invoke(ByVal pThis As IDispatch Ptr, ByVal dispid As Long, ByVal riid As Const IID Const Ptr, ByVal lcid As LCID, ByVal wFlags As UShort, ByVal pDispParams As DISPPARAMS Ptr, ByVal pVarResult As VARIANT Ptr, ByVal pExcepInfo As EXCEPINFO Ptr, ByVal puArgErr As UINT Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, pThis)
	Select Case dispid
	Case DISPID_CAPTION
		If (wFlags And DISPATCH_PROPERTYGET) Then
			If pVarResult <> NULL Then
				pVarResult->vt = VT_BSTR
				pVarResult->bstrVal = SysAllocString(*p->sCaption)
			End If
			Return S_OK
		End If
		If (wFlags And (DISPATCH_PROPERTYPUT Or DISPATCH_PROPERTYPUTREF)) Then
			If (pDispParams <> NULL) AndAlso (pDispParams->cArgs >= 1) Then
				Dim v As VARIANT Ptr = @pDispParams->rgvarg[0]      ' reverse order: argument 0 is the last one
				OcXSetWStr(p->sCaption, *Cast(WString Ptr, v->bstrVal))
				p->bDirty = True
				If p->hWndCtrl <> NULL Then InvalidateRect(p->hWndCtrl, NULL, False)
				Return S_OK
			End If
			Return DISP_E_BADPARAMCOUNT
		End If
		Return DISP_E_MEMBERNOTFOUND
	Case DISPID_VALUE_X
		If (wFlags And DISPATCH_PROPERTYGET) Then
			If pVarResult <> NULL Then
				pVarResult->vt = VT_I4
				pVarResult->lVal = p->nValue
			End If
			Return S_OK
		End If
		If (wFlags And (DISPATCH_PROPERTYPUT Or DISPATCH_PROPERTYPUTREF)) Then
			If (pDispParams <> NULL) AndAlso (pDispParams->cArgs >= 1) Then
				Dim v As VARIANT Ptr = @pDispParams->rgvarg[0]
				If v->vt = VT_I4 Then
					p->nValue = v->lVal
				Else
					Dim tmp As VARIANT
					VariantInit(@tmp)
					VariantChangeType(@tmp, v, 0, VT_I4)
					p->nValue = tmp.lVal
					VariantClear(@tmp)
				End If
				p->bDirty = True
				If p->hWndCtrl <> NULL Then InvalidateRect(p->hWndCtrl, NULL, False)
				Return S_OK
			End If
			Return DISP_E_BADPARAMCOUNT
		End If
		Return DISP_E_MEMBERNOTFOUND
	Case DISPID_REFRESH
		If p->hWndCtrl <> NULL Then InvalidateRect(p->hWndCtrl, NULL, False)
		Return S_OK
	Case DISPID_ABOUTBOX
		MessageBox(0, "MffOcX Control" & Chr(13, 10) & "FreeBASIC handwritten OCX example", "About MffOcX", MB_OK)
		Return S_OK
	End Select
	Return DISP_E_MEMBERNOTFOUND
End Function

' The control leaves the container: its window is destroyed and the container is told about it
Sub Ctrl_Deactivate(ByVal p As CtrlObj Ptr)
	If p->hWndCtrl <> NULL Then
		DestroyWindow(p->hWndCtrl)
		p->hWndCtrl = NULL
	End If
	If p->bInPlace Then
		p->bInPlace = False
		If p->pIPS <> NULL Then p->pIPS->lpVtbl->OnInPlaceDeactivate(p->pIPS)
	End If
End Sub

' ============================================================================
' IOleObject
' ============================================================================
Function CtrlOle_QueryInterface(ByVal pThis As IOleObject Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	Return Ctrl_QueryInterface(Cast(IDispatch Ptr, p), riid, ppv)
End Function

Function CtrlOle_AddRef(ByVal pThis As IOleObject Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	Return Ctrl_AddRef(Cast(IDispatch Ptr, p))
End Function

Function CtrlOle_Release(ByVal pThis As IOleObject Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	Return Ctrl_Release(Cast(IDispatch Ptr, p))
End Function

Function CtrlOle_SetClientSite(ByVal pThis As IOleObject Ptr, ByVal pClientSite As IOleClientSite Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	If p->pSite <> NULL Then p->pSite->lpVtbl->Release(p->pSite)
	p->pSite = pClientSite
	If p->pSite <> NULL Then p->pSite->lpVtbl->AddRef(p->pSite)
	If p->pIPS <> NULL Then p->pIPS->lpVtbl->Release(p->pIPS)
	p->pIPS = NULL
	If p->pSite <> NULL Then
		Dim pIPS As IOleInPlaceSite Ptr = NULL
		If p->pSite->lpVtbl->QueryInterface(p->pSite, @IID_IOleInPlaceSite, @pIPS) = S_OK Then
			p->pIPS = pIPS
		End If
	End If
	Return S_OK
End Function

Function CtrlOle_GetClientSite(ByVal pThis As IOleObject Ptr, ByVal ppClientSite As IOleClientSite Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	*ppClientSite = p->pSite
	If p->pSite <> NULL Then p->pSite->lpVtbl->AddRef(p->pSite)
	Return S_OK
End Function

Function CtrlOle_SetHostNames(ByVal pThis As IOleObject Ptr, ByVal szContainerApp As LPCOLESTR, ByVal szContainerObj As LPCOLESTR) As HRESULT
	Return S_OK
End Function

Function CtrlOle_Close(ByVal pThis As IOleObject Ptr, ByVal dwSaveOption As DWORD) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	Ctrl_Deactivate(p)
	If p->pAdvise <> NULL Then p->pAdvise->lpVtbl->SendOnClose(p->pAdvise)
	Return S_OK
End Function

Function CtrlOle_GetMoniker(ByVal pThis As IOleObject Ptr, ByVal dwAssign As DWORD, ByVal dwWhichMoniker As DWORD, ByVal ppmk As IMoniker Ptr Ptr) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlOle_SetMoniker(ByVal pThis As IOleObject Ptr, ByVal dwWhichMoniker As DWORD, ByVal pmk As IMoniker Ptr) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlOle_InitFromData(ByVal pThis As IOleObject Ptr, ByVal pDataObject As IDataObject Ptr, ByVal fCreation As WINBOOL, ByVal dwReserved As DWORD) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlOle_GetClipboardData(ByVal pThis As IOleObject Ptr, ByVal dwReserved As DWORD, ByVal ppDataObject As IDataObject Ptr Ptr) As HRESULT
	*ppDataObject = NULL
	Return E_NOTIMPL
End Function

Function CtrlOle_DoVerb(ByVal pThis As IOleObject Ptr, ByVal iVerb As Long, ByVal lpmsg As MSG Ptr, ByVal pActiveSite As IOleClientSite Ptr, ByVal lindex As Long, ByVal hwndParent As HWND, ByVal lprcPosRect As LPCRECT) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	If iVerb = OLEIVERB_HIDE Then
		If p->hWndCtrl <> NULL Then ShowWindow(p->hWndCtrl, SW_HIDE)
		Return S_OK
	End If
	Dim hParent As HWND = hwndParent
	If hParent = NULL Then
		If p->pIPS <> NULL Then p->pIPS->lpVtbl->GetWindow(p->pIPS, @hParent)
	End If
	If hParent = NULL Then Return E_FAIL
	' the container asks for IOleInPlaceObject here: without it SetObjectRects is not called when it is resized
	If (p->pIPS <> NULL) AndAlso (Not p->bInPlace) Then
		p->bInPlace = True
		p->pIPS->lpVtbl->OnInPlaceActivate(p->pIPS)
	End If
	If Ctrl_EnsureWindow(p, hParent) = NULL Then Return E_FAIL
	ShowWindow(p->hWndCtrl, SW_SHOWNA)
	If (p->hWndCtrl <> NULL) AndAlso (lprcPosRect <> NULL) Then
		MoveWindow(p->hWndCtrl, lprcPosRect->left, lprcPosRect->top, lprcPosRect->right - lprcPosRect->left, lprcPosRect->bottom - lprcPosRect->top, True)
	End If
	Return S_OK
End Function

Function CtrlOle_EnumVerbs(ByVal pThis As IOleObject Ptr, ByVal ppEnum As IEnumOLEVERB Ptr Ptr) As HRESULT
	*ppEnum = NULL
	Return E_NOTIMPL
End Function

Function CtrlOle_Update(ByVal pThis As IOleObject Ptr) As HRESULT
	Return S_OK
End Function

Function CtrlOle_IsUpToDate(ByVal pThis As IOleObject Ptr) As HRESULT
	Return S_OK
End Function

Function CtrlOle_GetUserClassID(ByVal pThis As IOleObject Ptr, ByVal pClsid As CLSID Ptr) As HRESULT
	*pClsid = CLSID_MffOcX
	Return S_OK
End Function

Function CtrlOle_GetUserType(ByVal pThis As IOleObject Ptr, ByVal dwFormOfType As DWORD, ByVal pszUserType As LPOLESTR Ptr) As HRESULT
	' the caller frees it with CoTaskMemFree
	Dim wName As WString * 16 = "MffOcX Control"
	*pszUserType = CoTaskMemAlloc(SizeOf(wName))
	If (*pszUserType = NULL) Then Return E_OUTOFMEMORY
	memcpy(*pszUserType, @wName, SizeOf(wName))
	Return S_OK
End Function

Function CtrlOle_SetExtent(ByVal pThis As IOleObject Ptr, ByVal dwDrawAspect As DWORD, ByVal psizel As SIZEL Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	If dwDrawAspect <> DVASPECT_CONTENT Then Return DV_E_DVASPECT
	p->extent = *psizel
	Return S_OK
End Function

Function CtrlOle_GetExtent(ByVal pThis As IOleObject Ptr, ByVal dwDrawAspect As DWORD, ByVal psizel As SIZEL Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	If dwDrawAspect <> DVASPECT_CONTENT Then Return DV_E_DVASPECT
	*psizel = p->extent
	Return S_OK
End Function

Function CtrlOle_Advise(ByVal pThis As IOleObject Ptr, ByVal pAdvSink As IAdviseSink Ptr, ByVal pdwConnection As DWORD Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	If p->pAdvise = NULL Then
		Dim hr As HRESULT = CreateOleAdviseHolder(@p->pAdvise)
		If hr <> S_OK Then Return hr
	End If
	Return p->pAdvise->lpVtbl->Advise(p->pAdvise, pAdvSink, pdwConnection)
End Function

Function CtrlOle_Unadvise(ByVal pThis As IOleObject Ptr, ByVal dwConnection As DWORD) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	If p->pAdvise = NULL Then Return OLE_E_NOCONNECTION
	Return p->pAdvise->lpVtbl->Unadvise(p->pAdvise, dwConnection)
End Function

Function CtrlOle_EnumAdvise(ByVal pThis As IOleObject Ptr, ByVal ppenumAdvise As IEnumSTATDATA Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->oleVtbl))
	*ppenumAdvise = NULL
	If p->pAdvise = NULL Then Return S_OK
	Return p->pAdvise->lpVtbl->EnumAdvise(p->pAdvise, ppenumAdvise)
End Function

Function CtrlOle_GetMiscStatus(ByVal pThis As IOleObject Ptr, ByVal dwAspect As DWORD, ByVal pdwStatus As DWORD Ptr) As HRESULT
	*pdwStatus = OLEMISC_RECOMPOSEONRESIZE Or OLEMISC_INSIDEOUT Or OLEMISC_ACTIVATEWHENVISIBLE
	Return S_OK
End Function

Function CtrlOle_SetColorScheme(ByVal pThis As IOleObject Ptr, ByVal pLogpal As LOGPALETTE Ptr) As HRESULT
	Return E_NOTIMPL
End Function

' ============================================================================
' IOleInPlaceObject
' ============================================================================
Function CtrlInPl_QueryInterface(ByVal pThis As IOleInPlaceObject Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->inplVtbl))
	Return Ctrl_QueryInterface(Cast(IDispatch Ptr, p), riid, ppv)
End Function

Function CtrlInPl_AddRef(ByVal pThis As IOleInPlaceObject Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->inplVtbl))
	Return Ctrl_AddRef(Cast(IDispatch Ptr, p))
End Function

Function CtrlInPl_Release(ByVal pThis As IOleInPlaceObject Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->inplVtbl))
	Return Ctrl_Release(Cast(IDispatch Ptr, p))
End Function

Function CtrlInPl_GetWindow(ByVal pThis As IOleInPlaceObject Ptr, ByVal phWnd As HWND Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->inplVtbl))
	*phWnd = p->hWndCtrl
	If p->hWndCtrl = NULL Then Return E_FAIL
	Return S_OK
End Function

Function CtrlInPl_ContextSensitiveHelp(ByVal pThis As IOleInPlaceObject Ptr, ByVal fEnterMode As WINBOOL) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlInPl_InPlaceDeactivate(ByVal pThis As IOleInPlaceObject Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->inplVtbl))
	Ctrl_Deactivate(p)
	Return S_OK
End Function

Function CtrlInPl_UIDeactivate(ByVal pThis As IOleInPlaceObject Ptr) As HRESULT
	Return S_OK
End Function

Function CtrlInPl_SetObjectRects(ByVal pThis As IOleInPlaceObject Ptr, ByVal lprcPosRect As LPCRECT, ByVal lprcClipRect As LPCRECT) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->inplVtbl))
	If (p->hWndCtrl <> NULL) AndAlso (lprcPosRect <> NULL) Then
		MoveWindow(p->hWndCtrl, lprcPosRect->left, lprcPosRect->top, lprcPosRect->right - lprcPosRect->left, lprcPosRect->bottom - lprcPosRect->top, True)
	End If
	Return S_OK
End Function

Function CtrlInPl_ReactivateAndUndo(ByVal pThis As IOleInPlaceObject Ptr) As HRESULT
	Return S_OK
End Function

' ============================================================================
' IViewObject2
' ============================================================================
Function CtrlView_QueryInterface(ByVal pThis As IViewObject2 Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->viewVtbl))
	Return Ctrl_QueryInterface(Cast(IDispatch Ptr, p), riid, ppv)
End Function

Function CtrlView_AddRef(ByVal pThis As IViewObject2 Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->viewVtbl))
	Return Ctrl_AddRef(Cast(IDispatch Ptr, p))
End Function

Function CtrlView_Release(ByVal pThis As IViewObject2 Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->viewVtbl))
	Return Ctrl_Release(Cast(IDispatch Ptr, p))
End Function

Function CtrlView_Draw(ByVal pThis As IViewObject2 Ptr, ByVal dwDrawAspect As DWORD, ByVal lindex As Long, ByVal pvAspect As Any Ptr, ByVal ptd As DVTARGETDEVICE Ptr, ByVal hdcTargetDev As HDC, ByVal hdcDraw As HDC, ByVal lprcBounds As LPCRECTL, ByVal lprcWBounds As LPCRECTL, ByVal pfnContinue As Function(ByVal dwContinue As ULONG_PTR) As WINBOOL, ByVal dwContinue As ULONG_PTR) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->viewVtbl))
	Dim rcB As RECT
	If lprcBounds <> NULL Then
		rcB = *Cast(RECT Ptr, lprcBounds)
	Else
		GetClientRect(p->hWndCtrl, @rcB)
	End If
	FillRect(hdcDraw, @rcB, Cast(HBRUSH, COLOR_WINDOW + 1))
	SetTextColor(hdcDraw, RGB(20, 40, 90))
	SetBkMode(hdcDraw, TRANSPARENT)
	Dim sLine As String = *p->sCaption
	TextOut(hdcDraw, rcB.left + 8, rcB.top + 6, sLine, Len(sLine))
	Dim sVal As String = "Value = " & p->nValue
	TextOut(hdcDraw, rcB.left + 8, rcB.top + 28, sVal, Len(sVal))
	Return S_OK
End Function

Function CtrlView_GetColorSet(ByVal pThis As IViewObject2 Ptr, ByVal dwDrawAspect As DWORD, ByVal lindex As Long, ByVal pvAspect As Any Ptr, ByVal ptd As DVTARGETDEVICE Ptr, ByVal hdcTargetDev As HDC, ByVal ppColorSet As LOGPALETTE Ptr Ptr) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlView_Freeze(ByVal pThis As IViewObject2 Ptr, ByVal dwDrawAspect As DWORD, ByVal lindex As Long, ByVal pvAspect As Any Ptr, ByVal pdwFreeze As DWORD Ptr) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlView_Unfreeze(ByVal pThis As IViewObject2 Ptr, ByVal dwFreeze As DWORD) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlView_SetAdvise(ByVal pThis As IViewObject2 Ptr, ByVal aspects As DWORD, ByVal advf As DWORD, ByVal pAdvSink As IAdviseSink Ptr) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlView_GetAdvise(ByVal pThis As IViewObject2 Ptr, ByVal pAspects As DWORD Ptr, ByVal pAdvf As DWORD Ptr, ByVal ppAdvSink As IAdviseSink Ptr Ptr) As HRESULT
	Return E_NOTIMPL
End Function

Function CtrlView_GetExtent(ByVal pThis As IViewObject2 Ptr, ByVal dwDrawAspect As DWORD, ByVal lindex As Long, ByVal ptd As DVTARGETDEVICE Ptr, ByVal lpsizel As SIZEL Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->viewVtbl))
	If dwDrawAspect <> DVASPECT_CONTENT Then Return DV_E_DVASPECT
	*lpsizel = p->extent
	Return S_OK
End Function

' ============================================================================
' IPersistPropertyBag (the main persistence of a VB6 .frm)
' ============================================================================
Function CtrlPBag_QueryInterface(ByVal pThis As IPersistPropertyBag Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->pbagVtbl))
	Return Ctrl_QueryInterface(Cast(IDispatch Ptr, p), riid, ppv)
End Function

Function CtrlPBag_AddRef(ByVal pThis As IPersistPropertyBag Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->pbagVtbl))
	Return Ctrl_AddRef(Cast(IDispatch Ptr, p))
End Function

Function CtrlPBag_Release(ByVal pThis As IPersistPropertyBag Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->pbagVtbl))
	Return Ctrl_Release(Cast(IDispatch Ptr, p))
End Function

Function CtrlPBag_GetClassID(ByVal pThis As IPersistPropertyBag Ptr, ByVal pClassID As CLSID Ptr) As HRESULT
	*pClassID = CLSID_MffOcX
	Return S_OK
End Function

Function CtrlPBag_InitNew(ByVal pThis As IPersistPropertyBag Ptr) As HRESULT
	Return S_OK
End Function

Function CtrlPBag_Load(ByVal pThis As IPersistPropertyBag Ptr, ByVal pPropBag As IPropertyBag Ptr, ByVal pErrorLog As IErrorLog Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->pbagVtbl))
	Dim v As VARIANT
	VariantInit(@v)
	If pPropBag->lpVtbl->Read(pPropBag, "Caption", @v, pErrorLog) = S_OK Then
		OcXSetWStr(p->sCaption, *Cast(WString Ptr, v.bstrVal))
		VariantClear(@v)
	End If
	VariantInit(@v)
	If pPropBag->lpVtbl->Read(pPropBag, "Value", @v, pErrorLog) = S_OK Then
		Dim tmp As VARIANT
		VariantInit(@tmp)
		VariantChangeType(@tmp, @v, 0, VT_I4)
		p->nValue = tmp.lVal
		VariantClear(@tmp)
		VariantClear(@v)
	End If
	Return S_OK
End Function

Function CtrlPBag_Save(ByVal pThis As IPersistPropertyBag Ptr, ByVal pPropBag As IPropertyBag Ptr, ByVal fClearDirty As WINBOOL, ByVal fSaveAllProperties As WINBOOL) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->pbagVtbl))
	Dim v As VARIANT
	VariantInit(@v)
	v.vt = VT_BSTR
	v.bstrVal = SysAllocString(*p->sCaption)
	pPropBag->lpVtbl->Write(pPropBag, "Caption", @v)
	VariantClear(@v)
	VariantInit(@v)
	v.vt = VT_I4
	v.lVal = p->nValue
	pPropBag->lpVtbl->Write(pPropBag, "Value", @v)
	If fClearDirty <> 0 Then p->bDirty = False
	Return S_OK
End Function

' ============================================================================
' IPersistStreamInit (the other persistence)
' ============================================================================
Function CtrlSInit_QueryInterface(ByVal pThis As IPersistStreamInit Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->sinitVtbl))
	Return Ctrl_QueryInterface(Cast(IDispatch Ptr, p), riid, ppv)
End Function

Function CtrlSInit_AddRef(ByVal pThis As IPersistStreamInit Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->sinitVtbl))
	Return Ctrl_AddRef(Cast(IDispatch Ptr, p))
End Function

Function CtrlSInit_Release(ByVal pThis As IPersistStreamInit Ptr) As ULong
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->sinitVtbl))
	Return Ctrl_Release(Cast(IDispatch Ptr, p))
End Function

Function CtrlSInit_GetClassID(ByVal pThis As IPersistStreamInit Ptr, ByVal pClassID As CLSID Ptr) As HRESULT
	*pClassID = CLSID_MffOcX
	Return S_OK
End Function

Function CtrlSInit_IsDirty(ByVal pThis As IPersistStreamInit Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->sinitVtbl))
	Return IIf(p->bDirty, S_OK, S_FALSE)
End Function

Function CtrlSInit_Load(ByVal pThis As IPersistStreamInit Ptr, ByVal pStm As IStream Ptr) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->sinitVtbl))
	Dim nVer As Long = 0
	Dim cbRead As ULong = 0
	If pStm->lpVtbl->Read(pStm, @nVer, SizeOf(nVer), @cbRead) <> S_OK Then Return E_FAIL
	Dim nLen As Long = 0
	If pStm->lpVtbl->Read(pStm, @nLen, SizeOf(nLen), @cbRead) <> S_OK Then Return E_FAIL
	If (nLen > 0) AndAlso (nLen < 4096) Then
		Dim buf As WString Ptr = CAllocate((nLen + 1) * 2)
		pStm->lpVtbl->Read(pStm, buf, nLen * 2, @cbRead)
		OcXSetWStr(p->sCaption, *buf)
		Deallocate(buf)
	End If
	pStm->lpVtbl->Read(pStm, @p->nValue, SizeOf(p->nValue), @cbRead)
	p->bDirty = False
	Return S_OK
End Function

Function CtrlSInit_Save(ByVal pThis As IPersistStreamInit Ptr, ByVal pStm As IStream Ptr, ByVal fClearDirty As WINBOOL) As HRESULT
	Dim p As CtrlObj Ptr = Cast(CtrlObj Ptr, Cast(UByte Ptr, pThis) - Cast(UInteger, @Cast(CtrlObj Ptr, 0)->sinitVtbl))
	Dim nVer As Long = 1
	Dim cbWritten As ULong = 0
	pStm->lpVtbl->Write(pStm, @nVer, SizeOf(nVer), @cbWritten)
	Dim nLen As Long = Len(*p->sCaption)
	pStm->lpVtbl->Write(pStm, @nLen, SizeOf(nLen), @cbWritten)
	If nLen > 0 Then
		pStm->lpVtbl->Write(pStm, p->sCaption, nLen * 2, @cbWritten)
	End If
	pStm->lpVtbl->Write(pStm, @p->nValue, SizeOf(p->nValue), @cbWritten)
	If fClearDirty <> 0 Then p->bDirty = False
	Return S_OK
End Function

Function CtrlSInit_GetSizeMax(ByVal pThis As IPersistStreamInit Ptr, ByVal pcbSize As ULARGE_INTEGER Ptr) As HRESULT
	pcbSize->QuadPart = 4096
	Return S_OK
End Function

Function CtrlSInit_InitNew(ByVal pThis As IPersistStreamInit Ptr) As HRESULT
	Return S_OK
End Function

' ============================================================================
' IClassFactory
' ============================================================================
Type ClassFactoryObj
	lpVtbl As IClassFactoryVtbl Ptr
	refs As Long
End Type

Function CF_QueryInterface(ByVal pThis As IClassFactory Ptr, ByVal riid As Const IID Const Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
	*ppv = NULL
	If (memcmp(riid, @IID_IUnknown, Len(GUID)) = 0) OrElse (memcmp(riid, @IID_IClassFactory, Len(GUID)) = 0) Then
		Dim f As ClassFactoryObj Ptr = Cast(ClassFactoryObj Ptr, pThis)
		f->refs += 1
		*ppv = pThis
		Return S_OK
	End If
	Return E_NOINTERFACE
End Function

Function CF_AddRef(ByVal pThis As IClassFactory Ptr) As ULong
	Dim f As ClassFactoryObj Ptr = Cast(ClassFactoryObj Ptr, pThis)
	f->refs += 1
	Return f->refs
End Function

Function CF_Release(ByVal pThis As IClassFactory Ptr) As ULong
	Dim f As ClassFactoryObj Ptr = Cast(ClassFactoryObj Ptr, pThis)
	f->refs -= 1
	If f->refs <= 0 Then
		Delete(f)
		Return 0
	End If
	Return f->refs
End Function

Function CF_CreateInstance(ByVal pThis As IClassFactory Ptr, ByVal pUnkOuter As IUnknown Ptr, ByVal riid As Const IID Const Ptr, ByVal ppvObject As Any Ptr Ptr) As HRESULT
	*ppvObject = NULL
	If pUnkOuter <> NULL Then Return CLASS_E_NOAGGREGATION
	Dim p As CtrlObj Ptr = New CtrlObj
	p->lpDisp = @gCtrlVtblDisp
	p->refs = 1
	p->oleVtbl = @gCtrlVtblOle
	p->inplVtbl = @gCtrlVtblInPl
	p->viewVtbl = @gCtrlVtblView
	p->pbagVtbl = @gCtrlVtblPBag
	p->sinitVtbl = @gCtrlVtblSInit
	p->sCaption = NULL
	Dim nCap As Long = MultiByteToWideChar(CP_ACP, 0, StrPtr("MffOcX"), 6, NULL, 0)
	Dim bCap As BSTR = SysAllocStringLen(NULL, nCap)
	MultiByteToWideChar(CP_ACP, 0, StrPtr("MffOcX"), 6, bCap, nCap)
	p->sCaption = Cast(WString Ptr, bCap)
	p->nValue = 0
	p->hLibInst = MffOcX_Module()
	' 140 x 64 pixels, the size of the new window
	Dim hdcScreen As HDC = GetDC(NULL)
	p->extent.cx = MulDiv(140, 2540, GetDeviceCaps(hdcScreen, LOGPIXELSX))
	p->extent.cy = MulDiv(64, 2540, GetDeviceCaps(hdcScreen, LOGPIXELSY))
	ReleaseDC(NULL, hdcScreen)
	gObjectsAlive += 1
	' the reference of the constructor goes away: the caller has the one of QueryInterface
	Dim hr As HRESULT = Ctrl_QueryInterface(Cast(IDispatch Ptr, p), riid, ppvObject)
	Ctrl_Release(Cast(IDispatch Ptr, p))
	Return hr
End Function

Function CF_LockServer(ByVal pThis As IClassFactory Ptr, ByVal fLock As WINBOOL) As HRESULT
	If fLock <> 0 Then gLockCount += 1 Else gLockCount -= 1
	Return S_OK
End Function

Sub MffOcX_InitVtbls()
	gCtrlVtblDisp.QueryInterface = @Ctrl_QueryInterface
	gCtrlVtblDisp.AddRef = @Ctrl_AddRef
	gCtrlVtblDisp.Release = @Ctrl_Release
	gCtrlVtblDisp.GetTypeInfoCount = @Ctrl_GetTypeInfoCount
	gCtrlVtblDisp.GetTypeInfo = @Ctrl_GetTypeInfo
	gCtrlVtblDisp.GetIDsOfNames = @Ctrl_GetIDsOfNames
	gCtrlVtblDisp.Invoke = @Ctrl_Invoke
	gCtrlVtblOle.QueryInterface = @CtrlOle_QueryInterface
	gCtrlVtblOle.AddRef = @CtrlOle_AddRef
	gCtrlVtblOle.Release = @CtrlOle_Release
	gCtrlVtblOle.SetClientSite = @CtrlOle_SetClientSite
	gCtrlVtblOle.GetClientSite = @CtrlOle_GetClientSite
	gCtrlVtblOle.SetHostNames = @CtrlOle_SetHostNames
	gCtrlVtblOle.Close = @CtrlOle_Close
	gCtrlVtblOle.SetMoniker = @CtrlOle_SetMoniker
	gCtrlVtblOle.GetMoniker = @CtrlOle_GetMoniker
	gCtrlVtblOle.InitFromData = @CtrlOle_InitFromData
	gCtrlVtblOle.GetClipboardData = @CtrlOle_GetClipboardData
	gCtrlVtblOle.DoVerb = @CtrlOle_DoVerb
	gCtrlVtblOle.EnumVerbs = @CtrlOle_EnumVerbs
	gCtrlVtblOle.Update = @CtrlOle_Update
	gCtrlVtblOle.IsUpToDate = @CtrlOle_IsUpToDate
	gCtrlVtblOle.GetUserClassID = @CtrlOle_GetUserClassID
	gCtrlVtblOle.GetUserType = @CtrlOle_GetUserType
	gCtrlVtblOle.SetExtent = @CtrlOle_SetExtent
	gCtrlVtblOle.GetExtent = @CtrlOle_GetExtent
	gCtrlVtblOle.Advise = @CtrlOle_Advise
	gCtrlVtblOle.Unadvise = @CtrlOle_Unadvise
	gCtrlVtblOle.EnumAdvise = @CtrlOle_EnumAdvise
	gCtrlVtblOle.GetMiscStatus = @CtrlOle_GetMiscStatus
	gCtrlVtblOle.SetColorScheme = @CtrlOle_SetColorScheme
	gCtrlVtblInPl.QueryInterface = @CtrlInPl_QueryInterface
	gCtrlVtblInPl.AddRef = @CtrlInPl_AddRef
	gCtrlVtblInPl.Release = @CtrlInPl_Release
	gCtrlVtblInPl.GetWindow = @CtrlInPl_GetWindow
	gCtrlVtblInPl.ContextSensitiveHelp = @CtrlInPl_ContextSensitiveHelp
	gCtrlVtblInPl.InPlaceDeactivate = @CtrlInPl_InPlaceDeactivate
	gCtrlVtblInPl.UIDeactivate = @CtrlInPl_UIDeactivate
	gCtrlVtblInPl.SetObjectRects = @CtrlInPl_SetObjectRects
	gCtrlVtblInPl.ReactivateAndUndo = @CtrlInPl_ReactivateAndUndo
	gCtrlVtblView.QueryInterface = @CtrlView_QueryInterface
	gCtrlVtblView.AddRef = @CtrlView_AddRef
	gCtrlVtblView.Release = @CtrlView_Release
	gCtrlVtblView.Draw = @CtrlView_Draw
	gCtrlVtblView.GetColorSet = @CtrlView_GetColorSet
	gCtrlVtblView.Freeze = @CtrlView_Freeze
	gCtrlVtblView.Unfreeze = @CtrlView_Unfreeze
	gCtrlVtblView.SetAdvise = @CtrlView_SetAdvise
	gCtrlVtblView.GetAdvise = @CtrlView_GetAdvise
	gCtrlVtblView.GetExtent = @CtrlView_GetExtent
	gCtrlVtblPBag.QueryInterface = @CtrlPBag_QueryInterface
	gCtrlVtblPBag.AddRef = @CtrlPBag_AddRef
	gCtrlVtblPBag.Release = @CtrlPBag_Release
	gCtrlVtblPBag.GetClassID = @CtrlPBag_GetClassID
	gCtrlVtblPBag.InitNew = @CtrlPBag_InitNew
	gCtrlVtblPBag.Load = @CtrlPBag_Load
	gCtrlVtblPBag.Save = @CtrlPBag_Save
	gCtrlVtblSInit.QueryInterface = @CtrlSInit_QueryInterface
	gCtrlVtblSInit.AddRef = @CtrlSInit_AddRef
	gCtrlVtblSInit.Release = @CtrlSInit_Release
	gCtrlVtblSInit.GetClassID = @CtrlSInit_GetClassID
	gCtrlVtblSInit.IsDirty = @CtrlSInit_IsDirty
	gCtrlVtblSInit.Load = @CtrlSInit_Load
	gCtrlVtblSInit.Save = @CtrlSInit_Save
	gCtrlVtblSInit.GetSizeMax = @CtrlSInit_GetSizeMax
	gCtrlVtblSInit.InitNew = @CtrlSInit_InitNew
	gClassFactoryVtbl.QueryInterface = @CF_QueryInterface
	gClassFactoryVtbl.AddRef = @CF_AddRef
	gClassFactoryVtbl.Release = @CF_Release
	gClassFactoryVtbl.CreateInstance = @CF_CreateInstance
	gClassFactoryVtbl.LockServer = @CF_LockServer
	gVtblInit = 1
End Sub

' ============================================================================
' DLL exports
' ============================================================================
Const SELFREG_E_CLASS As HRESULT = &H80040201
Const SELFREG_E_TYPELIB As HRESULT = &H80040202

Declare Function SHDeleteKeyW Lib "shlwapi" Alias "SHDeleteKeyW" (ByVal hKey As HKEY, ByVal pszSubKey As LPCWSTR) As Long
#inclib "shlwapi"

Function DllGetClassObject stdcall Alias "DllGetClassObject"(ByVal rclsid As Const CLSID Const Ptr, ByVal riid As Const IID Const Ptr, ByVal ppvObject As Any Ptr Ptr) As HRESULT Export
	If gVtblInit = 0 Then MffOcX_InitVtbls()
	If memcmp(rclsid, @CLSID_MffOcX, Len(GUID)) <> 0 Then Return CLASS_E_CLASSNOTAVAILABLE
	Dim f As ClassFactoryObj Ptr = New ClassFactoryObj
	f->lpVtbl = @gClassFactoryVtbl
	f->refs = 1
	Dim hr As HRESULT = CF_QueryInterface(Cast(IClassFactory Ptr, f), riid, ppvObject)
	CF_Release(Cast(IClassFactory Ptr, f))
	Return hr
End Function

Function DllCanUnloadNow stdcall Alias "DllCanUnloadNow"() As HRESULT Export
	If (gLockCount = 0) AndAlso (gObjectsAlive = 0) Then Return S_OK
	Return S_FALSE
End Function

Dim Shared OcX_HKCU_Classes As HKEY = Cast(HKEY, &h80000001)   'HKEY_CURRENT_USER
' Per-user registration: HKCU\Software\Classes (the merged view of COM makes it valid for
' VB6/CoCreateInstance and needs no administrator; a global one is refused without rights)

Function MffOcX_RegWriteSz(ByRef keyPath As String, ByVal valueName As LPCWSTR, ByRef sData As WString) As Boolean
	Dim hKey As HKEY = NULL
	Dim wPath As WString * 1024 = "Software\Classes\" & keyPath
	If RegCreateKeyExW(OcX_HKCU_Classes, wPath, 0, NULL, 0, KEY_WRITE, NULL, @hKey, NULL) <> ERROR_SUCCESS Then Return False
	Dim wData As WString * 1024 = sData
	Dim nBytes As DWORD = (Len(sData) + 1) * 2
	RegSetValueExW(hKey, valueName, 0, REG_SZ, Cast(LPBYTE, @wData), nBytes)
	RegCloseKey(hKey)
	Return True
End Function

Function MffOcX_RegDelTree(ByRef keyPath As String) As Long
	Dim wPath As WString * 1024 = "Software\Classes\" & keyPath
	Return SHDeleteKeyW(OcX_HKCU_Classes, wPath)
End Function

Function DllRegisterServer stdcall Alias "DllRegisterServer"() As HRESULT Export
	Dim nStep As Long = 0
	' regsvr32 loads this OCX into its own process: the full path comes from the module handle
	nStep = 1
	Dim selfPath As WString * 1024 = ""
	Dim hSelf As HMODULE = MffOcX_Module()
	If hSelf <> NULL Then
		nStep = 2
		GetModuleFileNameW(hSelf, @selfPath, 1024)
	Else
		nStep = 3
		GetModuleFileNameW(NULL, @selfPath, 1024)
	End If
	nStep = 4
	nStep = 5
	Dim clsKey As String = "CLSID\" & CLSID_MffOcX_Text
	nStep = 6
	Dim bOK As Boolean = True
	nStep = 7
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey, NULL, "MffOcX Control")
	nStep = 8
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey & "\InprocServer32", NULL, selfPath)
	nStep = 9
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey & "\InprocServer32", "ThreadingModel", "Apartment")
	nStep = 10
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey & "\ProgID", NULL, PROGID_MffOcX)
	nStep = 11
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey & "\VersionIndependentProgID", NULL, VERPROGID_MffOcX)
	nStep = 12
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey & "\Control", NULL, "")
	nStep = 13
	bOK = bOK AndAlso MffOcX_RegWriteSz(clsKey & "\Insertable", NULL, "")
	nStep = 14
	bOK = bOK AndAlso MffOcX_RegWriteSz(PROGID_MffOcX, NULL, "MffOcX Control")
	nStep = 15
	bOK = bOK AndAlso MffOcX_RegWriteSz(PROGID_MffOcX & "\CLSID", NULL, CLSID_MffOcX_Text)
	nStep = 16
	bOK = bOK AndAlso MffOcX_RegWriteSz(VERPROGID_MffOcX, NULL, "MffOcX Control")
	nStep = 17
	bOK = bOK AndAlso MffOcX_RegWriteSz(VERPROGID_MffOcX & "\CurVer", NULL, PROGID_MffOcX)
	nStep = 18
	If bOK Then Return S_OK
	' Not everything succeeded: the number of the last step is in the low word (for diagnostics)
	Return &hE0000000 Or (nStep And &hFFFF)
End Function

Function DllUnregisterServer stdcall Alias "DllUnregisterServer"() As HRESULT Export
	MffOcX_RegDelTree("CLSID\" & CLSID_MffOcX_Text)
	MffOcX_RegDelTree(PROGID_MffOcX)
	MffOcX_RegDelTree(VERPROGID_MffOcX)
	Return S_OK
End Function
