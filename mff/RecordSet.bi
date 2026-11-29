'###############################################################################
'#  RecordSet.bi                                                               #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  DAO style rowset cursor over a DataBase connection (see DataBase.bi).      #
'#  The whole result is cached at Open time (UTF-8 String cells, binary safe   #
'#  for BLOBs), which gives free movement, RecordCount, Find/Filter/Sort and   #
'#  in-place editing. Doubles as a prepared command: Prepare + Bind* +         #
'#  ExecutePrepared / ExecuteQueryPrepared (SQLite uses a real prepared        #
'#  statement, MySQL substitutes ? placeholders client-side because the        #
'#  MYSQL_BIND ABI differs between client builds).                             #
'###############################################################################

#include once "DataBase.bi"

Namespace My.Sys.Forms
	#define QRecordSet(__Ptr__) (*Cast(RecordSet Ptr, __Ptr__))

	'Criteria token kinds of the Find / Filter evaluator
	Private Const DbTokEnd As Integer = 0
	Private Const DbTokIdent As Integer = 1
	Private Const DbTokString As Integer = 2
	Private Const DbTokNumber As Integer = 3
	Private Const DbTokOp As Integer = 4            '= <> != < > <= >=
	Private Const DbTokLParen As Integer = 5
	Private Const DbTokRParen As Integer = 6
	Private Const DbTokAnd As Integer = 7
	Private Const DbTokOr As Integer = 8
	Private Const DbTokNot As Integer = 9
	Private Const DbTokLike As Integer = 10
	Private Const DbTokIs As Integer = 11
	Private Const DbTokTrue As Integer = 12
	Private Const DbTokFalse As Integer = 13
	Private Const DbTokNull As Integer = 14

	'Operator sub-codes stored in FTokOpCodes (tokens of kind DbTokOp)
	Private Const DbOpEq As Integer = 1
	Private Const DbOpNe As Integer = 2
	Private Const DbOpLt As Integer = 3
	Private Const DbOpGt As Integer = 4
	Private Const DbOpLe As Integer = 5
	Private Const DbOpGe As Integer = 6

	'Edit mode of the pending AddNew / Edit (DAO Recordset.EditMode analog)
	Const DbEditNone As Integer = 0
	Const DbEditAddNew As Integer = 1
	Const DbEditEdit As Integer = 2

	'Represents a cached rowset cursor / prepared command. Non-visual component.
	Private Type RecordSet Extends Component
	Private:
		FConn As DataBase Ptr
		FSource As WString Ptr
		FErrCode As Long
		FErrMsg As WString Ptr
		'row cache: flat FRowCount * FColCount cells (UTF-8 String, binary safe)
		FCells As String Ptr
		FNulls As Byte Ptr
		FCellCap As Long
		FRowCount As Long
		FColCount As Long
		FColNames As WString Ptr Ptr
		FColTypes As Long Ptr
		FColDeclTypes As WString Ptr Ptr
		FColNullable As Byte Ptr
		'view over the cache (filter + sort), always materialized
		FViewRows As Long Ptr
		FViewCount As Long
		FFilter As WString Ptr
		FSort As WString Ptr
		'cursor state
		FRowIdx As Long                  'index into the view, -1 = before first
		FMaxRows As Long                 'Open / Refresh maxRows cap, 0 = unlimited
		FTruncated As Boolean            'the cap stopped the fill early
		'edit state (DAO AddNew / Edit / Update)
		FEditMode As Integer             '0 none, 1 AddNew, 2 Edit
		FUpdatable As Boolean
		FTableName As WString Ptr
		FKeyCols As Long Ptr
		FKeyCount As Long
		FUseAllColsKey As Boolean
		FEditValues As WString Ptr Ptr
		FEditNulls As Byte Ptr
		FEditBlobs As String Ptr
		FEditBlobFlags As Byte Ptr
		'prepared statement
		FStmtSql As WString Ptr
		FSqlStmt As Any Ptr
		FMyFragments As WString Ptr Ptr
		FMyFragmentCount As Long
		FBindCount As Long
		FBindKinds As Long Ptr           '0 unset, 1 text, 2 int, 3 double, 4 null, 5 blob
		FBindTexts As WString Ptr Ptr
		FBindInts As LongInt Ptr
		FBindDoubles As Double Ptr
		FBindBlobs As String Ptr
		'temp holders for ByRef property returns
		FTempValue As WString Ptr
		FTempName As WString Ptr
		FTempDecl As WString Ptr
		'tokens of the criteria currently compiled (Find or Filter)
		FTokKinds As Long Ptr
		FTokTexts As WString Ptr Ptr
		FTokNums As Double Ptr
		FTokOpCodes As Long Ptr
		FTokCount As Long
		FTokPos As Long
		'operand currently evaluated by the criteria evaluator
		FEvalKind As Integer            '1 text, 2 number, 3 null
		FEvalNum As Double
		FEvalIsNullFlag As Boolean
		FEvalCellText As WString Ptr
		FEvalWasIdent As Boolean        'the operand was a column reference
		FEvalColIdx As Long             'its column index (when FEvalWasIdent)
		'sort specs parsed from the Sort property
		FSortCols As Long Ptr
		FSortDesc As Byte Ptr
		FSortCount As Long
		Declare Sub ClearCache()
		Declare Sub ClearEditState()
		Declare Sub AllocPending()
		Declare Sub ClearPrepared()
		Declare Sub ClearTokens()
		Declare Sub ClearSortSpecs()
		Declare Function BuildTokens(ByRef criteria As WString) As Boolean
		Declare Function EvalTokens(cacheRowIdx As Long) As Boolean
		Declare Function EvalOr(cacheRowIdx As Long) As Boolean
		Declare Function EvalAnd(cacheRowIdx As Long) As Boolean
		Declare Function EvalNot(cacheRowIdx As Long) As Boolean
		Declare Function EvalPrimary(cacheRowIdx As Long) As Boolean
		Declare Sub EvalOperand(cacheRowIdx As Long)
		Declare Function CompareCellWithOperand(cacheRowIdx As Long, colIdx As Long, opCode As Long) As Boolean
		Declare Function MatchLike(ByRef sText As WString, ByRef sPattern As WString) As Boolean
		Declare Function MatchLikeAt(ByRef sText As WString, nTextPos As Long, ByRef sPattern As WString, nPatPos As Long) As Boolean
		Declare Sub RebuildView()
		Declare Sub ApplySort()
		Declare Sub MergeSortRange(pArr As Long Ptr, pTmp As Long Ptr, nLo As Long, nHi As Long)
		Declare Function ViewCompare(cacheRowA As Long, cacheRowB As Long) As Long
		Declare Function CellLooksNumeric(cacheRowIdx As Long, colIdx As Long) As Boolean
		Declare Function ParseTableName() As Boolean
		Declare Function LoadKeyInfo() As Boolean
		Declare Function KeyWhereUtf8(cacheRowIdx As Long) As String
		Declare Function FindColByUtf8(ByRef nameUtf8 As String) As Long
		Declare Function CurrentRowIdx() As Long
		Declare Function CellText(cacheRowIdx As Long, colIdx As Long) ByRef As WString
		Declare Function CellIsNull(cacheRowIdx As Long, colIdx As Long) As Boolean
		Declare Function CellValueUtf8(cacheRowIdx As Long, colIdx As Long) As String
		Declare Function DeclTypeKind(ByRef declUtf8 As String) As Long
		Declare Function EnsureCapacity(nRowsNeeded As Long) As Boolean
		Declare Function FillCacheFromCursor() As Boolean
		Declare Function FillCacheFromStmt() As Boolean
		Declare Function ApplySqliteBinds() As Boolean
		Declare Function ViewIndexOf(cacheRowIdx As Long) As Long
		Declare Function ParsePlaceholders(ByRef sql As WString) As Boolean
		Declare Function BuildPreparedSqlUtf8() As String
		Declare Function ApplyPendingToCellUtf8(pendingColIdx As Long) As String
		Declare Sub CopyRowFromPending(cacheRowIdx As Long)
		Declare Function CsvFieldUtf8(ByRef sUtf8 As String) As String
		Declare Function JsonFieldUtf8(ByRef sUtf8 As String) As String
		Declare Sub SetError(nErrCode As Long, ByRef sMsg As WString)
	Public:
		#ifndef ReadProperty_Off
			Declare Function ReadProperty(PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		'Returns/sets the connection the recordset runs on
		Declare Property ActiveConnection As DataBase Ptr
		Declare Property ActiveConnection(Value As DataBase Ptr)
		'Returns/sets the SELECT statement the recordset is based on
		Declare Property Source ByRef As WString
		Declare Property Source(ByRef Value As WString)
		'Returns/sets the filter criteria applied to the cached rows
		Declare Property Filter ByRef As WString
		Declare Property Filter(ByRef Value As WString)
		'Returns/sets the sort order ("ColA DESC, ColB") applied to the cached rows
		Declare Property Sort ByRef As WString
		Declare Property Sort(ByRef Value As WString)
		'Returns whether the cursor is before the first row
		Declare Property BOF As Boolean
		'Returns whether the cursor is past the last row
		Declare Property EOF As Boolean
		'Returns the visible row count (after filter/sort)
		Declare Property RecordCount As Long
		'Returns/sets the 0-based cursor position inside the visible rows
		Declare Property AbsolutePosition As Long
		Declare Property AbsolutePosition(Value As Long)
		'Returns the column count
		Declare Property FieldCount As Long
		'Returns/sets the table name the recordset edits (parsed from Source when empty)
		Declare Property TableName ByRef As WString
		Declare Property TableName(ByRef Value As WString)
		'Returns whether AddNew / Edit / Update / Delete_ can run
		Declare Property Updatable As Boolean
		'Returns the pending edit mode: DbEditNone / DbEditAddNew / DbEditEdit
		Declare Property EditMode As Integer
		'Returns whether the maxRows cap stopped the fill early (more rows exist)
		Declare Property Truncated As Boolean
		'Returns the last error code (0 = no error, -1 = wrapper level)
		Declare Property ErrCode As Long
		'Returns the last error message
		Declare Property ErrMsg ByRef As WString
		'Returns the column index of a field name (-1 when unknown)
		Declare Function FieldIndex(ByRef sFieldName As WString) As Long
		'Returns the name of a column
		Declare Function FieldName(colIdx As Long) ByRef As WString
		'Returns the declared type text of a column ("" = unknown)
		Declare Function FieldDeclaredType(colIdx As Long) ByRef As WString
		'Returns the unified field kind (DbField* constant)
		Declare Function FieldType(colIdx As Long) As Long
		'Returns whether the column accepts NULL
		Declare Function FieldNullable(colIdx As Long) As Boolean
		'Returns the value of the current row as text (NULL = "")
		Declare Function FieldValue(colIdx As Long) ByRef As WString
		Declare Function FieldValue(ByRef sFieldName As WString) ByRef As WString
		'Returns the value of the current row as integer / double
		Declare Function FieldValueAsInteger(colIdx As Long) As LongInt
		Declare Function FieldValueAsDouble(colIdx As Long) As Double
		'Returns whether the current cell is NULL (by index or name)
		Declare Function IsFieldNull(colIdx As Long) As Boolean
		Declare Function IsFieldNull(ByRef sFieldName As WString) As Boolean
		'Copies the blob bytes of the current cell into pBuf, returns the length
		Declare Function FieldBlob(colIdx As Long, pBuf As Any Ptr, bufSize As Long) As Long
		'Sets a pending value of the open AddNew / Edit (edit-pending setters)
		Declare Sub SetFieldValue(colIdx As Long, ByRef value As WString)
		Declare Sub SetFieldValue(ByRef sFieldName As WString, ByRef value As WString)
		Declare Sub SetFieldNull(colIdx As Long)
		Declare Sub SetFieldNull(ByRef sFieldName As WString)
		Declare Sub SetFieldBlob(colIdx As Long, pBytes As Any Ptr, nBytes As Long)
		'Opens the recordset from Source on the active connection; maxRows > 0
		'caps the cached row count (Truncated tells whether rows were dropped)
		Declare Function Open(maxRows As Long = 0) As Boolean
		'Closes the recordset (drops the cache)
		Declare Sub Close()
		'Moves the cursor (DAO semantics)
		Declare Sub MoveFirst()
		Declare Sub MoveNext()
		Declare Sub MovePrevious()
		Declare Sub MoveLast()
		Declare Sub Move(rowOffset As Long)
		'Locates rows matching criteria ( "=..., AND / OR / NOT / LIKE / IS NULL" )
		Declare Function FindFirst(ByRef criteria As WString) As Boolean
		Declare Function FindNext() As Boolean
		Declare Function FindLast(ByRef criteria As WString) As Boolean
		'DAO edit lifecycle
		Declare Sub AddNew()
		Declare Sub Edit()
		Declare Function Update() As Boolean
		Declare Sub CancelUpdate()
		Declare Function Delete_() As Boolean
		'Prepared command (QueryDef style)
		Declare Function Prepare(ByRef sql As WString) As Boolean
		Declare Sub BindText(paramIdx As Long, ByRef value As WString)
		Declare Sub BindInt(paramIdx As Long, value As LongInt)
		Declare Sub BindDouble(paramIdx As Long, value As Double)
		Declare Sub BindNull(paramIdx As Long)
		Declare Sub BindBlob(paramIdx As Long, pBytes As Any Ptr, nBytes As Long)
		Declare Sub ClearBinds()
		'Runs the prepared write statement, returns the affected row count
		Declare Function ExecutePrepared() As Long
		'Runs the prepared SELECT and refills the cache
		Declare Function ExecuteQueryPrepared() As Boolean
		'Exports the visible rows as RFC 4180 CSV / JSON array
		Declare Function SaveToCsv(ByRef fileName As WString, bUtf8Bom As Boolean = True, bHeaders As Boolean = True) As Boolean
		Declare Function SaveToJson(ByRef fileName As WString) As Boolean
		'Re-runs Source (or the prepared query) and rebuilds the view; maxRows
		'sets a new cap, 0 = unlimited
		Declare Function Refresh(maxRows As Long = 0) As Boolean
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
		OnError As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As RecordSet)
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "RecordSet.bas"
#endif
