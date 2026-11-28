'###############################################################################
'#  Barcode.bas - 1D barcode symbology encoders (Code39/Code128/EAN13/EAN8)    #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Pure FreeBASIC implementation (no GDI), shared by the QRCode control       #
'###############################################################################

#include once "Barcode.bi"

Namespace My.Sys.Drawing
	'=====================================================================
	' Code 39：每字符 9 元素（0,2,4,6,8 为条），n=1 模块、w=3 模块，恰 3 宽
	'=====================================================================
	Private Const CODE39_CHARSET As String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. $/+%*"

	'FB 无 Const 数组：表以 "|" 连接的单条常量串存放，pvInitTables 拆入共享数组
	Private Const CODE39_TABLE As String = _
		"nnnwwnwnn|wnnwnnnnw|nnwwnnnnw|wnwwnnnnn|nnnwwnnnw|" & _
		"wnnwwnnnn|nnwwwnnnn|nnnwnnwnw|wnnwnnwnn|nnwwnnwnn|" & _
		"wnnnnwnnw|nnwnnwnnw|wnwnnwnnn|nnnnwwnnw|wnnnwwnnn|" & _
		"nnwnwwnnn|nnnnnwwnw|wnnnnwwnn|nnwnnwwnn|nnnnwwwnn|" & _
		"wnnnnnnww|nnwnnnnww|wnwnnnnwn|nnnnwnnww|wnnnwnnwn|" & _
		"nnwnwnnwn|nnnnnnwww|wnnnnnwwn|nnwnnnwwn|nnnnwnwwn|" & _
		"wwnnnnnnw|nwwnnnnnw|wwwnnnnnn|nwnnwnnnw|wwnnwnnnn|" & _
		"nwwnwnnnn|nwnnnnwnw|wwnnnnwnn|nwwnnnwnn|nwnwnwnnn|" & _
		"nwnwnnnwn|nwnnnwnwn|nnnwnwnwn|nwnnwnwnn"

	'=====================================================================
	' Code 128：值 0..105 各 6 元素共 11 模块，106 为终止符（7 元素 13 模块）
	'=====================================================================
	Private Const CODE128_TABLE As String = _
		"212222|222122|222221|121223|121322|131222|122213|122312|132212|221213|" & _
		"221312|231212|112232|122132|122231|113222|123122|123221|223211|221132|" & _
		"221231|213212|223112|312131|311222|321122|321221|312212|322112|322211|" & _
		"212123|212321|232121|111323|131123|131321|112313|132113|132311|211313|" & _
		"231113|231311|112133|112331|132131|113123|113321|133121|313121|211331|" & _
		"231131|213113|213311|213131|311123|311321|331121|312113|312311|332111|" & _
		"314111|221411|431111|111224|111422|121124|121421|141122|141221|112214|" & _
		"112412|122114|122411|142112|142211|241211|221114|413111|241112|134111|" & _
		"111242|121142|121241|114212|124112|124211|411212|421112|421211|212141|" & _
		"214121|412121|111143|111341|131141|114113|114311|411113|411311|113141|" & _
		"114131|311141|411131|211412|211214|211232|2331112"

	'=====================================================================
	' EAN-13 / EAN-8：L(GS1 奇集)/G(偶集)/R(右集) 七位编码与首字符奇偶模板
	'=====================================================================
	Private Const EAN_L_TABLE As String = _
		"0001101|0011001|0010011|0111101|0100011|0110001|0101111|0111011|0110111|0001011"

	Private Const EAN_G_TABLE As String = _
		"0100111|0110011|0011011|0100001|0011101|0111001|0000101|0010001|0001001|0010111"

	Private Const EAN_R_TABLE As String = _
		"1110010|1100110|1101100|1000010|1011100|1001110|1010000|1000100|1001000|1110100"

	Private Const EAN13_PARITY_TABLE As String = _
		"LLLLLL|LLGLGG|LLGGLG|LLGGGL|LGLLGG|LGGLLG|LGGGLL|LGLGLG|LGLGGL|LGGLGL"

	Dim Shared CODE39_PATTERNS(0 To 43)   As String
	Dim Shared CODE128_PATTERNS(0 To 106) As String
	Dim Shared EAN_LCODES(0 To 9)         As String
	Dim Shared EAN_GCODES(0 To 9)         As String
	Dim Shared EAN_RCODES(0 To 9)         As String
	Dim Shared EAN13_PARITY(0 To 9)       As String

	Private Sub pvSplitTable(ByRef sData As String, aTarget() As String)
		Dim As Long nIdx = 0, nStart = 1, nFound = 0
		Do
			nFound = InStr(nStart, sData, "|")
			If nFound > 0 Then
				aTarget(nIdx) = Mid(sData, nStart, nFound - nStart)
			Else
				aTarget(nIdx) = Mid(sData, nStart)
			End If
			nIdx += 1
			If nFound = 0 Then Exit Do
			nStart = nFound + 1
		Loop
	End Sub

	Private Sub pvInitTables()
		If Len(CODE39_PATTERNS(43)) > 0 Then Return
		pvSplitTable(CODE39_TABLE, CODE39_PATTERNS())
		pvSplitTable(CODE128_TABLE, CODE128_PATTERNS())
		pvSplitTable(EAN_L_TABLE, EAN_LCODES())
		pvSplitTable(EAN_G_TABLE, EAN_GCODES())
		pvSplitTable(EAN_R_TABLE, EAN_RCODES())
		pvSplitTable(EAN13_PARITY_TABLE, EAN13_PARITY())
	End Sub

	'--- BMP 头字节写入辅助（本机 fbc 构建对混合 UShort/UInteger 的 Field=1
	'    紧凑对齐不生效，且 Chr(0) 返回空串，故按字节指针直接写入）
	Private Sub pvBaPoke32(ByVal pBase As UByte Ptr, ByVal lOffset As Long, ByVal lValue As Long)
		pBase[lOffset + 0] = CUByte(lValue And &HFF)
		pBase[lOffset + 1] = CUByte((lValue Shr 8) And &HFF)
		pBase[lOffset + 2] = CUByte((lValue Shr 16) And &HFF)
		pBase[lOffset + 3] = CUByte((lValue Shr 24) And &HFF)
	End Sub

	'=====================================================================
	' 内部辅助
	'=====================================================================
	Private Function pvAllDigits(ByRef sText As String) As Boolean
		If Len(sText) = 0 Then Return False
		For nIdx As Long = 1 To Len(sText)
			Dim nChar As Long = Asc(sText, nIdx)
			If nChar < 48 OrElse nChar > 57 Then Return False
		Next
		Return True
	End Function

	Private Function pvDigitRun(ByRef sData As String, ByVal nPos As Long) As Long
		Dim nCount As Long = 0
		Do While nPos + nCount <= Len(sData)
			Dim nChar As Long = Asc(sData, nPos + nCount)
			If nChar < 48 OrElse nChar > 57 Then Exit Do
			nCount += 1
		Loop
		Return nCount
	End Function

	'--- 追加一段 nWidth 宽的条/空
	Private Sub pvAppendRun(aModules() As UByte, ByRef lModuleCount As Long, ByVal nWidth As Long, ByVal bDark As Boolean)
		If nWidth <= 0 Then Exit Sub
		Dim nOld As Long = lModuleCount
		lModuleCount += nWidth
		If UBound(aModules) < lModuleCount - 1 Then
			ReDim Preserve aModules(0 To lModuleCount + 63)
		End If
		For nIdx As Long = nOld To lModuleCount - 1
			aModules(nIdx) = IIf(bDark, 1, 0)
		Next
	End Sub

	'--- 追加一个编码图案：sPat 中数字为宽度，奇数位(1起)为条、偶数位为空
	Private Sub pvAppendPattern(aModules() As UByte, ByRef lModuleCount As Long, ByRef sPat As String)
		For nIdx As Long = 1 To Len(sPat)
			pvAppendRun(aModules(), lModuleCount, Asc(sPat, nIdx) - 48, (nIdx And 1) = 1)
		Next
	End Sub

	'--- 追加 EAN 二进制模块串：'1'=条 '0'=空，每字符 1 模块
	Private Sub pvAppendBinary(aModules() As UByte, ByRef lModuleCount As Long, ByRef sPat As String)
		For nIdx As Long = 1 To Len(sPat)
			pvAppendRun(aModules(), lModuleCount, 1, Mid(sPat, nIdx, 1) = "1")
		Next
	End Sub

	'--- Code39 的 n/w 图案转 "1"/"3" 宽度串后追加
	Private Sub pvAppendCode39Pattern(aModules() As UByte, ByRef lModuleCount As Long, ByVal nCharIdx As Long)
		Dim sPat As String = CODE39_PATTERNS(nCharIdx)
		Dim sWidths As String
		For nIdx As Long = 1 To 9
			If Mid(sPat, nIdx, 1) = "w" Then sWidths &= "3" Else sWidths &= "1"
		Next
		pvAppendPattern(aModules(), lModuleCount, sWidths)
	End Sub

	'=====================================================================
	' Code 39
	'=====================================================================
	Private Function pvBarcodeCode39(ByRef sData As String, aModules() As UByte, ByRef lModuleCount As Long, _
		ByRef sDisplay As String, ByRef sError As String) As Boolean
		Dim sUpper As String = UCase(sData)
		If Len(sUpper) = 0 Then
			sError = "Code39：输入为空"
			Return False
		End If
		For nIdx As Long = 1 To Len(sUpper)
			If InStr(CODE39_CHARSET, Mid(sUpper, nIdx, 1)) = 0 Then
				sError = "Code39：不支持的字符 """ & Mid(sUpper, nIdx, 1) & """"
				Return False
			End If
		Next
		lModuleCount = 0
		Dim sAll As String = "*" & sUpper & "*"
		For nIdx As Long = 1 To Len(sAll)
			If nIdx > 1 Then pvAppendRun(aModules(), lModuleCount, 1, False)   ' 字符间隔 1 窄空
			pvAppendCode39Pattern(aModules(), lModuleCount, InStr(CODE39_CHARSET, Mid(sAll, nIdx, 1)) - 1)
		Next
		sDisplay = sUpper
		Return True
	End Function

	'=====================================================================
	' Code 128（B 子集 + 数字段自动切 C）
	'=====================================================================
	Private Function pvBarcodeCode128(ByRef sData As String, aModules() As UByte, ByRef lModuleCount As Long, _
		ByRef sDisplay As String, ByRef sError As String) As Boolean
		Dim nLen As Long = Len(sData)
		If nLen = 0 Then
			sError = "Code128：输入为空"
			Return False
		End If
		For nIdx As Long = 1 To nLen
			Dim nChar As Long = Asc(sData, nIdx)
			If nChar < 32 OrElse nChar > 126 Then
				sError = "Code128：仅支持可打印 ASCII 字符"
				Return False
			End If
		Next
		Dim aSyms(0 To nLen + 3) As Long
		Dim nSymCount As Long = 0
		Dim nSum As Long = 0
		Dim bInC As Boolean
		Dim nIdx As Long = 1
		If pvDigitRun(sData, 1) >= 4 Then
			aSyms(0) = 105                                                     ' StartC
			nSymCount = 1
			bInC = True
		Else
			aSyms(0) = 104                                                     ' StartB
			nSymCount = 1
			bInC = False
		End If
		Dim nPos As Long = 0                                                   ' 校验位置乘子（Start 为 0）
		Do While nIdx <= nLen
			Dim nRun As Long = pvDigitRun(sData, nIdx)
			Dim nVal As Long
			If bInC Then
				If nRun >= 2 Then
					nVal = (Asc(sData, nIdx) - 48) * 10 + (Asc(sData, nIdx + 1) - 48)
					aSyms(nSymCount) = nVal
					nSum += nVal * nPos
					nSymCount += 1
					nPos += 1
					nIdx += 2
				Else
					aSyms(nSymCount) = 100                                     ' 切回 CodeB
					nSum += 100 * nPos
					nSymCount += 1
					nPos += 1
					bInC = False
				End If
			Else
				If nRun >= 4 Then
					aSyms(nSymCount) = 99                                      ' 切到 CodeC
					nSum += 99 * nPos
					nSymCount += 1
					nPos += 1
					bInC = True
				Else
					nVal = Asc(sData, nIdx) - 32                               ' CodeB：ASCII32..126
					aSyms(nSymCount) = nVal
					nSum += nVal * nPos
					nSymCount += 1
					nPos += 1
					nIdx += 1
				End If
			End If
		Loop
		aSyms(nSymCount) = nSum Mod 103                                        ' 校验符
		nSymCount += 1
		aSyms(nSymCount) = 106                                                 ' 终止符
		nSymCount += 1
		lModuleCount = 0
		For nIdx = 0 To nSymCount - 1
			pvAppendPattern(aModules(), lModuleCount, CODE128_PATTERNS(aSyms(nIdx)))
		Next
		sDisplay = sData
		Return True
	End Function

	'=====================================================================
	' EAN-13 / EAN-8
	'=====================================================================
	Private Function pvBarcodeEan(ByRef sData As String, ByVal bEAN8 As Boolean, aModules() As UByte, ByRef lModuleCount As Long, _
		aGuard() As UByte, ByRef lGuardCount As Long, ByRef sDisplay As String, ByRef sError As String) As Boolean
		If Not pvAllDigits(sData) Then
			sError = IIf(bEAN8, "EAN-8", "EAN-13") & "：必须全为数字"
			Return False
		End If
		Dim nLen As Long = Len(sData)
		Dim nNeed As Long = IIf(bEAN8, 7, 12)
		Dim sCore As String
		Dim nCheck As Long
		If nLen = nNeed Then
			sCore = sData
			nCheck = BarcodeEanChecksum(sCore)
		ElseIf nLen = nNeed + 1 Then
			sCore = Mid(sData, 1, nNeed)
			nCheck = BarcodeEanChecksum(sCore)
			If (Asc(sData, nLen) - 48) <> nCheck Then
				sError = IIf(bEAN8, "EAN-8", "EAN-13") & "：校验位错误（应为 " & nCheck & "）"
				Return False
			End If
		Else
			sError = IIf(bEAN8, "EAN-8", "EAN-13") & "：需要 " & nNeed & " 或 " & (nNeed + 1) & " 位数字"
			Return False
		End If
		lModuleCount = 0
		'--- 起始护栏 101
		pvAppendBinary(aModules(), lModuleCount, "101")
		If bEAN8 Then
			For nIdx As Long = 1 To 4
				pvAppendBinary(aModules(), lModuleCount, EAN_LCODES(Asc(sCore, nIdx) - 48))
			Next
			'--- 中间护栏 01010
			pvAppendBinary(aModules(), lModuleCount, "01010")
			For nIdx As Long = 1 To 3                                          ' 右侧 3 位 + 校验位全 R 集
				pvAppendBinary(aModules(), lModuleCount, EAN_RCODES(Asc(sCore, 4 + nIdx) - 48))
			Next
			pvAppendBinary(aModules(), lModuleCount, EAN_RCODES(nCheck))
		Else
			Dim sParity As String = EAN13_PARITY(Asc(sCore, 1) - 48)
			For nIdx As Long = 2 To 7                                          ' 左侧 6 位按首字符奇偶模板
				If Mid(sParity, nIdx - 1, 1) = "L" Then
					pvAppendBinary(aModules(), lModuleCount, EAN_LCODES(Asc(sCore, nIdx) - 48))
				Else
					pvAppendBinary(aModules(), lModuleCount, EAN_GCODES(Asc(sCore, nIdx) - 48))
				End If
			Next
			'--- 中间护栏 01010
			pvAppendBinary(aModules(), lModuleCount, "01010")
			For nIdx As Long = 8 To 12                                         ' 右侧 5 位 + 校验位全 R 集
				pvAppendBinary(aModules(), lModuleCount, EAN_RCODES(Asc(sCore, nIdx) - 48))
			Next
			pvAppendBinary(aModules(), lModuleCount, EAN_RCODES(nCheck))
		End If
		'--- 终止护栏 101
		pvAppendBinary(aModules(), lModuleCount, "101")
		'--- 护栏模块索引（条向下加长）
		ReDim aGuard(0 To 10)
		Dim nEndStart As Long = lModuleCount - 3
		Dim nCenterStart As Long = IIf(bEAN8, 31, 45)
		For nIdx As Long = 0 To 2
			aGuard(nIdx) = CUByte(nIdx)
			aGuard(8 + nIdx) = CUByte(nEndStart + nIdx)
		Next
		For nIdx As Long = 0 To 4
			aGuard(3 + nIdx) = CUByte(nCenterStart + nIdx)
		Next
		lGuardCount = 11
		If bEAN8 Then
			sDisplay = Mid(sCore, 1, 4) & " " & Mid(sCore, 5, 4) & nCheck
		Else
			sDisplay = Mid(sCore, 1, 1) & " " & Mid(sCore, 2, 6) & " " & Mid(sCore, 8, 5) & nCheck
		End If
		Return True
	End Function

	'=====================================================================
	' 公共 API
	'=====================================================================
	Function BarcodeEanChecksum(ByRef sDigits As String) As Long
		Dim nLen As Long = Len(sDigits)
		Dim nSum As Long = 0
		For nIdx As Long = 1 To nLen
			Dim nWeight As Long
			If nLen = 7 Then                                                   ' EAN-8：3,1,3,1,3,1,3
				nWeight = IIf((nIdx And 1) = 1, 3, 1)
			Else                                                               ' EAN-13：1,3,1,3,...
				nWeight = IIf((nIdx And 1) = 1, 1, 3)
			End If
			nSum += (Asc(sDigits, nIdx) - 48) * nWeight
		Next
		Return (10 - (nSum Mod 10)) Mod 10
	End Function

	Function BarcodeEncode(ByRef sData As String, ByVal eSym As BarcodeSymbology, _
		aModules() As UByte, ByRef lModuleCount As Long, _
		aGuard() As UByte, ByRef lGuardCount As Long, _
		ByRef sDisplay As String, ByRef sError As String) As Boolean
		pvInitTables()
		lModuleCount = 0
		lGuardCount = 0
		sDisplay = ""
		sError = ""
		ReDim aModules(0 To 63)
		ReDim aGuard(0 To 0)
		Select Case eSym
		Case BarcodeSym_QRCODE
			sError = "二维码请使用 QRCodegenEncode"
			Return False
		Case BarcodeSym_CODE39
			Return pvBarcodeCode39(sData, aModules(), lModuleCount, sDisplay, sError)
		Case BarcodeSym_CODE128
			Return pvBarcodeCode128(sData, aModules(), lModuleCount, sDisplay, sError)
		Case BarcodeSym_EAN13
			Return pvBarcodeEan(sData, False, aModules(), lModuleCount, aGuard(), lGuardCount, sDisplay, sError)
		Case BarcodeSym_EAN8
			Return pvBarcodeEan(sData, True, aModules(), lModuleCount, aGuard(), lGuardCount, sDisplay, sError)
		Case Else
			sError = "未知码制"
			Return False
		End Select
	End Function

	'--- 保存为 24 位 BMP 文件（仅条与护栏，不含文字）
	Function BarcodeSaveBmp(ByRef sFileName As String, ByRef sData As String, ByVal eSym As BarcodeSymbology, _
		ByVal lModuleSize As Long, _
		ByVal lBarHeight As Long, _
		ByVal lMargin As Long, _
		ByVal lForeColor As Long, _
		ByVal lBackColor As Long) As Boolean
		Dim aModules() As UByte
		Dim aGuard() As UByte
		Dim As Long lModuleCount, lGuardCount
		Dim As String sDisplay, sError
		If Not BarcodeEncode(sData, eSym, aModules(), lModuleCount, aGuard(), lGuardCount, sDisplay, sError) Then Return False
		If lModuleSize <= 0 OrElse lBarHeight <= 0 OrElse lMargin < 0 Then Return False
		Dim lGuardExtra As Long = 0
		If lGuardCount > 0 Then lGuardExtra = lModuleSize * 5
		Dim lImgW As Long = (lModuleCount + 2 * lMargin) * lModuleSize
		Dim lImgH As Long = lBarHeight + lGuardExtra
		Dim lStride As Long = (lImgW * 3 + 3) And Not 3
		'--- 护栏标记
		Dim bIsGuard(0 To lModuleCount - 1) As UByte
		For nIdx As Long = 0 To lGuardCount - 1
			bIsGuard(aGuard(nIdx)) = 1
		Next
		'--- 颜色（&HBBGGRR -> R/G/B）
		Dim As UByte fgR = CUByte(CUInt(lForeColor) And &HFF)
		Dim As UByte fgG = CUByte((CUInt(lForeColor) Shr 8) And &HFF)
		Dim As UByte fgB = CUByte((CUInt(lForeColor) Shr 16) And &HFF)
		Dim As UByte bkgR = CUByte(CUInt(lBackColor) And &HFF)
		Dim As UByte bkgG = CUByte((CUInt(lBackColor) Shr 8) And &HFF)
		Dim As UByte bkgB = CUByte((CUInt(lBackColor) Shr 16) And &HFF)
		Dim sPixels As String = String(lStride * lImgH, 0)
		Dim sLine As String = String(lStride, 0)
		Dim pLine As UByte Ptr = CPtr(UByte Ptr, StrPtr(sLine))
		For nRow As Long = 0 To lImgH - 1
			Dim lPixX As Long = 0
			For nZone As Long = 0 To 2                                         ' 左静区 / 条码 / 右静区
				Dim nFrom As Long, nTo As Long
				Select Case nZone
				Case 0: nFrom = -lMargin          : nTo = -1
				Case 1: nFrom = 0                 : nTo = lModuleCount - 1
				Case 2: nFrom = lModuleCount      : nTo = lModuleCount + lMargin - 1
				End Select
				For nMod As Long = nFrom To nTo
					Dim bDark As Boolean = False
					If nMod >= 0 AndAlso nMod < lModuleCount Then
						If aModules(nMod) <> 0 Then
							bDark = True
							If bIsGuard(nMod) <> 0 Then bDark = (nRow < lBarHeight + lGuardExtra)
						End If
					End If
					Dim As UByte cR, cG, cB
					If bDark Then
						cR = fgR : cG = fgG : cB = fgB
					Else
						cR = bkgR : cG = bkgG : cB = bkgB
					End If
					For nRep As Long = 0 To lModuleSize - 1
						pLine[lPixX * 3 + 0] = cB
						pLine[lPixX * 3 + 1] = cG
						pLine[lPixX * 3 + 2] = cR
						lPixX += 1
					Next
				Next
			Next
			Mid(sPixels, nRow * lStride + 1, lStride) = sLine
		Next
		'--- 写 BMP（底向上）；54 字节头按字节指针写入
		Dim lDataSize As Long = lStride * lImgH
		Dim sHdr As String = String(54, 0)
		Dim pHdr As UByte Ptr = CPtr(UByte Ptr, StrPtr(sHdr))
		pHdr[0] = &H42 : pHdr[1] = &H4D                                   ' "BM"
		pvBaPoke32(pHdr, 2, 54 + lDataSize)                               ' bfSize
		pvBaPoke32(pHdr, 10, 54)                                          ' bfOffBits（6..9 保留为 0）
		pvBaPoke32(pHdr, 14, 40)                                          ' biSize
		pvBaPoke32(pHdr, 18, lImgW)                                       ' biWidth
		pvBaPoke32(pHdr, 22, lImgH)                                       ' biHeight（正数 = 底向上）
		pHdr[26] = 1 : pHdr[27] = 0                                       ' biPlanes
		pHdr[28] = 24 : pHdr[29] = 0                                      ' biBitCount
		pvBaPoke32(pHdr, 30, 0)                                           ' biCompression = BI_RGB
		pvBaPoke32(pHdr, 34, lDataSize)                                   ' biSizeImage（38..53 其余字段为 0）
		Dim nFile As Integer = FreeFile
		If Open(sFileName For Binary Access Write As #nFile) <> 0 Then Return False
		Put #nFile, , sHdr
		Dim sRow As String
		For nRow As Long = lImgH - 1 To 0 Step -1
			sRow = Mid(sPixels, nRow * lStride + 1, lStride)
			Put #nFile, , sRow
		Next
		Close #nFile
		Return True
	End Function
End Namespace
