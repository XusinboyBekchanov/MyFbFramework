'###############################################################################
'#  MdParser.bas - Markdown parser written in FreeBASIC (see MdParser.bi)      #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov                                                #
'#  The text is UTF-8: the parser only looks at ASCII bytes, the bytes of the  #
'#  multibyte characters go to the callbacks unchanged.                        #
'###############################################################################

#include once "MdParser.bi"

Private Type MdpRef
	sLabel As String
	sDest As String
	sTitle As String
End Type

Private Type MdpCtx
	pParser As Const MD_PARSER Ptr
	pUser As Any Ptr
	nFlags As ULong
	nRet As Long
	Refs(Any) As MdpRef
	nRefs As Long
End Type

'Owner of the text of an MD_ATTRIBUTE while the callback runs
Private Type MdpAttr
	sText As String
	nTypes(0) As Long
	nOffsets(1) As ULong
End Type

Private Sub MdpSetAttr(ByRef Attr As MD_ATTRIBUTE, ByRef Buf As MdpAttr)
	Buf.nTypes(0) = MD_TEXT_NORMAL
	Buf.nOffsets(0) = 0
	Buf.nOffsets(1) = Len(Buf.sText)
	Attr.text = StrPtr(Buf.sText)
	Attr.size = Len(Buf.sText)
	Attr.substr_types = @Buf.nTypes(0)
	Attr.substr_offsets = @Buf.nOffsets(0)
End Sub

'=============================================================================
' Callbacks
'=============================================================================
Private Sub MdpEnterBlock(ByVal ctx As MdpCtx Ptr, ByVal nType As Long, ByVal pDetail As Any Ptr = 0)
	If ctx->nRet <> 0 OrElse ctx->pParser->enterBlock = 0 Then Exit Sub
	ctx->nRet = ctx->pParser->enterBlock(nType, pDetail, ctx->pUser)
End Sub

Private Sub MdpLeaveBlock(ByVal ctx As MdpCtx Ptr, ByVal nType As Long, ByVal pDetail As Any Ptr = 0)
	If ctx->nRet <> 0 OrElse ctx->pParser->leaveBlock = 0 Then Exit Sub
	ctx->nRet = ctx->pParser->leaveBlock(nType, pDetail, ctx->pUser)
End Sub

Private Sub MdpEnterSpan(ByVal ctx As MdpCtx Ptr, ByVal nType As Long, ByVal pDetail As Any Ptr = 0)
	If ctx->nRet <> 0 OrElse ctx->pParser->enterSpan = 0 Then Exit Sub
	ctx->nRet = ctx->pParser->enterSpan(nType, pDetail, ctx->pUser)
End Sub

Private Sub MdpLeaveSpan(ByVal ctx As MdpCtx Ptr, ByVal nType As Long, ByVal pDetail As Any Ptr = 0)
	If ctx->nRet <> 0 OrElse ctx->pParser->leaveSpan = 0 Then Exit Sub
	ctx->nRet = ctx->pParser->leaveSpan(nType, pDetail, ctx->pUser)
End Sub

Private Sub MdpText(ByVal ctx As MdpCtx Ptr, ByVal nType As Long, ByRef sText As Const String)
	If ctx->nRet <> 0 OrElse Len(sText) = 0 OrElse ctx->pParser->onText = 0 Then Exit Sub
	ctx->nRet = ctx->pParser->onText(nType, StrPtr(sText), Len(sText), ctx->pUser)
End Sub

Private Sub MdpFlush(ByVal ctx As MdpCtx Ptr, ByRef sBuf As String)
	If Len(sBuf) Then
		MdpText(ctx, MD_TEXT_NORMAL, sBuf)
		sBuf = ""
	End If
End Sub

'=============================================================================
' Characters (bytes)
'=============================================================================
Private Function MdpIsWs(ByVal c As Long) As Long
	'2 is the hard line break the paragraph joiner leaves in the text
	Return c = 32 OrElse c = 9 OrElse c = 10 OrElse c = 13 OrElse c = 2
End Function

Private Function MdpIsPunct(ByVal c As Long) As Long
	Return (c >= 33 AndAlso c <= 47) OrElse (c >= 58 AndAlso c <= 64) OrElse (c >= 91 AndAlso c <= 96) OrElse (c >= 123 AndAlso c <= 126)
End Function

Private Function MdpIsAlpha(ByVal c As Long) As Long
	Return (c >= 65 AndAlso c <= 90) OrElse (c >= 97 AndAlso c <= 122)
End Function

Private Function MdpIsDigit(ByVal c As Long) As Long
	Return c >= 48 AndAlso c <= 57
End Function

Private Function MdpIsAlnum(ByVal c As Long) As Long
	Return MdpIsAlpha(c) OrElse MdpIsDigit(c)
End Function

Private Function MdpIsHex(ByVal c As Long) As Long
	Return MdpIsDigit(c) OrElse (c >= 65 AndAlso c <= 70) OrElse (c >= 97 AndAlso c <= 102)
End Function

Private Function MdpUtf8(ByVal cp As ULong) As String
	If cp = 0 OrElse cp > &H10FFFF OrElse (cp >= &HD800 AndAlso cp <= &HDFFF) Then cp = &HFFFD
	If cp < &H80 Then
		Return Chr(cp)
	ElseIf cp < &H800 Then
		Return Chr(&HC0 Or (cp Shr 6), &H80 Or (cp And &H3F))
	ElseIf cp < &H10000 Then
		Return Chr(&HE0 Or (cp Shr 12), &H80 Or ((cp Shr 6) And &H3F), &H80 Or (cp And &H3F))
	Else
		Return Chr(&HF0 Or (cp Shr 18), &H80 Or ((cp Shr 12) And &H3F), &H80 Or ((cp Shr 6) And &H3F), &H80 Or (cp And &H3F))
	End If
End Function

'Removes the backslashes before ASCII punctuation
Private Function MdpUnescape(ByRef s As Const String) As String
	If InStr(s, "\") = 0 Then Return s
	Dim As String r
	Dim As Long k = 0
	Do While k < Len(s)
		If s[k] = 92 AndAlso k + 1 < Len(s) AndAlso MdpIsPunct(s[k + 1]) Then k += 1
		r &= Chr(s[k])
		k += 1
	Loop
	Return r
End Function

'=============================================================================
' Lines
'=============================================================================
Private Sub MdpPush(Arr() As String, ByRef nCount As Long, ByRef s As Const String)
	If nCount > UBound(Arr) Then ReDim Preserve Arr(nCount * 2 + 8)
	Arr(nCount) = s
	nCount += 1
End Sub

Private Function MdpIndent(ByRef s As Const String) As Long
	Dim As Long n = 0
	Do While n < Len(s) AndAlso s[n] = 32
		n += 1
	Loop
	Return n
End Function

Private Function MdpIsBlank(ByRef s As Const String) As Long
	For k As Long = 0 To Len(s) - 1
		If s[k] <> 32 AndAlso s[k] <> 9 Then Return False
	Next
	Return True
End Function

Private Function MdpExpandTabs(ByRef s As Const String) As String
	If InStr(s, Chr(9)) = 0 Then Return s
	Dim As String r
	Dim As Long nCol = 0, nSpaces
	For k As Long = 0 To Len(s) - 1
		If s[k] = 9 Then
			nSpaces = 4 - (nCol Mod 4)
			r &= Space(nSpaces)
			nCol += nSpaces
		Else
			r &= Chr(s[k])
			nCol += 1
		End If
	Next
	Return r
End Function

Private Function MdpIsHr(ByRef s As Const String) As Long
	If MdpIndent(s) > 3 Then Return False
	Dim As Long c = 0, n = 0, ch
	For k As Long = 0 To Len(s) - 1
		ch = s[k]
		If ch = 32 Then Continue For
		If ch <> 42 AndAlso ch <> 45 AndAlso ch <> 95 Then Return False
		If c = 0 Then
			c = ch
		ElseIf ch <> c Then
			Return False
		End If
		n += 1
	Next
	Return n >= 3
End Function

Private Function MdpAtx(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByRef nLevel As Long, ByRef sContent As String) As Boolean
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 Then Return False
	Dim As Long k = nInd
	Do While k < Len(s) AndAlso s[k] = 35
		k += 1
	Loop
	nLevel = k - nInd
	If nLevel < 1 OrElse nLevel > 6 Then Return False
	If k < Len(s) AndAlso s[k] <> 32 AndAlso (ctx->nFlags And MD_FLAG_PERMISSIVEATXHEADERS) = 0 Then Return False
	sContent = Trim(Mid(s, k + 1), Any !" \t")
	'Closing sequence of #
	Dim As Long e = Len(sContent)
	Do While e > 0 AndAlso sContent[e - 1] = 35
		e -= 1
	Loop
	If e = 0 Then
		sContent = ""
	ElseIf e < Len(sContent) AndAlso sContent[e - 1] = 32 Then
		sContent = RTrim(Left(sContent, e), Any !" \t")
	End If
	Return True
End Function

Private Function MdpFenceOpen(ByRef s As Const String, ByRef nChar As Long, ByRef nLen As Long, ByRef sInfo As String, ByRef nInd As Long) As Boolean
	nInd = MdpIndent(s)
	If nInd > 3 OrElse nInd >= Len(s) Then Return False
	nChar = s[nInd]
	If nChar <> 96 AndAlso nChar <> 126 Then Return False
	Dim As Long k = nInd
	Do While k < Len(s) AndAlso s[k] = nChar
		k += 1
	Loop
	nLen = k - nInd
	If nLen < 3 Then Return False
	sInfo = Trim(Mid(s, k + 1), Any !" \t")
	If nChar = 96 AndAlso InStr(sInfo, "`") > 0 Then Return False
	Return True
End Function

Private Function MdpFenceClose(ByRef s As Const String, ByVal nChar As Long, ByVal nLen As Long) As Boolean
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 Then Return False
	Dim As Long k = nInd
	Do While k < Len(s) AndAlso s[k] = nChar
		k += 1
	Loop
	If k - nInd < nLen Then Return False
	Return MdpIsBlank(Mid(s, k + 1))
End Function

'List item marker: nContent is the column where the content of the item starts
Private Function MdpListMarker(ByRef s As Const String, ByRef bOrdered As Boolean, ByRef nStart As ULong, ByRef nMark As Long, ByRef nContent As Long) As Boolean
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 OrElse nInd >= Len(s) Then Return False
	Dim As Long k = nInd, ch = s[nInd]
	If ch = 45 OrElse ch = 43 OrElse ch = 42 Then
		bOrdered = False
		nMark = ch
		nStart = 0
		k += 1
	ElseIf MdpIsDigit(ch) Then
		Do While k < Len(s) AndAlso MdpIsDigit(s[k]) AndAlso k - nInd < 9
			k += 1
		Loop
		If k >= Len(s) OrElse (s[k] <> 46 AndAlso s[k] <> 41) Then Return False
		nStart = ValUInt(Mid(s, nInd + 1, k - nInd))
		nMark = s[k]
		bOrdered = True
		k += 1
	Else
		Return False
	End If
	If k < Len(s) AndAlso s[k] <> 32 Then Return False
	Dim As Long nSpaces = 0
	Do While k + nSpaces < Len(s) AndAlso s[k + nSpaces] = 32
		nSpaces += 1
	Loop
	If k + nSpaces >= Len(s) OrElse nSpaces > 4 Then
		nContent = k + 1
	Else
		nContent = k + nSpaces
	End If
	Return True
End Function

Private Function MdpQuoteStrip(ByRef s As Const String, ByRef sOut As String) As Boolean
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 OrElse nInd >= Len(s) OrElse s[nInd] <> 62 Then Return False
	If nInd + 1 < Len(s) AndAlso s[nInd + 1] = 32 Then
		sOut = Mid(s, nInd + 3)
	Else
		sOut = Mid(s, nInd + 2)
	End If
	Return True
End Function

Private Function MdpHtmlStart(ByRef s As Const String) As Boolean
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 OrElse nInd + 1 >= Len(s) OrElse s[nInd] <> 60 Then Return False
	Dim As Long c = s[nInd + 1]
	If c = 33 OrElse c = 63 Then Return True
	Dim As Long k = nInd + 1
	If c = 47 Then k += 1
	Dim As Long nStart = k
	Do While k < Len(s) AndAlso MdpIsAlnum(s[k])
		k += 1
	Loop
	If k = nStart OrElse Not MdpIsAlpha(s[nStart]) Then Return False
	Select Case LCase(Mid(s, nStart + 1, k - nStart))
	Case "address", "article", "aside", "blockquote", "body", "center", "details", "dialog", "dd", "div", "dl", "dt", _
		"fieldset", "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "head", "header", "hr", _
		"html", "iframe", "li", "main", "menu", "nav", "ol", "p", "pre", "section", "summary", "table", "tbody", "td", _
		"tfoot", "th", "thead", "title", "tr", "ul", "script", "style"
		Return True
	End Select
	'Any other tag alone on its line
	Dim As String t = Trim(s, Any !" \t")
	Return t[Len(t) - 1] = 62 AndAlso InStr(2, t, "<") = 0
End Function

'A line that ends a paragraph (or a lazy continuation)
Private Function MdpStartsBlock(ByVal ctx As MdpCtx Ptr, ByRef s As Const String) As Long
	If MdpIsBlank(s) Then Return False
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 Then Return False
	If MdpIsHr(s) Then Return True
	Dim As Long nLevel, nChar, nLen, nFInd
	Dim As String sTmp
	If MdpAtx(ctx, s, nLevel, sTmp) Then Return True
	If MdpFenceOpen(s, nChar, nLen, sTmp, nFInd) Then Return True
	If s[nInd] = 62 Then Return True
	If (ctx->nFlags And MD_FLAG_NOHTMLBLOCKS) = 0 AndAlso MdpHtmlStart(s) Then Return True
	Dim As Boolean bOrdered
	Dim As ULong nStart
	Dim As Long nMark, nContent
	If MdpListMarker(s, bOrdered, nStart, nMark, nContent) Then
		If nContent >= Len(s) OrElse MdpIsBlank(Mid(s, nContent + 1)) Then Return False
		If bOrdered AndAlso nStart <> 1 Then Return False
		Return True
	End If
	Return False
End Function

'=============================================================================
' Tables
'=============================================================================
Private Function MdpSplitRow(ByRef s As Const String, Cells() As String) As Long
	Dim As String t = Trim(s, Any !" \t")
	If Len(t) AndAlso t[0] = 124 Then t = Mid(t, 2)
	If Len(t) AndAlso t[Len(t) - 1] = 124 AndAlso (Len(t) < 2 OrElse t[Len(t) - 2] <> 92) Then t = Left(t, Len(t) - 1)
	Dim As Long nCount = 0, k = 0, nStart = 0, nTicks = 0
	Erase Cells
	Do While k <= Len(t)
		If k = Len(t) OrElse (t[k] = 124 AndAlso nTicks = 0) Then
			Dim As String sCell = Trim(Mid(t, nStart + 1, k - nStart), Any !" \t")
			'\| is a pipe inside the cell
			Dim As Long p = InStr(sCell, "\|")
			Do While p > 0
				sCell = Left(sCell, p - 1) & Mid(sCell, p + 1)
				p = InStr(p + 1, sCell, "\|")
			Loop
			MdpPush Cells(), nCount, sCell
			nStart = k + 1
		ElseIf t[k] = 92 Then
			k += 1
		ElseIf t[k] = 96 Then
			nTicks = 1 - nTicks
		End If
		k += 1
	Loop
	Return nCount
End Function

Private Function MdpDelimRow(ByRef s As Const String, Aligns() As Long) As Long
	If InStr(s, "-") = 0 Then Return 0
	Dim As String Cells()
	Dim As Long nCount = MdpSplitRow(s, Cells())
	If nCount = 0 Then Return 0
	ReDim Aligns(nCount - 1)
	For c As Long = 0 To nCount - 1
		Dim As String t = Cells(c)
		If Len(t) = 0 Then Return 0
		Dim As Boolean bLeft = (t[0] = 58), bRight = (t[Len(t) - 1] = 58)
		Dim As Long nFrom = IIf(bLeft, 1, 0), nTo = Len(t) - 1 - IIf(bRight AndAlso Len(t) > 1, 1, 0)
		If nTo < nFrom Then Return 0
		For k As Long = nFrom To nTo
			If t[k] <> 45 Then Return 0
		Next
		If bLeft AndAlso bRight Then
			Aligns(c) = MD_ALIGN_CENTER
		ElseIf bLeft Then
			Aligns(c) = MD_ALIGN_LEFT
		ElseIf bRight Then
			Aligns(c) = MD_ALIGN_RIGHT
		Else
			Aligns(c) = MD_ALIGN_DEFAULT
		End If
	Next
	Return nCount
End Function

'=============================================================================
' Link reference definitions
'=============================================================================
Private Function MdpNormLabel(ByRef s As Const String) As String
	Dim As String r
	Dim As Boolean bSpace
	For k As Long = 0 To Len(s) - 1
		If MdpIsWs(s[k]) Then
			bSpace = True
		Else
			If bSpace AndAlso Len(r) > 0 Then r &= " "
			bSpace = False
			r &= Chr(s[k])
		End If
	Next
	Return LCase(r)
End Function

Private Function MdpParseRefDef(ByVal ctx As MdpCtx Ptr, ByRef s As Const String) As Boolean
	Dim As Long nInd = MdpIndent(s)
	If nInd > 3 OrElse nInd >= Len(s) OrElse s[nInd] <> 91 Then Return False
	Dim As Long e = nInd + 1
	Do While e < Len(s) AndAlso s[e] <> 93
		If s[e] = 92 Then e += 1
		If e < Len(s) AndAlso s[e] = 91 Then Return False
		e += 1
	Loop
	If e + 1 >= Len(s) OrElse s[e + 1] <> 58 Then Return False
	Dim As String sLabel = Mid(s, nInd + 2, e - nInd - 1)
	If MdpIsBlank(sLabel) Then Return False
	Dim As String sRest = Trim(Mid(s, e + 3), Any !" \t"), sDest, sTitle
	If Len(sRest) = 0 Then Return False
	Dim As Long k
	If sRest[0] = 60 Then
		k = InStr(sRest, ">")
		If k = 0 Then Return False
		sDest = Mid(sRest, 2, k - 2)
	Else
		k = 0
		Do While k < Len(sRest) AndAlso Not MdpIsWs(sRest[k])
			k += 1
		Loop
		sDest = Left(sRest, k)
	End If
	sTitle = Trim(Mid(sRest, k + 1), Any !" \t")
	If Len(sTitle) Then
		Dim As Long q = sTitle[0], qe = sTitle[Len(sTitle) - 1]
		If Len(sTitle) < 2 OrElse Not ((q = 34 AndAlso qe = 34) OrElse (q = 39 AndAlso qe = 39) OrElse (q = 40 AndAlso qe = 41)) Then Return False
		sTitle = Mid(sTitle, 2, Len(sTitle) - 2)
	End If
	Dim As String sNorm = MdpNormLabel(sLabel)
	For r As Long = 0 To ctx->nRefs - 1
		If ctx->Refs(r).sLabel = sNorm Then Return True 'the first definition wins
	Next
	If ctx->nRefs > UBound(ctx->Refs) Then ReDim Preserve ctx->Refs(ctx->nRefs * 2 + 4)
	ctx->Refs(ctx->nRefs).sLabel = sNorm
	ctx->Refs(ctx->nRefs).sDest = MdpUnescape(sDest)
	ctx->Refs(ctx->nRefs).sTitle = MdpUnescape(sTitle)
	ctx->nRefs += 1
	Return True
End Function

Private Function MdpLookupRef(ByVal ctx As MdpCtx Ptr, ByRef sLabel As Const String, ByRef sDest As String, ByRef sTitle As String) As Boolean
	Dim As String sNorm = MdpNormLabel(sLabel)
	For r As Long = 0 To ctx->nRefs - 1
		If ctx->Refs(r).sLabel = sNorm Then
			sDest = ctx->Refs(r).sDest
			sTitle = ctx->Refs(r).sTitle
			Return True
		End If
	Next
	Return False
End Function

'=============================================================================
' Inlines
'=============================================================================
Declare Sub MdpInlineRange(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal a As Long, ByVal b As Long)

Private Function MdpRunLen(ByRef s As Const String, ByVal i As Long, ByVal b As Long, ByVal c As Long) As Long
	Dim As Long n = 0
	Do While i + n < b AndAlso s[i + n] = c
		n += 1
	Loop
	Return n
End Function

Private Function MdpFindCodeClose(ByRef s As Const String, ByVal nFrom As Long, ByVal b As Long, ByVal n As Long) As Long
	Dim As Long j = nFrom, L
	Do While j < b
		If s[j] = 96 Then
			L = MdpRunLen(s, j, b, 96)
			If L = n Then Return j
			j += L
		Else
			j += 1
		End If
	Loop
	Return -1
End Function

Private Function MdpFindBracketClose(ByRef s As Const String, ByVal i As Long, ByVal b As Long) As Long
	Dim As Long nDepth = 0, j = i, n, e
	Do While j < b
		Select Case s[j]
		Case 92
			j += 2
			Continue Do
		Case 96
			n = MdpRunLen(s, j, b, 96)
			e = MdpFindCodeClose(s, j + n, b, n)
			If e >= 0 Then j = e + n Else j += n
			Continue Do
		Case 91
			nDepth += 1
		Case 93
			nDepth -= 1
			If nDepth = 0 Then Return j
		End Select
		j += 1
	Loop
	Return -1
End Function

Private Function MdpLeftFlank(ByVal nPrev As Long, ByVal nNext As Long) As Long
	Return Not MdpIsWs(nNext) AndAlso (Not MdpIsPunct(nNext) OrElse MdpIsWs(nPrev) OrElse MdpIsPunct(nPrev))
End Function

Private Function MdpRightFlank(ByVal nPrev As Long, ByVal nNext As Long) As Long
	Return Not MdpIsWs(nPrev) AndAlso (Not MdpIsPunct(nPrev) OrElse MdpIsWs(nNext) OrElse MdpIsPunct(nNext))
End Function

Private Function MdpCanOpen(ByVal c As Long, ByVal nPrev As Long, ByVal nNext As Long) As Long
	Dim As Long bLeft = MdpLeftFlank(nPrev, nNext)
	If c = 95 Then Return bLeft AndAlso (Not MdpRightFlank(nPrev, nNext) OrElse MdpIsPunct(nPrev))
	Return bLeft
End Function

Private Function MdpCanClose(ByVal c As Long, ByVal nPrev As Long, ByVal nNext As Long) As Long
	Dim As Long bRight = MdpRightFlank(nPrev, nNext)
	If c = 95 Then Return bRight AndAlso (Not MdpLeftFlank(nPrev, nNext) OrElse MdpIsPunct(nNext))
	Return bRight
End Function

'Finds the closing delimiter run of c after nFrom (nested pairs are skipped);
'nExact > 0 asks for a run of exactly that length
Private Function MdpFindCloser(ByRef s As Const String, ByVal nFrom As Long, ByVal b As Long, ByVal c As Long, ByVal nExact As Long, ByRef k As Long, ByRef nL As Long) As Boolean
	Dim As Long j = nFrom, ch, L, n, e, nPrev, nNext, k2, L2
	Do While j < b
		ch = s[j]
		If ch = 92 Then
			j += 2
			Continue Do
		End If
		If ch = 96 Then
			n = MdpRunLen(s, j, b, 96)
			e = MdpFindCodeClose(s, j + n, b, n)
			If e >= 0 Then j = e + n Else j += n
			Continue Do
		End If
		If ch = c Then
			L = MdpRunLen(s, j, b, c)
			nPrev = s[j - 1]
			nNext = IIf(j + L < b, s[j + L], 32)
			If MdpCanClose(c, nPrev, nNext) AndAlso (nExact = 0 OrElse L = nExact) Then
				k = j
				nL = L
				Return True
			End If
			If MdpCanOpen(c, nPrev, nNext) AndAlso (nExact = 0 OrElse L = nExact) Then
				If MdpFindCloser(s, j + L, b, c, nExact, k2, L2) Then
					j = k2 + L2
					Continue Do
				End If
			End If
			j += L
			Continue Do
		End If
		j += 1
	Loop
	Return False
End Function

Private Function MdpTryEmph(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal i As Long, ByVal a As Long, ByVal b As Long, ByRef sBuf As String, ByRef iNext As Long) As Long
	Dim As Long c = s[i]
	Dim As Long n = MdpRunLen(s, i, b, c)
	Dim As Long nPrev = IIf(i > a, s[i - 1], 32), nNext = IIf(i + n < b, s[i + n], 32)
	If Not MdpCanOpen(c, nPrev, nNext) Then Return False
	Dim As Long nExact = 0, nSpan = -1
	Select Case c
	Case 42, 95
	Case 126
		If n = 2 AndAlso (ctx->nFlags And MD_FLAG_STRIKETHROUGH) Then
			nSpan = MD_SPAN_DEL
		ElseIf n = 1 AndAlso (ctx->nFlags And MD_FLAG_SUBSCRIPTS) Then
			nSpan = MD_SPAN_SUBSCRIPT
		ElseIf n = 1 AndAlso (ctx->nFlags And MD_FLAG_STRIKETHROUGH) Then
			nSpan = MD_SPAN_DEL
		End If
	Case 61
		If n = 2 AndAlso (ctx->nFlags And MD_FLAG_HIGHLIGHT) Then nSpan = MD_SPAN_MARK
	Case 94
		If n = 1 AndAlso (ctx->nFlags And MD_FLAG_SUPERSCRIPTS) Then nSpan = MD_SPAN_SUPERSCRIPT
	Case 43
		If n = 2 AndAlso (ctx->nFlags And MD_FLAG_INSERT) Then nSpan = MD_SPAN_INS
	Case 124
		If n = 2 AndAlso (ctx->nFlags And MD_FLAG_SPOILERS) Then nSpan = MD_SPAN_SPOILER
	End Select
	If c <> 42 AndAlso c <> 95 Then
		If nSpan < 0 Then Return False
		nExact = n
	End If
	Dim As Long k, nL
	If Not MdpFindCloser(s, i + n, b, c, nExact, k, nL) Then Return False
	If k = i + n Then Return False 'empty span
	MdpFlush ctx, sBuf
	If nExact Then
		MdpEnterSpan ctx, nSpan
		MdpInlineRange ctx, s, i + n, k
		MdpLeaveSpan ctx, nSpan
	Else
		Dim As Long nUse = n
		If nL < nUse Then nUse = nL
		If nUse > 3 Then nUse = 3
		If n > nUse Then MdpText ctx, MD_TEXT_NORMAL, String(n - nUse, c)
		Dim As Long nOne = IIf(c = 95 AndAlso (ctx->nFlags And MD_FLAG_UNDERLINE) <> 0, MD_SPAN_U, MD_SPAN_EM)
		If nUse <> 2 Then MdpEnterSpan ctx, nOne
		If nUse >= 2 Then MdpEnterSpan ctx, MD_SPAN_STRONG
		MdpInlineRange ctx, s, i + n, k
		If nUse >= 2 Then MdpLeaveSpan ctx, MD_SPAN_STRONG
		If nUse <> 2 Then MdpLeaveSpan ctx, nOne
		If nL > nUse Then MdpText ctx, MD_TEXT_NORMAL, String(nL - nUse, c)
	End If
	iNext = k + nL
	Return True
End Function

'Inline link destination and title after "(": j is the position after "("
Private Function MdpParseInlineDest(ByRef s As Const String, ByVal j As Long, ByVal b As Long, ByRef sDest As String, ByRef sTitle As String, ByRef iAfter As Long) As Boolean
	Do While j < b AndAlso MdpIsWs(s[j])
		j += 1
	Loop
	Dim As Long nStart = j
	If j < b AndAlso s[j] = 60 Then
		j += 1
		nStart = j
		Do While j < b AndAlso s[j] <> 62
			If s[j] = 10 OrElse s[j] = 2 OrElse s[j] = 60 Then Return False
			If s[j] = 92 Then j += 1
			j += 1
		Loop
		If j >= b Then Return False
		sDest = MdpUnescape(Mid(s, nStart + 1, j - nStart))
		j += 1
	Else
		Dim As Long nDepth = 0
		Do While j < b
			If s[j] = 92 Then
				j += 2
				Continue Do
			End If
			If MdpIsWs(s[j]) OrElse s[j] < 32 Then Exit Do
			If s[j] = 40 Then nDepth += 1
			If s[j] = 41 Then
				If nDepth = 0 Then Exit Do
				nDepth -= 1
			End If
			j += 1
		Loop
		If j > b Then j = b
		sDest = MdpUnescape(Mid(s, nStart + 1, j - nStart))
	End If
	Do While j < b AndAlso MdpIsWs(s[j])
		j += 1
	Loop
	sTitle = ""
	If j < b AndAlso (s[j] = 34 OrElse s[j] = 39 OrElse s[j] = 40) Then
		Dim As Long q = IIf(s[j] = 40, 41, s[j])
		Dim As Long t = j + 1
		Do While t < b AndAlso s[t] <> q
			If s[t] = 92 Then t += 1
			t += 1
		Loop
		If t >= b Then Return False
		sTitle = MdpUnescape(Mid(s, j + 2, t - j - 1))
		j = t + 1
		Do While j < b AndAlso MdpIsWs(s[j])
			j += 1
		Loop
	End If
	If j < b AndAlso s[j] = 41 Then
		iAfter = j + 1
		Return True
	End If
	Return False
End Function

'Link or image: i is the position of "["
Private Function MdpTryLink(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal i As Long, ByVal b As Long, ByVal bImage As Boolean, ByRef sBuf As String, ByRef iNext As Long) As Long
	Dim As Long e = MdpFindBracketClose(s, i, b)
	If e < 0 Then Return False
	Dim As String sDest, sTitle
	Dim As Boolean bOk
	Dim As Long iAfter
	If e + 1 < b AndAlso s[e + 1] = 40 Then bOk = MdpParseInlineDest(s, e + 2, b, sDest, sTitle, iAfter)
	If Not bOk Then
		Dim As String sLabel
		If e + 1 < b AndAlso s[e + 1] = 91 Then
			Dim As Long e2 = e + 2
			Do While e2 < b AndAlso s[e2] <> 93
				e2 += 1
			Loop
			If e2 < b Then
				sLabel = Mid(s, e + 3, e2 - e - 2)
				If Len(sLabel) = 0 Then sLabel = Mid(s, i + 2, e - i - 1)
				iAfter = e2 + 1
			End If
		Else
			sLabel = Mid(s, i + 2, e - i - 1)
			iAfter = e + 1
		End If
		If Len(sLabel) Then bOk = MdpLookupRef(ctx, sLabel, sDest, sTitle)
	End If
	If Not bOk Then Return False
	MdpFlush ctx, sBuf
	Dim As MdpAttr aDest, aTitle
	aDest.sText = sDest
	aTitle.sText = sTitle
	If bImage Then
		Dim As MD_SPAN_IMG_DETAIL d
		MdpSetAttr d.src, aDest
		MdpSetAttr d.title, aTitle
		MdpEnterSpan ctx, MD_SPAN_IMG, @d
		MdpInlineRange ctx, s, i + 1, e
		MdpLeaveSpan ctx, MD_SPAN_IMG, @d
	Else
		Dim As MD_SPAN_A_DETAIL d
		MdpSetAttr d.href, aDest
		MdpSetAttr d.title, aTitle
		MdpEnterSpan ctx, MD_SPAN_A, @d
		MdpInlineRange ctx, s, i + 1, e
		MdpLeaveSpan ctx, MD_SPAN_A, @d
	End If
	iNext = iAfter
	Return True
End Function

Private Function MdpTryWikiLink(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal i As Long, ByVal b As Long, ByRef sBuf As String, ByRef iNext As Long) As Long
	Dim As Long e = i + 2, nBar = -1
	Do While e + 1 < b AndAlso Not (s[e] = 93 AndAlso s[e + 1] = 93)
		If s[e] = 10 OrElse s[e] = 2 OrElse s[e] = 91 Then Return False
		If s[e] = 124 AndAlso nBar < 0 Then nBar = e
		e += 1
	Loop
	If e + 1 >= b OrElse e = i + 2 Then Return False
	MdpFlush ctx, sBuf
	Dim As MdpAttr aTarget
	Dim As Long nLabelFrom = i + 2
	If nBar >= 0 Then
		aTarget.sText = Mid(s, i + 3, nBar - i - 2)
		nLabelFrom = nBar + 1
	Else
		aTarget.sText = Mid(s, i + 3, e - i - 2)
	End If
	Dim As MD_SPAN_WIKILINK_DETAIL d
	MdpSetAttr d.target, aTarget
	MdpEnterSpan ctx, MD_SPAN_WIKILINK, @d
	MdpInlineRange ctx, s, nLabelFrom, e
	MdpLeaveSpan ctx, MD_SPAN_WIKILINK, @d
	iNext = e + 2
	Return True
End Function

Private Sub MdpEmitAutolink(ByVal ctx As MdpCtx Ptr, ByRef sHref As Const String, ByRef sText As Const String)
	Dim As MdpAttr aDest, aTitle
	aDest.sText = sHref
	Dim As MD_SPAN_A_DETAIL d
	MdpSetAttr d.href, aDest
	MdpSetAttr d.title, aTitle
	d.is_autolink = 1
	MdpEnterSpan ctx, MD_SPAN_A, @d
	MdpText ctx, MD_TEXT_NORMAL, sText
	MdpLeaveSpan ctx, MD_SPAN_A, @d
End Sub

'<autolink> or inline raw HTML: i is the position of "<"
Private Function MdpTryAngle(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal i As Long, ByVal b As Long, ByRef sBuf As String, ByRef iNext As Long) As Long
	Dim As Long e = i + 1
	Do While e < b AndAlso s[e] <> 62 AndAlso s[e] <> 60 AndAlso Not MdpIsWs(s[e])
		e += 1
	Loop
	If e < b AndAlso s[e] = 62 AndAlso e > i + 1 Then
		Dim As String sInner = Mid(s, i + 2, e - i - 1)
		Dim As Long nColon = InStr(sInner, ":"), nAt = InStr(sInner, "@")
		Dim As Long bUri = nColon >= 3 AndAlso nColon <= 33 AndAlso MdpIsAlpha(sInner[0])
		If bUri Then
			For k As Long = 1 To nColon - 2
				If Not (MdpIsAlnum(sInner[k]) OrElse sInner[k] = 43 OrElse sInner[k] = 46 OrElse sInner[k] = 45) Then bUri = False: Exit For
			Next
		End If
		If bUri OrElse (nAt > 1 AndAlso nAt < Len(sInner) AndAlso nColon = 0) Then
			MdpFlush ctx, sBuf
			If bUri Then
				MdpEmitAutolink ctx, sInner, sInner
			Else
				MdpEmitAutolink ctx, "mailto:" & sInner, sInner
			End If
			iNext = e + 1
			Return True
		End If
	End If
	If (ctx->nFlags And MD_FLAG_NOHTMLSPANS) Then Return False
	If i + 1 >= b Then Return False
	Dim As Long c = s[i + 1]
	If Not (MdpIsAlpha(c) OrElse ((c = 47 OrElse c = 33 OrElse c = 63) AndAlso i + 2 < b AndAlso (MdpIsAlpha(s[i + 2]) OrElse s[i + 2] = 45))) Then Return False
	e = i + 1
	Do While e < b AndAlso s[e] <> 62
		If s[e] = 60 Then Return False
		e += 1
	Loop
	If e >= b Then Return False
	MdpFlush ctx, sBuf
	MdpText ctx, MD_TEXT_HTML, Mid(s, i + 1, e - i + 1)
	iNext = e + 1
	Return True
End Function

'Entity: i is the position of "&". Numeric ones are decoded into the text,
'the named ones go to the renderer as MD_TEXT_ENTITY.
Private Function MdpTryEntity(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal i As Long, ByVal b As Long, ByRef sBuf As String, ByRef iNext As Long) As Long
	Dim As Long j = i + 1
	If j < b AndAlso s[j] = 35 Then
		j += 1
		Dim As Boolean bHex = j < b AndAlso (s[j] = 120 OrElse s[j] = 88)
		If bHex Then j += 1
		Dim As Long nStart = j
		Do While j < b AndAlso IIf(bHex, MdpIsHex(s[j]), MdpIsDigit(s[j])) AndAlso j - nStart < 7
			j += 1
		Loop
		If j = nStart OrElse j >= b OrElse s[j] <> 59 Then Return False
		Dim As ULong cp = IIf(bHex, ValUInt("&H" & Mid(s, nStart + 1, j - nStart)), ValUInt(Mid(s, nStart + 1, j - nStart)))
		sBuf &= MdpUtf8(cp)
		iNext = j + 1
		Return True
	End If
	Do While j < b AndAlso MdpIsAlnum(s[j]) AndAlso j - i < 32
		j += 1
	Loop
	If j = i + 1 OrElse j >= b OrElse s[j] <> 59 Then Return False
	MdpFlush ctx, sBuf
	MdpText ctx, MD_TEXT_ENTITY, Mid(s, i + 1, j - i + 1)
	iNext = j + 1
	Return True
End Function

'http://, https://, ftp:// and www. links without <>
Private Function MdpTryPermissive(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal i As Long, ByVal a As Long, ByVal b As Long, ByRef sBuf As String, ByRef iNext As Long) As Long
	If i > a Then
		Dim As Long p = s[i - 1]
		If Not (MdpIsWs(p) OrElse p = 40 OrElse p = 42 OrElse p = 95 OrElse p = 126) Then Return False
	End If
	Dim As String sHead = LCase(Mid(s, i + 1, 8))
	Dim As Long nPrefix
	Dim As Boolean bWww
	If (ctx->nFlags And MD_FLAG_PERMISSIVEURLAUTOLINKS) AndAlso Left(sHead, 8) = "https://" Then
		nPrefix = 8
	ElseIf (ctx->nFlags And MD_FLAG_PERMISSIVEURLAUTOLINKS) AndAlso (Left(sHead, 7) = "http://") Then
		nPrefix = 7
	ElseIf (ctx->nFlags And MD_FLAG_PERMISSIVEURLAUTOLINKS) AndAlso (Left(sHead, 6) = "ftp://") Then
		nPrefix = 6
	ElseIf (ctx->nFlags And MD_FLAG_PERMISSIVEWWWAUTOLINKS) AndAlso (Left(sHead, 4) = "www.") Then
		nPrefix = 4
		bWww = True
	Else
		Return False
	End If
	Dim As Long j = i + nPrefix
	Do While j < b AndAlso Not MdpIsWs(s[j]) AndAlso s[j] <> 60
		j += 1
	Loop
	'Trailing punctuation and unbalanced ")" are not a part of the link
	Do While j > i + nPrefix
		Dim As Long ch = s[j - 1]
		If ch = 46 OrElse ch = 44 OrElse ch = 58 OrElse ch = 59 OrElse ch = 33 OrElse ch = 63 OrElse ch = 34 OrElse ch = 39 OrElse ch = 42 OrElse ch = 95 OrElse ch = 126 Then
			j -= 1
		ElseIf ch = 41 Then
			Dim As Long nOpen = 0, nClose = 0
			For k As Long = i To j - 1
				If s[k] = 40 Then nOpen += 1
				If s[k] = 41 Then nClose += 1
			Next
			If nClose > nOpen Then j -= 1 Else Exit Do
		Else
			Exit Do
		End If
	Loop
	If j <= i + nPrefix Then Return False
	Dim As String sUrl = Mid(s, i + 1, j - i)
	If bWww AndAlso InStr(nPrefix + 1, sUrl, ".") = 0 Then Return False
	MdpFlush ctx, sBuf
	If bWww Then
		MdpEmitAutolink ctx, "http://" & sUrl, sUrl
	Else
		MdpEmitAutolink ctx, sUrl, sUrl
	End If
	iNext = j
	Return True
End Function

Private Sub MdpInlineRange(ByVal ctx As MdpCtx Ptr, ByRef s As Const String, ByVal a As Long, ByVal b As Long)
	Dim As String sBuf
	Dim As Long i = a, c, n, e, iNext
	Do While i < b AndAlso ctx->nRet = 0
		c = s[i]
		Select Case c
		Case 92 ' \
			If i + 1 < b AndAlso MdpIsPunct(s[i + 1]) Then
				sBuf &= Chr(s[i + 1])
				i += 2
			Else
				sBuf &= "\"
				i += 1
			End If
		Case 2 'hard break
			MdpFlush ctx, sBuf
			MdpText ctx, MD_TEXT_BR, Chr(10)
			i += 1
		Case 10 'soft break
			MdpFlush ctx, sBuf
			MdpText ctx, MD_TEXT_SOFTBR, Chr(10)
			i += 1
		Case 0
			MdpFlush ctx, sBuf
			MdpText ctx, MD_TEXT_NULLCHAR, Chr(0)
			i += 1
		Case 96 ' `
			n = MdpRunLen(s, i, b, 96)
			e = MdpFindCodeClose(s, i + n, b, n)
			If e >= 0 Then
				MdpFlush ctx, sBuf
				Dim As String sCodeText = Mid(s, i + n + 1, e - i - n)
				For k As Long = 0 To Len(sCodeText) - 1
					If sCodeText[k] = 10 OrElse sCodeText[k] = 2 Then sCodeText[k] = 32
				Next
				If Len(sCodeText) >= 2 AndAlso sCodeText[0] = 32 AndAlso sCodeText[Len(sCodeText) - 1] = 32 AndAlso Not MdpIsBlank(sCodeText) Then sCodeText = Mid(sCodeText, 2, Len(sCodeText) - 2)
				MdpEnterSpan ctx, MD_SPAN_CODE
				MdpText ctx, MD_TEXT_CODE, sCodeText
				MdpLeaveSpan ctx, MD_SPAN_CODE
				i = e + n
			Else
				sBuf &= String(n, 96)
				i += n
			End If
		Case 33 ' !
			If i + 1 < b AndAlso s[i + 1] = 91 AndAlso MdpTryLink(ctx, s, i + 1, b, True, sBuf, iNext) Then
				i = iNext
			Else
				sBuf &= "!"
				i += 1
			End If
		Case 91 ' [
			If (ctx->nFlags And MD_FLAG_WIKILINKS) AndAlso i + 1 < b AndAlso s[i + 1] = 91 AndAlso MdpTryWikiLink(ctx, s, i, b, sBuf, iNext) Then
				i = iNext
			ElseIf MdpTryLink(ctx, s, i, b, False, sBuf, iNext) Then
				i = iNext
			Else
				sBuf &= "["
				i += 1
			End If
		Case 60 ' <
			If MdpTryAngle(ctx, s, i, b, sBuf, iNext) Then
				i = iNext
			Else
				sBuf &= "<"
				i += 1
			End If
		Case 38 ' &
			If MdpTryEntity(ctx, s, i, b, sBuf, iNext) Then
				i = iNext
			Else
				sBuf &= "&"
				i += 1
			End If
		Case 42, 95, 126, 61, 94, 43, 124 ' * _ ~ = ^ + |
			If MdpTryEmph(ctx, s, i, a, b, sBuf, iNext) Then
				i = iNext
			Else
				n = MdpRunLen(s, i, b, c)
				sBuf &= String(n, c)
				i += n
			End If
		Case 104, 102, 119, 72, 70, 87 ' h f w
			If (ctx->nFlags And (MD_FLAG_PERMISSIVEURLAUTOLINKS Or MD_FLAG_PERMISSIVEWWWAUTOLINKS)) AndAlso MdpTryPermissive(ctx, s, i, a, b, sBuf, iNext) Then
				i = iNext
			Else
				sBuf &= Chr(c)
				i += 1
			End If
		Case 32, 9
			If (ctx->nFlags And MD_FLAG_COLLAPSEWHITESPACE) = 0 OrElse Len(sBuf) = 0 OrElse sBuf[Len(sBuf) - 1] <> 32 Then sBuf &= " "
			i += 1
		Case Else
			sBuf &= Chr(c)
			i += 1
		End Select
	Loop
	MdpFlush ctx, sBuf
End Sub

Private Sub MdpInline(ByVal ctx As MdpCtx Ptr, ByRef s As Const String)
	MdpInlineRange ctx, s, 0, Len(s)
End Sub

'=============================================================================
' Blocks
'=============================================================================
Declare Sub MdpParseBlocks(ByVal ctx As MdpCtx Ptr, Lines() As String, ByVal nFirst As Long, ByVal nLast As Long, ByVal bTight As Boolean)

'Joins the lines of a paragraph: Chr(10) soft break, Chr(2) hard break
Private Function MdpJoinParagraph(ByVal ctx As MdpCtx Ptr, Lines() As String, ByVal nCount As Long) As String
	Dim As String r, t
	Dim As Long nTrail, nSlash
	For k As Long = 0 To nCount - 1
		t = LTrim(Lines(k), Any !" \t")
		If k < nCount - 1 Then
			nTrail = Len(t) - Len(RTrim(t, Any !" \t"))
			t = RTrim(t, Any !" \t")
			nSlash = 0
			Do While nSlash < Len(t) AndAlso t[Len(t) - 1 - nSlash] = 92
				nSlash += 1
			Loop
			If nSlash Mod 2 = 1 Then
				r &= Left(t, Len(t) - 1) & Chr(2)
			ElseIf nTrail >= 2 OrElse (ctx->nFlags And MD_FLAG_HARD_SOFT_BREAKS) Then
				r &= t & Chr(2)
			Else
				r &= t & Chr(10)
			End If
		Else
			r &= RTrim(t, Any !" \t")
		End If
	Next
	Return r
End Function

Private Function MdpParseList(ByVal ctx As MdpCtx Ptr, Lines() As String, ByVal nFirst As Long, ByVal nLast As Long) As Long
	Dim As Boolean bOrdered, b2
	Dim As ULong nStart, n2
	Dim As Long nMark, nContent, m2, c2
	MdpListMarker(Lines(nFirst), bOrdered, nStart, nMark, nContent)
	Dim As String All()
	Dim As Long nAll = 0, ItemFrom(), ItemTo(), nItems = 0
	Dim As Boolean bLoose, bEnd
	Dim As Long i = nFirst, j, nBlankRun
	Do While i <= nLast
		MdpListMarker(Lines(i), b2, n2, m2, nContent)
		ReDim Preserve ItemFrom(nItems), ItemTo(nItems)
		ItemFrom(nItems) = nAll
		If nContent < Len(Lines(i)) Then
			MdpPush All(), nAll, Mid(Lines(i), nContent + 1)
		Else
			MdpPush All(), nAll, ""
		End If
		j = i + 1
		nBlankRun = 0
		Do While j <= nLast
			Dim As String sl = Lines(j)
			If MdpIsBlank(sl) Then
				MdpPush All(), nAll, ""
				nBlankRun += 1
				j += 1
				Continue Do
			End If
			If MdpIndent(sl) >= nContent Then
				If nBlankRun > 0 Then bLoose = True
				MdpPush All(), nAll, Mid(sl, nContent + 1)
				nBlankRun = 0
				j += 1
				Continue Do
			End If
			If MdpListMarker(sl, b2, n2, m2, c2) AndAlso b2 = bOrdered AndAlso m2 = nMark AndAlso Not MdpIsHr(sl) Then
				If nBlankRun > 0 Then bLoose = True
				Exit Do
			End If
			If nBlankRun = 0 AndAlso Not MdpStartsBlock(ctx, sl) Then
				'Lazy continuation of the paragraph
				MdpPush All(), nAll, LTrim(sl, Any !" \t")
				j += 1
				Continue Do
			End If
			bEnd = True
			Exit Do
		Loop
		'Blank lines at the end belong to no item
		Do While nAll - 1 > ItemFrom(nItems) AndAlso MdpIsBlank(All(nAll - 1))
			nAll -= 1
		Loop
		ItemTo(nItems) = nAll - 1
		nItems += 1
		i = j
		If bEnd Then Exit Do
	Loop
	'A blank line between the blocks of one item makes the list loose too
	'(the blank lines inside a fenced code block are not counted)
	If Not bLoose Then
		For t As Long = 0 To nItems - 1
			Dim As Boolean bFence, bBlank
			Dim As Long fc, fl, fi
			Dim As String fs
			For k As Long = ItemFrom(t) To ItemTo(t)
				If bFence Then
					If MdpFenceClose(All(k), fc, fl) Then bFence = False
				ElseIf MdpFenceOpen(All(k), fc, fl, fs, fi) Then
					bFence = True
				ElseIf MdpIsBlank(All(k)) Then
					bBlank = True
				ElseIf bBlank AndAlso MdpIndent(All(k)) = 0 Then
					bLoose = True
				End If
			Next
		Next
	End If
	Dim As MD_BLOCK_UL_DETAIL dUl
	Dim As MD_BLOCK_OL_DETAIL dOl
	Dim As Any Ptr pList
	Dim As Long nListType
	If bOrdered Then
		dOl.start = nStart
		dOl.is_tight = IIf(bLoose, 0, 1)
		dOl.mark_delimiter = nMark
		pList = @dOl
		nListType = MD_BLOCK_OL
	Else
		dUl.is_tight = IIf(bLoose, 0, 1)
		dUl.mark = nMark
		pList = @dUl
		nListType = MD_BLOCK_UL
	End If
	MdpEnterBlock ctx, nListType, pList
	For t As Long = 0 To nItems - 1
		Dim As String Item()
		Dim As Long nItem = 0
		For k As Long = ItemFrom(t) To ItemTo(t)
			MdpPush Item(), nItem, All(k)
		Next
		Dim As MD_BLOCK_LI_DETAIL dLi
		If (ctx->nFlags And MD_FLAG_TASKLISTS) AndAlso nItem > 0 Then
			Dim As String sFirst = Item(0)
			If Len(sFirst) >= 3 AndAlso sFirst[0] = 91 AndAlso sFirst[2] = 93 AndAlso (sFirst[1] = 32 OrElse sFirst[1] = 120 OrElse sFirst[1] = 88) AndAlso (Len(sFirst) = 3 OrElse sFirst[3] = 32) Then
				dLi.is_task = 1
				dLi.task_mark = sFirst[1]
				Item(0) = Mid(sFirst, 5)
			End If
		End If
		MdpEnterBlock ctx, MD_BLOCK_LI, @dLi
		MdpParseBlocks ctx, Item(), 0, nItem - 1, Not bLoose
		MdpLeaveBlock ctx, MD_BLOCK_LI, @dLi
	Next
	MdpLeaveBlock ctx, nListType, pList
	Return i
End Function

Private Sub MdpEmitTableRow(ByVal ctx As MdpCtx Ptr, Cells() As String, ByVal nCells As Long, Aligns() As Long, ByVal nCols As Long, ByVal nCellType As Long)
	MdpEnterBlock ctx, MD_BLOCK_TR
	For c As Long = 0 To nCols - 1
		Dim As MD_BLOCK_TD_DETAIL d
		d.align = Aligns(c)
		MdpEnterBlock ctx, nCellType, @d
		If c < nCells Then MdpInline ctx, Cells(c)
		MdpLeaveBlock ctx, nCellType, @d
	Next
	MdpLeaveBlock ctx, MD_BLOCK_TR
End Sub

Private Sub MdpParseBlocks(ByVal ctx As MdpCtx Ptr, Lines() As String, ByVal nFirst As Long, ByVal nLast As Long, ByVal bTight As Boolean)
	Dim As Long i = nFirst, j, k, nInd, nLevel, nChar, nLen
	Dim As String s, sContent, sInfo
	Do While i <= nLast AndAlso ctx->nRet = 0
		s = Lines(i)
		If MdpIsBlank(s) Then
			i += 1
			Continue Do
		End If
		nInd = MdpIndent(s)
		'--- Indented code
		If nInd >= 4 AndAlso (ctx->nFlags And MD_FLAG_NOINDENTEDCODEBLOCKS) = 0 Then
			Dim As Long nLastCode = i
			j = i
			Do While j <= nLast
				If MdpIsBlank(Lines(j)) Then
				ElseIf MdpIndent(Lines(j)) >= 4 Then
					nLastCode = j
				Else
					Exit Do
				End If
				j += 1
			Loop
			Dim As MD_BLOCK_CODE_DETAIL dCode
			MdpEnterBlock ctx, MD_BLOCK_CODE, @dCode
			For k = i To nLastCode
				MdpText ctx, MD_TEXT_CODE, Mid(Lines(k), 5) & Chr(10)
			Next
			MdpLeaveBlock ctx, MD_BLOCK_CODE, @dCode
			i = nLastCode + 1
			Continue Do
		End If
		'--- Fenced code
		Dim As Long nFenceInd
		If MdpFenceOpen(s, nChar, nLen, sInfo, nFenceInd) Then
			j = i + 1
			Do While j <= nLast AndAlso Not MdpFenceClose(Lines(j), nChar, nLen)
				j += 1
			Loop
			Dim As MdpAttr aInfo, aLang
			aInfo.sText = sInfo
			Dim As Long nSp = InStr(sInfo, " ")
			If nSp > 0 Then aLang.sText = Left(sInfo, nSp - 1) Else aLang.sText = sInfo
			Dim As MD_BLOCK_CODE_DETAIL dFence
			MdpSetAttr dFence.info, aInfo
			MdpSetAttr dFence.lang, aLang
			dFence.fence_char = nChar
			MdpEnterBlock ctx, MD_BLOCK_CODE, @dFence
			For k = i + 1 To IIf(j - 1 < nLast, j - 1, nLast)
				Dim As String sl = Lines(k)
				Dim As Long nStrip = MdpIndent(sl)
				If nStrip > nFenceInd Then nStrip = nFenceInd
				MdpText ctx, MD_TEXT_CODE, Mid(sl, nStrip + 1) & Chr(10)
			Next
			MdpLeaveBlock ctx, MD_BLOCK_CODE, @dFence
			i = j + 1
			Continue Do
		End If
		'--- ATX heading
		If MdpAtx(ctx, s, nLevel, sContent) Then
			Dim As MD_BLOCK_H_DETAIL dH
			dH.level = nLevel
			MdpEnterBlock ctx, MD_BLOCK_H, @dH
			MdpInline ctx, sContent
			MdpLeaveBlock ctx, MD_BLOCK_H, @dH
			i += 1
			Continue Do
		End If
		'--- Thematic break
		If MdpIsHr(s) Then
			MdpEnterBlock ctx, MD_BLOCK_HR
			MdpLeaveBlock ctx, MD_BLOCK_HR
			i += 1
			Continue Do
		End If
		'--- Block quote
		Dim As String sq
		If MdpQuoteStrip(s, sq) Then
			Dim As String Q()
			Dim As Long nQ = 0
			j = i
			Do While j <= nLast
				If MdpQuoteStrip(Lines(j), sq) Then
					MdpPush Q(), nQ, sq
				ElseIf Not MdpIsBlank(Lines(j)) AndAlso nQ > 0 AndAlso Not MdpIsBlank(Q(nQ - 1)) AndAlso Not MdpStartsBlock(ctx, Lines(j)) Then
					MdpPush Q(), nQ, Lines(j) 'lazy continuation
				Else
					Exit Do
				End If
				j += 1
			Loop
			MdpEnterBlock ctx, MD_BLOCK_QUOTE
			MdpParseBlocks ctx, Q(), 0, nQ - 1, False
			MdpLeaveBlock ctx, MD_BLOCK_QUOTE
			i = j
			Continue Do
		End If
		'--- List
		Dim As Boolean bOrdered
		Dim As ULong nStart
		Dim As Long nMark, nContent
		If MdpListMarker(s, bOrdered, nStart, nMark, nContent) Then
			i = MdpParseList(ctx, Lines(), i, nLast)
			Continue Do
		End If
		'--- HTML block
		If (ctx->nFlags And MD_FLAG_NOHTMLBLOCKS) = 0 AndAlso MdpHtmlStart(s) Then
			MdpEnterBlock ctx, MD_BLOCK_HTML
			Do While i <= nLast AndAlso Not MdpIsBlank(Lines(i))
				MdpText ctx, MD_TEXT_HTML, Lines(i) & Chr(10)
				i += 1
			Loop
			MdpLeaveBlock ctx, MD_BLOCK_HTML
			Continue Do
		End If
		'--- Table
		If (ctx->nFlags And MD_FLAG_TABLES) AndAlso i < nLast AndAlso InStr(s, "|") > 0 Then
			Dim As Long Aligns()
			Dim As String Head()
			Dim As Long nCols = MdpDelimRow(Lines(i + 1), Aligns())
			If nCols > 0 AndAlso MdpSplitRow(s, Head()) = nCols Then
				j = i + 2
				Do While j <= nLast AndAlso Not MdpIsBlank(Lines(j)) AndAlso InStr(Lines(j), "|") > 0 AndAlso Not MdpStartsBlock(ctx, Lines(j))
					j += 1
				Loop
				Dim As MD_BLOCK_TABLE_DETAIL dTable
				dTable.col_count = nCols
				dTable.head_row_count = 1
				dTable.body_row_count = j - i - 2
				MdpEnterBlock ctx, MD_BLOCK_TABLE, @dTable
				MdpEnterBlock ctx, MD_BLOCK_THEAD
				MdpEmitTableRow ctx, Head(), nCols, Aligns(), nCols, MD_BLOCK_TH
				MdpLeaveBlock ctx, MD_BLOCK_THEAD
				If j > i + 2 Then
					MdpEnterBlock ctx, MD_BLOCK_TBODY
					For k = i + 2 To j - 1
						Dim As String Row()
						Dim As Long nCells = MdpSplitRow(Lines(k), Row())
						MdpEmitTableRow ctx, Row(), nCells, Aligns(), nCols, MD_BLOCK_TD
					Next
					MdpLeaveBlock ctx, MD_BLOCK_TBODY
				End If
				MdpLeaveBlock ctx, MD_BLOCK_TABLE, @dTable
				i = j
				Continue Do
			End If
		End If
		'--- Paragraph (or setext heading)
		Dim As String P()
		Dim As Long nP = 0, nSetext = 0
		j = i
		Do While j <= nLast
			Dim As String sl = Lines(j)
			If MdpIsBlank(sl) Then Exit Do
			If j > i Then
				If MdpIndent(sl) <= 3 Then
					Dim As String tt = Trim(sl, Any !" \t")
					If Len(tt) > 0 AndAlso tt = String(Len(tt), 61) Then
						nSetext = 1
						j += 1
						Exit Do
					End If
					If Len(tt) > 0 AndAlso tt = String(Len(tt), 45) Then
						nSetext = 2
						j += 1
						Exit Do
					End If
				End If
				If MdpStartsBlock(ctx, sl) Then Exit Do
			End If
			MdpPush P(), nP, sl
			j += 1
		Loop
		Dim As String sPara = MdpJoinParagraph(ctx, P(), nP)
		If nSetext Then
			Dim As MD_BLOCK_H_DETAIL dSet
			dSet.level = nSetext
			MdpEnterBlock ctx, MD_BLOCK_H, @dSet
			MdpInline ctx, sPara
			MdpLeaveBlock ctx, MD_BLOCK_H, @dSet
		ElseIf bTight Then
			MdpInline ctx, sPara
		Else
			MdpEnterBlock ctx, MD_BLOCK_P
			MdpInline ctx, sPara
			MdpLeaveBlock ctx, MD_BLOCK_P
		End If
		i = j
	Loop
End Sub

'=============================================================================
' Public
'=============================================================================
Function md_parse(ByVal pText As Const ZString Ptr, ByVal nSize As ULong, ByVal pParser As Const MD_PARSER Ptr, ByVal pUserData As Any Ptr) As Long
	If pParser = 0 Then Return -1
	Dim As MdpCtx ctx
	ctx.pParser = pParser
	ctx.pUser = pUserData
	ctx.nFlags = pParser->flags
	'--- Lines (CR and CRLF too), tabs expanded
	Dim As String Lines(), sLine
	Dim As Long nLines = 0, nStart = 0
	Dim As UByte Ptr p = Cast(UByte Ptr, pText)
	If p <> 0 Then
		For k As Long = 0 To nSize
			If k = nSize OrElse p[k] = 10 OrElse p[k] = 13 Then
				If k = nSize AndAlso k = nStart AndAlso nLines > 0 Then Exit For
				sLine = String(k - nStart, 0)
				If k > nStart Then Fb_MemCopy(sLine[0], p[nStart], k - nStart)
				MdpPush Lines(), nLines, MdpExpandTabs(sLine)
				If k < nSize AndAlso p[k] = 13 AndAlso k + 1 < nSize AndAlso p[k + 1] = 10 Then k += 1
				nStart = k + 1
			End If
		Next
	End If
	'--- Link reference definitions (outside of the code blocks; a definition
	'    cannot interrupt a paragraph)
	Dim As Boolean bFence, bCanDef = True
	Dim As Long fc, fl, fi
	Dim As String fs
	For k As Long = 0 To nLines - 1
		If bFence Then
			If MdpFenceClose(Lines(k), fc, fl) Then bFence = False
			bCanDef = False
		ElseIf MdpFenceOpen(Lines(k), fc, fl, fs, fi) Then
			bFence = True
			bCanDef = False
		ElseIf MdpIsBlank(Lines(k)) Then
			bCanDef = True
		ElseIf bCanDef AndAlso MdpParseRefDef(@ctx, Lines(k)) Then
			Lines(k) = ""
		Else
			bCanDef = False
		End If
	Next
	MdpEnterBlock @ctx, MD_BLOCK_DOC
	MdpParseBlocks @ctx, Lines(), 0, nLines - 1, False
	MdpLeaveBlock @ctx, MD_BLOCK_DOC
	Return ctx.nRet
End Function
