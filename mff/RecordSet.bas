'###############################################################################
'#  RecordSet.bas                                                              #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Implementation of the RecordSet component (see RecordSet.bi)               #
'###############################################################################

#include once "RecordSet.bi"

Namespace My.Sys.Forms
	'===========================================================================
	' Error / small helpers
	'===========================================================================
	Private Sub RecordSet.SetError(nErrCode As Long, ByRef sMsg As WString)
		FErrCode = nErrCode
		WLet(FErrMsg, sMsg)
		#ifdef __USE_WINAPI__
			Dim As WString Ptr pDiag
			WLet(pDiag, "MFF RecordSet: " & sMsg)
			OutputDebugString(pDiag)
			WDeAllocate(pDiag)
		#endif
		If OnError Then OnError(*Designer, This)
	End Sub

	Private Function RecordSet.FindColByUtf8(ByRef nameUtf8 As String) As Long
		Dim sLower As String = LCase(nameUtf8)
		For colIdx As Long = 0 To FColCount - 1
			Dim sColUtf8 As String = ToUtf8(*FColNames[colIdx])
			If LCase(sColUtf8) = sLower Then Return colIdx
		Next
		Return -1
	End Function

	Private Function RecordSet.CellText(cacheRowIdx As Long, colIdx As Long) ByRef As WString
		Dim nCellIdx As Long = cacheRowIdx * FColCount + colIdx
		Dim As WString Ptr pConv = FromUtf8(StrPtr(FCells[nCellIdx]))
		If pConv Then
			WLet(FTempValue, *pConv)
			WDeAllocate(pConv)
		Else
			WLet(FTempValue, "")
		End If
		Return *FTempValue
	End Function

	Private Function RecordSet.CellIsNull(cacheRowIdx As Long, colIdx As Long) As Boolean
		Dim nCellIdx As Long = cacheRowIdx * FColCount + colIdx
		Return FNulls[nCellIdx] <> 0
	End Function

	Private Function RecordSet.CellValueUtf8(cacheRowIdx As Long, colIdx As Long) As String
		Dim nCellIdx As Long = cacheRowIdx * FColCount + colIdx
		Return FCells[nCellIdx]
	End Function

	Private Function RecordSet.CellLooksNumeric(cacheRowIdx As Long, colIdx As Long) As Boolean
		Dim sCell As String = FCells[cacheRowIdx * FColCount + colIdx]
		If Len(sCell) = 0 Then Return False
		Dim nFirst As Long = sCell[0]
		If (nFirst >= 48 AndAlso nFirst <= 57) OrElse nFirst = 45 OrElse nFirst = 43 OrElse nFirst = 46 Then
			Return Val(sCell) <> 0 OrElse sCell = "0"
		End If
		Return False
	End Function

	Private Function RecordSet.DeclTypeKind(ByRef declUtf8 As String) As Long
		Dim sDecl As String = UCase(declUtf8)
		If InStr(sDecl, "BOOL") > 0 Then Return DbFieldBool
		If InStr(sDecl, "INT") > 0 Then Return DbFieldInteger
		If InStr(sDecl, "REAL") > 0 OrElse InStr(sDecl, "FLOA") > 0 OrElse InStr(sDecl, "DOUB") > 0 OrElse _
			InStr(sDecl, "DEC") > 0 OrElse InStr(sDecl, "NUM") > 0 Then Return DbFieldFloat
		If InStr(sDecl, "BLOB") > 0 OrElse InStr(sDecl, "BINAR") > 0 Then Return DbFieldBlob
		If Len(sDecl) = 0 Then Return DbFieldUnknown
		Return DbFieldText
	End Function

	'===========================================================================
	' Cache management
	'===========================================================================
	Private Sub RecordSet.ClearCache()
		If FCells Then
			For nIdx As Long = 0 To FRowCount * FColCount - 1
				FCells[nIdx] = ""
			Next
			Deallocate(FCells)
			FCells = 0
		End If
		If FNulls Then
			Deallocate(FNulls)
			FNulls = 0
		End If
		If FColNames Then
			For colIdx As Long = 0 To FColCount - 1
				WDeAllocate(FColNames[colIdx])
			Next
			Deallocate(FColNames)
			FColNames = 0
		End If
		If FColDeclTypes Then
			For colIdx As Long = 0 To FColCount - 1
				WDeAllocate(FColDeclTypes[colIdx])
			Next
			Deallocate(FColDeclTypes)
			FColDeclTypes = 0
		End If
		If FColTypes Then
			Deallocate(FColTypes)
			FColTypes = 0
		End If
		If FColNullable Then
			Deallocate(FColNullable)
			FColNullable = 0
		End If
		If FViewRows Then
			Deallocate(FViewRows)
			FViewRows = 0
		End If
		FRowCount = 0
		FColCount = 0
		FCellCap = 0
		FViewCount = 0
		FRowIdx = -1
		FUpdatable = False
		FKeyCount = 0
		FUseAllColsKey = False
		If FKeyCols Then
			Deallocate(FKeyCols)
			FKeyCols = 0
		End If
	End Sub

	Private Function RecordSet.EnsureCapacity(nRowsNeeded As Long) As Boolean
		If nRowsNeeded <= FCellCap Then Return True
		Dim nNewCap As Long = 64
		While nNewCap < nRowsNeeded
			nNewCap *= 2
		Wend
		Dim pNewCells As String Ptr = CAllocate(nNewCap * FColCount * SizeOf(String))
		Dim pNewNulls As Byte Ptr = CAllocate(nNewCap * FColCount)
		If pNewCells = 0 OrElse pNewNulls = 0 Then
			If pNewCells Then Deallocate(pNewCells)
			If pNewNulls Then Deallocate(pNewNulls)
			Return False
		End If
		If FCells Then
			memcpy(pNewCells, FCells, FCellCap * FColCount * SizeOf(String))
			Deallocate(FCells)
		End If
		If FNulls Then
			memcpy(pNewNulls, FNulls, FCellCap * FColCount)
			Deallocate(FNulls)
		End If
		FCells = pNewCells
		FNulls = pNewNulls
		FCellCap = nNewCap
		Return True
	End Function

	Private Function RecordSet.FillCacheFromCursor() As Boolean
		ClearCache()
		FTruncated = False
		FColCount = FConn->CursorColumns()
		If FColCount <= 0 Then
			SetError(-1, "query returned no columns")
			FConn->CursorClose()
			Return False
		End If
		FColNames = CAllocate(FColCount * SizeOf(WString Ptr))
		FColDeclTypes = CAllocate(FColCount * SizeOf(WString Ptr))
		FColTypes = CAllocate(FColCount * SizeOf(Long))
		FColNullable = CAllocate(FColCount)
		For colIdx As Long = 0 To FColCount - 1
			Dim sName As String = FConn->CursorColumnNameUtf8(colIdx)
			Dim As WString Ptr pName = FromUtf8(StrPtr(sName))
			If pName Then FColNames[colIdx] = pName Else WLet(FColNames[colIdx], "")
			WLet(FColDeclTypes[colIdx], "")
			FColTypes[colIdx] = DbFieldUnknown
			FColNullable[colIdx] = 1
		Next
		While FConn->CursorNext()
			If FMaxRows > 0 AndAlso FRowCount >= FMaxRows Then
				FTruncated = True
				Exit While
			End If
			EnsureCapacity(FRowCount + 1)
			Dim nRowBase As Long = FRowCount * FColCount
			For colIdx As Long = 0 To FColCount - 1
				FCells[nRowBase + colIdx] = FConn->CursorCellUtf8(colIdx)
				FNulls[nRowBase + colIdx] = IIf(FConn->CursorCellNull(colIdx), 1, 0)
			Next
			If FRowCount = 0 Then
				'first row decides the unified column kinds
				For colIdx As Long = 0 To FColCount - 1
					FColTypes[colIdx] = FConn->CursorCellType(colIdx)
				Next
			End If
			FRowCount += 1
		Wend
		FConn->CursorClose()
		Return True
	End Function

	Private Function RecordSet.FillCacheFromStmt() As Boolean
		'SQLite prepared statement is already bound; drain it into the cache
		ClearCache()
		FTruncated = False
		FColCount = FConn->SqliteColumnCount(FSqlStmt)
		If FColCount <= 0 Then
			SetError(-1, "prepared query returned no columns")
			Return False
		End If
		FColNames = CAllocate(FColCount * SizeOf(WString Ptr))
		FColDeclTypes = CAllocate(FColCount * SizeOf(WString Ptr))
		FColTypes = CAllocate(FColCount * SizeOf(Long))
		FColNullable = CAllocate(FColCount)
		For colIdx As Long = 0 To FColCount - 1
			Dim sName As String = FConn->SqliteColumnNameUtf8(FSqlStmt, colIdx)
			Dim As WString Ptr pName = FromUtf8(StrPtr(sName))
			If pName Then FColNames[colIdx] = pName Else WLet(FColNames[colIdx], "")
			Dim sDecl As String = FConn->SqliteColumnDeclTypeUtf8(FSqlStmt, colIdx)
			Dim As WString Ptr pDecl = FromUtf8(StrPtr(sDecl))
			If pDecl Then FColDeclTypes[colIdx] = pDecl Else WLet(FColDeclTypes[colIdx], "")
			FColTypes[colIdx] = DeclTypeKind(sDecl)
			FColNullable[colIdx] = 1
		Next
		While True
			If FMaxRows > 0 AndAlso FRowCount >= FMaxRows Then
				FTruncated = True
				Exit While
			End If
			Dim As Long nRes = FConn->SqliteStep(FSqlStmt)
			If nRes = SQLITE_DONE Then Exit While
			If nRes <> SQLITE_ROW Then
				SetError(nRes, "prepared query step failed")
				FConn->SqliteReset(FSqlStmt)
				Return False
			End If
			EnsureCapacity(FRowCount + 1)
			Dim nRowBase As Long = FRowCount * FColCount
			For colIdx As Long = 0 To FColCount - 1
				'blob+bytes reads the raw bytes of TEXT and BLOB alike
				Dim pBytes As Any Ptr = FConn->SqliteColumnBlob(FSqlStmt, colIdx)
				Dim nBytes As Long = FConn->SqliteColumnBytes(FSqlStmt, colIdx)
				If pBytes <> 0 AndAlso nBytes > 0 Then
					Dim sCell As String = Space(nBytes)
					memcpy(StrPtr(sCell), pBytes, nBytes)
					FCells[nRowBase + colIdx] = sCell
				Else
					FCells[nRowBase + colIdx] = ""
				End If
				FNulls[nRowBase + colIdx] = IIf(FConn->SqliteColumnType(FSqlStmt, colIdx) = SQLITE_NULL, 1, 0)
			Next
			FRowCount += 1
		Wend
		FConn->SqliteReset(FSqlStmt)
		Return True
	End Function

	'===========================================================================
	' View (filter + sort)
	'===========================================================================
	Private Sub RecordSet.RebuildView()
		If FViewRows Then
			Deallocate(FViewRows)
			FViewRows = 0
		End If
		FViewCount = FRowCount
		If FRowCount > 0 Then
			FViewRows = CAllocate(FRowCount * SizeOf(Long))
			For rowIdx As Long = 0 To FRowCount - 1
				FViewRows[rowIdx] = rowIdx
			Next
		End If
		'filter
		If Len(*FFilter) > 0 AndAlso FRowCount > 0 Then
			If BuildTokens(*FFilter) Then
				Dim pSelected As Long Ptr = CAllocate(FRowCount * SizeOf(Long))
				Dim nSelected As Long = 0
				For rowIdx As Long = 0 To FRowCount - 1
					If EvalTokens(rowIdx) Then
						pSelected[nSelected] = rowIdx
						nSelected += 1
					End If
				Next
				Deallocate(FViewRows)
				FViewRows = pSelected
				FViewCount = nSelected
			Else
				'compile error: keep the unfiltered view, ErrMsg explains why
			End If
		End If
		ApplySort()
		'keep the cursor inside the (new) view
		If FRowIdx > FViewCount Then FRowIdx = FViewCount
		If FRowIdx < -1 Then FRowIdx = -1
	End Sub

	Private Sub RecordSet.ClearSortSpecs()
		If FSortCols Then
			Deallocate(FSortCols)
			FSortCols = 0
		End If
		If FSortDesc Then
			Deallocate(FSortDesc)
			FSortDesc = 0
		End If
		FSortCount = 0
	End Sub

	'LeftOf: first nChars of a String (guarded Mid)
	Private Function LeftOf(ByRef sText As String, nChars As Long) As String
		If Len(sText) < nChars Then Return sText
		Return Mid(sText, 1, nChars)
	End Function

	Private Sub RecordSet.ApplySort()
		ClearSortSpecs()
		If Len(*FSort) = 0 OrElse FViewCount < 2 OrElse FColCount = 0 Then Exit Sub
		'parse "ColA DESC, ColB" (column names resolved by FieldIndex)
		Dim As WString Ptr pSpec
		WLet(pSpec, *FSort)
		Dim nLen As Long = Len(*pSpec)
		Dim nPos As Long = 1
		Dim sNames(31) As WString Ptr
		Dim bDescs(31) As Boolean
		Dim nSpecs As Long = 0
		While nPos <= nLen AndAlso nSpecs < 32
			'skip separators and spaces
			While nPos <= nLen
				Dim sCh As String = Mid(*pSpec, nPos, 1)
				If sCh = "," OrElse sCh = " " OrElse sCh = Chr(9) Then
					nPos += 1
				Else
					Exit While
				End If
			Wend
			If nPos > nLen Then Exit While
			'read the column name (up to a space or comma)
			Dim As WString Ptr pName
			While nPos <= nLen
				Dim sCh As String = Mid(*pSpec, nPos, 1)
				If sCh = "," OrElse sCh = " " OrElse sCh = Chr(9) Then Exit While
				WAdd(pName, sCh)
				nPos += 1
			Wend
			'optional ASC / DESC
			Dim bDesc As Boolean = False
			While nPos <= nLen
				Dim sCh As String = Mid(*pSpec, nPos, 1)
				If sCh = " " OrElse sCh = Chr(9) Then
					nPos += 1
				Else
					Exit While
				End If
			Wend
			If nPos <= nLen Then
				Dim sWord As String = UCase(ToUtf8(Mid(*pSpec, nPos, 4)))
				If LeftOf(sWord, 4) = "DESC" Then
					bDesc = True
					nPos += 4
				ElseIf LeftOf(sWord, 3) = "ASC" Then
					nPos += 3
				End If
			End If
			If Len(*pName) > 0 Then
				sNames(nSpecs) = pName
				bDescs(nSpecs) = bDesc
				nSpecs += 1
			Else
				WDeAllocate(pName)
			End If
		Wend
		WDeAllocate(pSpec)
		'resolve to column indexes
		FSortCols = CAllocate(nSpecs * SizeOf(Long))
		FSortDesc = CAllocate(nSpecs)
		For nSpec As Long = 0 To nSpecs - 1
			Dim colIdx As Long = FieldIndex(*sNames(nSpec))
			WDeAllocate(sNames(nSpec))
			If colIdx >= 0 Then
				FSortCols[FSortCount] = colIdx
				FSortDesc[FSortCount] = IIf(bDescs(nSpec), 1, 0)
				FSortCount += 1
			End If
		Next
		If FSortCount = 0 Then Exit Sub
		'stable merge sort of the view
		Dim pTmp As Long Ptr = CAllocate(FViewCount * SizeOf(Long))
		MergeSortRange(FViewRows, pTmp, 0, FViewCount - 1)
		Deallocate(pTmp)
	End Sub

	Private Sub RecordSet.MergeSortRange(pArr As Long Ptr, pTmp As Long Ptr, nLo As Long, nHi As Long)
		If nHi - nLo < 1 Then Exit Sub
		Dim nMid As Long = (nLo + nHi) \ 2
		MergeSortRange(pArr, pTmp, nLo, nMid)
		MergeSortRange(pArr, pTmp, nMid + 1, nHi)
		Dim nLeft As Long = nLo
		Dim nRight As Long = nMid + 1
		Dim nOut As Long = nLo
		While nLeft <= nMid AndAlso nRight <= nHi
			If ViewCompare(pArr[nLeft], pArr[nRight]) <= 0 Then
				pTmp[nOut] = pArr[nLeft]
				nLeft += 1
			Else
				pTmp[nOut] = pArr[nRight]
				nRight += 1
			End If
			nOut += 1
		Wend
		While nLeft <= nMid
			pTmp[nOut] = pArr[nLeft]
			nLeft += 1
			nOut += 1
		Wend
		While nRight <= nHi
			pTmp[nOut] = pArr[nRight]
			nRight += 1
			nOut += 1
		Wend
		For nIdx As Long = nLo To nHi
			pArr[nIdx] = pTmp[nIdx]
		Next
	End Sub

	Private Function RecordSet.ViewCompare(cacheRowA As Long, cacheRowB As Long) As Long
		For nKey As Long = 0 To FSortCount - 1
			Dim colIdx As Long = FSortCols[nKey]
			Dim nRes As Long = 0
			Dim bNullA As Boolean = CellIsNull(cacheRowA, colIdx)
			Dim bNullB As Boolean = CellIsNull(cacheRowB, colIdx)
			If bNullA AndAlso bNullB Then
				nRes = 0
			ElseIf bNullA OrElse bNullB Then
				nRes = IIf(bNullA, -1, 1) 'NULL sorts first (MySQL convention)
			Else
				Dim nType As Long = FColTypes[colIdx]
				Dim bNumericCol As Boolean = (nType = DbFieldInteger) OrElse (nType = DbFieldFloat) OrElse (nType = DbFieldBool)
				Dim bNumericBoth As Boolean = CellLooksNumeric(cacheRowA, colIdx) AndAlso CellLooksNumeric(cacheRowB, colIdx)
				If bNumericCol OrElse bNumericBoth Then
					Dim nA As Double = Val(FCells[cacheRowA * FColCount + colIdx])
					Dim nB As Double = Val(FCells[cacheRowB * FColCount + colIdx])
					If nA < nB Then
						nRes = -1
					ElseIf nA > nB Then
						nRes = 1
					Else
						nRes = 0
					End If
				Else
					'UTF-8 byte compare preserves code point order
					Dim sA As String = FCells[cacheRowA * FColCount + colIdx]
					Dim sB As String = FCells[cacheRowB * FColCount + colIdx]
					If sA < sB Then
						nRes = -1
					ElseIf sA > sB Then
						nRes = 1
					Else
						nRes = 0
					End If
				End If
			End If
			If nRes <> 0 Then
				If FSortDesc[nKey] Then Return -nRes
				Return nRes
			End If
		Next
		Return 0
	End Function

	Private Function RecordSet.ViewIndexOf(cacheRowIdx As Long) As Long
		For nView As Long = 0 To FViewCount - 1
			If FViewRows[nView] = cacheRowIdx Then Return nView
		Next
		Return -1
	End Function

	'===========================================================================
	' Criteria evaluator (FindFirst / Filter)
	'===========================================================================
	Private Sub RecordSet.ClearTokens()
		For nIdx As Long = 0 To FTokCount - 1
			WDeAllocate(FTokTexts[nIdx])
		Next
		If FTokKinds Then Deallocate(FTokKinds)
		If FTokTexts Then Deallocate(FTokTexts)
		If FTokNums Then Deallocate(FTokNums)
		If FTokOpCodes Then Deallocate(FTokOpCodes)
		FTokKinds = 0
		FTokTexts = 0
		FTokNums = 0
		FTokOpCodes = 0
		FTokCount = 0
		FTokPos = 0
	End Sub

	Private Function RecordSet.BuildTokens(ByRef criteria As WString) As Boolean
		ClearTokens()
		Dim nLen As Long = Len(criteria)
		Dim nPos As Long = 1
		Dim tkKind(63) As Long
		Dim tkOpCode(63) As Long
		Dim tkNum(63) As Double
		Dim As WString Ptr tkText(63)
		Dim nCount As Long = 0
		Dim bFailed As Boolean = False

		While nPos <= nLen AndAlso bFailed = False
			Dim sCh As String = Mid(criteria, nPos, 1)
			Select Case sCh
			Case " ", Chr(9), Chr(13), Chr(10)
				nPos += 1
			Case "("
				tkKind(nCount) = DbTokLParen
				tkText(nCount) = 0
				nCount += 1
				nPos += 1
			Case ")"
				tkKind(nCount) = DbTokRParen
				tkText(nCount) = 0
				nCount += 1
				nPos += 1
			Case "'"
				'string literal with '' escapes
				Dim As WString Ptr pText
				nPos += 1
				While nPos <= nLen
					Dim sInner As String = Mid(criteria, nPos, 1)
					If sInner = "'" Then
						If nPos < nLen AndAlso Mid(criteria, nPos + 1, 1) = "'" Then
							WAdd(pText, "'")
							nPos += 2
						Else
							nPos += 1
							Exit While
						End If
					Else
						WAdd(pText, sInner)
						nPos += 1
					End If
				Wend
				tkKind(nCount) = DbTokString
				tkText(nCount) = pText
				nCount += 1
			Case "0" To "9"
				'number literal
				Dim nStart As Long = nPos
				While nPos <= nLen
					Dim sDigit As String = Mid(criteria, nPos, 1)
					If (sDigit >= "0" AndAlso sDigit <= "9") OrElse sDigit = "." Then
						nPos += 1
					ElseIf (sDigit = "e" OrElse sDigit = "E") AndAlso nPos + 1 <= nLen AndAlso _
						(Mid(criteria, nPos + 1, 1) >= "0" AndAlso Mid(criteria, nPos + 1, 1) <= "9" OrElse _
						Mid(criteria, nPos + 1, 1) = "-" OrElse Mid(criteria, nPos + 1, 1) = "+") Then
						nPos += 2
					Else
						Exit While
					End If
				Wend
				tkKind(nCount) = DbTokNumber
				tkNum(nCount) = Val(Mid(criteria, nStart, nPos - nStart))
				tkText(nCount) = 0
				nCount += 1
			Case "="
				tkKind(nCount) = DbTokOp
				tkOpCode(nCount) = DbOpEq
				tkText(nCount) = 0
				nCount += 1
				nPos += 1
			Case "<"
				If Mid(criteria, nPos + 1, 1) = ">" Then
					tkKind(nCount) = DbTokOp : tkOpCode(nCount) = DbOpNe
					nPos += 2
				ElseIf Mid(criteria, nPos + 1, 1) = "=" Then
					tkKind(nCount) = DbTokOp : tkOpCode(nCount) = DbOpLe
					nPos += 2
				Else
					tkKind(nCount) = DbTokOp : tkOpCode(nCount) = DbOpLt
					nPos += 1
				End If
				tkText(nCount) = 0
				nCount += 1
			Case ">"
				If Mid(criteria, nPos + 1, 1) = "=" Then
					tkKind(nCount) = DbTokOp : tkOpCode(nCount) = DbOpGe
					nPos += 2
				Else
					tkKind(nCount) = DbTokOp : tkOpCode(nCount) = DbOpGt
					nPos += 1
				End If
				tkText(nCount) = 0
				nCount += 1
			Case "!"
				If Mid(criteria, nPos + 1, 1) = "=" Then
					tkKind(nCount) = DbTokOp : tkOpCode(nCount) = DbOpNe
					tkText(nCount) = 0
					nCount += 1
					nPos += 2
				Else
					SetError(-1, "unexpected '!' in criteria")
					bFailed = True
				End If
			Case Chr(34), "`"
				'quoted identifier
				Dim sEnd As String = sCh
				Dim As WString Ptr pIdent
				nPos += 1
				While nPos <= nLen
					Dim sInner As String = Mid(criteria, nPos, 1)
					If sInner = sEnd Then
						If sEnd = Chr(34) AndAlso nPos < nLen AndAlso Mid(criteria, nPos + 1, 1) = Chr(34) Then
							WAdd(pIdent, Chr(34))
							nPos += 2
						Else
							nPos += 1
							Exit While
						End If
					Else
						WAdd(pIdent, sInner)
						nPos += 1
					End If
				Wend
				tkKind(nCount) = DbTokIdent
				tkText(nCount) = pIdent
				nCount += 1
			Case "["
				'bracket identifier
				Dim As WString Ptr pIdent2
				nPos += 1
				While nPos <= nLen
					Dim sInner As String = Mid(criteria, nPos, 1)
					If sInner = "]" Then
						nPos += 1
						Exit While
					End If
					WAdd(pIdent2, sInner)
					nPos += 1
				Wend
				tkKind(nCount) = DbTokIdent
				tkText(nCount) = pIdent2
				nCount += 1
			Case Else
				If (sCh >= "a" AndAlso sCh <= "z") OrElse (sCh >= "A" AndAlso sCh <= "Z") OrElse sCh = "_" Then
					'identifier or keyword
					Dim As WString Ptr pWord
					While nPos <= nLen
						Dim sInner As String = Mid(criteria, nPos, 1)
						If (sInner >= "a" AndAlso sInner <= "z") OrElse (sInner >= "A" AndAlso sInner <= "Z") OrElse _
							(sInner >= "0" AndAlso sInner <= "9") OrElse sInner = "_" Then
							WAdd(pWord, sInner)
							nPos += 1
						Else
							Exit While
						End If
					Wend
					Dim sUpper As String = UCase(ToUtf8(*pWord))
					Select Case sUpper
					Case "AND"
						tkKind(nCount) = DbTokAnd
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "OR"
						tkKind(nCount) = DbTokOr
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "NOT"
						tkKind(nCount) = DbTokNot
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "LIKE"
						tkKind(nCount) = DbTokLike
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "IS"
						tkKind(nCount) = DbTokIs
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "NULL"
						tkKind(nCount) = DbTokNull
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "TRUE"
						tkKind(nCount) = DbTokTrue
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case "FALSE"
						tkKind(nCount) = DbTokFalse
						WDeAllocate(pWord)
						tkText(nCount) = 0
					Case Else
						tkKind(nCount) = DbTokIdent
						tkText(nCount) = pWord
					End Select
					nCount += 1
				Else
					SetError(-1, "unexpected character in criteria: " & sCh)
					bFailed = True
				End If
			End Select
			If nCount > 60 Then
				SetError(-1, "criteria too complex")
				bFailed = True
			End If
		Wend

		If bFailed Then
			For nIdx As Long = 0 To nCount - 1
				WDeAllocate(tkText(nIdx))
			Next
			Return False
		End If
		'copy into member blocks
		FTokCount = nCount
		FTokKinds = CAllocate((nCount + 1) * SizeOf(Long))
		FTokOpCodes = CAllocate((nCount + 1) * SizeOf(Long))
		FTokNums = CAllocate((nCount + 1) * SizeOf(Double))
		FTokTexts = CAllocate((nCount + 1) * SizeOf(WString Ptr))
		For nIdx As Long = 0 To nCount - 1
			FTokKinds[nIdx] = tkKind(nIdx)
			FTokOpCodes[nIdx] = tkOpCode(nIdx)
			FTokNums[nIdx] = tkNum(nIdx)
			FTokTexts[nIdx] = tkText(nIdx)
		Next
		Return True
	End Function

	Private Function RecordSet.EvalTokens(cacheRowIdx As Long) As Boolean
		FTokPos = 0
		Return EvalOr(cacheRowIdx)
	End Function

	Private Function RecordSet.EvalOr(cacheRowIdx As Long) As Boolean
		Dim bRes As Boolean = EvalAnd(cacheRowIdx)
		While FTokPos < FTokCount AndAlso FTokKinds[FTokPos] = DbTokOr
			FTokPos += 1
			bRes = EvalAnd(cacheRowIdx) Or bRes
		Wend
		Return bRes
	End Function

	Private Function RecordSet.EvalAnd(cacheRowIdx As Long) As Boolean
		Dim bRes As Boolean = EvalNot(cacheRowIdx)
		While FTokPos < FTokCount AndAlso FTokKinds[FTokPos] = DbTokAnd
			FTokPos += 1
			bRes = EvalNot(cacheRowIdx) And bRes
		Wend
		Return bRes
	End Function

	Private Function RecordSet.EvalNot(cacheRowIdx As Long) As Boolean
		If FTokPos < FTokCount AndAlso FTokKinds[FTokPos] = DbTokNot Then
			FTokPos += 1
			Return Not EvalNot(cacheRowIdx)
		End If
		Return EvalPrimary(cacheRowIdx)
	End Function

	Private Function RecordSet.EvalPrimary(cacheRowIdx As Long) As Boolean
		If FTokPos >= FTokCount Then Return False
		If FTokKinds[FTokPos] = DbTokLParen Then
			FTokPos += 1
			Dim bRes As Boolean = EvalOr(cacheRowIdx)
			If FTokPos < FTokCount AndAlso FTokKinds[FTokPos] = DbTokRParen Then FTokPos += 1
			Return bRes
		End If
		'left operand
		EvalOperand(cacheRowIdx)
		If FTokPos >= FTokCount Then
			'bare operand: TRUE / non-null non-empty cell
			If FEvalKind = 2 Then Return FEvalNum <> 0
			If FEvalKind = 3 Then Return False
			Return Len(*FEvalCellText) > 0
		End If
		Select Case FTokKinds[FTokPos]
		Case DbTokOp
			Dim opCode As Long = FTokOpCodes[FTokPos]
			FTokPos += 1
			'the left operand must be a column reference
			If FEvalWasIdent = False Then Return False
			Dim colIdx As Long = FEvalColIdx
			'the right operand
			EvalOperand(cacheRowIdx)
			Return CompareCellWithOperand(cacheRowIdx, colIdx, opCode)
		Case DbTokLike
			FTokPos += 1
			If FEvalWasIdent = False Then Return False
			Dim colIdx As Long = FEvalColIdx
			EvalOperand(cacheRowIdx)
			If CellIsNull(cacheRowIdx, colIdx) Then Return False
			Return MatchLike(CellText(cacheRowIdx, colIdx), *FEvalCellText)
		Case DbTokIs
			FTokPos += 1
			If FEvalWasIdent = False Then Return False
			Dim colIdx As Long = FEvalColIdx
			Dim bNegate As Boolean = False
			If FTokPos < FTokCount AndAlso FTokKinds[FTokPos] = DbTokNot Then
				bNegate = True
				FTokPos += 1
			End If
			If FTokPos < FTokCount AndAlso FTokKinds[FTokPos] = DbTokNull Then
				FTokPos += 1
				Dim bIsNull As Boolean = CellIsNull(cacheRowIdx, colIdx)
				Return IIf(bNegate, Not bIsNull, bIsNull)
			End If
			Return False
		Case Else
			'unexpected token: fail this comparison without aborting the scan
			Return False
		End Select
	End Function

	Private Sub RecordSet.EvalOperand(cacheRowIdx As Long)
		FEvalWasIdent = False
		FEvalColIdx = -1
		FEvalIsNullFlag = False
		If FTokPos >= FTokCount Then
			FEvalKind = 3
			Exit Sub
		End If
		Select Case FTokKinds[FTokPos]
		Case DbTokIdent
			Dim colIdx As Long = FieldIndex(*FTokTexts[FTokPos])
			If colIdx < 0 Then
				'unknown identifier: compare as its own literal text
				FEvalKind = 1
				WLet(FEvalCellText, *FTokTexts[FTokPos])
			Else
				FEvalWasIdent = True
				FEvalColIdx = colIdx
				If CellIsNull(cacheRowIdx, colIdx) Then
					FEvalKind = 3
					FEvalIsNullFlag = True
				Else
					FEvalKind = 1
					WLet(FEvalCellText, CellText(cacheRowIdx, colIdx))
				End If
			End If
		Case DbTokString
			FEvalKind = 1
			WLet(FEvalCellText, *FTokTexts[FTokPos])
		Case DbTokNumber
			FEvalKind = 2
			FEvalNum = FTokNums[FTokPos]
		Case DbTokTrue
			FEvalKind = 2
			FEvalNum = 1
		Case DbTokFalse
			FEvalKind = 2
			FEvalNum = 0
		Case DbTokNull
			FEvalKind = 3
			FEvalIsNullFlag = True
		Case Else
			FEvalKind = 3
		End Select
		FTokPos += 1
	End Sub

	Private Function RecordSet.CompareCellWithOperand(cacheRowIdx As Long, colIdx As Long, opCode As Long) As Boolean
		If CellIsNull(cacheRowIdx, colIdx) Then Return False 'NULL never compares
		Dim nType As Long = FColTypes[colIdx]
		Dim bNumeric As Boolean = False
		If FEvalKind = 2 Then
			If nType = DbFieldInteger OrElse nType = DbFieldFloat OrElse nType = DbFieldBool Then
				bNumeric = True
			Else
				bNumeric = CellLooksNumeric(cacheRowIdx, colIdx)
			End If
		End If
		If bNumeric Then
			Dim nLeft As Double = Val(FCells[cacheRowIdx * FColCount + colIdx])
			Dim nRight As Double = FEvalNum
			Select Case opCode
			Case DbOpEq : Return nLeft = nRight
			Case DbOpNe : Return nLeft <> nRight
			Case DbOpLt : Return nLeft < nRight
			Case DbOpGt : Return nLeft > nRight
			Case DbOpLe : Return nLeft <= nRight
			Case DbOpGe : Return nLeft >= nRight
			End Select
			Return False
		End If
		'text compare (cell text vs literal text)
		Dim As WString Ptr pLeft = FromUtf8(StrPtr(FCells[cacheRowIdx * FColCount + colIdx]))
		Dim nCmp As Long = 0
		If pLeft Then
			If *pLeft < *FEvalCellText Then
				nCmp = -1
			ElseIf *pLeft > *FEvalCellText Then
				nCmp = 1
			End If
			WDeAllocate(pLeft)
		End If
		Select Case opCode
		Case DbOpEq : Return nCmp = 0
		Case DbOpNe : Return nCmp <> 0
		Case DbOpLt : Return nCmp < 0
		Case DbOpGt : Return nCmp > 0
		Case DbOpLe : Return nCmp <= 0
		Case DbOpGe : Return nCmp >= 0
		End Select
		Return False
	End Function

	Private Function RecordSet.MatchLike(ByRef sText As WString, ByRef sPattern As WString) As Boolean
		Return MatchLikeAt(sText, 1, sPattern, 1)
	End Function

	Private Function RecordSet.MatchLikeAt(ByRef sText As WString, nTextPos As Long, ByRef sPattern As WString, nPatPos As Long) As Boolean
		'% and * = any run, _ and ? = one character (SQL and DAO wildcards)
		While nPatPos <= Len(sPattern)
			Dim sCh As String = Mid(sPattern, nPatPos, 1)
			Select Case sCh
			Case "%", "*"
				'skip doubled wildcards
				While nPatPos < Len(sPattern)
					Dim sNext As String = Mid(sPattern, nPatPos + 1, 1)
					If sNext = "%" OrElse sNext = "*" Then
						nPatPos += 1
					Else
						Exit While
					End If
				Wend
				If nPatPos = Len(sPattern) Then Return True 'trailing wildcard
				For nTry As Long = nTextPos To Len(sText)
					If MatchLikeAt(sText, nTry, sPattern, nPatPos + 1) Then Return True
				Next
				Return False
			Case "_", "?"
				If nTextPos > Len(sText) Then Return False
				nTextPos += 1
				nPatPos += 1
			Case Else
				If nTextPos > Len(sText) Then Return False
				If Mid(sText, nTextPos, 1) <> sCh Then Return False
				nTextPos += 1
				nPatPos += 1
			End Select
		Wend
		Return nTextPos = Len(sText) + 1
	End Function

	'===========================================================================
	' Table / key detection
	'===========================================================================
	Private Function RecordSet.ParseTableName() As Boolean
		If Len(*FTableName) > 0 Then Return True
		If Len(*FSource) = 0 Then Return False
		'find the FROM keyword outside single-quoted strings (word start aware)
		Dim nLen As Long = Len(*FSource)
		Dim bInQuote As Boolean = False
		Dim posFrom As Long = 0
		Dim nPos As Long = 1
		While nPos <= nLen
			Dim sCh As String = Mid(*FSource, nPos, 1)
			If bInQuote Then
				If sCh = "'" Then
					If nPos < nLen AndAlso Mid(*FSource, nPos + 1, 1) = "'" Then
						nPos += 1
					Else
						bInQuote = False
					End If
				End If
			ElseIf sCh = "'" Then
				bInQuote = True
			Else
				Dim bWordStart As Boolean = (nPos = 1)
				If nPos > 1 Then
					Dim sPrev As String = Mid(*FSource, nPos - 1, 1)
					If sPrev = " " OrElse sPrev = Chr(9) OrElse sPrev = Chr(13) OrElse sPrev = Chr(10) OrElse sPrev = "(" Then bWordStart = True
				End If
				If bWordStart AndAlso UCase(Mid(*FSource, nPos, 4)) = "FROM" Then
					Dim sAfter As String = ""
					If nPos + 4 <= nLen Then sAfter = Mid(*FSource, nPos + 4, 1)
					If nPos + 4 > nLen OrElse sAfter = " " OrElse sAfter = Chr(9) OrElse sAfter = Chr(13) OrElse sAfter = Chr(10) Then
						posFrom = nPos
						Exit While
					End If
				End If
			End If
			nPos += 1
		Wend
		If posFrom = 0 Then Return False
		'identifier after FROM (skip spaces; handle quoting and db.table)
		nPos = posFrom + 4
		While nPos <= nLen
			Dim sCh As String = Mid(*FSource, nPos, 1)
			If sCh = " " OrElse sCh = Chr(9) OrElse sCh = Chr(13) OrElse sCh = Chr(10) Then
				nPos += 1
			Else
				Exit While
			End If
		Wend
		If nPos > nLen Then Return False
		Dim sCh2 As String = Mid(*FSource, nPos, 1)
		If sCh2 = "(" Then Return False 'subquery: not updatable
		Dim As WString Ptr pName
		Dim sEndQuote As String = ""
		If sCh2 = Chr(34) OrElse sCh2 = "`" OrElse sCh2 = "[" Then
			sEndQuote = IIf(sCh2 = "[", "]", sCh2)
			nPos += 1
		End If
		While nPos <= nLen
			Dim sInner As String = Mid(*FSource, nPos, 1)
			If Len(sEndQuote) > 0 Then
				If sInner = sEndQuote Then Exit While
				WAdd(pName, sInner)
			ElseIf sInner = " " OrElse sInner = "," OrElse sInner = ";" OrElse sInner = Chr(13) OrElse sInner = Chr(10) OrElse sInner = Chr(9) Then
				Exit While
			Else
				WAdd(pName, sInner)
			End If
			nPos += 1
		Wend
		If pName = 0 OrElse Len(*pName) = 0 Then
			WDeAllocate(pName)
			Return False
		End If
		'schema prefix: keep the last dot part
		Dim posDot As Long = InStrRev(*pName, ".")
		If posDot > 0 Then
			Dim As WString Ptr pTail
			WLet(pTail, Mid(*pName, posDot + 1))
			WDeAllocate(pName)
			pName = pTail
		End If
		WLet(FTableName, *pName)
		WDeAllocate(pName)
		Return True
	End Function

	Private Function RecordSet.LoadKeyInfo() As Boolean
		FKeyCount = 0
		FUseAllColsKey = False
		If FKeyCols Then
			Deallocate(FKeyCols)
			FKeyCols = 0
		End If
		If FConn = 0 OrElse Len(*FTableName) = 0 OrElse FColCount = 0 Then
			FUpdatable = False
			Return False
		End If
		Dim bOK As Boolean = False
		Select Case FConn->DbType
		Case DbSqlite
			bOK = FConn->CursorOpen("PRAGMA table_info(" & FConn->QuoteIdent(*FTableName) & ")")
		Case DbMySql
			bOK = FConn->CursorOpen("SHOW COLUMNS FROM " & FConn->QuoteIdent(*FTableName))
		End Select
		If Not bOK Then
			FUpdatable = False
			Return False
		End If
		Dim pKeys(31) As Long
		Dim nKeys As Long = 0
		While FConn->CursorNext()
			'PRAGMA table_info: name is column 1 (cid is column 0); SHOW COLUMNS: Field is column 0
			Dim sName As String = FConn->CursorCellUtf8(IIf(FConn->DbType = DbSqlite, 1, 0))
			Dim colIdx As Long = FindColByUtf8(sName)
			If FConn->DbType = DbSqlite Then
				'cid, name, type, notnull, dflt_value, pk
				Dim sDecl As String = FConn->CursorCellUtf8(2)
				Dim bNotNull As Boolean = FConn->CursorCellInt(3) <> 0
				Dim nPk As Long = CLng(FConn->CursorCellInt(5))
				If colIdx >= 0 Then
					Dim As WString Ptr pDecl = FromUtf8(StrPtr(sDecl))
					If pDecl Then
						WDeAllocate(FColDeclTypes[colIdx])
						FColDeclTypes[colIdx] = pDecl
					End If
					FColTypes[colIdx] = DeclTypeKind(sDecl)
					FColNullable[colIdx] = IIf(bNotNull OrElse nPk > 0, 0, 1)
				End If
				If nPk > 0 AndAlso nKeys < 32 Then
					pKeys(nKeys) = colIdx
					nKeys += 1
				End If
			Else
				'Field, Type, Null, Key, Default, Extra
				Dim sDecl As String = FConn->CursorCellUtf8(1)
				Dim sNull As String = FConn->CursorCellUtf8(2)
				Dim sKey As String = FConn->CursorCellUtf8(3)
				If colIdx >= 0 Then
					Dim As WString Ptr pDecl = FromUtf8(StrPtr(sDecl))
					If pDecl Then
						WDeAllocate(FColDeclTypes[colIdx])
						FColDeclTypes[colIdx] = pDecl
					End If
					FColTypes[colIdx] = DeclTypeKind(sDecl)
					FColNullable[colIdx] = IIf(UCase(sNull) = "YES", 1, 0)
				End If
				If UCase(sKey) = "PRI" AndAlso nKeys < 32 Then
					pKeys(nKeys) = colIdx
					nKeys += 1
				End If
			End If
		Wend
		FConn->CursorClose()
		If nKeys = 0 Then
			'no primary key: WHERE on all columns (works, may match duplicates)
			FUseAllColsKey = True
		Else
			FKeyCols = CAllocate(nKeys * SizeOf(Long))
			For nIdx As Long = 0 To nKeys - 1
				FKeyCols[nIdx] = pKeys(nIdx)
			Next
			FKeyCount = nKeys
		End If
		FUpdatable = True
		Return True
	End Function

	Private Function RecordSet.KeyWhereUtf8(cacheRowIdx As Long) As String
		Dim sWhere As String = ""
		Dim nFirstCol As Long = 0
		Dim nLastCol As Long = FColCount - 1
		If FUseAllColsKey = False AndAlso FKeyCount > 0 Then
			nLastCol = FKeyCount - 1
		End If
		For nKey As Long = nFirstCol To nLastCol
			Dim colIdx As Long = nKey
			If FUseAllColsKey = False Then colIdx = FKeyCols[nKey]
			If Len(sWhere) > 0 Then sWhere &= " AND "
			Dim sIdent As String = FConn->QuoteIdent(*FColNames[colIdx])
			If CellIsNull(cacheRowIdx, colIdx) Then
				sWhere &= sIdent & " IS NULL"
			Else
				sWhere &= sIdent & "=" & FConn->QuoteSql(CellText(cacheRowIdx, colIdx))
			End If
		Next
		Return sWhere
	End Function

	'===========================================================================
	' Open / Close / navigation
	'===========================================================================
	Private Function RecordSet.Open(maxRows As Long = 0) As Boolean
		Close()
		FMaxRows = maxRows
		FTruncated = False
		If FConn = 0 Then
			SetError(-1, "ActiveConnection is not set")
			Return False
		End If
		If Not FConn->Connected Then
			SetError(-1, "the connection is not open")
			Return False
		End If
		If Len(*FSource) = 0 Then
			SetError(-1, "Source is empty")
			Return False
		End If
		If Not FConn->CursorOpen(*FSource) Then
			SetError(FConn->ErrCode, FConn->ErrMsg)
			Return False
		End If
		If Not FillCacheFromCursor() Then
			SetError(FConn->ErrCode, FConn->ErrMsg)
			Return False
		End If
		If Len(*FTableName) = 0 Then ParseTableName()
		If Len(*FTableName) > 0 Then LoadKeyInfo()
		RebuildView()
		FRowIdx = -1
		Return True
	End Function

	Private Sub RecordSet.Close()
		ClearEditState()
		ClearCache()
	End Sub

	Private Function RecordSet.Refresh(maxRows As Long = 0) As Boolean
		FMaxRows = maxRows
		FTruncated = False
		If FStmtSql Then
			Return ExecuteQueryPrepared()
		End If
		Return Open(maxRows)
	End Function

	Private Sub RecordSet.MoveFirst()
		FRowIdx = 0
	End Sub

	Private Sub RecordSet.MoveNext()
		FRowIdx += 1
		If FRowIdx > FViewCount Then FRowIdx = FViewCount
	End Sub

	Private Sub RecordSet.MovePrevious()
		FRowIdx -= 1
		If FRowIdx < -1 Then FRowIdx = -1
	End Sub

	Private Sub RecordSet.MoveLast()
		FRowIdx = FViewCount - 1
	End Sub

	Private Sub RecordSet.Move(rowOffset As Long)
		FRowIdx += rowOffset
		If FRowIdx > FViewCount Then FRowIdx = FViewCount
		If FRowIdx < -1 Then FRowIdx = -1
	End Sub

	Private Function RecordSet.FindFirst(ByRef criteria As WString) As Boolean
		If Not BuildTokens(criteria) Then Return False
		For nView As Long = 0 To FViewCount - 1
			If EvalTokens(FViewRows[nView]) Then
				FRowIdx = nView
				Return True
			End If
		Next
		Return False
	End Function

	Private Function RecordSet.FindNext() As Boolean
		For nView As Long = FRowIdx + 1 To FViewCount - 1
			If EvalTokens(FViewRows[nView]) Then
				FRowIdx = nView
				Return True
			End If
		Next
		Return False
	End Function

	Private Function RecordSet.FindLast(ByRef criteria As WString) As Boolean
		If Not BuildTokens(criteria) Then Return False
		For nView As Long = FViewCount - 1 To 0 Step -1
			If EvalTokens(FViewRows[nView]) Then
				FRowIdx = nView
				Return True
			End If
		Next
		Return False
	End Function

	'===========================================================================
	' Field access
	'===========================================================================
	Private Function RecordSet.FieldIndex(ByRef sFieldName As WString) As Long
		For colIdx As Long = 0 To FColCount - 1
			If LCase(*FColNames[colIdx]) = LCase(sFieldName) Then Return colIdx
		Next
		Return -1
	End Function

	Private Function RecordSet.FieldName(colIdx As Long) ByRef As WString
		If colIdx < 0 OrElse colIdx >= FColCount Then
			WLet(FTempName, "")
			Return *FTempName
		End If
		Return *FColNames[colIdx]
	End Function

	Private Function RecordSet.FieldDeclaredType(colIdx As Long) ByRef As WString
		If colIdx < 0 OrElse colIdx >= FColCount Then
			WLet(FTempDecl, "")
			Return *FTempDecl
		End If
		Return *FColDeclTypes[colIdx]
	End Function

	Private Function RecordSet.FieldType(colIdx As Long) As Long
		If colIdx < 0 OrElse colIdx >= FColCount Then Return DbFieldUnknown
		Return FColTypes[colIdx]
	End Function

	Private Function RecordSet.FieldNullable(colIdx As Long) As Boolean
		If colIdx < 0 OrElse colIdx >= FColCount Then Return True
		Return FColNullable[colIdx] <> 0
	End Function

	Private Function RecordSet.CurrentRowIdx() As Long
		'resolves the current view position to a cache row (-1 = no current row)
		If FRowIdx < 0 OrElse FRowIdx >= FViewCount Then Return -1
		Return FViewRows[FRowIdx]
	End Function

	Private Function RecordSet.FieldValue(colIdx As Long) ByRef As WString
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 OrElse colIdx < 0 OrElse colIdx >= FColCount Then
			SetError(-1, "no current row")
			WLet(FTempValue, "")
			Return *FTempValue
		End If
		Return CellText(rowIdx, colIdx)
	End Function

	Private Function RecordSet.FieldValue(ByRef sFieldName As WString) ByRef As WString
		Dim colIdx As Long = FieldIndex(sFieldName)
		If colIdx < 0 Then
			SetError(-1, "unknown field: " & sFieldName)
			WLet(FTempValue, "")
			Return *FTempValue
		End If
		Return FieldValue(colIdx)
	End Function

	Private Function RecordSet.FieldValueAsInteger(colIdx As Long) As LongInt
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 OrElse colIdx < 0 OrElse colIdx >= FColCount Then Return 0
		Return ValLng(FCells[rowIdx * FColCount + colIdx])
	End Function

	Private Function RecordSet.FieldValueAsDouble(colIdx As Long) As Double
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 OrElse colIdx < 0 OrElse colIdx >= FColCount Then Return 0
		Return Val(FCells[rowIdx * FColCount + colIdx])
	End Function

	Private Function RecordSet.IsFieldNull(colIdx As Long) As Boolean
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 OrElse colIdx < 0 OrElse colIdx >= FColCount Then Return True
		Return CellIsNull(rowIdx, colIdx)
	End Function

	Private Function RecordSet.IsFieldNull(ByRef sFieldName As WString) As Boolean
		Dim colIdx As Long = FieldIndex(sFieldName)
		If colIdx < 0 Then Return True
		Return IsFieldNull(colIdx)
	End Function

	Private Function RecordSet.FieldBlob(colIdx As Long, pBuf As Any Ptr, bufSize As Long) As Long
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 OrElse colIdx < 0 OrElse colIdx >= FColCount Then Return 0
		Dim sBytes As String = FCells[rowIdx * FColCount + colIdx]
		Dim nLen As Long = Len(sBytes)
		If pBuf <> 0 AndAlso nLen > 0 Then
			Dim nCopy As Long = nLen
			If nCopy > bufSize Then nCopy = bufSize
			memcpy(pBuf, StrPtr(sBytes), nCopy)
		End If
		Return nLen
	End Function

	'===========================================================================
	' DAO edit lifecycle
	'===========================================================================
	Private Sub RecordSet.ClearEditState()
		If FEditValues Then
			For colIdx As Long = 0 To FColCount - 1
				WDeAllocate(FEditValues[colIdx])
			Next
			Deallocate(FEditValues)
			FEditValues = 0
		End If
		If FEditNulls Then
			Deallocate(FEditNulls)
			FEditNulls = 0
		End If
		If FEditBlobs Then
			For colIdx As Long = 0 To FColCount - 1
				FEditBlobs[colIdx] = ""
			Next
			Deallocate(FEditBlobs)
			FEditBlobs = 0
		End If
		If FEditBlobFlags Then
			Deallocate(FEditBlobFlags)
			FEditBlobFlags = 0
		End If
		FEditMode = 0
	End Sub

	Private Sub RecordSet.AllocPending()
		ClearEditState()
		If FColCount <= 0 Then Exit Sub
		FEditValues = CAllocate(FColCount * SizeOf(WString Ptr))
		FEditNulls = CAllocate(FColCount)
		FEditBlobs = CAllocate(FColCount * SizeOf(String))
		FEditBlobFlags = CAllocate(FColCount)
		For colIdx As Long = 0 To FColCount - 1
			FEditNulls[colIdx] = 1 'unset fields become NULL (DAO semantics)
		Next
	End Sub

	Private Sub RecordSet.AddNew()
		If Not FUpdatable Then
			SetError(-1, "recordset is not updatable")
			Exit Sub
		End If
		AllocPending()
		FEditMode = 1
	End Sub

	Private Sub RecordSet.Edit()
		If Not FUpdatable Then
			SetError(-1, "recordset is not updatable")
			Exit Sub
		End If
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 Then
			SetError(-1, "no current row to edit")
			Exit Sub
		End If
		AllocPending()
		For colIdx As Long = 0 To FColCount - 1
			Dim nCellIdx As Long = rowIdx * FColCount + colIdx
			If FNulls[nCellIdx] Then
				FEditNulls[colIdx] = 1
				WLet(FEditValues[colIdx], "")
			ElseIf FColTypes[colIdx] = DbFieldBlob Then
				'keep binary values as bytes
				FEditNulls[colIdx] = 0
				FEditBlobFlags[colIdx] = 1
				FEditBlobs[colIdx] = FCells[nCellIdx]
				WLet(FEditValues[colIdx], "")
			Else
				FEditNulls[colIdx] = 0
				WLet(FEditValues[colIdx], CellText(rowIdx, colIdx))
			End If
		Next
		FEditMode = 2
	End Sub

	Private Sub RecordSet.SetFieldValue(colIdx As Long, ByRef value As WString)
		If FEditMode = 0 Then
			SetError(-1, "call AddNew or Edit first")
			Exit Sub
		End If
		If colIdx < 0 OrElse colIdx >= FColCount Then
			SetError(-1, "field index out of range")
			Exit Sub
		End If
		WLet(FEditValues[colIdx], value)
		FEditNulls[colIdx] = 0
		FEditBlobFlags[colIdx] = 0
	End Sub

	Private Sub RecordSet.SetFieldValue(ByRef sFieldName As WString, ByRef value As WString)
		Dim colIdx As Long = FieldIndex(sFieldName)
		If colIdx < 0 Then
			SetError(-1, "unknown field: " & sFieldName)
			Exit Sub
		End If
		SetFieldValue(colIdx, value)
	End Sub

	Private Sub RecordSet.SetFieldNull(colIdx As Long)
		If FEditMode = 0 Then
			SetError(-1, "call AddNew or Edit first")
			Exit Sub
		End If
		If colIdx < 0 OrElse colIdx >= FColCount Then Exit Sub
		FEditNulls[colIdx] = 1
		FEditBlobFlags[colIdx] = 0
	End Sub

	Private Sub RecordSet.SetFieldNull(ByRef sFieldName As WString)
		Dim colIdx As Long = FieldIndex(sFieldName)
		If colIdx < 0 Then Exit Sub
		SetFieldNull(colIdx)
	End Sub

	Private Sub RecordSet.SetFieldBlob(colIdx As Long, pBytes As Any Ptr, nBytes As Long)
		If FEditMode = 0 Then
			SetError(-1, "call AddNew or Edit first")
			Exit Sub
		End If
		If colIdx < 0 OrElse colIdx >= FColCount Then Exit Sub
		If pBytes <> 0 AndAlso nBytes > 0 Then
			Dim sBytes As String = Space(nBytes)
			memcpy(StrPtr(sBytes), pBytes, nBytes)
			FEditBlobs[colIdx] = sBytes
		Else
			FEditBlobs[colIdx] = ""
		End If
		FEditBlobFlags[colIdx] = 1
		FEditNulls[colIdx] = 0
	End Sub

	Private Function RecordSet.ApplyPendingToCellUtf8(pendingColIdx As Long) As String
		If FEditNulls[pendingColIdx] Then Return "NULL"
		If FEditBlobFlags[pendingColIdx] Then
			Return FConn->BlobLiteral(StrPtr(FEditBlobs[pendingColIdx]), Len(FEditBlobs[pendingColIdx]))
		End If
		Return FConn->QuoteSql(*FEditValues[pendingColIdx])
	End Function

	Private Sub RecordSet.CopyRowFromPending(cacheRowIdx As Long)
		For colIdx As Long = 0 To FColCount - 1
			Dim nCellIdx As Long = cacheRowIdx * FColCount + colIdx
			If FEditNulls[colIdx] Then
				FCells[nCellIdx] = ""
				FNulls[nCellIdx] = 1
			ElseIf FEditBlobFlags[colIdx] Then
				FCells[nCellIdx] = FEditBlobs[colIdx]
				FNulls[nCellIdx] = 0
			Else
				FCells[nCellIdx] = ToUtf8(*FEditValues[colIdx])
				FNulls[nCellIdx] = 0
			End If
		Next
	End Sub

	Private Function RecordSet.Update() As Boolean
		If FEditMode = 0 Then
			SetError(-1, "no pending AddNew or Edit")
			Return False
		End If
		If FConn = 0 OrElse Not FConn->Connected Then
			SetError(-1, "the connection is not open")
			Return False
		End If
		Dim bOK As Boolean = False
		If FEditMode = 1 Then
			'INSERT of the pending row
			Dim sCols As String = "", sVals As String = ""
			For colIdx As Long = 0 To FColCount - 1
				If colIdx > 0 Then sCols &= ", " : sVals &= ", "
				sCols &= FConn->QuoteIdent(*FColNames[colIdx])
				sVals &= ApplyPendingToCellUtf8(colIdx)
			Next
			Dim sSql As String = "INSERT INTO " & FConn->QuoteIdent(*FTableName) & " (" & sCols & ") VALUES (" & sVals & ")"
			Dim As WString Ptr pSql = FromUtf8(StrPtr(sSql))
			Dim nRes As Long = -1
			If pSql Then
				nRes = FConn->Execute(*pSql)
				WDeAllocate(pSql)
			End If
			If nRes < 0 Then
				SetError(FConn->ErrCode, FConn->ErrMsg)
			Else
				bOK = True
			End If
			If bOK Then
				EnsureCapacity(FRowCount + 1)
				CopyRowFromPending(FRowCount)
				Dim nNewRow As Long = FRowCount
				FRowCount += 1
				ClearEditState()
				RebuildView()
				FRowIdx = ViewIndexOf(nNewRow)
				If FRowIdx < 0 Then FRowIdx = FViewCount
			End If
			Return bOK
		End If
		'Edit mode: UPDATE of the changed columns
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 Then
			SetError(-1, "current row vanished")
			Return False
		End If
		Dim sSets As String = ""
		For colIdx As Long = 0 To FColCount - 1
			Dim nCellIdx As Long = rowIdx * FColCount + colIdx
			Dim bChanged As Boolean = False
			If FEditNulls[colIdx] Then
				bChanged = FNulls[nCellIdx] = 0
			ElseIf FEditBlobFlags[colIdx] Then
				bChanged = FNulls[nCellIdx] <> 0 OrElse FCells[nCellIdx] <> FEditBlobs[colIdx]
			Else
				Dim sNewUtf8 As String = ToUtf8(*FEditValues[colIdx])
				bChanged = FNulls[nCellIdx] <> 0 OrElse FCells[nCellIdx] <> sNewUtf8
			End If
			If bChanged Then
				If Len(sSets) > 0 Then sSets &= ", "
				sSets &= FConn->QuoteIdent(*FColNames[colIdx]) & "=" & ApplyPendingToCellUtf8(colIdx)
			End If
		Next
		If Len(sSets) = 0 Then
			'nothing changed: DAO treats this as a successful no-op
			ClearEditState()
			Return True
		End If
		Dim sSql2 As String = "UPDATE " & FConn->QuoteIdent(*FTableName) & " SET " & sSets & _
			" WHERE " & KeyWhereUtf8(rowIdx)
		Dim As WString Ptr pSql2 = FromUtf8(StrPtr(sSql2))
		Dim nRes2 As Long = -1
		If pSql2 Then
			nRes2 = FConn->Execute(*pSql2)
			WDeAllocate(pSql2)
		End If
		If nRes2 < 0 Then
			SetError(FConn->ErrCode, FConn->ErrMsg)
			Return False
		End If
		CopyRowFromPending(rowIdx)
		ClearEditState()
		RebuildView()
		FRowIdx = ViewIndexOf(rowIdx)
		If FRowIdx < 0 Then FRowIdx = FViewCount
		Return True
	End Function

	Private Sub RecordSet.CancelUpdate()
		ClearEditState()
	End Sub

	Private Function RecordSet.Delete_() As Boolean
		Dim rowIdx As Long = CurrentRowIdx()
		If rowIdx < 0 Then
			SetError(-1, "no current row to delete")
			Return False
		End If
		If FConn = 0 OrElse Not FConn->Connected Then
			SetError(-1, "the connection is not open")
			Return False
		End If
		Dim sSql As String = "DELETE FROM " & FConn->QuoteIdent(*FTableName) & " WHERE " & KeyWhereUtf8(rowIdx)
		Dim As WString Ptr pSql = FromUtf8(StrPtr(sSql))
		Dim nRes As Long = -1
		If pSql Then
			nRes = FConn->Execute(*pSql)
			WDeAllocate(pSql)
		End If
		If nRes < 0 Then
			SetError(FConn->ErrCode, FConn->ErrMsg)
			Return False
		End If
		'remove the row from the cache (move the String descriptors, zero the tail)
		Dim nMoveCells As Long = (FRowCount - rowIdx - 1) * FColCount
		If nMoveCells > 0 Then
			memcpy(@(FCells[rowIdx * FColCount]), @(FCells[(rowIdx + 1) * FColCount]), nMoveCells * SizeOf(String))
			memcpy(@(FNulls[rowIdx * FColCount]), @(FNulls[(rowIdx + 1) * FColCount]), nMoveCells)
		End If
		memset(@(FCells[(FRowCount - 1) * FColCount]), 0, FColCount * SizeOf(String))
		FRowCount -= 1
		RebuildView()
		'keep the view position: it now points at the next row
		If FRowIdx > FViewCount Then FRowIdx = FViewCount
		Return True
	End Function

	'===========================================================================
	' Prepared command
	'===========================================================================
	Private Sub RecordSet.ClearPrepared()
		If FSqlStmt AndAlso FConn Then
			FConn->SqliteFinalize(FSqlStmt)
		End If
		FSqlStmt = 0
		If FMyFragments Then
			For nIdx As Long = 0 To FMyFragmentCount - 1
				WDeAllocate(FMyFragments[nIdx])
			Next
			Deallocate(FMyFragments)
			FMyFragments = 0
		End If
		FMyFragmentCount = 0
		If FBindKinds Then Deallocate(FBindKinds)
		If FBindTexts Then
			For nIdx As Long = 0 To FBindCount - 1
				WDeAllocate(FBindTexts[nIdx])
			Next
			Deallocate(FBindTexts)
		End If
		If FBindInts Then Deallocate(FBindInts)
		If FBindDoubles Then Deallocate(FBindDoubles)
		If FBindBlobs Then Deallocate(FBindBlobs)
		FBindKinds = 0
		FBindTexts = 0
		FBindInts = 0
		FBindDoubles = 0
		FBindBlobs = 0
		FBindCount = 0
		WDeAllocate(FStmtSql)
		FStmtSql = 0
	End Sub

	Private Function RecordSet.Prepare(ByRef sql As WString) As Boolean
		ClearPrepared()
		If FConn = 0 OrElse Not FConn->Connected Then
			SetError(-1, "the connection is not open")
			Return False
		End If
		WLet(FStmtSql, sql)
		Dim nSlots As Long = 1
		Select Case FConn->DbType
		Case DbSqlite
			'A real prepared statement: stable ABI, bind / step directly
			FSqlStmt = FConn->SqlitePrepare(sql)
			If FSqlStmt = 0 Then
				SetError(FConn->ErrCode, FConn->ErrMsg)
				Return False
			End If
			FBindCount = FConn->SqliteBindCount(FSqlStmt)
		Case DbMySql
			'No mysql_stmt_* here: the MYSQL_BIND ABI differs between MySQL and
			'MariaDB client builds, so ? placeholders are substituted client-side
			'with mysql_real_escape_string before a plain query runs
			If Not ParsePlaceholders(sql) Then Return False
			FBindCount = FMyFragmentCount - 1
		Case Else
			SetError(-1, "unsupported database kind")
			Return False
		End Select
		If FBindCount < 1 Then nSlots = 1 Else nSlots = FBindCount
		FBindKinds = CAllocate(nSlots * SizeOf(Long))
		FBindTexts = CAllocate(nSlots * SizeOf(WString Ptr))
		FBindInts = CAllocate(nSlots * SizeOf(LongInt))
		FBindDoubles = CAllocate(nSlots * SizeOf(Double))
		FBindBlobs = CAllocate(nSlots * SizeOf(String))
		Return True
	End Function

	Private Function RecordSet.ParsePlaceholders(ByRef sql As WString) As Boolean
		'Split on ? outside single-quoted strings
		Dim nLen As Long = Len(sql)
		Dim nQCount As Long = 0
		Dim bInQuote As Boolean = False
		For nScan As Long = 1 To nLen
			Dim sCh As String = Mid(sql, nScan, 1)
			If bInQuote Then
				If sCh = "'" Then
					If nScan < nLen AndAlso Mid(sql, nScan + 1, 1) = "'" Then
						nScan += 1
					Else
						bInQuote = False
					End If
				End If
			ElseIf sCh = "'" Then
				bInQuote = True
			ElseIf sCh = "?" Then
				nQCount += 1
			End If
		Next
		'allocate fragments (nQCount + 1)
		FMyFragmentCount = nQCount + 1
		FMyFragments = CAllocate(FMyFragmentCount * SizeOf(WString Ptr))
		Dim nFrag As Long = 0
		Dim As WString Ptr pCur
		bInQuote = False
		For nScan As Long = 1 To nLen
			Dim sCh As String = Mid(sql, nScan, 1)
			If bInQuote Then
				If sCh = "'" Then
					If nScan < nLen AndAlso Mid(sql, nScan + 1, 1) = "'" Then
						WAdd(pCur, "''")
						nScan += 1
					Else
						bInQuote = False
						WAdd(pCur, "'")
					End If
				Else
					WAdd(pCur, sCh)
				End If
			ElseIf sCh = "'" Then
				bInQuote = True
				WAdd(pCur, "'")
			ElseIf sCh = "?" Then
				FMyFragments[nFrag] = pCur
				pCur = 0
				nFrag += 1
			Else
				WAdd(pCur, sCh)
			End If
		Next
		FMyFragments[nFrag] = pCur
		Return True
	End Function

	Private Sub RecordSet.BindText(paramIdx As Long, ByRef value As WString)
		If paramIdx < 1 OrElse paramIdx > FBindCount Then
			SetError(-1, "bind index out of range")
			Exit Sub
		End If
		WLet(FBindTexts[paramIdx - 1], value)
		FBindKinds[paramIdx - 1] = 1
	End Sub

	Private Sub RecordSet.BindInt(paramIdx As Long, value As LongInt)
		If paramIdx < 1 OrElse paramIdx > FBindCount Then Exit Sub
		FBindInts[paramIdx - 1] = value
		FBindKinds[paramIdx - 1] = 2
	End Sub

	Private Sub RecordSet.BindDouble(paramIdx As Long, value As Double)
		If paramIdx < 1 OrElse paramIdx > FBindCount Then Exit Sub
		FBindDoubles[paramIdx - 1] = value
		FBindKinds[paramIdx - 1] = 3
	End Sub

	Private Sub RecordSet.BindNull(paramIdx As Long)
		If paramIdx < 1 OrElse paramIdx > FBindCount Then Exit Sub
		FBindKinds[paramIdx - 1] = 4
	End Sub

	Private Sub RecordSet.BindBlob(paramIdx As Long, pBytes As Any Ptr, nBytes As Long)
		If paramIdx < 1 OrElse paramIdx > FBindCount Then Exit Sub
		If pBytes <> 0 AndAlso nBytes > 0 Then
			Dim sBytes As String = Space(nBytes)
			memcpy(StrPtr(sBytes), pBytes, nBytes)
			FBindBlobs[paramIdx - 1] = sBytes
		Else
			FBindBlobs[paramIdx - 1] = ""
		End If
		FBindKinds[paramIdx - 1] = 5
	End Sub

	Private Sub RecordSet.ClearBinds()
		For nIdx As Long = 0 To FBindCount - 1
			FBindKinds[nIdx] = 0
			WDeAllocate(FBindTexts[nIdx])
			FBindBlobs[nIdx] = ""
		Next
	End Sub

	Private Function RecordSet.ApplySqliteBinds() As Boolean
		For nParam As Long = 1 To FBindCount
			Select Case FBindKinds[nParam - 1]
			Case 1
				FConn->SqliteBindText(FSqlStmt, nParam, *FBindTexts[nParam - 1])
			Case 2
				FConn->SqliteBindInt(FSqlStmt, nParam, FBindInts[nParam - 1])
			Case 3
				FConn->SqliteBindDouble(FSqlStmt, nParam, FBindDoubles[nParam - 1])
			Case 4
				FConn->SqliteBindNull(FSqlStmt, nParam)
			Case 5
				FConn->SqliteBindBlob(FSqlStmt, nParam, StrPtr(FBindBlobs[nParam - 1]), Len(FBindBlobs[nParam - 1]))
			End Select
		Next
		Return True
	End Function

	Private Function RecordSet.BuildPreparedSqlUtf8() As String
		'Fragments + rendered binds (MySQL backend); "" on unbound parameters
		Dim sSql As String = ""
		For nFrag As Long = 0 To FMyFragmentCount - 1
			sSql &= ToUtf8(*FMyFragments[nFrag])
			If nFrag < FBindCount Then
				Select Case FBindKinds[nFrag]
				Case 1
					sSql &= FConn->QuoteSql(*FBindTexts[nFrag])
				Case 2
					sSql &= Str(FBindInts[nFrag])
				Case 3
					sSql &= Str(FBindDoubles[nFrag])
				Case 4
					sSql &= "NULL"
				Case 5
					sSql &= FConn->BlobLiteral(StrPtr(FBindBlobs[nFrag]), Len(FBindBlobs[nFrag]))
				Case Else
					SetError(-1, "parameter " & Str(nFrag + 1) & " is not bound")
					Return ""
				End Select
			End If
		Next
		Return sSql
	End Function

	Private Function RecordSet.ExecutePrepared() As Long
		If FConn = 0 OrElse Not FConn->Connected Then
			SetError(-1, "the connection is not open")
			Return -1
		End If
		Select Case FConn->DbType
		Case DbSqlite
			If FSqlStmt = 0 Then
				SetError(-1, "nothing prepared")
				Return -1
			End If
			If FConn->FireExecute(*FStmtSql) <> 0 Then
				SetError(-1, "SQL cancelled by OnExecute hook")
				Return -1
			End If
			FConn->SqliteReset(FSqlStmt)
			FConn->SqliteClearBinds(FSqlStmt)
			ApplySqliteBinds()
			Dim As Long nRes = FConn->SqliteStep(FSqlStmt)
			If nRes <> SQLITE_DONE AndAlso nRes <> SQLITE_ROW Then
				SetError(nRes, "prepared statement failed")
				FConn->SqliteReset(FSqlStmt)
				Return -1
			End If
			Dim nAffected As Long = FConn->AffectedRows()
			FConn->SqliteReset(FSqlStmt)
			Return nAffected
		Case DbMySql
			Dim sSqlUtf8 As String = BuildPreparedSqlUtf8()
			If Len(sSqlUtf8) = 0 Then Return -1
			Dim As WString Ptr pSql = FromUtf8(StrPtr(sSqlUtf8))
			Dim nRes As Long = -1
			If pSql Then
				nRes = FConn->Execute(*pSql) 'fires the OnExecute hook once
				WDeAllocate(pSql)
			End If
			If nRes < 0 Then SetError(FConn->ErrCode, FConn->ErrMsg)
			Return nRes
		End Select
		SetError(-1, "unsupported database kind")
		Return -1
	End Function

	Private Function RecordSet.ExecuteQueryPrepared() As Boolean
		Close()
		If FConn = 0 OrElse Not FConn->Connected Then
			SetError(-1, "the connection is not open")
			Return False
		End If
		Select Case FConn->DbType
		Case DbSqlite
			If FSqlStmt = 0 Then
				SetError(-1, "nothing prepared")
				Return False
			End If
			If FConn->FireExecute(*FStmtSql) <> 0 Then
				SetError(-1, "SQL cancelled by OnExecute hook")
				Return False
			End If
			FConn->SqliteReset(FSqlStmt)
			FConn->SqliteClearBinds(FSqlStmt)
			ApplySqliteBinds()
			If Not FillCacheFromStmt() Then Return False
		Case DbMySql
			Dim sSqlUtf8 As String = BuildPreparedSqlUtf8()
			If Len(sSqlUtf8) = 0 Then Return False
			Dim As WString Ptr pSql = FromUtf8(StrPtr(sSqlUtf8))
			Dim bOK As Boolean = False
			If pSql Then
				bOK = FConn->CursorOpen(*pSql) 'fires the OnExecute hook once
				WDeAllocate(pSql)
			End If
			If Not bOK Then
				SetError(FConn->ErrCode, FConn->ErrMsg)
				Return False
			End If
			If Not FillCacheFromCursor() Then
				SetError(FConn->ErrCode, FConn->ErrMsg)
				Return False
			End If
		Case Else
			SetError(-1, "unsupported database kind")
			Return False
		End Select
		If Len(*FTableName) = 0 Then ParseTableName()
		If Len(*FTableName) > 0 Then LoadKeyInfo()
		RebuildView()
		FRowIdx = -1
		Return True
	End Function

	'===========================================================================
	' CSV / JSON export
	'===========================================================================
	Private Function RecordSet.CsvFieldUtf8(ByRef sUtf8 As String) As String
		'RFC 4180: quote when the field holds , " CR or LF
		Dim bNeedQuote As Boolean = False
		For nByte As Long = 0 To Len(sUtf8) - 1
			Select Case sUtf8[nByte]
			Case 44, 34, 13, 10
				bNeedQuote = True
				Exit For
			End Select
		Next
		If Not bNeedQuote Then Return sUtf8
		Dim nLen As Long = Len(sUtf8)
		Dim nQuotes As Long = 0
		For nByte As Long = 0 To nLen - 1
			If sUtf8[nByte] = 34 Then nQuotes += 1
		Next
		Dim sOut As String = Space(nLen + nQuotes + 2)
		Dim nDst As Long = 1
		sOut[nDst - 1] = 34
		nDst += 1
		For nByte As Long = 0 To nLen - 1
			Dim nCur As Long = sUtf8[nByte]
			sOut[nDst - 1] = nCur
			nDst += 1
			If nCur = 34 Then
				sOut[nDst - 1] = 34
				nDst += 1
			End If
		Next
		sOut[nDst - 1] = 34
		Return sOut
	End Function

	Private Function RecordSet.SaveToCsv(ByRef fileName As WString, bUtf8Bom As Boolean = True, bHeaders As Boolean = True) As Boolean
		Dim sOpenPath As String = fileName
		Dim As Integer fnFile = DbFileOpenWrite(sOpenPath)
		If fnFile < 0 Then
			SetError(-1, "cannot open " & fileName)
			Return False
		End If
		If bUtf8Bom Then
			Dim sBom As String = Chr(&HEF, &HBB, &HBF)
			Put #fnFile, , sBom
		End If
		If bHeaders AndAlso FColCount > 0 Then
			Dim sLine As String = ""
			For colIdx As Long = 0 To FColCount - 1
				If colIdx > 0 Then sLine &= ","
				sLine &= CsvFieldUtf8(ToUtf8(*FColNames[colIdx]))
			Next
			sLine &= Chr(13, 10)
			Put #fnFile, , sLine
		End If
		For nView As Long = 0 To FViewCount - 1
			Dim rowIdx As Long = FViewRows[nView]
			Dim sLine As String = ""
			For colIdx As Long = 0 To FColCount - 1
				If colIdx > 0 Then sLine &= ","
				If FNulls[rowIdx * FColCount + colIdx] = 0 Then
					sLine &= CsvFieldUtf8(FCells[rowIdx * FColCount + colIdx])
				End If
			Next
			sLine &= Chr(13, 10)
			Put #fnFile, , sLine
		Next
		DbFileClose(fnFile)
		Return True
	End Function

	Private Function RecordSet.JsonFieldUtf8(ByRef sUtf8 As String) As String
		Dim sOut As String = ""
		For nByte As Long = 0 To Len(sUtf8) - 1
			Dim nCur As Long = sUtf8[nByte]
			Select Case nCur
			Case 34
				sOut &= "\"
				sOut &= Chr(34)
			Case 92
				sOut &= "\\"
			Case Else
				If nCur < 32 Then
					Dim sHex As String = Hex(nCur, 2)
					sOut &= "\u00" & sHex
				Else
					sOut &= Chr(nCur)
				End If
			End Select
		Next
		Return sOut
	End Function

	Private Function RecordSet.SaveToJson(ByRef fileName As WString) As Boolean
		Dim sOut As String = "["
		For nView As Long = 0 To FViewCount - 1
			If nView > 0 Then sOut &= ","
			sOut &= "{"
			Dim rowIdx As Long = FViewRows[nView]
			For colIdx As Long = 0 To FColCount - 1
				If colIdx > 0 Then sOut &= ","
				sOut &= Chr(34) & JsonFieldUtf8(ToUtf8(*FColNames[colIdx])) & Chr(34) & ":"
				If FNulls[rowIdx * FColCount + colIdx] Then
					sOut &= "null"
				Else
					sOut &= Chr(34) & JsonFieldUtf8(FCells[rowIdx * FColCount + colIdx]) & Chr(34)
				End If
			Next
			sOut &= "}"
		Next
		sOut &= "]"
		Dim sOpenPath As String = fileName
		Dim As Integer fnFile = DbFileOpenWrite(sOpenPath)
		If fnFile < 0 Then
			SetError(-1, "cannot open " & fileName)
			Return False
		End If
		Put #fnFile, , sOut
		DbFileClose(fnFile)
		Return True
	End Function

	'===========================================================================
	' Designer persistence
	'===========================================================================
	#ifndef ReadProperty_Off
		Private Function RecordSet.ReadProperty(PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "activeconnection": Return Cast(Any Ptr, This.FConn)
			Case "source": Return Cast(Any Ptr, This.FSource)
			Case "filter": Return Cast(Any Ptr, This.FFilter)
			Case "sort": Return Cast(Any Ptr, This.FSort)
			Case "tablename": Return Cast(Any Ptr, This.FTableName)
			Case "onerror": Return Cast(Any Ptr, This.OnError)
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function RecordSet.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "activeconnection": This.ActiveConnection = Cast(DataBase Ptr, Value)
			Case "source": This.Source = QWString(Value)
			Case "filter": This.Filter = QWString(Value)
			Case "sort": This.Sort = QWString(Value)
			Case "tablename": This.TableName = QWString(Value)
			Case "onerror": This.OnError = Value
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif

	'===========================================================================
	' Properties
	'===========================================================================
	Private Property RecordSet.Truncated As Boolean
		Return FTruncated
	End Property

	Private Property RecordSet.ActiveConnection As DataBase Ptr
		Return FConn
	End Property

	Private Property RecordSet.ActiveConnection(Value As DataBase Ptr)
		If Value <> FConn Then
			Close()
			FConn = Value
		End If
	End Property

	Private Property RecordSet.Source ByRef As WString
		Return *FSource
	End Property

	Private Property RecordSet.Source(ByRef Value As WString)
		WLet(FSource, Value)
	End Property

	Private Property RecordSet.Filter ByRef As WString
		Return *FFilter
	End Property

	Private Property RecordSet.Filter(ByRef Value As WString)
		WLet(FFilter, Value)
		If FRowCount > 0 Then RebuildView()
	End Property

	Private Property RecordSet.Sort ByRef As WString
		Return *FSort
	End Property

	Private Property RecordSet.Sort(ByRef Value As WString)
		WLet(FSort, Value)
		If FRowCount > 0 Then RebuildView()
	End Property

	Private Property RecordSet.BOF As Boolean
		Return FRowIdx < 0
	End Property

	Private Property RecordSet.EOF As Boolean
		Return FRowIdx >= FViewCount
	End Property

	Private Property RecordSet.RecordCount As Long
		Return FViewCount
	End Property

	Private Property RecordSet.AbsolutePosition As Long
		Return FRowIdx
	End Property

	Private Property RecordSet.AbsolutePosition(Value As Long)
		FRowIdx = Value
		If FRowIdx > FViewCount Then FRowIdx = FViewCount
		If FRowIdx < -1 Then FRowIdx = -1
	End Property

	Private Property RecordSet.FieldCount As Long
		Return FColCount
	End Property

	Private Property RecordSet.TableName ByRef As WString
		Return *FTableName
	End Property

	Private Property RecordSet.TableName(ByRef Value As WString)
		WLet(FTableName, Value)
		If FConn <> 0 AndAlso FColCount > 0 Then LoadKeyInfo()
	End Property

	Private Property RecordSet.Updatable As Boolean
		Return FUpdatable
	End Property

	Private Property RecordSet.EditMode As Integer
		Return FEditMode
	End Property

	Private Property RecordSet.ErrCode As Long
		Return FErrCode
	End Property

	Private Property RecordSet.ErrMsg ByRef As WString
		Return *FErrMsg
	End Property

	Private Operator RecordSet.Cast As Any Ptr
		Return @This
	End Operator

	Private Constructor RecordSet
		WLet(FClassName, "RecordSet")
		FRowIdx = -1
	End Constructor

	Private Destructor RecordSet
		Close()
		ClearPrepared()
		ClearEditState()
		ClearTokens()
		ClearSortSpecs()
		WDeAllocate(FSource)
		WDeAllocate(FFilter)
		WDeAllocate(FSort)
		WDeAllocate(FTableName)
		WDeAllocate(FTempValue)
		WDeAllocate(FTempName)
		WDeAllocate(FTempDecl)
		WDeAllocate(FEvalCellText)
	End Destructor
End Namespace
