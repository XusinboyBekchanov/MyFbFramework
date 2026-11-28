'#################################################################################
'#  QRCodeDemo.bas - QRCode control demo: QR code + 1D barcodes (Code39/128/EAN) #
'#  This file is a MyFBFramework example                                         #
'#                                                                               #
'#################################################################################
	#if defined(__FB_MAIN__) AndAlso Not defined(__MAIN_FILE__)
		#define __MAIN_FILE__
		#ifdef __FB_WIN32__
			#cmdline "Form1.rc"
		#endif
		Const _MAIN_FILE_ = __FILE__
	#endif
#include once "mff/Form.bi"
#include once "mff/Label.bi"
#include once "mff/TextBox.bi"
#include once "mff/ComboBoxEdit.bi"
#include once "mff/Button.bi"
#include once "mff/QRCode.bi"

Using My.Sys.Forms
Using My.Sys.Drawing

Type Form1 Extends Form
	Declare Static Sub TxtChange_(ByRef Designer As My.Sys.Object, ByRef Sender As TextBox)
	Declare Sub TxtChange(ByRef Sender As TextBox)
	Declare Static Sub CmbTypeChange_(ByRef Designer As My.Sys.Object, ByRef Sender As ComboBoxEdit)
	Declare Sub CmbTypeChange(ByRef Sender As ComboBoxEdit)
	Declare Static Sub CmbEccChange_(ByRef Designer As My.Sys.Object, ByRef Sender As ComboBoxEdit)
	Declare Sub CmbEccChange(ByRef Sender As ComboBoxEdit)
	Declare Static Sub BtnSaveClick_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	Declare Sub BtnSaveClick(ByRef Sender As Control)
	Declare Sub ApplyData
	Declare Constructor

	Dim As Label lblData, lblType, lblEcc, lblStatus
	Dim As TextBox txtData
	Dim As ComboBoxEdit cmbType, cmbEcc
	Dim As Button btnSave
	Dim As QRCode qrc
End Type

Constructor Form1
	With This
		.Name = "Form1"
		.Text = "QRCode Control Demo - QR Code/Barcode"
		.SetBounds 0, 0, 640, 540
	End With
	With lblData
		.Name = "lblData"
		.Text = "Data:"
		.SetBounds 18, 21, 44, 20
		.Parent = @This
	End With
	With txtData
		.Name = "txtData"
		.Text = "https://example.com"
		.SetBounds 66, 16, 350, 26
		.Designer = @This
		.OnChange = @TxtChange_
		.Parent = @This
	End With
	With lblType
		.Name = "lblType"
		.Text = "Symbology:"
		.SetBounds 18, 59, 44, 20
		.Parent = @This
	End With
	With cmbType
		.Name = "cmbType"
		.SetBounds 66, 54, 150, 24
		.AddItem "QR Code"
		.AddItem "Code 39"
		.AddItem "Code 128"
		.AddItem "EAN-13"
		.AddItem "EAN-8"
		.ItemIndex = 0
		.Designer = @This
		.OnChange = @CmbTypeChange_
		.Parent = @This
	End With
	With lblEcc
		.Name = "lblEcc"
		.Text = "ECC:"
		.SetBounds 240, 59, 44, 20
		.Parent = @This
	End With
	With cmbEcc
		.Name = "cmbEcc"
		.SetBounds 288, 54, 110, 24
		.AddItem "L (7%)"
		.AddItem "M (15%)"
		.AddItem "Q (25%)"
		.AddItem "H (30%)"
		.ItemIndex = 1
		.Designer = @This
		.OnChange = @CmbEccChange_
		.Parent = @This
	End With
	With btnSave
		.Name = "btnSave"
		.Text = "Save BMP"
		.SetBounds 510, 52, 96, 28
		.Designer = @This
		.OnClick = @BtnSaveClick_
		.Parent = @This
	End With
	With lblStatus
		.Name = "lblStatus"
		.Text = "Generates in real time as you type; for EAN symbologies enter 12/13 digits"
		.SetBounds 18, 86, 590, 20
		.Parent = @This
	End With
	With qrc
		.Name = "qrc"
		.Text = "https://example.com"
		.SetBounds 20, 112, 586, 400
		.Parent = @This
	End With
End Constructor

'--- Apply UI data to the QRCode control
Private Sub Form1.ApplyData
	Dim sTypeName As String
	Select Case cmbType.ItemIndex
	Case 1: sTypeName = "Code 39"
	Case 2: sTypeName = "Code 128"
	Case 3: sTypeName = "EAN-13"
	Case 4: sTypeName = "EAN-8"
	Case Else: sTypeName = "QR"
	End Select
	qrc.BarcodeType = Cast(BarcodeSymbology, cmbType.ItemIndex)
	qrc.Text = txtData.Text
	If qrc.BarcodeType = BarcodeSym_QRCODE Then
		qrc.EccLevel = cmbEcc.ItemIndex
	End If
	If qrc.LastError <> "" Then
		lblStatus.Text = "Generation failed: " & qrc.LastError
	Else
		lblStatus.Text = "Generated (" & sTypeName & ")"
	End If
End Sub

Private Sub Form1.TxtChange_(ByRef Designer As My.Sys.Object, ByRef Sender As TextBox)
	(*Cast(Form1 Ptr, Sender.Designer)).TxtChange(Sender)
End Sub

Private Sub Form1.TxtChange(ByRef Sender As TextBox)
	ApplyData
End Sub

Private Sub Form1.CmbTypeChange_(ByRef Designer As My.Sys.Object, ByRef Sender As ComboBoxEdit)
	(*Cast(Form1 Ptr, Sender.Designer)).CmbTypeChange(Sender)
End Sub

Private Sub Form1.CmbTypeChange(ByRef Sender As ComboBoxEdit)
	ApplyData
End Sub

Private Sub Form1.CmbEccChange_(ByRef Designer As My.Sys.Object, ByRef Sender As ComboBoxEdit)
	(*Cast(Form1 Ptr, Sender.Designer)).CmbEccChange(Sender)
End Sub

Private Sub Form1.CmbEccChange(ByRef Sender As ComboBoxEdit)
	ApplyData
End Sub

Private Sub Form1.BtnSaveClick_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnSaveClick(Sender)
End Sub

Private Sub Form1.BtnSaveClick(ByRef Sender As Control)
	If qrc.SaveBmp("qrdemo_save.bmp") Then
		lblStatus.Text = "Saved qrdemo_save.bmp"
	Else
		lblStatus.Text = "Save failed: " & qrc.LastError
	End If
End Sub

Dim Shared frmMain As Form1

frmMain.MainForm = True
frmMain.Show
App.Run