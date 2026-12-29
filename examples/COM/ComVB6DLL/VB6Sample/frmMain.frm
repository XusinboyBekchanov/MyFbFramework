VERSION 5.00
Begin VB.Form frmMain 
   Caption         =   "ComVB6DLL Demo"
   ClientHeight    =   2175
   ClientLeft      =   60
   ClientTop       =   345
   ClientWidth     =   4680
   LinkTopic       =   "Form1"
   ScaleHeight     =   2175
   ScaleWidth      =   4680
   StartUpPosition =   2  'CenterScreen
   Begin VB.CommandButton cmdWord 
      Caption         =   "Word demo (paragraphs/table/replace/save)"
      Height          =   495
      Left            =   480
      TabIndex        =   1
      Top             =   1200
      Width           =   3735
   End
   Begin VB.CommandButton cmdExcel 
      Caption         =   "Excel demo (read/write/formula/chart/save)"
      Height          =   495
      Left            =   480
      TabIndex        =   0
      Top             =   480
      Width           =   3735
   End
End
Attribute VB_Name = "frmMain"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
Option Explicit

Private Sub cmdExcel_Click()
    Demo_Excel
End Sub

Private Sub cmdWord_Click()
    Demo_Word
End Sub

Private Sub Form_Load()
    Call Demo_Version
End Sub
