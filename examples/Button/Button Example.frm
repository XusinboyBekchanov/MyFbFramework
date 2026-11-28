'#Region "Form"
	#if defined(__FB_MAIN__) AndAlso Not defined(__MAIN_FILE__)
		#define __MAIN_FILE__
		#ifdef __FB_WIN32__
			#cmdline "Form1.rc"
		#endif
		Const _MAIN_FILE_ = __FILE__
	#endif
	#include once "mff/Form.bi"
#include once "mff/CheckBox.bi"
	#include once "mff/Button.bi"
	#include once "mff/TextBox.bi"
	Using My.Sys.Forms
	
	Type Form1Type Extends Form
			Declare Static Sub chkDark_Check_(ByRef Designer As My.Sys.Object, ByRef Sender As CheckBox)
	Declare Sub chkDark_Check(ByRef Sender As CheckBox)
Declare Constructor
		Declare Static Sub btn_Click_(ByRef Designer As My.Sys.Object, ByRef Sender As Button)
		Declare Sub btn_Click(ByRef Sender As Button)
		Dim As Button btnPlain    '默认外观（四种情绪 + 圆角）
		Dim As Button btnGlyph    '左字形 + 文本
		Dim As Button btnDefault  'IsDefault 描边
		Dim As Button btnDisabled '禁用态
		Dim As Button btnRight    '右字形
		Dim As TextBox txtLog
		Dim As CheckBox chkDark     'dark mode toggle (every example ships one)
End Type
	
	Constructor Form1Type
		#if _MAIN_FILE_ = __FILE__
			With App
				.CurLanguagePath = ExePath & "/Languages/"
				.CurLanguage = My.Sys.Language
			End With
		#endif
		' Form1
		With This
			.Name = "Form1"
			.Text = "Button Example"
			.Designer = @This
			.SetBounds 0, 0, 540, 420
		End With
		' btnPlain — 空闲/热/按下/禁用四种情绪自绘；空格与回车激活
		With btnPlain
			.Name = "btnPlain"
			.Text = "Plain (Space/Enter works)"
			.SetBounds 16, 16, 240, 30
			.SetCornerRadii 12, 12, 12, 12
			.BackColor = clBlue
			.Designer = @This
			.Parent = @This
			.OnClick = @btn_Click_
		End With
		' btnGlyph — 左字形格：Add 图标（Fluent 码位），格宽声明、从不测量
		With btnGlyph
			.Name = "btnGlyph"
			.Text = "Add item"
			.BackColor = clAliceBlue
			.SetBounds 16, 56, 80, 30
			.SetCornerRadii 50, 0, 0, 50
			.GlyphLeft = WChr(&hE710)          '左格字形
			.GlyphFontPoint = 10               '字形磅值
			.GlyphFontName = ""                '空 = 自动解析 Segoe Fluent/MDL2
			.IconWidth = 18                    '图标格宽
			.IconHeight = 18                   '图标格高
			.IconGap = 8                       '图标与文本间距
			.Designer = @This
			.Parent = @This
			.OnClick = @btn_Click_
		End With
		' btnRight — 右字形格（下拉按钮的常见画法）
		With btnRight
			.Name = "btnRight"
			.Text = "Options"
			.BackColor = clAliceBlue
			.SetBounds 96, 55, 80, 30
			.SetCornerRadii 0, 50, 50, 0
			.GlyphRight = WChr(&hE70D)         '右格字形（V 形）
			.TextAlign = baLeft                'baLeft/baCenter/baRight
			.Designer = @This
			.Parent = @This
			.OnClick = @btn_Click_
		End With
		' btnDefault — IsDefault：默认按钮描边（覆盖当前情绪的边框色）
		With btnDefault
			.Name = "btnDefault"
			.Text = "Default (accent border)"
			.SetBounds 16, 96, 240, 30
			.IsDefault = True
			.DefaultBorderColor = PRGB(0, 120, 215)
			.Designer = @This
			.Parent = @This
			.OnClick = @btn_Click_
		End With
		' btnDisabled — 禁用态配色
		With btnDisabled
			.Name = "btnDisabled"
			.Text = "Disabled"
			.SetBounds 16, 136, 160, 30
			.Enabled = False
			.Designer = @This
			.Parent = @This
			.OnClick = @btn_Click_
		End With
		' txtLog — 事件日志
		With txtLog
			.Name = "txtLog"
			.Text = "--- events ---"
			.SetBounds 16, 180, 490, 180
			.Multiline = True
			.ReadOnly = True
			.ScrollBars = ScrollBarsType.Vertical
			.Designer = @This
			.Parent = @This
		End With
		'几何查询：理想尺寸 / 各分区矩形
		Dim iw As Long, ih As Long, l As Long, t As Long, r As Long, b As Long
		btnGlyph.GetIdealSize iw, ih
		btnGlyph.GetIconLeftRect l, t, r, b
		txtLog.AddLine "GetIdealSize=" & iw & "x" & ih & " IconLeftRect=" & l & "," & t & "," & r & "," & b
		btnGlyph.GetTextRect l, t, r, b
		txtLog.AddLine "TextRect=" & l & "," & t & "," & r & "," & b
		btnPlain.Click                            '编程点击（禁用时会拒绝）
	
	' chkDark - the dark mode toggle: one flip re-themes the whole tree
	With chkDark
		.Name = "chkDark"
		.Text = "Dark mode"
		.SetBounds This.Width - 130, 8, 120, 24
		.Designer = @This
		.Parent = @This
		.OnClick = @chkDark_Check_
	End With
End Constructor
	
	Private Sub Form1Type.btn_Click_(ByRef Designer As My.Sys.Object, ByRef Sender As Button)
		(*Cast(Form1Type Ptr, Sender.Designer)).btn_Click(Sender)
	End Sub
	
	Private Sub Form1Type.btn_Click(ByRef Sender As Button)
		'鼠标按下+松开在控件内 / 空格 / 回车 / 编程 Click 都会到这里
		txtLog.AddLine "OnClick " & Sender.Name & " text=""" & Sender.Text & """"
	End Sub
	
		Private Sub Form1Type.chkDark_Check_(ByRef Designer As My.Sys.Object, ByRef Sender As CheckBox)
		(*Cast(Form1Type Ptr, Sender.Designer)).chkDark_Check(Sender)
	End Sub

	Private Sub Form1Type.chkDark_Check(ByRef Sender As CheckBox)
		'One flip re-themes everything: owner-drawn chrome resolves its
		'palette at paint time, native surfaces re-read WM_CTLCOLOR.
		App.DarkMode = Sender.Checked
		This.RefreshAll
	End Sub

Dim Shared Form1 As Form1Type
	
	#if _MAIN_FILE_ = __FILE__
		Form1.MainForm = True
		Form1.Show
		App.Run
	#endif
'#End Region
