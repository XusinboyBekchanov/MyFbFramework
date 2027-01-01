'###############################################################################
'#  QRCode.bi - QR Code / 1D barcode display control                           #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Self-drawn control: generates and displays QR codes (QRCodegen, ported     #
'#  from mdQRCodegen / Project Nayuki MIT) and 1D barcodes                     #
'#  (Code39/Code128/EAN13/EAN8 via Barcode module).                            #
'###############################################################################

#include once "Control.bi"
#include once "QRCodegen.bi"
#include once "Barcode.bi"

Namespace My.Sys.Forms
	#define QQRCode(__Ptr__) (*Cast(QRCode Ptr,__Ptr__))

	'`QRCode` is a Control within the MyFbFramework, part of the freeBasic framework.
	'`QRCode` - Generates and displays QR codes and 1D barcodes (Code 39, Code 128, EAN-13, EAN-8).
	Private Type QRCode Extends Control
	Private:
		FText         As WString Ptr       ' 要编码的数据
		FSym          As My.Sys.Drawing.BarcodeSymbology  ' 码制（含 QR）
		FEccLevel     As Long              ' QR 纠错等级（QRCodegenEcc）
		FMask         As Long              ' QR 掩码（QRCodegenMask_AUTO 或 0..7）
		FMargin       As Long              ' 静区（模块数）
		FShowText     As Boolean           ' 1D 条码下方显示人读文本
		FModuleSize   As Long              ' 模块像素（0 = 自动适配控件大小）
		FDirty        As Boolean           ' 数据/属性变更，需要重新生成
		FOk           As Boolean           ' 最近一次生成是否成功
		FLastError    As WString Ptr       ' 生成失败原因
		FQrCode       As String            ' QR 打包位串（QRCodegen 格式）
		FModules(Any)    As UByte             ' 1D 模块明暗序列（1=条）
		FModuleCount  As Long
		FIsGuard(Any)    As UByte             ' 1D 需要加长的护栏模块标记
		FGuards(Any)     As UByte
		FGuardCount   As Long
		FDisplayText  As WString Ptr       ' 1D 条码下方文本
		#ifdef __USE_WINAPI__
			FPaintW       As Long             ' 本次绘制可用宽（设备像素，WM_PAINT 时更新）
			FPaintH       As Long             ' 本次绘制可用高（设备像素）
		#endif
		#ifdef __USE_GTK__
			Dim pcontext As PangoContext Ptr
			Dim layout   As PangoLayout Ptr
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The canvas of the control while it paints (CM_PAINT)
			Dim As Any Ptr cr
		#endif
		#ifdef __USE_WINAPI__
			Declare Static Sub WndProc(ByRef Message As Message)
		#elseif defined(__USE_GTK__)
			Declare Static Function OnDraw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As gpointer) As gboolean
			#ifdef __USE_GTK2__
				Declare Static Function OnExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As gpointer) As gboolean
			#endif
		#endif
		Declare Virtual Sub ProcessMessage(ByRef Message As Message)
		Declare Sub PaintQR
		Declare Sub PaintBarcode
		Declare Function ResolveBackColor(ByVal nColor As Long) As Long
		Declare Function ResolveForeColor(ByVal nColor As Long) As Long
	Public:
		'按当前属性重新生成图形；成功返回 True，失败原因见 LastError
		Declare Function Generate() As Boolean
		'把当前图形保存为 24 位 BMP 文件
		Declare Function SaveBmp(ByRef sFileName As String) As Boolean
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		Declare Property Text ByRef As WString
		Declare Property Text(ByRef Value As WString)
		'码制：BarcodeSym_QRCODE / CODE39 / CODE128 / EAN13 / EAN8
		Declare Property BarcodeType As My.Sys.Drawing.BarcodeSymbology
		Declare Property BarcodeType(Value As My.Sys.Drawing.BarcodeSymbology)
		'QR 纠错等级：QRCodegenEcc_LOW/MEDIUM/QUARTILE/HIGH
		Declare Property EccLevel As Long
		Declare Property EccLevel(Value As Long)
		'QR 掩码：QRCodegenMask_AUTO(-1) 或 0..7
		Declare Property Mask As Long
		Declare Property Mask(Value As Long)
		'静区宽度（模块数，默认 4）
		Declare Property Margin As Long
		Declare Property Margin(Value As Long)
		'1D 条码下方是否显示文本（默认 True）
		Declare Property ShowText As Boolean
		Declare Property ShowText(Value As Boolean)
		'模块像素大小（0 = 自动适配控件大小，默认 0）
		Declare Property ModuleSize As Long
		Declare Property ModuleSize(Value As Long)
		'最近一次生成失败的原因
		Declare Property LastError ByRef As WString
		Declare Sub Paint()
		Declare Operator Cast As Control Ptr
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "QRCode.bas"
#endif
