'###############################################################################
'#  QRCodegen.bi - QR Code generator library (FreeBASIC port)                  #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Ported from the mdQRCodegen FreeBASIC single-header library, which is a    #
'#  port of the VB6/VBA mdQRCodegen:                                           #
'#    Copyright (c) Project Nayuki. (MIT License)                              #
'#    https://www.nayuki.io/page/qr-code-generator-library                     #
'#    Copyright (c) wqweto@gmail.com (MIT License)                             #
'#  Integrated into MyFbFramework as module QRCodegen (My.Sys.Drawing)         #
'###############################################################################

#if defined(__FB_WINDOWS__) OrElse defined(__FB_WIN32__)
	#include once "windows.bi"
#endif

Namespace My.Sys.Drawing
	'=====================================================================
	' 公共枚举 / 类型
	'=====================================================================
	Public Enum QRCodegenEcc
		QRCodegenEcc_LOW = 0   ' 约 7% 容错
		QRCodegenEcc_MEDIUM    ' 约 15%
		QRCodegenEcc_QUARTILE  ' 约 25%
		QRCodegenEcc_HIGH      ' 约 30%
	End Enum

	Public Enum QRCodegenMask
		QRCodegenMask_AUTO = -1
		QRCodegenMask_0 = 0
		QRCodegenMask_1
		QRCodegenMask_2
		QRCodegenMask_3
		QRCodegenMask_4
		QRCodegenMask_5
		QRCodegenMask_6
		QRCodegenMask_7
	End Enum

	Public Enum QRCodegenMode
		QRCodegenMode_NUMERIC      = &H1
		QRCodegenMode_ALPHANUMERIC = &H2
		QRCodegenMode_BYTE         = &H4
		QRCodegenMode_KANJI        = &H8
		QRCodegenMode_ECI          = &H7
	End Enum

	Public Type QRCodegenSegment
		Mode        As QRCodegenMode
		NumChars    As Long
		BitLength   As Long
		Data        As String        ' 二进制串承载数据位
	End Type

	'=====================================================================
	' 公共 API：段构造
	'=====================================================================
	Declare Function QRCodegenIsNumeric(ByRef sText As String) As Boolean
	Declare Function QRCodegenIsAlphanumeric(ByRef sText As String) As Boolean
	Declare Function QRCodegenCalcSegmentBufferSize(ByVal eMode As QRCodegenMode, ByVal lNumChars As Long) As Long
	Declare Function QRCodegenMakeBytes(baData() As UByte) As QRCodegenSegment
	Declare Function QRCodegenMakeBytesStr(ByRef sData As String) As QRCodegenSegment
	Declare Function QRCodegenMakeNumeric(ByRef sDigits As String) As QRCodegenSegment
	Declare Function QRCodegenMakeAlphanumeric(ByRef sText As String) As QRCodegenSegment
	Declare Function QRCodegenMakeEci(ByVal lAssignVal As Long) As QRCodegenSegment

	'=====================================================================
	' 公共 API：编码
	'=====================================================================
	Declare Function QRCodegenEncodeSegments(uSegments() As QRCodegenSegment, ByRef sQrCode As String, _
		ByVal eEcl As Long = QRCodegenEcc_LOW, _
		ByVal lMinVersion As Long = 1, _
		ByVal lMaxVersion As Long = 40, _
		ByVal lMask As Long = QRCodegenMask_AUTO, _
		ByVal bBoostEcl As Boolean = True) As Boolean

	Declare Function QRCodegenEncode(ByRef sText As String, ByRef sQrCode As String, _
		ByVal eEcl As Long = QRCodegenEcc_LOW, _
		ByVal lMinVersion As Long = 1, _
		ByVal lMaxVersion As Long = 40, _
		ByVal lMask As Long = QRCodegenMask_AUTO, _
		ByVal bBoostEcl As Boolean = True) As Boolean

	Declare Function QRCodegenEncodeBytes(baData() As UByte, ByRef sQrCode As String, _
		ByVal eEcl As Long = QRCodegenEcc_LOW, _
		ByVal lMinVersion As Long = 1, _
		ByVal lMaxVersion As Long = 40, _
		ByVal lMask As Long = QRCodegenMask_AUTO, _
		ByVal bBoostEcl As Boolean = True) As Boolean

	#if defined(__FB_WINDOWS__) OrElse defined(__FB_WIN32__)
		' Unicode(WString) 文本编码：内部转 UTF-8
		Declare Function QRCodegenEncodeW(ByRef wsText As WString, ByRef sQrCode As String, _
			ByVal eEcl As Long = QRCodegenEcc_LOW, _
			ByVal lMinVersion As Long = 1, _
			ByVal lMaxVersion As Long = 40, _
			ByVal lMask As Long = QRCodegenMask_AUTO, _
			ByVal bBoostEcl As Boolean = True) As Boolean
	#endif

	'=====================================================================
	' 公共 API：查询
	'=====================================================================
	Declare Function QRCodegenGetSize(ByRef sQrCode As String) As Long
	Declare Function QRCodegenGetModule(ByRef sQrCode As String, ByVal lX As Long, ByVal lY As Long) As Boolean
	Declare Function QRCodegenDebugDump(ByRef sQrCode As String) As String

	'=====================================================================
	' 公共 API：渲染
	'=====================================================================
	' 保存为 24 位 BMP 文件（跨平台）
	Declare Function QRCodegenSaveBmp(ByRef sFileName As String, ByRef sQrCode As String, _
		ByVal lModuleSize As Long = 8, _
		ByVal lMargin As Long = 4, _
		ByVal lForeColor As Long = &H000000, _
		ByVal lBackColor As Long = &HFFFFFF) As Boolean

	#if defined(__FB_WINDOWS__) OrElse defined(__FB_WIN32__)
		' 生成 HBITMAP（用于 GUI 显示；用完后请 DeleteObject 释放）
		Declare Function QRCodegenBarcode(ByRef sQrCode As String, _
			ByVal lModuleSize As Long = 8, _
			ByVal lMargin As Long = 4, _
			ByVal lForeColor As Long = &H000000, _
			ByVal lBackColor As Long = &HFFFFFF) As HBITMAP
	#endif
End Namespace

#ifndef __USE_MAKE__
	#include once "QRCodegen.bas"
#endif
