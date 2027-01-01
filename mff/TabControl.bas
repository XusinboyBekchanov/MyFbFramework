'###############################################################################
'#  TabControl.bi                                                              #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                     #
'#  Based on:                                                                  #
'#   TTabControl.bi                                                            #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.0                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov(2018-2019)  Liu XiaLin                               #
'###############################################################################

#include once "TabControl.bi"

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function TabPage.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "parent": Return FParent
			Case "text": Return FCaption
			Case "caption": Return FCaption
			Case "usevisualstylebackcolor": Return @UseVisualStyleBackColor
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function TabPage.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case "parent": This.Parent = Value
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "parent": If *Cast(My.Sys.Object Ptr, Value) Is TabControl Then This.Parent = Cast(TabControl Ptr, Value)
				Case "text": This.Text = QWString(Value)
				Case "caption": This.Caption = QWString(Value)
				Case "usevisualstylebackcolor": This.UseVisualStyleBackColor = QBoolean(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Property TabControl.GroupName ByRef As WString
		If FGroupName > 0 Then Return *FGroupName Else Return ""
	End Property
	
	Private Property TabControl.GroupName(ByRef Value As WString)
		WLet(FGroupName, Value)
		#ifdef __USE_GTK__
			gtk_notebook_set_group_name(GTK_NOTEBOOK(FHandle), ToUtf8(Value))
		#endif
	End Property
	
	#ifdef __USE_WINAPI__
		Private Sub TabPage.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QTabPage(Sender.Child)
					If .UseVisualStyleBackColor Then
						SetWindowTheme(.Handle, NULL, "TAB")
					End If
					.FTheme = OpenThemeData(.Handle, "Window")
				End With
			End If
		End Sub
	#endif
	
	Private Sub TabPage.ProcessMessage(ByRef msg As Message)
		#ifdef __USE_WINAPI__
			'FTheme = GetWindowTheme(Msg.hWnd)
			Dim As ..Rect rct
			Select Case msg.Msg
			Case WM_DESTROY
				CloseThemeData(FTheme)
			Case WM_CTLCOLORSTATIC ', WM_CTLCOLORBTN
				If UseVisualStyleBackColor AndAlso CBool(Not (g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor)) Then
					If IsAppThemed() Then
						GetClientRect(Cast(HWND, msg.lParam), @rct)
						DrawThemeParentBackground(Cast(HWND, msg.lParam), Cast(HDC, msg.wParam), @rct)
						SetBkMode(Cast(HDC, msg.wParam), Transparent)
						msg.Result = Cast(LRESULT, GetStockObject(NULL_BRUSH))
						Return
					End If
				End If
			Case WM_PAINT
				If UseVisualStyleBackColor AndAlso CBool(Not (g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor)) Then
					If FDarkMode AndAlso msg.hWnd = FHandle Then
						FDarkMode = False
						SetWindowTheme(FHandle, NULL, "TAB")
						FTheme = OpenThemeData(FHandle, "Window")
					End If
					If IsAppThemed() Then
						GetClientRect(msg.hWnd, @rct)
						DrawThemeBackground(FTheme, Cast(HDC, msg.wParam), 10, 0, @rct, NULL) 'TABP_BODY = 10
						'Msg.Result = True
						Return
					End If
				End If
			Case WM_ERASEBKGND
				If UseVisualStyleBackColor AndAlso CBool(Not (g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor)) Then
					If IsAppThemed() Then
						GetClientRect(msg.hWnd, @rct)
						DrawThemeBackground(FTheme, Cast(HDC, msg.wParam), 10, 0, @rct, NULL) 'TABP_BODY = 10
						msg.Result = 1
						Return
					End If
				End If
			Case WM_PRINTCLIENT
				If UseVisualStyleBackColor AndAlso CBool(Not (g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor)) Then
					If IsAppThemed() Then
						Dim As ..Rect rct
						GetClientRect(msg.hWnd, @rct)
						FillRect(Cast(HDC, msg.wParam), @rct, GetStockObject(NULL_BRUSH))
						msg.Result = True
						Return
					End If
				End If
				'Case WM_PAINT, WM_ERASEBKGND
				'	    		Dim As PAINTSTRUCT ps
				'				Dim As HDC hdc = BeginPaint(msg.hwnd, @ps)
				'	    		Dim As RECT rcWin
				'				Dim As RECT rcWnd
				'				Dim As HWND parWnd = GetParent(msg.hwnd)
				'				Dim As HDC parDc = GetDC(parWnd)
				'				GetWindowRect(msg.hwnd, @rcWnd)
				'				ScreenToClient(parWnd, @rcWnd)
				'				GetClipBox(hdc, @rcWin )
				'	    		BitBlt(hdc, rcWin.left, rcWin.top, rcWin.right - rcWin.left, rcWin.bottom - rcWin.top, parDC, rcWnd.left, rcWnd.top, SRC_COPY)
				'				ReleaseDC(parWnd, parDC)
				'				EndPaint(msg.hwnd, @ps)
				'EnableThemeDialogTexture(msg.hwnd, ETDT_ENABLETAB)
			End Select
		#endif
		Base.ProcessMessage(msg)
	End Sub
	
	Private Property TabPage.Index As Integer
		If This.Parent AndAlso *Base.Parent Is TabControl Then
			Return Cast(TabControl Ptr, This.Parent)->IndexOfTab(@This)
		End If
		Return -1
	End Property
	
	Private Sub TabPage.Update()
		If This.Parent AndAlso *Base.Parent Is TabControl Then
			#ifdef __USE_WINAPI__
				If This.Parent->Handle Then
					Dim As TCITEM Ti
					Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
					This.Parent->Perform(TCM_GETITEM, Index, CInt(@Ti))
					Ti.cchTextMax = Len(*FCaption) + 1
					Ti.pszText = FCaption
					If FObject Then Ti.lParam = Cast(LPARAM, FObject)
					If Cast(TabControl Ptr, This.Parent)->Images AndAlso FImageKey <> 0 Then
						Ti.iImage = Cast(TabControl Ptr, This.Parent)->Images->IndexOf(*FImageKey)
					Else
						Ti.iImage = FImageIndex
					End If
					This.Parent->Perform(TCM_SETITEM, Index, CInt(@Ti))
					Ti.lParam = 0
				End If
			#endif
		End If
	End Sub
	
	Private Sub TabPage.SelectTab()
		If This.Parent AndAlso *Base.Parent Is TabControl Then
			Cast(TabControl Ptr, This.Parent)->SelectedTabIndex = Index
		End If
	End Sub
	
	Private Function TabPage.IsSelected() As Boolean
		If This.Parent AndAlso *Base.Parent Is TabControl Then
			Return Cast(TabControl Ptr, This.Parent)->SelectedTabIndex = Index
		End If
		Return False
	End Function
	
	Private Property TabPage.Caption ByRef As WString
		Return This.Text
	End Property
	
	Private Property TabPage.Caption(ByRef Value As WString)
		This.Text = Value
	End Property
	
	Private Property TabPage.Text ByRef As WString
		Return *FCaption
	End Property
	
	Private Property TabPage.Text(ByRef Value As WString)
		WLet(FCaption, Value)
		#ifdef __USE_GTK__
			If GTK_IS_LABEL(_Label) Then
				gtk_label_set_text(GTK_LABEL(_Label), ToUtf8(Value))
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'Control.CreateWnd sets Text = *FText: the caption is kept there too, otherwise the new page would clear it
			If FText = 0 OrElse @Value <> FText Then WLet(FText, Value)
			If FParent AndAlso *Base.Parent Is TabControl Then Cast(TabControl Ptr, FParent)->UpdateTabs
		#elseif defined(__USE_WINAPI__)
			Update
		#endif
	End Property
	
	#ifndef Parent_Off
		Private Property TabPage.Parent As TabControl Ptr
			Return Cast(TabControl Ptr, FParent)
		End Property
		
		Private Property TabPage.Parent(Value As TabControl Ptr)
			If FParent AndAlso Value AndAlso FParent <> Value Then
				Dim As Boolean bDynamic = FDynamic
				FDynamic = False
				Cast(TabControl Ptr, FParent)->DeleteTab(@This)
				FDynamic = bDynamic
			End If
			FParent = Value
			If Value Then Value->AddTab(@This)
		End Property
	#endif
	
	Private Property TabPage.Object As Any Ptr
		Return FObject
	End Property
	
	Private Property TabPage.Object(Value As Any Ptr)
		FObject = Value
		Update
	End Property
	
	Private Property TabPage.ImageIndex As Integer
		Return FImageIndex
	End Property
	
	Private Property TabPage.ImageIndex(Value As Integer)
		FImageIndex = Value
		Update
	End Property
	
	Private Property TabPage.ImageKey ByRef As WString
		If FImageKey > 0 Then Return *FImageKey Else Return ""
	End Property
	
	Private Property TabPage.ImageKey(ByRef Value As WString)
		WLet(FImageKey, Value)
		#ifdef __USE_GTK__
			#ifdef __USE_GTK4__
				gtk_image_set_from_icon_name(GTK_IMAGE(_Icon), ToUtf8(Value))
			#else
				gtk_image_set_from_icon_name(GTK_IMAGE(_Icon), ToUtf8(Value), GTK_ICON_SIZE_MENU)
			#endif
		#elseif defined(__USE_WINAPI__)
			Update
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The picture of the tab (TabControl.UpdateTabs)
			If FParent AndAlso *Base.Parent Is TabControl Then Cast(TabControl Ptr, FParent)->UpdateTabs
		#endif
	End Property
	
	Property TabPage.Visible As Boolean
		Return Base.Visible
	End Property
	
	Property TabPage.Visible(Value As Boolean)
		If FVisible <> Value Then
			FVisible = Value
			If Value Then
				#ifdef __USE_WINAPI__
'					Dim As TCITEMW Ti
'					Dim As Integer LenSt = Len(Caption) + 1
'					Dim As WString Ptr St = CAllocate_(LenSt * Len(WString))
'					St = @Caption
'					Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
'					Ti.pszText    = St
'					Ti.cchTextMax = LenSt
'					If Tabs[FTabCount - 1]->Object Then Ti.lParam = Cast(LPARAM, Tabs[FTabCount - 1]->Object)
'					Ti.iImage = Tabs[FTabCount - 1]->ImageIndex
'					SendMessageW(FHandle, TCM_INSERTITEMW, FTabCount - 1, CInt(@Ti))
				#endif
			Else
				#ifdef __USE_WINAPI__
					'Perform(TCM_DELETEITEM, Index, 0)
				#endif
			End If
		End If
		Base.Visible = Value
	End Property
	
	Private Operator TabPage.Cast As Any Ptr
		Return @This
	End Operator
	
	Private Operator TabPage.Let(ByRef Value As WString)
		Caption = Value
	End Operator
	
	Private Operator TabPage.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator
	
	Private Constructor TabPage
		FObject    = 0
		FImageIndex        = 0
		'Anchor.Left = asAnchor
		'Anchor.Top = asAnchor
		'Anchor.Right = asAnchor
		'Anchor.Bottom = asAnchor
		Caption = " "
		Text    = " "
		WLet(FClassName, "TabPage")
		WLet(FClassAncestor, "Panel")
		Child = @This
		#ifdef __USE_GTK__
			This.RegisterClass "TabPage", @This
		#elseif defined(__USE_WINAPI__)
			Align = DockStyle.alClient
			Base.Style = WS_CHILD Or DS_SETFOREGROUND
			This.OnHandleIsAllocated = @HandleIsAllocated
			This.RegisterClass "TabPage", "Panel"
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Align = DockStyle.alClient
		#endif
	End Constructor
	
	Private Destructor TabPage
		#ifdef __USE_GTK__
			Destroying = True
		#endif
		'If FParent <> 0 Then Parent->DeleteTab(Parent->IndexOf(@This))
		If FCaption Then _Deallocate(FCaption)
		If FImageKey Then _Deallocate(FImageKey)
	End Destructor
	
	#ifndef ReadProperty_Off
		Private Function TabControl.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "tabindex": Return @FTabIndex
			Case "selectedtabindex": Return @FSelectedTabIndex
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function TabControl.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "tabindex": TabIndex = QInteger(Value)
				Case "selectedtabindex": This.SelectedTabIndex = QInteger(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Property TabControl.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property TabControl.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property TabControl.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property TabControl.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	Private Property TabPage.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property TabPage.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property TabPage.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property TabPage.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	Private Property TabControl.SelectedTabIndex As Integer
		#ifdef __USE_GTK__
			Return gtk_notebook_get_current_page(GTK_NOTEBOOK(widget))
		#elseif defined(__USE_WINAPI__)
			Return Perform(TCM_GETCURSEL,0,0)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Return FSelectedTabIndex
		#endif
	End Property
	
	Private Property TabControl.SelectedTabIndex(Value As Integer)
		FSelectedTabIndex = Value
		#ifdef __USE_GTK__
			gtk_notebook_set_current_page(GTK_NOTEBOOK(widget), Value)
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				Perform(TCM_SETCURSEL,FSelectedTabIndex,0)
				Dim Id As Integer = SelectedTabIndex
				For i As Integer = 0 To TabCount - 1
					Tabs[i]->Visible = i = Id
					If FDesignMode Then
						ShowWindow(Tabs[i]->Handle, abs_(i = Id))
						If i <> Id Then SetWindowPos Tabs[i]->Handle, HWND_BOTTOM, 0, 0, 0, 0, SWP_NOMOVE Or SWP_NOSIZE
					End If
				Next i
				RequestAlign
				If OnSelChange Then OnSelChange(*Designer, This, Id)
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			For i As Integer = 0 To FTabCount - 1
				Tabs[i]->Visible = (i = FSelectedTabIndex)
			Next i
			If FHandle Then SetPosition(FHandle, FSelectedTabIndex)
			RequestAlign
			If OnSelChange Then OnSelChange(*Designer, This, FSelectedTabIndex)
		#endif
	End Property
	
	Private Sub TabControl.SetMargins()
		#ifdef __USE_WASM__
			'The pages are in the client element under the tab strip (SETTABS, mff_lib.js)
			Base.SetMargins 0, 0, 0, 0
			Exit Sub
		#elseif defined(__USE_COCOA__)
			'The pages are in the content of NSTabView (mffTabsSetPosition)
			Dim As Long M(3)
			mffTabsMargins(FTabPosition, @M(0))
			Base.SetMargins M(0), M(1), M(2), M(3)
			Exit Sub
		#elseif defined(__USE_APPLE__)
			'The strip of the tabs of the host is at the top, at the bottom or turned at a side (mffTabsSetPosition)
			Select Case FTabPosition
			Case 0: Base.SetMargins mffTabsStripHeight(), 0, 0, 0
			Case 1: Base.SetMargins 0, 0, mffTabsStripHeight(), 0
			Case 3: Base.SetMargins 0, 0, 0, mffTabsStripHeight()
			Case Else: Base.SetMargins 0, mffTabsStripHeight(), 0, 0
			End Select
			Exit Sub
		#elseif defined(__USE_JNI__)
			'The pages are beside the row of the tabs at its side (mffActivity.tabsSet)
			Select Case FTabPosition
			Case 0: Base.SetMargins ItemWidth(-1) + 4, 0, 0, 0
			Case 1: Base.SetMargins 0, 0, ItemWidth(-1) + 4, 0
			Case 3: Base.SetMargins 0, 0, 0, ItemHeight(-1) + 4
			Case Else: Base.SetMargins 0, ItemHeight(-1) + 4, 0, 0
			End Select
			Exit Sub
		#endif
		Select Case FTabPosition
		Case 0: Base.SetMargins 4 + ItemWidth(0), 2, 4, 3
		Case 1: Base.SetMargins 2, 2, 4 + ItemWidth(0), 3
		Case 2: Base.SetMargins 2, 4 + ItemHeight(0), 4, 3
		Case 3: Base.SetMargins 2, 2, 2, 4 + ItemHeight(0)
		End Select
	End Sub
	
	Private Property TabControl.TabPosition As My.Sys.Forms.TabPosition
		Return FTabPosition
	End Property
	
	Private Property TabControl.TabPosition(Value As My.Sys.Forms.TabPosition)
		FTabPosition = Value
		#ifdef __USE_GTK__
			gtk_notebook_set_tab_pos(GTK_NOTEBOOK(widget), FTabPosition)
			For i As Integer = 0 To TabCount - 1
				Select Case FTabPosition
				Case 0, 1
					gtk_label_set_text(GTK_LABEL(Tabs[i]->_Label), ToUtf8(" " & Tabs[i]->Caption & " "))
					gtk_label_set_angle(GTK_LABEL(Tabs[i]->_Label), 90)
				Case 2, 3
					gtk_label_set_text(GTK_LABEL(Tabs[i]->_Label), ToUtf8(Tabs[i]->Caption))
					gtk_label_set_angle(GTK_LABEL(Tabs[i]->_Label), 0)
				End Select
			Next
		#elseif defined(__USE_WINAPI__)
			Select Case FTabPosition
			Case 0
				ChangeStyle(TCS_BOTTOM, False)
				ChangeStyle(TCS_RIGHT, False)
				ChangeStyle(TCS_MULTILINE, True)
				ChangeStyle(TCS_VERTICAL, True)
				ChangeStyle(TCS_OWNERDRAWFIXED, True)
			Case 1
				ChangeStyle(TCS_BOTTOM, False)
				ChangeStyle(TCS_MULTILINE, True)
				ChangeStyle(TCS_VERTICAL, True)
				ChangeStyle(TCS_RIGHT, True)
				ChangeStyle(TCS_OWNERDRAWFIXED, True)
			Case 2
				ChangeStyle(TCS_BOTTOM, False)
				ChangeStyle(TCS_RIGHT, False)
				ChangeStyle(TCS_VERTICAL, False)
				If Not FMultiline Then ChangeStyle(TCS_MULTILINE, False)
				If Not FTabStyle = tsOwnerDrawFixed Then ChangeStyle(TCS_OWNERDRAWFIXED, False)
			Case 3
				ChangeStyle(TCS_RIGHT, False)
				ChangeStyle(TCS_VERTICAL, False)
				ChangeStyle(TCS_BOTTOM, True)
				If Not FMultiline Then ChangeStyle(TCS_MULTILINE, False)
				If Not FTabStyle = tsOwnerDrawFixed Then ChangeStyle(TCS_OWNERDRAWFIXED, False)
			End Select
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			UpdateTabs
		#endif
		SetMargins
	End Property
	
	Private Property TabControl.TabStyle As My.Sys.Forms.TabStyle
		Return FTabStyle
	End Property
	
	Private Property TabControl.TabStyle(Value As My.Sys.Forms.TabStyle)
		FTabStyle = Value
		#ifdef __USE_WINAPI__
			Select Case FTabStyle
			Case 0
				ChangeStyle TCS_BUTTONS, False
				ChangeStyle TCS_OWNERDRAWFIXED, False
				ChangeStyle TCS_TABS, True
			Case 1
				ChangeStyle TCS_TABS, False
				ChangeStyle TCS_OWNERDRAWFIXED, False
				ChangeStyle TCS_BUTTONS, True
			Case 2
				ChangeStyle TCS_TABS, False
				ChangeStyle TCS_BUTTONS, False
				ChangeStyle TCS_OWNERDRAWFIXED, True
			End Select
		#endif
	End Property
	
	Private Property TabControl.FlatButtons As Boolean
		Return FFlatButtons
	End Property
	
	Private Property TabControl.FlatButtons(Value As Boolean)
		FFlatButtons = Value
		#ifdef __USE_WINAPI__
			Select Case FFlatButtons
			Case True
				If (Style And TCS_FLATBUTTONS) <> TCS_FLATBUTTONS Then
					Style = Style Or TCS_FLATBUTTONS
				End If
			Case False
				If (Style And TCS_FLATBUTTONS) = TCS_FLATBUTTONS Then
					Style = Style And Not TCS_FLATBUTTONS
				End If
			End Select
		#endif
		'RecreateWnd
	End Property
	
	Private Property TabControl.Multiline As Boolean
		Return FMultiline
	End Property
	
	Private Property TabControl.Multiline(Value As Boolean)
		FMultiline = Value
		#ifdef __USE_WINAPI__
			Select Case FMultiline
			Case False
				If (Style And TCS_MULTILINE) = TCS_MULTILINE Then
					Style = Style And Not TCS_MULTILINE
				End If
				If (Style And TCS_SINGLELINE) <> TCS_SINGLELINE Then
					Style = Style Or TCS_SINGLELINE
				End If
			Case True
				If (Style And TCS_MULTILINE) <> TCS_MULTILINE Then
					Style = Style Or TCS_MULTILINE
				End If
				If (Style And TCS_SINGLELINE) = TCS_SINGLELINE Then
					Style = Style And Not TCS_SINGLELINE
				End If
			End Select
		#endif
		RecreateWnd
	End Property
	
	Private Property TabControl.Reorderable As Boolean
		Return FReorderable
	End Property
	
	Private Property TabControl.Reorderable(Value As Boolean)
		FReorderable = Value
		#ifdef __USE_GTK__
			For i As Integer = 0 To TabCount - 1
				gtk_notebook_set_tab_reorderable(GTK_NOTEBOOK(widget), Tabs[i]->widget, Value)
			Next
		#endif
	End Property
	
	Private Property TabControl.Detachable As Boolean
		Return FDetachable
	End Property
	
	Private Property TabControl.Detachable(Value As Boolean)
		FDetachable = Value
		#ifdef __USE_GTK__
			For i As Integer = 0 To TabCount - 1
				gtk_notebook_set_tab_detachable(GTK_NOTEBOOK(widget), Tabs[i]->widget, Value)
			Next
		#endif
	End Property
	
	Private Property TabControl.TabCount As Integer
		#ifdef __USE_WINAPI__
			If Handle Then
				FTabCount = Perform(TCM_GETITEMCOUNT,0,0)
			End If
		#endif
		Return FTabCount
	End Property
	
	Private Property TabControl.TabCount(Value As Integer)
	End Property
	
	Private Property TabControl.Tab(Index As Integer) As TabPage Ptr
		Return Tabs[Index]
	End Property
	
	Private Property TabControl.Tab(Index As Integer, Value As TabPage Ptr)
	End Property
	
	Private Property TabControl.SelectedTab As TabPage Ptr
		Var Idx = SelectedTabIndex
		If Idx >= 0 AndAlso Idx <= TabCount - 1 Then
			Return Tabs[Idx]
		Else
			Return 0
		End If
	End Property
	
	Private Property TabControl.SelectedTab(Value As TabPage Ptr)
		SelectedTabIndex = IndexOfTab(Value)
	End Property
	
	Private Function TabControl.ItemHeight(Index As Integer) As Integer
		#ifdef __USE_APPLE__
			'A tab of the strip at the top or at the bottom is as high as the strip (a closed panel of the IDE has this height)
			If FTabPosition <> tpLeft AndAlso FTabPosition <> tpRight AndAlso Index >= -1 Then Return mffTabsStripHeight()
		#endif
		#ifdef __USE_JNI__
			'The row of the tabs has its height also without tabs
			If Index = 0 AndAlso TabCount = 0 Then Index = -1
			If Index = -1 Then
				Dim As Integer iHeight = TabsStripHeight()
				If iHeight > 0 AndAlso ydpi > 0 Then Return UnScaleY(iHeight) - 4
				Return 28
			End If
		#endif
		If Index >= 0 And Index < TabCount Then
			#ifdef __USE_GTK__
				#ifdef __USE_GTK4__
					' Before the first layout (e.g. in OnShow) the tab is not allocated yet: its natural size is returned
					Dim As GtkWidget Ptr TabLabel = gtk_notebook_get_tab_label(GTK_NOTEBOOK(widget), Tabs[Index]->widget)
					Dim As gint Size = gtk_widget_get_allocated_height(TabLabel)
					If Size <= 0 AndAlso TabLabel <> 0 Then gtk_widget_measure(TabLabel, GTK_ORIENTATION_VERTICAL, -1, NULL, @Size, NULL, NULL)
					Return Size
				#elseif Not defined(__USE_GTK2__)
					Return gtk_widget_get_allocated_height(gtk_notebook_get_tab_label(GTK_NOTEBOOK(widget), Tabs[Index]->widget))
				#else
					Return gtk_notebook_get_tab_label(GTK_NOTEBOOK(widget), Tabs[Index]->widget)->allocation.height
				#endif
			#elseif defined(__USE_WINAPI__)
				Dim As ..Rect R
				Perform(TCM_GETITEMRECT, Index, CInt(@R))
				Return UnScaleY(R.Bottom - R.Top)
			#elseif defined(__USE_JNI__)
				'The vertical tabs are turned: the height of a tab is the one of its text estimated
				If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then Return 24 + Len(Tabs[Index]->Caption) * 8
				'The tabs are buttons of Android in the row at the top (mffActivity.tabsSet, its height in pixels)
				Dim As Integer iHeight = TabsStripHeight()
				If iHeight > 0 AndAlso ydpi > 0 Then Return UnScaleY(iHeight) - 4
				Return 28
			#elseif defined(__USE_WASM__)
				'Web: the strip of the tabs is 26 pixels high with its border under it, the pages are at 27 (SETTABS of
				'mff_lib.js): like on Windows the height of a tab and 4 is the top of the pages
				Return 23
			#endif
		End If
		Return 0
	End Function
	
	Private Function TabControl.ItemWidth(Index As Integer) As Integer
		#ifdef __USE_APPLE__
			'The turned strip at a side: a tab is as wide as the strip (a closed panel of the IDE has this width)
			If (FTabPosition = tpLeft OrElse FTabPosition = tpRight) AndAlso Index >= -1 Then Return mffTabsStripHeight()
		#endif
		#ifdef __USE_JNI__
			'The vertical tabs are turned: their width is the one of the column of the tabs, also without tabs
			If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then
				If Index = 0 AndAlso TabCount = 0 Then Index = -1
				If Index = -1 OrElse (Index >= 0 And Index < TabCount) Then
					Dim As Integer iWidth = TabsStripHeight()
					If iWidth > 0 AndAlso xdpi > 0 Then Return UnScaleX(iWidth) - 4
					Return 28
				End If
			End If
		#endif
		If Index >= 0 And Index < TabCount Then
			#ifdef __USE_GTK__
				#ifdef __USE_GTK4__
					' Before the first layout (e.g. in OnShow) the tab is not allocated yet: its natural size is returned
					Dim As GtkWidget Ptr TabLabel = gtk_notebook_get_tab_label(GTK_NOTEBOOK(widget), Tabs[Index]->widget)
					Dim As gint Size = gtk_widget_get_allocated_width(TabLabel)
					If Size <= 0 AndAlso TabLabel <> 0 Then gtk_widget_measure(TabLabel, GTK_ORIENTATION_HORIZONTAL, -1, NULL, @Size, NULL, NULL)
					Return Size
				#elseif Not defined(__USE_GTK2__)
					Return gtk_widget_get_allocated_width(gtk_notebook_get_tab_label(GTK_NOTEBOOK(widget), Tabs[Index]->widget))
				#else
					Return gtk_notebook_get_tab_label(GTK_NOTEBOOK(widget), Tabs[Index]->widget)->allocation.width
				#endif
			#elseif defined(__USE_WINAPI__)
				Dim As ..Rect R
				Perform(TCM_GETITEMRECT, Index, CInt(@R))
				Return UnScaleX(R.Right - R.Left)
			#elseif defined(__USE_JNI__)
				'The width of the button is not known here: the one of its text is estimated
				Return 24 + Len(Tabs[Index]->Caption) * 8
			#elseif defined(__USE_WASM__)
				'Web: the vertical tabs are in a strip of 26 pixels with its border (SETTABS of mff_lib.js), a collapsed
				'panel of the IDE has this width; the width of a tab at the top is the one of its text estimated
				If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then Return 26
				Return 24 + Len(Tabs[Index]->Caption) * 7
			#endif
		End If
		Return 0
	End Function
	
	Private Function TabControl.ItemLeft(Index As Integer) As Integer
		If Index >= 0 And Index < TabCount Then
			#ifdef __USE_WINAPI__
				Dim As ..Rect R
				Perform(TCM_GETITEMRECT, Index, CInt(@R))
				Return UnScaleX(R.Left)
			#endif
		End If
		Return 0
	End Function
	
	Private Function TabControl.ItemTop(Index As Integer) As Integer
		If Index >= 0 And Index < TabCount Then
			#ifdef __USE_WINAPI__
				Dim As ..Rect R
				Perform(TCM_GETITEMRECT, Index, CInt(@R))
				Return UnScaleY(R.Top)
			#endif
		End If
		Return 0
	End Function
	
	#ifdef __USE_WINAPI__
		Private Sub TabControl.WndProc(ByRef Message As Message)
		End Sub
		
		Private Sub TabControl.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QTabControl(Sender.Child)
					If .Images Then .Images->ParentWindow = @Sender
					If .Images AndAlso .Images->Handle Then .Perform(TCM_SETIMAGELIST, 0, CInt(.Images->Handle))
					For i As Integer = 0 To .FTabCount - 1
						Dim As TCITEMW Ti
						Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
						Ti.pszText    = @(.Tabs[i]->Caption)
						Ti.cchTextMax = Len(.Tabs[i]->Caption) + 1
						If .Images AndAlso .Tabs[i]->ImageKey <> "" Then
							Ti.iImage = .Images->IndexOf(.Tabs[i]->ImageKey)
						Else
							Ti.iImage = .Tabs[i]->ImageIndex
						End If
						Ti.lParam = 0
						If .Tabs[i]->Object Then Ti.lParam = Cast(LPARAM, .Tabs[i]->Object)
						'Ti.lParam = Cast(LPARAM, .Handle)
						.Perform(TCM_INSERTITEM, i, CInt(@Ti))
						.SetTabPageIndex(.Tabs[i], i)
						Ti.lParam = 0
						'EnableThemeDialogTexture(.Tabs[i]->Handle, ETDT_ENABLETAB)
						.SetMargins
					Next
					.RequestAlign
					If .TabCount > 0 AndAlso .SelectedTabIndex < .TabCount Then
						.SelectedTabIndex = .FSelectedTabIndex
						'.Tabs[.SelectedTabIndex]->BringToFront()
					End If
				End With
			End If
		End Sub
		
		Private Function TabControl.GetChildTabControl(ParentHwnd As HWND, X As Integer, Y As Integer) As TabControl Ptr
			Dim Result As HWND = ChildWindowFromPoint(ParentHwnd, Type<..Point>(X, Y))
			If Result = 0 OrElse Result = ParentHwnd Then
				Return 0
			ElseIf GetClassNameOf(Result) = MFFWindowClassName("TabControl") Then
				Dim As TabControl Ptr pTabControl = GetProp(Result, "MFFControl")
				If pTabControl->GroupName = GroupName Then Return pTabControl
			End If
			Dim As ..Rect R
			GetWindowRect Result, @R
			MapWindowPoints 0, ParentHwnd, Cast(..Point Ptr, @R), 2
			Return GetChildTabControl(Result, X - R.Left, Y - R.Top)
		End Function
		
		Function TabControl.HookChildProc(hDlg As HWND, uMsg As UINT, wParam As WPARAM, lParam As LPARAM) As LRESULT
			Dim As TabControl Ptr tc = GetProp(hDlg, "MFFControl")
			If tc Then
				Dim Message As Message
				Message = Type(tc, hDlg, uMsg, wParam, lParam, 0, LoWord(wParam), HiWord(wParam), LoWord(lParam), HiWord(lParam), Message.Captured)
				tc->UpDownControl.ProcessMessage(Message)
				If Message.Handled Then
					Return Message.Result
				ElseIf Message.Result = -1 Then
					Return Message.Result
				ElseIf Message.Result = -2 Then
					uMsg = Message.Msg
					wParam = Message.wParam
					lParam = Message.lParam
				ElseIf Message.Result <> 0 Then
					Return Message.Result
				End If
			End If
			Return CallWindowProc(GetProp(hDlg, "@@@@Proc"), hDlg, uMsg, wParam, lParam)
		End Function
	#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		Private Sub TabControl.WndProc(ByRef Message As Message)
		End Sub
		
		Private Sub TabControl.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QTabControl(Sender.Child)
					.SetMargins
					.UpdateTabs
					.RequestAlign
				End With
			End If
		End Sub
		
		Private Sub TabControl.UpdateTabs()
			If FHandle = 0 Then Exit Sub
			#ifdef __USE_WASM__
				'The place of the tab strip (SETTABS of mff_lib.js)
				SetAttribute(FHandle, "data-tabpos", Str(FTabPosition))
			#elseif defined(__USE_JNI__)
				'The side of the row of the tabs (mffActivity.tabsSetPosition), before SetTabs makes it
				SetTabsPosition(FHandle, FTabPosition)
		#elseif defined(__USE_APPLE__)
				SetTabsPosition(FHandle, FTabPosition)
			#endif
			Dim As UString Titles
			For i As Integer = 0 To FTabCount - 1
				If i > 0 Then Titles &= Chr(10)
				Titles &= Tabs[i]->Caption
				'"Caption\tx\tPicture": the close button and the picture of the tab (SETTABS of mff_lib.js, mffActivity.tabsSet)
				Titles &= Chr(9) & IIf(ShowCloseButtons, "x", "") & Chr(9) & FindResourceFile(Tabs[i]->ImageKey)
			Next i
			SetTabs(FHandle, ToUtf8(Titles))
			If FSelectedTabIndex >= FTabCount Then FSelectedTabIndex = FTabCount - 1
			If FSelectedTabIndex < 0 AndAlso FTabCount > 0 Then FSelectedTabIndex = 0
			SetPosition(FHandle, FSelectedTabIndex)
			For i As Integer = 0 To FTabCount - 1
				Tabs[i]->Visible = (i = FSelectedTabIndex)
			Next i
		End Sub
	#endif
	
	Private Sub TabControl.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Message.Msg = CM_CHANGE Then
				Dim As Integer NewIndex
				#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					NewIndex = Message.wParam
					'The close button of the tab -1 - Index
					If NewIndex < 0 Then
						Dim As Integer CloseIndex = -1 - NewIndex
						If CloseIndex < FTabCount AndAlso OnTabClose <> 0 Then OnTabClose(*Designer, This, Tabs[CloseIndex])
						Message.Handled = True
						Exit Sub
					End If
				#else
					'The close button of a tab (SETTABS of mff_lib.js): data-close is its index
					Dim As ZString Ptr pClose = GetAttribute(FHandle, "data-close")
					Dim As Integer CloseIndex = IIf(pClose <> 0 AndAlso *pClose <> "", ValInt(*pClose), -1)
					If pClose Then FreePtr(pClose)
					If CloseIndex >= 0 Then
						SetAttribute(FHandle, "data-close", "")
						If CloseIndex < FTabCount AndAlso OnTabClose <> 0 Then OnTabClose(*Designer, This, Tabs[CloseIndex])
						Message.Handled = True
						Exit Sub
					End If
					NewIndex = GetPosition(FHandle)
				#endif
				If NewIndex <> FSelectedTabIndex Then
					Dim As Boolean Cancel
					If OnSelChanging Then OnSelChanging(*Designer, This, Cancel)
					If Cancel Then
						SetPosition(FHandle, FSelectedTabIndex)
					Else
						SelectedTabIndex = NewIndex
					End If
				End If
				Message.Handled = True
			End If
		#endif
		#ifdef __USE_WINAPI__
			Select Case Message.Msg
			Case WM_PARENTNOTIFY
				Select Case Message.wParamLo
				Case WM_CREATE
					If Message.wParamHi = 1 Then
						Dim h As HWND = Cast(HWND, Message.lParam)
						UpDownControl.Handle = h
						If GetWindowLongPtr(h, GWLP_WNDPROC) <> @HookChildProc Then
							SetProp(h, "MFFControl", This.Child)
							SetProp(h, "@@@@Proc", Cast(..WNDPROC, SetWindowLongPtr(h, GWLP_WNDPROC, CInt(@HookChildProc))))
						End If
					End If
				End Select
			Case WM_DPICHANGED
				If Images Then Images->SetImageSize Images->ImageWidth, Images->ImageHeight, xdpi, ydpi
				If Images AndAlso Images->Handle Then Perform(TCM_SETIMAGELIST, 0, CInt(Images->Handle))
			Case CM_DRAWITEM
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					Message.Result = -1
					Exit Sub
				End If
				If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then
					Dim As LOGFONT LogRec
					Dim As HFONT OldFontHandle, NewFontHandle
					Dim hdc As HDC
					GetObject Font.Handle, SizeOf(LogRec), @LogRec
					LogRec.lfEscapement = 90 * 10
					NewFontHandle = CreateFontIndirect(@LogRec)
					hdc = GetDC(FHandle)
					OldFontHandle = SelectObject(hdc, NewFontHandle)
					SetBkMode(hdc, TRANSPARENT)
					For i As Integer = 0 To TabCount - 1
						.TextOut(hdc, IIf(FTabPosition = tpLeft, ScaleX(2), ScaleX(This.Width - ItemWidth(i))), ScaleY(ItemTop(i) + ItemHeight(i) - 5), Tabs[i]->Caption, Len(Tabs[i]->Caption))
					Next i
					SetBkMode(hdc,OPAQUE)
					NewFontHandle = SelectObject(hdc, OldFontHandle)
					ReleaseDC FHandle, hdc
					DeleteObject(NewFontHandle)
				End If
				Message.Result = 0
			Case WM_SIZE
			Case WM_DESTROY
				If Images Then Perform(TCM_SETIMAGELIST, 0, 0)
			Case WM_THEMECHANGED
				
			Case WM_ERASEBKGND
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					Message.Result = -1
					Exit Sub
				End If
			Case WM_PAINT, WM_NCPAINT
				If g_darkModeSupported AndAlso g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor Then
					If Not FDarkMode Then
						FDarkMode = True
						'SetWindowTheme(FHandle, "DarkMode::Menu", nullptr)
						SetWindowTheme(FHandle, "DarkMode_ImmersiveStart", nullptr) ' DarkMode
						AllowDarkModeForWindow(FHandle, g_darkModeEnabled)
						Brush.Handle = hbrBkgnd
						SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
						Repaint
					End If
					Dim As HDC Dc, memDC
					Dim As HBITMAP Bmp
					Dim As PAINTSTRUCT Ps
					Dc = BeginPaint(Handle, @Ps)
					Canvas.SetHandle Dc
					If OnPaint Then OnPaint(*Designer, This, Canvas)
					FillRect Dc, @Ps.rcPaint, Brush.Handle
					Dim As LOGFONT LogRec
					Dim As HFONT OldFontHandle, NewFontHandle
					If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then
						GetObject Font.Handle, SizeOf(LogRec), @LogRec
						LogRec.lfEscapement = 90 * 10
						NewFontHandle = CreateFontIndirect(@LogRec)
						OldFontHandle = SelectObject(Dc, NewFontHandle)
					Else
						OldFontHandle = SelectObject(Dc, Font.Handle)
					End If
					SetTextColor(Dc, darkTextColor)
					SetBkMode(Dc, TRANSPARENT)
					For i As Integer = 0 To TabCount - 1
						Dim As ..Rect R
						Perform(TCM_GETITEMRECT, i, CInt(@R))
						If i = SelectedTabIndex Then
							FillRect(Dc, @R, hbrHlBkgnd)
						End If
						If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then
							.TextOut(Dc, IIf(FTabPosition = tpLeft, ScaleX(2), ScaleX(This.Width - ItemWidth(i))), ScaleY(ItemTop(i) + ItemHeight(i) - 5), Tabs[i]->Caption, Len(Tabs[i]->Caption))
						Else
							If Images Then
								ImageList_Draw(Images->Handle, IIf(Tabs[i]->ImageKey <> "", Images->IndexOf(Tabs[i]->ImageKey), Tabs[i]->ImageIndex), Dc, R.Left + ScaleX(4), R.Top + 2, ILD_TRANSPARENT)
								.TextOut(Dc, R.Left + ScaleX(10) + ScaleX(Images->ImageWidth), R.Top + ScaleY(3), Tabs[i]->Caption, Len(Tabs[i]->Caption))
							Else
								.TextOut(Dc, R.Left + ScaleX(5), R.Top + ScaleY(3), Tabs[i]->Caption, Len(Tabs[i]->Caption))
							End If
						End If
					Next i
					SetBkMode(Dc, OPAQUE)
					NewFontHandle = SelectObject(Dc, OldFontHandle)
					If FTabPosition = tpLeft OrElse FTabPosition = tpRight Then
						DeleteObject(NewFontHandle)
					End If
					Canvas.UnSetHandle
					EndPaint Handle, @Ps
					Message.Result = 0
					Return
				Else
					If FDarkMode Then
						FDarkMode = False
						'SetWindowTheme(FHandle, "DarkMode::Menu", nullptr)
						SetWindowTheme(FHandle, NULL, NULL) ' DarkMode
						AllowDarkModeForWindow(FHandle, g_darkModeEnabled)
						If FBackColor = -1 Then
							Brush.Handle = 0
						Else
							Brush.Color = FBackColor
						End If
						SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
						Repaint
						'If Images Then
						'	Images->SetImageSize Images->ImageWidth, Images->ImageHeight, 0, 0
						'	Images->SetImageSize Images->ImageWidth, Images->ImageHeight, xdpi, xdpi
						'	If Images->Handle Then Perform(TCM_SETIMAGELIST, 0, CInt(Images->Handle))
						'End If
					End If
				End If
			Case WM_LBUTTONDOWN
				DownButton = 0
				FMousePos = Message.lParamLo
				SetCapture FHandle
			Case WM_LBUTTONUP
				DownButton = -1
				DownTab = 0
				ReleaseCapture
			Case WM_MOUSEMOVE
				If CInt(FReorderable) AndAlso CInt(DownButton = 0) Then
					Dim As ..Rect R1, R2, R3
					If DownTab = 0 Then DownTab = SelectedTab
					If DownTab <> 0 Then
						Dim As TabControl Ptr pTabControl = DownTab->Parent
						Dim As My.Sys.Drawing.Point pt = Type<My.Sys.Drawing.Point>(Message.lParamLo, Message.lParamHi)
						ClientToScreen(pt)
						pTabControl->ScreenToClient(pt)
						Var SelTbIndex = DownTab->Index
						pTabControl->Perform(TCM_GETITEMRECT, SelTbIndex, CInt(@R1))
						If pt.X < R1.Left AndAlso SelTbIndex > 0 Then
							pTabControl->Perform(TCM_GETITEMRECT, SelTbIndex - 1, CInt(@R2))
							If pt.X < R2.Left + FMousePos - R1.Left Then
								pTabControl->ReorderTab pTabControl->Tabs[SelTbIndex], SelTbIndex - 1
								pTabControl->Perform(TCM_GETITEMRECT, SelTbIndex - 1, CInt(@R3))
								FMousePos = R3.Left + FMousePos - R1.Left
							End If
						ElseIf pt.X > R1.Right AndAlso SelTbIndex < pTabControl->TabCount - 1 Then
							pTabControl->Perform(TCM_GETITEMRECT, SelTbIndex + 1, CInt(@R2))
							If pt.X > R2.Right - R2.Left + FMousePos - R1.Left Then
								pTabControl->ReorderTab pTabControl->Tabs[SelTbIndex], SelTbIndex + 1
								pTabControl->Perform(TCM_GETITEMRECT, SelTbIndex + 1, CInt(@R3))
								FMousePos = R3.Left + FMousePos - R1.Left
							End If
						End If
					End If
				End If
				If CInt(FDetachable) AndAlso CInt(DownButton = 0) Then
					Dim As ..Rect R1, R2, R3
					Dim As Control Ptr ParentForm = GetForm
					If DownTab = 0 Then DownTab = SelectedTab
					If DownTab <> 0 Then
						If ParentForm <> 0 AndAlso ParentForm->Handle Then
							Dim As Point pt
							GetCursorPos @pt
							..ScreenToClient ParentForm->Handle, @pt
							Dim As TabControl Ptr pTabControl = GetChildTabControl(ParentForm->Handle, pt.X, pt.Y)
							If pTabControl <> 0 AndAlso pTabControl <> DownTab->Parent Then
								DownTab->Parent->Perform(TCM_GETITEMRECT, DownTab->Index, CInt(@R1))
								DownTab->Parent = pTabControl
								DownTab->SelectTab
								pTabControl->Perform(TCM_GETITEMRECT, DownTab->Index, CInt(@R3))
								FMousePos = R3.Left + FMousePos - R1.Left
							End If
						End If
					End If
				End If
			Case CM_COMMAND
			Case CM_NOTIFY
				Dim As LPNMHDR NM
				NM = Cast(LPNMHDR,Message.lParam)
				If NM->code = TCN_SELCHANGE Then
					SelectedTabIndex = SelectedTabIndex
				ElseIf NM->code = TCN_SELCHANGING Then
					Dim As Boolean bCancel = False
					If OnSelChanging Then OnSelChanging(*Designer, This, bCancel)
					If bCancel Then
						Message.Result = -1
						Return
					End If
				End If
			Case WM_NCHITTEST
				If FDesignMode Then Exit Sub
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Function TabControl.AddTab(ByRef Caption As WString, aObject As Any Ptr = 0, ImageIndex As Integer = -1) As TabPage Ptr
		FTabCount += 1
		Dim tp As TabPage Ptr = _New( TabPage)
		tp->FDynamic = True
		tp->Caption = Caption
		tp->Object = aObject
		tp->ImageIndex = ImageIndex
		Tabs = _Reallocate(Tabs, SizeOf(TabPage Ptr) * FTabCount)
		Tabs[FTabCount - 1] = tp
		#ifdef __USE_GTK__
			If widget Then
				#ifndef __USE_GTK2__
					tp->_Box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 1)
					#ifdef __USE_GTK4__
						' The children packed at the end expand (gtk_box_pack_end), the tab must not take the whole bar
						gtk_widget_set_hexpand(tp->_Box, False)
					#endif
				#else
					tp->_Box = gtk_hbox_new(False, 1)
				#endif
				#ifdef __USE_GTK4__
					tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey))
				#else
					tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey), GTK_ICON_SIZE_MENU)
				#endif
				gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Icon)
				tp->_Label = gtk_label_new(ToUtf8(tp->Caption))
				gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Label)
				'gtk_box_pack_end (GTK_BOX (tp->_box), tp->_label, TRUE, TRUE, 0)
				gtk_widget_show_all(tp->_Box)
				gtk_notebook_append_page(GTK_NOTEBOOK(widget), tp->widget, tp->_Box)
				gtk_notebook_set_tab_reorderable(GTK_NOTEBOOK(widget), tp->widget, FReorderable)
				gtk_notebook_set_tab_detachable(GTK_NOTEBOOK(widget), tp->widget, FDetachable)
				'gtk_notebook_append_page(gtk_notebook(widget), tp->widget, gtk_label_new(ToUTF8(Caption)))
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				Dim As TCITEMW Ti
				Dim As Integer LenSt = Len(Caption) + 1
				Dim As WString Ptr St = _CAllocate(LenSt * Len(WString))
				St = @Caption
				Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
				Ti.pszText    = St
				Ti.cchTextMax = LenSt
				If Tabs[FTabCount - 1]->Object Then Ti.lParam = Cast(LPARAM, Tabs[FTabCount - 1]->Object)
				Ti.iImage = Tabs[FTabCount - 1]->ImageIndex
				SendMessageW(FHandle, TCM_INSERTITEMW, FTabCount - 1, CInt(@Ti))
				SetTabPageIndex(tp, FTabCount - 1)
				Ti.lParam = 0
			End If
			SetMargins
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			SetMargins
		#endif
		This.Add(tp)
		#ifdef __USE_GTK4__
			' GtkNotebook hides the tab of a hidden page, and GTK4 has no show_all to restore it
			tp->Visible = True
		#else
			tp->Visible = FTabCount = 1
		#endif
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			UpdateTabs
		#endif
		If OnTabAdded Then OnTabAdded(*Designer, This, Tabs[FTabCount - 1], FTabCount - 1)
		Return Tabs[FTabCount - 1]
	End Function
	
	Private Function TabControl.AddTab(ByRef Caption As WString, aObject As Any Ptr = 0, ByRef ImageKey As WString) As TabPage Ptr
		Dim tb As TabPage Ptr
		If Images Then
			tb = AddTab(Caption, aObject, Images->IndexOf(ImageKey))
		Else
			tb = AddTab(Caption, aObject, -1)
		End If
		If tb Then tb->ImageKey = ImageKey
		Return tb
	End Function
	
	Private Sub TabControl.AddTab(ByRef tp As TabPage Ptr)
		FTabCount += 1
		'tp->TabPageControl = @This
		Tabs = _Reallocate(Tabs, SizeOf(TabPage Ptr) * FTabCount)
		Tabs[FTabCount - 1] = tp
		If tp->Parent <> 0 AndAlso tp->Parent <> @This Then
			Dim As Boolean bDynamic = tp->FDynamic
			tp->FDynamic = False
			Cast(TabControl Ptr, tp->Parent)->DeleteTab(tp)
			tp->FDynamic = bDynamic
		End If
		#ifdef __USE_GTK__
			If widget Then
				#ifndef __USE_GTK2__
					tp->_Box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 1)
					#ifdef __USE_GTK4__
						' The children packed at the end expand (gtk_box_pack_end), the tab must not take the whole bar
						gtk_widget_set_hexpand(tp->_Box, False)
					#endif
				#else
					tp->_Box = gtk_hbox_new(False, 1)
				#endif
				#ifdef __USE_GTK4__
					tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey))
				#else
					tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey), GTK_ICON_SIZE_MENU)
				#endif
				gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Icon)
				tp->_Label = gtk_label_new(ToUtf8(tp->Caption))
				gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Label)
				'gtk_box_pack_end (GTK_BOX (tp->_box), tp->_label, TRUE, TRUE, 0)
				gtk_widget_show_all(tp->_Box)
				gtk_notebook_append_page(GTK_NOTEBOOK(widget), tp->widget, tp->_Box)
				gtk_notebook_set_tab_reorderable(GTK_NOTEBOOK(widget), tp->widget, FReorderable)
				gtk_notebook_set_tab_detachable(GTK_NOTEBOOK(widget), tp->widget, FDetachable)
				'RequestAlign
			End If
			#ifdef __USE_GTK4__
				' GtkNotebook hides the tab of a hidden page, and GTK4 has no show_all to restore it
				tp->Visible = True
			#else
				tp->Visible = FTabCount = 1
			#endif
			If widget Then
				'Only the new page: show_all of the notebook showed also the hidden controls of the other pages
				If tp->widget Then gtk_widget_show_all(tp->widget)
				gtk_widget_show(widget)
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				Dim As TCITEMW Ti
				Dim As WString Ptr St
				WLet(St, tp->Caption)
				Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
				Ti.pszText    = St
				Ti.cchTextMax = Len(tp->Caption)
				If tp->Object Then Ti.lParam = Cast(LPARAM, tp->Object)
				If tp->ImageKey <> "" AndAlso Images Then
					Ti.iImage = Images->IndexOf(tp->ImageKey)
				Else
					Ti.iImage = tp->ImageIndex
				End If
				SendMessageW(FHandle, TCM_INSERTITEMW, FTabCount - 1, CInt(@Ti))
				SetTabPageIndex(tp, FTabCount - 1)
				Ti.lParam = 0
				WDeAllocate(St)
			End If
			SetMargins
			tp->Visible = FTabCount = 1
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			SetMargins
			tp->Visible = FTabCount = 1
		#endif
		This.Add(Tabs[FTabCount - 1])
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			UpdateTabs
		#endif
		If OnTabAdded Then OnTabAdded(*Designer, This, Tabs[FTabCount - 1], FTabCount - 1)
		Tabs[FTabCount - 1]->SendToBack
	End Sub
	
	Private Sub TabControl.ReorderTab(ByVal tp As TabPage Ptr, Index As Integer, bNoActivate As Boolean = False)
		Dim As Integer i
		Dim As TabPage Ptr It
		If Index >= 0 And Index <= FTabCount -1 Then
			If Index < tp->Index Then
				For i = tp->Index - 1 To Index Step -1
					It = Tabs[i]
					Tabs[i + 1] = It
					If i = Index Then
						Tabs[Index] = tp
						SetTabPageIndex(tp, Index)
					End If
					Tabs[i + 1]->Update
					SetTabPageIndex(It, i + 1)
				Next i
				Tabs[Index]->Update
			Else
				For i = tp->Index + 1 To Index
					It = Tabs[i]
					Tabs[i - 1] = It
					Tabs[i - 1]->Update
					SetTabPageIndex(It, i - 1)
				Next i
				Tabs[Index] = tp
				Tabs[Index]->Update
				SetTabPageIndex(tp, Index)
			End If
			#ifdef __USE_GTK__
				'Nothing to do after a drag: the page is there already
				If widget <> 0 AndAlso tp->widget <> 0 Then gtk_notebook_reorder_child(GTK_NOTEBOOK(widget), tp->widget, Index)
			#endif
			If Not bNoActivate Then SelectedTabIndex = Index
			If OnTabReordered Then OnTabReordered(*Designer, This, tp, Index)
		End If
	End Sub
	
	Private Sub TabControl.SetTabPageIndex(tp As TabPage Ptr, Index As Integer)
		#ifdef __USE_WINAPI__
			If tp AndAlso tp->Handle Then
				SetProp(tp->Handle, "@@@Index", Cast(.HANDLE, Index))
			End If
		#endif
	End Sub
	
	Private Sub TabControl.DeleteTab(Index As Integer)
		Dim As Integer i
		Dim As TabPage Ptr It, Prev
		If Index >= 0 And Index <= FTabCount - 1 Then
			Prev = Tabs[Index]
			Prev->Parent = 0
			This.Remove(Tabs[Index])
			If Prev->FDynamic Then _Delete(Prev)
			For i = Index + 1 To FTabCount - 1
				It = Tabs[i]
				Tabs[i - 1] = It
				SetTabPageIndex(It, i - 1)
			Next i
			FTabCount -= 1
			If FTabCount = 0 Then
				_Deallocate(Tabs)
				Tabs = 0
			Else
				Tabs = _Reallocate(Tabs, FTabCount * SizeOf(TabPage Ptr))
			End If
			#ifdef __USE_GTK__
				gtk_notebook_remove_page(GTK_NOTEBOOK(widget), Index)
			#elseif defined(__USE_WINAPI__)
				Perform(TCM_DELETEITEM, Index, 0)
			#endif
			If Index > 0 Then
				SelectedTabIndex = Index - 1
			ElseIf Index < TabCount - 1 Then
				SelectedTabIndex = Index + 1
			End If
			If FTabCount = 0 Then SetMargins
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				UpdateTabs
			#endif
			If OnTabRemoved Then OnTabRemoved(*Designer, This, Prev, Index)
		End If
	End Sub
	
	Private Sub TabControl.DeleteTab(Value As TabPage Ptr)
		DeleteTab IndexOfTab(Value)
	End Sub
	
	Private Function TabControl.InsertTab(Index As Integer, ByRef Caption As WString, AObject As Any Ptr = 0) As TabPage Ptr
		Dim As Integer i
		Dim As TabPage Ptr It, tp
		#ifdef __USE_WINAPI__
			Dim As TCITEM Ti
			Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
		#endif
		Dim As Integer iIndex = Index
		If iIndex < 0 Then
			iIndex = 0
		ElseIf iIndex > FTabCount Then
			iIndex = FTabCount
		End If
		'If Index >= 0 And Index <= FTabCount -1 Then
			FTabCount += 1
			Tabs = _Reallocate(Tabs,FTabCount*SizeOf(TabPage Ptr))
			'From the end: moving forward would copy the same tab into all the next places
			For i = FTabCount - 2 To iIndex Step -1
				It = Tabs[i]
				Tabs[i + 1] = It
				SetTabPageIndex(It, i + 1)
			Next i
			tp = _New( TabPage)
			Tabs[iIndex] = tp
			tp->FDynamic = True
			tp->Caption = Caption
			tp->Object = AObject
			'tp->TabPageControl = @This
			#ifdef __USE_GTK__
				If widget Then
					#ifndef __USE_GTK2__
						tp->_Box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 1)
						#ifdef __USE_GTK4__
							' The children packed at the end expand (gtk_box_pack_end), the tab must not take the whole bar
							gtk_widget_set_hexpand(tp->_Box, False)
						#endif
					#else
						tp->_Box = gtk_hbox_new(False, 1)
					#endif
					#ifdef __USE_GTK4__
						tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey))
					#else
						tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey), GTK_ICON_SIZE_MENU)
					#endif
					gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Icon)
					tp->_Label = gtk_label_new(ToUtf8(tp->Caption))
					gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Label)
					'gtk_box_pack_end (GTK_BOX (tp->_box), tp->_label, TRUE, TRUE, 0)
					gtk_widget_show_all(tp->_Box)
					gtk_notebook_insert_page(GTK_NOTEBOOK(widget), tp->widget, tp->_Box, iIndex)
					gtk_notebook_set_tab_reorderable(GTK_NOTEBOOK(widget), tp->widget, FReorderable)
					gtk_notebook_set_tab_detachable(GTK_NOTEBOOK(widget), tp->widget, FDetachable)
					'gtk_notebook_append_page(gtk_notebook(widget), tp->widget, gtk_label_new(ToUTF8(Caption)))
				End If
			#elseif defined(__USE_WINAPI__)
				Ti.pszText    = @(tp->Caption)
				Ti.cchTextMax = Len(tp->Caption) + 1
				If tp->Object Then Ti.lParam = Cast(LPARAM, tp->Object)
				Perform(TCM_INSERTITEM, iIndex, CInt(@Ti))
				SetTabPageIndex(tp, iIndex)
				Ti.lParam = 0
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			#endif
			SetMargins
			This.Add(tp)
			#ifdef __USE_GTK4__
				' GtkNotebook hides the tab of a hidden page, and GTK4 has no show_all to restore it
				tp->Visible = True
			#else
				tp->Visible = FTabCount = 1
			#endif
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				UpdateTabs
			#endif
			If OnTabAdded Then OnTabAdded(*Designer, This, tp, iIndex)
			Return Tabs[iIndex]
		'End If
		'Return 0
	End Function
	
	Private Sub TabControl.InsertTab(ByVal Index As Integer, ByRef tp As TabPage Ptr)
		'The page is at Index in Tabs too, like in the tabs of GTK and Windows (and in UpdateTabs of the Web and Android)
		If Index < 0 Then Index = 0
		If Index > FTabCount Then Index = FTabCount
		FTabCount += 1
		'tp->TabPageControl = @This
		Tabs = _Reallocate(Tabs, SizeOf(TabPage Ptr) * FTabCount)
		For i As Integer = FTabCount - 2 To Index Step -1
			Tabs[i + 1] = Tabs[i]
			SetTabPageIndex(Tabs[i + 1], i + 1)
		Next i
		Tabs[Index] = tp
		#ifdef __USE_GTK__
			If widget Then
				#ifndef __USE_GTK2__
					tp->_Box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 1)
					#ifdef __USE_GTK4__
						' The children packed at the end expand (gtk_box_pack_end), the tab must not take the whole bar
						gtk_widget_set_hexpand(tp->_Box, False)
					#endif
				#else
					tp->_Box = gtk_hbox_new(False, 1)
				#endif
				#ifdef __USE_GTK4__
					tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey))
				#else
					tp->_Icon = gtk_image_new_from_icon_name(ToUtf8(tp->ImageKey), GTK_ICON_SIZE_MENU)
				#endif
				gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Icon)
				tp->_Label = gtk_label_new(ToUtf8(tp->Caption))
				gtk_container_add (GTK_CONTAINER (tp->_Box), tp->_Label)
				'gtk_box_pack_end (GTK_BOX (tp->_box), tp->_label, TRUE, TRUE, 0)
				gtk_widget_show_all(tp->_Box)
				gtk_notebook_insert_page(GTK_NOTEBOOK(widget), tp->widget, tp->_Box, Index)
				gtk_notebook_set_tab_reorderable(GTK_NOTEBOOK(widget), tp->widget, FReorderable)
				gtk_notebook_set_tab_detachable(GTK_NOTEBOOK(widget), tp->widget, FDetachable)
				'RequestAlign
			End If
			#ifdef __USE_GTK4__
				' GtkNotebook hides the tab of a hidden page, and GTK4 has no show_all to restore it
				tp->Visible = True
			#else
				tp->Visible = FTabCount = 1
			#endif
			If widget Then
				'Only the new page: show_all of the notebook showed also the hidden controls of the other pages
				If tp->widget Then gtk_widget_show_all(tp->widget)
				gtk_widget_show(widget)
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				Dim As TCITEMW Ti
				Dim As WString Ptr St
				WLet(St, tp->Caption)
				Ti.mask = TCIF_TEXT Or TCIF_IMAGE Or TCIF_PARAM
				Ti.pszText    = St
				Ti.cchTextMax = Len(tp->Caption)
				If tp->Object Then Ti.lParam = Cast(LPARAM, tp->Object)
				Ti.iImage = tp->ImageIndex
				SendMessageW(FHandle, TCM_INSERTITEMW, Index, CInt(@Ti))
				SetTabPageIndex(tp, Index)
				Ti.lParam = 0
			End If
			SetMargins
			tp->Visible = FTabCount = 1
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			SetMargins
			tp->Visible = FTabCount = 1
		#endif
		This.Add(Tabs[Index])
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			UpdateTabs
		#endif
		If OnTabAdded Then OnTabAdded(*Designer, This, Tabs[Index], Index)
	End Sub
	
	Private Operator TabControl.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator
	
	Private Function TabControl.IndexOfTab(Value As TabPage Ptr) As Integer
		Dim As Integer i
		For i = 0 To TabCount - 1
			If Tabs[i] = Value Then Return i
		Next i
		Return -1
	End Function
	
	#ifdef __USE_GTK__
		Private Sub TabControl.TabControl_SwitchPage Cdecl(notebook As GtkNotebook Ptr, page As GtkWidget Ptr, page_num As UInteger, user_data As Any Ptr)
			Dim As TabControl Ptr tc = user_data
			If tc AndAlso tc->Tabs[page_num] Then
				' GTK switches the page when the current page is removed. Like on WinAPI (TCM_DELETEITEM),
				' do not raise selection events then: the owner may be in its destructor
				For i As Integer = 0 To tc->FTabCount - 1
					If tc->Tabs[i] <> 0 AndAlso tc->Tabs[i]->Destroying Then Return
				Next
				If tc->OnSelChanging Then
					Dim As Boolean bCancel = False
					tc->OnSelChanging(*tc->Designer, *tc, bCancel)
					If bCancel Then
						g_signal_stop_emission_by_name(notebook, "switch-page")
						Return
					End If
				End If
				tc->Tabs[page_num]->RequestAlign
				If tc->OnSelChange Then tc->OnSelChange(*tc->Designer, *tc, page_num)
			End If
		End Sub
		
		#ifdef __USE_GTK4__
			'The theme gives the tabs of the header a negative margin (they are over the border of the header): with no
			'tab the height of the tabs was negative (Gtk-WARNING GtkGizmo (tabs) reported min height -3) when the last
			'tab was closed. An empty notebook has the class mff-empty, its tabs have no margin
			Private Sub TabControlEmptyClass(ByVal notebook As GtkWidget Ptr)
				Dim As GdkDisplay Ptr display = gdk_display_get_default()
				If display <> 0 AndAlso g_object_get_data(G_OBJECT(display), "mff-tabcontrol-css") = 0 Then
					g_object_set_data(G_OBJECT(display), "mff-tabcontrol-css", Cast(gpointer, 1))
					Dim As GtkCssProvider Ptr Provider = gtk_css_provider_new()
					gtk4compat_css_provider_load_from_string(Provider, "notebook.mff-empty > header > tabs { margin: 0; }")
					gtk_style_context_add_provider_for_display(display, GTK_STYLE_PROVIDER(Provider), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION)
					g_object_unref(Provider)
				End If
				If gtk_notebook_get_n_pages(GTK_NOTEBOOK(notebook)) = 0 Then
					gtk_widget_add_css_class(notebook, "mff-empty")
				Else
					gtk_widget_remove_css_class(notebook, "mff-empty")
				End If
			End Sub
			
		#endif
		Private Sub TabControl.TabControl_PageAdded Cdecl(notebook As GtkNotebook Ptr, page As GtkWidget Ptr, page_num As UInteger, user_data As Any Ptr)
			Dim As TabControl Ptr tc = user_data
			#ifdef __USE_GTK4__
				TabControlEmptyClass(GTK_WIDGET(notebook))
			#endif
			Dim As TabPage Ptr tp = Cast(Any Ptr, g_object_get_data(G_OBJECT(page), "MFFControl"))
			If tc->IndexOfTab(tp) = -1 Then
				tc->FTabCount += 1
				tc->Tabs = _Reallocate(tc->Tabs, tc->FTabCount * SizeOf(TabPage Ptr))
				Dim As TabPage Ptr It
				For i As Integer = page_num To tc->FTabCount - 2
					It = tc->Tabs[i]
					tc->Tabs[i + 1] = It
				Next i
				If tc->OnTabAdded Then tc->OnTabAdded(*tc->Designer, *tc, tp, page_num)
			End If
		End Sub
		
		Private Sub TabControl.TabControl_PageRemoved Cdecl(notebook As GtkNotebook Ptr, page As GtkWidget Ptr, page_num As UInteger, user_data As Any Ptr)
			Dim As TabControl Ptr tc = user_data
			#ifdef __USE_GTK4__
				TabControlEmptyClass(GTK_WIDGET(notebook))
			#endif
			Dim As TabPage Ptr tp = Cast(Any Ptr, g_object_get_data(G_OBJECT(page), "MFFControl"))
			If tc->IndexOfTab(tp) > 0 Then
				Dim As TabPage Ptr It
				For i As Integer = page_num + 1 To tc->FTabCount - 1
					It = tc->Tabs[i]
					tc->Tabs[i - 1] = It
				Next i
				tc->FTabCount -= 1
				If tc->FTabCount = 0 Then
					_Deallocate(tc->Tabs)
					tc->Tabs = 0
				Else
					tc->Tabs = _Reallocate(tc->Tabs, tc->FTabCount * SizeOf(TabPage Ptr))
				End If
				If tc->OnTabRemoved Then tc->OnTabRemoved(*tc->Designer, *tc, tp, page_num)
			End If
		End Sub
		
		Private Sub TabControl.TabControl_PageReordered Cdecl(notebook As GtkNotebook Ptr, page As GtkWidget Ptr, page_num As UInteger, user_data As Any Ptr)
			Dim As TabControl Ptr tc = user_data
			Dim As TabPage Ptr tp = Cast(Any Ptr, g_object_get_data(G_OBJECT(page), "MFFControl"))
			'Moved by ReorderTab itself
			If tc->IndexOfTab(tp) = page_num Then Return
			tc->ReorderTab tp, page_num
		End Sub
	#endif
	
	Private Constructor TabControl
		SetMargins
		With This
			#ifdef __USE_GTK__
				widget = gtk_notebook_new()
				gtk_notebook_set_scrollable(GTK_NOTEBOOK(widget), True)
				g_signal_connect(GTK_NOTEBOOK(widget), "switch-page", G_CALLBACK(@TabControl_SwitchPage), @This)
				g_signal_connect(GTK_NOTEBOOK(widget), "page-added", G_CALLBACK(@TabControl_PageAdded), @This)
				g_signal_connect(GTK_NOTEBOOK(widget), "page-removed", G_CALLBACK(@TabControl_PageRemoved), @This)
				g_signal_connect(GTK_NOTEBOOK(widget), "page-reordered", G_CALLBACK(@TabControl_PageReordered), @This)
				#ifdef __USE_GTK4__
					TabControlEmptyClass(widget)
				#endif
				.RegisterClass "TabControl", @This
			#elseif defined(__USE_WINAPI__)
				WLet(FClassAncestor, "SysTabControl32")
				.RegisterClass "TabControl", "SysTabControl32"
				UpDownControl.Style = UpDownOrientation.udHorizontal
			#elseif defined(__USE_APPLE__)
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_WASM__)
				WLet(FClassAncestor, "div")
				FElementStyle = "border: 1px solid var(--mff-border, #aaa);"
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_JNI__)
				WLet(FClassAncestor, "mff:Layout")
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			WLet(FClassName, "TabControl")
			.Child       = @This
			#ifdef __USE_WINAPI__
				.ChildProc   = @WndProc
				Base.ExStyle     = 0
				Base.Style       = WS_CHILD
				.OnHandleIsAllocated = @HandleIsAllocated
				.DoubleBuffered = True
			#endif
			FTabIndex          = -1
			FTabStop           = True
			FTabPosition = 2
			.Width       = 121
			.Height      = 121
		End With
	End Constructor
	
	Private Destructor TabControl
		For i As Integer = 0 To FTabCount - 1
			Tabs[i]->Parent = 0
			If Tabs[i]->FDynamic Then _Delete(Tabs[i])
		Next
		If Tabs <> 0 Then _Deallocate(Tabs)
		If FGroupName Then _Deallocate(FGroupName)
		'UnregisterClass "TabControl", GetModuleHandle(NULL)
	End Destructor
	
End Namespace