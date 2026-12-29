'###############################################################################
'#  ComVB6.bi - VB6 style COM member layer for MyFBFramework (Windows)         #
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
'#    If a Is b Then                   If ComVB6Is(a, b) Then                  #
'#    TypeName(x)                      x.TypeName                              #
'#    obj.Prop = v / v = obj.Prop     obj.Prop = v / Dim v As ... = obj.Prop   #
'#    obj.Prop(i) = v                 obj.Prop(i) = v   (one index: property)    #
'#    grid.TextMatrix(r, c) = s       grid.TextMatrix(r, c) = s                 #
'#                                       (two or more indexes: ComVB6PropRef)   #
'#    obj.Method a, b                 obj.Method a, b  (Sub: parentheses off)  #
'#    obj.Method x:=1, y:=2           ComVB6CallNamed(...)  (自动回退位置参数)   #
'#    obj.Method(a, , c)              obj.Method(a, ComVB6Missing(), c)        #
'#    For Each ws In wb.Worksheets    For Each ws As ExcelWorksheet In wb.Sheets#
'#    (服务器枚举器有缺陷时)          ComVB6UseEnumerator = False                #
'#    coll.Count / coll(i)            coll.Count / coll.Item(i)                #
'#    arr = rng.Value                 ComVB6GetArr2D(rng.Handle, "Value", arr())#
'#    rng.Value = arr                 ComVB6PutArr(rng.Handle, "Value", arr())  #
'#    With obj : .Prop = v : End With same syntax works for wrapper UDTs        #
'#    Err.Number / Err.Clear          ComErr.Number / ComErr.Clear() (com.bi)   #
'#                                                                              #
'#  Helpers: ComVB6Get/Put/Call0/Call/Child/CallObj0/CallObj, the fixed-slot   #
'#  ComVB6CallN/GetN/PutN/PutRefN/ObjN core and ComVB6PropRef of the generated #
'#  wrappers, plus the VBA compatibility helpers below. Macros:                 #
'#  ComVB6Decl/Impl(T) for a wrapper, ComVB6CollectionDecl/Impl(T,E) for a VBA- #
'#  style collection.                                                            #
'#  ComVB6Iterator(Of T) implements the compiler's iterator protocol and walks  #
'#  collections through IEnumVARIANT/_NewEnum (VBA For Each), falling back to   #
'#  Count / Item(i) for servers that do not expose an enumerator.               #
'#  See ComExcel.bi for a complete wrapper set built with this layer.           #
'###############################################################################
#ifndef __MFF_COMVB6_BI__
#define __MFF_COMVB6_BI__

#include once "mff/com.bi"

' ============================================================================
' One IDispatch::Invoke per member. ComVal keeps the returned VARIANT by value;
' child-object helpers steal the IDispatch reference out of the VARIANT, so the
' wrapper that receives it owns exactly one reference.
' ============================================================================
Private Function ComVB6Invoke(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal flags As UINT, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long, ByVal pRes As VARIANT Ptr) As HRESULT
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
Function ComVB6Create(ByRef progid As String) As IDispatch Ptr
	Dim raw As ComObject = ComObject(progid)
	Dim p As IDispatch Ptr = raw.Handle
	If p <> NULL Then p->lpVtbl->AddRef(p)
	Return p
End Function

Private Function ComVB6Steal(ByRef r As VARIANT) As IDispatch Ptr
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

' Common VBA constants (string ones are macros so Chr() stays a runtime call).
Const vbObjectError As Long = -2147221504
Const vbTrue As Long = -1
Const vbFalse As Long = 0
Const vbNullString As String = ""
#define vbCr (Chr(13))
#define vbLf (Chr(10))
#define vbCrLf (Chr(13) & Chr(10))
#define vbTab (Chr(9))

' VBA GetObject: attach to a running COM instance, or open a document by path.
' Returns an owned IDispatch reference (the local ComObject releases its own).
Function ComVB6GetObject(ByRef pathName As String, ByRef progid As String = "") As IDispatch Ptr
	Dim raw As ComObject = ComGetObject(pathName, progid)
	Dim p As IDispatch Ptr = raw.Handle
	If p <> NULL Then p->lpVtbl->AddRef(p)
	Return p
End Function

' VBA TypeName(obj): "Nothing" for an empty wrapper, otherwise the COM coclass name.
Function ComVB6TypeName(ByVal pDisp As IDispatch Ptr) As String
	If pDisp = NULL Then Return "Nothing"
	Dim borrowed As ComObject = ComObject(pDisp, False)
	Return ComTypeName(borrowed)
End Function

' VBA optional argument placeholder: obj.Method(a, ComVB6Missing(), c)
Function ComVB6Missing() As ComArg
	Return ComMiss()
End Function

' Can the server resolve every named argument through IDispatch::GetIDsOfNames?
' Late binding has no type library, so servers that do not publish method
' parameter names (Excel's SaveAs "Filename" is a well-known case: DISP_E_UNKNOWNNAME)
' cannot receive them. VBA silently uses positional arguments there; do the same
' instead of sending invalid dispids, which would make the call "succeed" without
' doing anything.
Private Function ComVB6NamesResolved(ByVal pDisp As IDispatch Ptr, na() As ComNA) As Boolean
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

' Positional fallback for ComVB6*Named: keep the ComNA values in natural order.
Private Function ComVB6CallPositional(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA, ByVal flags As UINT) As VARIANT
	Dim lo As Long = LBound(na)
	Dim hi As Long = UBound(na)
	Dim argCount As Long = hi - lo + 1
	Dim r As VARIANT
	VariantInit(@r)
	If argCount <= 0 Then
		ComVB6Invoke(pDisp, mName, flags, NULL, 0, @r)
		Return r
	End If
	If argCount > 32 Then argCount = 32
	Dim posArgs(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		posArgs(idx) = na(lo + idx).arg
	Next
	ComVB6Invoke(pDisp, mName, flags, @posArgs(0), argCount, @r)
	Return r
End Function

' VBA named arguments: obj.Method Arg1:=v1, Arg2:=v2
'   Dim na(1 To 2) As ComNA
'   na(1) = Named("Arg1", v1) : na(2) = Named("Arg2", v2)
'   ComVB6CallNamed(obj.Handle, "Method", na())
Function ComVB6CallNamed(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA) As ComVal
	Dim emptyVal As ComVal
	If pDisp = NULL Then Return emptyVal
	If Not ComVB6NamesResolved(pDisp, na()) Then
		Return ComVB6CallPositional(pDisp, mName, na(), DISPATCH_METHOD)
	End If
	Dim borrowed As ComObject = ComObject(pDisp, False)
	Dim r As VARIANT = borrowed.InvokeNamed(mName, na())
	Return r
End Function
Function ComVB6CallObjNamed(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA) As IDispatch Ptr
	If pDisp = NULL Then Return NULL
	Dim r As VARIANT
	If Not ComVB6NamesResolved(pDisp, na()) Then
		r = ComVB6CallPositional(pDisp, mName, na(), DISPATCH_METHOD)
	Else
		Dim borrowed As ComObject = ComObject(pDisp, False)
		r = borrowed.InvokeNamed(mName, na())
	End If
	Return ComVB6Steal(r)
End Function
Sub ComVB6PutNamed(ByVal pDisp As IDispatch Ptr, ByRef mName As String, na() As ComNA)
	If pDisp = NULL Then Return
	If ComVB6NamesResolved(pDisp, na()) Then
		Dim borrowed As ComObject = ComObject(pDisp, False)
		borrowed.PutNamed(mName, na())
	Else
		Dim r As VARIANT = ComVB6CallPositional(pDisp, mName, na(), DISPATCH_PROPERTYPUT)
		VariantClear(@r)
	End If
End Sub

' VBA "If a Is b Then" (object identity on wrapper types).
Function ComVB6Is(Of T)(ByRef a As T, ByRef b As T) As Boolean
	Return (a.disp = b.disp)
End Function

' ---- property read (0..2 index arguments) ----
Function ComVB6Get Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As ComVal
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, NULL, 0, @r)
	Return r
End Function
Function ComVB6Get Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 1, @r)
	Return r
End Function
Function ComVB6Get Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 2, @r)
	Return r
End Function

' ---- property write (the value is always the last argument) ----
Sub ComVB6Put Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal v As ComArg)
	Dim aa(0) As ComArg = { v }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUT, @aa(0), 1, NULL)
End Sub
Sub ComVB6Put Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal v As ComArg)
	Dim aa(1) As ComArg = { a, v }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUT, @aa(0), 2, NULL)
End Sub
Sub ComVB6Put Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal v As ComArg)
	Dim aa(2) As ComArg = { a, b, v }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUT, @aa(0), 3, NULL)
End Sub
' VB6 Set obj.Prop = x: object-valued property write (DISPATCH_PROPERTYPUTREF)
Sub ComVB6PutRef Overload (ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal v As ComArg)
	Dim aa(0) As ComArg = { v }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUTREF, @aa(0), 1, NULL)
End Sub

' Arbitrary-argument property access, used by ComVB6Gen.bi generated wrappers
' (type libraries can declare more parameters than the fixed 0..N overloads).
Function ComVB6GetArgs(ByVal pDisp As IDispatch Ptr, ByRef mName As String, getArgs() As ComArg) As ComVal
	Dim r As VARIANT
	VariantInit(@r)
	Dim lo As Long = LBound(getArgs)
	Dim hi As Long = UBound(getArgs)
	Dim argCount As Long = hi - lo + 1
	If argCount <= 0 Then
		ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, NULL, 0, @r)
		Return r
	End If
	If argCount > 32 Then argCount = 32
	Dim packed(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		packed(idx) = getArgs(lo + idx)
	Next
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, @packed(0), argCount, @r)
	Return r
End Function
Sub ComVB6PutArgs(ByVal pDisp As IDispatch Ptr, ByRef mName As String, putArgs() As ComArg)
	Dim lo As Long = LBound(putArgs)
	Dim hi As Long = UBound(putArgs)
	Dim argCount As Long = hi - lo + 1
	If argCount <= 0 Then Return
	If argCount > 32 Then argCount = 32
	Dim packed(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		packed(idx) = putArgs(lo + idx)
	Next
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUT, @packed(0), argCount, NULL)
End Sub

' ---- fixed-slot core, used by ComVB6Gen.bi generated wrappers ----
' Exactly nArgs leading slots of pArgs are sent, so a wrapper can declare one
' array for the longest signature and pass only the supplied optional args.
Function ComVB6CallN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long) As ComVal
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, pArgs, nArgs, @r)
	Return r
End Function
Function ComVB6GetN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long) As ComVal
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, pArgs, nArgs, @r)
	Return r
End Function
' Child object behind a member (PROPERTYGET or DISPATCH_METHOD): the returned
' reference is stolen out of the VARIANT, the wrapper that receives it owns it
Function ComVB6ObjN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal flags As UINT, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long) As IDispatch Ptr
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, flags, pArgs, nArgs, @r)
	Return ComVB6Steal(r)
End Function
Sub ComVB6PutN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long)
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUT, pArgs, nArgs, NULL)
End Sub
' VB6 Set obj.Prop = x (object-valued property): DISPATCH_PROPERTYPUTREF
Sub ComVB6PutRefN(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal pArgs As ComArg Ptr, ByVal nArgs As Long)
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYPUTREF, pArgs, nArgs, NULL)
End Sub

' ============================================================================
' Multi-index property reference. FreeBASIC properties take at most one
' index, so VB6 statements such as
'     grid.TextMatrix(1, 1) = "abc"
'     grid.Cell(flexcpBackColor, 1, 1, 3, 3) = vbYellow
'     s = grid.TextMatrix(1, 1)
' go through this proxy. A wrapper keeps one ComVB6PropRef per property and
' returns it ByRef from a Function that stores the indexes; the assignment
' then runs Operator Let (PROPERTYPUT) and a read runs Operator Cast
' (PROPERTYGET):
'     Declare Function TextMatrix(ByVal argRow As Long, ByVal argCol As Long) ByRef As ComVB6PropRef
'     Function T.TextMatrix(ByVal argRow As Long, ByVal argCol As Long) ByRef As ComVB6PropRef
'         ComVB6RefSetup(refTextMatrix, disp, "TextMatrix", argRow, argCol)
'         Return refTextMatrix
'     End Function
' ComVB6RefSetup (0..5 indexes) skips omitted optional indexes, i.e. ComArg()
' slots with kind = 0. The proxy borrows disp (no AddRef) and lives inside
' its wrapper: use it inside the statement only, never store it on its own.
' Do not use one proxy for two indexes of the same assignment, e.g.
'     grid.TextMatrix(1, 1) = grid.TextMatrix(2, 2)     ' right side: read first
'     Dim sTmp As String = grid.TextMatrix(2, 2) : grid.TextMatrix(1, 1) = sTmp
' ============================================================================
Type ComVB6PropRef
	Public:
		disp As IDispatch Ptr
		propName As String
		argVals(0 To 7) As ComArg
		argCount As Long
		Declare Operator Let(ByRef v As String)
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

Private Sub ComVB6RefReset(ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String)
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
Private Sub ComVB6RefSlot(ByRef pr As ComVB6PropRef, ByVal slotIdx As Long, ByVal a As ComArg)
	If (slotIdx > 7) Then Exit Sub
	If (a.kind = 0) Then
		pr.argVals(slotIdx) = ComMiss()
	Else
		pr.argVals(slotIdx) = a
		If (pr.argCount < slotIdx + 1) Then pr.argCount = slotIdx + 1
	End If
End Sub

Function ComVB6RefRead(ByRef pr As ComVB6PropRef) As ComVal
	Return ComVB6GetN(pr.disp, pr.propName, @pr.argVals(0), pr.argCount)
End Function

Sub ComVB6RefWrite(ByRef pr As ComVB6PropRef, ByVal v As ComArg)
	Dim packed(0 To 8) As ComArg
	For k As Long = 0 To pr.argCount - 1
		packed(k) = pr.argVals(k)
	Next
	packed(pr.argCount) = v
	ComVB6PutN(pr.disp, pr.propName, @packed(0), pr.argCount + 1)
End Sub

Function ComVB6RefSetup Overload (ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String) ByRef As ComVB6PropRef
	ComVB6RefReset(pr, pDisp, mName)
	Return pr
End Function
Function ComVB6RefSetup Overload (ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg) ByRef As ComVB6PropRef
	ComVB6RefReset(pr, pDisp, mName)
	ComVB6RefSlot(pr, 0, a1)
	Return pr
End Function
Function ComVB6RefSetup Overload (ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg) ByRef As ComVB6PropRef
	ComVB6RefReset(pr, pDisp, mName)
	ComVB6RefSlot(pr, 0, a1) : ComVB6RefSlot(pr, 1, a2)
	Return pr
End Function
Function ComVB6RefSetup Overload (ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg, ByVal a3 As ComArg) ByRef As ComVB6PropRef
	ComVB6RefReset(pr, pDisp, mName)
	ComVB6RefSlot(pr, 0, a1) : ComVB6RefSlot(pr, 1, a2) : ComVB6RefSlot(pr, 2, a3)
	Return pr
End Function
Function ComVB6RefSetup Overload (ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg, ByVal a3 As ComArg, ByVal a4 As ComArg) ByRef As ComVB6PropRef
	ComVB6RefReset(pr, pDisp, mName)
	ComVB6RefSlot(pr, 0, a1) : ComVB6RefSlot(pr, 1, a2) : ComVB6RefSlot(pr, 2, a3) : ComVB6RefSlot(pr, 3, a4)
	Return pr
End Function
Function ComVB6RefSetup Overload (ByRef pr As ComVB6PropRef, ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a1 As ComArg, ByVal a2 As ComArg, ByVal a3 As ComArg, ByVal a4 As ComArg, ByVal a5 As ComArg) ByRef As ComVB6PropRef
	ComVB6RefReset(pr, pDisp, mName)
	ComVB6RefSlot(pr, 0, a1) : ComVB6RefSlot(pr, 1, a2) : ComVB6RefSlot(pr, 2, a3) : ComVB6RefSlot(pr, 3, a4) : ComVB6RefSlot(pr, 4, a5)
	Return pr
End Function

Operator ComVB6PropRef.Let(ByRef v As String)
	ComVB6RefWrite(This, ComArg(v))
End Operator
Operator ComVB6PropRef.Let(ByVal v As Long)
	ComVB6RefWrite(This, ComArg(v))
End Operator
Operator ComVB6PropRef.Let(ByVal v As Double)
	ComVB6RefWrite(This, ComArg(v))
End Operator
Operator ComVB6PropRef.Let(ByVal v As Boolean)
	ComVB6RefWrite(This, ComArg(v))
End Operator
Operator ComVB6PropRef.Let(ByRef v As ComVal)
	ComVB6RefWrite(This, Cast(ComArg, v))
End Operator
Operator ComVB6PropRef.Cast() As String
	Return Cast(String, ComVB6RefRead(This))
End Operator
Operator ComVB6PropRef.Cast() As Long
	Return Cast(Long, ComVB6RefRead(This))
End Operator
Operator ComVB6PropRef.Cast() As Double
	Return Cast(Double, ComVB6RefRead(This))
End Operator
Operator ComVB6PropRef.Cast() As Boolean
	Return Cast(Boolean, ComVB6RefRead(This))
End Operator
Operator ComVB6PropRef.Cast() As ComVal
	Return ComVB6RefRead(This)
End Operator
Operator ComVB6PropRef.Cast() As ComArg
	Return Cast(ComArg, ComVB6RefRead(This))
End Operator
Operator ComVB6PropRef.Cast() As IDispatch Ptr
	Return Cast(IDispatch Ptr, ComVB6RefRead(This))
End Operator

' VBA 2-D array property: arr = rng.Value / rng.Value = arr
' arr() is a ComVal array (1-based in both dimensions, see com.bi's Arr2D).
Function ComVB6GetArr2D(ByVal pDisp As IDispatch Ptr, ByRef mName As String, arr() As ComVal) As Boolean
	Dim r As VARIANT = Cast(VARIANT, ComVB6Get(pDisp, mName))
	If ((r.vt And VT_ARRAY) = 0) Then
		VariantClear(@r)
		Return False
	End If
	ComVariantToArr2D(r, arr())
	VariantClear(@r)
	Return True
End Function
Sub ComVB6PutArr(ByVal pDisp As IDispatch Ptr, ByRef mName As String, arr() As ComVal)
	Dim arrayPtr As SAFEARRAY Ptr = ComImpl.ComArrToPsa(arr())
	Dim arrayArg As ComArg = ComArg(arrayPtr)
	ComVB6Put(pDisp, mName, arrayArg)
End Sub

' VBA method call with an arbitrary number of positional arguments.
' Useful for long optional-argument lists (Word Find.Execute): pass ComMiss()
' or ComVB6Missing() for skipped middle parameters.
Function ComVB6CallArgs(ByVal pDisp As IDispatch Ptr, ByRef mName As String, callArgs() As ComArg) As ComVal
	Dim r As VARIANT
	VariantInit(@r)
	Dim lo As Long = LBound(callArgs)
	Dim hi As Long = UBound(callArgs)
	Dim argCount As Long = hi - lo + 1
	If argCount <= 0 Then
		ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, NULL, 0, @r)
		Return r
	End If
	If argCount > 32 Then argCount = 32
	Dim packed(0 To 31) As ComArg
	For idx As Long = 0 To argCount - 1
		packed(idx) = callArgs(lo + idx)
	Next
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @packed(0), argCount, @r)
	Return r
End Function

' ---- method call (0..4 arguments), result is a value ----
Function ComVB6Call0(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As ComVal
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, NULL, 0, @r)
	Return r
End Function
Function ComVB6Call Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 1, @r)
	Return r
End Function
Function ComVB6Call Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 2, @r)
	Return r
End Function
Function ComVB6Call Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(2) As ComArg = { a, b, c }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 3, @r)
	Return r
End Function
Function ComVB6Call Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg, ByVal d As ComArg) As ComVal
	Dim r As VARIANT
	Dim aa(3) As ComArg = { a, b, c, d }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 4, @r)
	Return r
End Function

' ---- child object returned by a property (0..2 arguments) ----
Function ComVB6Child Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As IDispatch Ptr
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, NULL, 0, @r)
	Return ComVB6Steal(r)
End Function
Function ComVB6Child Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 1, @r)
	Return ComVB6Steal(r)
End Function
Function ComVB6Child Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComVB6Invoke(pDisp, mName, DISPATCH_PROPERTYGET, @aa(0), 2, @r)
	Return ComVB6Steal(r)
End Function

' ---- child object returned by a method (0..4 arguments) ----
Function ComVB6CallObj0(ByVal pDisp As IDispatch Ptr, ByRef mName As String) As IDispatch Ptr
	Dim r As VARIANT
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, NULL, 0, @r)
	Return ComVB6Steal(r)
End Function
Function ComVB6CallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(0) As ComArg = { a }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 1, @r)
	Return ComVB6Steal(r)
End Function
Function ComVB6CallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(1) As ComArg = { a, b }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 2, @r)
	Return ComVB6Steal(r)
End Function
Function ComVB6CallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(2) As ComArg = { a, b, c }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 3, @r)
	Return ComVB6Steal(r)
End Function
Function ComVB6CallObj Overload(ByVal pDisp As IDispatch Ptr, ByRef mName As String, ByVal a As ComArg, ByVal b As ComArg, ByVal c As ComArg, ByVal d As ComArg) As IDispatch Ptr
	Dim r As VARIANT
	Dim aa(3) As ComArg = { a, b, c, d }
	ComVB6Invoke(pDisp, mName, DISPATCH_METHOD, @aa(0), 4, @r)
	Return ComVB6Steal(r)
End Function

' ============================================================================
' Wrapper boilerplate. Each wrapper holds one owned IDispatch reference; copying
' AddRef's it, the destructor releases it. Returning a wrapper by value is safe
' (FB 1.20 calls the copy constructor), which is what makes VB6 style chains
' such as sheet.Range("A1").Font.Bold = True work: the temporaries release their
' own reference while the COM property write already happened on the server.
'   ComVB6Decl(T) goes inside Type T, ComVB6Impl(T) goes at module level.
'   Constructor(T)(p As IDispatch Ptr) takes over the reference (no AddRef).
' Note: pass Cast(IDispatch Ptr, NULL) instead of plain NULL to avoid the
' copy-constructor overload being picked for a null pointer.
' ============================================================================
#macro ComVB6Decl(T)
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

#macro ComVB6Impl(T)
	Constructor T()
		disp = NULL
	End Constructor
	Constructor T(ByVal p As IDispatch Ptr)
		disp = p
	End Constructor
	Constructor T(ByRef cv As ComVal)
		disp = Cast(IDispatch Ptr, cv)
	End Constructor
	Constructor T(ByRef rhs As T)
		disp = rhs.disp
		If disp <> NULL Then disp->lpVtbl->AddRef(disp)
	End Constructor
	Operator T.Let(ByRef rhs As T)
		If (This.disp = rhs.disp) Then Return
		If This.disp <> NULL Then This.disp->lpVtbl->Release(This.disp)
		This.disp = rhs.disp
		If This.disp <> NULL Then This.disp->lpVtbl->AddRef(This.disp)
	End Operator
	Destructor T()
		If disp <> NULL Then disp->lpVtbl->Release(disp)
		disp = NULL
	End Destructor
	Sub T.Release()
		If disp <> NULL Then disp->lpVtbl->Release(disp)
		disp = NULL
	End Sub
	Property T.IsNull() As Boolean
		Return (disp = NULL)
	End Property
	Property T.Handle() As IDispatch Ptr
		Return disp
	End Property
	Function T.Create(ByRef progid As String) As Boolean
		Release()
		disp = ComVB6Create(progid)
		Return (disp <> NULL)
	End Function
	Function T.AttachRunning(ByRef pathName As String, ByRef progid As String) As Boolean
		Release()
		disp = ComVB6GetObject(pathName, progid)
		Return (disp <> NULL)
	End Function
	Sub T.SetNothing()
		Release()
	End Sub
	Property T.IsNothing() As Boolean
		Return (disp = NULL)
	End Property
	Property T.TypeName() As String
		Return ComVB6TypeName(disp)
	End Property
#endmacro

' ============================================================================
' VBA collection boilerplate: Count, Item(i)/Item("name") and For Each support.
'   ComVB6CollectionDecl(E) goes inside the collection Type (after ComVB6Decl),
'   ComVB6CollectionImpl(T, E) goes at module level (after ComVB6Impl).
' The element type E must be a ComVB6 wrapper (it needs the IDispatch Ptr ctor).
' ============================================================================
#macro ComVB6CollectionDecl(E)
	Declare Property Count() As Long
	Declare Property Item(ByVal idx As ComArg) As E
	Declare Function GetIterator() As ComVB6Iterator(Of E)
#endmacro

#macro ComVB6CollectionImpl(T, E)
	Property T.Count() As Long
		Return Cast(Long, ComVB6Get(disp, "Count"))
	End Property
	Property T.Item(ByVal idx As ComArg) As E
		Return E(ComVB6Child(disp, "Item", idx))
	End Property
	Function T.GetIterator() As ComVB6Iterator(Of E)
		Return ComVB6Iterator(Of E)(disp)
	End Function
#endmacro

' Set to False to force the Count / Item(i) walk for every collection (useful
' when a server exposes a broken or very slow IEnumVARIANT). Default True:
' VBA For Each semantics, i.e. _NewEnum / IEnumVARIANT first.
Dim Shared ComVB6UseEnumerator As Boolean = True

' ============================================================================
' VB6 "For Each ws In wb.Worksheets" support through the compiler's iterator
' protocol (GetIterator -> IsValid / Value / MoveNext).
'
' VBA For Each is built on the collection's _NewEnum / IEnumVARIANT, so that is
' tried first: it also covers collections without Count or a numeric Item(i)
' (Scripting.Dictionary, Folder.Files, ...). Servers without an enumerator fall
' back to the classic Count + Item(i) walk (1-based, the Office convention).
'
' For Each lowers to a hidden iterator variable and calls the copy constructor
' once, so every copy shares one reference-counted state object. The enumerator,
' the current VARIANT and the fallback collection reference are released exactly
' once, when the last copy dies.
' ============================================================================
Private Type ComVB6IterState
	refCount As Long
	enumPtr As IEnumVARIANT Ptr
	collDisp As IDispatch Ptr
	curVar As VARIANT
	hasCur As Boolean
	curIdx As Long
	maxIdx As Long
End Type

' Fetch the next element into the shared state (enumerator mode).
Private Sub ComVB6IterFetch(ByVal st As ComVB6IterState Ptr)
	If st = NULL Then Return
	VariantClear(@st->curVar)
	st->hasCur = False
	If st->enumPtr = NULL Then Return
	Dim fetched As ULONG = 0
	Dim hResult As HRESULT = st->enumPtr->lpVtbl->Next(st->enumPtr, 1, @st->curVar, @fetched)
	If (hResult = S_OK) AndAlso (fetched > 0) Then st->hasCur = True
End Sub

' Drop one reference to the shared state; dispose it with the last one.
Private Sub ComVB6IterRelease(ByVal st As ComVB6IterState Ptr)
	If st = NULL Then Return
	st->refCount -= 1
	If st->refCount > 0 Then Return
	VariantClear(@st->curVar)
	If st->enumPtr <> NULL Then st->enumPtr->lpVtbl->Release(st->enumPtr)
	If st->collDisp <> NULL Then st->collDisp->lpVtbl->Release(st->collDisp)
	Deallocate(st)
End Sub

Type ComVB6Iterator(Of T)
	Public:
		state As ComVB6IterState Ptr
		Declare Constructor()
		Declare Constructor(ByVal pColl As IDispatch Ptr)
		Declare Constructor(ByRef rhs As ComVB6Iterator(Of T))
		Declare Operator Let(ByRef rhs As ComVB6Iterator(Of T))
		Declare Destructor()
		Declare Function IsValid() As Boolean
		Declare Function Value() As T
		Declare Sub MoveNext()
End Type

Constructor ComVB6Iterator(Of T)()
	state = Cast(ComVB6IterState Ptr, CAllocate(SizeOf(ComVB6IterState)))
	If state = NULL Then Return
	state->refCount = 1
	VariantInit(@state->curVar)
End Constructor

Constructor ComVB6Iterator(Of T)(ByVal pColl As IDispatch Ptr)
	state = Cast(ComVB6IterState Ptr, CAllocate(SizeOf(ComVB6IterState)))
	If state = NULL Then Return
	state->refCount = 1
	VariantInit(@state->curVar)
	If pColl = NULL Then Return
	' VBA For Each: try IEnumVARIANT / _NewEnum first. A failed probe must not
	' look like a failed user call, so the error state is saved and restored.
	Dim savedErr As ComErrorInfo = ComLastError
	If ComVB6UseEnumerator Then state->enumPtr = ComEnumFromDisp(pColl)
	ComLastError = savedErr
	If state->enumPtr <> NULL Then
		ComVB6IterFetch(state)
		Return
	End If
	' Fallback: Count + Item(i) (1-based, Office collections).
	state->collDisp = pColl
	state->collDisp->lpVtbl->AddRef(state->collDisp)
	state->curIdx = 1
	Dim cntVal As ComVal = ComVB6Get(state->collDisp, "Count")
	state->maxIdx = Cast(Long, cntVal)
	state->hasCur = (state->curIdx <= state->maxIdx)
End Constructor

Constructor ComVB6Iterator(Of T)(ByRef rhs As ComVB6Iterator(Of T))
	state = rhs.state
	If state <> NULL Then state->refCount += 1
End Constructor

Operator ComVB6Iterator(Of T).Let(ByRef rhs As ComVB6Iterator(Of T))
	If (This.state = rhs.state) Then Return
	ComVB6IterRelease(This.state)
	This.state = rhs.state
	If This.state <> NULL Then This.state->refCount += 1
End Operator

Destructor ComVB6Iterator(Of T)()
	ComVB6IterRelease(state)
	state = NULL
End Destructor

Function ComVB6Iterator(Of T).IsValid() As Boolean
	Return (state <> NULL) AndAlso state->hasCur
End Function

Function ComVB6Iterator(Of T).Value() As T
	Dim itemDisp As IDispatch Ptr = NULL
	If state = NULL Then Return T(itemDisp)
	If state->enumPtr <> NULL Then
		Select Case state->curVar.vt
			Case VT_DISPATCH
				itemDisp = state->curVar.pdispVal
			Case VT_UNKNOWN
				state->curVar.punkVal->lpVtbl->QueryInterface(state->curVar.punkVal, @IID_IDispatch, @itemDisp)
		End Select
		' the shared VARIANT keeps owning its reference: AddRef for the wrapper
		If itemDisp <> NULL Then itemDisp->lpVtbl->AddRef(itemDisp)
		Return T(itemDisp)
	End If
	Return T(ComVB6Child(state->collDisp, "Item", state->curIdx))
End Function

Sub ComVB6Iterator(Of T).MoveNext()
	If state = NULL Then Return
	If state->enumPtr <> NULL Then
		ComVB6IterFetch(state)
	Else
		state->curIdx += 1
		state->hasCur = (state->curIdx <= state->maxIdx)
	End If
End Sub

#endif
