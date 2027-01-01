#include once "Component.bi"

Using My.Sys.ComponentModel

Namespace My.Sys.Forms
	Type HTTPRequest
		Headers As String
		ResourceAddress As String
		Body As String
	End Type
	Type HTTPResponse
		Headers As String
		StatusCode As Integer
		Body As String
		BodyFileName As String
		Reason As String
	End Type
	'The old misspelled name, kept for existing programs
	Type HTTPResponce As HTTPResponse
	
	'Provides a class for sending HTTP requests and receiving HTTP responses from a resource identified by a URI (Windows, Linux, Web).
	Type HTTPConnection Extends Component
		
	Private:
		FAbort As Boolean
		FPort As Integer
		FUseSSL As Boolean
		FUseSSLExplicitlySet As Boolean
	Public:
		#ifndef ReadProperty_Off
			Declare Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		'Get or set request cancellation.
		Declare Property Abort As Boolean
		Declare Property Abort(Value As Boolean)
		Declare Property Port As Integer
		Declare Property Port(Value As Integer)
		Declare Property UseSSL As Boolean
		Declare Property UseSSL(Value As Boolean)
		
		As String Host = "127.0.0.1"
		As Integer Timeout = 3000
		'Get response content and HTTP status code.
		Declare Sub CallMethod(HTTPMethod As String, ByRef Request As HTTPRequest, ByRef Response As HTTPResponse)
		Declare Constructor
		Declare Destructor
		OnReceive  As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As HTTPConnection, ByRef Request As HTTPRequest, ByRef Buffer As String)
		OnComplete As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As HTTPConnection, ByRef Request As HTTPRequest, ByRef Response As HTTPResponse)
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "HTTP.bas"
#endif
