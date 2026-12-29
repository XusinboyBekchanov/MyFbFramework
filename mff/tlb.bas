'################################################################################
'# tlb.bas - implementation of the type library introspection module (tlb.bi)   #
'#  This file is part of MyFBFramework, Windows only.                           #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                     #
'# built on windows.bi + com.bi only.                                           # 
'# NOTE: never compile/include this file on its own - tlb.bi includes it at its #
'# tail (the declarations must exist first), exactly like the com.bi companion  #
'# files are consumed.                                                          # 
'################################################################################

' Install the correct-binding hook of com.bi: from here on ComObject.On
' resolves event names through the typelib's default source interface first
' (the function is declared in tlb.bi, so taking its address here is legal
' even though the body sits further down)
ComTlbFindEventHook = @ComFindEventByName

' HKCR defined by hand (com.bi does the same for HKCU; the macro in windows.bi
' does not expand reliably inside module code). HKEY_CLASSES_ROOT = 0x80000000.
Dim Shared TlbHKCR As HKEY = Cast(HKEY, &h80000000)

' ==================== String / GUID helpers ====================

Private Function TlbBstrToStr(ByVal bs As BSTR) As String
	If (bs = NULL) Then Return ""
	Dim nLen As Long = Cast(Long, SysStringLen(bs))
	If (nLen <= 0) Then Return ""
	Dim txt As String = Space(nLen)
	If (WideCharToMultiByte(CP_ACP, 0, Cast(WString Ptr, bs), nLen, StrPtr(txt), nLen, NULL, NULL) <= 0) Then Return ""
	Return txt
End Function

Private Function TlbStrToBstr(ByRef s As String) As BSTR
	Return ComImpl.ComToBstr(s)
End Function

Private Function TlbGuidToStr(ByRef g As GUID) As String
	Dim wbuf As WString * 64 = ""
	If (StringFromGUID2(@g, Cast(LPOLESTR, @wbuf), 64) > 0) Then Return wbuf
	Return ""
End Function

Private Function TlbStrToGuid(ByRef s As String, ByRef g As GUID) As Boolean
	g = TlbNullGuid()
	Dim nLen As Long = Len(s)
	If (nLen = 0) OrElse (nLen > 80) Then Return False
	Dim wbuf As WString * 81 = s
	If (CLSIDFromString(wbuf, @g) <> S_OK) Then
		g = TlbNullGuid()
		Return False
	End If
	Return True
End Function

Private Function TlbGuidEq(ByVal a As Const GUID Ptr, ByVal b As Const GUID Ptr) As Boolean
	If (a = NULL) OrElse (b = NULL) Then Return False
	Return (a->Data1 = b->Data1) AndAlso (a->Data2 = b->Data2) AndAlso (a->Data3 = b->Data3) AndAlso (a->Data4(0) = b->Data4(0)) AndAlso (a->Data4(1) = b->Data4(1)) AndAlso (a->Data4(2) = b->Data4(2)) AndAlso (a->Data4(3) = b->Data4(3)) AndAlso (a->Data4(4) = b->Data4(4)) AndAlso (a->Data4(5) = b->Data4(5)) AndAlso (a->Data4(6) = b->Data4(6)) AndAlso (a->Data4(7) = b->Data4(7))
End Function

Private Function TlbNullGuid() As GUID
	Dim g As GUID = (0, 0, 0, {0, 0, 0, 0, 0, 0, 0, 0})
	Return g
End Function

Private Function TlbSplitComma(ByRef s As String, arr() As String, ByVal sep As String) As Long
	If (Len(sep) = 0) Then sep = ","
	Dim nCount As Long = 0
	Dim nPos As Long = 1
	Dim nLen As Long = Len(s)
	While (nPos <= nLen)
		Dim nComma As Long = InStr(nPos, s, sep)
		If (nComma = 0) Then nComma = nLen + 1
		Dim part As String = Mid(s, nPos, nComma - nPos)
		part = Trim(part)
		If (Len(part) > 0) Then
			Redim Preserve arr(0 To nCount)
			arr(nCount) = part
			nCount += 1
		End If
		nPos = nComma + 1
	Wend
	Return nCount
End Function

' ==================== ComEventArgs ====================

Private Function ComEventArgs.Count() As Long
	Return nargs
End Function

Private Function ComEventArgs.At(ByVal i As Long) As ComVal
	Dim cv As ComVal
	If (args <> NULL) AndAlso (i >= 0) AndAlso (i < nargs) Then
		cv = ComVal(args[i])
	End If
	Return cv
End Function

Private Sub ComEventArgs.SetResultLng(ByVal v As Long)
	If (pResult = NULL) Then Exit Sub
	VariantClear(pResult)
	pResult->vt = VT_I4
	pResult->lVal = v
End Sub

Private Sub ComEventArgs.SetResultDbl(ByVal v As Double)
	If (pResult = NULL) Then Exit Sub
	VariantClear(pResult)
	pResult->vt = VT_R8
	pResult->dblVal = v
End Sub

Private Sub ComEventArgs.SetResultBool(ByVal v As Boolean)
	If (pResult = NULL) Then Exit Sub
	VariantClear(pResult)
	pResult->vt = VT_BOOL
	pResult->boolVal = IIf(v, -1, 0)
End Sub

Private Sub ComEventArgs.SetResultStr(ByRef v As String)
	If (pResult = NULL) Then Exit Sub
	VariantClear(pResult)
	pResult->vt = VT_BSTR
	pResult->bstrVal = TlbStrToBstr(v)
End Sub

' ---- typed argument access (VB6 event handler semantics) ----

' Argument i as a plain (non-ByRef) VARIANT view: scalars are copied, strings,
' objects and variants are borrowed from the control and stay valid until the
' event handler returns (so the view needs no VariantClear)
Private Function TlbArgView(args As VARIANT Ptr Ptr, ByVal i As Long, ByRef outVar As VARIANT) As Boolean
	If (args = NULL) Then Return False
	Dim argVar As VARIANT Ptr = args[i]
	If (argVar = NULL) Then Return False
	VariantInit(@outVar)
	If ((argVar->vt And VT_BYREF) = 0) Then
		outVar = *argVar
		Return True
	End If
	Select Case As Const (argVar->vt And VT_TYPEMASK)
	Case VT_I1
		outVar.vt = VT_I1 : outVar.cVal = *argVar->pcVal
	Case VT_UI1
		outVar.vt = VT_UI1 : outVar.bVal = *argVar->pbVal
	Case VT_I2
		outVar.vt = VT_I2 : outVar.iVal = *argVar->piVal
	Case VT_UI2
		outVar.vt = VT_UI2 : outVar.uiVal = *argVar->puiVal
	Case VT_I4, VT_INT, VT_UINT
		outVar.vt = VT_I4 : outVar.lVal = *argVar->plVal
	Case VT_UI4
		outVar.vt = VT_UI4 : outVar.ulVal = *argVar->pulVal
	Case VT_R4
		outVar.vt = VT_R4 : outVar.fltVal = *argVar->pfltVal
	Case VT_R8
		outVar.vt = VT_R8 : outVar.dblVal = *argVar->pdblVal
	Case VT_BOOL
		outVar.vt = VT_BOOL : outVar.boolVal = *argVar->pboolVal
	Case VT_ERROR
		outVar.vt = VT_ERROR : outVar.scode = *argVar->pscode
	Case VT_CY
		outVar.vt = VT_CY : outVar.cyVal = *argVar->pcyVal
	Case VT_DATE
		outVar.vt = VT_DATE : outVar.date = *argVar->pdate
	Case VT_BSTR
		outVar.vt = VT_BSTR : outVar.bstrVal = *argVar->pbstrVal
	Case VT_DISPATCH
		outVar.vt = VT_DISPATCH : outVar.pdispVal = *argVar->ppdispVal
	Case VT_UNKNOWN
		outVar.vt = VT_UNKNOWN : outVar.punkVal = *argVar->ppunkVal
	Case VT_VARIANT
		outVar = *argVar->pvarVal
	Case Else
		Return False
	End Select
	Return True
End Function

' Argument i converted to a scalar VARIANT of type wantVt (no allocation for
' numeric types); False when missing or not convertible
Private Function TlbArgScalar(args As VARIANT Ptr Ptr, ByVal i As Long, ByVal wantVt As Integer, ByRef outVar As VARIANT) As Boolean
	Dim viewVar As VARIANT
	If Not TlbArgView(args, i, viewVar) Then Return False
	Return (VariantChangeType(@outVar, @viewVar, 0, wantVt) = S_OK)
End Function

' The VARIANT of argument i when it is a ByRef ([in, out]) one, NULL otherwise
Private Function TlbArgRef(args As VARIANT Ptr Ptr, ByVal nargs As Long, ByVal i As Long) As VARIANT Ptr
	If (args = NULL) OrElse (i < 0) OrElse (i >= nargs) Then Return NULL
	Dim argVar As VARIANT Ptr = args[i]
	If (argVar = NULL) Then Return NULL
	If ((argVar->vt And VT_BYREF) = 0) Then Return NULL
	Return argVar
End Function

' Stores a scalar VARIANT through a ByRef argument (converted to its type)
Private Function TlbArgStoreScalar(ByVal argVar As VARIANT Ptr, ByRef newVal As VARIANT) As Boolean
	Dim baseVt As Integer = (argVar->vt And VT_TYPEMASK)
	If (baseVt = VT_VARIANT) Then Return (VariantCopy(argVar->pvarVal, @newVal) = S_OK)
	Dim coerced As VARIANT
	If (VariantChangeType(@coerced, @newVal, 0, baseVt) <> S_OK) Then Return False
	Select Case As Const baseVt
	Case VT_I1
		*argVar->pcVal = coerced.cVal
	Case VT_UI1
		*argVar->pbVal = coerced.bVal
	Case VT_I2
		*argVar->piVal = coerced.iVal
	Case VT_UI2
		*argVar->puiVal = coerced.uiVal
	Case VT_I4, VT_INT, VT_UINT
		*argVar->plVal = coerced.lVal
	Case VT_UI4
		*argVar->pulVal = coerced.ulVal
	Case VT_R4
		*argVar->pfltVal = coerced.fltVal
	Case VT_R8
		*argVar->pdblVal = coerced.dblVal
	Case VT_BOOL
		*argVar->pboolVal = coerced.boolVal
	Case Else
		Return False
	End Select
	Return True
End Function

Private Function ComEventArgs.IsByRef(ByVal i As Long) As Boolean
	Return (TlbArgRef(args, nargs, i) <> NULL)
End Function

Private Function ComEventArgs.ReadLng(ByVal i As Long) As Long
	Dim numVar As VARIANT
	If TlbArgScalar(args, i, VT_I4, numVar) Then ReadLng = numVar.lVal
End Function

Private Function ComEventArgs.ReadInt(ByVal i As Long) As Integer
	Dim numVar As VARIANT
	If TlbArgScalar(args, i, VT_I2, numVar) Then ReadInt = numVar.iVal
End Function

Private Function ComEventArgs.ReadBool(ByVal i As Long) As Boolean
	Dim numVar As VARIANT
	If TlbArgScalar(args, i, VT_BOOL, numVar) Then ReadBool = (numVar.boolVal <> 0)
End Function

Private Function ComEventArgs.ReadDbl(ByVal i As Long) As Double
	Dim numVar As VARIANT
	If TlbArgScalar(args, i, VT_R8, numVar) Then ReadDbl = numVar.dblVal
End Function

Private Function ComEventArgs.ReadStr(ByVal i As Long) As String
	Dim txtVar As VARIANT
	If TlbArgScalar(args, i, VT_BSTR, txtVar) Then
		ReadStr = TlbBstrToStr(txtVar.bstrVal)
		VariantClear(@txtVar)
	End If
End Function

' The argument as a ComVal view (borrowed: use it before the handler returns)
Private Function ComEventArgs.ReadVal(ByVal i As Long) As ComVal
	Dim viewVar As VARIANT
	If TlbArgView(args, i, viewVar) Then ReadVal = ComVal(@viewVar)
End Function

Private Function ComEventArgs.WriteLng(ByVal i As Long, ByVal v As Long) As Boolean
	Dim argVar As VARIANT Ptr = TlbArgRef(args, nargs, i)
	If (argVar = NULL) Then Exit Function
	Dim newVal As VARIANT
	newVal.vt = VT_I4 : newVal.lVal = v
	WriteLng = TlbArgStoreScalar(argVar, newVal)
End Function

Private Function ComEventArgs.WriteInt(ByVal i As Long, ByVal v As Integer) As Boolean
	Dim argVar As VARIANT Ptr = TlbArgRef(args, nargs, i)
	If (argVar = NULL) Then Exit Function
	Dim newVal As VARIANT
	newVal.vt = VT_I2 : newVal.iVal = v
	WriteInt = TlbArgStoreScalar(argVar, newVal)
End Function

Private Function ComEventArgs.WriteBool(ByVal i As Long, ByVal v As Boolean) As Boolean
	Dim argVar As VARIANT Ptr = TlbArgRef(args, nargs, i)
	If (argVar = NULL) Then Exit Function
	Dim newVal As VARIANT
	newVal.vt = VT_BOOL : newVal.boolVal = IIf(v, -1, 0)
	WriteBool = TlbArgStoreScalar(argVar, newVal)
End Function

Private Function ComEventArgs.WriteDbl(ByVal i As Long, ByVal v As Double) As Boolean
	Dim argVar As VARIANT Ptr = TlbArgRef(args, nargs, i)
	If (argVar = NULL) Then Exit Function
	Dim newVal As VARIANT
	newVal.vt = VT_R8 : newVal.dblVal = v
	WriteDbl = TlbArgStoreScalar(argVar, newVal)
End Function

Private Function ComEventArgs.WriteStr(ByVal i As Long, ByRef v As String) As Boolean
	Dim argVar As VARIANT Ptr = TlbArgRef(args, nargs, i)
	If (argVar = NULL) Then Exit Function
	Select Case As Const (argVar->vt And VT_TYPEMASK)
	Case VT_VARIANT
		Dim txtVar As VARIANT
		txtVar.vt = VT_BSTR : txtVar.bstrVal = TlbStrToBstr(v)
		WriteStr = (VariantCopy(argVar->pvarVal, @txtVar) = S_OK)
		VariantClear(@txtVar)
	Case VT_BSTR
		'the control owns the old string: release it before handing over the new one
		If (*argVar->pbstrVal <> NULL) Then SysFreeString(*argVar->pbstrVal)
		*argVar->pbstrVal = TlbStrToBstr(v)
		WriteStr = True
	End Select
End Function

' ==================== ComTypeLib: load / close ====================

Private Function ComTypeLib.LoadFromFile(ByRef tlbPath As String) As Boolean
	CloseLib()
	If (Len(tlbPath) = 0) Then Return False
	Dim wbuf As WString * 1024 = tlbPath
	If (LoadTypeLibEx(wbuf, REGKIND_NONE, @plib) <> S_OK) OrElse (plib = NULL) Then
		plib = NULL
		Return False
	End If
	Return True
End Function

Private Function ComTypeLib.LoadFromReg(ByRef libIdStr As String, ByVal verMajor As Long, ByVal verMinor As Long) As Boolean
	CloseLib()
	Dim g As GUID
	If (TlbStrToGuid(libIdStr, g) = False) Then Return False
	If (verMajor < 0) OrElse (verMajor > 65535) OrElse (verMinor < 0) OrElse (verMinor > 65535) Then Return False
	If (LoadRegTypeLib(@g, Cast(WORD, verMajor), Cast(WORD, verMinor), GetUserDefaultLCID(), @plib) <> S_OK) OrElse (plib = NULL) Then
		plib = NULL
		Return False
	End If
	Return True
End Function

Private Function ComTypeLib.QueryPath(ByRef libIdStr As String, ByVal verMajor As Long, ByVal verMinor As Long) As String
	Dim g As GUID
	If (TlbStrToGuid(libIdStr, g) = False) Then Return ""
	If (verMajor < 0) OrElse (verMajor > 65535) OrElse (verMinor < 0) OrElse (verMinor > 65535) Then Return ""
	Dim bstrPath As BSTR = NULL
	If (QueryPathOfRegTypeLib(@g, Cast(USHORT, verMajor), Cast(USHORT, verMinor), GetUserDefaultLCID(), @bstrPath) <> S_OK) Then Return ""
	Dim s As String = TlbBstrToStr(bstrPath)
	SysFreeString(bstrPath)
	Return s
End Function

Private Sub ComTypeLib.CloseLib()
	If (plib <> NULL) Then
		plib->lpVtbl->Release(plib)
		plib = NULL
	End If
End Sub

Private Destructor ComTypeLib
	CloseLib()
End Destructor

Private Property ComTypeLib.LibHandle As ITypeLib Ptr
	Return plib
End Property

' ==================== ComTypeLib: type enumeration ====================

Private Function ComTypeLib.Loaded() As Boolean
	Return (plib <> NULL)
End Function

Private Function ComTypeLib.Count() As Long
	If (plib = NULL) Then Return 0
	Return Cast(Long, plib->lpVtbl->GetTypeInfoCount(plib))
End Function

Private Function ComTypeLib.TypeName(ByVal typeIdx As Long) As String
	If (plib = NULL) Then Return ""
	If (typeIdx < 0) OrElse (typeIdx >= Count()) Then Return ""
	Dim bstrName As BSTR = NULL
	If (plib->lpVtbl->GetDocumentation(plib, Cast(INT_, typeIdx), @bstrName, NULL, NULL, NULL) <> S_OK) Then Return ""
	Dim s As String = TlbBstrToStr(bstrName)
	SysFreeString(bstrName)
	Return s
End Function

Private Function ComTypeLib.TypeKind(ByVal typeIdx As Long) As Long
	If (plib = NULL) Then Return -1
	If (typeIdx < 0) OrElse (typeIdx >= Count()) Then Return -1
	Dim kindValue As Long = TKIND_ENUM
	If (plib->lpVtbl->GetTypeInfoType(plib, Cast(UINT, typeIdx), @kindValue) <> S_OK) Then Return -1
	Return kindValue
End Function

Private Function ComTypeLib.TypeGuid(ByVal typeIdx As Long) As String
	If (plib = NULL) Then Return ""
	If (typeIdx < 0) OrElse (typeIdx >= Count()) Then Return ""
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, typeIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return ""
	Dim pAttr As TYPEATTR Ptr = NULL
	Dim s As String = ""
	If (pInfo->lpVtbl->GetTypeAttr(pInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
		s = TlbGuidToStr(pAttr->guid)
		pInfo->lpVtbl->ReleaseTypeAttr(pInfo, pAttr)
	End If
	pInfo->lpVtbl->Release(pInfo)
	Return s
End Function

Private Function ComTypeLib.LibGuid() As String
	If (plib = NULL) Then Return ""
	Dim pAttr As TLIBATTR Ptr = NULL
	If (plib->lpVtbl->GetLibAttr(plib, @pAttr) <> S_OK) OrElse (pAttr = NULL) Then Return ""
	Dim s As String = TlbGuidToStr(pAttr->guid)
	plib->lpVtbl->ReleaseTLibAttr(plib, pAttr)
	Return s
End Function

Private Function ComTypeLib.LibVersion(ByRef verMajor As Long, ByRef verMinor As Long) As Boolean
	verMajor = 0
	verMinor = 0
	If (plib = NULL) Then Return False
	Dim pAttr As TLIBATTR Ptr = NULL
	If (plib->lpVtbl->GetLibAttr(plib, @pAttr) <> S_OK) OrElse (pAttr = NULL) Then Return False
	verMajor = pAttr->wMajorVerNum
	verMinor = pAttr->wMinorVerNum
	plib->lpVtbl->ReleaseTLibAttr(plib, pAttr)
	Return True
End Function

' ==================== ComTypeLib: coclass navigation ====================

Private Function ComTypeLib.FirstCoclassIndex() As Long
	Dim nCount As Long = Count()
	For i As Long = 0 To nCount - 1
		If (TypeKind(i) = TKIND_COCLASS) Then Return i
	Next
	Return -1
End Function

' Find the impltype index of a coclass by its flags; wantSource selects the
' event (source) interface, False selects the incoming interface
Private Function TlbFindImplFlags(ByVal pCoc As ITypeInfo Ptr, ByVal wantSource As Boolean) As Long
	If (pCoc = NULL) Then Return -1
	Dim pAttr As TYPEATTR Ptr = NULL
	If (pCoc->lpVtbl->GetTypeAttr(pCoc, @pAttr) <> S_OK) OrElse (pAttr = NULL) Then Return -1
	Dim nRes As Long = -1
	For j As Integer = 0 To CInt(pAttr->cImplTypes) - 1
		Dim implFlags As INT_ = 0
		If (pCoc->lpVtbl->GetImplTypeFlags(pCoc, Cast(UINT, j), @implFlags) = S_OK) Then
			Dim isDefault As Boolean = ((implFlags And IMPLTYPEFLAG_FDEFAULT) <> 0)
			Dim isSource As Boolean = ((implFlags And IMPLTYPEFLAG_FSOURCE) <> 0)
			Dim isRestricted As Boolean = ((implFlags And IMPLTYPEFLAG_FRESTRICTED) <> 0)
			If isDefault AndAlso (isSource = wantSource) AndAlso (Not isRestricted) Then
				nRes = j
				Exit For
			End If
		End If
	Next
	pCoc->lpVtbl->ReleaseTypeAttr(pCoc, pAttr)
	Return nRes
End Function

' Resolve an impltype of a coclass into the ITypeInfo it refers to (AddRef'ed
' result, the caller must Release it; NULL on failure)
Private Function TlbResolveImpl(ByVal pCoc As ITypeInfo Ptr, ByVal implIdx As Long) As ITypeInfo Ptr
	If (pCoc = NULL) OrElse (implIdx < 0) Then Return NULL
	Dim hrefType As HREFTYPE = 0
	If (pCoc->lpVtbl->GetRefTypeOfImplType(pCoc, Cast(UINT, implIdx), @hrefType) <> S_OK) Then Return NULL
	Dim pRef As ITypeInfo Ptr = NULL
	If (pCoc->lpVtbl->GetRefTypeInfo(pCoc, hrefType, @pRef) <> S_OK) Then Return NULL
	Return pRef
End Function

Private Function ComTypeLib.DefaultInterfaceIndex(ByVal coclassIdx As Long) As Long
	If (plib = NULL) Then Return -1
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, coclassIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return -1
	Dim nRes As Long = TlbFindImplFlags(pInfo, False)
	pInfo->lpVtbl->Release(pInfo)
	Return nRes
End Function

Private Function ComTypeLib.DefaultSourceIndex(ByVal coclassIdx As Long) As Long
	If (plib = NULL) Then Return -1
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, coclassIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return -1
	Dim nRes As Long = TlbFindImplFlags(pInfo, True)
	pInfo->lpVtbl->Release(pInfo)
	Return nRes
End Function

Private Function ComTypeLib.ImplTypeGuid(ByVal coclassIdx As Long, ByVal implIdx As Long) As String
	If (plib = NULL) Then Return ""
	Dim pCoc As ITypeInfo Ptr = NULL
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, coclassIdx), @pCoc) <> S_OK) OrElse (pCoc = NULL) Then Return ""
	Dim pRef As ITypeInfo Ptr = TlbResolveImpl(pCoc, implIdx)
	pCoc->lpVtbl->Release(pCoc)
	If (pRef = NULL) Then Return ""
	Dim pAttr As TYPEATTR Ptr = NULL
	Dim s As String = ""
	If (pRef->lpVtbl->GetTypeAttr(pRef, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
		s = TlbGuidToStr(pAttr->guid)
		pRef->lpVtbl->ReleaseTypeAttr(pRef, pAttr)
	End If
	pRef->lpVtbl->Release(pRef)
	Return s
End Function

' ==================== ComTypeLib: member enumeration ====================
' Members of a type live in one index space: [0 .. cFuncs-1] = functions /
' methods / properties (FUNCDESC), [cFuncs .. cFuncs+cVars-1] = constants and
' fields (VARDESC)

Private Function ComTypeLib.MemberCount(ByVal typeIdx As Long) As Long
	If (plib = NULL) Then Return 0
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, typeIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return 0
	Dim pAttr As TYPEATTR Ptr = NULL
	Dim nRes As Long = 0
	If (pInfo->lpVtbl->GetTypeAttr(pInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
		nRes = CInt(pAttr->cFuncs) + CInt(pAttr->cVars)
		pInfo->lpVtbl->ReleaseTypeAttr(pInfo, pAttr)
	End If
	pInfo->lpVtbl->Release(pInfo)
	Return nRes
End Function

Private Function TlbMemberInfo(ByVal pInfo As ITypeInfo Ptr, ByVal memberIdx As Long, ByRef outMemId As Long, ByRef outInvKind As Long, ByRef outParamCount As Long, ByRef outName As String) As Boolean
	outMemId = 0
	outInvKind = 0
	outParamCount = 0
	outName = ""
	If (pInfo = NULL) Then Return False
	Dim pAttr As TYPEATTR Ptr = NULL
	If (pInfo->lpVtbl->GetTypeAttr(pInfo, @pAttr) <> S_OK) OrElse (pAttr = NULL) Then Return False
	Dim nFuncs As Long = CInt(pAttr->cFuncs)
	Dim isFunc As Boolean = (memberIdx < nFuncs)
	If (memberIdx < 0) OrElse (memberIdx >= nFuncs + CInt(pAttr->cVars)) Then
		pInfo->lpVtbl->ReleaseTypeAttr(pInfo, pAttr)
		Return False
	End If
	Dim nOK As Boolean = False
	If isFunc Then
		Dim pFunc As FUNCDESC Ptr = NULL
		If (pInfo->lpVtbl->GetFuncDesc(pInfo, Cast(UINT, memberIdx), @pFunc) = S_OK) AndAlso (pFunc <> NULL) Then
			outMemId = pFunc->memid
			outInvKind = pFunc->invkind
			outParamCount = pFunc->cParams
			nOK = True
			pInfo->lpVtbl->ReleaseFuncDesc(pInfo, pFunc)
		End If
	Else
		Dim pVar As VARDESC Ptr = NULL
		If (pInfo->lpVtbl->GetVarDesc(pInfo, Cast(UINT, memberIdx - nFuncs), @pVar) = S_OK) AndAlso (pVar <> NULL) Then
			outMemId = pVar->memid
			outInvKind = 0
			outParamCount = 0
			nOK = True
			pInfo->lpVtbl->ReleaseVarDesc(pInfo, pVar)
		End If
	End If
	pInfo->lpVtbl->ReleaseTypeAttr(pInfo, pAttr)
	If (nOK = False) Then Return False
	Dim bstrName As BSTR = NULL
	Dim nNames As UINT = 0
	If (pInfo->lpVtbl->GetNames(pInfo, outMemId, @bstrName, 1, @nNames) = S_OK) AndAlso (nNames > 0) Then
		outName = TlbBstrToStr(bstrName)
		SysFreeString(bstrName)
	End If
	Return True
End Function

Private Function ComTypeLib.MemberName(ByVal typeIdx As Long, ByVal memberIdx As Long) As String
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib = NULL) Then Return ""
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, typeIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return ""
	Dim memId As Long, invKind As Long, paramCount As Long
	Dim sName As String
	Dim nOK As Boolean = TlbMemberInfo(pInfo, memberIdx, memId, invKind, paramCount, sName)
	pInfo->lpVtbl->Release(pInfo)
	If (nOK = False) Then Return ""
	Return sName
End Function

Private Function ComTypeLib.MemberDispid(ByVal typeIdx As Long, ByVal memberIdx As Long) As Long
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib = NULL) Then Return 0
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, typeIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return 0
	Dim memId As Long, invKind As Long, paramCount As Long
	Dim sName As String
	Dim nOK As Boolean = TlbMemberInfo(pInfo, memberIdx, memId, invKind, paramCount, sName)
	pInfo->lpVtbl->Release(pInfo)
	If (nOK = False) Then Return 0
	Return memId
End Function

Private Function ComTypeLib.MemberInvKind(ByVal typeIdx As Long, ByVal memberIdx As Long) As Long
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib = NULL) Then Return 0
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, typeIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return 0
	Dim memId As Long, invKind As Long, paramCount As Long
	Dim sName As String
	Dim nOK As Boolean = TlbMemberInfo(pInfo, memberIdx, memId, invKind, paramCount, sName)
	pInfo->lpVtbl->Release(pInfo)
	If (nOK = False) Then Return 0
	Return invKind
End Function

Private Function ComTypeLib.MemberParamCount(ByVal typeIdx As Long, ByVal memberIdx As Long) As Long
	Dim pInfo As ITypeInfo Ptr = NULL
	If (plib = NULL) Then Return 0
	If (plib->lpVtbl->GetTypeInfo(plib, Cast(UINT, typeIdx), @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return 0
	Dim memId As Long, invKind As Long, paramCount As Long
	Dim sName As String
	Dim nOK As Boolean = TlbMemberInfo(pInfo, memberIdx, memId, invKind, paramCount, sName)
	pInfo->lpVtbl->Release(pInfo)
	If (nOK = False) Then Return 0
	Return paramCount
End Function

' ==================== live-object event resolution ====================
' The default source (event) interface of the object's coclass is resolved by
' walking the type library:
'   1. object -> GetTypeInfo(0) -> containing typelib
'   2. find the coclass that owns the object's default interface
'      (its default *non-source* impltype must match the interface GUID)
'   3. resolve the coclass's default *source* impltype -> the event interface
' When the typelib offers no match the first coclass with a default source
' interface is used (single-coclass automation libraries).

' Find the coclass ITypeInfo that owns the default interface pOwn (AddRef'ed,
' caller Releases; NULL on failure). pLib is NOT released here.
Private Function TlbCoclassOfInterface(ByVal pLib As ITypeLib Ptr, ByVal ownGuid As GUID Ptr, ByVal ownIndex As UINT) As ITypeInfo Ptr
	Dim nCount As Long = Cast(Long, pLib->lpVtbl->GetTypeInfoCount(pLib))
	Dim pFirstSource As ITypeInfo Ptr = NULL
	For i As Long = 0 To nCount - 1
		Dim kindValue As Long = TKIND_ENUM
		If (pLib->lpVtbl->GetTypeInfoType(pLib, Cast(UINT, i), @kindValue) <> S_OK) Then Continue For
		If (kindValue <> TKIND_COCLASS) Then Continue For
		Dim pCoc As ITypeInfo Ptr = NULL
		If (pLib->lpVtbl->GetTypeInfo(pLib, Cast(UINT, i), @pCoc) <> S_OK) OrElse (pCoc = NULL) Then Continue For
		Dim nDefault As Long = TlbFindImplFlags(pCoc, False)
		If (nDefault >= 0) Then
			Dim pDef As ITypeInfo Ptr = TlbResolveImpl(pCoc, nDefault)
			If (pDef <> NULL) Then
				Dim pAttr As TYPEATTR Ptr = NULL
				If (pDef->lpVtbl->GetTypeAttr(pDef, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
					If TlbGuidEq(@pAttr->guid, ownGuid) Then
						pDef->lpVtbl->ReleaseTypeAttr(pDef, pAttr)
						pDef->lpVtbl->Release(pDef)
						If (pFirstSource <> NULL) Then pFirstSource->lpVtbl->Release(pFirstSource)
						Return pCoc      ' matched: return the AddRef'ed coclass
					End If
					pDef->lpVtbl->ReleaseTypeAttr(pDef, pAttr)
				End If
				pDef->lpVtbl->Release(pDef)
			End If
		End If
		If (pFirstSource = NULL) Then
			If (TlbFindImplFlags(pCoc, True) >= 0) Then
				pFirstSource = pCoc      ' remember the first usable coclass (still AddRef'ed)
				Continue For
			End If
		End If
		pCoc->lpVtbl->Release(pCoc)
	Next
	Return pFirstSource
End Function

' Resolve the default source (event) interface of a live object (AddRef'ed,
' caller Releases; NULL on failure, srcIid receives the interface GUID)
Private Function TlbSourceInfoOf(ByVal disp As IDispatch Ptr, ByRef srcIid As GUID) As ITypeInfo Ptr
	srcIid = TlbNullGuid()
	If (disp = NULL) Then Return NULL
	Dim pInfo As ITypeInfo Ptr = NULL
	If (disp->lpVtbl->GetTypeInfo(disp, 0, 0, @pInfo) <> S_OK) OrElse (pInfo = NULL) Then Return NULL
	Dim ownGuid As GUID = TlbNullGuid()
	Dim ownKind As Long = -1
	Dim ownIndex As UINT = 0
	Dim pAttr As TYPEATTR Ptr = NULL
	If (pInfo->lpVtbl->GetTypeAttr(pInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
		ownGuid = pAttr->guid
		ownKind = pAttr->typekind
		pInfo->lpVtbl->ReleaseTypeAttr(pInfo, pAttr)
	End If
	Dim pLib As ITypeLib Ptr = NULL
	If (pInfo->lpVtbl->GetContainingTypeLib(pInfo, @pLib, @ownIndex) <> S_OK) OrElse (pLib = NULL) Then
		pInfo->lpVtbl->Release(pInfo)
		Return NULL
	End If
	Dim pCoc As ITypeInfo Ptr = NULL
	If (ownKind = TKIND_COCLASS) Then
		pCoc = pInfo            ' the object exposes its coclass info directly
	Else
		pCoc = TlbCoclassOfInterface(pLib, @ownGuid, ownIndex)
		pInfo->lpVtbl->Release(pInfo)
	End If
	If (pCoc = NULL) Then
		pLib->lpVtbl->Release(pLib)
		Return NULL
	End If
	Dim nSource As Long = TlbFindImplFlags(pCoc, True)
	Dim pSrc As ITypeInfo Ptr = TlbResolveImpl(pCoc, nSource)
	pCoc->lpVtbl->Release(pCoc)
	pLib->lpVtbl->Release(pLib)
	If (pSrc = NULL) Then Return NULL
	Dim pSAttr As TYPEATTR Ptr = NULL
	If (pSrc->lpVtbl->GetTypeAttr(pSrc, @pSAttr) = S_OK) AndAlso (pSAttr <> NULL) Then
		srcIid = pSAttr->guid
		pSrc->lpVtbl->ReleaseTypeAttr(pSrc, pSAttr)
	End If
	Return pSrc
End Function

' Enumerate the events of a source interface ITypeInfo (AddRef'ed by the
' caller; not released here). Reserved dispids (DISPID_VALUE, DISPID_NEWENUM,
' DISPID_PROPERTYPUT, ... the -1..-8 range) are skipped; the standard control
' events keep their negative dispids (Click = -600, KeyDown = -602, ...).
Private Function TlbEventListOf(ByVal pSrc As ITypeInfo Ptr, evtNames() As String, evtDispids() As Long, ByRef nEvents As Long) As Boolean
	nEvents = 0
	If (pSrc = NULL) Then Return False
	Dim pAttr As TYPEATTR Ptr = NULL
	If (pSrc->lpVtbl->GetTypeAttr(pSrc, @pAttr) <> S_OK) OrElse (pAttr = NULL) Then Return False
	Dim nFuncs As Long = CInt(pAttr->cFuncs)
	pSrc->lpVtbl->ReleaseTypeAttr(pSrc, pAttr)
	If (nFuncs <= 0) Then Return True
	Redim evtNames(0 To nFuncs - 1)
	Redim evtDispids(0 To nFuncs - 1)
	For i As Long = 0 To nFuncs - 1
		Dim pFunc As FUNCDESC Ptr = NULL
		If (pSrc->lpVtbl->GetFuncDesc(pSrc, Cast(UINT, i), @pFunc) <> S_OK) OrElse (pFunc = NULL) Then Continue For
		Dim memId As Long = pFunc->memid
		pSrc->lpVtbl->ReleaseFuncDesc(pSrc, pFunc)
		If (memId = DISPID_VALUE) OrElse (memId = DISPID_NEWENUM) OrElse ((memId < 0) AndAlso (memId > -100)) Then Continue For
		Dim bstrName As BSTR = NULL
		Dim nNames As UINT = 0
		If (pSrc->lpVtbl->GetNames(pSrc, memId, @bstrName, 1, @nNames) <> S_OK) OrElse (nNames = 0) Then Continue For
		evtNames(nEvents) = TlbBstrToStr(bstrName)
		SysFreeString(bstrName)
		evtDispids(nEvents) = memId
		nEvents += 1
	Next
	If (nEvents = 0) Then Erase evtNames : Erase evtDispids
	Return True
End Function

Private Function ComEventListFromObject(ByVal disp As IDispatch Ptr, evtNames() As String, evtDispids() As Long, ByRef nEvents As Long, ByRef srcIid As GUID) As Boolean
	nEvents = 0
	srcIid = TlbNullGuid()
	Dim pSrc As ITypeInfo Ptr = TlbSourceInfoOf(disp, srcIid)
	If (pSrc = NULL) Then Return False
	Dim nOK As Boolean = TlbEventListOf(pSrc, evtNames(), evtDispids(), nEvents)
	pSrc->lpVtbl->Release(pSrc)
	Return nOK
End Function

Private Function ComFindEventByName(ByVal disp As IDispatch Ptr, ByRef evtName As String, ByRef srcIid As GUID, ByRef outDispid As Long) As Boolean
	outDispid = 0
	srcIid = TlbNullGuid()
	If (Len(evtName) = 0) Then Return False
	Dim pSrc As ITypeInfo Ptr = TlbSourceInfoOf(disp, srcIid)
	If (pSrc = NULL) Then Return False
	Dim evtNames() As String
	Dim evtDispids() As Long
	Dim nEvents As Long = 0
	Dim nOK As Boolean = TlbEventListOf(pSrc, evtNames(), evtDispids(), nEvents)
	pSrc->lpVtbl->Release(pSrc)
	If (nOK = False) Then Return False
	Dim want As String = LCase(evtName)
	For i As Long = 0 To nEvents - 1
		If (LCase(evtNames(i)) = want) Then
			outDispid = evtDispids(i)
			Return True
		End If
	Next
	srcIid = TlbNullGuid()
	Return False
End Function

Private Function ComEventNameFromDispid(ByVal disp As IDispatch Ptr, ByVal dispid As Long) As String
	Dim evtNames() As String
	Dim evtDispids() As Long
	Dim nEvents As Long = 0
	Dim srcIid As GUID
	Dim pSrc As ITypeInfo Ptr = TlbSourceInfoOf(disp, srcIid)
	If (pSrc = NULL) Then Return ""
	Dim nOK As Boolean = TlbEventListOf(pSrc, evtNames(), evtDispids(), nEvents)
	pSrc->lpVtbl->Release(pSrc)
	If (nOK = False) Then Return ""
	For i As Long = 0 To nEvents - 1
		If (evtDispids(i) = dispid) Then Return evtNames(i)
	Next
	Return ""
End Function

' ==================== registry helpers ====================

Private Function ComProgIdToClsidStr(ByRef progid As String) As String
	If (Len(progid) = 0) Then Return ""
	Dim wbuf As WString * 512 = progid
	Dim g As GUID
	If (CLSIDFromProgID(wbuf, @g) <> S_OK) Then Return ""
	Return TlbGuidToStr(g)
End Function

Private Function ComClsidToTypeLibStr(ByRef clsidStr As String) As String
	Dim g As GUID
	If (TlbStrToGuid(clsidStr, g) = False) Then Return ""
	Dim wClsid As WString Ptr = NULL
	If (StringFromCLSID(@g, Cast(LPOLESTR Ptr, @wClsid)) <> S_OK) OrElse (wClsid = NULL) Then Return ""
	Dim wKey As WString * 1024 = "CLSID\" & *wClsid & "\TypeLib"
	CoTaskMemFree(wClsid)
	Dim hKey As HKEY = NULL
	If (RegOpenKeyExW(TlbHKCR, wKey, 0, KEY_READ, @hKey) <> ERROR_SUCCESS) Then Return ""
	Dim wbuf As WString * 256 = ""
	Dim bufBytes As DWORD = SizeOf(wbuf) - 2
	Dim valType As DWORD = 0
	Dim nRes As Long = RegQueryValueExW(hKey, NULL, NULL, @valType, Cast(LPBYTE, @wbuf), @bufBytes)
	RegCloseKey(hKey)
	If (nRes <> ERROR_SUCCESS) Then Return ""
	Return wbuf
End Function

' ==================== registered type library enumeration ====================
' Walks HKCR\TypeLib\<LIBID>\<version>\ (default value = description) and the
' win64 / win32 subkey under it (default value = path of the typelib file).

' Read the unnamed (default) value of an already open key as text ("" when absent)
Private Function TlbRegDefaultValue(ByVal hKey As HKEY) As String
	Dim wbuf As WString * 2048 = ""
	Dim bufBytes As DWORD = SizeOf(wbuf) - 2
	Dim valType As DWORD = 0
	If (RegQueryValueExW(hKey, NULL, NULL, @valType, Cast(LPBYTE, @wbuf), @bufBytes) <> ERROR_SUCCESS) Then Return ""
	Return wbuf
End Function

' Default value of HKCR\<subKey> ("" when the key or the value does not exist)
Private Function TlbRegDefaultOf(ByRef subKey As String) As String
	If (Len(subKey) = 0) Then Return ""
	Dim wPath As WString * 2048 = subKey
	Dim hKey As HKEY = NULL
	If (RegOpenKeyExW(TlbHKCR, wPath, 0, KEY_READ, @hKey) <> ERROR_SUCCESS) Then Return ""
	Dim sValue As String = TlbRegDefaultValue(hKey)
	RegCloseKey(hKey)
	Return sValue
End Function

' Remove the double quotes of a registered path value (this module stays a
' com.bi-only include, so there is no Replace of the framework SysUtils here)
Private Function TlbStripQuotes(ByRef sText As String) As String
	Dim sOut As String = ""
	Dim nLen As Long = Len(sText)
	For nPos As Long = 1 To nLen
		If (Asc(sText, nPos) <> 34) Then sOut &= Mid(sText, nPos, 1)
	Next
	Return sOut
End Function

' Normalize a registered typelib path: strip quotes, expand %env%, expand 8.3
' names, drop a trailing "\1" style typelib resource index, refuse .oca/.exd
' caches (.oca is written by Visual Basic next to the typelib, .exd is the
' per-document cache VBA/VBE generates with a fresh LIBID for the same library -
' e.g. dozens of "Microsoft Forms 2.0 Object Library" entries pointing at
' %TEMP%\VBE\MSForms.exd instead of the real FM20.DLL)
Private Function TlbRegisteredPathOf(ByRef sRaw As String) As String
	Dim sPath As String = sRaw
	If (Len(sPath) = 0) Then Return ""
	sPath = TlbStripQuotes(sPath)
	If (InStr(sPath, "%") > 0) Then
		Dim wSrc As WString * 2048 = sPath
		Dim wDst As WString * 2048 = ""
		If (ExpandEnvironmentStringsW(wSrc, wDst, 2048) > 0) Then sPath = wDst
	End If
	If (InStr(sPath, "~") > 0) Then
		Dim wLong As WString * 2048 = sPath
		If (GetLongPathNameW(wLong, wLong, 2048) > 0) Then sPath = wLong
	End If
	Dim nSlash As Long = InStrRev(sPath, "\")
	If (nSlash > 0) Then
		Dim sTail As String = Mid(sPath, nSlash + 1)
		If (Len(sTail) > 0) AndAlso (Len(sTail) <= 4) Then
			Dim bNumeric As Boolean = True
			For nPos As Long = 1 To Len(sTail)
				If (Asc(sTail, nPos) < 48) OrElse (Asc(sTail, nPos) > 57) Then bNumeric = False : Exit For
			Next
			If bNumeric Then sPath = Mid(sPath, 1, nSlash - 1)
		End If
	End If
	Dim sExt As String = LCase(Right(sPath, 4))
	If (sExt = ".oca") OrElse (sExt = ".exd") Then Return ""
	Return sPath
End Function

' LIBID -> ProgID lookup built once per enumeration. A typelib can be linked by
' many CLSIDs, so prefer the version-independent ProgID (and ".Application"
' servers / com.ini catalog entries) over numbered ProgIDs like Foo.Bar.8.
Type TlbProgIdCandidate
	libId As String
	progId As String
	score As Long
End Type

Private Sub TlbProgIdMapAdd(map() As TlbProgIdCandidate, ByRef nCount As Long, ByRef nCap As Long, ByRef sLibId As String, ByRef sProgId As String, ByVal nScore As Long)
	If (Len(sLibId) = 0) OrElse (Len(sProgId) = 0) Then Exit Sub
	Dim sKey As String = LCase(Trim(sLibId))
	For i As Long = 0 To nCount - 1
		If (map(i).libId = sKey) Then
			If (nScore > map(i).score) Then
				map(i).progId = sProgId
				map(i).score = nScore
			End If
			Exit Sub
		End If
	Next
	If (nCount = nCap) Then
		nCap = IIf(nCap = 0, 256, nCap * 2)
		Redim Preserve map(0 To nCap - 1)
	End If
	map(nCount).libId = sKey
	map(nCount).progId = sProgId
	map(nCount).score = nScore
	nCount += 1
End Sub

Private Function TlbProgIdScore(ByRef sProgId As String, ByVal bVersionIndependent As Boolean, ByVal bCatalog As Boolean) As Long
	Dim nScore As Long = 0
	If bCatalog Then nScore += 200
	If bVersionIndependent Then nScore += 50
	If (InStr(LCase(sProgId), ".application") > 0) Then nScore += 100
	Return nScore
End Function

Private Sub TlbBuildProgIdMap(map() As TlbProgIdCandidate, ByRef nCount As Long)
	Dim nCap As Long = 0
	nCount = 0
	Dim cat As ComCatalog
	If cat.Load() Then
		For i As Long = 0 To cat.Count() - 1
			TlbProgIdMapAdd map(), nCount, nCap, cat.TypeLibAt(i), cat.ProgIdAt(i), TlbProgIdScore(cat.ProgIdAt(i), True, True)
		Next
	End If
	Dim hClsid As HKEY = NULL
	If (RegOpenKeyExW(TlbHKCR, "CLSID", 0, KEY_READ, @hClsid) <> ERROR_SUCCESS) Then Return
	Dim wClsid As WString * 128 = ""
	Dim cchClsid As DWORD = 128
	Dim keyTime As FILETIME
	Dim idx As DWORD = 0
	While (RegEnumKeyExW(hClsid, idx, @wClsid, @cchClsid, NULL, NULL, NULL, @keyTime) = ERROR_SUCCESS)
		Dim wKey As WString * 160 = "CLSID\" & wClsid
		Dim wPid As WString * 200 = wKey & "\ProgID"
		Dim wVip As WString * 200 = wKey & "\VersionIndependentProgID"
		Dim sPid As String = TlbRegDefaultOf(wPid)
		Dim sVip As String = TlbRegDefaultOf(wVip)
		If (Len(sPid) > 0) OrElse (Len(sVip) > 0) Then
			Dim wTl As WString * 200 = wKey & "\TypeLib"
			Dim sTl As String = TlbRegDefaultOf(wTl)
			Dim nClose As Long = InStr(sTl, "}")
			If (nClose > 0) Then sTl = Left(sTl, nClose)
			If (Len(sTl) > 0) Then
				Dim sBest As String = IIf(Len(sVip) > 0, sVip, sPid)
				TlbProgIdMapAdd map(), nCount, nCap, sTl, sBest, TlbProgIdScore(sBest, Len(sVip) > 0, False)
			End If
		End If
		cchClsid = 128
		idx += 1
	Wend
	RegCloseKey(hClsid)
End Sub

Private Function TlbLookupProgId(map() As TlbProgIdCandidate, ByVal nCount As Long, ByRef sLibId As String) As String
	Dim sKey As String = LCase(Trim(sLibId))
	For i As Long = 0 To nCount - 1
		If (map(i).libId = sKey) Then Return map(i).progId
	Next
	Return ""
End Function

Private Function ComEnumRegisteredTypeLibs(entries() As ComTypeLibEntry) As Long
	Dim nCount As Long = 0
	Dim nCap As Long = 0
	Dim progIdMap() As TlbProgIdCandidate
	Dim nProgIds As Long = 0
	TlbBuildProgIdMap progIdMap(), nProgIds
	Dim hLibs As HKEY = NULL
	If (RegOpenKeyExW(TlbHKCR, "TypeLib", 0, KEY_READ, @hLibs) <> ERROR_SUCCESS) Then Return 0
	Dim wLibId As WString * 128 = ""
	Dim cchLibId As DWORD = 128
	Dim keyTime As FILETIME
	Dim idxLib As DWORD = 0
	While (RegEnumKeyExW(hLibs, idxLib, @wLibId, @cchLibId, NULL, NULL, NULL, @keyTime) = ERROR_SUCCESS)
		Dim wLibKey As WString * 512 = "TypeLib\" & wLibId
		Dim hLib As HKEY = NULL
		If (RegOpenKeyExW(TlbHKCR, wLibKey, 0, KEY_READ, @hLib) = ERROR_SUCCESS) Then
			Dim wVer As WString * 64 = ""
			Dim cchVer As DWORD = 64
			Dim idxVer As DWORD = 0
			While (RegEnumKeyExW(hLib, idxVer, @wVer, @cchVer, NULL, NULL, NULL, @keyTime) = ERROR_SUCCESS)
				Dim wVerKey As WString * 640 = wLibKey & "\" & wVer
				' The typelib path lives in win32/win64 subkeys whose default value is
				' the file path.  Two layouts exist: the legacy flat one directly under
				' the version key, and the LCID layered one
				'(version\<lcid like 0 or 9>\win32|win64), which the current Windows
				' writers use - so both are probed, the lcid subkeys one by one.
				Dim sPath As String = ""
				#ifdef __FB_64BIT__
					sPath = TlbRegisteredPathOf(TlbRegDefaultOf(wVerKey & "\win64"))
					If (Len(sPath) = 0) Then sPath = TlbRegisteredPathOf(TlbRegDefaultOf(wVerKey & "\win32"))
				#else
					sPath = TlbRegisteredPathOf(TlbRegDefaultOf(wVerKey & "\win32"))
				#endif
				Dim hVer As HKEY = NULL
				If (RegOpenKeyExW(TlbHKCR, wVerKey, 0, KEY_READ, @hVer) = ERROR_SUCCESS) Then
					Dim wLcid As WString * 64 = ""
					Dim cchLcid As DWORD = 64
					Dim idxLcid As DWORD = 0
					While ((Len(sPath) = 0) AndAlso (RegEnumKeyExW(hVer, idxLcid, @wLcid, @cchLcid, NULL, NULL, NULL, @keyTime) = ERROR_SUCCESS))
						Dim wLcidKey As WString * 768 = wVerKey & "\" & wLcid
						#ifdef __FB_64BIT__
							sPath = TlbRegisteredPathOf(TlbRegDefaultOf(wLcidKey & "\win64"))
							If (Len(sPath) = 0) Then sPath = TlbRegisteredPathOf(TlbRegDefaultOf(wLcidKey & "\win32"))
						#else
							sPath = TlbRegisteredPathOf(TlbRegDefaultOf(wLcidKey & "\win32"))
						#endif
						cchLcid = 64
						idxLcid += 1
					Wend
					RegCloseKey(hVer)
				End If
				If (Len(sPath) > 0) Then
					' Several LIBIDs can register the same physical typelib file
					' (e.g. different versions/locales of the same OCX). Keep one
					' entry per file so the References list has one object per row.
					Dim bDuplicate As Boolean = False
					For nExisting As Long = 0 To nCount - 1
						If (LCase(entries(nExisting).path) = LCase(sPath)) Then
							bDuplicate = True : Exit For
						End If
					Next
					If Not bDuplicate Then
						If (nCount = nCap) Then
							nCap = IIf(nCap = 0, 256, nCap * 2)
							Redim Preserve entries(0 To nCap - 1)
						End If
						entries(nCount).description = TlbRegDefaultOf(wVerKey)
						entries(nCount).version = wVer
						entries(nCount).libId = wLibId
						entries(nCount).path = sPath
						entries(nCount).progId = TlbLookupProgId(progIdMap(), nProgIds, wLibId)
						nCount += 1
					End If
				End If
				cchVer = 64
				idxVer += 1
			Wend
			RegCloseKey(hLib)
		End If
		cchLibId = 128
		idxLib += 1
	Wend
	RegCloseKey(hLibs)
	If (nCount > 0) Then
		ReDim Preserve entries(0 To nCount - 1)
	Else
		Erase entries
	End If
	Return nCount
End Function

' ==================== ComCatalog ====================
' Built-in minimal ini parsing (sections "[X]", keys "Key=Value"): keeps this
' module a com.bi-only include. com.ini ships ASCII so Line Input is enough;
' a UTF-8 BOM on the first line is stripped.

' Strip comments/whitespace; split "Key=Value" at the first '='. outSection is
' IN/OUT: it keeps its value on key lines and is replaced only by "[X]" lines.
Private Sub TlbParseIniLine(ByRef rawLine As String, ByRef outSection As String, ByRef outKey As String, ByRef outValue As String)
	Dim sLine As String = rawLine
	' strip a UTF-8 BOM if present on the first line
	If (Len(sLine) >= 3) AndAlso (Asc(sLine, 1) = &hEF) AndAlso (Asc(sLine, 2) = &hBB) AndAlso (Asc(sLine, 3) = &hBF) Then
		sLine = Mid(sLine, 4)
	End If
	outKey = ""
	outValue = ""
	sLine = Trim(sLine)
	If (Len(sLine) = 0) Then Exit Sub
	If (Asc(sLine, 1) = 59) OrElse (Asc(sLine, 1) = 35) Then Exit Sub   ' ';' / '#' comment
	If (Asc(sLine, 1) = 91) Then                                        ' '[' section
		Dim nEnd As Long = InStr(sLine, "]")
		If (nEnd > 1) Then
			outSection = Mid(sLine, 2, nEnd - 2)
		Else
			outSection = ""
		End If
		Exit Sub
	End If
	Dim nEq As Long = InStr(sLine, "=")
	If (nEq <= 1) Then Exit Sub
	outKey = LCase(Trim(Mid(sLine, 1, nEq - 1)))
	outValue = Trim(Mid(sLine, nEq + 1))
End Sub

Private Function ComCatalog.LoadFrom(ByRef iniPath As String) As Boolean
	fpath = ""
	fcount = 0
	Erase items
	If (Len(iniPath) = 0) Then Return False
	' plain byte-mode Open: this fbc runtime rejects the Encoding clause with
	' error 3, and com.ini ships ASCII anyway (a UTF-8 BOM is stripped in
	' TlbParseIniLine; keep catalog text ASCII when extending it)
	Dim As Long Result, nFile = FreeFile()
	Result = -1
	Result = Open(iniPath For Input Encoding "utf-8" As #nFile)
	If Result <> 0 Then Result = Open(iniPath For Input Encoding "utf-16" As #nFile)
	If Result <> 0 Then Result = Open(iniPath For Input Encoding "utf-32" As #nFile)
	If Result <> 0 Then Result = Open(iniPath For Input As #nFile)
	If Result <> 0 Then Return False
	Dim curSection As String = ""
	Dim secKey As String, secValue As String
	Dim listStr As String = ""
	Dim idxByProgId As Long = -1
	Dim nCap As Long = 0
	Do Until (EOF(nFile))
		Dim rawLine As String
		Line Input #nFile, rawLine
		TlbParseIniLine(rawLine, curSection, secKey, secValue)
		If (Len(curSection) > 0) Then
			If (LCase(curSection) = "catalog") Then
				If (secKey = "names") Then listStr = secValue
			Else
				' a per-ProgID section: create its entry on demand (scan the
				' parsed items directly - fcount is still 0 during parsing)
				If (idxByProgId < 0) OrElse (LCase(items(idxByProgId).progid) <> LCase(curSection)) Then
					idxByProgId = -1
					For k As Long = 0 To nCap - 1
						If (LCase(items(k).progid) = LCase(curSection)) Then
							idxByProgId = k
							Exit For
						End If
					Next
					If (idxByProgId < 0) Then
						idxByProgId = nCap
						nCap += 1
						ReDim Preserve items(0 To nCap - 1)
						items(idxByProgId).progid = curSection
					End If
				End If
				Select Case secKey
				Case "name": items(idxByProgId).dname = secValue
				Case "progid": items(idxByProgId).progid = secValue
				Case "clsid": items(idxByProgId).clsid = secValue
				Case "typelib": items(idxByProgId).typelib = secValue
				Case "category": items(idxByProgId).category = secValue
				End Select
			End If
		End If
	Loop
	Close #nFile
	Dim arr() As String
	Dim nCount As Long = TlbSplitComma(listStr, arr())
	' order entries by [Catalog] Names (scan the parsed items directly - fcount
	' is still 0 here); sections not listed there keep file order afterwards
	Dim ordered(Any) As ComCatalogItem
	Dim used(Any) As Boolean
	If (nCap > 0) Then
		Redim ordered(0 To nCap - 1)
		Redim used(0 To nCap - 1)
	End If
	Dim nTotal As Long = 0
	For i As Long = 0 To nCount - 1
		For k As Long = 0 To nCap - 1
			If (used(k) = False) AndAlso (LCase(items(k).progid) = LCase(arr(i))) Then
				ordered(nTotal) = items(k)
				used(k) = True
				nTotal += 1
				Exit For
			End If
		Next
	Next
	For k As Long = 0 To nCap - 1
		If (used(k) = False) AndAlso (Len(items(k).progid) > 0) Then
			ordered(nTotal) = items(k)
			nTotal += 1
		End If
	Next
	Erase used
	If (nTotal <= 0) Then Return False
	Erase items
	Redim items(0 To nTotal - 1)
	For i As Long = 0 To nTotal - 1
		items(i) = ordered(i)
	Next
	Erase ordered
	fcount = nTotal
	fpath = iniPath
	Return True
End Function

Private Function ComCatalog.Load() As Boolean
	Dim candidates(0 To 2) As String
	candidates(0) = ExePath & "/com.ini"
	candidates(1) = ExePath & "/mff/com.ini"
	candidates(2) = ExePath & "/Controls/MyFbFramework/mff/com.ini"
	For i As Long = 0 To 2
		If (LoadFrom(candidates(i))) Then Return True
	Next
	Return False
End Function

Private Function ComCatalog.Count() As Long
	Return fcount
End Function

Private Function ComCatalog.DisplayName(ByVal i As Long) As String
	If (i < 0) OrElse (i >= fcount) Then Return ""
	Return items(i).dname
End Function

Private Function ComCatalog.ProgIdAt(ByVal i As Long) As String
	If (i < 0) OrElse (i >= fcount) Then Return ""
	Return items(i).progid
End Function

Private Function ComCatalog.ClsidAt(ByVal i As Long) As String
	If (i < 0) OrElse (i >= fcount) Then Return ""
	Return items(i).clsid
End Function

Private Function ComCatalog.TypeLibAt(ByVal i As Long) As String
	If (i < 0) OrElse (i >= fcount) Then Return ""
	Return items(i).typelib
End Function

Private Function ComCatalog.CategoryAt(ByVal i As Long) As String
	If (i < 0) OrElse (i >= fcount) Then Return ""
	Return items(i).category
End Function

Private Function ComCatalog.IndexByProgId(ByRef progid As String) As Long
	Dim want As String = LCase(progid)
	For i As Long = 0 To fcount - 1
		If (LCase(items(i).progid) = want) Then Return i
	Next
	Return -1
End Function

Private Property ComCatalog.Path As String
	Return fpath
End Property
