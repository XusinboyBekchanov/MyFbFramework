'###############################################################################
'#  ComLate.bi - VB6 style COM member layer for MyFBFramework (Windows)        #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  com.bi exposes the generic late-bound API:                                 #
'#      xlApp.Put("Visible", True)                                             #
'#      Dim books As ComObject = xlApp.Get("Workbooks")                        #
'#      Dim book  As ComObject = books.Invoke("Add")                           #
'#      Dim cell  As ComObject = sheet.Get("Range", "A1")                      #
'#      cell.Put("Value", "name")                                              #
'#                                                                             #
'#  With a thin typed wrapper built on this layer the same code reads like VB6:#
'#      xlApp.Visible = True                                                   #
'#      Dim book  As ExcelWorkbook  = xlApp.Workbooks.Add()                    #
'#      Dim sheet As ExcelWorksheet = book.Sheets(1)                           #
'#      sheet.Range("A1").Value = "name"                                       #
'#      Dim n As Double = sheet.Range("B6").Value                              #
'#                                                                             #
'#  Everything still goes through IDispatch::Invoke (no type library import,   #
'#  no early-bound vtable, Office need not be installed to compile).           #
'#                                                                             #
'#  VBA / VB6 -> FreeBASIC cheat sheet (what this layer maps):                 #
'#    Set x = CreateObject("ProgID")   x.Create("ProgID")                      #
'#    Set x = GetObject(, "ProgID")    x.AttachRunning("", "ProgID")           #
'#    Set x = Nothing                  x.SetNothing()                          #
'#    If x Is Nothing Then             If x.IsNothing Then                     #
'#    If a Is b Then                   If ComLateIs(a, b) Then                 #
'#    TypeName(x)                      x.TypeName                              #
'#    obj.Prop = v / v = obj.Prop     obj.Prop = v / Dim v As ... = obj.Prop   #
'#    obj.Prop(i) = v                 obj.Prop(i) = v   (one index: property)    #
'#    grid.TextMatrix(r, c) = s       grid.TextMatrix(r, c) = s                 #
'#                                       (two or more indexes: ComLatePropRef)  #
'#    obj.Method a, b                 obj.Method a, b  (Sub: parentheses off)  #
'#    obj.Method x:=1, y:=2           ComLateCallNamed(...)  (or by position)  #
'#    obj.Method(a, , c)              obj.Method(a, ComLateMissing(), c)       #
'#    For Each ws In wb.Worksheets    wb.Sheets.GetIterator() (MoveNext / Value)#
'#    (the server has a bad enumerator) ComLateUseEnumerator = False           #
'#    coll.Count / coll(i)            coll.Count / coll.Item(i)                #
'#    arr = rng.Value                 ComLateGetArr2D(rng.Handle, "Value", arr())#
'#    rng.Value = arr                 ComLatePutArr(rng.Handle, "Value", arr()) #
'#    With obj : .Prop = v : End With same syntax works for wrapper UDTs        #
'#    Err.Number / Err.Clear          ComErr.Number / ComErr.Clear() (com.bi)   #
'#                                                                              #
'#  Helpers: ComLateGet/Put/Call0/Call/Child/CallObj0/CallObj, the fixed-slot  #
'#  ComLateCallN/GetN/PutN/PutRefN/ObjN core and ComLatePropRef of the generated#
'#  wrappers, plus the VBA compatibility helpers below. Macros:                 #
'#  ComLateDecl/Impl(T) for a wrapper, ComLateCollectionDecl/Impl(T,E) for a VBA-#
'#  style collection.                                                            #
'#  ComLateIterator (MoveNext / Value, see below) walks                         #
'#  collections through IEnumVARIANT/_NewEnum (VBA For Each), falling back to   #
'#  Count / Item(i) for servers that do not expose an enumerator.               #
'#  See ComExcel.bi for a complete wrapper set built with this layer.           #
'###############################################################################
#ifndef __MFF_COMLATE_BI__
#define __MFF_COMLATE_BI__

#include once "mff/com.bi"

' ============================================================================
' One IDispatch::Invoke per member. ComVal keeps the returned VARIANT by value;
' child-object helpers steal the IDispatch reference out of the VARIANT, so the
' wrapper that receives it owns exactly one reference.
' ============================================================================
Private Function ComLateInvoke(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal flags As UINT, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long, ByVal pRes As VARIANT Ptr) As HRESULT
	If pRes <> NULL Then VariantInit(pRes)
	If pDisp = NULL Then
		' Keep ComLastHResult()/ComLastError in sync even for a no-op on an
		' empty wrapper, otherwise callers see a stale success code.
		g_comLastHr = E_FAIL
		ComLastError.hr = E_FAIL
		ComLastError.description = "COM object is Nothing"
		Return E_FAIL
	End If
	Return ComImpl.Com_invokeArgsSmart(pDisp, mName, flags, pArgs, nArgs, pRes)
End Function

' Create a COM object by ProgID and hand out one owned IDispatch reference
' (the local ComObject releases its own reference on exit).
Private Function ComLateCreate(ByRef progid As String) As IDispatch Ptr
	Dim raw As ComObject = ComObject(progid)
	Dim p As IDispatch Ptr = raw.Handle
	If p <> NULL Then p->lpVtbl->AddRef(p)
	Return p
End Function

Private Function ComLateSteal(ByRef r As VARIANT) As IDispatch Ptr
	Dim p As IDispatch Ptr = NULL
	If (r.vt = VT_DISPATCH) AndAlso (r.pdispVal <> NULL) Then
		p = r.pdispVal
		r.vt = VT_EMPTY
	ElseIf (r.vt = VT_UNKNOWN) AndAlso (r.punkVal <> NULL) Then
		If r.punkVal->lpVtbl->QueryInterface(r.punkVal, @IID_IDispatch, @p) <> S_OK Then p = NULL
	End If
	VariantClear(@r)
	Return p
End Function

' ============================================================================
' VBA / VB6 compatibility helpers
' ============================================================================

' Common VBA constants: vbCr, vbLf, vbCrLf, vbTab and vbNullString are in vbcompat.bi
' (own definitions of them stop the compilation of a program that includes it too).
#include once "vbcompat.bi"
Const vbObjectError As Long = -2147221504
#ifndef vbTrue
	Const vbTrue As Long = -1
#endif
#ifndef vbFalse
	Const vbFalse As Long = 0
#endif

' VBA GetObject: attach to a running COM instance, or open a document by path.
' Returns an owned IDispatch reference (the local ComObject releases its own).
Private Function ComLateGetObject(ByRef pathName As String, ByRef progid As String = "") As IDispatch Ptr
	Dim raw As ComObject = ComGetObject(pathName, progid)
	Dim p As IDispatch Ptr = raw.Handle
	If p <> NULL Then p->lpVtbl->AddRef(p)
	Return p
End Function

' VBA TypeName(obj): "Nothing" for an empty wrapper, otherwise the COM coclass name.
Private Function ComLateTypeName(ByVal pDisp As IDispatch Ptr) As String
	If pDisp = NULL Then Return "Nothing"
	Dim borrowed As ComObject = ComObject(pDisp, False)
	Return ComTypeName(borrowed)
End Function

' VBA optional argument placeholder: obj.Method(a, ComLateMissing(), c)
Private Function ComLateMissing() As ComArg
	Return ComMiss()
End Function

' Can the server resolve every named argument through IDispatch::GetIDsOfNames?
' Late binding has no type library, so servers that do not publish method
' parameter names (Excel's SaveAs "Filename" is a well-known case: DISP_E_UNKNOWNNAME)
' cannot receive them. VBA silently uses positional arguments there; do the same
' instead of sending invalid dispids, which would make the call "succeed" without
' doing anything.
Private Function ComLateNamesResolved(ByVal pDisp As IDispatch Ptr, na() As ComNA) As Boolean
	Dim lo As Long = LBound(na)
	Dim hi As Long = UBound(na)
	Dim wideName As WString * 256
	For idx As Long = lo To hi
		If Len(na(idx).name) > 0 Then
			wideName = na(idx).name
			Dim lp As LPOLESTR = @wideName
			Dim did As DISPID = DISPID_UNKNOWN
			Dim hRes As HRESULT = pDisp->lpVtbl->GetIDsOfNames(pDisp, @IID_NULL, @lp, 1, LOCALE_SYSTEM_DEFAULT, @did)
			If (hRes <> S_OK) OrElse (did = DISPID_UNKNOWN) Then Return False
		End If
	Next
	Return True
End Function

' Positional fallback for ComLate*Named: keep the ComNA values in natural order.
Private Function ComLateCallPositional(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA, ByVal flags As UINT) As VARIANT
	Dim lo As Long = LBound(na)
	Dim hi As Long = UBound(na)
	Dim argCount As Long = hi - lo + 1
	Dim r As VARIANT
	VariantInit(@r)
	If argCount <= 0 Then
		ComLateInvoke(pDisp, mName, flags, NULL, 0, @r)
		Return r
	End If
	If argCount > 32 Then argCount = 32
	Dim posArgs(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		posArgs(idx) = na(lo + idx).arg
	Next
	ComLateInvoke(pDisp, mName, flags, @posArgs(0), argCount, @r)
	Return r
End Function

' VBA named arguments: obj.Method Arg1:=v1, Arg2:=v2
'   Dim na(1 To 2) As ComNA
'   na(1) = Named("Arg1", v1) : na(2) = Named("Arg2", v2)
'   ComLateCallNamed(obj.Handle, "Method", na())
Private Function ComLateCallNamed(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA) As ComVal
	Dim emptyVal As ComVal
	If pDisp = NULL Then Return emptyVal
	If Not ComLateNamesResolved(pDisp, na()) Then
		Dim posRes As VARIANT = ComLateCallPositional(pDisp, mName, na(), DISPATCH_METHOD)
		Return ComValTake(posRes)
	End If
	Dim borrowed As ComObject = ComObject(pDisp, False)
	Dim r As VARIANT = borrowed.InvokeNamed(mName, na())
	Return ComValTake(r)
End Function
Private Function ComLateCallObjNamed(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA) As IDispatch Ptr
	If pDisp = NULL Then Return NULL
	Dim r As VARIANT
	If Not ComLateNamesResolved(pDisp, na()) Then
		r = ComLateCallPositional(pDisp, mName, na(), DISPATCH_METHOD)
	Else
		Dim borrowed As ComObject = ComObject(pDisp, False)
		r = borrowed.InvokeNamed(mName, na())
	End If
	Return ComLateSteal(r)
End Function
Private Sub ComLatePutNamed(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA)
	If pDisp = NULL Then Return
	If ComLateNamesResolved(pDisp, na()) Then
		Dim borrowed As ComObject = ComObject(pDisp, False)
		borrowed.PutNamed(mName, na())
	Else
		Dim r As VARIANT = ComLateCallPositional(pDisp, mName, na(), DISPATCH_PROPERTYPUT)
		VariantClear(@r)
	End If
End Sub

' VBA "If a Is b Then" (object identity on wrapper types).
#define ComLateIs(a, b) ((a).Handle = (b).Handle)

' ---- property read (0..2 index arguments) ----
Private Function ComLateGet Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As ComVal
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, NULL, 0, @r)
	Return ComValTake(r)
End Function
Private Function ComLateGet Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 1, @r)
	Return ComValTake(r)
End Function
Private Function ComLateGet Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 2, @r)
	Return ComValTake(r)
End Function

' ---- property write (the value is always the last argument) ----
Private Sub ComLatePut Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal v As ComArg)
	Dim aa(0) As ComArg = { v }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUT, @aa(0), 1, NULL)
End Sub
Private Sub ComLatePut Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal v As ComArg)
	Dim aa(1) As ComArg = { a, v }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUT, @aa(0), 2, NULL)
End Sub
Private Sub ComLatePut Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal v As ComArg)
	Dim aa(2) As ComArg = { a, b, v }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUT, @aa(0), 3, NULL)
End Sub
' VB6 Set obj.Prop = x: object-valued property write (DISPATCH_PROPERTYPUTREF)
Private Sub ComLatePutRef Overload (ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal v As ComArg)
	Dim aa(0) As ComArg = { v }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUTREF, @aa(0), 1, NULL)
End Sub

' Arbitrary-argument property access, used by ComLateGen.bi generated wrappers
' (type libraries can declare more parameters than the fixed 0..N overloads).
Private Function ComLateGetArgs(ByVal pDisp As IDispatch Ptr, ByRef mName As String, getArgs() As ComArg) As ComVal
	Dim r As VARIANT
	VariantInit(@r)
	Dim lo As Long = LBound(getArgs)
	Dim hi As Long = UBound(getArgs)
	Dim argCount As Long = hi - lo + 1
	If argCount <= 0 Then
		ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, NULL, 0, @r)
		Return ComValTake(r)
	End If
	If argCount > 32 Then argCount = 32
	Dim packed(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		packed(idx) = getArgs(lo + idx)
	Next
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, @packed(0), argCount, @r)
	Return ComValTake(r)
End Function
Private Sub ComLatePutArgs(ByVal pDisp As IDispatch Ptr, ByRef mName As String, putArgs() As ComArg)
	Dim lo As Long = LBound(putArgs)
	Dim hi As Long = UBound(putArgs)
	Dim argCount As Long = hi - lo + 1
	If argCount <= 0 Then Return
	If argCount > 32 Then argCount = 32
	Dim packed(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		packed(idx) = putArgs(lo + idx)
	Next
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUT, @packed(0), argCount, NULL)
End Sub

' ---- fixed-slot core, used by ComLateGen.bi generated wrappers ----
' Exactly nArgs leading slots of pArgs are sent, so a wrapper can declare one
' array for the longest signature and pass only the supplied optional args.
Private Function ComLateCallN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long) As ComVal
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, pArgs, nArgs, @r)
	Return ComValTake(r)
End Function
Private Function ComLateGetN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long) As ComVal
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, pArgs, nArgs, @r)
	Return ComValTake(r)
End Function
' Child object behind a member (PROPERTYGET or DISPATCH_METHOD): the returned
' reference is stolen out of the VARIANT, the wrapper that receives it owns it
Private Function ComLateObjN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal flags As UINT, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long) As IDispatch Ptr
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, flags, pArgs, nArgs, @r)
	Return ComLateSteal(r)
End Function
Private Sub ComLatePutN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long)
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUT, pArgs, nArgs, NULL)
End Sub
' VB6 Set obj.Prop = x (object-valued property): DISPATCH_PROPERTYPUTREF
Private Sub ComLatePutRefN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long)
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYPUTREF, pArgs, nArgs, NULL)
End Sub

' ============================================================================
' Multi-index property reference. FreeBASIC properties take at most one
' index, so VB6 statements such as
'     grid.TextMatrix(1, 1) = "abc"
'     grid.Cell(flexcpBackColor, 1, 1, 3, 3) = vbYellow
'     s = grid.TextMatrix(1, 1)
' go through this proxy. A wrapper keeps one ComLatePropRef per property and
' returns it ByRef from a Function that stores the indexes; the assignment
' then runs Operator Let (PROPERTYPUT) and a read runs Operator Cast
' (PROPERTYGET):
'     Declare Function TextMatrix(ByVal argRow As Long, ByVal argCol As Long) ByRef As ComLatePropRef
'     Function T.TextMatrix(ByVal argRow As Long, ByVal argCol As Long) ByRef As ComLatePropRef
'         ComLateRefSetup(refTextMatrix, disp, "TextMatrix", argRow, argCol)
'         Return refTextMatrix
'     End Function
' ComLateRefSetup (0..5 indexes) skips omitted optional indexes, i.e. ComArg()
' slots with kind = 0. The proxy borrows disp (no AddRef) and lives inside
' its wrapper: use it inside the statement only, never store it on its own.
' Do not use one proxy for two indexes of the same assignment, e.g.
'     grid.TextMatrix(1, 1) = grid.TextMatrix(2, 2)     ' right side: read first
'     Dim sTmp As String = grid.TextMatrix(2, 2) : grid.TextMatrix(1, 1) = sTmp
' ============================================================================
Type ComLatePropRef
	Public:
		disp As IDispatch Ptr
		propName As String
		argVals(0 To 7) As ComArg
		argCount As Long
		Declare Operator Let(ByRef v As String)
		Declare Operator Let(ByRef v As WString)
		Declare Operator Let(ByVal v As Long)
		Declare Operator Let(ByVal v As Double)
		Declare Operator Let(ByVal v As Boolean)
		Declare Operator Let(ByRef v As ComVal)
		Declare Operator Cast() As String
		Declare Operator Cast() As Long
		Declare Operator Cast() As Double
		Declare Operator Cast() As Boolean
		Declare Operator Cast() As ComVal
		Declare Operator Cast() As ComArg
		Declare Operator Cast() As IDispatch Ptr
End Type

Private Sub ComLateRefReset(ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String)
	pr.disp = pDisp
	pr.propName = mName
	pr.argCount = 0
	For k As Long = 0 To 7
		pr.argVals(k) = ComArg()
	Next
End Sub

' An index takes its own slot: an omitted optional one is stored as the
' VT_ERROR / DISP_E_PARAMNOTFOUND sentinel so the ones after it keep their
' position (VB6: grid.Cell(flexcpText, 1, , , 3)); the argument count ends at
' the last supplied index
Private Sub ComLateRefSlot(ByRef pr As ComLatePropRef, ByVal slotIdx As Long, ByVal a As ComArg)
	If (slotIdx > 7) Then Exit Sub
	If (a.kind = 0) Then
		pr.argVals(slotIdx) = ComMiss()
	Else
		pr.argVals(slotIdx) = a
		If (pr.argCount < slotIdx + 1) Then pr.argCount = slotIdx + 1
	End If
End Sub

Private Function ComLateRefRead(ByRef pr As ComLatePropRef) As ComVal
	Return ComLateGetN(pr.disp, pr.propName, @pr.argVals(0), pr.argCount)
End Function

Private Sub ComLateRefWrite(ByRef pr As ComLatePropRef, ByVal v As ComArg)
	Dim packed(0 To 8) As ComArg
	For k As Long = 0 To pr.argCount - 1
		packed(k) = pr.argVals(k)
	Next
	packed(pr.argCount) = v
	ComLatePutN(pr.disp, pr.propName, @packed(0), pr.argCount + 1)
End Sub

Private Function ComLateRefSetup Overload (ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String) ByRef As ComLatePropRef
	ComLateRefReset(pr, pDisp, mName)
	Return pr
End Function
Private Function ComLateRefSetup Overload (ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg) ByRef As ComLatePropRef
	ComLateRefReset(pr, pDisp, mName)
	ComLateRefSlot(pr, 0, a1)
	Return pr
End Function
Private Function ComLateRefSetup Overload (ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg) ByRef As ComLatePropRef
	ComLateRefReset(pr, pDisp, mName)
	ComLateRefSlot(pr, 0, a1) : ComLateRefSlot(pr, 1, a2)
	Return pr
End Function
Private Function ComLateRefSetup Overload (ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg, ByVal a3 As ComArg) ByRef As ComLatePropRef
	ComLateRefReset(pr, pDisp, mName)
	ComLateRefSlot(pr, 0, a1) : ComLateRefSlot(pr, 1, a2) : ComLateRefSlot(pr, 2, a3)
	Return pr
End Function
Private Function ComLateRefSetup Overload (ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg, ByVal a3 As ComArg, ByVal a4 As ComArg) ByRef As ComLatePropRef
	ComLateRefReset(pr, pDisp, mName)
	ComLateRefSlot(pr, 0, a1) : ComLateRefSlot(pr, 1, a2) : ComLateRefSlot(pr, 2, a3) : ComLateRefSlot(pr, 3, a4)
	Return pr
End Function
Private Function ComLateRefSetup Overload (ByRef pr As ComLatePropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg, ByVal a3 As ComArg, ByVal a4 As ComArg, ByVal a5 As ComArg) ByRef As ComLatePropRef
	ComLateRefReset(pr, pDisp, mName)
	ComLateRefSlot(pr, 0, a1) : ComLateRefSlot(pr, 1, a2) : ComLateRefSlot(pr, 2, a3) : ComLateRefSlot(pr, 3, a4) : ComLateRefSlot(pr, 4, a5)
	Return pr
End Function

Private Operator ComLatePropRef.Let(ByRef v As String)
	ComLateRefWrite(This, ComArg(v))
End Operator
Private Operator ComLatePropRef.Let(ByRef v As WString)
	ComLateRefWrite(This, ComArg(v))
End Operator
Private Operator ComLatePropRef.Let(ByVal v As Long)
	ComLateRefWrite(This, ComArg(v))
End Operator
Private Operator ComLatePropRef.Let(ByVal v As Double)
	ComLateRefWrite(This, ComArg(v))
End Operator
Private Operator ComLatePropRef.Let(ByVal v As Boolean)
	ComLateRefWrite(This, ComArg(v))
End Operator
Private Operator ComLatePropRef.Let(ByRef v As ComVal)
	ComLateRefWrite(This, Cast(ComArg, v))
End Operator
Private Operator ComLatePropRef.Cast() As String
	Return Cast(String, ComLateRefRead(This))
End Operator
Private Operator ComLatePropRef.Cast() As Long
	Return Cast(Long, ComLateRefRead(This))
End Operator
Private Operator ComLatePropRef.Cast() As Double
	Return Cast(Double, ComLateRefRead(This))
End Operator
Private Operator ComLatePropRef.Cast() As Boolean
	Return Cast(Boolean, ComLateRefRead(This))
End Operator
Private Operator ComLatePropRef.Cast() As ComVal
	Return ComLateRefRead(This)
End Operator
Private Operator ComLatePropRef.Cast() As ComArg
	Return Cast(ComArg, ComLateRefRead(This))
End Operator
Private Operator ComLatePropRef.Cast() As IDispatch Ptr
	Return Cast(IDispatch Ptr, ComLateRefRead(This))
End Operator

' VBA 2-D array property: arr = rng.Value / rng.Value = arr
' arr() is a ComVal array (1-based in both dimensions, see com.bi's Arr2D).
Private Function ComLateGetArr2D(ByVal pDisp As IDispatch Ptr, ByRef mName As String, arr() As ComVal) As Boolean
	Dim r As VARIANT = Cast(VARIANT, ComLateGet(pDisp, mName))
	If ((r.vt And VT_ARRAY) = 0) Then
		VariantClear(@r)
		Return False
	End If
	ComVariantToArr2D(r, arr())
	VariantClear(@r)
	Return True
End Function
Private Sub ComLatePutArr(ByVal pDisp As IDispatch Ptr, ByRef mName As String, arr() As ComVal)
	Dim arrayArg As ComArg = ComArgTakePsa(ComImpl.ComArrToPsa(arr()))
	ComLatePut(pDisp, mName, arrayArg)
End Sub

' VBA method call with an arbitrary number of positional arguments.
' Useful for long optional-argument lists (Word Find.Execute): pass ComMiss()
' or ComLateMissing() for skipped middle parameters.
Private Function ComLateCallArgs(ByVal pDisp As IDispatch Ptr, ByRef mName As String, callArgs() As ComArg) As ComVal
	Dim r As VARIANT
	VariantInit(@r)
	Dim lo As Long = LBound(callArgs)
	Dim hi As Long = UBound(callArgs)
	Dim argCount As Long = hi - lo + 1
	If argCount <= 0 Then
		ComLateInvoke(pDisp, mName, DISPATCH_METHOD, NULL, 0, @r)
		Return ComValTake(r)
	End If
	If argCount > 32 Then argCount = 32
	Dim packed(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		packed(idx) = callArgs(lo + idx)
	Next
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @packed(0), argCount, @r)
	Return ComValTake(r)
End Function

' ---- method call (0..4 arguments), result is a value ----
Private Function ComLateCall0(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As ComVal
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, NULL, 0, @r)
	Return ComValTake(r)
End Function
Private Function ComLateCall Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 1, @r)
	Return ComValTake(r)
End Function
Private Function ComLateCall Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 2, @r)
	Return ComValTake(r)
End Function
Private Function ComLateCall Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(2) As ComArg = { a, b, c }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 3, @r)
	Return ComValTake(r)
End Function
Private Function ComLateCall Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg, ByVal d As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(3) As ComArg = { a, b, c, d }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 4, @r)
	Return ComValTake(r)
End Function

' ---- child object returned by a property (0..2 arguments) ----
Private Function ComLateChild Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As IDispatch Ptr
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, NULL, 0, @r)
	Return ComLateSteal(r)
End Function
Private Function ComLateChild Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 1, @r)
	Return ComLateSteal(r)
End Function
Private Function ComLateChild Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComLateInvoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 2, @r)
	Return ComLateSteal(r)
End Function

' ---- child object returned by a method (0..4 arguments) ----
Private Function ComLateCallObj0(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As IDispatch Ptr
	Dim r As VARIANT
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, NULL, 0, @r)
	Return ComLateSteal(r)
End Function
Private Function ComLateCallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 1, @r)
	Return ComLateSteal(r)
End Function
Private Function ComLateCallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 2, @r)
	Return ComLateSteal(r)
End Function
Private Function ComLateCallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(2) As ComArg = { a, b, c }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 3, @r)
	Return ComLateSteal(r)
End Function
Private Function ComLateCallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg, ByVal d As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(3) As ComArg = { a, b, c, d }
	ComLateInvoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 4, @r)
	Return ComLateSteal(r)
End Function

' ============================================================================
' Wrapper boilerplate. Each wrapper holds one owned IDispatch reference; copying
' AddRef's it, the destructor releases it. Returning a wrapper by value is safe
' (FB 1.20 calls the copy constructor), which is what makes VB6 style chains
' such as sheet.Range("A1").Font.Bold = True work: the temporaries release their
' own reference while the COM property write already happened on the server.
'   ComLateDecl(T) goes inside Type T, ComLateImpl(T) goes at module level.
'   Constructor(T)(p As IDispatch Ptr) takes over the reference (no AddRef).
' Note: pass Cast(IDispatch Ptr, NULL) instead of plain NULL to avoid the
' copy-constructor overload being picked for a null pointer.
' ============================================================================
#macro ComLateDecl(T)
	Public:
		disp As IDispatch Ptr
		Declare Constructor()
		Declare Constructor(ByVal p As IDispatch Ptr)
		Declare Constructor(ByRef cv As ComVal)
		Declare Constructor(ByRef rhs As T)
		Declare Operator Let(ByRef rhs As T)
		Declare Destructor()
		Declare Sub Release()
		Declare Property IsNull() As Boolean
		Declare Property Handle() As IDispatch Ptr
		' VBA object lifetime / inspection: Set x = CreateObject(...),
		' Set x = GetObject(...), Set x = Nothing, If x Is Nothing, TypeName(x)
		Declare Function Create(ByRef progid As String) As Boolean
		Declare Function AttachRunning(ByRef pathName As String, ByRef progid As String = "") As Boolean
		Declare Sub SetNothing()
		Declare Property IsNothing() As Boolean
		Declare Property TypeName() As String
#endmacro

#macro ComLateImpl(T)
	Private Constructor T()
		disp = NULL
	End Constructor
	Private Constructor T(ByVal p As IDispatch Ptr)
		disp = p
	End Constructor
	Private Constructor T(ByRef cv As ComVal)
		' the ComVal keeps its reference, the wrapper takes one of its own
		disp = Cast(IDispatch Ptr, cv)
		If disp <> NULL Then disp->lpVtbl->AddRef(disp)
	End Constructor
	Private Constructor T(ByRef rhs As T)
		disp = rhs.disp
		If disp <> NULL Then disp->lpVtbl->AddRef(disp)
	End Constructor
	Private Operator T.Let(ByRef rhs As T)
		If (This.disp = rhs.disp) Then Return
		If This.disp <> NULL Then This.disp->lpVtbl->Release(This.disp)
		This.disp = rhs.disp
		If This.disp <> NULL Then This.disp->lpVtbl->AddRef(This.disp)
	End Operator
	Private Destructor T()
		' after ComUninit the server is unloaded (a wrapper of the main module)
		If (disp <> NULL) AndAlso (gComClosed = False) Then disp->lpVtbl->Release(disp)
		disp = NULL
	End Destructor
	Private Sub T.Release()
		' after ComUninit the server is unloaded (a wrapper of the main module)
		If (disp <> NULL) AndAlso (gComClosed = False) Then disp->lpVtbl->Release(disp)
		disp = NULL
	End Sub
	Private Property T.IsNull() As Boolean
		Return (disp = NULL)
	End Property
	Private Property T.Handle() As IDispatch Ptr
		Return disp
	End Property
	Private Function T.Create(ByRef progid As String) As Boolean
		Release()
		disp = ComLateCreate(progid)
		Return (disp <> NULL)
	End Function
	Private Function T.AttachRunning(ByRef pathName As String, ByRef progid As String) As Boolean
		Release()
		disp = ComLateGetObject(pathName, progid)
		Return (disp <> NULL)
	End Function
	Private Sub T.SetNothing()
		Release()
	End Sub
	Private Property T.IsNothing() As Boolean
		Return (disp = NULL)
	End Property
	Private Property T.TypeName() As String
		Return ComLateTypeName(disp)
	End Property
#endmacro

' ============================================================================
' VBA collection boilerplate: Count, Item(i)/Item("name") and For Each support.
'   ComLateCollectionDecl(E) goes inside the collection Type (after ComLateDecl),
'   ComLateCollectionImpl(T, E) goes at module level (after ComLateImpl).
' The element type E must be a ComLate wrapper (it needs the IDispatch Ptr ctor).
' ============================================================================
#macro ComLateCollectionDecl(E)
	Declare Property Count() As Long
	Declare Property Item(ByVal idx As ComArg) As E
	Declare Function GetIterator() As ComLateIterator
#endmacro

#macro ComLateCollectionImpl(T, E)
	Private Property T.Count() As Long
		Return Cast(Long, ComLateGet(disp, "Count"))
	End Property
	Private Property T.Item(ByVal idx As ComArg) As E
		Return E(ComLateChild(disp, "Item", idx))
	End Property
	Private Function T.GetIterator() As ComLateIterator
		Return ComLateIterator(disp)
	End Function
#endmacro

' Set to False to force the Count / Item(i) walk for every collection (useful
' when a server exposes a broken or very slow IEnumVARIANT). Default True:
' VBA For Each semantics, i.e. _NewEnum / IEnumVARIANT first.
Dim Shared ComLateUseEnumerator As Boolean = True

' ============================================================================
' VB6 "For Each ws In wb.Worksheets". FreeBASIC has no For Each: a collection
' gives an iterator, MoveNext goes to the next element (the first call to the
' first one) and Value is its object, for the constructor of a wrapper:
'     Dim it As ComLateIterator = wb.Sheets.GetIterator()
'     While it.MoveNext()
'         Dim ws As ExcelWorksheet = ExcelWorksheet(it.Value)
'         Print ws.Name
'     Wend
'
' VBA For Each is built on the collection's _NewEnum / IEnumVARIANT, so that is
' tried first: it also covers collections without Count or a numeric Item(i)
' (Scripting.Dictionary, Folder.Files, ...). Servers without an enumerator fall
' back to the classic Count + Item(i) walk (1-based, the Office convention).
'
' Copies of an iterator share one reference-counted state object. The enumerator,
' the current VARIANT and the fallback collection reference are released exactly
' once, when the last copy dies.
' ============================================================================
Private Type ComLateIterState
	refCount As Long
	enumPtr As IEnumVARIANT Ptr
	collDisp As IDispatch Ptr
	curVar As VARIANT
	curIdx As Long
	maxIdx As Long
End Type

' Drop one reference to the shared state; dispose it with the last one.
Private Sub ComLateIterRelease(ByVal st As ComLateIterState Ptr)
	If st = NULL Then Return
	st->refCount -= 1
	If st->refCount > 0 Then Return
	' after ComUninit the server is unloaded (an iterator of the main module)
	If gComClosed = False Then
		VariantClear(@st->curVar)
		If st->enumPtr <> NULL Then st->enumPtr->lpVtbl->Release(st->enumPtr)
		If st->collDisp <> NULL Then st->collDisp->lpVtbl->Release(st->collDisp)
	End If
	Deallocate(st)
End Sub

Type ComLateIterator
	Public:
		state As ComLateIterState Ptr
		Declare Constructor()
		Declare Constructor(ByVal pColl As IDispatch Ptr)
		Declare Constructor(ByRef rhs As ComLateIterator)
		Declare Operator Let(ByRef rhs As ComLateIterator)
		Declare Destructor()
		' go to the next element: False after the last one
		Declare Function MoveNext() As Boolean
		' the object of the current element: an owned reference (for the constructor of
		' a ComLate wrapper), NULL when the element is not an object
		Declare Function Value() As IDispatch Ptr
		' the current element as a value (the keys of a Scripting.Dictionary, ...)
		Declare Function Item() As ComVal
End Type

Private Constructor ComLateIterator()
	state = NULL
End Constructor

Private Constructor ComLateIterator(ByVal pColl As IDispatch Ptr)
	state = NULL
	If pColl = NULL Then Return
	state = Cast(ComLateIterState Ptr, CAllocate(SizeOf(ComLateIterState)))
	If state = NULL Then Return
	state->refCount = 1
	VariantInit(@state->curVar)
	' VBA For Each: try IEnumVARIANT / _NewEnum first. A failed probe must not
	' look like a failed user call, so the error state is saved and restored and
	' the error callback is not called.
	Dim savedErr As ComErrorInfo = ComLastError
	Dim savedCallback As ComErrorHandler = ComErrorCallback
	Dim savedThrow As Boolean = ComThrowOnError
	ComErrorCallback = NULL : ComThrowOnError = True
	If ComLateUseEnumerator Then state->enumPtr = ComEnumFromDisp(pColl)
	ComErrorCallback = savedCallback : ComThrowOnError = savedThrow
	ComLastError = savedErr
	If state->enumPtr <> NULL Then Return
	' Fallback: Count + Item(i) (1-based, Office collections).
	state->collDisp = pColl
	state->collDisp->lpVtbl->AddRef(state->collDisp)
	state->maxIdx = Cast(Long, ComLateGet(state->collDisp, "Count"))
End Constructor

Private Constructor ComLateIterator(ByRef rhs As ComLateIterator)
	state = rhs.state
	If state <> NULL Then state->refCount += 1
End Constructor

Private Operator ComLateIterator.Let(ByRef rhs As ComLateIterator)
	If (This.state = rhs.state) Then Return
	ComLateIterRelease(This.state)
	This.state = rhs.state
	If This.state <> NULL Then This.state->refCount += 1
End Operator

Private Destructor ComLateIterator()
	ComLateIterRelease(state)
	state = NULL
End Destructor

Private Function ComLateIterator.MoveNext() As Boolean
	If state = NULL Then Return False
	VariantClear(@state->curVar)
	If state->enumPtr <> NULL Then
		Dim fetched As ULONG = 0
		Return (state->enumPtr->lpVtbl->Next(state->enumPtr, 1, @state->curVar, @fetched) = S_OK) AndAlso (fetched > 0)
	End If
	If (state->curIdx >= state->maxIdx) Then Return False
	state->curIdx += 1
	Dim idxArg As ComArg = ComArg(state->curIdx)
	Return (ComLateInvoke(state->collDisp, "Item", DISPATCH_PROPERTYGET, @idxArg, 1, @state->curVar) = S_OK)
End Function

Private Function ComLateIterator.Value() As IDispatch Ptr
	Dim itemDisp As IDispatch Ptr = NULL
	If state = NULL Then Return NULL
	If ((state->curVar.vt = VT_DISPATCH) OrElse (state->curVar.vt = VT_UNKNOWN)) AndAlso (state->curVar.punkVal <> NULL) Then
		If state->curVar.punkVal->lpVtbl->QueryInterface(state->curVar.punkVal, @IID_IDispatch, @itemDisp) <> S_OK Then itemDisp = NULL
	End If
	Return itemDisp
End Function

Private Function ComLateIterator.Item() As ComVal
	If state = NULL Then Return ComVal()
	Return ComVal(state->curVar)
End Function

#endif
