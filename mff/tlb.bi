'################################################################################
'# tlb.bi - Type library introspection + correct event resolution,              #  
'#           the companion module of com.bi.                                    #  
'#  This file is part of MyFBFramework, Windows only.                           #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                     #
'#  - no external helper library is required (Afx/WinFBX is NOT used):          #  
'#    everything is built on windows.bi / win\oaidl.bi (through com.bi) and     #  
'#    oleaut32 - LoadTypeLibEx / LoadRegTypeLib / QueryPathOfRegTypeLib         #  
'#                                                                              #  
'#  - ComTypeLib: browse one type library (.tlb/.dll/.exe/.ocx via              #  
'#    LoadTypeLibEx, or a registered libid via LoadRegTypeLib): enumerate       #  
'#    types/coclasses/members, resolve a coclass's default interface and its    #  
'#    default *source* (event) interface through IMPLTYPEFLAG                   #  
'#                                                                              #  
'#  - live-object helpers (the "correct binding" path): the default source      #  
'#    interface of the object's coclass is found by walking its typelib,        #  
'#    which cannot confuse an event interface with an ordinary dispinterface    #  
'#    (com.bi's own Com_findEventByName name-walk heuristic stays as fallback)  #  
'#      ComEventListFromObject / ComFindEventByName / ComEventNameFromDispid    #  
'#                                                                              #  
'#  - ComEventArgs: the generic event argument wrapper shared by the            #  
'#    ComObjectEx / ComControl components (indexed ComVal access + result)      #  
'#                                                                              #  
'#  - ComCatalog: reads com.ini, the well-known COM component catalog that      #  
'#    ships next to this module (design-time ProgID lists, documentation)       #  
'#                                                                              #  
'#  Usage sketch:                                                               #  
'#  #include once "mff/tlb.bi"                                                  #   
'#  dim tl as ComTypeLib                                                        #  
'#  tl.LoadFromFile("shdocvw.dll")                                              #  
'#  for i as long = 0 to tl.Count() - 1 : print tl.TypeName(i) : next           # 
'#                                                                              # 
'#  dim obj as ComObject = CreateObject("SAPI.SpVoice")                         #  
'#  dim src as GUID, dispid as long                                             # 
'#  if ComFindEventByName(obj.Handle, "StreamStart", src, dispid) then          # 
'#      obj.BindEvents(@src)                                                    # 
'#      obj.OnEvent(dispid, @MyStreamStartHandler)                              # 
'#  end if                                                                      # 
'#                                                                              # 
'# Encoding note: a String is in the ANSI code page of the system, exactly like #
'# in com.bi - see the comment about String <-> BSTR there.                     #
'################################################################################ 

#ifndef __FB_Com_TLB_BI__
#define __FB_Com_TLB_BI__

#include once "com.bi"

' ==================== String / GUID helpers ====================

' BSTR -> program code page string ("" when empty)
Declare Function TlbBstrToStr(ByVal bs As BSTR) As String

' program code page string -> BSTR (the caller must SysFreeString it)
Declare Function TlbStrToBstr(ByRef s As String) As BSTR

' GUID <-> string ("{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}" form; "" / False on failure)
Declare Function TlbGuidToStr(ByRef g As GUID) As String
Declare Function TlbStrToGuid(ByRef s As String, ByRef g As GUID) As Boolean

' GUID comparison (avoids the IsEqualGUID macro, mirrors com.bi's ComGuidEq)
Declare Function TlbGuidEq(ByVal a As Const GUID Ptr, ByVal b As Const GUID Ptr) As Boolean

' zero GUID (useful to reset out parameters)
Declare Function TlbNullGuid() As GUID

' split a delimited list ("A,B,C" from com.ini's [Catalog] Names=); sep
' defaults to ",", pass "|" or ";" etc. for other formats
Declare Function TlbSplitComma(ByRef s As String, arr() As String, ByVal sep As String = ",") As Long

' ==================== ComEventArgs ====================
' Generic event argument wrapper over the raw sink callback data:
'   - At(i) returns a ComVal copy of argument i (natural order), which
'     auto-casts to string / long / double / boolean in context
'   - SetResult* fills the [out,retval] slot of ByRef-style events
'   - evtName carries the resolved event name ("" when unknown)
'   - VB6 style typed access: [in] arguments arrive as plain VARIANTs, ByRef
'     [in, out] ones (Cancel As Boolean, KeyCode As Integer) as VT_BYREF
'     wrappers pointing at the control's variables. ReadLng / ReadInt /
'     ReadBool / ReadDbl / ReadStr / ReadVal return their current value,
'     Write* stores through them - what VB6 does when a handler assigns a
'     ByRef argument:
'       Case "BeforeEdit"  : Args.WriteBool(2, True)      ' Cancel = True
'       Case "KeyDown"     : Args.WriteInt(0, 0)         ' KeyCode = 0
'       Case "GetCellText" : Args.WriteStr(2, "total")   ' Text = "total"
'     IsByRef(i) tells whether argument i can be written (ByVal ones cannot,
'     Write* returns False for them). Event parameter names and order come
'     from the typelib: <prefix>_EventSignature("BeforeEdit") in a wrapper
'     generated by mff/ComLateGen.bi.
Type ComEventArgs
	Public:
		nargs As Long
		args As VARIANT Ptr Ptr
		pResult As VARIANT Ptr
		evtName As String
	Declare Function Count() As Long
	Declare Function At(ByVal i As Long) As ComVal
	Declare Sub SetResultLng(ByVal v As Long)
	Declare Sub SetResultDbl(ByVal v As Double)
	Declare Sub SetResultBool(ByVal v As Boolean)
	Declare Sub SetResultStr(ByRef v As String)
	Declare Function IsByRef(ByVal i As Long) As Boolean
	Declare Function ReadLng(ByVal i As Long) As Long
	Declare Function ReadInt(ByVal i As Long) As Integer
	Declare Function ReadBool(ByVal i As Long) As Boolean
	Declare Function ReadDbl(ByVal i As Long) As Double
	Declare Function ReadStr(ByVal i As Long) As String
	Declare Function ReadVal(ByVal i As Long) As ComVal
	Declare Function WriteLng(ByVal i As Long, ByVal v As Long) As Boolean
	Declare Function WriteInt(ByVal i As Long, ByVal v As Integer) As Boolean
	Declare Function WriteBool(ByVal i As Long, ByVal v As Boolean) As Boolean
	Declare Function WriteDbl(ByVal i As Long, ByVal v As Double) As Boolean
	Declare Function WriteStr(ByVal i As Long, ByRef v As String) As Boolean
End Type

' ==================== ComTypeLib ====================
' One loaded type library. Member enumeration covers functions (FUNCDESC) and
' constants/fields (VARDESC) in one index space: [0 .. cFuncs-1] then
' [cFuncs .. cFuncs+cVars-1].
Type ComTypeLib
	Public:
		Declare Function LoadFromFile(ByRef tlbPath As String) As Boolean
		Declare Function LoadFromReg(ByRef libIdStr As String, ByVal verMajor As Long = 1, ByVal verMinor As Long = 0) As Boolean
		Declare Function QueryPath(ByRef libIdStr As String, ByVal verMajor As Long = 1, ByVal verMinor As Long = 0) As String
		Declare Sub CloseLib()
		Declare Destructor()
		Declare Function Loaded() As Boolean
		Declare Function Count() As Long
		Declare Function TypeName(ByVal typeIdx As Long) As String
		Declare Function TypeKind(ByVal typeIdx As Long) As Long       ' TKIND_*
		Declare Function TypeGuid(ByVal typeIdx As Long) As String     ' "{...}" / ""
		Declare Function LibGuid() As String                           ' "{...}" / ""
		Declare Function LibVersion(ByRef verMajor As Long, ByRef verMinor As Long) As Boolean
		Declare Function FirstCoclassIndex() As Long                   ' -1 when none
		' impltype index inside the coclass (or -1); resolve its GUID with ImplTypeGuid
		Declare Function DefaultInterfaceIndex(ByVal coclassIdx As Long) As Long
		Declare Function DefaultSourceIndex(ByVal coclassIdx As Long) As Long
		Declare Function ImplTypeGuid(ByVal coclassIdx As Long, ByVal implIdx As Long) As String
		Declare Function MemberCount(ByVal typeIdx As Long) As Long
		Declare Function MemberName(ByVal typeIdx As Long, ByVal memberIdx As Long) As String
		Declare Function MemberDispid(ByVal typeIdx As Long, ByVal memberIdx As Long) As Long
		Declare Function MemberInvKind(ByVal typeIdx As Long, ByVal memberIdx As Long) As Long   ' INVOKE_*
		Declare Function MemberParamCount(ByVal typeIdx As Long, ByVal memberIdx As Long) As Long
		Declare Property LibHandle As ITypeLib Ptr
	Private:
		plib As ITypeLib Ptr = NULL
End Type

' ==================== live-object event resolution ====================

' Full event list of the object's default source interface ("" names are kept
' as-is; arrays are Redim'd to [0 .. nEvents-1], or erased when nEvents = 0).
'   Dim evtNames() As String, evtDispids() As Long, n As Long, src As GUID
'   ComEventListFromObject(obj.Handle, evtNames(), evtDispids(), n, src)
Declare Function ComEventListFromObject(ByVal disp As IDispatch Ptr, evtNames() As String, evtDispids() As Long, ByRef nEvents As Long, ByRef srcIid As GUID) As Boolean

' Find one event by name (case-insensitive) through the object's source
' interface only; outDispid = DISPID on success.
Declare Function ComFindEventByName(ByVal disp As IDispatch Ptr, ByRef evtName As String, ByRef srcIid As GUID, ByRef outDispid As Long) As Boolean

' Reverse lookup: dispid -> event name of the source interface ("" when unknown).
Declare Function ComEventNameFromDispid(ByVal disp As IDispatch Ptr, ByVal dispid As Long) As String

' ==================== registry helpers ====================

' ProgID -> CLSID string ("{...}", "" on failure)
Declare Function ComProgIdToClsidStr(ByRef progid As String) As String

' CLSID string -> typelib GUID string from HKCR\CLSID\<clsid>\TypeLib ("" on failure)
Declare Function ComClsidToTypeLibStr(ByRef clsidStr As String) As String

' ==================== registered type library enumeration ====================
' The data source of a VB6-style References dialog: every library registered
' under HKCR\TypeLib.

Type ComTypeLibEntry
	description As String    ' default value of the version key ("" -> "[file]")
	version As String        ' e.g. "1.0", "2.8"
	libId As String          ' "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
	path As String           ' typelib file path (win64/win32 resolved, environment expanded)
	progId As String         ' best ProgID linked to this LIBID ("" when none)
End Type

' Enumerate every registered type library (HKCR\TypeLib walk). On 64-bit builds
' the win64 subkey is preferred with a win32 fallback; .oca/.exd caches are skipped.
' entries() is Redim'd to [0 .. result-1] (erased when nothing is found).
' Returns the entry count (0 on error).
Declare Function ComEnumRegisteredTypeLibs(entries() As ComTypeLibEntry) As Long

' ==================== ComCatalog ====================
' The com.ini catalog next to this module. Format ([Catalog] Names lists the
' ProgIDs in display order, each ProgID gets its own section):
'   [Catalog]
'   Names=Excel.Application,SAPI.SpVoice,...
'   [SAPI.SpVoice]
'   Name=Microsoft Speech API Voice
'   ProgID=SAPI.SpVoice
'   CLSID={...}          (optional)
'   TypeLib={...}        (optional)
'   Category=Automation
' Load() searches: ExePath/com.ini, ExePath/mff/com.ini,
' ExePath/Controls/MyFbFramework/mff/com.ini - the first file that exists wins.
' Parsing is built-in (plain Line Input, ASCII content expected like com.ini
' ships) so this module stays a com.bi-only include - no framework GUI chain.
Type ComCatalogItem
	progid As String
	dname As String
	clsid As String
	typelib As String
	category As String
End Type

Type ComCatalog
	Public:
		Declare Function Load() As Boolean
		Declare Function LoadFrom(ByRef iniPath As String) As Boolean
		Declare Function Count() As Long
		Declare Function DisplayName(ByVal i As Long) As String
		Declare Function ProgIdAt(ByVal i As Long) As String
		Declare Function ClsidAt(ByVal i As Long) As String
		Declare Function TypeLibAt(ByVal i As Long) As String
		Declare Function CategoryAt(ByVal i As Long) As String
		Declare Function IndexByProgId(ByRef progid As String) As Long   ' -1 when absent
		Declare Property Path As String
	Private:
		fpath As String
		fcount As Long = 0
		items(Any) As ComCatalogItem
End Type

#ifndef __USE_MAKE__
	#include once "tlb.bas"
#endif

#endif ' __FB_Com_TLB_BI__
