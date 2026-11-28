'###############################################################################
'#  Barcode.bi - 1D barcode symbology encoders (Code39/Code128/EAN13/EAN8)     #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Pure FreeBASIC implementation (no GDI), shared by the QRCode control       #
'###############################################################################

Namespace My.Sys.Drawing
	'=====================================================================
	' 公共枚举（含 QR，供 QRCode 控件统一使用）
	'=====================================================================
	Public Enum BarcodeSymbology
		BarcodeSym_QRCODE = 0   ' 二维码（由 QRCodegen 编码，BarcodeEncode 拒绝此值）
		BarcodeSym_CODE39       ' Code 39（9 元素 1:3 宽窄，字符间 1 窄空）
		BarcodeSym_CODE128      ' Code 128（B 子集，数字段自动切 C，mod103 校验）
		BarcodeSym_EAN13        ' EAN-13（12/13 位数字，自动校验位）
		BarcodeSym_EAN8         ' EAN-8（7/8 位数字，自动校验位）
	End Enum

	'=====================================================================
	' 公共 API
	'=====================================================================
	' 编码为逐模块明暗序列
	'   aModules(0..lModuleCount-1): 1=黑条 0=空白（不含静区）
	'   aGuard(0..lGuardCount-1):    需要加长的护栏模块索引（EAN 起/中/止护栏，其余码制为空）
	'   sDisplay:                    条码下方的人读文本（EAN 已分组加空格）
	'   sError:                      失败原因（"..."）
	Declare Function BarcodeEncode(ByRef sData As String, ByVal eSym As BarcodeSymbology, _
		aModules() As UByte, ByRef lModuleCount As Long, _
		aGuard() As UByte, ByRef lGuardCount As Long, _
		ByRef sDisplay As String, ByRef sError As String) As Boolean

	' 保存为 24 位 BMP 文件（仅条与护栏，不含文字；文字显示由 QRCode 控件负责）
	Declare Function BarcodeSaveBmp(ByRef sFileName As String, ByRef sData As String, ByVal eSym As BarcodeSymbology, _
		ByVal lModuleSize As Long = 4, _
		ByVal lBarHeight As Long = 80, _
		ByVal lMargin As Long = 8, _
		ByVal lForeColor As Long = &H000000, _
		ByVal lBackColor As Long = &HFFFFFF) As Boolean

	' EAN 校验位计算（sDigits 为 EAN-13 的前 12 位或 EAN-8 的前 7 位）
	Declare Function BarcodeEanChecksum(ByRef sDigits As String) As Long
End Namespace

#ifndef __USE_MAKE__
	#include once "Barcode.bas"
#endif
