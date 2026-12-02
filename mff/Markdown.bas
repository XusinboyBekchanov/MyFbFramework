'###############################################################################
'#  Markdown.bas - Markdown display & edit control (split source/preview)      #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Hosts two child RichTextBoxes: raw Markdown source editor and a live       #
'#  preview rendered through MarkdownToRTF (MdParser, MD2RTF-style RTF).        #
'#  ViewMode: Split (default) / Source / Preview.                              #
'#  The parser (MdParser.bas) follows the interface of md4c:                 #
'#       https://github.com/mity/md4c                                          #
'###############################################################################
#include once "Markdown.bi"

Namespace My.Sys.Forms
	'=====================================================================
	' 换行规范化（FSyntax 统一 LF 存储；写入 RichEdit 用 CRLF）
	'=====================================================================
	Private Function MdToLf(ByRef s As WString) As UString
		Dim sOut As UString = ""
		Dim nPos As Long = 1
		Dim nFound As Long
		Do
			nFound = InStr(nPos, s, Chr(13))
			If nFound > 0 Then
				sOut &= Mid(s, nPos, nFound - nPos) & Chr(10)   ' 补回换行（只去 \r，保留断行）
				If Mid(s, nFound + 1, 1) = Chr(10) Then nFound += 1
				nPos = nFound + 1
			Else
				sOut &= Mid(s, nPos)
				Exit Do
			End If
		Loop
		Return sOut
	End Function

	Private Function MdToCrLf(ByRef s As WString) As UString
		Dim sOut As UString = ""
		Dim nPos As Long = 1
		Dim nFound As Long
		Do
			nFound = InStr(nPos, s, Chr(10))
			If nFound > 0 Then
				If nFound > 1 AndAlso Mid(s, nFound - 1, 1) = Chr(13) Then
					sOut &= Mid(s, nPos, nFound - nPos + 1)
				Else
					sOut &= Mid(s, nPos, nFound - nPos) & Chr(13, 10)
				End If
				nPos = nFound + 1
			Else
				sOut &= Mid(s, nPos)
				Exit Do
			End If
		Loop
		Return sOut
	End Function

	'=====================================================================
	' 布局
	'=====================================================================
	'The children are docked (the source editor on the left, the splitter, the
	'preview in the rest), so every platform lays them out with RequestAlign;
	'here only the view mode and the width of the source editor are set
	Private Sub Markdown.LayoutChildren
		Dim nW As Long = This.Width
		If nW <= 0 Then Exit Sub
		Select Case FViewMode
		Case MarkdownView_Source
			rtxPreview.Visible = False
			spSplit.Visible = False
			rtxSource.Align = DockStyle.alClient
			rtxSource.Visible = True
		Case MarkdownView_Preview
			rtxSource.Visible = False
			spSplit.Visible = False
			rtxPreview.Visible = True
		Case Else ' Split
			Dim nSrc As Long = CLng(nW * FSplitRatio)
			If nSrc > nW - 24 Then nSrc = nW - 24
			If nSrc < 20 Then nSrc = 20
			rtxSource.Align = DockStyle.alLeft
			rtxSource.Width = nSrc
			rtxSource.Visible = True
			spSplit.Visible = True
			rtxPreview.Visible = True
		End Select
		RequestAlign
	End Sub

	Private Sub Markdown.Move(cLeft As Integer, cTop As Integer, cWidth As Integer, cHeight As Integer)
		Dim As Boolean bResized = (cWidth <> FWidth OrElse cHeight <> FHeight)
		Base.Move(cLeft, cTop, cWidth, cHeight)
		If bResized Then LayoutChildren
	End Sub

	'The splitter was dragged: the new part of the width is kept when the control is resized
	Private Sub Markdown.spSplit_Moved_(ByRef Designer As My.Sys.Object, ByRef Sender As Splitter)
		With *Cast(Markdown Ptr, Sender.Designer)
			If .Width > 0 AndAlso .rtxSource.Width > 0 Then .FSplitRatio = .rtxSource.Width / .Width
		End With
	End Sub

	Private Sub Markdown.ApplyViewMode
		LayoutChildren
		If FViewMode = MarkdownView_Preview OrElse FViewMode = MarkdownView_Split Then
			If FDirty Then Render()
		End If
	End Sub

	'=====================================================================
	' 渲染
	'=====================================================================
	Sub Markdown.Render()
		If FSyntax = 0 Then Exit Sub
		Dim wsRTFPtr As WString Ptr
		Dim sError As String = ""
		Dim sFont As String = My.Sys.Drawing.MDRTF_DEFAULT_FONT
		Dim nSize As Long = My.Sys.Drawing.MDRTF_DEFAULT_SIZE
		Dim sImgBase As String = ""
		If FPreviewFont <> 0 Then sFont = *FPreviewFont
		If FPreviewSize > 0 Then nSize = FPreviewSize
		If FImageBase <> 0 Then sImgBase = *FImageBase
		If My.Sys.Drawing.MarkdownToRTF(*FSyntax, wsRTFPtr, sError, sFont, nSize, sImgBase) Then
			If wsRTFPtr Then rtxPreview.TextRTF = *wsRTFPtr
			'The new preview starts at its top (GTK keeps the cursor at the end of the inserted text)
			rtxPreview.SetSel 0, 0
			rtxPreview.ScrollToCaret
		Else
			rtxPreview.Text = "Markdown preview failed: " & sError
		End If
		'MarkdownToRTF allocates the RTF: the caller frees it
		WDeAllocate(wsRTFPtr)
		FDirty = False
	End Sub

	'=====================================================================
	' 消息处理
	'=====================================================================
	Private Sub Markdown.ProcessMessage(ByRef Message As Message)
		#ifdef __USE_WINAPI__
			Select Case Message.Msg
			Case WM_SIZE
				LayoutChildren
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub

	#ifdef __USE_WINAPI__
		Private Sub Markdown.WndProc(ByRef Message As Message)
		End Sub

		Private Sub Markdown.HandleIsAllocated(ByRef Sender As Control)
			With QMarkdown(@Sender)
				'子 RichTextBox 的句柄在父句柄创建流程中可能被跳过：显式补建
				If .rtxSource.Handle = 0 Then .rtxSource.CreateWnd
				If .rtxPreview.Handle = 0 Then .rtxPreview.CreateWnd
				'句柄创建时的首次 WM_SIZE 早于本回调到达后的消费顺序：在此强制首布局
				.LayoutChildren
				'句柄创建前 Render 只进了 TextRTF 缓存且不会自动重放：句柄就绪后无条件重渲染
				.Render()
			End With
		End Sub
	#endif

	'=====================================================================
	' 子控件事件
	'=====================================================================
	Private Sub Markdown.RtxSourceChange_(ByRef Designer As My.Sys.Object, ByRef Sender As TextBox)
		(*Cast(Markdown Ptr, Sender.Designer)).RtxSourceChange(Sender)
	End Sub

	Private Sub Markdown.RtxSourceChange(ByRef Sender As TextBox)
		'--- 程序化同步（md.Text setter）引起的 EN_CHANGE 是异步 posted，
		'    靠归一化后的内容比对忽略回显
		Dim sEditor As UString = MdToLf(Sender.Text)
		If FSyntax <> 0 AndAlso *sEditor.vptr = *FSyntax Then Exit Sub
		WLet(FSyntax, sEditor)
		FDirty = True
		If OnChange <> 0 Then OnChange(*Designer, This)
		If FLivePreview Then tmrDebounce.Enabled = True
	End Sub

	Private Sub Markdown.tmrDebounce_Timer_(ByRef Designer As My.Sys.Object, ByRef Sender As TimerComponent)
		(*Cast(Markdown Ptr, Sender.Designer)).tmrDebounce_Timer(Sender)
	End Sub

	Private Sub Markdown.tmrDebounce_Timer(ByRef Sender As TimerComponent)
		tmrDebounce.Enabled = False
		If FDirty Then Render()
	End Sub

	'=====================================================================
	' 属性系统
	'=====================================================================
	#ifndef ReadProperty_Off
		Private Function Markdown.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "text": Return FSyntax
			Case "viewmode": Return @FViewMode
			Case "livepreview": Return @FLivePreview
			Case "imagebasepath": Return FImageBase
			Case "previewfontname": Return FPreviewFont
			Case "previewfontsize": Return @FPreviewSize
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function Markdown.WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "text": If Value <> 0 Then This.Text = QWString(Value)
			Case "viewmode": If Value <> 0 Then This.ViewMode = *Cast(Long Ptr, Value)
			Case "livepreview": If Value <> 0 Then This.LivePreview = QBoolean(Value)
			Case "imagebasepath": If Value <> 0 Then This.ImageBasePath = QWString(Value)
			Case "previewfontname": If Value <> 0 Then This.PreviewFontName = QWString(Value)
			Case "previewfontsize": If Value <> 0 Then This.PreviewFontSize = QLong(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif

	Private Property Markdown.Text ByRef As WString
		If FSyntax = 0 Then Return "" Else Return *FSyntax
	End Property

	Private Property Markdown.Text(ByRef Value As WString)
		'--- FSyntax 统一 LF 存储
		WLet(FSyntax, MdToLf(Value))
		'--- 同步源码编辑框：RichEdit 需 CRLF，\n-only 会被截成单行
		rtxSource.Text = MdToCrLf(Value)
		rtxSource.SetSel 0, 0
		rtxSource.ScrollToCaret
		FDirty = True
		Render()
	End Property

	Private Property Markdown.ViewMode As Long
		Return FViewMode
	End Property

	Private Property Markdown.ViewMode(Value As Long)
		FViewMode = Value
		ApplyViewMode
	End Property

	Private Property Markdown.LivePreview As Boolean
		Return FLivePreview
	End Property

	Private Property Markdown.LivePreview(Value As Boolean)
		FLivePreview = Value
		If Value = False Then tmrDebounce.Enabled = False
	End Property

	Private Property Markdown.ImageBasePath ByRef As WString
		If FImageBase = 0 Then Return "" Else Return *FImageBase
	End Property

	Private Property Markdown.ImageBasePath(ByRef Value As WString)
		WLet(FImageBase, Value)
		FDirty = True
		Render()
	End Property

	Private Property Markdown.PreviewFontName ByRef As WString
		If FPreviewFont = 0 Then Return My.Sys.Drawing.MDRTF_DEFAULT_FONT Else Return *FPreviewFont
	End Property

	Private Property Markdown.PreviewFontName(ByRef Value As WString)
		WLet(FPreviewFont, Value)
		FDirty = True
		Render()
	End Property

	Private Property Markdown.PreviewFontSize As Long
		Return FPreviewSize
	End Property

	Private Property Markdown.PreviewFontSize(Value As Long)
		FPreviewSize = Value
		FDirty = True
		Render()
	End Property

	'=====================================================================
	' 构造 / 析构
	'=====================================================================
	Private Operator Markdown.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator

	Private Constructor Markdown
		With This
			WLet(FClassName, "Markdown")
			#ifdef __USE_WINAPI__
				.Style        = WS_CHILD
				.ExStyle      = 0
				.RegisterClass "Markdown", ""
				.ChildProc    = @WndProc
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_GTK__)
				'A layout hosts the editor, the splitter and the preview
				widget = gtk_layout_new(NULL, NULL)
				layoutwidget = widget
				.RegisterClass "Markdown", @This
			#elseif defined(__USE_JNI__)
				WLet(FClassAncestor, "android/widget/AbsoluteLayout")
			#elseif defined(__USE_WASM__)
				WLet(FClassAncestor, "div")
			#endif
			.Child = @This
			.Canvas.Ctrl = @This
			.Width  = 520
			.Height = 320
			'--- 默认属性
			FViewMode = MarkdownView_Split
			FLivePreview = True
			FPreviewSize = My.Sys.Drawing.MDRTF_DEFAULT_SIZE
			FSplitRatio = 0.5
			FDirty = True
		End With
		With rtxSource
			.Name = "rtxSource"
			.Text = ""
			.Multiline = True                                                  ' Windows 默认单行，必须显式开启
			.WordWraps = False                                                 ' 源码不换行：垂直 + 水平滚动条
			.SetBounds 0, 0, 100, 100
			.Designer = @This
			.OnChange = @RtxSourceChange_
			.Font.Name = My.Sys.Drawing.MDRTF_CODE_FONT
			.Font.Size = 10
			.Align = DockStyle.alLeft
			.Width = 260
			.Parent = @This
		End With
		'The order of the children is the order of the docking: editor, splitter, preview
		With spSplit
			.Name = "spSplit"
			.Align = SplitterAlignmentConstants.alLeft
			.Designer = @This
			.OnMoved = @spSplit_Moved_
			.Parent = @This
		End With
		With rtxPreview
			.Name = "rtxPreview"
			.SetBounds 0, 0, 100, 100
			.Multiline = True
			.WordWraps = True                                                  ' 预览自动换行：垂直滚动条
			.ReadOnly = True
			.Align = DockStyle.alClient
			.Designer = @This
			.Parent = @This
		End With
		tmrDebounce.Designer = @This
		tmrDebounce.Interval = 300
		tmrDebounce.OnTimer = @tmrDebounce_Timer_
		tmrDebounce.Enabled = False
	End Constructor

	Private Destructor Markdown
		WDeAllocate(FSyntax)
		WDeAllocate(FImageBase)
		WDeAllocate(FPreviewFont)
	End Destructor
End Namespace
