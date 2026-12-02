'###############################################################################
'#  MarkdownRTF.bas - Markdown -> RTF renderer built on MdParser              #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  See also: Fast, compact, dependency-free Markdown parser for C.            #
'#       https://github.com/mity/md4c                                          #
'###############################################################################

#include once "MarkdownRTF.bi"

Namespace My.Sys.Drawing
	'=====================================================================
	' 渲染器状态（md4c 回调经 userdata 传递）
	'=====================================================================
	Private Type MdRtfState
		sRtf           As String          ' 累积 RTF（UTF-8 字节级，最终经 FromUtf8 转 WString）
		sSource        As String          ' UTF-8 源串（href/src 切片用）
		sFontName      As String
		sImageBase     As String          ' 图片相对路径基准目录
		nBaseFs        As Long            ' 正文半点字号
		nListDepth     As Long            ' 列表嵌套层级（0 = 无）
		nQuoteDepth    As Long            ' 引用嵌套层级
		nListKind(0 To 15) As Long        ' 各层列表类型：1=UL 2=OL
		nOlCount(0 To 15)  As Long        ' 各层 OL 计数器
		nCols          As Long            ' 表格列数
		bInHead        As Long            ' 当前在表头行
		bInCell        As Long            ' 当前在表格单元格
		sRow           As String          ' 当前 TR 累积（含 \trowd\cellx 前缀）
		sCell          As String          ' 当前单元格累积
		bInLi          As Long            ' 当前在列表项（其内 P 不再重置段落）
		nCellStart     As Long            ' start of the text of the current cell in sRtf
		bInCodeBlock   As Long            ' 代码块内（\n -> \line）
		bInImage       As Long            ' 图片已嵌入（抑制 alt 文本回调）
	End Type

	'=====================================================================
	' 输出辅助
	'=====================================================================
	'--- 缩进前缀（列表 + 引用）
	Private Function MdRtfIndent(st As MdRtfState Ptr) As String
		Dim nInd As Long = 360 * (st->nListDepth + st->nQuoteDepth)
		If nInd > 0 Then
			Return "\li" & nInd & "\fi-360 "
		End If
		Return ""
	End Function

	'--- 当前段落属性（每次块级输出前重置）
	Private Function MdRtfPara(st As MdRtfState Ptr) As String
		Return "\pard" & MdRtfIndent(st) & "\fs" & st->nBaseFs & " "
	End Function

	'=====================================================================
	' 文本转义（字节级：UTF-8 多字节序列不含 ASCII，逐字节安全）
	'=====================================================================
	Private Sub MdRtfEmitEscaped(st As MdRtfState Ptr, ByVal pBytes As Const ZString Ptr, ByVal nSize As ULong)
		If pBytes = 0 OrElse nSize = 0 Then Exit Sub
		Dim sChunk As String = Mid(*pBytes, 1, nSize)
		Dim nIdx As Long
		Dim c As String
		For nIdx = 1 To Len(sChunk)
			c = Mid(sChunk, nIdx, 1)
			Select Case c
			Case "\": st->sRtf &= "\\"
			Case "{": st->sRtf &= "\{"
			Case "}": st->sRtf &= "\}"
			Case Else: st->sRtf &= c
			End Select
		Next
	End Sub

	'--- 代码块内的换行：逃逸后把 \n 翻成 \line
	Private Sub MdRtfEmitCodeText(st As MdRtfState Ptr, ByVal pBytes As Const ZString Ptr, ByVal nSize As ULong)
		Dim nBefore As Long = Len(st->sRtf)
		MdRtfEmitEscaped(st, pBytes, nSize)
		'把新出现的换行替换为 \line（字节级，UTF-8 安全）
		Dim sTail As String = Mid(st->sRtf, nBefore + 1)
		Dim sNew As String = ""
		Dim nIdx As Long
		Dim c As String
		For nIdx = 1 To Len(sTail)
			c = Mid(sTail, nIdx, 1)
			If c = Chr(10) Then
				sNew &= "\line "
			ElseIf c = Chr(13) Then
				'跳过 CR
			Else
				sNew &= c
			End If
		Next
		st->sRtf = Mid(st->sRtf, 1, nBefore) & sNew
	End Sub

	'--- 实体解码（命名子集；未识别的原样输出）
	Private Sub MdRtfEmitEntity(st As MdRtfState Ptr, ByVal pBytes As Const ZString Ptr, ByVal nSize As ULong)
		Dim sEntity As String = Mid(*pBytes, 1, nSize)
		Dim sDecoded As String
		Select Case LCase(sEntity)
		Case "&amp;":  sDecoded = "&"
		Case "&lt;":   sDecoded = "<"
		Case "&gt;":   sDecoded = ">"
		Case "&quot;": sDecoded = """"
		Case "&apos;": sDecoded = "'"
		Case "&nbsp;": sDecoded = " "
		Case Else:     sDecoded = sEntity
		End Select
		MdRtfEmitEscaped(st, StrPtr(sDecoded), Len(sDecoded))
	End Sub

	'=====================================================================
	' 图片嵌入（PNG/JPG 直嵌；BMP 等经 GDI+ 转 PNG；超限/缺失输出占位）
	'=====================================================================
	#ifdef __USE_WINAPI__
		Dim Shared gMdGdipToken As ULONG_PTR = 0

		Private Sub MdRtfEnsureGdip()
			If gMdGdipToken = 0 Then
				Dim StartupInput As GdiplusStartupInput
				StartupInput.GdiplusVersion = 1
				GdiplusStartup(@gMdGdipToken, @StartupInput, NULL)
			End If
		End Sub

		'--- 用 GDI+ 把图片文件（BMP 等）转为 PNG 字节
		Private Function MdRtfConvertToPngBytes(ByVal pwsFile As WString Ptr, ByRef sPng As String) As Boolean
			MdRtfEnsureGdip()
			Dim pImage As GpImage Ptr = 0
			If GdipCreateBitmapFromFile(pwsFile, Cast(GpBitmap Ptr Ptr, @pImage)) <> 0 OrElse pImage = 0 Then Return False
			Dim bOk As Boolean = False
			Dim pStream As IStream Ptr = 0
			If SUCCEEDED(CreateStreamOnHGlobal(0, 1, @pStream)) AndAlso pStream <> 0 Then
				Dim clsidPng As GUID
				CLSIDFromString("{557CF406-1A04-11D3-9A73-0000F81EF32E}", @clsidPng)
				If GdipSaveImageToStream(pImage, pStream, @clsidPng, 0) = 0 Then
					Dim hMem As HGLOBAL = 0
					If GetHGlobalFromStream(pStream, @hMem) = 0 AndAlso hMem <> 0 Then
						Dim nSize As Long = GlobalSize(hMem)
						Dim pData As Any Ptr = GlobalLock(hMem)
						If pData <> 0 AndAlso nSize > 0 Then
							sPng = String(nSize, 0)
							CopyMemory(CPtr(Any Ptr, StrPtr(sPng)), pData, nSize)
							bOk = True
							GlobalUnlock pData
						End If
					End If
				End If
				pStream->lpVtbl->Release(pStream)
			End If
			GdipDisposeImage pImage
			Return bOk
		End Function
	#endif

	'--- PNG 尺寸：IHDR 在偏移 16..19（宽）/20..23（高），大端
	Private Sub MdRtfPngDims(ByRef sPng As String, ByRef nW As Long, ByRef nH As Long)
		If Len(sPng) >= 24 Then
			Dim pBytes As UByte Ptr = CPtr(UByte Ptr, StrPtr(sPng))
			nW = (CUInt(pBytes[16]) Shl 24) Or (CUInt(pBytes[17]) Shl 16) Or (CUInt(pBytes[18]) Shl 8) Or CUInt(pBytes[19])
			nH = (CUInt(pBytes[20]) Shl 24) Or (CUInt(pBytes[21]) Shl 16) Or (CUInt(pBytes[22]) Shl 8) Or CUInt(pBytes[23])
		End If
	End Sub

	'--- JPEG 尺寸：扫描 SOF 段（C0-CF，跳过 D0-D7/RST）
	Private Sub MdRtfJpegDims(ByRef sJpg As String, ByRef nW As Long, ByRef nH As Long)
		Dim pBytes As UByte Ptr = CPtr(UByte Ptr, StrPtr(sJpg))
		Dim nLen As Long = Len(sJpg)
		Dim nPos As Long = 2
		Do While nPos + 9 < nLen
			If pBytes[nPos] <> &HFF Then Exit Do
			Dim nMark As Long = pBytes[nPos + 1]
			If nMark = &HD8 OrElse (nMark >= &HD0 AndAlso nMark <= &HD7) Then
				nPos += 2
			Else
				Dim nSegLen As Long = pBytes[nPos + 2] * 256 + pBytes[nPos + 3]
				If (nMark >= &HC0 AndAlso nMark <= &HC3) OrElse (nMark >= &HC5 AndAlso nMark <= &HC7) OrElse (nMark >= &HC9 AndAlso nMark <= &HCB) OrElse (nMark >= &HCD AndAlso nMark <= &HCF) Then
					nH = pBytes[nPos + 5] * 256 + pBytes[nPos + 6]
					nW = pBytes[nPos + 7] * 256 + pBytes[nPos + 8]
					Exit Do
				End If
				nPos += 2 + nSegLen
			End If
		Loop
	End Sub

	'--- 字节流转大写十六进制（预分配 + 指针直写）
	Private Sub MdRtfAppendHex(st As MdRtfState Ptr, ByRef sBytes As String)
		Dim nLen As Long = Len(sBytes)
		If nLen <= 0 Then Exit Sub
		Dim pSrc As UByte Ptr = CPtr(UByte Ptr, StrPtr(sBytes))
		Dim nStart As Long = Len(st->sRtf)
		st->sRtf &= String(nLen * 2, 0)
		Dim pDst As UByte Ptr = CPtr(UByte Ptr, StrPtr(st->sRtf))
		Dim nIdx As Long
		Dim nHi As Long, nLo As Long
		For nIdx = 0 To nLen - 1
			nHi = pSrc[nIdx] Shr 4
			nLo = pSrc[nIdx] And 15
			pDst[nStart + nIdx * 2] = IIf(nHi < 10, nHi + 48, nHi + 55)
			pDst[nStart + nIdx * 2 + 1] = IIf(nLo < 10, nLo + 48, nLo + 55)
		Next
	End Sub

	'--- 加载图片文件并发出 {\pict...}；成功置 bInImage，失败保留占位文本前缀
	Private Sub MdRtfEmitImage(st As MdRtfState Ptr, ByRef sSrc As String)
		'--- 路径解析（相对路径基于 ImageBasePath；绝对路径含盘符/UNC）
		Dim sPath As String = sSrc
		If st->sImageBase <> "" AndAlso Mid(sPath, 2, 1) <> ":" AndAlso Mid(sPath, 1, 2) <> "\\" Then
			sPath = st->sImageBase & IIf(Mid(st->sImageBase, Len(st->sImageBase), 1) = "\", "", "\") & sPath
		End If
		'--- UTF-8 路径转 WString（GDI+ 用）与 ANSI 串（FB Open 用）
		Dim pWsPath As WString Ptr = FromUtf8(StrPtr(sPath))
		Dim sPathOpen As String
		If pWsPath <> 0 Then sPathOpen = *pWsPath
		Dim sBytes As String
		Dim bPng As Boolean = False
		Dim bJpg As Boolean = False
		Dim nFile As Integer = FreeFile
		Dim bOpenOk As Boolean = False
		Dim nFileSize As Long = 0
		If pWsPath <> 0 Then bOpenOk = (Open(sPathOpen For Binary Access Read As #nFile) = 0)
		If bOpenOk Then
			nFileSize = LOF(nFile)
			If nFileSize > 0 AndAlso nFileSize <= MDRTF_MAX_IMAGE_BYTES Then
				sBytes = String(nFileSize, 0)
				Get #nFile, , sBytes
				Dim pB As UByte Ptr = CPtr(UByte Ptr, StrPtr(sBytes))
				If nFileSize >= 8 AndAlso pB[0] = &H89 AndAlso pB[1] = &H50 AndAlso pB[2] = &H4E AndAlso pB[3] = &H47 Then
					bPng = True                                                        ' PNG 签名
				ElseIf nFileSize >= 3 AndAlso pB[0] = &HFF AndAlso pB[1] = &HD8 Then
					bJpg = True                                                        ' JPEG 签名
				ElseIf nFileSize >= 2 AndAlso pB[0] = &H42 AndAlso pB[1] = &H4D Then
					Dim sPng As String
					#ifdef __USE_WINAPI__
						If MdRtfConvertToPngBytes(pWsPath, sPng) Then
							sBytes = sPng
							bPng = True
						End If
					#endif
				End If
			End If
			Close #nFile
		End If
		If pWsPath <> 0 Then WDeAllocate(pWsPath)
		'--- 嵌入或占位
		If bPng OrElse bJpg Then
			Dim nW As Long = 0, nH As Long = 0
			If bPng Then MdRtfPngDims(sBytes, nW, nH) Else MdRtfJpegDims(sBytes, nW, nH)
			If nW < 1 Then nW = 200
			If nH < 1 Then nH = 150
			Dim nGoalW As Long = nW * 15                                               ' 96dpi: px * 1440/96
			Dim nGoalH As Long = nH * 15
			Dim nMaxDim As Long = IIf(nGoalW > nGoalH, nGoalW, nGoalH)
			If nMaxDim > MDRTF_IMAGE_MAX_GOAL Then
				nGoalW = nGoalW * MDRTF_IMAGE_MAX_GOAL \ nMaxDim
				nGoalH = nGoalH * MDRTF_IMAGE_MAX_GOAL \ nMaxDim
			End If
			st->sRtf &= "{\pict" & IIf(bPng, "\pngblip", "\jpegblip") & "\picw" & nW & "\pich" & nH & _
				"\picwgoal" & nGoalW & "\pichgoal" & nGoalH & " "
			MdRtfAppendHex(st, sBytes)
			st->sRtf &= "}"
			st->bInImage = 1                                                          ' 抑制 alt 文本
		Else
			st->sRtf &= "\cf1[Image: "                                                      ' 占位：alt 文本随后流入
		End If
	End Sub

	'=====================================================================
	' md4c 回调（CDecl Static）
	'=====================================================================
	Private Function MdRtfEnterBlock cdecl(ByVal nBlockType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
		Dim st As MdRtfState Ptr = Cast(MdRtfState Ptr, pUserData)
		Select Case nBlockType
		Case MD_BLOCK_H
			Dim pH As MD_BLOCK_H_DETAIL Ptr = Cast(MD_BLOCK_H_DETAIL Ptr, pDetail)
			Dim nLevel As Long = pH->level
			If nLevel < 1 Then nLevel = 1
			If nLevel > 6 Then nLevel = 6
			Dim nAdder As Long
			Select Case nLevel
			Case 1: nAdder = 20
			Case 2: nAdder = 12
			Case 3: nAdder = 8
			Case 4: nAdder = 4
			Case 5: nAdder = 2
			Case Else: nAdder = 0
			End Select
			st->sRtf &= "\pard\sb160\sa100\b\fs" & (st->nBaseFs + nAdder) & " "
		Case MD_BLOCK_P
			If st->bInLi = 0 AndAlso st->bInCell = 0 Then
				st->sRtf &= MdRtfPara(st) & "\sb40\sa100 "
			End If
		Case MD_BLOCK_QUOTE
			st->nQuoteDepth += 1
			st->sRtf &= "\pard\li" & (360 * (st->nListDepth + st->nQuoteDepth)) & "\sb80\sa80\cf1 "
		Case MD_BLOCK_UL
			'A nested list starts on a new line
			If st->bInLi > 0 AndAlso Right(st->sRtf, 4) <> "\par" Then st->sRtf &= "\par"
			st->nListDepth += 1
			st->nListKind(st->nListDepth) = 1
		Case MD_BLOCK_OL
			If st->bInLi > 0 AndAlso Right(st->sRtf, 4) <> "\par" Then st->sRtf &= "\par"
			st->nListDepth += 1
			st->nListKind(st->nListDepth) = 2
			If pDetail <> 0 Then
				st->nOlCount(st->nListDepth) = Cast(MD_BLOCK_OL_DETAIL Ptr, pDetail)->start - 1
			Else
				st->nOlCount(st->nListDepth) = 0
			End If
		Case MD_BLOCK_LI
			st->bInLi += 1
			Dim sMark As String
			If st->nListKind(st->nListDepth) = 2 Then
				st->nOlCount(st->nListDepth) += 1
				sMark = st->nOlCount(st->nListDepth) & ". "
			Else
				sMark = "\bullet  "
			End If
			st->sRtf &= "\pard" & MdRtfIndent(st) & "\sb20 " & sMark
			'--- 任务列表前缀
			If pDetail <> 0 Then
				Dim pLi As MD_BLOCK_LI_DETAIL Ptr = Cast(MD_BLOCK_LI_DETAIL Ptr, pDetail)
				If pLi->is_task <> 0 Then
					If pLi->task_mark = Asc("x") OrElse pLi->task_mark = Asc("X") Then
						'RTF escape, written with Chr(92): fbc reads a backslash, u and a number in a literal as a unicode escape
						st->sRtf &= "\f1" & Chr(92) & "u9745?\f0 "
					Else
						st->sRtf &= "\f1" & Chr(92) & "u9744?\f0 "
					End If
				End If
			End If
		Case MD_BLOCK_HR
			st->sRtf &= "\pard\sb120\sa120\brdrb\brdrs\brdrw10\brdrcf1\brsp20 \par"
		Case MD_BLOCK_CODE
			st->bInCodeBlock = 1
			st->sRtf &= "\pard\f1\cf3\highlight5\fs" & (st->nBaseFs - 4) & "\sa80\sb80 "
		Case MD_BLOCK_HTML
			st->sRtf &= "\pard\f1\fs" & (st->nBaseFs - 4) & "\cf1\sa80\sb80 "
		Case MD_BLOCK_TABLE
			If pDetail <> 0 Then
				st->nCols = Cast(MD_BLOCK_TABLE_DETAIL Ptr, pDetail)->col_count
			End If
			If st->nCols < 1 Then st->nCols = 1
		Case MD_BLOCK_THEAD
			st->bInHead = 1
		Case MD_BLOCK_TR
			'--- 行前缀：\trowd + 每列 cellx（等宽 + 细边框 + 表头底纹）
			Dim nCellW As Long = MDRTF_TABLE_WIDTH \ st->nCols
			st->sRow = "\trowd\trgaph108\trleft108"
			Dim nPos As Long = 0
			For nIdx As Long = 1 To st->nCols
				nPos += nCellW
				st->sRow &= "\clbrdrt\brdrs\brdrw5\clbrdrb\brdrs\brdrw5\clbrdrl\brdrs\brdrw5\clbrdrr\brdrs\brdrw5"
				If st->bInHead <> 0 Then st->sRow &= "\clcbpat5"
				st->sRow &= "\cellx" & nPos
			Next
			st->sCell = ""
		Case MD_BLOCK_TH, MD_BLOCK_TD
			st->bInCell = 1
			st->sCell = "\intbl "
			If st->bInHead <> 0 Then st->sCell &= "\b "
			'The text callbacks write the text of the cell to sRtf: it is
			'moved into the cell when the cell ends
			st->nCellStart = Len(st->sRtf)
		End Select
		Return 0
	End Function

	Private Function MdRtfLeaveBlock cdecl(ByVal nBlockType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
		Dim st As MdRtfState Ptr = Cast(MdRtfState Ptr, pUserData)
		Select Case nBlockType
		Case MD_BLOCK_H
			st->sRtf &= "\b0\fs" & st->nBaseFs & "\par"
		Case MD_BLOCK_P
			If st->bInLi = 0 AndAlso st->bInCell = 0 Then
				st->sRtf &= "\par"
			End If
		Case MD_BLOCK_QUOTE
			st->nQuoteDepth -= 1
			If st->nQuoteDepth < 0 Then st->nQuoteDepth = 0
			st->sRtf &= "\cf0"
		Case MD_BLOCK_UL, MD_BLOCK_OL
			st->nListDepth -= 1
			If st->nListDepth < 0 Then st->nListDepth = 0
			st->sRtf &= "\pard\fs" & st->nBaseFs & " "
		Case MD_BLOCK_LI
			st->bInLi -= 1
			If st->bInLi < 0 Then st->bInLi = 0
			'A nested list has ended its last item with \par already
			If Right(st->sRtf, 4) <> "\par" Then st->sRtf &= "\par"
		Case MD_BLOCK_CODE
			st->bInCodeBlock = 0
			st->sRtf &= "\highlight0\cf0\f0\fs" & st->nBaseFs & "\pard\par"
		Case MD_BLOCK_HTML
			st->sRtf &= "\cf0\f0\fs" & st->nBaseFs & "\pard\par"
		Case MD_BLOCK_THEAD
			st->bInHead = 0
		Case MD_BLOCK_TR
			st->sRtf &= st->sRow & "\row\pard\par"
			st->sRow = ""
		Case MD_BLOCK_TH, MD_BLOCK_TD
			st->sCell &= Mid(st->sRtf, st->nCellStart + 1)
			st->sRtf = Left(st->sRtf, st->nCellStart)
			If st->bInHead <> 0 Then st->sCell &= "\b0"
			st->sCell &= "\cf0\f0\fs" & st->nBaseFs
			st->sRow &= st->sCell & "\cell"
			st->bInCell = 0
		End Select
		Return 0
	End Function

	Private Function MdRtfEnterSpan cdecl(ByVal nSpanType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
		Dim st As MdRtfState Ptr = Cast(MdRtfState Ptr, pUserData)
		Select Case nSpanType
		Case MD_SPAN_STRONG
			st->sRtf &= "{\b "
		Case MD_SPAN_EM
			st->sRtf &= "{\i "
		Case MD_SPAN_DEL
			st->sRtf &= "{\strike "
		Case MD_SPAN_INS, MD_SPAN_U
			st->sRtf &= "{\ul "
		Case MD_SPAN_CODE
			st->sRtf &= "{\f1\cf3\highlight5\fs" & (st->nBaseFs - 2) & " "
		Case MD_SPAN_MARK
			st->sRtf &= "{\highlight4 "
		Case MD_SPAN_SPOILER
			st->sRtf &= "{\cf1 "
		Case MD_SPAN_SUPERSCRIPT
			st->sRtf &= "{\super "
		Case MD_SPAN_SUBSCRIPT
			st->sRtf &= "{\sub "
		Case MD_SPAN_A, MD_SPAN_WIKILINK
			'--- 超链接域（href 来自源串切片，字节级转义 " 与 \）
			Dim sHref As String
			If pDetail <> 0 Then
				Dim As MD_SPAN_A_DETAIL Ptr pA = Cast(MD_SPAN_A_DETAIL Ptr, pDetail)
				If pA->href.text <> 0 AndAlso pA->href.size > 0 Then
					'MD_ATTRIBUTE.text 在 C 头直译结果里是 MD_CHAR Ptr（Byte Ptr），
					'先转成 ZString Ptr；href 指向源串内部（非 NUL 结尾），按长度切片
					sHref = Mid(*CPtr(ZString Ptr, pA->href.text), 1, pA->href.size)
				End If
			End If
			If nSpanType = MD_SPAN_WIKILINK AndAlso pDetail <> 0 Then
				Dim pW As MD_SPAN_WIKILINK_DETAIL Ptr = Cast(MD_SPAN_WIKILINK_DETAIL Ptr, pDetail)
				If pW->target.text <> 0 AndAlso pW->target.size > 0 Then
					sHref = Mid(*CPtr(ZString Ptr, pW->target.text), 1, pW->target.size)
				End If
			End If
			Dim sHrefEsc As String = ""
			Dim nIdx As Long
			Dim c As String
			For nIdx = 1 To Len(sHref)
				c = Mid(sHref, nIdx, 1)
				If c = """" OrElse c = "\" Then sHrefEsc &= "\"
				sHrefEsc &= c
			Next
			st->sRtf &= "{\field{\*\fldinst HYPERLINK """ & sHrefEsc & """}{\fldrslt\cf2\ul "
		Case MD_SPAN_IMG
			'--- 尝试嵌入图片；失败则走占位文本（alt 随后流入）
			st->bInImage = 0
			Dim sSrcImg As String = ""
			If pDetail <> 0 Then
				Dim pImg As MD_SPAN_IMG_DETAIL Ptr = Cast(MD_SPAN_IMG_DETAIL Ptr, pDetail)
				If pImg->src.text <> 0 AndAlso pImg->src.size > 0 Then
					sSrcImg = Mid(*CPtr(ZString Ptr, pImg->src.text), 1, pImg->src.size)
				End If
			End If
			MdRtfEmitImage(st, sSrcImg)
		End Select
		Return 0
	End Function

	Private Function MdRtfLeaveSpan cdecl(ByVal nSpanType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
		Dim st As MdRtfState Ptr = Cast(MdRtfState Ptr, pUserData)
		Select Case nSpanType
		Case MD_SPAN_STRONG, MD_SPAN_EM, MD_SPAN_DEL, MD_SPAN_INS, MD_SPAN_U, MD_SPAN_CODE, _
		     MD_SPAN_MARK, MD_SPAN_SPOILER, MD_SPAN_SUPERSCRIPT, MD_SPAN_SUBSCRIPT
			st->sRtf &= "}"
		Case MD_SPAN_A, MD_SPAN_WIKILINK
			st->sRtf &= "}}"
		Case MD_SPAN_IMG
			If st->bInImage = 0 Then st->sRtf &= "]\cf0"
			st->bInImage = 0
		End Select
		Return 0
	End Function

	Private Function MdRtfOnText cdecl(ByVal nTextType As Long, ByVal pText As Const ZString Ptr, ByVal nSize As ULong, ByVal pUserData As Any Ptr) As Long
		Dim st As MdRtfState Ptr = Cast(MdRtfState Ptr, pUserData)
		If st->bInImage <> 0 Then Return 0                                    ' 图片已嵌入，忽略 alt 文本
		Select Case nTextType
		Case MD_TEXT_NORMAL
			MdRtfEmitEscaped(st, pText, nSize)
		Case MD_TEXT_CODE
			MdRtfEmitCodeText(st, pText, nSize)
		Case MD_TEXT_ENTITY
			MdRtfEmitEntity(st, pText, nSize)
		Case MD_TEXT_BR
			st->sRtf &= "\line "
		Case MD_TEXT_SOFTBR
			st->sRtf &= " "
		Case MD_TEXT_HTML
			MdRtfEmitEscaped(st, pText, nSize)
		Case MD_TEXT_LATEXMATH
			st->sRtf &= "\f1\cf1 "
			MdRtfEmitEscaped(st, pText, nSize)
			st->sRtf &= "\f0\cf0 "
		Case MD_TEXT_NULLCHAR
			'跳过内嵌 NUL
		End Select
		Return 0
	End Function

	Private Sub MdRtfDebugLog cdecl(ByVal pMsg As Const ZString Ptr, ByVal pUserData As Any Ptr)
		'调试回调：静默
	End Sub

	'--- Characters outside ASCII as \uN? escapes: the RTF stays ASCII, so no
	'    code page conversion on its way into the RichEdit can lose them
	Private Function MdRtfEscapeUnicode(ByRef sUtf8 As String) As String
		Dim As String sOut
		Dim As Long k = 0, nLen = Len(sUtf8), c, nMore, nStart
		Dim As ULong cp
		Do While k < nLen
			c = sUtf8[k]
			If c < &H80 Then
				nStart = k
				Do While k < nLen AndAlso sUtf8[k] < &H80
					k += 1
				Loop
				sOut &= Mid(sUtf8, nStart + 1, k - nStart)
				Continue Do
			End If
			If c >= &HF0 Then
				cp = c And &H07
				nMore = 3
			ElseIf c >= &HE0 Then
				cp = c And &H0F
				nMore = 2
			ElseIf c >= &HC0 Then
				cp = c And &H1F
				nMore = 1
			Else
				cp = &HFFFD
				nMore = 0
			End If
			k += 1
			Do While nMore > 0 AndAlso k < nLen AndAlso (sUtf8[k] And &HC0) = &H80
				cp = (cp Shl 6) Or (sUtf8[k] And &H3F)
				k += 1
				nMore -= 1
			Loop
			If cp > &HFFFF Then
				cp -= &H10000
				sOut &= Chr(92) & "u" & (CLng(&HD800 + (cp Shr 10)) - 65536) & "?" & Chr(92) & "u" & (CLng(&HDC00 + (cp And &H3FF)) - 65536) & "?"
			ElseIf cp > 32767 Then
				sOut &= Chr(92) & "u" & (CLng(cp) - 65536) & "?"
			Else
				sOut &= Chr(92) & "u" & cp & "?"
			End If
		Loop
		Return sOut
	End Function

	'=====================================================================
	' 公共 API
	'=====================================================================
	Function MarkdownToRTF(ByRef wsMarkdown As WString, ByRef wsRTFPtr As WString Ptr, ByRef sError As String, _
		ByVal sFontName As String, ByVal nFontSizePt As Long, ByVal sImageBase As String) As Boolean
		Dim st As MdRtfState
		st.sFontName = sFontName
		st.sImageBase = sImageBase
		st.nBaseFs = nFontSizePt * 2
		If st.nBaseFs < 12 Then st.nBaseFs = 12
		st.sSource = ToUtf8(wsMarkdown)
		sError = ""
		'--- RTF 头（urtf1 = UTF-8 RTF；字体表 + 色表）
		'\cf0 正文 \cf1 灰 \cf2 链接蓝 \cf3 代码红 \cf4 高亮黄底 \highlight5 浅灰底 \cf6 边框灰
		st.sRtf = "{\urtf1\ansi\ansicpg65001\deff0" & _
			"{\fonttbl{\f0\fnil\fcharset0 " & sFontName & ";}{\f1\fnil\fcharset0 " & MDRTF_CODE_FONT & ";}}" & _
			"{\colortbl;\red96\green96\blue96;\red0\green102\blue204;\red153\green0\blue0;" & _
			"\red255\green255\blue170;\red240\green240\blue240;\red128\green128\blue128;}" & _
			"\fs" & st.nBaseFs & " "
		'--- md4c 解析（GitHub 方言 + 折叠空白）
		Dim stParser As MD_PARSER
		stParser.abiVersion = 0
		stParser.flags = MD_DIALECT_GITHUB Or MD_FLAG_COLLAPSEWHITESPACE Or _
			MD_FLAG_WIKILINKS Or MD_FLAG_HIGHLIGHT Or MD_FLAG_SPOILERS Or _
			MD_FLAG_SUPERSCRIPTS Or MD_FLAG_SUBSCRIPTS Or MD_FLAG_INSERT
		stParser.enterBlock = @MdRtfEnterBlock
		stParser.leaveBlock = @MdRtfLeaveBlock
		stParser.enterSpan = @MdRtfEnterSpan
		stParser.leaveSpan = @MdRtfLeaveSpan
		stParser.onText = @MdRtfOnText
		stParser.debugLog = @MdRtfDebugLog
		stParser.syntax = 0
		Dim nRet As Long = md_parse(StrPtr(st.sSource), Len(st.sSource), @stParser, @st)
		If nRet <> 0 Then
			sError = "Markdown parse failure (" & nRet & ")"
			Return False
		End If
		st.sRtf &= "\par}"
		'--- UTF-8 字节 -> WString（一次性）
		st.sRtf = MdRtfEscapeUnicode(st.sRtf)
		wsRTFPtr = FromUtf8(StrPtr(st.sRtf))
		If wsRTFPtr = 0 Then
			sError = "FromUtf8 failure"
			Return False
		End If
		Return True
	End Function
End Namespace
