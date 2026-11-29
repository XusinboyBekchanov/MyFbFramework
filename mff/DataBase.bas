'###############################################################################
'#  DataBase.bas                                                               #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Implementation of the DataBase component (see DataBase.bi)                 #
'###############################################################################

#include once "DataBase.bi"

#if defined(__USE_GTK__)
	'Dynamic loading on Linux/GTK (dlopen lives in libc on modern glibc;
	'GTK applications already link it transitively)
	Declare Function dlopen Alias "dlopen" (ByVal pFileName As ZString Ptr, ByVal lFlag As Long) As Any Ptr
	Declare Function dlsym Alias "dlsym" (ByVal pHandle As Any Ptr, ByVal pSymbol As ZString Ptr) As Any Ptr
	Declare Function dlclose Alias "dlclose" (ByVal pHandle As Any Ptr) As Long
	Const RTLD_NOW_DATA As Long = 2
#endif

Namespace My.Sys.Forms
	'===========================================================================
	' File helpers (namespace level, OUTSIDE the types): the DataBase.Open /
	' Close methods would otherwise shadow FB's Open / Close file statements
	' inside member bodies
	'===========================================================================
	Private Function DbFileOpenRead(ByRef sPath As String) As Integer
		Dim nF As Integer = FreeFile
		If Open(sPath For Binary Access Read As #nF) <> 0 Then Return -1
		Return nF
	End Function

	Private Function DbFileOpenWrite(ByRef sPath As String) As Integer
		Dim nF As Integer = FreeFile
		If Open(sPath For Binary Access Write As #nF) <> 0 Then Return -1
		Return nF
	End Function

	Private Function DbFileOpenEnc(ByRef sPath As String, ByRef sEnc As String) As Integer
		Dim nF As Integer = FreeFile
		If Open(sPath For Input Encoding sEnc As #nF) <> 0 Then Return -1
		Return nF
	End Function

	Private Sub DbFileClose(nF As Integer)
		If nF > 0 Then Close #nF
	End Sub

	'===========================================================================
	' Platform dynamic loading
	'===========================================================================
	#ifdef __USE_WINAPI__
		Private Function DataBase.SysLoadLibrary(ByRef dllPath As WString) As Any Ptr
			Return LoadLibrary(StrPtr(dllPath))
		End Function

		Private Function DataBase.SysGetProcAddress(pProcName As ZString Ptr) As Any Ptr
			Return GetProcAddress(Cast(HMODULE, FHLib), pProcName)
		End Function

		Private Sub DataBase.SysFreeLibrary(pHandle As Any Ptr)
			If pHandle Then FreeLibrary(Cast(HMODULE, pHandle))
		End Sub
	#elseif defined(__USE_GTK__)
		Private Function DataBase.SysLoadLibrary(ByRef dllPath As WString) As Any Ptr
			Dim sPath As String = ToUtf8(dllPath)
			Return dlopen(StrPtr(sPath), RTLD_NOW_DATA)
		End Function

		Private Function DataBase.SysGetProcAddress(pProcName As ZString Ptr) As Any Ptr
			Return dlsym(FHLib, pProcName)
		End Function

		Private Sub DataBase.SysFreeLibrary(pHandle As Any Ptr)
			If pHandle Then dlclose(pHandle)
		End Sub
	#else
		Private Function DataBase.SysLoadLibrary(ByRef dllPath As WString) As Any Ptr
			Return 0
		End Function

		Private Function DataBase.SysGetProcAddress(pProcName As ZString Ptr) As Any Ptr
			Return 0
		End Function

		Private Sub DataBase.SysFreeLibrary(pHandle As Any Ptr)
		End Sub
	#endif

	'===========================================================================
	' Small helpers
	'===========================================================================
	Private Sub DataBase.LogDiag(ByRef sMsg As WString)
		'The Debug namespace only exists in Application.bi / NoInterface.bi build
		'contexts, which this file must not depend on; OutputDebugString is
		'visible in DebugView and never breaks a build
		#ifdef __USE_WINAPI__
			Dim As WString Ptr pDiag
			WLet(pDiag, "MFF DataBase: " & sMsg)
			OutputDebugString(pDiag)
			WDeAllocate(pDiag)
		#endif
	End Sub

	Private Sub DataBase.WLetFromUtf8(ByRef pTarget As WString Ptr, ByRef sUtf8 As String)
		Dim As WString Ptr pConv = FromUtf8(StrPtr(sUtf8))
		If pConv Then
			WLet(pTarget, *pConv)
			WDeAllocate(pConv)
		Else
			WLet(pTarget, "")
		End If
	End Sub

	Private Sub DataBase.SetError(nErrCode As Long, ByRef sMsg As WString)
		FErrCode = nErrCode
		WLet(FErrMsg, sMsg)
		LogDiag("error " & Str(nErrCode) & ": " & sMsg)
		If OnError Then OnError(*Designer, This)
	End Sub

	Private Sub DataBase.SetErrorUtf8(nErrCode As Long, ByRef sMsgUtf8 As String)
		Dim As WString Ptr pMsg = FromUtf8(StrPtr(sMsgUtf8))
		If pMsg Then
			SetError(nErrCode, *pMsg)
			WDeAllocate(pMsg)
		Else
			SetError(nErrCode, "")
		End If
	End Sub

	'===========================================================================
	' Metadata UDT release helpers (namespace level, caller convenience)
	'===========================================================================
	Sub ClearDbColumnInfos(colInfos() As DbColumnInfo)
		For nIdx As Long = 0 To UBound(colInfos)
			WDeAllocate(colInfos(nIdx).pName)
			WDeAllocate(colInfos(nIdx).pDeclaredType)
			WDeAllocate(colInfos(nIdx).pDefaultValue)
		Next
		Erase colInfos
	End Sub

	Sub ClearDbForeignKeys(fkList() As DbForeignKey)
		For nIdx As Long = 0 To UBound(fkList)
			WDeAllocate(fkList(nIdx).pColumn)
			WDeAllocate(fkList(nIdx).pRefTable)
			WDeAllocate(fkList(nIdx).pRefColumn)
		Next
		Erase fkList
	End Sub

	'===========================================================================
	' Client library loading
	'===========================================================================
	Private Function DataBase.LoadClientLibrary() As Boolean
		If FHLib Then SysFreeLibrary(FHLib)
		FHLib = 0

		Dim sCandidates(1) As String
		Dim nCandidates As Long = 0
		If Len(*FDllFile) > 0 Then
			nCandidates = 1
			sCandidates(0) = *FDllFile
		Else
			Select Case FDbType
			Case DbSqlite
				nCandidates = 2
				sCandidates(0) = DbSqliteDllFile
				sCandidates(1) = DbSqliteDllFile2
			Case DbMySql
				nCandidates = 2
				sCandidates(0) = DbMySqlDllFile
				sCandidates(1) = DbMySqlDllFile2
			Case Else
				SetError(-1, "Unsupported database kind")
				Return False
			End Select
		End If

		For nTry As Long = 0 To nCandidates - 1
			If Len(sCandidates(nTry)) = 0 Then Continue For
			FHLib = SysLoadLibrary(sCandidates(nTry))
			If FHLib Then Exit For
		Next
		If FHLib = 0 Then
			SetError(-1, "Client library not found (" & *FDllFile & ")")
			Return False
		End If

		'Resolve every entry point; one missing = library unusable
		Select Case FDbType
		Case DbSqlite
			FSqliteLibVersion = Cast(PFNSQLITE3LIBVERSION, SysGetProcAddress("sqlite3_libversion"))
			FSqliteOpen = Cast(PFNSQLITE3OPEN, SysGetProcAddress("sqlite3_open"))
			FSqliteClose = Cast(PFNSQLITE3CLOSE, SysGetProcAddress("sqlite3_close"))
			FSqliteErrCode = Cast(PFNSQLITE3ERRCODE, SysGetProcAddress("sqlite3_errcode"))
			FSqliteErrMsg = Cast(PFNSQLITE3ERRMSG, SysGetProcAddress("sqlite3_errmsg"))
			FSqliteBusyTimeout = Cast(PFNSQLITE3BUSYTIMEOUT, SysGetProcAddress("sqlite3_busy_timeout"))
			FSqlitePrepareV2 = Cast(PFNSQLITE3PREPAREV2, SysGetProcAddress("sqlite3_prepare_v2"))
			FSqliteStep = Cast(PFNSQLITE3STEP, SysGetProcAddress("sqlite3_step"))
			FSqliteReset = Cast(PFNSQLITE3RESET, SysGetProcAddress("sqlite3_reset"))
			FSqliteFinalize = Cast(PFNSQLITE3FINALIZE, SysGetProcAddress("sqlite3_finalize"))
			FSqliteBindText = Cast(PFNSQLITE3BINDTEXT, SysGetProcAddress("sqlite3_bind_text"))
			FSqliteBindBlob = Cast(PFNSQLITE3BINDBLOB, SysGetProcAddress("sqlite3_bind_blob"))
			FSqliteBindInt64 = Cast(PFNSQLITE3BINDINT64, SysGetProcAddress("sqlite3_bind_int64"))
			FSqliteBindDouble = Cast(PFNSQLITE3BINDDOUBLE, SysGetProcAddress("sqlite3_bind_double"))
			FSqliteBindNull = Cast(PFNSQLITE3BINDNULL, SysGetProcAddress("sqlite3_bind_null"))
			FSqliteBindParameterCount = Cast(PFNSQLITE3BINDPARAMETERCOUNT, SysGetProcAddress("sqlite3_bind_parameter_count"))
			FSqliteClearBindings = Cast(PFNSQLITE3CLEARBINDINGS, SysGetProcAddress("sqlite3_clear_bindings"))
			FSqliteColumnCount = Cast(PFNSQLITE3COLUMNCOUNT, SysGetProcAddress("sqlite3_column_count"))
			FSqliteColumnName = Cast(PFNSQLITE3COLUMNNAME, SysGetProcAddress("sqlite3_column_name"))
			FSqliteColumnType = Cast(PFNSQLITE3COLUMNTYPE, SysGetProcAddress("sqlite3_column_type"))
			FSqliteColumnDeclType = Cast(PFNSQLITE3COLUMNDECLTYPE, SysGetProcAddress("sqlite3_column_decltype"))
			FSqliteColumnText = Cast(PFNSQLITE3COLUMNTEXT, SysGetProcAddress("sqlite3_column_text"))
			FSqliteColumnBlob = Cast(PFNSQLITE3COLUMNBLOB, SysGetProcAddress("sqlite3_column_blob"))
			FSqliteColumnBytes = Cast(PFNSQLITE3COLUMNBYTES, SysGetProcAddress("sqlite3_column_bytes"))
			FSqliteColumnInt64 = Cast(PFNSQLITE3COLUMNINT64, SysGetProcAddress("sqlite3_column_int64"))
			FSqliteColumnDouble = Cast(PFNSQLITE3COLUMNDOUBLE, SysGetProcAddress("sqlite3_column_double"))
			FSqliteChanges = Cast(PFNSQLITE3CHANGES, SysGetProcAddress("sqlite3_changes"))
			FSqliteLastInsertRowId = Cast(PFNSQLITE3LASTINSERTROWID, SysGetProcAddress("sqlite3_last_insert_rowid"))
			'Optional entry points (older libraries may miss them): query cancel
			FSqliteInterrupt = Cast(PFNSQLITE3INTERRUPT, SysGetProcAddress("sqlite3_interrupt"))
			If FSqliteOpen = 0 OrElse FSqliteClose = 0 OrElse FSqlitePrepareV2 = 0 OrElse _
				FSqliteStep = 0 OrElse FSqliteFinalize = 0 OrElse FSqliteErrMsg = 0 Then
				SysFreeLibrary(FHLib)
				FHLib = 0
				SetError(-1, "sqlite3 library misses required entry points")
				Return False
			End If
		Case DbMySql
			FMyInit = Cast(PFNMYSQLINIT, SysGetProcAddress("mysql_init"))
			FMyRealConnect = Cast(PFNMYSQLREALCONNECT, SysGetProcAddress("mysql_real_connect"))
			FMyClose = Cast(PFNMYSQLCLOSE, SysGetProcAddress("mysql_close"))
			FMyQuery = Cast(PFNMYSQLQUERY, SysGetProcAddress("mysql_query"))
			FMyStoreResult = Cast(PFNMYSQLSTORERESULT, SysGetProcAddress("mysql_store_result"))
			FMyFreeResult = Cast(PFNMYSQLFREERESULT, SysGetProcAddress("mysql_free_result"))
			FMyFetchRow = Cast(PFNMYSQLFETCHROW, SysGetProcAddress("mysql_fetch_row"))
			FMyFetchLengths = Cast(PFNMYSQLFETCHLENGTHS, SysGetProcAddress("mysql_fetch_lengths"))
			FMyNumRows = Cast(PFNMYSQLNUMROWS, SysGetProcAddress("mysql_num_rows"))
			FMyNumFields = Cast(PFNMYSQLNUMFIELDS, SysGetProcAddress("mysql_num_fields"))
			FMyFetchFields = Cast(PFNMYSQLFETCHFIELDS, SysGetProcAddress("mysql_fetch_fields"))
			FMyFieldCount = Cast(PFNMYSQLFIELDCOUNT, SysGetProcAddress("mysql_field_count"))
			FMyAffectedRows = Cast(PFNMYSQLAFFECTEDROWS, SysGetProcAddress("mysql_affected_rows"))
			FMyInsertId = Cast(PFNMYSQLINSERTID, SysGetProcAddress("mysql_insert_id"))
			FMyErrNo = Cast(PFNMYSQLERRNO, SysGetProcAddress("mysql_errno"))
			FMyError = Cast(PFNMYSQLERROR, SysGetProcAddress("mysql_error"))
			FMyRealEscapeString = Cast(PFNMYSQLREALESCAPESTRING, SysGetProcAddress("mysql_real_escape_string"))
			FMySetCharacterSet = Cast(PFNMYSQLSETCHARACTERSET, SysGetProcAddress("mysql_set_character_set"))
			FMyGetClientVersion = Cast(PFNMYSQLGETCLIENTVERSION, SysGetProcAddress("mysql_get_client_version"))
			FMyGetClientInfo = Cast(PFNMYSQLGETCLIENTINFO, SysGetProcAddress("mysql_get_client_info"))
			FMyGetServerInfo = Cast(PFNMYSQLGETSERVERINFO, SysGetProcAddress("mysql_get_server_info"))
			'Optional entry point: thread id for KILL QUERY from a control connection
			FMyThreadId = Cast(PFNMYSQLTHREADID, SysGetProcAddress("mysql_thread_id"))
			If FMyInit = 0 OrElse FMyRealConnect = 0 OrElse FMyClose = 0 OrElse FMyQuery = 0 OrElse _
				FMyStoreResult = 0 OrElse FMyFreeResult = 0 OrElse FMyFetchRow = 0 OrElse FMyError = 0 Then
				SysFreeLibrary(FHLib)
				FHLib = 0
				SetError(-1, "MySQL client library misses required entry points")
				Return False
			End If
			'MYSQL_FIELD layout differs since MySQL 8.0.1 (catalog/def removed)
			If FMyGetClientVersion <> 0 Then
				If FMyGetClientVersion() >= 80001 Then
					FMyFieldStride = SizeOf(MySqlFieldMysql8)
				Else
					FMyFieldStride = SizeOf(MySqlFieldLegacy)
				End If
			Else
				FMyFieldStride = SizeOf(MySqlFieldLegacy)
			End If
		End Select
		Return True
	End Function

	'===========================================================================
	' Open / Close
	'===========================================================================
	Private Function DataBase.OpenSqlite() As Boolean
		Dim sPathUtf8 As String = ToUtf8(*FDbName)
		Dim As Long nRes = FSqliteOpen(StrPtr(sPathUtf8), @FSqlDb)
		If nRes <> SQLITE_OK Then
			Dim sMsg As String = "cannot open database"
			If FSqlDb <> 0 Then
				Dim pMsg As ZString Ptr = FSqliteErrMsg(FSqlDb)
				If pMsg Then sMsg = *pMsg
				FSqliteClose(FSqlDb)
				FSqlDb = 0
			End If
			SetErrorUtf8(nRes, sMsg)
			Return False
		End If
		If FSqliteBusyTimeout Then
			Dim nBusy As Long = FBusyTimeout
			If nBusy < 0 Then nBusy = 0
			FSqliteBusyTimeout(FSqlDb, nBusy)
		End If
		FConnected = True
		FErrCode = 0
		WLet(FErrMsg, "")
		If OnOpen Then OnOpen(*Designer, This)
		Return True
	End Function

	Private Function DataBase.OpenMySql() As Boolean
		FMyDb = FMyInit(0)
		If FMyDb = 0 Then
			SetError(-1, "mysql_init failed")
			Return False
		End If
		Dim sHostUtf8 As String = ToUtf8(*FHost)
		Dim sUserUtf8 As String = ToUtf8(*FUser)
		Dim sPassUtf8 As String = ToUtf8(*FPassword)
		Dim sDbUtf8 As String = ToUtf8(*FDbName)
		Dim pH As ZString Ptr = 0
		If Len(sHostUtf8) > 0 Then pH = StrPtr(sHostUtf8)
		Dim pU As ZString Ptr = 0
		If Len(sUserUtf8) > 0 Then pU = StrPtr(sUserUtf8)
		Dim pP As ZString Ptr = 0
		If Len(sPassUtf8) > 0 Then pP = StrPtr(sPassUtf8)
		Dim pD As ZString Ptr = 0
		If Len(sDbUtf8) > 0 Then pD = StrPtr(sDbUtf8)
		Dim pLink As Any Ptr = FMyRealConnect(FMyDb, pH, pU, pP, pD, FPort, 0, 0)
		If pLink = 0 Then
			Dim sMsg As String = "cannot connect to MySQL server"
			Dim pMsg As ZString Ptr = FMyError(FMyDb)
			If pMsg AndAlso Len(*pMsg) > 0 Then sMsg = *pMsg
			FMyClose(FMyDb)
			FMyDb = 0
			SetErrorUtf8(-1, sMsg)
			Return False
		End If
		'Ensure full utf8 support so Chinese text round-trips; older client
		'libraries miss utf8mb4, fall back to utf8
		Dim sCsUtf8 As String = ToUtf8(*FCharSet)
		If Len(sCsUtf8) = 0 Then sCsUtf8 = "utf8mb4"
		If FMySetCharacterSet Then
			If FMySetCharacterSet(FMyDb, StrPtr(sCsUtf8)) <> 0 Then
				Dim sCsFallback As String = "utf8"
				FMySetCharacterSet(FMyDb, StrPtr(sCsFallback))
			End If
		End If
		FConnected = True
		FErrCode = 0
		WLet(FErrMsg, "")
		If OnOpen Then OnOpen(*Designer, This)
		Return True
	End Function

	Private Function DataBase.Open() As Boolean
		Close()
		If Len(*FDbName) = 0 Then
			SetError(-1, "DatabaseName is empty")
			Return False
		End If
		Select Case FDbType
		Case DbSqlite, DbMySql
		Case Else
			SetError(-1, "Unsupported database kind")
			Return False
		End Select
		If Not LoadClientLibrary() Then Return False
		Select Case FDbType
		Case DbSqlite : Return OpenSqlite()
		Case DbMySql : Return OpenMySql()
		End Select
		Return False
	End Function

	Private Sub DataBase.Close()
		CursorClose()
		If FSqlDb Then
			FSqliteClose(FSqlDb)
			FSqlDb = 0
		End If
		If FMyDb Then
			FMyClose(FMyDb)
			FMyDb = 0
		End If
		If FHLib Then
			SysFreeLibrary(FHLib)
			FHLib = 0
		End If
		If FConnected Then
			FConnected = False
			FInTrans = False
			If OnClose Then OnClose(*Designer, This)
		End If
		FErrCode = 0
		WLet(FErrMsg, "")
	End Sub

	Private Function DataBase.OpenConnStr(ByRef connStr As WString) As Boolean
		Dim posScheme As Long = InStr(connStr, "://")
		If posScheme <= 1 Then
			SetError(-1, "Connection string needs a scheme: sqlite://... or mysql://...")
			Return False
		End If
		Dim sScheme As String = UCase(ToUtf8(Mid(connStr, 1, posScheme - 1)))
		Dim As WString Ptr pRest
		WLet(pRest, Mid(connStr, posScheme + 3))
		Dim sRestUtf8 As String = UrlDecodeUtf8(ToUtf8(*pRest))
		Dim sRestNoDecode As String = ToUtf8(*pRest)
		WDeAllocate(pRest)

		Select Case sScheme
		Case "SQLITE"
			DbType = DbSqlite
			WLetFromUtf8(FDbName, sRestUtf8)
			Return Open()
		Case "MYSQL"
			DbType = DbMySql
			'Authority = part before the first "/" (percent decoding per part)
			Dim posSlash As Long = InStr(sRestNoDecode, "/")
			Dim sAuthUtf8 As String, sDbUtf8 As String
			If posSlash > 0 Then
				sAuthUtf8 = Mid(sRestNoDecode, 1, posSlash - 1)
				sDbUtf8 = UrlDecodeUtf8(Mid(sRestNoDecode, posSlash + 1))
			Else
				sAuthUtf8 = sRestNoDecode
				sDbUtf8 = ""
			End If
			'Split the last "@" of the authority into userinfo / hostport
			Dim posAt As Long = 0
			For nScan As Long = Len(sAuthUtf8) To 1 Step -1
				If Mid(sAuthUtf8, nScan, 1) = "@" Then posAt = nScan : Exit For
			Next
			Dim sUserInfoUtf8 As String = ""
			Dim sHostPortUtf8 As String = sAuthUtf8
			If posAt > 0 Then
				sUserInfoUtf8 = Mid(sAuthUtf8, 1, posAt - 1)
				sHostPortUtf8 = Mid(sAuthUtf8, posAt + 1)
			End If
			Dim posColon As Long = InStr(sUserInfoUtf8, ":")
			If posColon > 0 Then
				WLetFromUtf8(FUser, UrlDecodeUtf8(Mid(sUserInfoUtf8, 1, posColon - 1)))
				WLetFromUtf8(FPassword, UrlDecodeUtf8(Mid(sUserInfoUtf8, posColon + 1)))
			ElseIf Len(sUserInfoUtf8) > 0 Then
				WLetFromUtf8(FUser, UrlDecodeUtf8(sUserInfoUtf8))
			End If
			Dim posPort As Long = 0
			For nScan As Long = Len(sHostPortUtf8) To 1 Step -1
				If Mid(sHostPortUtf8, nScan, 1) = ":" Then posPort = nScan : Exit For
			Next
			If posPort > 0 Then
				WLetFromUtf8(FHost, UrlDecodeUtf8(Mid(sHostPortUtf8, 1, posPort - 1)))
				FPort = CULng(Val(Mid(sHostPortUtf8, posPort + 1)))
			Else
				WLetFromUtf8(FHost, UrlDecodeUtf8(sHostPortUtf8))
			End If
			WLetFromUtf8(FDbName, sDbUtf8)
			Return Open()
		Case Else
			SetError(-1, "Unknown connection string scheme: " & sScheme)
			Return False
		End Select
	End Function

	'===========================================================================
	' Execute / query
	'===========================================================================
	Private Function DataBase.ExecUtf8(ByRef sqlUtf8 As String) As Long
		If Not FConnected Then
			SetError(-1, "Database is not open")
			Return -1
		End If
		Select Case FDbType
		Case DbSqlite
			Dim pStmt As Any Ptr = 0
			Dim As Long nRes = FSqlitePrepareV2(FSqlDb, StrPtr(sqlUtf8), Len(sqlUtf8), @pStmt, 0)
			If nRes <> SQLITE_OK Then
				Dim sMsg As String = "SQL error"
				Dim pMsg As ZString Ptr = FSqliteErrMsg(FSqlDb)
				If pMsg Then sMsg = *pMsg
				SetErrorUtf8(FSqliteErrCode(FSqlDb), sMsg)
				If pStmt Then FSqliteFinalize(pStmt)
				Return -1
			End If
			If pStmt = 0 Then
				'whitespace / comment-only text: nothing to execute
				FErrCode = 0
				WLet(FErrMsg, "")
				Return 0
			End If
			nRes = FSqliteStep(pStmt)
			If nRes <> SQLITE_DONE AndAlso nRes <> SQLITE_ROW Then
				Dim sMsg As String = "SQL error"
				Dim pMsg As ZString Ptr = FSqliteErrMsg(FSqlDb)
				If pMsg Then sMsg = *pMsg
				SetErrorUtf8(FSqliteErrCode(FSqlDb), sMsg)
				FSqliteFinalize(pStmt)
				Return -1
			End If
			FSqliteFinalize(pStmt)
			FErrCode = 0
			WLet(FErrMsg, "")
			Return FSqliteChanges(FSqlDb)
		Case DbMySql
			If FMyQuery(FMyDb, StrPtr(sqlUtf8)) <> 0 Then
				Dim sMsg As String = "SQL error"
				Dim pMsg As ZString Ptr = FMyError(FMyDb)
				If pMsg Then sMsg = *pMsg
				SetErrorUtf8(FMyErrNo(FMyDb), sMsg)
				Return -1
			End If
			FErrCode = 0
			WLet(FErrMsg, "")
			Return CLng(FMyAffectedRows(FMyDb))
		End Select
		Return -1
	End Function

	Private Function DataBase.ExecCheckedUtf8(ByRef sqlUtf8 As String) As Long
		Dim As WString Ptr pSql = FromUtf8(StrPtr(sqlUtf8))
		Dim nHookRes As Long = 0
		If pSql Then
			nHookRes = FireExecute(*pSql)
			WDeAllocate(pSql)
		End If
		If nHookRes <> 0 Then
			SetError(-1, "SQL cancelled by OnExecute hook")
			Return -1
		End If
		Return ExecUtf8(sqlUtf8)
	End Function

	Private Function DataBase.ExecChecked(ByRef sql As WString) As Long
		Return ExecCheckedUtf8(ToUtf8(sql))
	End Function

	Private Function DataBase.Execute(ByRef sql As WString) As Long
		Return ExecChecked(sql)
	End Function

	'===========================================================================
	' Multi statement script execution
	'===========================================================================
	'Removes leading / trailing whitespace bytes. The stock Trim of this fbc
	'build keeps linefeeds, which would turn a trailing LF of a script into a
	'phantom statement, so the script split strips byte level instead.
	Private Function DataBase.StripWsUtf8(ByRef sUtf8 As String) As String
		Dim nLen As Long = Len(sUtf8)
		Dim nFirst As Long = 1
		While nFirst <= nLen AndAlso sUtf8[nFirst - 1] <= 32
			nFirst += 1
		Wend
		Dim nLast As Long = nLen
		While nLast >= nFirst AndAlso sUtf8[nLast - 1] <= 32
			nLast -= 1
		Wend
		If nLast < nFirst Then Return ""
		Return Mid(sUtf8, nFirst, nLast - nFirst + 1)
	End Function

	'Reports whether a statement text holds any byte that is neither whitespace
	'nor part of a --, #, /* */ comment (comment-only statements are dropped)
	Private Function DataBase.HasSqlTokensUtf8(ByRef sUtf8 As String) As Boolean
		Dim nLen As Long = Len(sUtf8)
		Dim nPos As Long = 1
		While nPos <= nLen
			Dim nByte As Long = sUtf8[nPos - 1]
			If nByte <= 32 Then
				nPos += 1
			ElseIf nByte = 45 AndAlso nPos < nLen AndAlso sUtf8[nPos] = 45 Then
				While nPos <= nLen AndAlso sUtf8[nPos - 1] <> 13 AndAlso sUtf8[nPos - 1] <> 10
					nPos += 1
				Wend
			ElseIf nByte = 35 Then
				While nPos <= nLen AndAlso sUtf8[nPos - 1] <> 13 AndAlso sUtf8[nPos - 1] <> 10
					nPos += 1
				Wend
			ElseIf nByte = 47 AndAlso nPos < nLen AndAlso sUtf8[nPos] = 42 Then
				nPos += 2
				While nPos <= nLen
					If sUtf8[nPos - 1] = 42 AndAlso nPos < nLen AndAlso sUtf8[nPos] = 47 Then
						nPos += 2
						Exit While
					End If
					nPos += 1
				Wend
			Else
				Return True
			End If
		Wend
		Return False
	End Function

	Private Function DataBase.SplitScriptStatementsUtf8(ByRef sqlUtf8 As String, stmts() As String) As Long
		'Splits on ';' separators that sit outside '...' strings, "..." strings,
		'`...` and [...] identifiers and --, # (MySQL), /* */ comments. The work
		'is byte level: the delimiters are ASCII, so UTF-8 payload bytes are
		'never confused with them. Comments stay inside their statement; empty
		'(whitespace only) statements are dropped. A CREATE [TEMP] TRIGGER
		'statement is kept whole through its BEGIN ... END body (inner ';'
		'do not split; the ';' right after END closes the statement).
		Erase stmts
		Dim nLen As Long = Len(sqlUtf8)
		Dim nCount As Long = 0
		Dim sCur As String = ""
		Dim nSegStart As Long = 1       'start of the pending plain run (1-based)
		Dim nPos As Long = 1
		'CREATE TRIGGER body tracking
		Dim sWord As String = ""        'letters currently being read
		Dim sPrevWord As String = ""    'previous word (lowercase)
		Dim bStmtStart As Boolean = True 'no token seen yet in this statement
		Dim bSawCreate As Boolean = False
		Dim bTriggerBody As Boolean = False
		Dim bCaseDepth As Long = 0      'inner CASE ... END pairs of the body
		Dim bExpectEndSemi As Boolean = False 'body END seen, waiting for the ';'
		While nPos <= nLen
			Dim nByte As Long = sqlUtf8[nPos - 1]
			If (nByte >= 65 AndAlso nByte <= 90) OrElse (nByte >= 97 AndAlso nByte <= 122) Then
				'letter: extend the current word
				sWord &= Chr(nByte)
				nPos += 1
			ElseIf nByte = 39 OrElse nByte = 34 OrElse nByte = 96 Then
				'quoted string / identifier run: copy it verbatim
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				Dim nQuote As Long = nByte
				Dim nRunEnd As Long = nPos + 1
				While nRunEnd <= nLen
					Dim nInner As Long = sqlUtf8[nRunEnd - 1]
					If nInner = nQuote Then
						'doubled quote = escaped literal quote (not for backticks)
						If nQuote <> 96 AndAlso nRunEnd < nLen AndAlso sqlUtf8[nRunEnd] = nQuote Then
							nRunEnd += 2
						Else
							nRunEnd += 1
							Exit While
						End If
					ElseIf nInner = 92 AndAlso FDbType = DbMySql AndAlso nQuote <> 96 AndAlso nRunEnd < nLen Then
						'MySQL backslash escape inside a string literal
						nRunEnd += 2
					Else
						nRunEnd += 1
					End If
				Wend
				sCur &= Mid(sqlUtf8, nSegStart, nRunEnd - nSegStart)
				nPos = nRunEnd
				nSegStart = nPos
				bStmtStart = False
			ElseIf nByte = 91 Then
				'[...] identifier: copy it verbatim
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				Dim nRunEnd As Long = nPos + 1
				While nRunEnd <= nLen AndAlso sqlUtf8[nRunEnd - 1] <> 93
					nRunEnd += 1
				Wend
				If nRunEnd <= nLen Then nRunEnd += 1
				sCur &= Mid(sqlUtf8, nSegStart, nRunEnd - nSegStart)
				nPos = nRunEnd
				nSegStart = nPos
				bStmtStart = False
			ElseIf nByte = 45 AndAlso nPos < nLen AndAlso sqlUtf8[nPos] = 45 Then
				'-- line comment: keep the text, just skip to the line end
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				Dim nRunEnd As Long = nPos
				While nRunEnd <= nLen
					Dim nCmnt As Long = sqlUtf8[nRunEnd - 1]
					If nCmnt = 13 OrElse nCmnt = 10 Then Exit While
					nRunEnd += 1
				Wend
				nPos = nRunEnd
			ElseIf nByte = 35 AndAlso FDbType = DbMySql Then
				'# line comment (MySQL dialect)
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				Dim nRunEnd As Long = nPos
				While nRunEnd <= nLen
					Dim nCmnt As Long = sqlUtf8[nRunEnd - 1]
					If nCmnt = 13 OrElse nCmnt = 10 Then Exit While
					nRunEnd += 1
				Wend
				nPos = nRunEnd
			ElseIf nByte = 47 AndAlso nPos < nLen AndAlso sqlUtf8[nPos] = 42 Then
				'/* block comment: keep the text, skip past the */
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				Dim nRunEnd As Long = nPos + 2
				While nRunEnd <= nLen
					If sqlUtf8[nRunEnd - 1] = 42 AndAlso nRunEnd < nLen AndAlso sqlUtf8[nRunEnd] = 47 Then
						nRunEnd += 2
						Exit While
					End If
					nRunEnd += 1
				Wend
				nPos = nRunEnd
			ElseIf nByte = 59 Then
				'; handling: inside a trigger body inner '; stay in the block;
				'the ';' right after END closes the whole trigger statement
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				If bTriggerBody AndAlso bExpectEndSemi = False Then
					nPos += 1
				Else
					sCur &= Mid(sqlUtf8, nSegStart, nPos - nSegStart)
					Dim sTrimmed As String = StripWsUtf8(sCur)
					If HasSqlTokensUtf8(sTrimmed) Then
						ReDim Preserve stmts(nCount)
						stmts(nCount) = sTrimmed
						nCount += 1
					End If
					sCur = ""
					bTriggerBody = False
					bExpectEndSemi = False
					bSawCreate = False
					bStmtStart = True
					nPos += 1
					nSegStart = nPos
				End If
			Else
				If nByte > 32 Then bStmtStart = False
				SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
				sWord = ""
				nPos += 1
			End If
		Wend
		SettleSplitWord(sWord, sPrevWord, bStmtStart, bSawCreate, bTriggerBody, bCaseDepth, bExpectEndSemi)
		sWord = ""
		'flush the tail after the last separator
		sCur &= Mid(sqlUtf8, nSegStart, nLen - nSegStart + 1)
		Dim sTail As String = StripWsUtf8(sCur)
		If HasSqlTokensUtf8(sTail) Then
			ReDim Preserve stmts(nCount)
			stmts(nCount) = sTail
			nCount += 1
		End If
		Return nCount
	End Function

	'Settles one word of the script splitter into the CREATE TRIGGER state
	'machine: recognizes CREATE [TEMP] TRIGGER at statement start, tracks the
	'body through inner CASE ... END pairs and arms the END'; closer.
	Private Sub DataBase.SettleSplitWord(ByRef sWord As String, ByRef sPrevWord As String, ByRef bStmtStart As Boolean, ByRef bSawCreate As Boolean, ByRef bTriggerBody As Boolean, ByRef bCaseDepth As Long, ByRef bExpectEndSemi As Boolean)
		If Len(sWord) = 0 Then Exit Sub
		Dim sW As String = LCase(sWord)
		Dim bHaveCreate As Boolean = bSawCreate
		If bTriggerBody Then
			'inner CASE ... END pairs nest; the body's final END closes it
			If sW = "case" Then
				bCaseDepth += 1
			ElseIf sW = "end" Then
				If bCaseDepth > 0 Then
					bCaseDepth -= 1
				Else
					bExpectEndSemi = True
				End If
			End If
		ElseIf bExpectEndSemi = False Then
			If sW = "create" AndAlso bStmtStart Then
				bSawCreate = True
			ElseIf sW = "trigger" AndAlso bHaveCreate Then
				bTriggerBody = True
				bCaseDepth = 0
			ElseIf CBool(sW = "temp") OrElse CBool(sW = "temporary") AndAlso bHaveCreate Then
				'CREATE TEMP[ORARY] TRIGGER: keep the flag alive
			Else
				bSawCreate = False
			End If
		End If
		sPrevWord = sW
		bStmtStart = False
	End Sub

	Private Function DataBase.ExecuteScriptUtf8(ByRef sqlUtf8 As String, ByRef stmtCount As Long, bErrorStop As Boolean) As Long
		stmtCount = 0
		If Not FConnected Then
			SetError(-1, "Database is not open")
			Return -1
		End If
		Dim stmts() As String
		Dim nTotal As Long = SplitScriptStatementsUtf8(sqlUtf8, stmts())
		Dim nOK As Long = 0
		For nIdx As Long = 0 To nTotal - 1
			stmtCount += 1
			If ExecCheckedUtf8(stmts(nIdx)) >= 0 Then
				nOK += 1
			ElseIf bErrorStop Then
				Return -1
			End If
		Next
		Return nOK
	End Function

	'Executes a multi statement script. Return value: the count of statements
	'executed OK, or -1 when bErrorStop stopped at the first failed statement.
	'stmtCount always receives the number of statements processed so far.
	Private Function DataBase.ExecuteScript(ByRef sql As WString, ByRef stmtCount As Long, bErrorStop As Boolean = True) As Long
		Return ExecuteScriptUtf8(ToUtf8(sql), stmtCount, bErrorStop)
	End Function

	'Splits a script into single statements without executing them
	Private Function DataBase.SplitScript(ByRef sql As WString, stmts() As String) As Long
		Return SplitScriptStatementsUtf8(ToUtf8(sql), stmts())
	End Function

	Private Function DataBase.ScalarUtf8(ByRef sqlUtf8 As String) As String
		If Not CursorOpenInternal(sqlUtf8) Then Return ""
		Dim sValue As String = ""
		If CursorNext() Then sValue = CursorCellUtf8(0)
		CursorClose()
		Return sValue
	End Function

	Private Function DataBase.ExecScalar(ByRef sql As WString) ByRef As WString
		If FireExecute(sql) <> 0 Then
			SetError(-1, "SQL cancelled by OnExecute hook")
			WLet(FTempValue, "")
			Return *FTempValue
		End If
		WLetFromUtf8(FTempValue, ScalarUtf8(ToUtf8(sql)))
		Return *FTempValue
	End Function

	'===========================================================================
	' Transactions
	'===========================================================================
	Private Sub DataBase.BeginTrans()
		If FInTrans OrElse Not FConnected Then Exit Sub
		If ExecUtf8("BEGIN") >= 0 Then FInTrans = True
	End Sub

	Private Function DataBase.CommitTrans() As Boolean
		If Not FInTrans Then Return True
		Dim nRes As Long = ExecUtf8("COMMIT")
		FInTrans = False
		Return nRes >= 0
	End Function

	Private Function DataBase.RollBackTrans() As Boolean
		If Not FInTrans Then Return True
		Dim nRes As Long = ExecUtf8("ROLLBACK")
		FInTrans = False
		Return nRes >= 0
	End Function

	Private Function DataBase.LastInsertId() As LongInt
		If Not FConnected Then Return 0
		Select Case FDbType
		Case DbSqlite : Return FSqliteLastInsertRowId(FSqlDb)
		Case DbMySql : Return FMyInsertId(FMyDb)
		End Select
		Return 0
	End Function

	Private Function DataBase.AffectedRows() As Long
		If Not FConnected Then Return 0
		Select Case FDbType
		Case DbSqlite : Return FSqliteChanges(FSqlDb)
		Case DbMySql : Return CLng(FMyAffectedRows(FMyDb))
		End Select
		Return 0
	End Function

	'===========================================================================
	' Table helpers
	'===========================================================================
	Private Function DataBase.TableExists(ByRef tableName As WString) As Boolean
		Select Case FDbType
		Case DbSqlite
			Dim sSql As String = "SELECT 1 FROM sqlite_master WHERE type='table' AND lower(name)=lower(" & _
				QuoteSqlUtf8(ToUtf8(tableName)) & ") LIMIT 1"
			Return Len(ScalarUtf8(sSql)) > 0
		Case DbMySql
			Dim sSql As String = "SHOW TABLES LIKE " & QuoteSqlUtf8(ToUtf8(tableName))
			Return Len(ScalarUtf8(sSql)) > 0
		End Select
		Return False
	End Function

	Private Function DataBase.TableNames(pTableNames() As WString Ptr) As Long
		Dim nCount As Long = 0
		Erase pTableNames
		Dim bOK As Boolean = False
		Select Case FDbType
		Case DbSqlite
			bOK = CursorOpen("SELECT name FROM sqlite_master WHERE type='table' ORDER BY name")
		Case DbMySql
			bOK = CursorOpen("SHOW TABLES")
		End Select
		If Not bOK Then Return 0
		While CursorNext()
			Dim sName As String = CursorCellUtf8(0)
			Dim As WString Ptr pName = FromUtf8(StrPtr(sName))
			If pName = 0 Then WLet(pName, "")
			ReDim Preserve pTableNames(nCount)
			pTableNames(nCount) = pName
			nCount += 1
		Wend
		CursorClose()
		Return nCount
	End Function

	Private Function DataBase.ColumnNames(ByRef tableName As WString, pColumnNames() As WString Ptr) As Long
		Dim nCount As Long = 0
		Erase pColumnNames
		Dim bOK As Boolean = False
		Select Case FDbType
		Case DbSqlite
			bOK = CursorOpen("PRAGMA table_info(" & QuoteSqlUtf8(ToUtf8(tableName)) & ")")
		Case DbMySql
			bOK = CursorOpen("SHOW COLUMNS FROM " & QuoteIdentUtf8(ToUtf8(tableName)))
		End Select
		If Not bOK Then Return 0
		While CursorNext()
			'PRAGMA table_info: the name is column 1 (cid is column 0);
			'SHOW COLUMNS: Field is column 0
			Dim sName As String = CursorCellUtf8(IIf(FDbType = DbSqlite, 1, 0))
			Dim As WString Ptr pName = FromUtf8(StrPtr(sName))
			If pName = 0 Then WLet(pName, "")
			ReDim Preserve pColumnNames(nCount)
			pColumnNames(nCount) = pName
			nCount += 1
		Wend
		CursorClose()
		Return nCount
	End Function

	'===========================================================================
	' Metadata (object browser support; internal cursor, no OnExecute hook)
	'===========================================================================
	Private Function DataBase.FillNameListUtf8(ByRef sqlUtf8 As String, nColIdx As Long, pNames() As WString Ptr) As Long
		Erase pNames
		If Not CursorOpenInternal(sqlUtf8) Then Return 0
		Dim nCount As Long = 0
		While CursorNext()
			Dim sName As String = CursorCellUtf8(nColIdx)
			Dim As WString Ptr pName = FromUtf8(StrPtr(sName))
			If pName = 0 Then WLet(pName, "")
			ReDim Preserve pNames(nCount)
			pNames(nCount) = pName
			nCount += 1
		Wend
		CursorClose()
		Return nCount
	End Function

	Private Function DataBase.Databases(pDbNames() As WString Ptr) As Long
		Select Case FDbType
		Case DbSqlite
			Erase pDbNames
			Dim As WString Ptr pMain = 0
			WLet(pMain, "main")
			ReDim Preserve pDbNames(0)
			pDbNames(0) = pMain
			Return 1
		Case DbMySql
			Return FillNameListUtf8("SHOW DATABASES", 0, pDbNames())
		End Select
		Return 0
	End Function

	Private Function DataBase.ViewNames(pViewNames() As WString Ptr) As Long
		Select Case FDbType
		Case DbSqlite
			Return FillNameListUtf8("SELECT name FROM sqlite_master WHERE type='view' ORDER BY name", 0, pViewNames())
		Case DbMySql
			Return FillNameListUtf8("SELECT table_name FROM information_schema.tables WHERE table_schema=DATABASE() AND table_type='VIEW' ORDER BY table_name", 0, pViewNames())
		End Select
		Return 0
	End Function

	Private Function DataBase.TriggerNames(pTriggerNames() As WString Ptr) As Long
		Select Case FDbType
		Case DbSqlite
			Return FillNameListUtf8("SELECT name FROM sqlite_master WHERE type='trigger' ORDER BY name", 0, pTriggerNames())
		Case DbMySql
			Return FillNameListUtf8("SELECT trigger_name FROM information_schema.triggers WHERE trigger_schema=DATABASE() ORDER BY trigger_name", 0, pTriggerNames())
		End Select
		Return 0
	End Function

	Private Function DataBase.IndexNames(ByRef tableName As WString, pIndexNames() As WString Ptr) As Long
		Select Case FDbType
		Case DbSqlite
			'PRAGMA index_list: the index name is column 1
			Return FillNameListUtf8("PRAGMA index_list(" & QuoteSqlUtf8(ToUtf8(tableName)) & ")", 1, pIndexNames())
		Case DbMySql
			Return FillNameListUtf8("SELECT DISTINCT index_name FROM information_schema.statistics WHERE table_schema=DATABASE() AND table_name=" & _
				QuoteSqlUtf8(ToUtf8(tableName)) & " ORDER BY index_name", 0, pIndexNames())
		End Select
		Return 0
	End Function

	Private Function DataBase.ColumnInfos(ByRef tableName As WString, colInfos() As DbColumnInfo) As Long
		Erase colInfos
		Dim nCount As Long = 0
		Dim bOK As Boolean = False
		Select Case FDbType
		Case DbSqlite
			'PRAGMA table_info: cid(0) name(1) type(2) notnull(3) dflt_value(4) pk(5)
			bOK = CursorOpenInternal("PRAGMA table_info(" & QuoteSqlUtf8(ToUtf8(tableName)) & ")")
		Case DbMySql
			'SHOW COLUMNS: Field(0) Type(1) Null(2) Key(3) Default(4) Extra(5)
			bOK = CursorOpenInternal("SHOW COLUMNS FROM " & QuoteIdentUtf8(ToUtf8(tableName)))
		End Select
		If Not bOK Then Return 0
		While CursorNext()
			ReDim Preserve colInfos(nCount)
			colInfos(nCount).pName = 0
			colInfos(nCount).pDeclaredType = 0
			colInfos(nCount).pDefaultValue = 0
			colInfos(nCount).bNullable = True
			colInfos(nCount).bPrimaryKey = False
			colInfos(nCount).bAutoInc = False
			If FDbType = DbSqlite Then
				WLetFromUtf8(colInfos(nCount).pName, CursorCellUtf8(1))
				WLetFromUtf8(colInfos(nCount).pDeclaredType, CursorCellUtf8(2))
				If Not CursorCellNull(4) Then WLetFromUtf8(colInfos(nCount).pDefaultValue, CursorCellUtf8(4))
				colInfos(nCount).bNullable = CursorCellInt(3) = 0
				colInfos(nCount).bPrimaryKey = CursorCellInt(5) > 0
			Else
				WLetFromUtf8(colInfos(nCount).pName, CursorCellUtf8(0))
				WLetFromUtf8(colInfos(nCount).pDeclaredType, CursorCellUtf8(1))
				colInfos(nCount).bNullable = UCase(CursorCellUtf8(2)) = "YES"
				colInfos(nCount).bPrimaryKey = UCase(CursorCellUtf8(3)) = "PRI"
				If Not CursorCellNull(4) Then WLetFromUtf8(colInfos(nCount).pDefaultValue, CursorCellUtf8(4))
				colInfos(nCount).bAutoInc = InStr(LCase(CursorCellUtf8(5)), "auto_increment") > 0
			End If
			nCount += 1
		Wend
		CursorClose()
		'SQLite AUTOINCREMENT only shows in the table DDL, not in PRAGMA
		If FDbType = DbSqlite AndAlso nCount > 0 Then
			Dim sDdl As String = UCase(TableDdlUtf8(ToUtf8(tableName)))
			If InStr(sDdl, "AUTOINCREMENT") > 0 Then
				For nIdx As Long = 0 To nCount - 1
					If colInfos(nIdx).bPrimaryKey Then colInfos(nIdx).bAutoInc = True
				Next
			End If
		End If
		Return nCount
	End Function

	Private Function DataBase.ForeignKeyList(ByRef tableName As WString, fkList() As DbForeignKey) As Long
		Erase fkList
		Dim bOK As Boolean = False
		Select Case FDbType
		Case DbSqlite
			'PRAGMA foreign_key_list: id(0) seq(1) table(2) from(3) to(4)
			bOK = CursorOpenInternal("PRAGMA foreign_key_list(" & QuoteSqlUtf8(ToUtf8(tableName)) & ")")
		Case DbMySql
			bOK = CursorOpenInternal("SELECT column_name, referenced_table_name, referenced_column_name FROM information_schema.key_column_usage " & _
				"WHERE table_schema=DATABASE() AND table_name=" & QuoteSqlUtf8(ToUtf8(tableName)) & " AND referenced_table_name IS NOT NULL")
		End Select
		If Not bOK Then Return 0
		Dim nCount As Long = 0
		While CursorNext()
			ReDim Preserve fkList(nCount)
			fkList(nCount).pColumn = 0
			fkList(nCount).pRefTable = 0
			fkList(nCount).pRefColumn = 0
			If FDbType = DbSqlite Then
				WLetFromUtf8(fkList(nCount).pColumn, CursorCellUtf8(3))
				WLetFromUtf8(fkList(nCount).pRefTable, CursorCellUtf8(2))
				WLetFromUtf8(fkList(nCount).pRefColumn, CursorCellUtf8(4))
			Else
				WLetFromUtf8(fkList(nCount).pColumn, CursorCellUtf8(0))
				WLetFromUtf8(fkList(nCount).pRefTable, CursorCellUtf8(1))
				WLetFromUtf8(fkList(nCount).pRefColumn, CursorCellUtf8(2))
			End If
			nCount += 1
		Wend
		CursorClose()
		Return nCount
	End Function

	Private Function DataBase.TableDdlUtf8(ByRef tableNameUtf8 As String) As String
		Select Case FDbType
		Case DbSqlite
			Dim sSql As String = "SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND lower(name)=lower(" & _
				QuoteSqlUtf8(tableNameUtf8) & ") LIMIT 1"
			Return ScalarUtf8(sSql)
		Case DbMySql
			'SHOW CREATE TABLE: table name in column 0, CREATE statement in column 1
			If Not CursorOpenInternal("SHOW CREATE TABLE " & QuoteIdentUtf8(tableNameUtf8)) Then Return ""
			Dim sDdl As String = ""
			If CursorNext() Then sDdl = CursorCellUtf8(1)
			CursorClose()
			Return sDdl
		End Select
		Return ""
	End Function

	Private Function DataBase.TableDdl(ByRef tableName As WString) As String
		Return TableDdlUtf8(ToUtf8(tableName))
	End Function

	Private Function DataBase.TableRowCount(ByRef tableName As WString) As LongInt
		Select Case FDbType
		Case DbSqlite
			Dim sCount As String = ScalarUtf8("SELECT COUNT(*) FROM " & QuoteIdentUtf8(ToUtf8(tableName)))
			Return ValLng(sCount)
		Case DbMySql
			'information_schema estimate: fast also on huge InnoDB tables
			Dim sRows As String = ScalarUtf8("SELECT table_rows FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name=" & _
				QuoteSqlUtf8(ToUtf8(tableName)))
			Dim nRows As LongInt = ValLng(sRows)
			If nRows < 0 Then nRows = 0
			Return nRows
		End Select
		Return 0
	End Function

	Private Function DataBase.InsertRow(ByRef tableName As WString, fieldNames() As WString Ptr, fieldValues() As WString Ptr) As Long
		Dim nCount As Long = UBound(fieldNames)
		If nCount < 0 OrElse UBound(fieldValues) <> nCount Then
			SetError(-1, "InsertRow: field arrays must be parallel and non-empty")
			Return -1
		End If
		Dim sCols As String = "", sVals As String = ""
		For nIdx As Long = 0 To nCount
			If nIdx > 0 Then sCols &= ", " : sVals &= ", "
			sCols &= QuoteIdentUtf8(ToUtf8(*fieldNames(nIdx)))
			sVals &= ValueSqlUtf8(ToUtf8(*fieldValues(nIdx)))
		Next
		Dim sSql As String = "INSERT INTO " & QuoteIdentUtf8(ToUtf8(tableName)) & " (" & sCols & ") VALUES (" & sVals & ")"
		Return ExecCheckedUtf8(sSql)
	End Function

	Private Function DataBase.UpdateRow(ByRef tableName As WString, fieldNames() As WString Ptr, fieldValues() As WString Ptr, ByRef whereClause As WString) As Long
		Dim nCount As Long = UBound(fieldNames)
		If nCount < 0 OrElse UBound(fieldValues) <> nCount Then
			SetError(-1, "UpdateRow: field arrays must be parallel and non-empty")
			Return -1
		End If
		Dim sSets As String = ""
		For nIdx As Long = 0 To nCount
			If nIdx > 0 Then sSets &= ", "
			sSets &= QuoteIdentUtf8(ToUtf8(*fieldNames(nIdx))) & "=" & ValueSqlUtf8(ToUtf8(*fieldValues(nIdx)))
		Next
		Dim sSql As String = "UPDATE " & QuoteIdentUtf8(ToUtf8(tableName)) & " SET " & sSets
		If Len(whereClause) > 0 Then sSql &= " WHERE " & whereClause
		Return ExecCheckedUtf8(sSql)
	End Function

	Private Function DataBase.DeleteRow(ByRef tableName As WString, ByRef whereClause As WString) As Long
		Dim sSql As String = "DELETE FROM " & QuoteIdentUtf8(ToUtf8(tableName))
		If Len(whereClause) > 0 Then sSql &= " WHERE " & whereClause
		Return ExecCheckedUtf8(sSql)
	End Function

	'===========================================================================
	' CSV import
	'===========================================================================
	Private Function DataBase.ImportCsv(ByRef fileName As WString, ByRef tableName As WString, bAutoCreate As Boolean = True) As Long
		Dim sRaw As String = ""
		Dim As Integer fnFile
		Dim As Long lFileSize
		Dim sOpenPath As String = fileName 'ANSI codepage conversion happens in FB
		fnFile = DbFileOpenRead(sOpenPath)
		If fnFile < 0 Then
			SetError(-1, "ImportCsv: cannot open file " & fileName)
			Return -1
		End If
		lFileSize = LOF(fnFile)
		If lFileSize > 0 Then sRaw = String(lFileSize, 0)
		If lFileSize > 0 Then
			Get #fnFile, , sRaw
		End If
		DbFileClose(fnFile)

		'Encoding: BOM detect; UTF-16/32 sources are re-read via the FB runtime
		Dim bUtf16 As Boolean = False, bUtf32 As Boolean = False
		If lFileSize >= 4 AndAlso sRaw[0] = &HFF AndAlso sRaw[1] = &HFE AndAlso sRaw[2] = 0 AndAlso sRaw[3] = 0 Then
			bUtf32 = True
		ElseIf lFileSize >= 2 AndAlso sRaw[0] = &HFF AndAlso sRaw[1] = &HFE Then
			bUtf16 = True
		ElseIf lFileSize >= 3 AndAlso sRaw[0] = &HEF AndAlso sRaw[1] = &HBB AndAlso sRaw[2] = &HBF Then
			sRaw = Mid(sRaw, 4)
		End If
		If bUtf16 OrElse bUtf32 Then
			Dim sEnc As String = IIf(bUtf16, "utf-16", "utf-32")
			fnFile = DbFileOpenEnc(fileName, sEnc)
			If fnFile < 0 Then
				SetError(-1, "ImportCsv: cannot decode file " & fileName)
				Return -1
			End If
			Dim As WString Ptr pWide
			WLet(pWide, WInput(LOF(fnFile), #fnFile))
			DbFileClose(fnFile)
			If pWide = 0 Then
				SetError(-1, "ImportCsv: cannot decode file " & fileName)
				Return -1
			End If
			sRaw = ToUtf8(*pWide)
			WDeAllocate(pWide)
		End If

		'Parse the first record to get the column headers
		Dim nStart As Long = 1
		Dim nImported As Long = 0
		Dim sHeaders() As String
		Dim sCells() As String
		Dim bHeadersSet As Boolean = False

		If bAutoCreate AndAlso Not TableExists(tableName) Then
			Dim nNext As Long = ParseCsvRecordUtf8(sRaw, nStart, sCells())
			If nNext < 0 AndAlso UBound(sCells) < 0 Then
				SetError(-1, "ImportCsv: file has no header record")
				Return -1
			End If
			Dim sCols As String = ""
			For nIdx As Long = 0 To UBound(sCells)
				If nIdx > 0 Then sCols &= ", "
				sCols &= QuoteIdentUtf8(sCells(nIdx)) & " TEXT"
			Next
			If ExecCheckedUtf8("CREATE TABLE " & QuoteIdentUtf8(ToUtf8(tableName)) & " (" & sCols & ")") < 0 Then Return -1
			bHeadersSet = True
			For nIdx As Long = 0 To UBound(sCells)
				ReDim Preserve sHeaders(nIdx)
				sHeaders(nIdx) = sCells(nIdx)
			Next
			nStart = nNext
		End If

		Dim bFailed As Boolean = False
		BeginTrans()
		While bFailed = False
			Dim nNext As Long = ParseCsvRecordUtf8(sRaw, nStart, sCells())
			If nNext < 0 AndAlso UBound(sCells) < 0 Then Exit While
			If UBound(sCells) >= 0 Then
				If Not bHeadersSet Then
					'No auto-create: take the first record as headers and match
					'the existing table columns by position
					For nIdx As Long = 0 To UBound(sCells)
						ReDim Preserve sHeaders(nIdx)
						sHeaders(nIdx) = sCells(nIdx)
					Next
					bHeadersSet = True
				Else
					Dim sCols As String = "", sVals As String = ""
					Dim nFields As Long = UBound(sHeaders)
					If nFields > UBound(sCells) Then nFields = UBound(sCells)
					For nIdx As Long = 0 To nFields
						If nIdx > 0 Then sCols &= ", " : sVals &= ", "
						sCols &= QuoteIdentUtf8(sHeaders(nIdx))
						sVals &= QuoteSqlUtf8(sCells(nIdx))
					Next
					Dim sSql As String = "INSERT INTO " & QuoteIdentUtf8(ToUtf8(tableName)) & _
						" (" & sCols & ") VALUES (" & sVals & ")"
					If ExecUtf8(sSql) < 0 Then
						bFailed = True
						Exit While
					End If
					nImported += 1
				End If
			End If
			If nNext < 0 Then Exit While
			nStart = nNext
		Wend
		If bFailed Then
			RollBackTrans()
			Return -1
		End If
		CommitTrans()
		Return nImported
	End Function

	'Parses one CSV record starting at startPos (1-based byte offset).
	'RFC 4180: quoted fields, "" escapes, comma/newline separators; CRLF, LF
	'and CR all end a record. Returns the start of the next record, -1 when
	'the input ends (cells of the last record are still filled).
	Private Function DataBase.ParseCsvRecordUtf8(ByRef sRaw As String, ByRef startPos As Long, cells() As String) As Long
		Erase cells
		Dim nLen As Long = Len(sRaw)
		If startPos > nLen Then Return -1
		Dim nCells As Long = 0
		Dim sField As String = ""
		Dim bQuoted As Boolean = False
		Dim nPos As Long = startPos

		Do
			Dim bFieldDone As Boolean = False
			While bFieldDone = False
				If nPos > nLen Then
					'Input ends inside/after the field
					If bQuoted Then
						'Unterminated quote: take what is there
						ReDim Preserve cells(nCells)
						cells(nCells) = sField
						Return -1
					End If
					bFieldDone = True
					Exit While
				End If
				Dim nByte As Long = sRaw[nPos - 1]
				If bQuoted Then
					If nByte = 34 Then
						If nPos < nLen AndAlso sRaw[nPos] = 34 Then
							sField &= Chr(34)
							nPos += 2
						Else
							bQuoted = False
							nPos += 1
						End If
					Else
						sField &= Chr(nByte)
						nPos += 1
					End If
				Else
					Select Case nByte
					Case 34
						bQuoted = True
						nPos += 1
					Case 44 ', ends the field
						ReDim Preserve cells(nCells)
						cells(nCells) = sField
						nCells += 1
						sField = ""
						bFieldDone = True
						nPos += 1
						Exit While
					Case 13
						'CRLF or CR ends the record
						If nPos < nLen AndAlso sRaw[nPos] = 10 Then nPos += 1
						ReDim Preserve cells(nCells)
						cells(nCells) = sField
						nCells += 1
						Return nPos + 1
					Case 10
						ReDim Preserve cells(nCells)
						cells(nCells) = sField
						nCells += 1
						Return nPos + 1
					Case Else
						sField &= Chr(nByte)
						nPos += 1
					End Select
				End If
			Wend
			'Field finished without record end: check what follows
			If nPos > nLen Then
				'Trailing empty field or last field without newline
				ReDim Preserve cells(nCells)
				cells(nCells) = sField
				nCells += 1
				Return -1
			End If
			Dim nNextByte As Long = sRaw[nPos - 1]
			If nNextByte = 13 Then
				If nPos < nLen AndAlso sRaw[nPos] = 10 Then nPos += 1
				Return nPos + 1
			ElseIf nNextByte = 10 Then
				Return nPos + 1
			ElseIf nNextByte = 44 Then
				'Another field follows in the same record
				ReDim Preserve cells(nCells)
				cells(nCells) = sField
				nCells += 1
				sField = ""
				nPos += 1
				'Loop back to parse the next field
				Continue Do
			Else
				'Garbage after closing quote: append until a delimiter
				sField &= Chr(nNextByte)
				nPos += 1
			End If
		Loop
		Return -1
	End Function

	'===========================================================================
	' Value rendering / escaping
	'===========================================================================
	Private Function DataBase.Version() As String
		Select Case FDbType
		Case DbSqlite
			If FSqliteLibVersion Then
				Dim pVer As ZString Ptr = FSqliteLibVersion()
				If pVer Then Return *pVer
			End If
		Case DbMySql
			If FConnected AndAlso (FMyGetServerInfo <> 0) Then
				Dim pVer As ZString Ptr = FMyGetServerInfo(FMyDb)
				If pVer Then Return *pVer
			End If
			If FMyGetClientInfo Then
				Dim pVer As ZString Ptr = FMyGetClientInfo()
				If pVer Then Return *pVer
			End If
		End Select
		Return ""
	End Function

	Private Function DataBase.QuoteSqlUtf8(ByRef textUtf8 As String) As String
		'SQLite: double every single quote inside a '..' literal (byte level is
		'safe: the quote is an ASCII byte that never appears inside a UTF-8
		'sequence). Two-pass, pre-sized, no quadratic concatenation.
		Dim nLen As Long = Len(textUtf8)
		Dim nQuotes As Long = 0
		For nByte As Long = 0 To nLen - 1
			If textUtf8[nByte] = 39 Then nQuotes += 1
		Next
		Dim sOut As String = Space(nLen + nQuotes + 2)
		Dim nDst As Long = 1
		sOut[nDst - 1] = 39
		nDst += 1
		For nByte As Long = 0 To nLen - 1
			Dim nCur As Long = textUtf8[nByte]
			sOut[nDst - 1] = nCur
			nDst += 1
			If nCur = 39 Then
				sOut[nDst - 1] = 39
				nDst += 1
			End If
		Next
		sOut[nDst - 1] = 39
		Return sOut
	End Function

	Private Function DataBase.QuoteSql(ByRef text As WString) As String
		Return QuoteSqlUtf8(ToUtf8(text))
	End Function

	Private Function DataBase.QuoteIdent(ByRef sName As WString) As String
		Return QuoteIdentUtf8(ToUtf8(sName))
	End Function

	Private Function DataBase.QuoteIdentUtf8(ByRef nameUtf8 As String) As String
		Dim nQuoteByte As Long = 34 'SQLite / ANSI double quotes (both backends accept them)
		Dim bDouble As Boolean = True
		If FDbType = DbMySql Then
			nQuoteByte = 96 '`backticks`
		End If
		Dim nLen As Long = Len(nameUtf8)
		Dim nQuotes As Long = 0
		For nByte As Long = 0 To nLen - 1
			If nameUtf8[nByte] = nQuoteByte Then nQuotes += 1
		Next
		Dim sOut As String = Space(nLen + nQuotes + 2)
		Dim nDst As Long = 1
		sOut[nDst - 1] = nQuoteByte
		nDst += 1
		For nByte As Long = 0 To nLen - 1
			Dim nCur As Long = nameUtf8[nByte]
			sOut[nDst - 1] = nCur
			nDst += 1
			If nCur = nQuoteByte Then
				sOut[nDst - 1] = nQuoteByte
				nDst += 1
			End If
		Next
		sOut[nDst - 1] = nQuoteByte
		Return sOut
	End Function

	Private Function DataBase.ValueSqlUtf8(ByRef valueUtf8 As String) As String
		If valueUtf8 = DbNullLiteral Then Return "NULL"
		Return QuoteSqlUtf8(valueUtf8)
	End Function

	Private Function DataBase.BlobLiteral(pBytes As Any Ptr, nBytes As Long) As String
		Dim sHex As String = ""
		If pBytes <> 0 AndAlso nBytes > 0 Then
			Dim pSrc As UByte Ptr = Cast(UByte Ptr, pBytes)
			sHex = Space(nBytes * 2)
			Const sHexDigits As String = "0123456789ABCDEF"
			Dim nDst As Long = 0
			For nByte As Long = 0 To nBytes - 1
				Dim nVal As UByte = pSrc[nByte]
				sHex[nDst] = Asc(Mid(sHexDigits, (nVal Shr 4) + 1, 1))
				sHex[nDst + 1] = Asc(Mid(sHexDigits, (nVal And 15) + 1, 1))
				nDst += 2
			Next
		End If
		Select Case FDbType
		Case DbMySql
			Return "0x" & sHex
		Case Else
			Return "X'" & sHex & "'"
		End Select
	End Function

	Private Function DataBase.MySqlEscapeUtf8(ByRef textUtf8 As String) As String
		If FMyDb = 0 OrElse FMyRealEscapeString = 0 Then Return QuoteSqlUtf8AsciiFallback(textUtf8)
		Dim nLen As Long = Len(textUtf8)
		Dim sEsc As String = Space(nLen * 2 + 1)
		Dim nRet As ULong = FMyRealEscapeString(FMyDb, StrPtr(sEsc), StrPtr(textUtf8), nLen)
		If nRet > 0 Then
			Return Mid(sEsc, 1, nRet)
		End If
		Return ""
	End Function

	Private Function DataBase.QuoteSqlUtf8AsciiFallback(ByRef textUtf8 As String) As String
		'mysql_real_escape_string without a connection: minimal manual escaping
		Dim nLen As Long = Len(textUtf8)
		Dim sOut As String = Space(nLen * 2 + 2)
		Dim nDst As Long = 1
		sOut[nDst - 1] = 39
		nDst += 1
		For nByte As Long = 0 To nLen - 1
			Dim nCur As Long = textUtf8[nByte]
			Select Case nCur
			Case 39, 92
				sOut[nDst - 1] = 92
				sOut[nDst] = nCur
				nDst += 2
			Case Else
				sOut[nDst - 1] = nCur
				nDst += 1
			End Select
		Next
		sOut[nDst - 1] = 39
		Return Mid(sOut, 1, nDst)
	End Function

	Private Function DataBase.UrlDecodeUtf8(ByRef sUtf8 As String) As String
		Dim sOut As String = ""
		Dim nLen As Long = Len(sUtf8)
		Dim nIdx As Long = 1
		While nIdx <= nLen
			Dim nByte As Long = sUtf8[nIdx - 1]
			If nByte = 37 AndAlso nIdx + 2 <= nLen Then '%
				Dim sHex As String = Mid(sUtf8, nIdx + 1, 2)
				Dim bHexOk As Boolean = True
				For nHexIdx As Long = 1 To 2
					Dim nChar As Long = Asc(Mid(sHex, nHexIdx, 1))
					If Not ((nChar >= 48 AndAlso nChar <= 57) OrElse (nChar >= 65 AndAlso nChar <= 70) OrElse (nChar >= 97 AndAlso nChar <= 102)) Then bHexOk = False
				Next
				If bHexOk Then
					sOut &= Chr(CInt(Val("&H" & sHex)))
					nIdx += 3
				Else
					sOut &= Chr(nByte)
					nIdx += 1
				End If
			Else
				sOut &= Chr(nByte)
				nIdx += 1
			End If
		Wend
		Return sOut
	End Function

	'===========================================================================
	' Transient forward-only cursor
	'===========================================================================
	Private Function DataBase.CursorOpenInternal(ByRef sqlUtf8 As String) As Boolean
		CursorClose()
		If Not FConnected Then
			SetError(-1, "Database is not open")
			Return False
		End If
		Select Case FDbType
		Case DbSqlite
			Dim pStmt As Any Ptr = 0
			Dim As Long nRes = FSqlitePrepareV2(FSqlDb, StrPtr(sqlUtf8), Len(sqlUtf8), @pStmt, 0)
			If nRes <> SQLITE_OK Then
				Dim sMsg As String = "SQL error"
				Dim pMsg As ZString Ptr = FSqliteErrMsg(FSqlDb)
				If pMsg Then sMsg = *pMsg
				SetErrorUtf8(FSqliteErrCode(FSqlDb), sMsg)
				If pStmt Then FSqliteFinalize(pStmt)
				Return False
			End If
			FCursorKind = 1
			FCursorStmt = pStmt
			FCursorColCount = FSqliteColumnCount(pStmt)
			FCursorDone = False
			Return True
		Case DbMySql
			If FMyQuery(FMyDb, StrPtr(sqlUtf8)) <> 0 Then
				Dim sMsg As String = "SQL error"
				Dim pMsg As ZString Ptr = FMyError(FMyDb)
				If pMsg Then sMsg = *pMsg
				SetErrorUtf8(FMyErrNo(FMyDb), sMsg)
				Return False
			End If
			FCursorRes = FMyStoreResult(FMyDb)
			If FCursorRes = 0 Then
				SetErrorUtf8(FMyErrNo(FMyDb), "query produced no result set")
				Return False
			End If
			FCursorKind = 2
			FCursorColCount = FMyNumFields(FCursorRes)
			FCursorDone = False
			Return True
		End Select
		SetError(-1, "Unsupported database kind")
		Return False
	End Function

	Private Function DataBase.CursorOpen(ByRef sql As WString) As Boolean
		If FireExecute(sql) <> 0 Then
			SetError(-1, "SQL cancelled by OnExecute hook")
			Return False
		End If
		Return CursorOpenInternal(ToUtf8(sql))
	End Function

	Private Function DataBase.CursorColumns() As Long
		Return FCursorColCount
	End Function

	Private Function DataBase.CursorColumnNameUtf8(colIdx As Long) As String
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 Then Return ""
			Dim pName As ZString Ptr = FSqliteColumnName(FCursorStmt, colIdx)
			If pName = 0 Then Return ""
			Return *pName
		Case 2
			If FCursorRes = 0 OrElse FMyFetchFields = 0 Then Return ""
			Dim pFields As Any Ptr = FMyFetchFields(FCursorRes)
			If pFields = 0 Then Return ""
			'name is the first member of every MYSQL_FIELD layout
			Dim pName As ZString Ptr = *Cast(ZString Ptr Ptr, pFields + colIdx * FMyFieldStride)
			If pName = 0 Then Return ""
			Return *pName
		End Select
		Return ""
	End Function

	Private Function DataBase.CursorNext() As Boolean
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 OrElse FCursorDone Then Return False
			Dim As Long nRes = FSqliteStep(FCursorStmt)
			If nRes = SQLITE_ROW Then Return True
			If nRes = SQLITE_DONE Then
				FCursorDone = True
				Return False
			End If
			Dim sMsg As String = "SQL error"
			Dim pMsg As ZString Ptr = FSqliteErrMsg(FSqlDb)
			If pMsg Then sMsg = *pMsg
			SetErrorUtf8(FSqliteErrCode(FSqlDb), sMsg)
			Return False
		Case 2
			If FCursorRes = 0 OrElse FCursorDone Then Return False
			FCursorRowPtr = FMyFetchRow(FCursorRes)
			If FCursorRowPtr = 0 Then
				FCursorDone = True
				Return False
			End If
			If FMyFetchLengths Then FCursorLenPtr = FMyFetchLengths(FCursorRes) Else FCursorLenPtr = 0
			Return True
		End Select
		Return False
	End Function

	Private Function DataBase.CursorCellUtf8(colIdx As Long) As String
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 OrElse colIdx < 0 OrElse colIdx >= FCursorColCount Then Return ""
			'blob+bytes reads the raw bytes of TEXT and BLOB alike (binary safe)
			Dim pBytes As Any Ptr = FSqliteColumnBlob(FCursorStmt, colIdx)
			Dim nBytes As Long = FSqliteColumnBytes(FCursorStmt, colIdx)
			If pBytes = 0 OrElse nBytes <= 0 Then Return ""
			Dim sCell As String = Space(nBytes)
			memcpy(StrPtr(sCell), pBytes, nBytes)
			Return sCell
		Case 2
			If FCursorRowPtr = 0 OrElse colIdx < 0 OrElse colIdx >= FCursorColCount Then Return ""
			Dim pCell As ZString Ptr = FCursorRowPtr[colIdx]
			If pCell = 0 Then Return ""
			Dim nBytes As Long = 0
			If FCursorLenPtr Then nBytes = FCursorLenPtr[colIdx] Else nBytes = Len(*pCell)
			If nBytes <= 0 Then Return ""
			Dim sCell As String = Space(nBytes)
			memcpy(StrPtr(sCell), pCell, nBytes)
			Return sCell
		End Select
		Return ""
	End Function

	Private Function DataBase.CursorCellNull(colIdx As Long) As Boolean
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 Then Return True
			Return FSqliteColumnType(FCursorStmt, colIdx) = SQLITE_NULL
		Case 2
			If FCursorRowPtr = 0 Then Return True
			Return FCursorRowPtr[colIdx] = 0
		End Select
		Return True
	End Function

	Private Function DataBase.CursorCellInt(colIdx As Long) As LongInt
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 Then Return 0
			Return FSqliteColumnInt64(FCursorStmt, colIdx)
		Case 2
			Dim sCell As String = CursorCellUtf8(colIdx)
			If Len(sCell) = 0 Then Return 0
			Return ValLng(sCell)
		End Select
		Return 0
	End Function

	Private Function DataBase.CursorCellDouble(colIdx As Long) As Double
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 Then Return 0
			Return FSqliteColumnDouble(FCursorStmt, colIdx)
		Case 2
			Dim sCell As String = CursorCellUtf8(colIdx)
			If Len(sCell) = 0 Then Return 0
			Return Val(sCell)
		End Select
		Return 0
	End Function

	Private Function DataBase.CursorCellType(colIdx As Long) As Long
		Select Case FCursorKind
		Case 1
			If FCursorStmt = 0 Then Return DbFieldUnknown
			Select Case FSqliteColumnType(FCursorStmt, colIdx)
			Case SQLITE_INTEGER : Return DbFieldInteger
			Case SQLITE_FLOAT : Return DbFieldFloat
			Case SQLITE_TEXT : Return DbFieldText
			Case SQLITE_BLOB : Return DbFieldBlob
			Case Else : Return DbFieldUnknown
			End Select
		Case 2
			If FCursorRes = 0 OrElse FMyFetchFields = 0 Then Return DbFieldUnknown
			Dim nMyType As Long = MySqlFieldType(FMyFetchFields(FCursorRes), colIdx)
			Select Case nMyType
			Case MYSQL_TYPE_TINY, MYSQL_TYPE_SHORT, MYSQL_TYPE_LONG, MYSQL_TYPE_LONGLONG, _
				MYSQL_TYPE_INT24, MYSQL_TYPE_YEAR, MYSQL_TYPE_BIT
				Return DbFieldInteger
			Case MYSQL_TYPE_FLOAT, MYSQL_TYPE_DOUBLE, MYSQL_TYPE_DECIMAL, MYSQL_TYPE_NEWDECIMAL
				Return DbFieldFloat
			Case MYSQL_TYPE_TINY_BLOB, MYSQL_TYPE_MEDIUM_BLOB, MYSQL_TYPE_LONG_BLOB, _
				MYSQL_TYPE_BLOB, MYSQL_TYPE_GEOMETRY
				Return DbFieldBlob
			Case Else
				Return DbFieldText
			End Select
		End Select
		Return DbFieldUnknown
	End Function

	Private Sub DataBase.CursorClose()
		If FCursorKind = 1 AndAlso FCursorStmt Then FSqliteFinalize(FCursorStmt)
		If FCursorKind = 2 AndAlso FCursorRes Then FMyFreeResult(FCursorRes)
		FCursorKind = 0
		FCursorStmt = 0
		FCursorRes = 0
		FCursorRowPtr = 0
		FCursorLenPtr = 0
		FCursorColCount = 0
		FCursorDone = False
	End Sub

	'===========================================================================
	' SQLite prepared statement plumbing (RecordSet consumes these)
	'===========================================================================
	Private Function DataBase.SqlitePrepare(ByRef sql As WString) As Any Ptr
		If Not FConnected OrElse FDbType <> DbSqlite Then Return 0
		Dim sSql As String = ToUtf8(sql)
		Dim pStmt As Any Ptr = 0
		If FSqlitePrepareV2(FSqlDb, StrPtr(sSql), Len(sSql), @pStmt, 0) <> SQLITE_OK Then
			Dim sMsg As String = "SQL error"
			Dim pMsg As ZString Ptr = FSqliteErrMsg(FSqlDb)
			If pMsg Then sMsg = *pMsg
			SetErrorUtf8(FSqliteErrCode(FSqlDb), sMsg)
			If pStmt Then FSqliteFinalize(pStmt)
			Return 0
		End If
		Return pStmt
	End Function

	Private Function DataBase.SqliteFinalize(pStmt As Any Ptr) As Long
		Return FSqliteFinalize(pStmt)
	End Function

	Private Function DataBase.SqliteReset(pStmt As Any Ptr) As Long
		Return FSqliteReset(pStmt)
	End Function

	Private Function DataBase.SqliteClearBinds(pStmt As Any Ptr) As Long
		Return FSqliteClearBindings(pStmt)
	End Function

	Private Function DataBase.SqliteBindCount(pStmt As Any Ptr) As Long
		Return FSqliteBindParameterCount(pStmt)
	End Function

	Private Function DataBase.SqliteBindText(pStmt As Any Ptr, paramIdx As Long, ByRef text As WString) As Long
		Dim sUtf8 As String = ToUtf8(text)
		'Cast(-1) = SQLITE_TRANSIENT: sqlite copies the bytes
		Return FSqliteBindText(pStmt, paramIdx, StrPtr(sUtf8), Len(sUtf8), Cast(Any Ptr, -1))
	End Function

	Private Function DataBase.SqliteBindBlob(pStmt As Any Ptr, paramIdx As Long, pBytes As Any Ptr, nBytes As Long) As Long
		Return FSqliteBindBlob(pStmt, paramIdx, pBytes, nBytes, Cast(Any Ptr, -1))
	End Function

	Private Function DataBase.SqliteBindInt(pStmt As Any Ptr, paramIdx As Long, value As LongInt) As Long
		Return FSqliteBindInt64(pStmt, paramIdx, value)
	End Function

	Private Function DataBase.SqliteBindDouble(pStmt As Any Ptr, paramIdx As Long, value As Double) As Long
		Return FSqliteBindDouble(pStmt, paramIdx, value)
	End Function

	Private Function DataBase.SqliteBindNull(pStmt As Any Ptr, paramIdx As Long) As Long
		Return FSqliteBindNull(pStmt, paramIdx)
	End Function

	Private Function DataBase.SqliteStep(pStmt As Any Ptr) As Long
		Return FSqliteStep(pStmt)
	End Function

	Private Function DataBase.SqliteColumnCount(pStmt As Any Ptr) As Long
		Return FSqliteColumnCount(pStmt)
	End Function

	Private Function DataBase.SqliteColumnNameUtf8(pStmt As Any Ptr, colIdx As Long) As String
		Dim pName As ZString Ptr = FSqliteColumnName(pStmt, colIdx)
		If pName = 0 Then Return ""
		Return *pName
	End Function

	Private Function DataBase.SqliteColumnDeclTypeUtf8(pStmt As Any Ptr, colIdx As Long) As String
		Dim pDecl As ZString Ptr = FSqliteColumnDeclType(pStmt, colIdx)
		If pDecl = 0 Then Return ""
		Return *pDecl
	End Function

	Private Function DataBase.SqliteColumnType(pStmt As Any Ptr, colIdx As Long) As Long
		Return FSqliteColumnType(pStmt, colIdx)
	End Function

	Private Function DataBase.SqliteColumnTextUtf8(pStmt As Any Ptr, colIdx As Long) As String
		Dim pText As ZString Ptr = FSqliteColumnText(pStmt, colIdx)
		If pText = 0 Then Return ""
		Return *pText
	End Function

	Private Function DataBase.SqliteColumnBlob(pStmt As Any Ptr, colIdx As Long) As Any Ptr
		Return FSqliteColumnBlob(pStmt, colIdx)
	End Function

	Private Function DataBase.SqliteColumnBytes(pStmt As Any Ptr, colIdx As Long) As Long
		Return FSqliteColumnBytes(pStmt, colIdx)
	End Function

	Private Function DataBase.SqliteColumnInt(pStmt As Any Ptr, colIdx As Long) As LongInt
		Return FSqliteColumnInt64(pStmt, colIdx)
	End Function

	Private Function DataBase.SqliteColumnDouble(pStmt As Any Ptr, colIdx As Long) As Double
		Return FSqliteColumnDouble(pStmt, colIdx)
	End Function

	'===========================================================================
	' MySQL plumbing (RecordSet consumes these)
	'===========================================================================
	Private Function DataBase.MySqlQueryUtf8(ByRef sqlUtf8 As String) As Boolean
		If Not FConnected OrElse FDbType <> DbMySql Then Return False
		Return FMyQuery(FMyDb, StrPtr(sqlUtf8)) = 0
	End Function

	Private Function DataBase.MySqlStoreResult() As Any Ptr
		Return FMyStoreResult(FMyDb)
	End Function

	Private Sub DataBase.MySqlFreeResult(pRes As Any Ptr)
		FMyFreeResult(pRes)
	End Sub

	Private Function DataBase.MySqlFetchRow(pRes As Any Ptr) As ZString Ptr Ptr
		Return FMyFetchRow(pRes)
	End Function

	Private Function DataBase.MySqlFetchLengths(pRes As Any Ptr) As ULong Ptr
		Return FMyFetchLengths(pRes)
	End Function

	Private Function DataBase.MySqlNumRows(pRes As Any Ptr) As LongInt
		Return FMyNumRows(pRes)
	End Function

	Private Function DataBase.MySqlNumFields(pRes As Any Ptr) As Long
		Return FMyNumFields(pRes)
	End Function

	Private Function DataBase.MySqlFieldType(pFields As Any Ptr, colIdx As Long) As Long
		If pFields = 0 Then Return 0
		If FMyFieldStride = SizeOf(MySqlFieldLegacy) Then
			Dim pFld As MySqlFieldLegacy Ptr = Cast(MySqlFieldLegacy Ptr, pFields)
			Return pFld[colIdx].iType
		Else
			Dim pFld As MySqlFieldMysql8 Ptr = Cast(MySqlFieldMysql8 Ptr, pFields)
			Return pFld[colIdx].iType
		End If
	End Function

	Private Function DataBase.MySqlFieldStride() As Long
		Return FMyFieldStride
	End Function

	Private Function DataBase.MySqlAffectedRows() As LongInt
		Return FMyAffectedRows(FMyDb)
	End Function

	Private Function DataBase.MySqlInsertId() As LongInt
		Return FMyInsertId(FMyDb)
	End Function

	Private Function DataBase.MySqlErrCode() As Long
		Return FMyErrNo(FMyDb)
	End Function

	Private Function DataBase.MySqlErrMsgUtf8() As String
		Dim pMsg As ZString Ptr = FMyError(FMyDb)
		If pMsg = 0 Then Return ""
		Return *pMsg
	End Function

	'===========================================================================
	' Hook
	'===========================================================================
	Private Function DataBase.FireExecute(ByRef sql As WString) As Long
		If OnExecute Then Return OnExecute(This, sql)
		Return 0
	End Function

	'===========================================================================
	' Cancel support
	'===========================================================================
	Private Sub DataBase.Interrupt()
		Select Case FDbType
		Case DbSqlite
			'sqlite3_interrupt is safe from another thread while a query runs
			If FSqliteInterrupt <> 0 AndAlso FSqlDb <> 0 Then FSqliteInterrupt(FSqlDb)
		Case DbMySql
			SetError(-1, "Interrupt is not supported for MySQL; open a control connection and run KILL QUERY " & Str(ThreadId()))
		End Select
	End Sub

	Private Function DataBase.ThreadId() As LongInt
		If FDbType = DbMySql AndAlso FMyThreadId <> 0 AndAlso FMyDb <> 0 Then
			Return CLngInt(FMyThreadId(FMyDb))
		End If
		Return 0
	End Function

	'===========================================================================
	' Designer persistence
	'===========================================================================
	#ifndef ReadProperty_Off
		Private Function DataBase.ReadProperty(PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "dbtype": Return Cast(Any Ptr, @This.FDbType)
			Case "databasename": Return Cast(Any Ptr, This.FDbName)
			Case "host": Return Cast(Any Ptr, This.FHost)
			Case "port": Return Cast(Any Ptr, @This.FPort)
			Case "user": Return Cast(Any Ptr, This.FUser)
			Case "password": Return Cast(Any Ptr, This.FPassword)
			Case "charset": Return Cast(Any Ptr, This.FCharSet)
			Case "dllfile": Return Cast(Any Ptr, This.FDllFile)
			Case "connected": Return Cast(Any Ptr, @This.FConnected)
			Case "errcode": Return Cast(Any Ptr, @This.FErrCode)
			Case "errmsg": Return Cast(Any Ptr, This.FErrMsg)
			Case "onexecute": Return Cast(Any Ptr, This.OnExecute)
			Case "onopen": Return Cast(Any Ptr, This.OnOpen)
			Case "onclose": Return Cast(Any Ptr, This.OnClose)
			Case "onerror": Return Cast(Any Ptr, This.OnError)
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function DataBase.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "dbtype": This.DbType = QInteger(Value)
			Case "databasename": This.DatabaseName = QWString(Value)
			Case "host": This.Host = QWString(Value)
			Case "port": This.Port = QULong(Value)
			Case "user": This.User = QWString(Value)
			Case "password": This.Password = QWString(Value)
			Case "charset": This.CharSet = QWString(Value)
			Case "dllfile": This.DllFile = QWString(Value)
			Case "onexecute": This.OnExecute = Value
			Case "onopen": This.OnOpen = Value
			Case "onclose": This.OnClose = Value
			Case "onerror": This.OnError = Value
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif

	'===========================================================================
	' Properties
	'===========================================================================
	Private Property DataBase.DbType As Integer
		Return FDbType
	End Property

	Private Property DataBase.DbType(Value As Integer)
		If Value <> FDbType Then
			'Switching the kind invalidates a loaded client library and any open handle
			Close()
		End If
		FDbType = Value
	End Property

	Private Property DataBase.DatabaseName ByRef As WString
		Return *FDbName
	End Property

	Private Property DataBase.DatabaseName(ByRef Value As WString)
		WLet(FDbName, Value)
	End Property

	Private Property DataBase.Host ByRef As WString
		Return *FHost
	End Property

	Private Property DataBase.Host(ByRef Value As WString)
		WLet(FHost, Value)
	End Property

	Private Property DataBase.Port As ULong
		Return FPort
	End Property

	Private Property DataBase.Port(Value As ULong)
		FPort = Value
	End Property

	Private Property DataBase.User ByRef As WString
		Return *FUser
	End Property

	Private Property DataBase.User(ByRef Value As WString)
		WLet(FUser, Value)
	End Property

	Private Property DataBase.Password ByRef As WString
		Return *FPassword
	End Property

	Private Property DataBase.Password(ByRef Value As WString)
		WLet(FPassword, Value)
	End Property

	Private Property DataBase.CharSet ByRef As WString
		Return *FCharSet
	End Property

	Private Property DataBase.CharSet(ByRef Value As WString)
		WLet(FCharSet, Value)
	End Property

	Private Property DataBase.DllFile ByRef As WString
		Return *FDllFile
	End Property

	Private Property DataBase.DllFile(ByRef Value As WString)
		WLet(FDllFile, Value)
	End Property

	Private Property DataBase.BusyTimeout As Long
		Return FBusyTimeout
	End Property

	Private Property DataBase.BusyTimeout(Value As Long)
		If Value < 0 Then Value = 0
		FBusyTimeout = Value
		'apply immediately when a SQLite connection is already open
		If FConnected AndAlso FDbType = DbSqlite AndAlso FSqlDb <> 0 AndAlso FSqliteBusyTimeout <> 0 Then
			FSqliteBusyTimeout(FSqlDb, FBusyTimeout)
		End If
	End Property

	Private Property DataBase.Connected As Boolean
		Return FConnected
	End Property

	Private Property DataBase.InTransaction As Boolean
		Return FInTrans
	End Property

	Private Property DataBase.ErrCode As Long
		Return FErrCode
	End Property

	Private Property DataBase.ErrMsg ByRef As WString
		Return *FErrMsg
	End Property

	Private Property DataBase.DbHandle As Any Ptr
		Select Case FDbType
		Case DbSqlite : Return FSqlDb
		Case DbMySql : Return FMyDb
		End Select
		Return 0
	End Property

	Private Operator DataBase.Cast As Any Ptr
		Return @This
	End Operator

	Private Constructor DataBase
		WLet(FClassName, "DataBase")
		FDbType = DbSqlite
		FPort = MYSQL_PORT_DEFAULT
		FBusyTimeout = 3000
		WLet(FCharSet, "utf8mb4")
	End Constructor

	Private Destructor DataBase
		Close()
		WDeAllocate(FHost)
		WDeAllocate(FUser)
		WDeAllocate(FPassword)
		WDeAllocate(FDbName)
		WDeAllocate(FCharSet)
		WDeAllocate(FDllFile)
		WDeAllocate(FErrMsg)
		WDeAllocate(FTempValue)
	End Destructor
End Namespace
