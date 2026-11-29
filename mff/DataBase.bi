'###############################################################################
'#  DataBase.bi                                                                #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Database access component (DAO style) for SQLite and MySQL.                #
'#  The client library is loaded at run time (LoadLibraryW / dlopen), so no    #
'#  import library and no C source compilation is needed on any platform.      #
'#                                                                             #
'#  All text crosses the C API boundary as UTF-8: SQLite uses its 8-bit API    #
'#  (sqlite3_open / prepare_v2 / bind_text / column_text) and MySQL uses its   #
'#  native UTF-8 API with SET NAMES utf8mb4. WString is converted at the edge  #
'#  with ToUtf8 / FromUtf8 (UString.bi), which works the same for the UTF-16   #
'#  WString of Windows and the UTF-32 WString of Linux/GTK.                    #
'#                                                                             #
'#  Classes:                                                                   #
'#    DataBase  - connection (open, execute, transactions, table helpers)      #
'#    RecordSet - cached rowset cursor (see RecordSet.bi, includes this file)  #
'###############################################################################

#include once "Component.bi"
#include once "UString.bi"
#include once "crt/string.bi"

Using My.Sys.ComponentModel

Namespace My.Sys.Forms
	#define QDataBase(__Ptr__) (*Cast(DataBase Ptr, __Ptr__))

	'Database kinds (Const instead of Enum: the custom fbc keeps enums 8 bytes)
	Const DbSqlite As Integer = 0
	Const DbMySql As Integer = 1

	'Unified field kinds (RecordSet.FieldType)
	Const DbFieldUnknown As Integer = 0
	Const DbFieldBool As Integer = 1
	Const DbFieldInteger As Integer = 2
	Const DbFieldFloat As Integer = 3
	Const DbFieldText As Integer = 4
	Const DbFieldBlob As Integer = 5

	'Sentinel: a field value equal to this string is written as SQL NULL by
	'InsertRow / UpdateRow / the edit methods (real NULL, not an empty string)
	Const DbNullLiteral As String = "NULL"

	'Default client library names, probed in order; override with the DllFile
	'property (the file is searched in the exe directory first, then the PATH)
	#ifdef __USE_WINAPI__
		Const DbSqliteDllFile As String = "sqlite3.dll"
		Const DbSqliteDllFile2 As String = ""
		Const DbMySqlDllFile As String = "libmysql.dll"
		Const DbMySqlDllFile2 As String = "libmariadb.dll"
	#elseif defined(__USE_GTK__)
		Const DbSqliteDllFile As String = "libsqlite3.so.0"
		Const DbSqliteDllFile2 As String = "libsqlite3.so"
		Const DbMySqlDllFile As String = "libmysqlclient.so"
		Const DbMySqlDllFile2 As String = "libmariadb.so"
	#else
		Const DbSqliteDllFile As String = ""
		Const DbSqliteDllFile2 As String = ""
		Const DbMySqlDllFile As String = ""
		Const DbMySqlDllFile2 As String = ""
	#endif

	'--- sqlite3 C API ---------------------------------------------------------
	'Every entry is resolved with GetProcAddress at run time (AfxNova style,
	'without the DWSTRING/CDicObj dependencies)
	Const SQLITE_OK As Long = 0
	Const SQLITE_ROW As Long = 100
	Const SQLITE_DONE As Long = 101
	Const SQLITE_INTEGER As Long = 1
	Const SQLITE_FLOAT As Long = 2
	Const SQLITE_TEXT As Long = 3
	Const SQLITE_BLOB As Long = 4
	Const SQLITE_NULL As Long = 5

	Type PFNSQLITE3LIBVERSION As Function Cdecl() As ZString Ptr
	Type PFNSQLITE3OPEN As Function Cdecl(pFileName As ZString Ptr, ppDb As Any Ptr Ptr) As Long
	Type PFNSQLITE3CLOSE As Function Cdecl(pDb As Any Ptr) As Long
	Type PFNSQLITE3ERRCODE As Function Cdecl(pDb As Any Ptr) As Long
	Type PFNSQLITE3ERRMSG As Function Cdecl(pDb As Any Ptr) As ZString Ptr
	Type PFNSQLITE3BUSYTIMEOUT As Function Cdecl(pDb As Any Ptr, msTime As Long) As Long
	Type PFNSQLITE3PREPAREV2 As Function Cdecl(pDb As Any Ptr, pSql As ZString Ptr, nBytes As Long, ppStmt As Any Ptr Ptr, ppTail As ZString Ptr) As Long
	Type PFNSQLITE3STEP As Function Cdecl(pStmt As Any Ptr) As Long
	Type PFNSQLITE3RESET As Function Cdecl(pStmt As Any Ptr) As Long
	Type PFNSQLITE3FINALIZE As Function Cdecl(pStmt As Any Ptr) As Long
	Type PFNSQLITE3BINDTEXT As Function Cdecl(pStmt As Any Ptr, paramIdx As Long, pValue As ZString Ptr, nBytes As Long, pDestructor As Any Ptr) As Long
	Type PFNSQLITE3BINDBLOB As Function Cdecl(pStmt As Any Ptr, paramIdx As Long, pValue As Any Ptr, nBytes As Long, pDestructor As Any Ptr) As Long
	Type PFNSQLITE3BINDINT64 As Function Cdecl(pStmt As Any Ptr, paramIdx As Long, value As LongInt) As Long
	Type PFNSQLITE3BINDDOUBLE As Function Cdecl(pStmt As Any Ptr, paramIdx As Long, value As Double) As Long
	Type PFNSQLITE3BINDNULL As Function Cdecl(pStmt As Any Ptr, paramIdx As Long) As Long
	Type PFNSQLITE3BINDPARAMETERCOUNT As Function Cdecl(pStmt As Any Ptr) As Long
	Type PFNSQLITE3CLEARBINDINGS As Function Cdecl(pStmt As Any Ptr) As Long
	Type PFNSQLITE3COLUMNCOUNT As Function Cdecl(pStmt As Any Ptr) As Long
	Type PFNSQLITE3COLUMNNAME As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As ZString Ptr
	Type PFNSQLITE3COLUMNTYPE As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As Long
	Type PFNSQLITE3COLUMNDECLTYPE As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As ZString Ptr
	Type PFNSQLITE3COLUMNTEXT As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As ZString Ptr
	Type PFNSQLITE3COLUMNBLOB As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As Any Ptr
	Type PFNSQLITE3COLUMNBYTES As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As Long
	Type PFNSQLITE3COLUMNINT64 As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As LongInt
	Type PFNSQLITE3COLUMNDOUBLE As Function Cdecl(pStmt As Any Ptr, colIdx As Long) As Double
	Type PFNSQLITE3CHANGES As Function Cdecl(pDb As Any Ptr) As Long
	Type PFNSQLITE3LASTINSERTROWID As Function Cdecl(pDb As Any Ptr) As LongInt
	Type PFNSQLITE3INTERRUPT As Sub Cdecl(pDb As Any Ptr)

	'--- MySQL C API -------------------------------------------------------------
	'Loaded from libmysql.dll / libmariadb.dll the same way. The client API is
	'UTF-8 only (there is no UTF-16 MySQL API), which is why UTF-8 is the
	'common boundary encoding of this component.
	Const MYSQL_PORT_DEFAULT As ULong = 3306
	Const MYSQL_NULL As Long = 6
	Const MYSQL_TYPE_DECIMAL As Long = 0
	Const MYSQL_TYPE_TINY As Long = 1
	Const MYSQL_TYPE_SHORT As Long = 2
	Const MYSQL_TYPE_LONG As Long = 3
	Const MYSQL_TYPE_FLOAT As Long = 4
	Const MYSQL_TYPE_DOUBLE As Long = 5
	Const MYSQL_TYPE_TIMESTAMP As Long = 7
	Const MYSQL_TYPE_LONGLONG As Long = 8
	Const MYSQL_TYPE_INT24 As Long = 9
	Const MYSQL_TYPE_DATE As Long = 10
	Const MYSQL_TYPE_TIME As Long = 11
	Const MYSQL_TYPE_DATETIME As Long = 12
	Const MYSQL_TYPE_YEAR As Long = 13
	Const MYSQL_TYPE_VARCHAR As Long = 15
	Const MYSQL_TYPE_BIT As Long = 16
	Const MYSQL_TYPE_JSON As Long = 245
	Const MYSQL_TYPE_NEWDECIMAL As Long = 246
	Const MYSQL_TYPE_ENUM As Long = 247
	Const MYSQL_TYPE_SET As Long = 248
	Const MYSQL_TYPE_TINY_BLOB As Long = 249
	Const MYSQL_TYPE_MEDIUM_BLOB As Long = 250
	Const MYSQL_TYPE_LONG_BLOB As Long = 251
	Const MYSQL_TYPE_BLOB As Long = 252
	Const MYSQL_TYPE_VAR_STRING As Long = 253
	Const MYSQL_TYPE_STRING As Long = 254
	Const MYSQL_TYPE_GEOMETRY As Long = 255

	Type PFNMYSQLINIT As Function Cdecl(pPrev As Any Ptr) As Any Ptr
	Type PFNMYSQLREALCONNECT As Function Cdecl(pDb As Any Ptr, pHost As ZString Ptr, pUser As ZString Ptr, pPasswd As ZString Ptr, pDbName As ZString Ptr, lPort As ULong, pSocket As ZString Ptr, lFlags As ULong) As Any Ptr
	Type PFNMYSQLCLOSE As Sub Cdecl(pDb As Any Ptr)
	Type PFNMYSQLQUERY As Function Cdecl(pDb As Any Ptr, pSql As ZString Ptr) As Long
	Type PFNMYSQLSTORERESULT As Function Cdecl(pDb As Any Ptr) As Any Ptr
	Type PFNMYSQLFREERESULT As Sub Cdecl(pRes As Any Ptr)
	Type PFNMYSQLFETCHROW As Function Cdecl(pRes As Any Ptr) As ZString Ptr Ptr
	Type PFNMYSQLFETCHLENGTHS As Function Cdecl(pRes As Any Ptr) As ULong Ptr
	Type PFNMYSQLNUMROWS As Function Cdecl(pRes As Any Ptr) As LongInt
	Type PFNMYSQLNUMFIELDS As Function Cdecl(pRes As Any Ptr) As ULong
	Type PFNMYSQLFETCHFIELDS As Function Cdecl(pRes As Any Ptr) As Any Ptr
	Type PFNMYSQLFIELDCOUNT As Function Cdecl(pDb As Any Ptr) As ULong
	Type PFNMYSQLAFFECTEDROWS As Function Cdecl(pDb As Any Ptr) As LongInt
	Type PFNMYSQLINSERTID As Function Cdecl(pDb As Any Ptr) As LongInt
	Type PFNMYSQLERRNO As Function Cdecl(pDb As Any Ptr) As ULong
	Type PFNMYSQLERROR As Function Cdecl(pDb As Any Ptr) As ZString Ptr
	Type PFNMYSQLREALESCAPESTRING As Function Cdecl(pDb As Any Ptr, pTo As ZString Ptr, pFrom As ZString Ptr, lFromLen As ULong) As ULong
	Type PFNMYSQLSETCHARACTERSET As Function Cdecl(pDb As Any Ptr, pCsName As ZString Ptr) As Long
	Type PFNMYSQLGETCLIENTVERSION As Function Cdecl() As ULong
	Type PFNMYSQLGETCLIENTINFO As Function Cdecl() As ZString Ptr
	Type PFNMYSQLGETSERVERINFO As Function Cdecl(pDb As Any Ptr) As ZString Ptr
	Type PFNMYSQLTHREADID As Function Cdecl(pDb As Any Ptr) As ULong

	'MYSQL_FIELD mirrors: the ABI changed in MySQL 8.0.1 (the catalog and def
	'members were removed), so the stride of the mysql_fetch_fields array is
	'selected at run time via mysql_get_client_version(). The name member is
	'the first one in every layout, so a cast to ZString Ptr always reads it.
	Type MySqlFieldLegacy
		pName As ZString Ptr
		pOrgName As ZString Ptr
		pTable As ZString Ptr
		pOrgTable As ZString Ptr
		pDb As ZString Ptr
		pCatalog As ZString Ptr
		pDef As ZString Ptr
		lLength As ULong
		lMaxLength As ULong
		lNameLength As ULong
		lOrgNameLength As ULong
		lTableLength As ULong
		lOrgTableLength As ULong
		lDbLength As ULong
		lCatalogLength As ULong
		lDefLength As ULong
		lFlags As ULong
		lDecimals As ULong
		lCharsetNr As ULong
		iType As Long
		pExtension As Any Ptr
	End Type

	Type MySqlFieldMysql8
		pName As ZString Ptr
		pOrgName As ZString Ptr
		pTable As ZString Ptr
		pOrgTable As ZString Ptr
		pDb As ZString Ptr
		lLength As ULong
		lMaxLength As ULong
		lNameLength As ULong
		lOrgNameLength As ULong
		lTableLength As ULong
		lOrgTableLength As ULong
		lDbLength As ULong
		lFlags As ULong
		lDecimals As ULong
		lCharsetNr As ULong
		iType As Long
		pExtension As Any Ptr
	End Type

	'Structured column metadata (DataBase.ColumnInfos). The WString Ptr items
	'are owned by the caller: release a whole array with ClearDbColumnInfos().
	Type DbColumnInfo
		pName As WString Ptr
		pDeclaredType As WString Ptr    'declared type text ("" = unknown)
		pDefaultValue As WString Ptr    '0 = NULL default, otherwise the raw text
		bNullable As Boolean
		bPrimaryKey As Boolean
		bAutoInc As Boolean
	End Type

	'Structured foreign key metadata (DataBase.ForeignKeyList); same ownership
	Type DbForeignKey
		pColumn As WString Ptr          'column of the examined table
		pRefTable As WString Ptr        'referenced table
		pRefColumn As WString Ptr       'referenced column
	End Type

	Declare Sub ClearDbColumnInfos(colInfos() As DbColumnInfo)
	Declare Sub ClearDbForeignKeys(fkList() As DbForeignKey)

	'Represents a database connection (SQLite file / in-memory or MySQL server).
	'Non-visual component (TimerComponent analog): no window is created.
	Private Type DataBase Extends Component
	Private:
		FDbType As Integer
		FConnected As Boolean
		FInTrans As Boolean
		FHost As WString Ptr
		FPort As ULong
		FBusyTimeout As Long            'SQLite busy timeout in ms (default 3000)
		FUser As WString Ptr
		FPassword As WString Ptr
		FDbName As WString Ptr
		FCharSet As WString Ptr
		FDllFile As WString Ptr
		FErrCode As Long
		FErrMsg As WString Ptr
		FTempValue As WString Ptr       'result holder of ExecScalar
		FHLib As Any Ptr                'loaded client library handle
		'sqlite3
		FSqlDb As Any Ptr
		FSqliteLibVersion As PFNSQLITE3LIBVERSION
		FSqliteOpen As PFNSQLITE3OPEN
		FSqliteClose As PFNSQLITE3CLOSE
		FSqliteErrCode As PFNSQLITE3ERRCODE
		FSqliteErrMsg As PFNSQLITE3ERRMSG
		FSqliteBusyTimeout As PFNSQLITE3BUSYTIMEOUT
		FSqlitePrepareV2 As PFNSQLITE3PREPAREV2
		FSqliteStep As PFNSQLITE3STEP
		FSqliteReset As PFNSQLITE3RESET
		FSqliteFinalize As PFNSQLITE3FINALIZE
		FSqliteBindText As PFNSQLITE3BINDTEXT
		FSqliteBindBlob As PFNSQLITE3BINDBLOB
		FSqliteBindInt64 As PFNSQLITE3BINDINT64
		FSqliteBindDouble As PFNSQLITE3BINDDOUBLE
		FSqliteBindNull As PFNSQLITE3BINDNULL
		FSqliteBindParameterCount As PFNSQLITE3BINDPARAMETERCOUNT
		FSqliteClearBindings As PFNSQLITE3CLEARBINDINGS
		FSqliteColumnCount As PFNSQLITE3COLUMNCOUNT
		FSqliteColumnName As PFNSQLITE3COLUMNNAME
		FSqliteColumnType As PFNSQLITE3COLUMNTYPE
		FSqliteColumnDeclType As PFNSQLITE3COLUMNDECLTYPE
		FSqliteColumnText As PFNSQLITE3COLUMNTEXT
		FSqliteColumnBlob As PFNSQLITE3COLUMNBLOB
		FSqliteColumnBytes As PFNSQLITE3COLUMNBYTES
		FSqliteColumnInt64 As PFNSQLITE3COLUMNINT64
		FSqliteColumnDouble As PFNSQLITE3COLUMNDOUBLE
		FSqliteChanges As PFNSQLITE3CHANGES
		FSqliteLastInsertRowId As PFNSQLITE3LASTINSERTROWID
		FSqliteInterrupt As PFNSQLITE3INTERRUPT  'optional: query cancel
		'mysql
		FMyDb As Any Ptr
		FMyFieldStride As Long
		FMyInit As PFNMYSQLINIT
		FMyRealConnect As PFNMYSQLREALCONNECT
		FMyClose As PFNMYSQLCLOSE
		FMyQuery As PFNMYSQLQUERY
		FMyStoreResult As PFNMYSQLSTORERESULT
		FMyFreeResult As PFNMYSQLFREERESULT
		FMyFetchRow As PFNMYSQLFETCHROW
		FMyFetchLengths As PFNMYSQLFETCHLENGTHS
		FMyNumRows As PFNMYSQLNUMROWS
		FMyNumFields As PFNMYSQLNUMFIELDS
		FMyFetchFields As PFNMYSQLFETCHFIELDS
		FMyFieldCount As PFNMYSQLFIELDCOUNT
		FMyAffectedRows As PFNMYSQLAFFECTEDROWS
		FMyInsertId As PFNMYSQLINSERTID
		FMyErrNo As PFNMYSQLERRNO
		FMyError As PFNMYSQLERROR
		FMyRealEscapeString As PFNMYSQLREALESCAPESTRING
		FMySetCharacterSet As PFNMYSQLSETCHARACTERSET
		FMyGetClientVersion As PFNMYSQLGETCLIENTVERSION
		FMyGetClientInfo As PFNMYSQLGETCLIENTINFO
		FMyGetServerInfo As PFNMYSQLGETSERVERINFO
		FMyThreadId As PFNMYSQLTHREADID          'optional: KILL QUERY target id
		'transient forward-only cursor (one at a time; RecordSet and the table
		'helpers below open it, drain the rows and close it again)
		FCursorKind As Integer          '0 none, 1 sqlite3, 2 mysql
		FCursorStmt As Any Ptr          'sqlite3_stmt
		FCursorRes As Any Ptr           'MYSQL_RES
		FCursorRowPtr As ZString Ptr Ptr 'MYSQL_ROW of the current row
		FCursorLenPtr As ULong Ptr      'mysql_fetch_lengths of the current row
		FCursorColCount As Long
		FCursorDone As Boolean
		#ifdef __USE_WINAPI__
			Declare Function SysLoadLibrary(ByRef dllPath As WString) As Any Ptr
			Declare Function SysGetProcAddress(pProcName As ZString Ptr) As Any Ptr
			Declare Sub SysFreeLibrary(pHandle As Any Ptr)
		#elseif defined(__USE_GTK__)
			Declare Function SysLoadLibrary(ByRef dllPath As WString) As Any Ptr
			Declare Function SysGetProcAddress(pProcName As ZString Ptr) As Any Ptr
			Declare Sub SysFreeLibrary(pHandle As Any Ptr)
		#else
			Declare Function SysLoadLibrary(ByRef dllPath As WString) As Any Ptr
			Declare Function SysGetProcAddress(pProcName As ZString Ptr) As Any Ptr
			Declare Sub SysFreeLibrary(pHandle As Any Ptr)
		#endif
		Declare Function LoadClientLibrary() As Boolean
		Declare Function OpenSqlite() As Boolean
		Declare Function OpenMySql() As Boolean
		Declare Function ExecUtf8(ByRef sqlUtf8 As String) As Long
		Declare Function ExecCheckedUtf8(ByRef sqlUtf8 As String) As Long
		Declare Function ScalarUtf8(ByRef sqlUtf8 As String) As String
		Declare Function QuoteIdentUtf8(ByRef nameUtf8 As String) As String
		Declare Function QuoteSqlUtf8(ByRef textUtf8 As String) As String
		Declare Function QuoteSqlUtf8AsciiFallback(ByRef textUtf8 As String) As String
		Declare Function ValueSqlUtf8(ByRef valueUtf8 As String) As String
		Declare Function UrlDecodeUtf8(ByRef sUtf8 As String) As String
		Declare Function ParseCsvRecordUtf8(ByRef sRaw As String, ByRef startPos As Long, cells() As String) As Long
		'Drains one name column of a metadata query into a WString Ptr array
		Declare Function FillNameListUtf8(ByRef sqlUtf8 As String, nColIdx As Long, pNames() As WString Ptr) As Long
		'Splits a script into single statements ( ; outside quotes / comments )
		Declare Function SplitScriptStatementsUtf8(ByRef sqlUtf8 As String, stmts() As String) As Long
		'Removes leading / trailing whitespace bytes (this fbc's Trim keeps LF)
		Declare Function StripWsUtf8(ByRef sUtf8 As String) As String
		'Reports whether a statement text holds anything besides comments/whitespace
		Declare Function HasSqlTokensUtf8(ByRef sUtf8 As String) As Boolean
		'Feeds one settled word into the CREATE TRIGGER state machine of the
		'script splitter (sWord is consumed read-only; the caller clears it)
		Declare Sub SettleSplitWord(ByRef sWord As String, ByRef sPrevWord As String, ByRef bStmtStart As Boolean, ByRef bSawCreate As Boolean, ByRef bTriggerBody As Boolean, ByRef bCaseDepth As Long, ByRef bExpectEndSemi As Boolean)
		Declare Function ExecuteScriptUtf8(ByRef sqlUtf8 As String, ByRef stmtCount As Long, bErrorStop As Boolean) As Long
		Declare Function TableDdlUtf8(ByRef tableNameUtf8 As String) As String
		Declare Sub SetError(nErrCode As Long, ByRef sMsg As WString)
		Declare Sub SetErrorUtf8(nErrCode As Long, ByRef sMsgUtf8 As String)
		Declare Sub WLetFromUtf8(ByRef pTarget As WString Ptr, ByRef sUtf8 As String)
		Declare Sub LogDiag(ByRef sMsg As WString)
	Public:
		#ifndef ReadProperty_Off
			Declare Function ReadProperty(PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		'Returns/sets the database kind: DbSqlite or DbMySql
		Declare Property DbType As Integer
		Declare Property DbType(Value As Integer)
		'Returns/sets the SQLite file path (":memory:" = in-memory) or the MySQL database name
		Declare Property DatabaseName ByRef As WString
		Declare Property DatabaseName(ByRef Value As WString)
		'Returns/sets the MySQL server host (default localhost)
		Declare Property Host ByRef As WString
		Declare Property Host(ByRef Value As WString)
		'Returns/sets the MySQL server port (default 3306)
		Declare Property Port As ULong
		Declare Property Port(Value As ULong)
		'Returns/sets the MySQL user name
		Declare Property User ByRef As WString
		Declare Property User(ByRef Value As WString)
		'Returns/sets the MySQL password
		Declare Property Password ByRef As WString
		Declare Property Password(ByRef Value As WString)
		'Returns/sets the MySQL character set (default utf8mb4)
		Declare Property CharSet ByRef As WString
		Declare Property CharSet(ByRef Value As WString)
		'Returns/sets the client library file name to load (default per platform)
		Declare Property DllFile ByRef As WString
		Declare Property DllFile(ByRef Value As WString)
		'Returns/sets the SQLite busy timeout in milliseconds (default 3000)
		Declare Property BusyTimeout As Long
		Declare Property BusyTimeout(Value As Long)
		'Returns whether the connection is open
		Declare Property Connected As Boolean
		'Returns whether a transaction is currently open (BEGIN issued, no COMMIT/ROLLBACK yet)
		Declare Property InTransaction As Boolean
		'Returns the last error code (0 = no error, -1 = wrapper level)
		Declare Property ErrCode As Long
		'Returns the last error message
		Declare Property ErrMsg ByRef As WString
		'Returns the raw database handle (sqlite3 Ptr / MYSQL Ptr)
		Declare Property DbHandle As Any Ptr
		'Opens the connection with the current properties
		Declare Function Open() As Boolean
		'Closes the connection
		Declare Sub Close()
		'Opens the connection from a connection string:
		'  mysql://user:password@host:3306/database   sqlite://C:/path/file.sdb
		'Percent escapes are decoded. Also sets the properties.
		Declare Function OpenConnStr(ByRef connStr As WString) As Boolean
		'Executes a statement, returns the affected row count (-1 on error)
		Declare Function Execute(ByRef sql As WString) As Long
		'Executes a query and returns the first column of the first row ("" if none)
		Declare Function ExecScalar(ByRef sql As WString) ByRef As WString
		'Runs one SQL through the OnExecute hook and executes it (helper layer)
		Declare Function ExecChecked(ByRef sql As WString) As Long
		'Begins a transaction (no-op if one is already open)
		Declare Sub BeginTrans()
		Declare Function CommitTrans() As Boolean
		Declare Function RollbackTrans() As Boolean
		'Returns the last auto-generated row id (INTEGER PRIMARY KEY / AUTO_INCREMENT)
		Declare Function LastInsertId() As LongInt
		'Returns the affected row count of the last statement
		Declare Function AffectedRows() As Long
		'Returns whether a table exists
		Declare Function TableExists(ByRef tableName As WString) As Boolean
		'Fills tableNames() (caller owns and frees the WString Ptr items), returns the count
		Declare Function TableNames(pTableNames() As WString Ptr) As Long
		'Fills columnNames() of a table (caller owns and frees the items), returns the count
		Declare Function ColumnNames(ByRef tableName As WString, pColumnNames() As WString Ptr) As Long
		'Returns the database (schema) names: SHOW DATABASES (MySQL) / "main" (SQLite)
		Declare Function Databases(pDbNames() As WString Ptr) As Long
		'Fills view / trigger / index names (caller owns and frees the items)
		Declare Function ViewNames(pViewNames() As WString Ptr) As Long
		Declare Function TriggerNames(pTriggerNames() As WString Ptr) As Long
		Declare Function IndexNames(ByRef tableName As WString, pIndexNames() As WString Ptr) As Long
		'Fills structured column metadata (release with ClearDbColumnInfos)
		Declare Function ColumnInfos(ByRef tableName As WString, colInfos() As DbColumnInfo) As Long
		'Fills foreign key metadata (release with ClearDbForeignKeys)
		Declare Function ForeignKeyList(ByRef tableName As WString, fkList() As DbForeignKey) As Long
		'Returns the CREATE statement of a table ("" when unknown)
		Declare Function TableDdl(ByRef tableName As WString) As String
		'Returns the row count (SQLite exact COUNT(*), MySQL estimated table_rows)
		Declare Function TableRowCount(ByRef tableName As WString) As LongInt
		'Inserts one row from parallel field/value arrays ("NULL" value = SQL NULL)
		Declare Function InsertRow(ByRef tableName As WString, fieldNames() As WString Ptr, fieldValues() As WString Ptr) As Long
		'Updates rows matching whereClause from parallel field/value arrays
		Declare Function UpdateRow(ByRef tableName As WString, fieldNames() As WString Ptr, fieldValues() As WString Ptr, ByRef whereClause As WString) As Long
		'Deletes rows matching whereClause
		Declare Function DeleteRow(ByRef tableName As WString, ByRef whereClause As WString) As Long
		'Imports a CSV file (RFC 4180) into a table; creates a full-TEXT table
		'when bAutoCreate and the table does not exist. Returns the row count.
		Declare Function ImportCsv(ByRef fileName As WString, ByRef tableName As WString, bAutoCreate As Boolean = True) As Long
		'Returns the server (MySQL) or library (SQLite) version string
		Declare Function Version() As String
		'Escapes and quotes a text value as an SQL literal of the current backend
		Declare Function QuoteSql(ByRef text As WString) As String
		'Quotes an identifier (table / column name) of the current backend
		Declare Function QuoteIdent(ByRef sName As WString) As String
		'Renders binary bytes as an SQL blob literal (X'..' / 0x..)
		Declare Function BlobLiteral(pBytes As Any Ptr, nBytes As Long) As String
		'Fires the OnExecute hook; nonzero means "cancel this SQL"
		Declare Function FireExecute(ByRef sql As WString) As Long
		'Asks SQLite to abort the currently running statement as soon as possible
		'(safe to call from another thread while a query runs; not supported on MySQL)
		Declare Sub Interrupt()
		'Returns the MySQL thread id (0 for SQLite), usable for KILL QUERY
		Declare Function ThreadId() As LongInt
		'Executes a multi statement script split on ';' outside quotes/comments
		'(CREATE TRIGGER/PROCEDURE bodies are not supported). stmtCount receives
		'the executed statement count; the return value is the ok count, or -1
		'when bErrorStop stops at the first failed statement
		Declare Function ExecuteScript(ByRef sql As WString, ByRef stmtCount As Long, bErrorStop As Boolean = True) As Long
		'Splits a script into single statements without executing them (public
		'helper for callers that want per statement progress, like a SQL client)
		Declare Function SplitScript(ByRef sql As WString, stmts() As String) As Long
		'Forward-only cursor (transient): open, drain with CursorNext, close
		Declare Function CursorOpen(ByRef sql As WString) As Boolean
		Declare Function CursorOpenInternal(ByRef sqlUtf8 As String) As Boolean
		Declare Function CursorColumns() As Long
		Declare Function CursorColumnNameUtf8(colIdx As Long) As String
		Declare Function CursorNext() As Boolean
		Declare Function CursorCellUtf8(colIdx As Long) As String
		Declare Function CursorCellNull(colIdx As Long) As Boolean
		Declare Function CursorCellInt(colIdx As Long) As LongInt
		Declare Function CursorCellDouble(colIdx As Long) As Double
		Declare Function CursorCellType(colIdx As Long) As Long
		Declare Sub CursorClose()
		'SQLite prepared statement plumbing (consumed by RecordSet)
		Declare Function SqlitePrepare(ByRef sql As WString) As Any Ptr
		Declare Function SqliteFinalize(pStmt As Any Ptr) As Long
		Declare Function SqliteReset(pStmt As Any Ptr) As Long
		Declare Function SqliteClearBinds(pStmt As Any Ptr) As Long
		Declare Function SqliteBindCount(pStmt As Any Ptr) As Long
		Declare Function SqliteBindText(pStmt As Any Ptr, paramIdx As Long, ByRef text As WString) As Long
		Declare Function SqliteBindBlob(pStmt As Any Ptr, paramIdx As Long, pBytes As Any Ptr, nBytes As Long) As Long
		Declare Function SqliteBindInt(pStmt As Any Ptr, paramIdx As Long, value As LongInt) As Long
		Declare Function SqliteBindDouble(pStmt As Any Ptr, paramIdx As Long, value As Double) As Long
		Declare Function SqliteBindNull(pStmt As Any Ptr, paramIdx As Long) As Long
		Declare Function SqliteStep(pStmt As Any Ptr) As Long
		Declare Function SqliteColumnCount(pStmt As Any Ptr) As Long
		Declare Function SqliteColumnNameUtf8(pStmt As Any Ptr, colIdx As Long) As String
		Declare Function SqliteColumnDeclTypeUtf8(pStmt As Any Ptr, colIdx As Long) As String
		Declare Function SqliteColumnType(pStmt As Any Ptr, colIdx As Long) As Long
		Declare Function SqliteColumnTextUtf8(pStmt As Any Ptr, colIdx As Long) As String
		Declare Function SqliteColumnBlob(pStmt As Any Ptr, colIdx As Long) As Any Ptr
		Declare Function SqliteColumnBytes(pStmt As Any Ptr, colIdx As Long) As Long
		Declare Function SqliteColumnInt(pStmt As Any Ptr, colIdx As Long) As LongInt
		Declare Function SqliteColumnDouble(pStmt As Any Ptr, colIdx As Long) As Double
		'MySQL plumbing (consumed by RecordSet)
		Declare Function MySqlQueryUtf8(ByRef sqlUtf8 As String) As Boolean
		Declare Function MySqlStoreResult() As Any Ptr
		Declare Sub MySqlFreeResult(pRes As Any Ptr)
		Declare Function MySqlFetchRow(pRes As Any Ptr) As ZString Ptr Ptr
		Declare Function MySqlFetchLengths(pRes As Any Ptr) As ULong Ptr
		Declare Function MySqlNumRows(pRes As Any Ptr) As LongInt
		Declare Function MySqlNumFields(pRes As Any Ptr) As Long
		Declare Function MySqlFieldType(pFields As Any Ptr, colIdx As Long) As Long
		Declare Function MySqlFieldStride() As Long
		Declare Function MySqlEscapeUtf8(ByRef textUtf8 As String) As String
		Declare Function MySqlAffectedRows() As LongInt
		Declare Function MySqlInsertId() As LongInt
		Declare Function MySqlErrCode() As Long
		Declare Function MySqlErrMsgUtf8() As String
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
		'Fires with every SQL about to run (DataBase and RecordSet); return
		'nonzero to cancel the statement (MariaDBBox OnSQLString semantics)
		OnExecute As Function(ByRef Sender As DataBase, ByRef Sql As WString) As Long
		OnOpen As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As DataBase)
		OnClose As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As DataBase)
		OnError As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As DataBase)
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "DataBase.bas"
#endif
