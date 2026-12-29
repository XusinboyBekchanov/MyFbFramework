'###############################################################################
'#  ComObjectEx.bi                                                             #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  A non-visual component that references and drives one COM automation       #
'#  object the VB6 way (Project > References + Dim WithEvents analog):         #
'#    - ProgID / Clsid creation (registered, and registration-free through     #
'#      com.bi's CreateAuto chain when a CLSID is given)                       #
'#    - VB6-style method/property calls (Invoke / Get / Put with ComVal        #
'#      auto-casts, the full com.bi surface through .Inner)                     #
'#    - events: the connection-point machinery of com.bi + the correct         #
'#      source-interface resolution of tlb.bi, raised through the MFF-style    #
'#      OnEvent designer event and per-event BindEvent handlers                #
'#  Windows only (com.bi chain). Afx/WinFBX is not used.                       #
'###############################################################################
#include once "Component.bi"
#include once "tlb.bi"
#include once "WStringList.bi"

Using My.Sys.ComponentModel

Namespace My.Sys.Forms

	'A component which creates one COM automation object by ProgID/CLSID, calls
	'its members and receives its events (Windows).
	Private Type ComObjectEx Extends Component
	Private:
		FProgID As WString Ptr
		FClsid As WString Ptr
		FAutoConnect As Boolean = False
		FObj As ComObject            'the embedded automation object (com.bi)
		FSrcIid As GUID              'resolved default source (event) interface
		FEventNames(Any) As String   'event cache filled by Create (tlb.bi)
		FEventDispids(Any) As Long
		FEventCount As Long = 0
		Declare Static Sub EventDispatch(dispid As Long, nargs As Long, args As VARIANT Ptr Ptr, pResult As VARIANT Ptr, user As Any Ptr)
		Declare Sub DispatchEvent(dispid As Long, nargs As Long, args As VARIANT Ptr Ptr, pResult As VARIANT Ptr)
		Declare Function EventNameOf(dispid As Long) As String
		Declare Function EnsureCreated() As Boolean
		#ifndef ReadProperty_Off
			Declare Function ReadProperty(PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
	Public:
		Declare Property ProgID ByRef As WString
		Declare Property ProgID(ByRef Value As WString)
		Declare Property Clsid ByRef As WString
		Declare Property Clsid(ByRef Value As WString)
		Declare Property AutoConnect As Boolean
		Declare Property AutoConnect(Value As Boolean)
		Declare Property Connected As Boolean
		Declare Property Handle As IDispatch Ptr
		Declare Property Inner As ComObject Ptr
		'create the COM object (ProgID first, then CLSID); resolves + connects
		'the default source (event) interface; refuses in design mode
		Declare Function Create As Boolean
		'release early (the destructor also disconnects and releases)
		Declare Sub Release
		'bind one event by name through the source interface (the handler is
		'com.bi's simplified signature: sub(nargs, args As VARIANT Ptr Ptr))
		Declare Function BindEvent(ByRef evtName As String, handler As ComEventHandler, user As Any Ptr = NULL) As Boolean
		'every event of the default source interface ("" when not created)
		Declare Sub GetEventNames(Names As WStringList)
		Declare Function EventIndexOf(ByRef evtName As String) As Long
		'VB6-style member calls (lazily create when AutoConnect is set; empty
		'ComVal/0 results when not created)
		Declare Function Invoke(ByRef mName As String) As ComVal
		Declare Function Invoke(ByRef mName As String, ByRef a As ComArg) As ComVal
		Declare Function Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg) As ComVal
		Declare Function Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg, ByRef c As ComArg) As ComVal
		Declare Function GetMember(ByRef mName As String) As ComVal
		Declare Function GetMember(ByRef mName As String, ByRef a As ComArg) As ComVal
		Declare Function PutMember(ByRef mName As String, ByRef a As ComArg) As HRESULT
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
		'the designer event: every event of the COM object arrives here with its
		'arguments wrapped in ComEventArgs (Args.At(i) auto-casts, SetResult*
		'fills ByRef results)
		OnEvent As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ComObjectEx, ByRef EventName As String, ByRef Args As ComEventArgs)
	End Type

End Namespace

#ifndef __USE_MAKE__
	#include once "ComObjectEx.bas"
#endif
