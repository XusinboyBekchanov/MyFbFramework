'###############################################################################
'#  ComLateGen.bi - type-library driven wrapper generator (VB6 "References")    #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  VB6 workflow: Project > References > pick a type library > the IDE generates#
'#  an early-bound interop wrapper > code uses strongly typed members.          #
'#  Here: run the generator once on a .tlb/.olb/.dll/.exe or a ProgID and       #
'#  #include the generated .bi. Members stay late-bound at runtime              #
'#  (IDispatch::Invoke), so nothing has to be installed at compile time, but    #
'#  the source reads like VB6:                                                 #
'#                                                                              #
'#    #include once "FlexCell.bi"                                               #
'#    Dim grid As FLX_IGrid                                                    #
'#    grid.Create("FlexCell.Grid")                ' Set g = CreateObject(..)   #
'#    grid.Rows = 10 : grid.Cols = 4              ' grid.Rows = 10             #
'#    grid.TextMatrix(1, 1) = "abc"               ' 2+ indexes: ComLatePropRef  #
'#    grid.Cell(1, 1).Text = "abc"                ' typed child objects        #
'#    grid.Column(1).Width = 140                                              #
'#    grid.AddItem("x", 3)                        ' optional args may be left  #
'#    If grid.Cell(1, 1).Locked Then ...          ' typed (Boolean) properties #
'#    grid.Cell(1, 2).CellType = cellCheckBox     ' typelib enums as constants #
'#    Print FLX_EventSignature("CellChange")      ' VB6 event signature        #
'#    ' hosted in a ComControl on a form:                                       #
'#    Dim g As VSF_IVSFlexGrid = ComControlWrap(VSF_IVSFlexGrid, ComControl1)#
'#                                                                              #
'#  Public API:                                                                 #
'#    ComLateGenFromTypeLib(tlbPath, outPath, prefix [, typeFilter [, maxTypes]])#
'#    ComLateGenFromProgId(progid, outPath, prefix [, typeFilter [, maxTypes]]) #
'#  typeFilter: comma separated type names to keep (empty = all dispinterfaces, #
'#  capped by maxTypes). Source (event) interfaces get a signature function     #
'#  (<prefix>_EventSignature) instead of a wrapper.                             #
'#                                                                              #
'#  How members are mapped (FB cannot forward-declare a UDT and an indexed      #
'#  property takes at most one index):                                         #
'#    - types are emitted in dependency order (groups over "returns" edges,     #
'#      best order inside a cycle), so a member returning another type of the   #
'#      library returns it typed; references to types outside the emitted set  #
'#      (IFontDisp, filtered out, backwards inside a cycle) come back as ComVal #
'#    - property, no / one index -> Property X / X(i) with getter and setter    #
'#    - property with two or more indexes -> Function X(i1, i2, ...) ByRef As   #
'#      ComLatePropRef: X(1, 1) = v writes, Cast(.., X(1, 1)) reads            #
'#    - [in] parameters keep their type, optional ones become ComArg = ComArg() #
'#    - [in, out] parameters become ByRef (ComRef), [out, retval] the result    #
'#    - enums become global Long constants (flexcpText, cellCheckBox, ...)     #
'###############################################################################
#ifndef __MFF_COMLATEGEN_BI__
#define __MFF_COMLATEGEN_BI__

#include once "mff/ComLate.bi"
#include once "mff/tlb.bi"

Private Const COMLATEGEN_MAXPARAMS As Long = 12      ' parameters tracked per member
Private Const COMLATEGEN_MAXTYPES As Long = 64       ' types the ordering tables hold
Private Const COMLATEGEN_MAXPROXYARGS As Long = 5    ' ComLateRefSetup() index count
Private Const COMLATEGEN_MAXMEMBERS As Long = 511    ' members tracked per type

' What a TYPEDESC describes (ComLateGenTypeInfo.kind)
Private Const COMLATEGEN_TVOID As Long = 0           ' no value
Private Const COMLATEGEN_TVALUE As Long = 1          ' native value (Long, String, ...)
Private Const COMLATEGEN_TOBJECT As Long = 2         ' interface pointer
Private Const COMLATEGEN_TANY As Long = 3            ' anything else: carried in a ComVal

' Member shapes
Private Const COMLATEGEN_SPROPPAIR As Long = 1       ' Property X / X(i), getter + setter
Private Const COMLATEGEN_SPROPGET As Long = 2        ' Property X / X(i), read only
Private Const COMLATEGEN_SPROPPUT As Long = 3        ' Property X / X(i), write only
Private Const COMLATEGEN_SPROXY As Long = 4          ' Function X(i1, i2, ...) ByRef As ComLatePropRef
Private Const COMLATEGEN_SFUNCTION As Long = 5       ' Function X(args) As T
Private Const COMLATEGEN_SSUB As Long = 6            ' Sub X(args)

' How a parameter is passed (ComLateGenParamMode)
Private Const COMLATEGEN_PVALUE As Long = 0          ' ByVal native value
Private Const COMLATEGEN_POPTIONAL As Long = 1       ' optional: ComArg, omitted when kind = 0
Private Const COMLATEGEN_PREFSCALAR As Long = 2      ' ByRef Long / Short / Single / Double / LongInt
Private Const COMLATEGEN_PREFBOOL As Long = 3        ' ByRef Boolean (VARIANT_BOOL slot)
Private Const COMLATEGEN_PREFSTR As Long = 4         ' ByRef String (BSTR slot)
Private Const COMLATEGEN_PREFVAR As Long = 5         ' ByRef Variant (VARIANT slot)
Private Const COMLATEGEN_POBJBYVAL As Long = 6       ' object pointer: passed ByVal as ComVal

Private Type ComLateGenTypeInfo
	kind As Long
	fbType As String        ' FreeBASIC type of the value
	vbType As String        ' type library spelling (signatures, comments)
	vtCode As Long          ' VARTYPE of a ByRef slot (ComRef)
	typeGuid As String      ' objects: GUID of the referenced type
	typeName As String      ' objects: name of the referenced type
	isByRef As Boolean      ' VT_PTR around a value: ByRef parameter
End Type

Private Type ComLateGenParam
	paramName As String     ' type library parameter name ("" when anonymous)
	ptype As ComLateGenTypeInfo
	isOptional As Boolean
	isRetval As Boolean
End Type

Private Type ComLateGenMember
	memberName As String
	safeName As String
	hasGet As Boolean
	getParamCount As Long
	getParam(0 To COMLATEGEN_MAXPARAMS) As ComLateGenParam
	getRet As ComLateGenTypeInfo
	hasPut As Boolean
	hasPutRef As Boolean
	putParamCount As Long
	putParam(0 To COMLATEGEN_MAXPARAMS) As ComLateGenParam
	hasFunc As Boolean
	funcParamCount As Long
	funcParam(0 To COMLATEGEN_MAXPARAMS) As ComLateGenParam
	funcRet As ComLateGenTypeInfo
End Type

' Ordering tables of the current run: gGenEdge(a, b) = selected type a has a
' member returning selected type b (b must be emitted first to be typed)
Private Dim Shared gGenEdge(0 To COMLATEGEN_MAXTYPES - 1, 0 To COMLATEGEN_MAXTYPES - 1) As Boolean
Private Dim Shared gGenEdgeDefault(0 To COMLATEGEN_MAXTYPES - 1, 0 To COMLATEGEN_MAXTYPES - 1) As Boolean
Private Dim Shared gGenReach(0 To COMLATEGEN_MAXTYPES - 1, 0 To COMLATEGEN_MAXTYPES - 1) As Boolean
Private Dim Shared gGenScc(0 To COMLATEGEN_MAXTYPES - 1) As Long

' ============================================================================
' Names
' ============================================================================
' Names that must never be generated: IUnknown / IDispatch vtable slots and the
' hidden enumerator (they are not callable through IDispatch::Invoke by name).
Private Function ComLateGenSkipName(ByVal rawName As String) As Boolean
	Dim skipList As String = ",queryinterface,addref,release,gettypeinfocount,gettypeinfo,getidsofnames,invoke,_newenum,"
	Return (InStr(skipList, "," & LCase(rawName) & ",") > 0)
End Function

' FB reserved words that cannot be used as a member/type identifier, plus the
' members every wrapper inherits from ComLateDecl() and the names used by the
' generated bodies.
Private Function ComLateGenIsReserved(ByVal rawName As String) As Boolean
	Dim wordList As String = ",type,error,print,input,line,loop,next,sub,function,end,if,then,as,dim,and,or,not,xor,mod,shl,shr,is,typeof,sizeof,integer,long,double,single,byte,static,shared,const,enum,union,declare,operator,property,constructor,destructor,public,private,namespace,using,with,select,case,exit,continue,for,each,in,to,step,while,do,until,return,let,cast,new,delete,this,base,null,true,false,"
	wordList &= ",system,system_,string,wstring,zstring,any,boolean,ubyte,ushort,ulong,ulongint,longint,uinteger,short,ptr,pointer,andalso,orelse,eqv,imp,rem,stop,wend,else,elseif,export,extern,once,ifdef,ifndef,endif,define,undef,include,macro,endmacro,assert,warn,gosub,resume,cdecl,stdcall,"
	wordList &= ",peek,poke,var,redim,erase,swap,event,rgb,min,max,loword,hiword,makeword,makelong,lobyte,hibyte,goto,len,mid,str,val,hex,oct,asc,chr,trim,ucase,lcase,abs,int,fix,sqr,rnd,space,instr,sgn,cvi,cvs,cvd,cvl,mki,mks,mkd,"
	wordList &= ",command,shell,environ,lof,eof,freefile,seek,loc,kill,dir,common,option,explicit,alias,lib,byval,byref,cptr,varptr,strptr,sadd,iif,dialogbox,messagebox,getmessage,sendmessage,postmessage,findwindow,getwindowtext,setwindowtext,getclassname,loadlibrary,getprocaddress,createwindow,registerclass,charupper,charlower,ischaralpha,getmodulehandle,getmodulefilename,getcommandline,getenvironmentvariable,setenvironmentvariable,getlasterror,setlasterror,gettickcount,gettemppath,getwindowsdirectory,getsystemdirectory,"
	wordList &= ",handle,release,isnull,create,attachrunning,setnothing,isnothing,typename,disp,"
	Return (InStr(wordList, "," & LCase(rawName) & ",") > 0)
End Function

Private Function ComLateGenIdent(ByVal rawName As String, ByVal applyAllCaps As Boolean = True) As String
	Dim resultName As String = ""
	For charIdx As Long = 1 To Len(rawName)
		Dim oneChar As String = Mid(rawName, charIdx, 1)
		Dim codeVal As Long = Asc(oneChar)
		Dim validChar As Boolean = (codeVal >= 48 AndAlso codeVal <= 57) OrElse _
			(codeVal >= 65 AndAlso codeVal <= 90) OrElse (codeVal >= 97 AndAlso codeVal <= 122) OrElse codeVal = 95
		If validChar Then resultName &= oneChar Else resultName &= "_"
	Next
	If Len(resultName) = 0 Then resultName = "Member"
	Dim firstCode As Long = Asc(Mid(resultName, 1, 1))
	If firstCode >= 48 AndAlso firstCode <= 57 Then resultName = "M" & resultName
	' ALL-CAPS names in a type library are usually C API / platform macros
	' (RGB, MIN, MAX, DIALOGBOXA, ...) that windows.bi #defines; suffix them
	' so the generated declarations cannot be expanded by the preprocessor.
	Dim allUpper As Boolean = True
	Dim hasLetter As Boolean = False
	For checkIdx As Long = 1 To Len(resultName)
		Dim checkCode As Long = Asc(Mid(resultName, checkIdx, 1))
		If checkCode >= 97 AndAlso checkCode <= 122 Then allUpper = False : Exit For
		If checkCode >= 65 AndAlso checkCode <= 90 Then hasLetter = True
	Next
	If applyAllCaps AndAlso allUpper AndAlso hasLetter Then resultName &= "_"
	' reserved names get "_" appended until the name is free (System -> System_
	' is the CRT function in crt/stdlib.bi, so it becomes System__)
	Do While ComLateGenIsReserved(resultName)
		resultName &= "_"
	Loop
	Return resultName
End Function

Private Function ComLateGenQuoted(ByVal rawText As String) As String
	Return Chr(34) & rawText & Chr(34)
End Function

Private Function ComLateGenInFilter(ByRef typeNameText As String, ByRef typeFilter As String) As Boolean
	If Len(Trim(typeFilter)) = 0 Then Return True
	Return (InStr("," & LCase(typeFilter) & ",", "," & LCase(typeNameText) & ",") > 0)
End Function

' Parameter name of a generated declaration: "arg" + the type library name
' (argRow, argFileName); always 4+ characters and never an FB built-in.
Private Function ComLateGenArgName(ByVal rawParam As String, ByVal slotIdx As Long) As String
	Dim cleanName As String = ""
	If (Len(Trim(rawParam)) > 0) Then cleanName = ComLateGenIdent(Trim(rawParam), False)
	If (Len(cleanName) = 0) Then cleanName = Str(slotIdx + 1)
	Return "arg" & cleanName
End Function

' Selection index of the type a reference points to (-1 when not listed);
' GUIDs match when both sides have a real one, names otherwise
Private Function ComLateGenMatchIndex(guidList() As String, nameList() As String, ByVal nCount As Long, ByRef refGuidText As String, ByRef refName As String) As Long
	Dim nullGuid As String = TlbGuidToStr(TlbNullGuid())
	Dim useGuid As Boolean = (Len(refGuidText) > 0) AndAlso (refGuidText <> nullGuid)
	Dim lowName As String = LCase(refName)
	For k As Long = 0 To nCount - 1
		If useGuid Then
			If (guidList(k) = refGuidText) Then Return k
		Else
			If (LCase(nameList(k)) = lowName) Then Return k
		End If
	Next
	Return -1
End Function

' ============================================================================
' TYPEDESC -> FreeBASIC type
' ============================================================================
Private Function ComLateGenOpenTypeInfo(ByVal pLib As ITypeLib Ptr, ByVal typeIdx As Long) As ITypeInfo Ptr
	Dim typeInfo As ITypeInfo Ptr = NULL
	If (pLib = NULL) Then Return NULL
	pLib->lpVtbl->GetTypeInfo(pLib, Cast(UINT, typeIdx), @typeInfo)
	Return typeInfo
End Function

Private Function ComLateGenRefInfo(ByVal refInfo As ITypeInfo Ptr, ByRef outName As String, ByRef outGuid As String, ByRef outKind As Long) As Boolean
	outName = "" : outGuid = "" : outKind = -1
	If (refInfo = NULL) Then Return False
	Dim pAttr As TYPEATTR Ptr = NULL
	Dim okFlag As Boolean = False
	If (refInfo->lpVtbl->GetTypeAttr(refInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
		outGuid = TlbGuidToStr(pAttr->guid)
		outKind = pAttr->typekind
		refInfo->lpVtbl->ReleaseTypeAttr(refInfo, pAttr)
		Dim bsName As BSTR = NULL
		If (refInfo->lpVtbl->GetDocumentation(refInfo, -1, @bsName, NULL, NULL, NULL) = S_OK) Then
			outName = TlbBstrToStr(bsName)
			If (bsName <> NULL) Then SysFreeString(bsName)
		End If
		okFlag = True
	End If
	Return okFlag
End Function

Private Sub ComLateGenResolveType(typeLib As ComTypeLib, ByVal typeInfo As ITypeInfo Ptr, ByVal typeDesc As TYPEDESC Ptr, ByRef info As ComLateGenTypeInfo)
	info.kind = COMLATEGEN_TANY
	info.fbType = "ComVal"
	info.vbType = "Variant"
	info.vtCode = VT_VARIANT
	info.typeGuid = ""
	info.typeName = ""
	info.isByRef = False
	If (typeDesc = NULL) Then
		info.kind = COMLATEGEN_TVOID : info.fbType = "" : info.vbType = "" : info.vtCode = VT_EMPTY
		Exit Sub
	End If
	Dim elemDesc As TYPEDESC Ptr = NULL
	Select Case As Const typeDesc->vt
	Case VT_PTR
		elemDesc = typeDesc->lptdesc
		If (elemDesc = NULL) Then Exit Sub
		ComLateGenResolveType(typeLib, typeInfo, elemDesc, info)
		' a pointer to an interface is the interface value itself; a pointer
		' to anything else is a ByRef parameter
		Select Case As Const elemDesc->vt
		Case VT_USERDEFINED, VT_DISPATCH, VT_UNKNOWN
			If (info.kind <> COMLATEGEN_TOBJECT) Then info.isByRef = True
		Case Else
			info.isByRef = True
		End Select
		Return
	Case VT_USERDEFINED
		Dim refInfo As ITypeInfo Ptr = NULL
		If (typeInfo <> NULL) AndAlso (typeInfo->lpVtbl->GetRefTypeInfo(typeInfo, typeDesc->hreftype, @refInfo) = S_OK) AndAlso (refInfo <> NULL) Then
			Dim refName As String = ""
			Dim refGuidText As String = ""
			Dim refKind As Long = -1
			ComLateGenRefInfo(refInfo, refName, refGuidText, refKind)
			Select Case refKind
			Case TKIND_ENUM
				info.kind = COMLATEGEN_TVALUE : info.fbType = "Long" : info.vbType = refName : info.vtCode = VT_I4
			Case TKIND_DISPATCH, TKIND_INTERFACE, TKIND_COCLASS
				info.kind = COMLATEGEN_TOBJECT : info.fbType = "ComVal" : info.vbType = refName
				info.typeGuid = refGuidText : info.typeName = refName
			Case TKIND_ALIAS
				Dim pAttr As TYPEATTR Ptr = NULL
				If (refInfo->lpVtbl->GetTypeAttr(refInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
					Dim aliasInfo As ComLateGenTypeInfo
					ComLateGenResolveType(typeLib, refInfo, @pAttr->tdescAlias, aliasInfo)
					info.kind = aliasInfo.kind : info.fbType = aliasInfo.fbType
					info.vtCode = aliasInfo.vtCode
					info.typeGuid = aliasInfo.typeGuid : info.typeName = aliasInfo.typeName
					info.vbType = refName
					refInfo->lpVtbl->ReleaseTypeAttr(refInfo, pAttr)
				End If
			End Select
			refInfo->lpVtbl->Release(refInfo)
		End If
		Return
	Case VT_DISPATCH, VT_UNKNOWN
		info.kind = COMLATEGEN_TOBJECT : info.fbType = "ComVal" : info.vbType = "IDispatch" : info.typeName = "IDispatch"
		Return
	Case VT_VOID, VT_HRESULT
		info.kind = COMLATEGEN_TVOID : info.fbType = "" : info.vbType = "" : info.vtCode = VT_EMPTY
		Return
	End Select
	info.kind = COMLATEGEN_TVALUE
	info.vtCode = typeDesc->vt
	Select Case As Const typeDesc->vt
	Case VT_I2, VT_UI2
		info.fbType = "Integer" : info.vbType = "Integer"
	Case VT_I4, VT_INT, VT_UINT, VT_UI4, VT_ERROR
		info.fbType = "Long" : info.vbType = "Long"
	Case VT_UI1
		info.fbType = "Long" : info.vbType = "Byte"
	Case VT_R4
		info.fbType = "Single" : info.vbType = "Single"
	Case VT_R8
		info.fbType = "Double" : info.vbType = "Double"
	Case VT_DATE
		info.fbType = "Double" : info.vbType = "Date"
	Case VT_BOOL
		info.fbType = "Boolean" : info.vbType = "Boolean"
	Case VT_BSTR
		info.fbType = "String" : info.vbType = "String"
	Case VT_I8, VT_UI8
		info.fbType = "LongInt" : info.vbType = "LongLong"
	Case VT_CY
		info.fbType = "ComVal" : info.vbType = "Currency"
	Case VT_SAFEARRAY, VT_CARRAY
		info.fbType = "ComVal" : info.vbType = "Variant()"
	Case Else
		info.fbType = "ComVal" : info.vbType = "Variant"
	End Select
End Sub

' ============================================================================
' FUNCDESC -> member description
' ============================================================================
' Reads the parameters of one FUNCDESC into params(); returns how many were stored
Private Function ComLateGenReadParams(typeLib As ComTypeLib, ByVal typeInfo As ITypeInfo Ptr, ByVal funcDesc As FUNCDESC Ptr, ByVal memid As Long, params(Any) As ComLateGenParam, ByVal maxParams As Long) As Long
	Dim namesBuf(0 To COMLATEGEN_MAXPARAMS + 1) As BSTR
	Dim nNames As UINT = 0
	If (typeInfo->lpVtbl->GetNames(typeInfo, memid, @namesBuf(0), COMLATEGEN_MAXPARAMS + 2, @nNames) <> S_OK) Then nNames = 0
	Dim storedCount As Long = 0
	Do While (storedCount < funcDesc->cParams) AndAlso (storedCount < maxParams)
		Dim edPtr As ELEMDESC Ptr = @funcDesc->lprgelemdescParam[storedCount]
		With params(storedCount)
			ComLateGenResolveType(typeLib, typeInfo, @edPtr->tdesc, .ptype)
			.isOptional = ((edPtr->paramdesc.wParamFlags And PARAMFLAG_FOPT) <> 0)
			.isRetval = ((edPtr->paramdesc.wParamFlags And PARAMFLAG_FRETVAL) <> 0)
			.paramName = ""
			If (storedCount + 1 < nNames) Then .paramName = TlbBstrToStr(namesBuf(storedCount + 1))
		End With
		storedCount += 1
	Loop
	For k As Long = 0 To nNames - 1
		If (namesBuf(k) <> NULL) Then SysFreeString(namesBuf(k))
	Next
	Return storedCount
End Function

' Fills the GET / PUT / FUNC part of mbr that funcDesc describes (members with
' the same name share one ComLateGenMember; the first description of each kind wins)
Private Sub ComLateGenLoadMember(typeLib As ComTypeLib, ByVal typeInfo As ITypeInfo Ptr, ByVal funcDesc As FUNCDESC Ptr, ByVal memid As Long, ByRef mbr As ComLateGenMember)
	Select Case As Const funcDesc->invkind
	Case INVOKE_PROPERTYGET
		If (mbr.hasGet) Then Exit Sub
		mbr.hasGet = True
		mbr.getParamCount = ComLateGenReadParams(typeLib, typeInfo, funcDesc, memid, mbr.getParam(), COMLATEGEN_MAXPARAMS)
		ComLateGenResolveType(typeLib, typeInfo, @funcDesc->elemdescFunc.tdesc, mbr.getRet)
	Case INVOKE_PROPERTYPUT, INVOKE_PROPERTYPUTREF
		If (funcDesc->invkind = INVOKE_PROPERTYPUTREF) Then mbr.hasPutRef = True
		If (mbr.hasPut) Then Exit Sub
		mbr.hasPut = True
		mbr.putParamCount = ComLateGenReadParams(typeLib, typeInfo, funcDesc, memid, mbr.putParam(), COMLATEGEN_MAXPARAMS)
	Case INVOKE_FUNC
		If (mbr.hasFunc) Then Exit Sub
		mbr.hasFunc = True
		Dim rawCount As Long = ComLateGenReadParams(typeLib, typeInfo, funcDesc, memid, mbr.funcParam(), COMLATEGEN_MAXPARAMS)
		ComLateGenResolveType(typeLib, typeInfo, @funcDesc->elemdescFunc.tdesc, mbr.funcRet)
		' C style declaration HRESULT Foo(..., [out, retval] T* pVal): the last
		' parameter is the function result
		If (mbr.funcRet.kind = COMLATEGEN_TVOID) AndAlso (rawCount > 0) Then
			If (mbr.funcParam(rawCount - 1).isRetval = True) Then
				mbr.funcRet = mbr.funcParam(rawCount - 1).ptype
				mbr.funcRet.isByRef = False
				rawCount -= 1
			End If
		End If
		mbr.funcParamCount = rawCount
	End Select
End Sub

' ============================================================================
' Parameter lists
' ============================================================================
Private Function ComLateGenParamMode(paramInfo As ComLateGenParam) As Long
	If (paramInfo.ptype.isByRef) Then
		Select Case paramInfo.ptype.fbType
		Case "Long", "Integer", "Single", "Double", "LongInt" : Return COMLATEGEN_PREFSCALAR
		Case "Boolean" : Return COMLATEGEN_PREFBOOL
		Case "String" : Return COMLATEGEN_PREFSTR
		Case "ComVal" : Return IIf(paramInfo.ptype.kind = COMLATEGEN_TANY, COMLATEGEN_PREFVAR, COMLATEGEN_POBJBYVAL)
		End Select
		Return COMLATEGEN_POBJBYVAL
	End If
	If (paramInfo.isOptional) Then Return COMLATEGEN_POPTIONAL
	Return COMLATEGEN_PVALUE
End Function

Private Function ComLateGenVtName(ByVal vtCode As Long) As String
	Select Case As Const vtCode
	Case VT_I2 : Return "VT_I2"
	Case VT_I4, VT_INT : Return "VT_I4"
	Case VT_R4 : Return "VT_R4"
	Case VT_R8 : Return "VT_R8"
	Case VT_I8 : Return "VT_I8"
	Case VT_BOOL : Return "VT_BOOL"
	Case VT_BSTR : Return "VT_BSTR"
	Case VT_UI1 : Return "VT_UI1"
	Case VT_UI2 : Return "VT_UI2"
	Case VT_UI4, VT_UINT : Return "VT_UI4"
	Case VT_UI8 : Return "VT_UI8"
	Case VT_CY : Return "VT_CY"
	Case VT_DATE : Return "VT_DATE"
	Case Else : Return "VT_VARIANT"
	End Select
End Function

' Declaration text of one parameter
Private Function ComLateGenParamDecl(paramInfo As ComLateGenParam, ByVal slotIdx As Long) As String
	Dim argTxt As String = ComLateGenArgName(paramInfo.paramName, slotIdx)
	Select Case ComLateGenParamMode(paramInfo)
	Case COMLATEGEN_POPTIONAL
		Return "ByVal " & argTxt & " As ComArg = ComArg()"
	Case COMLATEGEN_PREFSCALAR
		If paramInfo.ptype.fbType = "Integer" Then Return "ByRef " & argTxt & " As Short"
		Return "ByRef " & argTxt & " As " & paramInfo.ptype.fbType
	Case COMLATEGEN_PREFBOOL
		Return "ByRef " & argTxt & " As Boolean"
	Case COMLATEGEN_PREFSTR
		Return "ByRef " & argTxt & " As String"
	Case COMLATEGEN_PREFVAR
		Return "ByRef " & argTxt & " As ComVal"
	Case Else
		Dim valType As String = paramInfo.ptype.fbType
		If (valType = "Integer") Then valType = "Long"
		Return "ByVal " & argTxt & " As " & valType
	End Select
End Function

Private Function ComLateGenParamList(params(Any) As ComLateGenParam, ByVal nCount As Long) As String
	Dim listText As String = ""
	For pIdx As Long = 0 To nCount - 1
		If (Len(listText) > 0) Then listText &= ", "
		listText &= ComLateGenParamDecl(params(pIdx), pIdx)
	Next
	Return listText
End Function

' Index list of a ComLatePropRef function: FreeBASIC parses f(x) = v with a
' single argument as a comparison, so the first two indexes are always required
Private Function ComLateGenProxyList(params(Any) As ComLateGenParam, ByVal nCount As Long) As String
	Dim listText As String = ""
	For pIdx As Long = 0 To nCount - 1
		If (Len(listText) > 0) Then listText &= ", "
		Dim declText As String = ComLateGenParamDecl(params(pIdx), pIdx)
		If (pIdx < 2) AndAlso (ComLateGenParamMode(params(pIdx)) = COMLATEGEN_POPTIONAL) Then
			declText = "ByVal " & ComLateGenArgName(params(pIdx).paramName, pIdx) & " As ComVal"
		End If
		listText &= declText
	Next
	Return listText
End Function

' ComVal -> fbType
Private Function ComLateGenCast(ByVal fbType As String, ByVal exprText As String) As String
	Select Case fbType
	Case "ComVal" : Return exprText
	Case "Integer" : Return "Cast(Integer, Cast(Long, " & exprText & "))"
	Case Else : Return "Cast(" & fbType & ", " & exprText & ")"
	End Select
End Function

' Copies the parameter list a shape works on into params() and returns its count
Private Function ComLateGenPickParams(ByRef mbr As ComLateGenMember, ByVal shape As Long, ByVal flags As Long, params(Any) As ComLateGenParam) As Long
	Dim nCount As Long = 0
	Dim fromFunc As Boolean = False
	Dim fromPut As Boolean = False
	Select Case As Const shape
	Case COMLATEGEN_SPROPPUT
		fromPut = True
		nCount = mbr.putParamCount - 1
	Case COMLATEGEN_SFUNCTION, COMLATEGEN_SSUB
		If (flags = DISPATCH_METHOD) Then
			fromFunc = True
			nCount = mbr.funcParamCount
		Else
			nCount = mbr.getParamCount
		End If
	Case COMLATEGEN_SPROXY
		If (mbr.hasGet) Then
			nCount = mbr.getParamCount
		Else
			fromPut = True
			nCount = mbr.putParamCount - 1
		End If
	Case Else
		nCount = mbr.getParamCount
	End Select
	For pIdx As Long = 0 To nCount - 1
		If (fromFunc) Then
			params(pIdx) = mbr.funcParam(pIdx)
		ElseIf (fromPut) Then
			params(pIdx) = mbr.putParam(pIdx)
		Else
			params(pIdx) = mbr.getParam(pIdx)
		End If
	Next
	' FreeBASIC rejects optional parameters on properties: the index of a
	' Property X(i) is always required (read-only ones become a Function)
	If (shape = COMLATEGEN_SPROPPAIR) OrElse (shape = COMLATEGEN_SPROPPUT) Then
		If (nCount > 0) Then params(0).isOptional = False
	End If
	Return nCount
End Function

' The result of a read: a typed wrapper around the child object, or a cast value
Private Function ComLateGenResultExpr(ByRef retWrap As String, retInfo As ComLateGenTypeInfo, ByVal objExpr As String, ByVal valExpr As String) As String
	If (Len(retWrap) > 0) Then Return retWrap & "(" & objExpr & ")"
	Return ComLateGenCast(retInfo.fbType, valExpr)
End Function

' The setter argument as handed to ComLatePut
Private Function ComLateGenValueExpr(valueParam As ComLateGenParam) As String
	If (valueParam.ptype.fbType = "ComVal") Then Return "Cast(ComArg, valueArg)"
	Return "valueArg"
End Function

Private Function ComLateGenValueType(valueParam As ComLateGenParam) As String
	Dim valType As String = valueParam.ptype.fbType
	If (valType = "Integer") Then valType = "Long"
	Return valType
End Function

' Writes the lines that fill packed() with params(0..nCount-1); the lines that
' copy ByRef results back are returned in postText
Private Sub ComLateGenEmitPack(ByVal fileHandle As Long, params(Any) As ComLateGenParam, ByVal nCount As Long, ByRef postText As String)
	For pIdx As Long = 0 To nCount - 1
		Dim argTxt As String = ComLateGenArgName(params(pIdx).paramName, pIdx)
		Select Case ComLateGenParamMode(params(pIdx))
		Case COMLATEGEN_PVALUE
			If (params(pIdx).ptype.fbType = "ComVal") Then
				Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = Cast(ComArg, " & argTxt & ") : nPacked += 1"
			Else
				Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = ComArg(" & argTxt & ") : nPacked += 1"
			End If
		Case COMLATEGEN_POPTIONAL
			'an omitted optional argument keeps its slot (VT_ERROR / DISP_E_PARAMNOTFOUND)
			'so a later supplied one is not shifted into its position; the argument
			'count ends at the last supplied parameter
			Print #fileHandle, Chr(9) & "If " & argTxt & ".kind <> 0 Then packed(" & Str(pIdx) & ") = " & argTxt & " : nPacked = " & Str(pIdx + 1) & " Else packed(" & Str(pIdx) & ") = ComMiss()"
		Case COMLATEGEN_PREFSCALAR
			Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = ComRef(@" & argTxt & ", " & ComLateGenVtName(params(pIdx).ptype.vtCode) & ") : nPacked += 1"
		Case COMLATEGEN_PREFBOOL
			Print #fileHandle, Chr(9) & "Dim refB" & Str(pIdx) & " As Short = IIf(" & argTxt & ", -1, 0)"
			Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = ComRef(@refB" & Str(pIdx) & ", VT_BOOL) : nPacked += 1"
			postText &= Chr(9) & argTxt & " = (refB" & Str(pIdx) & " <> 0)" & Chr(10)
		Case COMLATEGEN_PREFSTR
			Print #fileHandle, Chr(9) & "Dim refS" & Str(pIdx) & " As BSTR = TlbStrToBstr(" & argTxt & ")"
			Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = ComRef(@refS" & Str(pIdx) & ", VT_BSTR) : nPacked += 1"
			postText &= Chr(9) & "If refS" & Str(pIdx) & " <> NULL Then " & argTxt & " = TlbBstrToStr(refS" & Str(pIdx) & ") : SysFreeString(refS" & Str(pIdx) & ")" & Chr(10)
		Case COMLATEGEN_PREFVAR
			Print #fileHandle, Chr(9) & "Dim refV" & Str(pIdx) & " As VARIANT = Cast(VARIANT, " & argTxt & ")"
			Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = ComRef(@refV" & Str(pIdx) & ", VT_VARIANT) : nPacked += 1"
			postText &= Chr(9) & argTxt & " = refV" & Str(pIdx) & " : VariantClear(@refV" & Str(pIdx) & ")" & Chr(10)
		Case Else
			Print #fileHandle, Chr(9) & "packed(" & Str(pIdx) & ") = Cast(ComArg, " & argTxt & ") : nPacked += 1"
		End Select
	Next
End Sub

' ============================================================================
' Member declarations / bodies
' ============================================================================
Private Sub ComLateGenEmitDecl(ByVal fileHandle As Long, ByRef mbr As ComLateGenMember, ByVal shape As Long, ByRef retWrap As String, ByVal flags As Long)
	Dim workParams(0 To COMLATEGEN_MAXPARAMS - 1) As ComLateGenParam
	Dim nCount As Long = ComLateGenPickParams(mbr, shape, flags, workParams())
	Dim headText As String = Chr(9) & "Declare Property " & mbr.safeName & "("
	Dim idxText As String = ComLateGenParamList(workParams(), nCount)
	Dim resType As String = IIf(Len(retWrap) > 0, retWrap, mbr.getRet.fbType)
	Select Case As Const shape
	Case COMLATEGEN_SPROPPAIR, COMLATEGEN_SPROPGET
		Print #fileHandle, headText & idxText & ") As " & resType
		If (shape = COMLATEGEN_SPROPPAIR) Then
			Print #fileHandle, headText & idxText & IIf(Len(idxText) > 0, ", ", "") & "ByVal valueArg As " & ComLateGenValueType(mbr.putParam(mbr.putParamCount - 1)) & ")"
		End If
	Case COMLATEGEN_SPROPPUT
		Print #fileHandle, headText & idxText & IIf(nCount > 0, ", ", "") & "ByVal valueArg As " & ComLateGenValueType(mbr.putParam(mbr.putParamCount - 1)) & ")"
	Case COMLATEGEN_SPROXY
		Print #fileHandle, Chr(9) & "Declare Function " & mbr.safeName & "(" & ComLateGenProxyList(workParams(), nCount) & ") ByRef As ComLatePropRef"
	Case COMLATEGEN_SSUB
		Print #fileHandle, Chr(9) & "Declare Sub " & mbr.safeName & "(" & idxText & ")"
	Case COMLATEGEN_SFUNCTION
		Print #fileHandle, Chr(9) & "Declare Function " & mbr.safeName & "(" & idxText & ") As " & IIf(Len(retWrap) > 0, retWrap, IIf(flags = DISPATCH_METHOD, mbr.funcRet.fbType, mbr.getRet.fbType))
	End Select
End Sub

Private Sub ComLateGenEmitBody(ByVal fileHandle As Long, ByRef wrapName As String, ByRef mbr As ComLateGenMember, ByVal shape As Long, ByRef retWrap As String, ByVal flags As Long)
	Dim workParams(0 To COMLATEGEN_MAXPARAMS - 1) As ComLateGenParam
	Dim nCount As Long = ComLateGenPickParams(mbr, shape, flags, workParams())
	Dim quotedName As String = ComLateGenQuoted(mbr.memberName)
	Dim postText As String = ""
	Dim retInfo As ComLateGenTypeInfo
	Dim resType As String
	Dim idxText As String = ComLateGenParamList(workParams(), nCount)
	Dim argTxt As String
	Dim noIdxExpr As String
	Dim idxExpr As String
	Dim valExpr As String
	Dim putFunc As String
	Dim putCount As Long = mbr.putParamCount
	Dim proxyHead As String
	Dim setupArgs As String = ""
	Dim isSub As Boolean = (shape = COMLATEGEN_SSUB)
	Dim callFlags As String = IIf(flags = DISPATCH_METHOD, "DISPATCH_METHOD", "DISPATCH_PROPERTYGET")
	Dim callFunc As String = IIf(flags = DISPATCH_METHOD, "ComLateCallN", "ComLateGetN")
	Dim callFunc0 As String = IIf(flags = DISPATCH_METHOD, "ComLateCall0", "ComLateGet")
	Dim callExpr As String
	Dim objExpr As String
	Dim funcHead As String
	Select Case As Const shape
	Case COMLATEGEN_SPROPPAIR, COMLATEGEN_SPROPGET
		retInfo = mbr.getRet
		resType = IIf(Len(retWrap) > 0, retWrap, retInfo.fbType)
		Print #fileHandle, "Property " & wrapName & "." & mbr.safeName & "(" & idxText & ") As " & resType
		If (nCount = 0) Then
			Print #fileHandle, Chr(9) & "Return " & ComLateGenResultExpr(retWrap, retInfo, "ComLateChild(disp, " & quotedName & ")", "ComLateGet(disp, " & quotedName & ")")
		Else
			argTxt = ComLateGenArgName(workParams(0).paramName, 0)
			noIdxExpr = ComLateGenResultExpr(retWrap, retInfo, "ComLateChild(disp, " & quotedName & ")", "ComLateGet(disp, " & quotedName & ")")
			idxExpr = ComLateGenResultExpr(retWrap, retInfo, "ComLateChild(disp, " & quotedName & ", " & argTxt & ")", "ComLateGet(disp, " & quotedName & ", " & argTxt & ")")
			If (ComLateGenParamMode(workParams(0)) = COMLATEGEN_POPTIONAL) Then
				Print #fileHandle, Chr(9) & "If " & argTxt & ".kind = 0 Then"
				Print #fileHandle, Chr(9) & Chr(9) & "Return " & noIdxExpr
				Print #fileHandle, Chr(9) & "Else"
				Print #fileHandle, Chr(9) & Chr(9) & "Return " & idxExpr
				Print #fileHandle, Chr(9) & "End If"
			Else
				Print #fileHandle, Chr(9) & "Return " & idxExpr
			End If
		End If
		Print #fileHandle, "End Property"
		If (shape = COMLATEGEN_SPROPGET) Then Exit Sub
		' the setter of a pair: same index list + valueArg
		idxText = ""
		If (putCount = 2) Then idxText = ComLateGenParamDecl(mbr.putParam(0), 0) & ", "
		valExpr = ComLateGenValueExpr(mbr.putParam(putCount - 1))
		putFunc = "ComLatePut"
		If (mbr.hasPutRef) AndAlso (mbr.putParam(putCount - 1).ptype.kind = COMLATEGEN_TOBJECT) Then putFunc = "ComLatePutRef"
		Print #fileHandle, "Property " & wrapName & "." & mbr.safeName & "(" & idxText & "ByVal valueArg As " & ComLateGenValueType(mbr.putParam(putCount - 1)) & ")"
		If (putCount = 1) Then
			Print #fileHandle, Chr(9) & putFunc & "(disp, " & quotedName & ", " & valExpr & ")"
		Else
			argTxt = ComLateGenArgName(mbr.putParam(0).paramName, 0)
			If (ComLateGenParamMode(mbr.putParam(0)) = COMLATEGEN_POPTIONAL) Then
				Print #fileHandle, Chr(9) & "If " & argTxt & ".kind = 0 Then"
				Print #fileHandle, Chr(9) & Chr(9) & putFunc & "(disp, " & quotedName & ", " & valExpr & ")"
				Print #fileHandle, Chr(9) & "Else"
				Print #fileHandle, Chr(9) & Chr(9) & putFunc & "(disp, " & quotedName & ", " & argTxt & ", " & valExpr & ")"
				Print #fileHandle, Chr(9) & "End If"
			Else
				Print #fileHandle, Chr(9) & putFunc & "(disp, " & quotedName & ", " & argTxt & ", " & valExpr & ")"
			End If
		End If
		Print #fileHandle, "End Property"
	Case COMLATEGEN_SPROPPUT
		valExpr = ComLateGenValueExpr(mbr.putParam(putCount - 1))
		putFunc = "ComLatePut"
		If (mbr.hasPutRef) AndAlso (mbr.putParam(putCount - 1).ptype.kind = COMLATEGEN_TOBJECT) Then putFunc = "ComLatePutRef"
		Print #fileHandle, "Property " & wrapName & "." & mbr.safeName & "(" & idxText & IIf(nCount > 0, ", ", "") & "ByVal valueArg As " & ComLateGenValueType(mbr.putParam(putCount - 1)) & ")"
		If (nCount = 0) Then
			Print #fileHandle, Chr(9) & putFunc & "(disp, " & quotedName & ", " & valExpr & ")"
		Else
			Print #fileHandle, Chr(9) & putFunc & "(disp, " & quotedName & ", " & ComLateGenArgName(workParams(0).paramName, 0) & ", " & valExpr & ")"
		End If
		Print #fileHandle, "End Property"
	Case COMLATEGEN_SPROXY
		proxyHead = "Function " & wrapName & "." & mbr.safeName & "(" & ComLateGenProxyList(workParams(), nCount) & ") ByRef As ComLatePropRef"
		For pIdx As Long = 0 To nCount - 1
			setupArgs &= ", " & ComLateGenArgName(workParams(pIdx).paramName, pIdx)
		Next
		Print #fileHandle, proxyHead
		Print #fileHandle, Chr(9) & "ComLateRefSetup(ref" & mbr.safeName & ", disp, " & quotedName & setupArgs & ")"
		Print #fileHandle, Chr(9) & "Return ref" & mbr.safeName
		Print #fileHandle, "End Function"
	Case COMLATEGEN_SSUB, COMLATEGEN_SFUNCTION
		If (flags = DISPATCH_METHOD) Then
			retInfo = mbr.funcRet
		Else
			retInfo = mbr.getRet
		End If
		resType = IIf(Len(retWrap) > 0, retWrap, retInfo.fbType)
		funcHead = IIf(isSub, "Sub ", "Function ") & wrapName & "." & mbr.safeName & "(" & idxText & ")"
		If (Not isSub) Then funcHead &= " As " & resType
		Print #fileHandle, funcHead
		If (nCount = 0) Then
			If (isSub) Then
				Print #fileHandle, Chr(9) & callFunc0 & "(disp, " & quotedName & ")"
			Else
				Print #fileHandle, Chr(9) & "Return " & ComLateGenResultExpr(retWrap, retInfo, "ComLateObjN(disp, " & quotedName & ", " & callFlags & ", NULL, 0)", callFunc0 & "(disp, " & quotedName & ")")
			End If
		Else
			Print #fileHandle, Chr(9) & "Dim packed(0 To " & Str(nCount - 1) & ") As ComArg"
			Print #fileHandle, Chr(9) & "Dim nPacked As Long = 0"
			ComLateGenEmitPack(fileHandle, workParams(), nCount, postText)
			callExpr = callFunc & "(disp, " & quotedName & ", @packed(0), nPacked)"
			objExpr = "ComLateObjN(disp, " & quotedName & ", " & callFlags & ", @packed(0), nPacked)"
			If (Len(postText) = 0) Then
				If (isSub) Then
					Print #fileHandle, Chr(9) & callExpr
				Else
					Print #fileHandle, Chr(9) & "Return " & ComLateGenResultExpr(retWrap, retInfo, objExpr, callExpr)
				End If
			Else
				postText = Left(postText, Len(postText) - 1)
				If (isSub) Then
					Print #fileHandle, Chr(9) & callExpr
					Print #fileHandle, postText
				ElseIf (Len(retWrap) > 0) Then
					Print #fileHandle, Chr(9) & "Dim resObj As IDispatch Ptr = " & objExpr
					Print #fileHandle, postText
					Print #fileHandle, Chr(9) & "Return " & retWrap & "(resObj)"
				Else
					Print #fileHandle, Chr(9) & "Dim resVal As ComVal = " & callExpr
					Print #fileHandle, postText
					Print #fileHandle, Chr(9) & "Return " & ComLateGenCast(retInfo.fbType, "resVal")
				End If
			End If
		End If
		Print #fileHandle, IIf(isSub, "End Sub", "End Function")
	End Select
End Sub

' ============================================================================
' Emission order: groups over "a returns b" edges, dependencies first.
' Inside a group (a cycle) every order is tried and the one that leaves the
' fewest object returns untyped wins; default members (dispid 0 / FDEFAULTBIND)
' count 100 so Item(i) stays typed before Nodes does.
' ============================================================================
Private Function ComLateGenOrderCost(perm() As Long, ByVal nCount As Long) As Long
	Dim totalCost As Long = 0
	For pIdx As Long = 0 To nCount - 1
		For qIdx As Long = pIdx + 1 To nCount - 1
			If gGenEdge(perm(pIdx), perm(qIdx)) Then
				totalCost += IIf(gGenEdgeDefault(perm(pIdx), perm(qIdx)), 100, 1)
			End If
		Next
	Next
	Return totalCost
End Function

Private Sub ComLateGenBestOrder(memList() As Long, ByVal nCount As Long, bestOrder() As Long)
	For pIdx As Long = 0 To nCount - 1
		bestOrder(pIdx) = memList(pIdx)
	Next
	If (nCount > 7) Then Exit Sub
	Dim perm(0 To 7) As Long
	Dim ctr(0 To 7) As Long
	For pIdx As Long = 0 To nCount - 1
		perm(pIdx) = memList(pIdx)
	Next
	Dim bestCost As Long = ComLateGenOrderCost(perm(), nCount)
	Dim curIdx As Long = 1
	While (curIdx < nCount)
		If (ctr(curIdx) < curIdx) Then
			Swap perm(IIf((curIdx Mod 2) = 0, 0, ctr(curIdx))), perm(curIdx)
			Dim curCost As Long = ComLateGenOrderCost(perm(), nCount)
			If (curCost < bestCost) Then
				bestCost = curCost
				For pIdx As Long = 0 To nCount - 1
					bestOrder(pIdx) = perm(pIdx)
				Next
			End If
			ctr(curIdx) += 1
			curIdx = 1
		Else
			ctr(curIdx) = 0
			curIdx += 1
		End If
	Wend
End Sub

' selPos(k) receives the emission position of selected type k
Private Sub ComLateGenBuildOrder(typeLib As ComTypeLib, selIdx() As Long, ByVal selCount As Long, selGuid() As String, selName() As String, selPos() As Long)
	Dim nCount As Long = selCount
	For aIdx As Long = 0 To COMLATEGEN_MAXTYPES - 1
		For bIdx As Long = 0 To COMLATEGEN_MAXTYPES - 1
			gGenEdge(aIdx, bIdx) = False
			gGenEdgeDefault(aIdx, bIdx) = False
			gGenReach(aIdx, bIdx) = False
		Next
		gGenScc(aIdx) = -1
	Next
	For k As Long = 0 To nCount - 1
		selPos(k) = -1
	Next
	' direct edges: a member of a returns b
	For aIdx As Long = 0 To nCount - 1
		Dim typeInfo As ITypeInfo Ptr = ComLateGenOpenTypeInfo(typeLib.LibHandle, selIdx(aIdx))
		If (typeInfo = NULL) Then Continue For
		Dim pAttr As TYPEATTR Ptr = NULL
		If (typeInfo->lpVtbl->GetTypeAttr(typeInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
			For fIdx As Long = 0 To pAttr->cFuncs - 1
				Dim funcDesc As FUNCDESC Ptr = NULL
				If (typeInfo->lpVtbl->GetFuncDesc(typeInfo, Cast(UINT, fIdx), @funcDesc) <> S_OK) OrElse (funcDesc = NULL) Then Continue For
				If (funcDesc->funckind = FUNC_DISPATCH) AndAlso ((funcDesc->invkind And (INVOKE_FUNC Or INVOKE_PROPERTYGET)) <> 0) Then
					Dim retInfo As ComLateGenTypeInfo
					ComLateGenResolveType(typeLib, typeInfo, @funcDesc->elemdescFunc.tdesc, retInfo)
					If (retInfo.kind = COMLATEGEN_TOBJECT) AndAlso (Len(retInfo.typeName) > 0) Then
						Dim bIdx As Long = ComLateGenMatchIndex(selGuid(), selName(), selCount, retInfo.typeGuid, retInfo.typeName)
						If (bIdx >= 0) AndAlso (bIdx <> aIdx) Then
							gGenEdge(aIdx, bIdx) = True
							If (funcDesc->memid = 0) OrElse ((funcDesc->wFuncFlags And FUNCFLAG_FDEFAULTBIND) <> 0) Then gGenEdgeDefault(aIdx, bIdx) = True
						End If
					End If
				End If
				typeInfo->lpVtbl->ReleaseFuncDesc(typeInfo, funcDesc)
			Next
			typeInfo->lpVtbl->ReleaseTypeAttr(typeInfo, pAttr)
		End If
		typeInfo->lpVtbl->Release(typeInfo)
	Next
	' reachability
	For i As Long = 0 To nCount - 1
		For j As Long = 0 To nCount - 1
			gGenReach(i, j) = gGenEdge(i, j)
		Next
		gGenReach(i, i) = True
	Next
	For k As Long = 0 To nCount - 1
		For i As Long = 0 To nCount - 1
			For j As Long = 0 To nCount - 1
				If gGenReach(i, k) AndAlso gGenReach(k, j) Then gGenReach(i, j) = True
			Next
		Next
	Next
	' groups: mutually reachable types share the id of their first member
	For i As Long = 0 To nCount - 1
		gGenScc(i) = i
		For j As Long = 0 To i - 1
			If gGenReach(i, j) AndAlso gGenReach(j, i) Then
				gGenScc(i) = j
				Exit For
			End If
		Next
	Next
	' components in dependency order (a component is ready when every component
	' it depends on has been emitted)
	Dim compDone(0 To COMLATEGEN_MAXTYPES - 1) As Boolean
	Dim outPos As Long = 0
	Dim memList(0 To COMLATEGEN_MAXTYPES - 1) As Long
	Dim bestOrder(0 To COMLATEGEN_MAXTYPES - 1) As Long
	Do While (outPos < nCount)
		Dim pickedComp As Long = -1
		For cIdx As Long = 0 To nCount - 1
			If (gGenScc(cIdx) = cIdx) AndAlso (Not compDone(cIdx)) Then
				Dim readyFlag As Boolean = True
				For i As Long = 0 To nCount - 1
					If (gGenScc(i) = cIdx) Then
						For j As Long = 0 To nCount - 1
							If (gGenEdge(i, j) = True) AndAlso (gGenScc(j) <> cIdx) Then
								If (compDone(gGenScc(j)) = False) Then readyFlag = False
							End If
						Next
					End If
					If (Not readyFlag) Then Exit For
				Next
				If readyFlag Then
					pickedComp = cIdx
					Exit For
				End If
			End If
		Next
		If (pickedComp < 0) Then
			For cIdx As Long = 0 To nCount - 1
				If (gGenScc(cIdx) = cIdx) AndAlso (Not compDone(cIdx)) Then
					pickedComp = cIdx
					Exit For
				End If
			Next
		End If
		If (pickedComp < 0) Then Exit Do
		Dim grpCount As Long = 0
		For i As Long = 0 To nCount - 1
			If (gGenScc(i) = pickedComp) Then
				memList(grpCount) = i
				grpCount += 1
			End If
		Next
		ComLateGenBestOrder(memList(), grpCount, bestOrder())
		For pIdx As Long = 0 To grpCount - 1
			selPos(bestOrder(pIdx)) = outPos
			outPos += 1
		Next
		compDone(pickedComp) = True
	Loop
End Sub

' ============================================================================
' One wrapper type
' ============================================================================
Private Sub ComLateGenEmitType(ByVal fileHandle As Long, typeLib As ComTypeLib, ByVal typeIdx As Long, ByRef prefixText As String, selIdx() As Long, ByVal selCount As Long, selGuid() As String, selName() As String, selPos() As Long, ByRef outMembers As Long)
	Dim rawTypeName As String = typeLib.TypeName(typeIdx)
	Dim wrapName As String = prefixText & "_" & ComLateGenIdent(rawTypeName)
	Dim typeInfo As ITypeInfo Ptr = ComLateGenOpenTypeInfo(typeLib.LibHandle, typeIdx)
	If (typeInfo = NULL) Then Exit Sub
	Dim pAttr As TYPEATTR Ptr = NULL
	If (typeInfo->lpVtbl->GetTypeAttr(typeInfo, @pAttr) <> S_OK) OrElse (pAttr = NULL) Then
		typeInfo->lpVtbl->Release(typeInfo)
		Exit Sub
	End If
	' own position in the emission order: types with a lower position are
	' already defined and may be returned typed
	Dim selfPos As Long = -1
	For k As Long = 0 To selCount - 1
		If (selIdx(k) = typeIdx) Then selfPos = selPos(k)
	Next

	' ---- collect + group the members by name ----
	Dim membersList(Any) As ComLateGenMember
	Redim membersList(0 To pAttr->cFuncs)
	Dim memberCount As Long = 0
	For fIdx As Long = 0 To pAttr->cFuncs - 1
		Dim funcDesc As FUNCDESC Ptr = NULL
		If (typeInfo->lpVtbl->GetFuncDesc(typeInfo, Cast(UINT, fIdx), @funcDesc) <> S_OK) OrElse (funcDesc = NULL) Then Continue For
		If (funcDesc->funckind = FUNC_DISPATCH) AndAlso (funcDesc->memid < &h60000000) Then
			Dim bsName As BSTR = NULL
			Dim nameCount As UINT = 0
			Dim rawMember As String = ""
			If (typeInfo->lpVtbl->GetNames(typeInfo, funcDesc->memid, @bsName, 1, @nameCount) = S_OK) Then
				rawMember = TlbBstrToStr(bsName)
				If (bsName <> NULL) Then SysFreeString(bsName)
			End If
			If (Len(rawMember) > 0) AndAlso (Not ComLateGenSkipName(rawMember)) AndAlso (memberCount <= COMLATEGEN_MAXMEMBERS) Then
				Dim foundIdx As Long = -1
				For searchIdx As Long = 0 To memberCount - 1
					If (LCase(membersList(searchIdx).memberName) = LCase(rawMember)) Then
						foundIdx = searchIdx
						Exit For
					End If
				Next
				If (foundIdx < 0) Then
					foundIdx = memberCount
					memberCount += 1
					membersList(foundIdx).memberName = rawMember
					membersList(foundIdx).safeName = ComLateGenIdent(rawMember)
				End If
				ComLateGenLoadMember(typeLib, typeInfo, funcDesc, funcDesc->memid, membersList(foundIdx))
			End If
		End If
		typeInfo->lpVtbl->ReleaseFuncDesc(typeInfo, funcDesc)
	Next
	typeInfo->lpVtbl->ReleaseTypeAttr(typeInfo, pAttr)
	typeInfo->lpVtbl->Release(typeInfo)

	' ---- decide the shape + result of every member ----
	Dim shapes(0 To COMLATEGEN_MAXMEMBERS) As Long
	Dim retWraps(0 To COMLATEGEN_MAXMEMBERS) As String
	Dim memberFlags(0 To COMLATEGEN_MAXMEMBERS) As Long
	For mIdx As Long = 0 To memberCount - 1
		shapes(mIdx) = 0
		retWraps(mIdx) = ""
		memberFlags(mIdx) = DISPATCH_METHOD
		With membersList(mIdx)
			Dim idxGet As Long = .getParamCount
			Dim idxPut As Long = .putParamCount - 1
			' a method and a property of the same name: the method wins
			If (.hasFunc) Then
				If (.funcRet.kind = COMLATEGEN_TVOID) Then
					shapes(mIdx) = COMLATEGEN_SSUB
				Else
					shapes(mIdx) = COMLATEGEN_SFUNCTION
				End If
			ElseIf (.hasGet) AndAlso (.hasPut) AndAlso (idxGet = idxPut) Then
				If (idxGet <= 1) Then
					shapes(mIdx) = COMLATEGEN_SPROPPAIR
				ElseIf (idxGet <= COMLATEGEN_MAXPROXYARGS) Then
					shapes(mIdx) = COMLATEGEN_SPROXY
				Else
					shapes(mIdx) = COMLATEGEN_SFUNCTION
					memberFlags(mIdx) = DISPATCH_PROPERTYGET
				End If
			ElseIf (.hasGet) Then
				shapes(mIdx) = COMLATEGEN_SFUNCTION
				memberFlags(mIdx) = DISPATCH_PROPERTYGET
				' a read-only property is a Property only with no or one required
				' index (optional indexes need a Function)
				If (idxGet = 0) Then
					shapes(mIdx) = COMLATEGEN_SPROPGET
					memberFlags(mIdx) = DISPATCH_METHOD
				ElseIf (idxGet = 1) AndAlso (.getParam(0).isOptional = False) Then
					shapes(mIdx) = COMLATEGEN_SPROPGET
					memberFlags(mIdx) = DISPATCH_METHOD
				End If
			ElseIf (.hasPut) Then
				If (.putParamCount <= 2) Then
					shapes(mIdx) = COMLATEGEN_SPROPPUT
				ElseIf (idxPut <= COMLATEGEN_MAXPROXYARGS) Then
					shapes(mIdx) = COMLATEGEN_SPROXY
				End If
			End If
			' object results: typed when the referenced type is already emitted
			If (shapes(mIdx) = COMLATEGEN_SPROPPAIR) OrElse (shapes(mIdx) = COMLATEGEN_SPROPGET) OrElse (shapes(mIdx) = COMLATEGEN_SFUNCTION) Then
				Dim retInfo As ComLateGenTypeInfo
				If ((shapes(mIdx) = COMLATEGEN_SFUNCTION) AndAlso (memberFlags(mIdx) = DISPATCH_METHOD)) Then
					retInfo = .funcRet
				Else
					retInfo = .getRet
				End If
				If (retInfo.kind = COMLATEGEN_TOBJECT) AndAlso (Len(retInfo.typeName) > 0) Then
					Dim bIdx As Long = ComLateGenMatchIndex(selGuid(), selName(), selCount, retInfo.typeGuid, retInfo.typeName)
					If (bIdx >= 0) AndAlso (selPos(bIdx) >= 0) AndAlso (selPos(bIdx) <= selfPos) Then
						retWraps(mIdx) = prefixText & "_" & ComLateGenIdent(selName(bIdx))
					End If
				End If
			End If
		End With
	Next

	' ---- declarations ----
	Print #fileHandle, "' ==================== " & rawTypeName & " ===================="
	Print #fileHandle, "Type " & wrapName
	Print #fileHandle, Chr(9) & "ComLateDecl(" & wrapName & ")"
	For mIdx As Long = 0 To memberCount - 1
		If (shapes(mIdx) = COMLATEGEN_SPROXY) Then Print #fileHandle, Chr(9) & "ref" & membersList(mIdx).safeName & " As ComLatePropRef"
	Next
	For mIdx As Long = 0 To memberCount - 1
		If (shapes(mIdx) <> 0) Then
			ComLateGenEmitDecl(fileHandle, membersList(mIdx), shapes(mIdx), retWraps(mIdx), memberFlags(mIdx))
		Else
			Print #fileHandle, Chr(9) & "' skipped (not representable): " & membersList(mIdx).memberName
		End If
	Next
	Print #fileHandle, "End Type"
	Print #fileHandle, "ComLateImpl(" & wrapName & ")"
	' ---- bodies ----
	For mIdx As Long = 0 To memberCount - 1
		If (shapes(mIdx) <> 0) Then
			ComLateGenEmitBody(fileHandle, wrapName, membersList(mIdx), shapes(mIdx), retWraps(mIdx), memberFlags(mIdx))
			outMembers += 1
		End If
	Next
	Print #fileHandle, ""
End Sub

' ============================================================================
' Enums: every constant of the library becomes a global Long
' ============================================================================
Private Sub ComLateGenEmitEnums(ByVal fileHandle As Long, typeLib As ComTypeLib)
	Dim seenNames As String = ","
	Dim libCount As Long = typeLib.Count()
	Dim enumTotal As Long = 0
	For typeIdx As Long = 0 To libCount - 1
		If (typeLib.TypeKind(typeIdx) <> TKIND_ENUM) Then Continue For
		Dim typeInfo As ITypeInfo Ptr = ComLateGenOpenTypeInfo(typeLib.LibHandle, typeIdx)
		If (typeInfo = NULL) Then Continue For
		Dim pAttr As TYPEATTR Ptr = NULL
		If (typeInfo->lpVtbl->GetTypeAttr(typeInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
			If (pAttr->cVars > 0) Then
				If (enumTotal = 0) Then Print #fileHandle, "' ==================== enums ===================="
				Print #fileHandle, "' " & typeLib.TypeName(typeIdx) & ":"
			End If
			For vIdx As Long = 0 To pAttr->cVars - 1
				Dim varDesc As VARDESC Ptr = NULL
				If (typeInfo->lpVtbl->GetVarDesc(typeInfo, Cast(UINT, vIdx), @varDesc) <> S_OK) OrElse (varDesc = NULL) Then Continue For
				If (varDesc->varkind = VAR_CONST) AndAlso (varDesc->lpvarValue <> NULL) Then
					Dim bsName As BSTR = NULL
					Dim constName As String = typeLib.MemberName(typeIdx, pAttr->cFuncs + vIdx)
					If (typeInfo->lpVtbl->GetNames(typeInfo, varDesc->memid, @bsName, 1, NULL) = S_OK) Then
						constName = TlbBstrToStr(bsName)
						If (bsName <> NULL) Then SysFreeString(bsName)
					End If
					Dim numVar As VARIANT
					If (VariantChangeType(@numVar, varDesc->lpvarValue, 0, VT_I4) = S_OK) Then
						Dim constIdent As String = ComLateGenIdent(constName)
						If (InStr(seenNames, "," & LCase(constIdent) & ",") = 0) Then
							seenNames &= LCase(constIdent) & ","
							Print #fileHandle, "Const " & constIdent & " As Long = " & Str(numVar.lVal)
							enumTotal += 1
						End If
					End If
				End If
				typeInfo->lpVtbl->ReleaseVarDesc(typeInfo, varDesc)
			Next
			typeInfo->lpVtbl->ReleaseTypeAttr(typeInfo, pAttr)
		End If
		typeInfo->lpVtbl->Release(typeInfo)
	Next
	If (enumTotal > 0) Then Print #fileHandle, ""
End Sub

' ============================================================================
' Source (event) interfaces: the [source] implementations of every coclass
' ============================================================================
Private Sub ComLateGenCollectSources(typeLib As ComTypeLib, srcGuid() As String, srcName() As String, ByRef srcCount As Long)
	Dim libCount As Long = typeLib.Count()
	srcCount = 0
	For typeIdx As Long = 0 To libCount - 1
		If (typeLib.TypeKind(typeIdx) <> TKIND_COCLASS) Then Continue For
		Dim typeInfo As ITypeInfo Ptr = ComLateGenOpenTypeInfo(typeLib.LibHandle, typeIdx)
		If (typeInfo = NULL) Then Continue For
		Dim pAttr As TYPEATTR Ptr = NULL
		If (typeInfo->lpVtbl->GetTypeAttr(typeInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
			For imIdx As Long = 0 To pAttr->cImplTypes - 1
				Dim implFlags As INT_ = 0
				If (typeInfo->lpVtbl->GetImplTypeFlags(typeInfo, Cast(UINT, imIdx), @implFlags) = S_OK) Then
					If (implFlags And IMPLTYPEFLAG_FSOURCE) Then
						Dim hrefType As HREFTYPE = 0
						Dim refInfo As ITypeInfo Ptr = NULL
						If (typeInfo->lpVtbl->GetRefTypeOfImplType(typeInfo, Cast(UINT, imIdx), @hrefType) = S_OK) AndAlso (typeInfo->lpVtbl->GetRefTypeInfo(typeInfo, hrefType, @refInfo) = S_OK) AndAlso (refInfo <> NULL) Then
							Dim refName As String = ""
							Dim refGuidText As String = ""
							Dim refKind As Long = -1
							ComLateGenRefInfo(refInfo, refName, refGuidText, refKind)
							refInfo->lpVtbl->Release(refInfo)
							If (Len(refName) > 0) Then
								If (ComLateGenMatchIndex(srcGuid(), srcName(), srcCount, refGuidText, refName) < 0) Then
									srcGuid(srcCount) = refGuidText
									srcName(srcCount) = refName
									srcCount += 1
								End If
							End If
						End If
					End If
				End If
			Next
			typeInfo->lpVtbl->ReleaseTypeAttr(typeInfo, pAttr)
		End If
		typeInfo->lpVtbl->Release(typeInfo)
	Next
	' no coclass declares a source: the VB convention of a "_"-prefixed
	' dispinterface (IGridEvents) is the fallback
	If (srcCount = 0) Then
		For typeIdx As Long = 0 To libCount - 1
			If (typeLib.TypeKind(typeIdx) = TKIND_DISPATCH) AndAlso (Left(typeLib.TypeName(typeIdx), 1) = "_") Then
				srcGuid(srcCount) = typeLib.TypeGuid(typeIdx)
				srcName(srcCount) = typeLib.TypeName(typeIdx)
				srcCount += 1
			End If
		Next
	End If
End Sub

' VB6 signature of every event of the source interfaces
Private Sub ComLateGenEmitSignatures(ByVal fileHandle As Long, typeLib As ComTypeLib, srcGuid() As String, srcName() As String, ByVal srcCount As Long, ByRef prefixText As String)
	If (srcCount = 0) Then Exit Sub
	Dim sigFunc As String = prefixText & "_EventSignature"
	Print #fileHandle, "' ==================== VB6 event signatures ===================="
	Print #fileHandle, "' VB6: Private Sub Control_AfterEdit(ByVal Row As Long, ByVal Col As Long)"
	Print #fileHandle, "' FB : ComControl.OnEvent -> Select Case EventName, " & sigFunc & "(EventName) shows the declaration"
	Print #fileHandle, "Function " & sigFunc & "(ByRef evtName As String) As String"
	Print #fileHandle, Chr(9) & "Select Case LCase(evtName)"
	Dim seenEvents As String = ","
	Dim libCount As Long = typeLib.Count()
	For typeIdx As Long = 0 To libCount - 1
		If (typeLib.TypeKind(typeIdx) <> TKIND_DISPATCH) Then Continue For
		Dim srcTypeGuid As String = typeLib.TypeGuid(typeIdx)
		Dim srcTypeName As String = typeLib.TypeName(typeIdx)
		If (ComLateGenMatchIndex(srcGuid(), srcName(), srcCount, srcTypeGuid, srcTypeName) < 0) Then Continue For
		Dim typeInfo As ITypeInfo Ptr = ComLateGenOpenTypeInfo(typeLib.LibHandle, typeIdx)
		If (typeInfo = NULL) Then Continue For
		Dim pAttr As TYPEATTR Ptr = NULL
		If (typeInfo->lpVtbl->GetTypeAttr(typeInfo, @pAttr) = S_OK) AndAlso (pAttr <> NULL) Then
			For fIdx As Long = 0 To pAttr->cFuncs - 1
				Dim funcDesc As FUNCDESC Ptr = NULL
				If (typeInfo->lpVtbl->GetFuncDesc(typeInfo, Cast(UINT, fIdx), @funcDesc) <> S_OK) OrElse (funcDesc = NULL) Then Continue For
				If (funcDesc->funckind = FUNC_DISPATCH) AndAlso (funcDesc->memid < &h60000000) Then
					Dim workParams(0 To COMLATEGEN_MAXPARAMS - 1) As ComLateGenParam
					Dim nCount As Long = ComLateGenReadParams(typeLib, typeInfo, funcDesc, funcDesc->memid, workParams(), COMLATEGEN_MAXPARAMS)
					Dim bsFunc As BSTR = NULL
					Dim nameCount As UINT = 0
					Dim rawEvent As String = typeLib.MemberName(typeIdx, fIdx)
					If (typeInfo->lpVtbl->GetNames(typeInfo, funcDesc->memid, @bsFunc, 1, @nameCount) = S_OK) Then
						rawEvent = TlbBstrToStr(bsFunc)
						If (bsFunc <> NULL) Then SysFreeString(bsFunc)
					End If
					If (Len(rawEvent) > 0) AndAlso (InStr(seenEvents, "," & LCase(rawEvent) & ",") = 0) Then
						seenEvents &= LCase(rawEvent) & ","
						Dim sigText As String = rawEvent & "("
						For pIdx As Long = 0 To nCount - 1
							If (pIdx > 0) Then sigText &= ", "
							sigText &= IIf(workParams(pIdx).ptype.isByRef, "ByRef ", "ByVal ")
							If (Len(workParams(pIdx).paramName) > 0) Then sigText &= workParams(pIdx).paramName & " As "
							sigText &= workParams(pIdx).ptype.vbType
						Next
						sigText &= ")"
						Print #fileHandle, Chr(9) & "Case " & ComLateGenQuoted(LCase(rawEvent)) & " : Return " & ComLateGenQuoted(sigText)
					End If
				End If
				typeInfo->lpVtbl->ReleaseFuncDesc(typeInfo, funcDesc)
			Next
			typeInfo->lpVtbl->ReleaseTypeAttr(typeInfo, pAttr)
		End If
		typeInfo->lpVtbl->Release(typeInfo)
	Next
	Print #fileHandle, Chr(9) & "Case Else"
	Print #fileHandle, Chr(9) & Chr(9) & "Return " & ComLateGenQuoted("")
	Print #fileHandle, Chr(9) & "End Select"
	Print #fileHandle, "End Function"
End Sub

' ============================================================================
' Core: enumerate one loaded type library and write the .bi wrapper.
' ============================================================================
Private Function ComLateGenWrite(ByRef typeLib As ComTypeLib, ByRef outPath As String, ByRef prefix As String, ByRef typeFilter As String, ByVal maxTypes As Long, ByRef outTypes As Long, ByRef outMembers As Long, ByRef createHint As String = "") As Boolean
	If Not typeLib.Loaded() Then Return False
	outTypes = 0 : outMembers = 0
	Dim libCount As Long = typeLib.Count()
	Dim prefixText As String = ComLateGenIdent(prefix, False)
	Dim guardName As String = "__" & UCase(prefixText) & "_LATEGEN_BI__"
	' source (event) interfaces never become wrappers
	Dim srcGuid(Any) As String
	Dim srcName(Any) As String
	Dim srcCount As Long = 0
	Redim srcGuid(0 To libCount)
	Redim srcName(0 To libCount)
	ComLateGenCollectSources(typeLib, srcGuid(), srcName(), srcCount)
	' selection in type library order, capped by maxTypes
	Dim selIdx(Any) As Long
	Dim selGuid(Any) As String
	Dim selName(Any) As String
	Dim selPos(Any) As Long
	Redim selIdx(0 To libCount)
	Redim selGuid(0 To libCount)
	Redim selName(0 To libCount)
	Redim selPos(0 To libCount)
	Dim selCount As Long = 0
	Dim typeCap As Long = maxTypes
	If (typeCap > COMLATEGEN_MAXTYPES) Then typeCap = COMLATEGEN_MAXTYPES
	For typeIdx As Long = 0 To libCount - 1
		If (selCount >= typeCap) Then Exit For
		If (typeLib.TypeKind(typeIdx) <> TKIND_DISPATCH) Then Continue For
		Dim rawTypeName As String = typeLib.TypeName(typeIdx)
		If (Not ComLateGenInFilter(rawTypeName, typeFilter)) Then Continue For
		Dim typeGuidText As String = typeLib.TypeGuid(typeIdx)
		If (ComLateGenMatchIndex(srcGuid(), srcName(), srcCount, typeGuidText, rawTypeName) >= 0) Then Continue For
		selIdx(selCount) = typeIdx
		selGuid(selCount) = typeGuidText
		selName(selCount) = rawTypeName
		selCount += 1
	Next
	If (selCount = 0) Then Return False
	ComLateGenBuildOrder(typeLib, selIdx(), selCount, selGuid(), selName(), selPos())

	If Len(Dir(outPath)) > 0 Then Kill outPath
	' UTF-8 BOM must be written in binary mode: Print # converts high bytes to '?'.
	Dim bomData(0 To 2) As UByte = { 239, 187, 191 }
	Dim bomHandle As Long = FreeFile()
	Open outPath For Binary As #bomHandle
	Put #bomHandle, 1, bomData()
	Close #bomHandle
	Dim fileHandle As Long = FreeFile()
	Open outPath For Append As #fileHandle
	Print #fileHandle, "#ifndef " & guardName
	Print #fileHandle, "#define " & guardName
	Print #fileHandle, ""
	Print #fileHandle, "' Generated by mff/ComLateGen.bi - do not edit by hand."
	Dim bsLib As BSTR = NULL
	Dim libName As String = ""
	If (typeLib.LibHandle->lpVtbl->GetDocumentation(typeLib.LibHandle, -1, @bsLib, NULL, NULL, NULL) = S_OK) Then
		libName = TlbBstrToStr(bsLib)
		If (bsLib <> NULL) Then SysFreeString(bsLib)
	End If
	Dim verMajor As Long = 0
	Dim verMinor As Long = 0
	typeLib.LibVersion(verMajor, verMinor)
	Dim filterLabel As String = typeFilter
	If Len(Trim(filterLabel)) = 0 Then filterLabel = "(all)"
	Print #fileHandle, "' Library: " & libName & " " & typeLib.LibGuid() & " " & Str(verMajor) & "." & Str(verMinor) & "   Prefix: " & prefixText
	Dim orderNames As String = ""
	For posIdx As Long = 0 To selCount - 1
		For k As Long = 0 To selCount - 1
			If (selPos(k) = posIdx) Then
				If (Len(orderNames) > 0) Then orderNames &= ", "
				orderNames &= selName(k)
			End If
		Next
	Next
	Print #fileHandle, "' Type filter: " & filterLabel & "   Types (" & Str(selCount) & ", dependency order): " & orderNames
	Print #fileHandle, "'"
	'the example object is the type with the most members (the control itself,
	'not a node / data-source helper interface)
	Dim mainIdx As Long = 0
	Dim mainMembers As Long = -1
	For k As Long = 0 To selCount - 1
		Dim memCount As Long = typeLib.MemberCount(selIdx(k))
		If (memCount > mainMembers) Then
			mainMembers = memCount
			mainIdx = k
		End If
	Next
	Dim rootWrap As String = prefixText & "_" & ComLateGenIdent(selName(mainIdx))
	Dim hintProg As String = createHint
	If (Len(hintProg) = 0) Then hintProg = "<ProgID>"
	Print #fileHandle, "' VB6                                              FreeBASIC (this file)"
	Print #fileHandle, "' Set g = CreateObject(" & ComLateGenQuoted(hintProg) & ")        Dim g As " & rootWrap & " : g.Create(" & ComLateGenQuoted(hintProg) & ")"
	Print #fileHandle, "' Set g = Control.Object                    Dim g As " & rootWrap & " = ComControlWrap(" & rootWrap & ", ComControl1)"
	Print #fileHandle, "' Private Sub Control_AfterEdit(...)         " & prefixText & "_EventSignature(" & ComLateGenQuoted("AfterEdit") & ")"
	Print #fileHandle, "#include once " & ComLateGenQuoted("mff/ComLate.bi")
	Print #fileHandle, "#include once " & ComLateGenQuoted("mff/tlb.bi")
	Print #fileHandle, ""

	ComLateGenEmitEnums(fileHandle, typeLib)
	For posIdx As Long = 0 To selCount - 1
		For k As Long = 0 To selCount - 1
			If (selPos(k) = posIdx) Then
				ComLateGenEmitType(fileHandle, typeLib, selIdx(k), prefixText, selIdx(), selCount, selGuid(), selName(), selPos(), outMembers)
				outTypes += 1
			End If
		Next
	Next
	ComLateGenEmitSignatures(fileHandle, typeLib, srcGuid(), srcName(), srcCount, prefixText)
	Print #fileHandle, "#endif"
	Close #fileHandle
	Return (outTypes > 0)
End Function

' ============================================================================
' Generate from an explicit type library file (VB6 "Browse..." reference).
' ============================================================================
Private Function ComLateGenFromTypeLib(ByRef tlbPath As String, ByRef outPath As String, ByRef prefix As String, ByRef typeFilter As String = "", ByVal maxTypes As Long = 40) As Boolean
	Dim typeLib As ComTypeLib
	If Not typeLib.LoadFromFile(tlbPath) Then Return False
	Dim typeCount As Long = 0, memberCount As Long = 0
	Dim resultOk As Boolean = ComLateGenWrite(typeLib, outPath, prefix, typeFilter, maxTypes, typeCount, memberCount)
	typeLib.CloseLib()
	Return resultOk
End Function

' Fallback when CLSID\{clsid}\TypeLib is missing (Office) or lives in the other
' registry view (a 32-bit OCX read from a 64-bit generator): the server key
' points at the EXE/OCX/DLL that embeds the type library.
Private Function ComLateGenReadServerKey(ByRef subKey As String) As String
	Dim keyHandle As HKEY = NULL
	If RegOpenKeyExA(HKEY_CLASSES_ROOT, subKey, 0, KEY_QUERY_VALUE, @keyHandle) <> ERROR_SUCCESS Then Return ""
	Dim pathBuf As ZString * 1024
	Dim cbPath As DWORD = 1024
	Dim valueKind As DWORD = 0
	Dim regHr As Long = RegQueryValueExA(keyHandle, NULL, NULL, @valueKind, Cast(LPBYTE, @pathBuf), @cbPath)
	RegCloseKey(keyHandle)
	If regHr <> ERROR_SUCCESS Then Return ""
	Dim resultText As String = Trim(pathBuf)
	If Len(resultText) = 0 Then Return ""
	If Mid(resultText, 1, 1) = Chr(34) Then
		Dim endQuote As Long = InStr(2, resultText, Chr(34))
		If endQuote > 2 Then resultText = Mid(resultText, 2, endQuote - 2)
	End If
	Dim argPos As Long = InStr(resultText, " /")
	If argPos > 1 Then resultText = Mid(resultText, 1, argPos - 1)
	Return resultText
End Function

Private Function ComLateGenServerPath(ByRef clsidText As String) As String
	Dim serverKeys(0 To 3) As String
	serverKeys(0) = "CLSID\" & clsidText & "\LocalServer32"
	serverKeys(1) = "CLSID\" & clsidText & "\InprocServer32"
	serverKeys(2) = "WOW6432Node\CLSID\" & clsidText & "\LocalServer32"
	serverKeys(3) = "WOW6432Node\CLSID\" & clsidText & "\InprocServer32"
	For k As Long = 0 To 3
		Dim serverPath As String = ComLateGenReadServerKey(serverKeys(k))
		If Len(serverPath) > 0 Then Return serverPath
	Next
	Return ""
End Function

' ============================================================================
' Generate from a ProgID: ProgID -> CLSID -> TypeLib GUID -> LoadRegTypeLib,
' with a server file fallback. Office type libraries are not 1.0, so a
' small version range is scanned.
' ============================================================================
Private Function ComLateGenFromProgId(ByRef progid As String, ByRef outPath As String, ByRef prefix As String, ByRef typeFilter As String = "", ByVal maxTypes As Long = 40) As Boolean
	Dim clsidText As String = ComProgIdToClsidStr(progid)
	If Len(clsidText) = 0 Then Return False
	Dim typeLib As ComTypeLib
	Dim loadedOk As Boolean = False
	Dim libIdText As String = ComClsidToTypeLibStr(clsidText)
	If Len(libIdText) > 0 Then
		For majorVer As Long = 1 To 3
			For minorVer As Long = 0 To 12
				If typeLib.LoadFromReg(libIdText, majorVer, minorVer) Then
					loadedOk = True
					Exit For
				End If
			Next
			If loadedOk Then Exit For
		Next
	End If
	If Not loadedOk Then
		Dim serverPath As String = ComLateGenServerPath(clsidText)
		If Len(serverPath) > 0 Then loadedOk = typeLib.LoadFromFile(serverPath)
	End If
	If Not loadedOk Then Return False
	Dim typeCount As Long = 0, memberCount As Long = 0
	Dim resultOk As Boolean = ComLateGenWrite(typeLib, outPath, prefix, typeFilter, maxTypes, typeCount, memberCount, progid)
	typeLib.CloseLib()
	Return resultOk
End Function

#endif
