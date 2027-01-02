'###############################################################################
'#  ComControl.bi                                                              #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Liu XiaLin                                                        #
'#  A visual control that hosts ANY ActiveX/OCX control on a form the VB6      #
'#  way (Project > Components + toolbox analog):                               #
'#    - the window class is AtlAxWin (atl.dll loaded dynamically, no extra     #
'#      link dependency); the window text = ProgID, so the hosted control is   #
'#      created by the window itself - exactly like the MFF WebBrowser does    #
'#    - ProgID changes at run time rehost the control through RecreateWnd      #
'#    - events: the hosted control's default source interface is resolved      #
'#      through tlb.bi and connected via com.bi connection points; every event #
'#      arrives as the MFF-style OnEvent (per-event BindEvent also available)  #
'#    - VB6 style member access through a typed wrapper (see below)            #
'#  NOTE the bitness: the OCX must match the exe bitness (mff32.exe loads      #
'#      32-bit OCXs, mff64.exe loads 64-bit OCXs).                             #
'#  Windows only (AtlAx + com.bi chain). Afx/WinFBX is not used.               #
'#  With GTK on Windows it compiles, but nothing is hosted (Connected = False):#
'#  AtlAxWin needs a WinAPI window. ComObjectEx works with GTK too.            #
'#                                                                             #
'#  VB6 syntax for the hosted control.                                         #
'#  In VB6 the control on the form is typed: Grid1.Rows = 10,                  #
'#  Grid1.TextMatrix(1, 1) = "abc", Grid1.Cell(1, 1).Text = "x". FreeBASIC has #
'#  no late-bound member operator, so the same source is written against a     #
'#  wrapper generated once from the control's type library (mff/ComLateGen.bi, #
'#  see examples/COM/ComLate/Generate Wrapper.bas):                            #
'#    #include once "VSFlexVB6.bi"                                             #
'#    Dim grid As VSF_IVSFlexGrid = ComControlWrap(VSF_IVSFlexGrid, ComControl1)
'#    grid.Rows = 10                                                           #
'#    grid.TextMatrix(1, 1) = "abc"          ' 2+ indexes: ComLatePropRef     #
'#    grid.Cell(flexcpBackColor, 1, 1, 3, 3) = vbYellow                        #
'#    grid.Cell(1, 1).Text = "x"             ' typed child objects            #
'#    grid.AddItem("abc", 3)                 ' optional arguments              #
'#  Events still arrive at ComControl.OnEvent as (EventName, ComEventArgs);    #
'#  Args.ReadLng / WriteBool give the VB6 handler semantics for the arguments  #
'#  (Cancel = True) and <prefix>_EventSignature(EventName) prints the VB6      #
'#  declaration. GetMember / PutMember / Invoke below are the raw late-bound   #
'#  calls for members no wrapper covers - not the primary way to use a control.#
'###############################################################################
#include once "Control.bi"
#include once "tlb.bi"
#include once "WStringList.bi"

Using My.Sys.Forms

Namespace My.Sys.Forms

	'A control which hosts an ActiveX/OCX control by ProgID, calls its members
	'and receives its events (Windows only).
	Private Type ComControl Extends Control
	Private:
		FObj As ComObject            'the embedded hosted-control object (com.bi)
		FSrcIid As GUID              'resolved default source (event) interface
		FEventNames(Any) As String      'event cache filled on attach (tlb.bi)
		FEventDispids(Any) As Long
		FEventCount As Long = 0
		hAtl As HMODULE = NULL       'atl.dll (per instance, LoadLibrary refcounts)
		Declare Static Sub HandleIsAllocated(ByRef Sender As My.Sys.Forms.Control)
		Declare Static Sub EventDispatch(dispid As Long, nargs As Long, args As VARIANT Ptr Ptr, pResult As VARIANT Ptr, user As Any Ptr)
		Declare Sub DispatchEvent(dispid As Long, nargs As Long, args As VARIANT Ptr Ptr, pResult As VARIANT Ptr)
		Declare Function EventNameOf(dispid As Long) As String
		Declare Sub AttachHostedControl
		#ifndef ReadProperty_Off
			Declare Function ReadProperty(PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
	Public:
		'the ProgID of the hosted control (window text of AtlAxWin; changes
		'rehost the control at run time through RecreateWnd)
		Declare Property ProgID ByRef As WString
		Declare Property ProgID(ByRef Value As WString)
		Declare Property Connected As Boolean
		Declare Property Handle2 As IDispatch Ptr
		'the hosted control with a reference for the caller, who releases it (the
		'wrapper types of ComControlWrap do); NULL while nothing is hosted
		Declare Function NewReference As IDispatch Ptr
		Declare Property Inner As ComObject Ptr
		'bind one event by name through the source interface (the handler is
		'com.bi's simplified signature: sub(nargs, args As VARIANT Ptr Ptr))
		Declare Function BindEvent(ByRef evtName As String, handler As ComEventHandler, user As Any Ptr = NULL) As Boolean
		'every event of the default source interface ("" when not connected)
		Declare Sub GetEventNames(Names As WStringList)
		Declare Function EventIndexOf(ByRef evtName As String) As Long
		'raw late-bound member calls for members no typed wrapper covers (not
		'the VB6 way, see the header): empty ComVal / E_FAIL when not connected
		Declare Function Invoke(ByRef mName As String) As ComVal
		Declare Function Invoke(ByRef mName As String, ByRef a As ComArg) As ComVal
		Declare Function Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg) As ComVal
		Declare Function Invoke(ByRef mName As String, ByRef a As ComArg, ByRef b As ComArg, ByRef c As ComArg) As ComVal
		Declare Function GetMember(ByRef mName As String) As ComVal
		Declare Function GetMember(ByRef mName As String, ByRef a As ComArg) As ComVal
		Declare Function PutMember(ByRef mName As String, ByRef a As ComArg) As HRESULT
		Declare Static Sub WndProc(ByRef Message As Message)
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
		'the designer event: every event of the hosted control arrives here
		'with its arguments wrapped in ComEventArgs
		OnEvent As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ComControl, ByRef EventName As String, ByRef Args As ComEventArgs)
	End Type

	'VB6: Set g = Grid1.Object, then g.Rows = 10 / g.TextMatrix(1, 1) = "abc".
	'Hands the hosted control to a wrapper type generated from its type library
	'(mff/ComLateGen.bi, any ComLateDecl() type): the wrapper owns one IDispatch
	'reference, the ComControl keeps hosting the window and the events. The
	'wrapper is empty (IsNothing) while nothing is hosted.
	'   Dim grid As VSF_IVSFlexGrid = ComControlWrap(VSF_IVSFlexGrid, ComControl1)
	#define ComControlWrap(T, Host) T((Host).NewReference())

	#define QComControl(__Ptr__) (*Cast(ComControl Ptr, __Ptr__))

End Namespace

#ifndef __USE_MAKE__
	#include once "ComControl.bas"
#endif
