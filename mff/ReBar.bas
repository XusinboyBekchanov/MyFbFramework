'################################################################################
'#  ReBar.bi                                                                    #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov(2018-2019)  Liu XiaLin                          #
'################################################################################

#include once "ReBar.bi"

Namespace My.Sys.Forms
	Private Sub ReBarBand.ChangeStyle(iStyle As Integer, Value As Boolean)
		If Value Then
			If ((FStyle And iStyle) <> iStyle) Then FStyle = FStyle Or iStyle
		ElseIf ((FStyle And iStyle) = iStyle) Then
			FStyle = FStyle And Not iStyle
		End If
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.cbSize = SizeOf(REBARBANDINFO)
				rbBand.fMask = RBBIM_STYLE
				'RB_SETBANDINFO replaces the whole style: without RBBS_HIDDEN a hidden band would be shown
				rbBand.fStyle = IIf(FVisible, FStyle, FStyle Or RBBS_HIDDEN)
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Sub
	
	Private Property ReBarBand.Break As Boolean
		Return FBreak
	End Property
	
	Private Property ReBarBand.Break(Value As Boolean)
		FBreak = Value
		#ifdef __USE_GTK__
			If Parent Then Parent->UpdateReBar
		#elseif defined(__USE_WINAPI__)
			ChangeStyle RBBS_BREAK, Value
		#endif
	End Property
	
	Private Property ReBarBand.ChildEdge As Boolean
		Return FChildEdge
	End Property
	
	Private Property ReBarBand.ChildEdge(Value As Boolean)
		FChildEdge = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_CHILDEDGE, Value
		#endif
	End Property
	
	Private Property ReBarBand.Caption ByRef As WString
		Return WGet(FCaption)
	End Property
	
	Private Property ReBarBand.Caption(ByRef Value As WString)
		WLet(FCaption, Value)
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.cbSize = SizeOf(REBARBANDINFO)
				rbBand.fMask = RBBIM_TEXT
				rbBand.lpText = FCaption
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.Child As Control Ptr
		Return FChild
	End Property
	
	Private Property ReBarBand.Child(Value As Control Ptr)
		FChild = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				Dim As ..Rect rct
				rbBand.fMask = RBBIM_CHILD Or RBBIM_CHILDSIZE Or RBBIM_SIZE Or RBBIM_IDEALSIZE
				rbBand.hwndChild = Value->Handle                                        ' (RBBIM_CHILD flag)
				GetWindowRect(Value->Handle, @rct)
				rbBand.cxMinChild = rct.Right - rct.Left                                ' Minimum width of band (RBBIM_CHILDSIZE flag)
				rbBand.cyMinChild = rct.Bottom - rct.Top                                ' Minimum height of band (RBBIM_CHILDSIZE flag)
				rbBand.cx = rct.Right - rct.Left                                        ' Length of the band (RBBIM_SIZE flag)
				rbBand.cxIdeal = rct.Right - rct.Left
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.FixedBitmap As Boolean
		Return FFixedBitmap
	End Property
	
	Private Property ReBarBand.FixedBitmap(Value As Boolean)
		FFixedBitmap = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_FIXEDBMP, Value
		#endif
	End Property
	
	Private Property ReBarBand.FixedSize As Boolean
		Return FFixedSize
	End Property
	
	Private Property ReBarBand.FixedSize(Value As Boolean)
		FFixedSize = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_FIXEDSIZE, Value
		#endif
	End Property
	
	Private Property ReBarBand.GripperStyle As GripperStyles
		Return FGripperStyle
	End Property
	
	Private Property ReBarBand.GripperStyle(Value As GripperStyles)
		FGripperStyle = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_GRIPPERALWAYS, False
			ChangeStyle RBBS_NOGRIPPER, False
			Select Case Value
			Case Auto
			Case GripperAlways: ChangeStyle RBBS_GRIPPERALWAYS, True
			Case NoGripper: ChangeStyle RBBS_NOGRIPPER, True
			End Select
		#elseif defined(__USE_GTK__)
			If Parent Then Parent->UpdateReBar
		#endif
	End Property
	
	Private Property ReBarBand.ImageIndex As Integer
		Return FImageIndex
	End Property
	
	Private Property ReBarBand.ImageIndex(Value As Integer)
		FImageIndex = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				If FImageIndex > -1 AndAlso Parent->ImageList <> 0 AndAlso Parent->ImageList->Count > 0 Then
					Dim As REBARBANDINFO rbBand
					rbBand.cbSize = SizeOf(REBARBANDINFO)
					rbBand.fMask Or = RBBIM_IMAGE
					rbBand.iImage = FImageIndex
					SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
				End If
			End If
		#endif
	End Property
	
	Private Property ReBarBand.ImageKey ByRef As WString
		Return WGet(FImageKey)
	End Property
	
	Private Property ReBarBand.ImageKey(ByRef Value As WString)
		WLet(FImageKey, Value)
		If Parent AndAlso Parent->ImageList Then
			ImageIndex = Parent->ImageList->IndexOf(*FImageKey)
		End If
	End Property
	
	Private Property ReBarBand.MinWidth As Integer
		Return FMinWidth
	End Property
	
	Private Property ReBarBand.MinWidth(Value As Integer)
		FMinWidth = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.fMask = RBBIM_CHILDSIZE
				rbBand.cxMinChild = FMinWidth                                ' Minimum width of band (RBBIM_CHILDSIZE flag)
				rbBand.cyMinChild = FMinHeight                               ' Minimum height of band (RBBIM_CHILDSIZE flag)
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.MinHeight As Integer
		Return FMinHeight
	End Property
	
	Private Property ReBarBand.MinHeight(Value As Integer)
		FMinHeight = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.fMask = RBBIM_CHILDSIZE
				rbBand.cxMinChild = FMinWidth                                ' Minimum width of band (RBBIM_CHILDSIZE flag)
				rbBand.cyMinChild = FMinHeight                               ' Minimum height of band (RBBIM_CHILDSIZE flag)
				rbBand.cyChild = FHeight
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.Left As Integer
		#ifdef __USE_WINAPI__
			Dim rc As My.Sys.Drawing.Rect
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then 
				SendMessage(Parent->Handle, RB_GETRECT, Index, Cast(LPARAM, @rc))
				FLeft = rc.Left
			End If
		#endif
		Return FLeft
	End Property
	
	Private Property ReBarBand.Left(Value As Integer)
		FLeft = Value
	End Property
	
	Private Property ReBarBand.Top As Integer
		#ifdef __USE_WINAPI__
			Dim rc As My.Sys.Drawing.Rect
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then 
				SendMessage(Parent->Handle, RB_GETRECT, Index, Cast(LPARAM, @rc))
				FLeft = rc.Top
			End If
		#endif
		Return FTop
	End Property
	
	Private Property ReBarBand.Top(Value As Integer)
		FTop = Value
	End Property
	
	Private Property ReBarBand.Height As Integer
		#ifdef __USE_WINAPI__
			Dim rc As My.Sys.Drawing.Rect
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then 
				SendMessage(Parent->Handle, RB_GETRECT, Index, Cast(LPARAM, @rc))
				FHeight = rc.Bottom - rc.Top
			End If
		#endif
		Return FHeight
	End Property
	
	Private Property ReBarBand.Height(Value As Integer)
		FHeight = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.fMask = RBBIM_CHILDSIZE
				rbBand.cxMinChild = FMinWidth                                ' Minimum width of band (RBBIM_CHILDSIZE flag)
				rbBand.cyMinChild = FMinHeight                               ' Minimum height of band (RBBIM_CHILDSIZE flag)
				rbBand.cyChild = FHeight
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.Width As Integer
		#ifdef __USE_WINAPI__
			Dim rc As My.Sys.Drawing.Rect
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then 
				SendMessage(Parent->Handle, RB_GETRECT, Index, Cast(LPARAM, @rc))
				FWidth = rc.Right - rc.Left
			End If
		#endif
		Return FWidth
	End Property
	
	Private Property ReBarBand.Width(Value As Integer)
		FWidth = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.fMask = RBBIM_SIZE
				rbBand.cx = FWidth
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.IdealWidth As Integer
		Return FIdealWidth
	End Property
	
	Private Property ReBarBand.IdealWidth(Value As Integer)
		FIdealWidth = Value
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.fMask = RBBIM_IDEALSIZE
				rbBand.cxIdeal = FIdealWidth
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.RequestedWidth As Integer
		Return FRequestedWidth
	End Property
	
	Private Property ReBarBand.RequestedWidth(Value As Integer)
		FRequestedWidth = Value
		#ifdef __USE_GTK__
			If Parent Then Parent->UpdateReBar
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				rbBand.fMask = RBBIM_SIZE
				rbBand.cx = FRequestedWidth
				SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
	End Property
	
	Private Property ReBarBand.TopAlign As Boolean
		Return FTopAlign
	End Property
	
	Private Property ReBarBand.TopAlign(Value As Boolean)
		FTopAlign = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_TOPALIGN, Value
		#endif
	End Property
	
	Private Property ReBarBand.TitleVisible As Boolean
		Return FTitleVisible
	End Property
	
	Private Property ReBarBand.TitleVisible(Value As Boolean)
		FTitleVisible = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_HIDETITLE, Not Value
		#endif
	End Property
	
	Private Property ReBarBand.UseChevron As Boolean
		Return FTitleVisible
	End Property
	
	Private Property ReBarBand.UseChevron(Value As Boolean)
		FTitleVisible = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBBS_USECHEVRON, Value
		#endif
	End Property
	
	Private Property ReBarBand.Visible As Boolean
		Return FVisible
	End Property
	
	Private Property ReBarBand.Visible(Value As Boolean)
		FVisible = Value
		#ifdef __USE_GTK__
			gtk_widget_set_no_show_all(Child->Handle, Not Value)
			gtk_widget_set_visible(Child->Handle, Value)
			If Parent Then Parent->UpdateReBar
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then SendMessage(Parent->Handle, RB_SHOWBAND, Index, Value)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Child Then Child->Visible = Value
			If Parent Then Parent->RequestAlign
		#endif
	End Property
	
	Private Property ReBarBand.Index As Integer
		If Parent Then Return Parent->Bands.IndexOf(@This)
		Return -1
	End Property
	
	Private Property ReBarBand.Index(Value As Integer)
		If Value >= 0 AndAlso Value <= Parent->Bands.Count - 1 Then
			Dim As Integer OldIndex = Index
			If OldIndex < 0 OrElse Value = OldIndex Then Exit Property
			Parent->Bands.Move(OldIndex, Value)
		End If
	End Property
	
	Private Sub ReBarBandCollection.Move(OldIndex As Integer, Value As Integer)
		Dim As Any Ptr Band = FItems.Item(OldIndex)
		FItems.Remove OldIndex
		FItems.Insert Value, Band
		#ifdef __USE_GTK__
			Parent->UpdateReBar
		#elseif defined(__USE_WINAPI__)
			SendMessage Parent->Handle, RB_MOVEBAND, OldIndex, Value
		#endif
	End Sub
	
	Private Sub ReBarBand.Maximize()
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle Then
				SendMessage Parent->Handle, RB_MAXIMIZEBAND, Index, 0
			End If
		#elseif defined(__USE_GTK__)
			'The other bands of the row become as narrow as possible, this one gets the free width
			If Parent = 0 OrElse FMinWidth = 0 Then Exit Sub
			For i As Integer = 0 To Parent->Bands.Count - 1
				With *Parent->Bands.Item(i)
					If .Visible AndAlso .Top = FTop Then .RequestedWidth = .MinWidth
				End With
			Next
			This.RequestedWidth = 32767
		#endif
	End Sub
	
	Private Sub ReBarBand.Minimize()
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle Then
				SendMessage Parent->Handle, RB_MINIMIZEBAND, Index, 0
			End If
		#elseif defined(__USE_GTK__)
			'The free width goes to the band before this one in the row (without it to the last band of the row)
			If Parent = 0 OrElse FMinWidth = 0 Then Exit Sub
			This.RequestedWidth = FMinWidth
			For i As Integer = Index - 1 To 0 Step -1
				With *Parent->Bands.Item(i)
					If .Visible Then
						If .Top = FTop Then .RequestedWidth = 32767
						Exit For
					End If
				End With
			Next
		#endif
	End Sub
	
	Private Sub ReBarBand.Update(Create As Boolean = False)
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then
				Dim As REBARBANDINFO rbBand
				Dim As ..Rect rct
				rbBand.cbSize = SizeOf(REBARBANDINFO)
				rbBand.fMask = RBBIM_STYLE Or RBBIM_CHILD Or RBBIM_CHILDSIZE Or RBBIM_SIZE Or RBBIM_IDEALSIZE
				If (FImageIndex > -1) AndAlso Parent->ImageList AndAlso (Parent->ImageList->Count > 0) Then
					rbBand.fMask Or= RBBIM_IMAGE
					rbBand.iImage = FImageIndex
				End If
				If WGet(FCaption) <> "" Then
					rbBand.fMask Or= RBBIM_TEXT
					rbBand.lpText = FCaption
				End If
				rbBand.fStyle = FStyle                                          ' (RBBIM_STYLE flag)
				If FChild Then
					rbBand.hwndChild = FChild->Handle                           ' (RBBIM_CHILD flag)
				End If
				'If Create Then
					GetWindowRect(FChild->Handle, @rct)
					FMinWidth = rct.Right - rct.Left
					FMinHeight = rct.Bottom - rct.Top
					FWidth = rct.Right - rct.Left
					FHeight = rct.Bottom - rct.Top
					If *FChild Is ToolBar Then
						Dim As ..Size sz
						SendMessage FChild->Handle, TB_GETIDEALSIZE, False, Cast(LPARAM, @sz)
						FIdealWidth = sz.cx
						FMinWidth = sz.cx
						FWidth = sz.cx
						sz.cx = 10000
						sz.cy = FHeight
						SendMessage FChild->Handle, TB_GETIDEALSIZE, 1, Cast(LPARAM, @sz)
						FMinHeight = sz.cy
						FHeight = sz.cy
					Else
						FIdealWidth = rct.Right - rct.Left
					End If
				'End If
				rbBand.cxMinChild = FMinWidth                                   ' Minimum width of band (RBBIM_CHILDSIZE flag)
				rbBand.cyMinChild = FMinHeight + 2                              ' Minimum height of band (RBBIM_CHILDSIZE flag)
				rbBand.cx = FWidth                                              ' Length of the band (RBBIM_SIZE flag)
				rbBand.cyChild = FHeight + 2                                    ' Height of the band (RBBIM_SIZE flag)
				rbBand.cxIdeal = FIdealWidth
				If Create Then
					'SendMessage(Parent->Handle, RB_INSERTBAND, Index, Cast(LPARAM, @rbBand))
					SendMessage(Parent->Handle, RB_INSERTBAND, -1, Cast(LPARAM, @rbBand))
					If Not FBreak Then Maximize
				Else
					SendMessage(Parent->Handle, RB_SETBANDINFO, Index, Cast(LPARAM, @rbBand))
					If Not FBreak Then Maximize
				End If
			End If
		#endif
	End Sub
	
	Private Function ReBarBand.GetRect() As My.Sys.Drawing.Rect
		Dim rc As My.Sys.Drawing.Rect
		#ifdef __USE_GTK__
			rc.Left = FLeft
			rc.Top = FTop
			rc.Right = FWidth
			rc.Bottom = FHeight
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle AndAlso Index <> - 1 Then SendMessage(Parent->Handle, RB_GETRECT, Index, Cast(LPARAM, @rc))
		#endif
		Return rc
	End Function
	
	Private Constructor ReBarBand
		FVisible = True
	End Constructor
	
	Private Destructor ReBarBand
		WDeAllocate(FCaption)
		WDeAllocate(FImageKey)
	End Destructor
	
	Private Function ReBarBandCollection.Count As Integer
		Return FItems.Count
	End Function
	
	Private Property ReBarBandCollection.Item(Index As Integer) As ReBarBand Ptr
		If Index >= 0 AndAlso Index < FItems.Count Then
			Return FItems.Item(Index)
		Else
			Print "Not found item by index" & Index
			Return 0
		End If
	End Property
	
	Private Property ReBarBandCollection.Item(Index As Integer, Value As ReBarBand Ptr)
		If Index >= 0 AndAlso Index < FItems.Count Then
			FItems.Item(Index) = Value
		Else
			Print "Not found item by index" & Index
		End If
	End Property
	
	Private Function ReBarBandCollection.Add(Value As Control Ptr, ByRef Caption As WString = "", ImageIndex As Integer = 0, Index As Integer = -1) As ReBarBand Ptr
		Dim As ReBarBand Ptr pBand = _New(ReBarBand)
		pBand->Caption = Caption
		pBand->Child = Value
		pBand->ImageIndex = ImageIndex
		pBand->ChildEdge = True
		pBand->GripperStyle = GripperStyles.GripperAlways
		pBand->UseChevron = True
		pBand->Parent = Parent
		#ifdef __USE_GTK__
			If *pBand->Child Is ToolBar Then
				gtk_toolbar_set_show_arrow(GTK_TOOLBAR(pBand->Child->Handle), False)
			End If
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then
				Dim As REBARBANDINFO rbBand
				Dim As ..Rect rct
				
				rbBand.cbSize = SizeOf(REBARBANDINFO)
				rbBand.fMask = RBBIM_STYLE Or RBBIM_CHILD Or RBBIM_CHILDSIZE Or RBBIM_SIZE Or RBBIM_IDEALSIZE
				If (ImageIndex > -1) AndAlso Parent->ImageList AndAlso (Parent->ImageList->Count > 0) Then
					rbBand.fMask Or= RBBIM_IMAGE
					rbBand.iImage = ImageIndex
				End If
				If Caption <> "" Then
					rbBand.fMask Or= RBBIM_TEXT
					rbBand.lpText = @Caption
				End If
				rbBand.fStyle = RBBS_CHILDEDGE Or RBBS_GRIPPERALWAYS 'Or RBBS_USECHEVRON          ' (RBBIM_STYLE flag)
				
				rbBand.hwndChild = Value->Handle                                       ' (RBBIM_CHILD flag)
				If rbBand.hwndChild Then
					GetWindowRect(Value->Handle, @rct)
					rbBand.cxMinChild = rct.Right - rct.Left                        ' Minimum width of band (RBBIM_CHILDSIZE flag)
					rbBand.cyMinChild = rct.Bottom - rct.Top                        ' Minimum height of band (RBBIM_CHILDSIZE flag)
					rbBand.cx = rct.Right - rct.Left                                ' Length of the band (RBBIM_SIZE flag)
					If *Value Is ToolBar Then
						Dim As ..Size sz
						SendMessage Value->Handle, TB_GETIDEALSIZE, False, Cast(LPARAM, @sz)
						rbBand.cxIdeal = sz.cx
						rbBand.cxMinChild = sz.cx
						rbBand.cx = sz.cx
						sz.cx = 10000
						sz.cy = rbBand.cyChild
						SendMessage Value->Handle, TB_GETIDEALSIZE, 1, Cast(LPARAM, @sz)
						rbBand.cyMinChild = sz.cy
						rbBand.cyChild = sz.cy
					Else
						rbBand.cxIdeal = rct.Right - rct.Left
					End If
					pBand->MinWidth = rbBand.cxMinChild
					pBand->MinHeight = rbBand.cyMinChild
					pBand->Width = rbBand.cx
				End If
				SendMessage(Parent->Handle, RB_INSERTBAND, Index, Cast(LPARAM, @rbBand))
			End If
		#endif
		FItems.Add pBand
		Return pBand
	End Function
	
	Private Function ReBarBandCollection.Add(Value As Control Ptr, ByRef Caption As WString = "", ByRef ImageKey As WString, Index As Integer = -1) As ReBarBand Ptr
		Dim As ReBarBand Ptr pBand
		If Parent AndAlso Parent->ImageList Then
			pBand = Add(Value, Caption, Parent->ImageList->IndexOf(ImageKey), Index)
		Else
			pBand = Add(Value, Caption, -1, Index)
		End If
		If pBand Then pBand->ImageKey = ImageKey
		Return pBand
	End Function
	
	Private Sub ReBarBandCollection.Remove(Index As Integer)
		#ifdef __USE_WINAPI__
			If Parent AndAlso Parent->Handle Then SendMessage Parent->Handle, RB_DELETEBAND, Index, 0
		#endif
		_Delete(Cast(ReBarBand Ptr, FItems.Item(Index)))
		FItems.Remove Index
	End Sub
	
	Private Sub ReBarBandCollection.Clear
		For Index As Integer = 0 To FItems.Count - 1
			#ifdef __USE_WINAPI__
				If Parent AndAlso Parent->Handle Then SendMessage Parent->Handle, RB_DELETEBAND, Index, 0
			#endif
			_Delete(Cast(ReBarBand Ptr, FItems.Item(Index)))
		Next Index
		FItems.Clear
	End Sub
	
	Private Function ReBarBandCollection.IndexOf(Value As ReBarBand Ptr) As Integer
		Return FItems.IndexOf(Value)
	End Function
	
	Private Function ReBarBandCollection.IndexOf(Value As Control Ptr) As Integer
		For Index As Integer = 0 To FItems.Count - 1
			If Cast(ReBarBand Ptr, FItems.Item(Index))->Child = Value Then Return Index
			Return FItems.IndexOf(Value)
		Next Index
		Return -1
	End Function
	
	Private Function ReBarBandCollection.Contains(Value As ReBarBand Ptr) As Boolean
		Return IndexOf(Value) <> -1
	End Function
	
	Private Function ReBarBandCollection.Contains(Value As Control Ptr) As Boolean
		Return IndexOf(Value) <> -1
	End Function
	
	Private Constructor ReBarBandCollection
		
	End Constructor
	
	Private Destructor ReBarBandCollection
		This.Clear
	End Destructor
	
	#ifndef ReadProperty_Off
		Private Function ReBar.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "autosize": Return @FAutoSize
			Case "dblclicktoggle": Return @FDblClickToggle
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function ReBar.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "autosize": This.AutoSize = QBoolean(Value) 
				Case "dblclicktoggle": This.DblClickToggle = QBoolean(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Property ReBar.AutoSize As Boolean
		Return FAutoSize
	End Property
	
	Private Property ReBar.AutoSize(Value As Boolean)
		FAutoSize = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBS_AUTOSIZE, Value
		#endif
	End Property
	
	Private Property ReBar.DblClickToggle As Boolean
		Return FDblClickToggle
	End Property
	
	Private Property ReBar.DblClickToggle(Value As Boolean)
		FDblClickToggle = Value
		#ifdef __USE_WINAPI__
			ChangeStyle RBS_DBLCLKTOGGLE, Value
		#endif
	End Property
	
	#ifdef __USE_GTK__
		'A click on the separator of a band: expands the band or, if it has all the free width of its row, collapses it
		Private Sub ReBar.SeparatorClick(Index As Integer)
			If Index < 0 OrElse Index >= Bands.Count Then Exit Sub
			If FDblClickToggle Then
				Dim As gint DblClickTime = 400
				g_object_get(gtk_settings_get_default(), "gtk-double-click-time", @DblClickTime, NULL)
				Dim As Double ClickTime = Timer
				If LastClickItem <> Index OrElse ClickTime - LastClickTime > DblClickTime / 1000 Then
					LastClickItem = Index
					LastClickTime = ClickTime
					Exit Sub
				End If
				LastClickItem = -1
			End If
			With *Bands.Item(Index)
				Dim As Integer FreeWidth = AllocatedWidth
				For i As Integer = 0 To Bands.Count - 1
					If Bands.Item(i)->Visible AndAlso Bands.Item(i)->Top = .Top Then FreeWidth -= Bands.Item(i)->MinWidth
				Next
				If .Width >= .MinWidth + FreeWidth Then .Minimize Else .Maximize
			End With
		End Sub
	#endif
	
	Private Sub ReBar.UpdateReBar()
		#ifdef __USE_GTK__
			If Not bWithoutUpdate Then
				AllocatedWidth = 0
				#ifdef __USE_GTK4__
					'GTK4 lays out the bands only after a change of the size: Layout_SizeAllocate has to be asked for
					gtk4compat_queue_size_callback(widget)
				#endif
				gtk_widget_queue_draw(widget)
			End If
		#elseif defined(__USE_WINAPI__)
			If ImageList AndAlso ImageList->Count Then
				Dim As REBARINFO inf
				inf.cbSize = SizeOf(REBARINFO)
				inf.fMask = RBIM_IMAGELIST
				inf.himl = ImageList->Handle
				SendMessage(Handle, RB_SETBARINFO, 0, Cast(LPARAM, @inf))
			End If
		#endif
	End Sub
	
	Private Function ReBar.RowCount() As Integer
		#ifdef __USE_WINAPI__
			If FHandle Then FRowCount = SendMessage(FHandle, RB_GETROWCOUNT, 0, 0)
		#endif
		Return FRowCount
	End Function
	
	Private Sub ReBar.Add(Ctrl As Control Ptr, Index As Integer = -1)
		Base.Add(Ctrl, Index)
		Bands.Add Ctrl
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub ReBar.HandleIsAllocated(ByRef Sender As My.Sys.Forms.Control)
			If Sender.Child Then
				With QReBar(Sender.Child)
					If g_darkModeSupported AndAlso g_darkModeEnabled AndAlso .FDefaultBackColor = .FBackColor Then
						'SetWindowTheme(.FHandle, "DarkModeNavbar", nullptr)
						.Brush.Handle = hbrBkgnd
						SendMessageW(.FHandle, WM_THEMECHANGED, 0, 0)
						SendMessage(.FHandle, RB_SETTEXTCOLOR, 0, Cast(LPARAM, darkTextColor))
						SendMessage(.FHandle, RB_SETBKCOLOR, 0, Cast(LPARAM, darkBkColor))
						Dim As COLORSCHEME csch
						csch.dwSize = SizeOf(COLORSCHEME)
						csch.clrBtnShadow = darkBkColor
						csch.clrBtnHighlight = darkHlBkColor
						SendMessage(.FHandle, RB_SETCOLORSCHEME, 0, Cast(LPARAM, @csch))
						.FDarkMode = True
					End If
					.UpdateReBar()
					For i As Integer = 0 To .Bands.Count - 1
						'.Bands.Item(i)->Child = .Bands.Item(i)->Child
						.Bands.Item(i)->Update True
					Next
				End With
			End If
		End Sub
		
		Private Sub ReBar.WndProc(ByRef Message As Message)
		End Sub
	#endif
	
	Private Sub ReBar.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'There is no native ReBar: the bands are put in rows, a band which does not fit begins a new row
			If Message.Msg = CM_SIZE Then
				Dim As Integer iLeft, iTop, RowHeight, BandWidth, BandHeight, iWidth = Message.wParam
				#if defined(__USE_JNI__) OrElse defined(__USE_UIKIT__)
					'Android, iOS: the left, the top and the height of the rows (a band which does not fit in the last row goes
					'into the first row above with the free width for it: the wider buttons of Android made more rows)
					Dim As Integer iRows, RowLefts(Bands.Count), RowTops(Bands.Count), RowHeights(Bands.Count), iRow, BandRows(Bands.Count)
				#endif
				For i As Integer = 0 To Bands.Count - 1
					With *Bands.Item(i)
						If .Child = 0 Then Continue For
						'The control of a hidden band is hidden too
						If .Child->Visible <> .Visible Then .Child->Visible = .Visible
						If Not .Visible Then Continue For
						BandWidth = IIf(.MinWidth > 0, .MinWidth, .Child->Width)
						#ifdef __USE_WASM__
							'The buttons of a ToolBar are laid out by the browser: the band gets the width which they need
							'(at least MinWidth: the buttons of the browser can be wider than the ones of Windows), a band
							'which does not fit begins a new row
							If .Child->Handle <> 0 Then
								Dim As Integer ContentWidth = ElementContentWidth(.Child->Handle)
								If ContentWidth > 0 Then
									ContentWidth = UnScaleX(ContentWidth)
									If .MinWidth > ContentWidth Then BandWidth = .MinWidth Else BandWidth = ContentWidth
								End If
							End If
						#endif
						#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							'The buttons of Android and of the Mac are wider than the ones of Windows: the band of a ToolBar gets
							'the width of its buttons (at least MinWidth), they were cut
							If .Child->Handle <> 0 Then
								Dim As Integer ContentWidth = ButtonsContentWidth(.Child->Handle)
								If ContentWidth > 0 Then
									'rounded up: the last button was in the overflow menu for the pixels lost
									ContentWidth = UnScaleX(ContentWidth) + 1
									If .MinWidth > ContentWidth Then BandWidth = .MinWidth Else BandWidth = ContentWidth
								End If
							End If
						#endif
						If BandWidth <= 0 Then BandWidth = 100
						'The buttons of a ToolBar are views of the Web/Android side: their height is not known here
						BandHeight = Max(.MinHeight, Max(.Child->Height, 36))
						#if defined(__USE_JNI__) OrElse defined(__USE_UIKIT__)
							iRow = -1
							If iRows > 0 AndAlso Not .Break Then
								If RowLefts(iRows - 1) + BandWidth <= iWidth Then
									iRow = iRows - 1
								Else
									'a row above which is high enough (its height and the ones under it stay)
									For r As Integer = 0 To iRows - 2
										If RowLefts(r) + BandWidth <= iWidth AndAlso BandHeight <= RowHeights(r) Then iRow = r: Exit For
									Next
								End If
							End If
							If iRow = -1 Then
								iRow = iRows
								RowTops(iRow) = 0
							If iRows > 0 Then RowTops(iRow) = RowTops(iRows - 1) + RowHeights(iRows - 1)
								RowLefts(iRow) = 0
								RowHeights(iRow) = 0
								iRows += 1
							End If
							.Child->SetBounds RowLefts(iRow), RowTops(iRow), Min(BandWidth, iWidth - RowLefts(iRow)), BandHeight
							BandRows(i) = iRow
							RowLefts(iRow) += BandWidth
							If RowHeights(iRow) < BandHeight Then RowHeights(iRow) = BandHeight
							iTop = RowTops(iRows - 1)
							RowHeight = RowHeights(iRows - 1)
						#else
							If iLeft > 0 AndAlso (iLeft + BandWidth > iWidth OrElse .Break) Then
								iLeft = 0
								iTop += RowHeight
								RowHeight = 0
							End If
							.Child->SetBounds iLeft, iTop, Min(BandWidth, iWidth - iLeft), BandHeight
							iLeft += BandWidth
							If RowHeight < BandHeight Then RowHeight = BandHeight
						#endif
					End With
				Next
				#if defined(__USE_JNI__) OrElse defined(__USE_UIKIT__)
					'The bands of a row have its height: the buttons of the toolbars in it are on one line (a lower band
					'had them higher)
					For i As Integer = 0 To Bands.Count - 1
						With *Bands.Item(i)
							If .Child = 0 OrElse Not .Visible Then Continue For
							If .Child->Height <> RowHeights(BandRows(i)) Then .Child->SetBounds .Child->Left, RowTops(BandRows(i)), .Child->Width, RowHeights(BandRows(i))
						End With
					Next
				#endif
				If iTop + RowHeight > 0 AndAlso iTop + RowHeight <> This.Height Then
					This.Height = iTop + RowHeight
					If OnHeightChange Then OnHeightChange(*Designer, This)
					If FParent Then QControl(FParent).RequestAlign
				End If
				Message.Handled = True
			End If
		#endif
		#ifdef __USE_GTK__
			Dim As GdkEvent Ptr e = Message.Event
			#ifdef __USE_GTK4__
				Select Case gtk4compat_event_type(Message.Event)
			#else
				Select Case Message.Event->type
			#endif
			Case GDK_BUTTON_PRESS
				bPressed = True
				bDragged = False
				#ifndef __USE_GTK4__
					'An event of a toolbar in a band: its point is relative to the toolbar
					If e->button.window <> win Then InRect = False
				#endif
				'The separator can be removed after the last move of the mouse
				If InRect AndAlso CBool(CBool(DraggedItem >= Bands.Count) OrElse CBool(Bands.Item(DraggedItem)->GripperStyle = GripperStyles.NoGripper)) Then InRect = False
				If InRect Then
					#ifdef __USE_GTK4__
						OldX = gtk4compat_event_x(e)
						PressY = gtk4compat_event_y(e)
					#else
						OldX = e->button.x
						PressY = e->button.y
					#endif
					PressX = OldX
					gdk_window_set_cursor(win, gdkCursorColResize)
				End If
			Case GDK_BUTTON_RELEASE
				bPressed = False
				If InRect Then
					gdk_window_set_cursor(win, gdkCursorDefault)
					If Not bDragged Then SeparatorClick DraggedItem
				End If
			Case GDK_MOTION_NOTIFY
				If bPressed Then
					If InRect AndAlso Not bDragged Then
						#ifdef __USE_GTK4__
							bDragged = Abs(gtk4compat_event_x(e) - PressX) > 3 OrElse Abs(gtk4compat_event_y(e) - PressY) > 3
						#else
							bDragged = Abs(e->button.x - PressX) > 3 OrElse Abs(e->button.y - PressY) > 3
						#endif
					End If
					If InRect AndAlso bDragged Then
						Dim As Integer MovedToItem = -1, MovedToBand = -1
						For i As Integer = 0 To Bands.Count - 1
							If Not Bands.Item(i)->Visible Then Continue For
							With *Bands.Item(i)
								#ifdef __USE_GTK4__
									If gtk4compat_event_x(e) >= .Left AndAlso gtk4compat_event_x(e) <= .Left + 11 AndAlso gtk4compat_event_y(e) >= .Top AndAlso gtk4compat_event_y(e) <= .Top + .Height Then
								#else
									If e->button.x >= .Left AndAlso e->button.x <= .Left + 11 AndAlso e->button.y >= .Top AndAlso e->button.y <= .Top + .Height Then
								#endif
									MovedToItem = i
									Exit For
								#ifdef __USE_GTK4__
									ElseIf gtk4compat_event_x(e) >= .Left AndAlso gtk4compat_event_x(e) <= .Left + .Width AndAlso gtk4compat_event_y(e) >= .Top AndAlso gtk4compat_event_y(e) <= .Top + .Height Then
								#else
									ElseIf e->button.x >= .Left AndAlso e->button.x <= .Left + .Width AndAlso e->button.y >= .Top AndAlso e->button.y <= .Top + .Height Then
								#endif
									MovedToBand = i
								End If 
							End With
						Next
						If MovedToItem > -1 Then
							bWithoutUpdate = True
							If Bands.Item(MovedToItem)->Break Then
								Bands.Item(DraggedItem)->Break = True
								Bands.Item(MovedToItem)->Break = False
							End If
							bWithoutUpdate = False
							Bands.Item(DraggedItem)->Index = MovedToItem
							DraggedItem = MovedToItem
						Else
							#ifdef __USE_GTK4__
								If gtk4compat_event_y(e) > Bands.Item(DraggedItem)->Top + Bands.Item(DraggedItem)->Height Then
							#else
								If e->button.y > Bands.Item(DraggedItem)->Top + Bands.Item(DraggedItem)->Height Then
							#endif
								If MovedToBand > -1 Then
									Bands.Item(DraggedItem)->Index = Min(Bands.Count - 1, MovedToBand + 1)
									DraggedItem = Min(Bands.Count - 1, MovedToBand + 1)
								Else
									bWithoutUpdate = True
									Bands.Item(DraggedItem)->Index = Bands.Count - 1
									DraggedItem = Bands.Count - 1
									bWithoutUpdate = False
									Bands.Item(DraggedItem)->Break = True
								End If
							#ifdef __USE_GTK4__
								ElseIf gtk4compat_event_y(e) < Bands.Item(DraggedItem)->Top Then
							#else
								ElseIf e->button.y < Bands.Item(DraggedItem)->Top Then
							#endif
								If MovedToBand > -1 Then
									If Bands.Item(DraggedItem)->Break Then
										bWithoutUpdate = True
										Bands.Item(DraggedItem)->Break = False
										bWithoutUpdate = False
									End If
									Bands.Item(DraggedItem)->Index = Min(Bands.Count - 1, MovedToBand + 1)
									DraggedItem = Min(Bands.Count - 1, MovedToBand + 1)
								End If
							ElseIf Bands.Item(DraggedItem)->Left > 0 Then
								#ifdef __USE_GTK4__
									If gtk4compat_event_x(e) < OldX Then
								#else
									If e->button.x < OldX Then
								#endif
									#ifdef __USE_GTK4__
										If Bands.Item(DraggedItem - 1)->Width - (OldX - gtk4compat_event_x(e)) >= Bands.Item(DraggedItem - 1)->MinWidth Then
									#else
										If Bands.Item(DraggedItem - 1)->Width - (OldX - e->button.x) >= Bands.Item(DraggedItem - 1)->MinWidth Then
									#endif
										bWithoutUpdate = True
										#ifdef __USE_GTK4__
											Bands.Item(DraggedItem - 1)->RequestedWidth = Bands.Item(DraggedItem - 1)->Width - (OldX - gtk4compat_event_x(e))
										#else
											Bands.Item(DraggedItem - 1)->RequestedWidth = Bands.Item(DraggedItem - 1)->Width - (OldX - e->button.x)
										#endif
										bWithoutUpdate = False 
										#ifdef __USE_GTK4__
											Bands.Item(DraggedItem)->RequestedWidth = Bands.Item(DraggedItem)->Width + (OldX - gtk4compat_event_x(e))
										#else
											Bands.Item(DraggedItem)->RequestedWidth = Bands.Item(DraggedItem)->Width + (OldX - e->button.x)
										#endif
										#ifdef __USE_GTK4__
											OldX = gtk4compat_event_x(e)
										#else
											OldX = e->button.x
										#endif
									End If
								Else
									#ifdef __USE_GTK4__
										If Bands.Item(DraggedItem)->Width - (OldX - gtk4compat_event_x(e)) >= Bands.Item(DraggedItem)->MinWidth Then
									#else
										If Bands.Item(DraggedItem)->Width - (OldX - e->button.x) >= Bands.Item(DraggedItem)->MinWidth Then
									#endif
										bWithoutUpdate = True
										#ifdef __USE_GTK4__
											Bands.Item(DraggedItem)->RequestedWidth = Bands.Item(DraggedItem)->Width - (OldX - gtk4compat_event_x(e))
										#else
											Bands.Item(DraggedItem)->RequestedWidth = Bands.Item(DraggedItem)->Width - (OldX - e->button.x)
										#endif
										bWithoutUpdate = False
									End If
									#ifdef __USE_GTK4__
										Bands.Item(DraggedItem - 1)->RequestedWidth = Bands.Item(DraggedItem - 1)->Width + (gtk4compat_event_x(e) - OldX)
									#else
										Bands.Item(DraggedItem - 1)->RequestedWidth = Bands.Item(DraggedItem - 1)->Width + (e->button.x - OldX)
									#endif
									#ifdef __USE_GTK4__
										OldX = gtk4compat_event_x(e)
									#else
										OldX = e->button.x
									#endif
								End If
							End If
						End If
					End If
				Else
					InRect = False
					#ifndef __USE_GTK4__
						If e->motion.window <> win Then Return
					#endif
					For i As Integer = 0 To Bands.Count - 1
						If Not Bands.Item(i)->Visible OrElse Bands.Item(i)->GripperStyle = GripperStyles.NoGripper Then Continue For
						With *Bands.Item(i)
							#ifdef __USE_GTK4__
								If gtk4compat_event_x(e) >= .Left AndAlso gtk4compat_event_x(e) <= .Left + 11 AndAlso gtk4compat_event_y(e) >= .Top AndAlso gtk4compat_event_y(e) <= .Top + .Height Then
							#else
								If e->button.x >= .Left AndAlso e->button.x <= .Left + 11 AndAlso e->button.y >= .Top AndAlso e->button.y <= .Top + .Height Then
							#endif
								DraggedItem = i
								InRect = True
								Exit For
							End If 
						End With
					Next
					If InRect Then
						gdk_window_set_cursor(win, gdkCursorWEResize)
					Else
						gdk_window_set_cursor(win, gdkCursorDefault)
					End If
				End If
				Message.Result = True
				Return
			End Select
		#elseif defined(__USE_WINAPI__)
			Select Case Message.Msg
			Case WM_WINDOWPOSCHANGING
				If g_darkModeSupported AndAlso g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor Then
					Brush.Handle = hbrBkgnd
					SendMessage(FHandle, RB_SETTEXTCOLOR, 0, Cast(LPARAM, darkTextColor))
					SendMessage(FHandle, RB_SETBKCOLOR, 0, Cast(LPARAM, darkBkColor))
					Dim As COLORSCHEME csch
					csch.dwSize = SizeOf(COLORSCHEME)
					csch.clrBtnShadow = darkBkColor
					csch.clrBtnHighlight = darkHlBkColor
					SendMessage(FHandle, RB_SETCOLORSCHEME, 0, Cast(LPARAM, @csch))
					SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
					Repaint
				End If
			Case WM_DPICHANGED
				Base.ProcessMessage(Message)
				For i As Integer = 0 To Bands.Count - 1
					'Bands.Item(i)->Child = Bands.Item(i)->Child
					Bands.Item(i)->Update
					Bands.Item(i)->Visible = Bands.Item(i)->Visible
				Next
				SetBounds FLeft, FTop, FWidth, FHeight
				Return
			Case WM_ERASEBKGND
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					
				End If
			Case WM_PAINT
				'If g_darkModeSupported AndAlso g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor Then
				'	If Not FDarkMode Then
				'		If Not FDarkMode Then
				'			FDarkMode = True
				'			'SetWindowTheme(FHandle, "DarkModeNavbar", nullptr)
				'			Brush.Handle = hbrBkgnd
				'			SendMessage(FHandle, RB_SETTEXTCOLOR, 0, Cast(LPARAM, darkTextColor))
				'			SendMessage(FHandle, RB_SETBKCOLOR, 0, Cast(LPARAM, darkBkColor))
				'			Dim As COLORSCHEME csch
				'			csch.dwSize = SizeOf(COLORSCHEME)
				'			csch.clrBtnShadow = darkBkColor
				'			csch.clrBtnHighlight = darkHlBkColor
				'			SendMessage(FHandle, RB_SETCOLORSCHEME, 0, Cast(LPARAM, @csch))
				'			SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
				'			Repaint
				'		End If
				'	End If
				'End If
				'Dim As HDC Dc, memDC
				'Dim As HBITMAP Bmp
				'Dim As PAINTSTRUCT Ps
				'Dim As ..Rect R
				'Canvas.HandleSetted = True
				'Dc = BeginPaint(Handle, @Ps)
				'FillRect Dc, @Ps.rcPaint, Brush.Handle
				'Canvas.Handle = Dc
				'Dim As HPEN GripperPen = CreatePen(PS_SOLID, 1, darkBkColor)
				'Dim As HPEN GripperPen1 = CreatePen(PS_SOLID, 1, darkHlBkColor)
				'Dim As HPEN PrevPen = SelectObject(Dc, GripperPen)
				'Dim rc As My.Sys.Drawing.Rect
				'For i As Integer = 0 To Bands.Count - 1
				'	SendMessage(FHandle, RB_GETRECT, i, Cast(LPARAM, @rc))
				'	SelectObject(Dc, GripperPen1)
				'	MoveToEx Dc, rc.Left + 2, rc.Top + 2, 0
				'	LineTo Dc, rc.Left + 2, rc.Bottom - 3
				'	SelectObject(Dc, GripperPen1)
				'	MoveToEx Dc, rc.Left + 3, rc.Top + 2, 0
				'	LineTo Dc, rc.Left + 3, rc.Bottom - 3
				'Next i
				'SelectObject(Dc, PrevPen)
				'DeleteObject GripperPen
				'DeleteObject GripperPen1
				'If OnPaint Then OnPaint(This, Canvas)
				'EndPaint Handle, @Ps
				'Message.Result = -1
				'Canvas.HandleSetted = False
				'Return
			Case WM_COMMAND
				Message.Result = -1
			Case WM_SIZE
				If This.Parent Then This.Parent->RequestAlign , , , @This
			Case CM_CTLCOLOR
				Static As HDC Dc
				Dc = Cast(HDC,Message.wParam)
				' SetBKMode Dc, TRANSPARENT
				' SetTextColor Dc,Font.Color
				' SetBKColor Dc,base.Color
				' SetBKMode Dc,OPAQUE
				SendMessage(Handle, RB_SETTEXTCOLOR, 0, Cast(LPARAM, This.Font.Color))
				SendMessage(Handle, RB_SETBKCOLOR, 0, Cast(LPARAM, FBackColor))
			Case CM_NOTIFY
				Dim ptnmRebar As NMREBAR Ptr            ' information about a notification message
				ptnmRebar = Cast(NMREBAR Ptr,  Message.lParam)
				Select Case ptnmRebar->hdr.code
				Case RBN_HEIGHTCHANGE
					If OnHeightChange Then OnHeightChange(*Designer, This)
				Case NM_CUSTOMDRAW
					If g_darkModeSupported AndAlso g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor Then
						If Not FReBarDarkMode Then
							FDarkMode = True
							FReBarDarkMode = True
							'SetWindowTheme(FHandle, "DarkModeNavbar", nullptr)
							Brush.Handle = hbrBkgnd
							SendMessage(FHandle, RB_SETTEXTCOLOR, 0, Cast(LPARAM, darkTextColor))
							SendMessage(FHandle, RB_SETBKCOLOR, 0, Cast(LPARAM, darkBkColor))
							Dim As COLORSCHEME csch
							csch.dwSize = SizeOf(COLORSCHEME)
							csch.clrBtnShadow = darkBkColor
							csch.clrBtnHighlight = darkHlBkColor
							SendMessage(FHandle, RB_SETCOLORSCHEME, 0, Cast(LPARAM, @csch))
							SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
							If This.Parent Then This.Parent->RequestAlign , , , @This
							Repaint
						End If
						Dim As LPNMCUSTOMDRAW nmcd = Cast(LPNMCUSTOMDRAW, Message.lParam)
						Select Case nmcd->dwDrawStage
						Case CDDS_PREPAINT
							'FillRect nmcd->hdc, @nmcd->rc, hbrBkgnd
							Message.Result = CDRF_NOTIFYPOSTPAINT Or CDRF_NOTIFYPOSTERASE
							Return
						Case CDDS_POSTPAINT
							Dim As HPEN GripperPen = CreatePen(PS_SOLID, 1, darkBkColor)
							Dim As HPEN GripperPen1 = CreatePen(PS_SOLID, 1, darkBkColor)
							Dim As HPEN PrevPen = SelectObject(nmcd->hdc, GripperPen)
							'FillRect nmcd->hdc, @nmcd->rc, hbrBkgnd
							Dim rc As My.Sys.Drawing.Rect
							For i As Integer = 0 To Bands.Count - 1
								SendMessage(FHandle, RB_GETRECT, i, Cast(LPARAM, @rc))
								SelectObject(nmcd->hdc, GripperPen1)
								MoveToEx nmcd->hdc, rc.Left + 2, rc.Top + 2, 0
								LineTo nmcd->hdc, rc.Left + 2, rc.Bottom - 3
								SelectObject(nmcd->hdc, GripperPen1)
								MoveToEx nmcd->hdc, rc.Left + 3, rc.Top + 2, 0
								LineTo nmcd->hdc, rc.Left + 3, rc.Bottom - 3
							Next i
							SelectObject(nmcd->hdc, PrevPen)
							DeleteObject GripperPen
							DeleteObject GripperPen1
							Message.Result = CDRF_DODEFAULT
							Return
						End Select
					Else
						If FReBarDarkMode Then
							FDarkMode = False
							FReBarDarkMode = False
							If FBackColor = -1 Then
								Brush.Handle = 0
							Else
								Brush.Color = FBackColor
							End If
							SendMessage(Handle, RB_SETTEXTCOLOR, 0, Cast(LPARAM, This.Font.Color))
							SendMessage(Handle, RB_SETBKCOLOR, 0, Cast(LPARAM, FBackColor))
							Dim As COLORSCHEME csch
							csch.dwSize = SizeOf(COLORSCHEME)
							csch.clrBtnShadow = FBackColor
							csch.clrBtnHighlight = FBackColor
							SendMessage(FHandle, RB_SETCOLORSCHEME, 0, Cast(LPARAM, @csch))
							SetWindowTheme(FHandle, NULL, NULL)
							If This.Parent Then This.Parent->RequestAlign , , , @This
						End If
					End If
				End Select
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Operator ReBar.Cast As My.Sys.Forms.Control Ptr
		Return Cast(My.Sys.Forms.Control Ptr, @This)
	End Operator
	
	#ifdef __USE_GTK__
		Private Sub ReBar.Layout_SizeAllocate Cdecl(widget As GtkWidget Ptr, allocation As GdkRectangle Ptr, user_data As Any Ptr)
			Dim As ReBar Ptr rb = user_data
			#ifdef __USE_GTK2__
				If allocation->width <= 100 Then
					Return
				End If
			#endif
			#ifdef __USE_GTK4__
				' GTK4 calls this later (in idle): if the parent set a new width meanwhile, the allocation is old
				' and its width would replace the new one (Height moves the control with the allocated Width)
				If rb->FWidth > 0 AndAlso allocation->width <> rb->ScaleX(rb->FWidth) Then Return
			#endif
			If allocation->width <> rb->AllocatedWidth OrElse allocation->height <> rb->AllocatedHeight Then
				rb->AllocatedWidth = allocation->width
				rb->AllocatedHeight = allocation->height
				Dim ChildAllocation As GtkAllocation
				Dim ChildWidget As GtkWidget Ptr
				For i As Integer = 0 To rb->Bands.Count - 1
					ChildWidget = rb->Bands.Item(i)->Child->Handle
					gtk_widget_get_allocation(rb->Bands.Item(i)->Child->Handle, @ChildAllocation)
					If rb->Bands.Item(i)->MinWidth = 0 OrElse rb->Bands.Item(i)->MinHeight = 0 Then
						rb->bWithoutUpdate = True
						rb->Bands.Item(i)->MinWidth = ChildAllocation.width + 11
						rb->Bands.Item(i)->MinHeight = ChildAllocation.height + 2
						rb->Bands.Item(i)->IdealWidth = ChildAllocation.width + 11
						rb->Bands.Item(i)->RequestedWidth = ChildAllocation.width + 11
						rb->Bands.Item(i)->Width = ChildAllocation.width + 11
						rb->Bands.Item(i)->Height = ChildAllocation.height + 2
						If *rb->Bands.Item(i)->Child Is ToolBar Then
							gtk_toolbar_set_show_arrow(GTK_TOOLBAR(rb->Bands.Item(i)->Child->Handle), True)
						End If
						rb->bWithoutUpdate = False
					End If
				Next
				Dim As Boolean bNextNewLine
				Dim As Integer FLeft, FTop, FWidth = allocation->width, FHeight, OldBandIndex, RowHeight, FMinWidths, GripperWidth, NextBand
				rb->FRowCount = 0
				For i As Integer = 0 To rb->Bands.Count - 1
					'The hidden bands take no place: a row which ended with a hidden band had no height, the next row was over it
					If Not rb->Bands.Item(i)->Visible Then Continue For
					NextBand = -1
					For k As Integer = i + 1 To rb->Bands.Count - 1
						If rb->Bands.Item(k)->Visible Then NextBand = k: Exit For
					Next
					If rb->Bands.Item(i)->Visible Then
	'					ChildWidget = rb->Bands.Item(i)->Child->Handle
	'					gtk_widget_get_allocation(rb->Bands.Item(i)->Child->Handle, @ChildAllocation)
						If RowHeight < rb->Bands.Item(i)->MinHeight Then RowHeight = rb->Bands.Item(i)->MinHeight
						If FLeft = 0 Then
							rb->FRowCount += 1
							FHeight += RowHeight
						End If
						rb->Bands.Item(i)->Left = FLeft
						rb->Bands.Item(i)->Top = FTop
						'rb->Bands.Item(i)->Width = rb->Bands.Item(i)->MinWidth
						rb->Bands.Item(i)->Height = RowHeight
					End If
					bNextNewLine = False
					If CBool(NextBand = -1) OrElse CBool(rb->Bands.Item(NextBand)->MinWidth + 11 > FWidth - rb->Bands.Item(i)->MinWidth) OrElse rb->Bands.Item(NextBand)->Break Then
						'ChildAllocation.width = FWidth - 11
						'gtk_widget_set_size_request(ChildWidget, ChildAllocation.width, ChildAllocation.height)
						'rb->Bands.Item(i)->Width = FWidth
						bNextNewLine = True
					Else
						FLeft += rb->Bands.Item(i)->MinWidth
					End If
					FWidth -= rb->Bands.Item(i)->MinWidth
					If bNextNewLine Then
						FWidth = allocation->width
						FLeft = 0
						For j As Integer = OldBandIndex To i
							If Not rb->Bands.Item(j)->Visible Then Continue For
							FMinWidths = 0
							For k As Integer = j + 1 To i
								If Not rb->Bands.Item(k)->Visible Then Continue For
								FMinWidths += rb->Bands.Item(k)->MinWidth
							Next
							With *rb->Bands.Item(j)
								ChildWidget = .Child->Handle
								.Left = FLeft
								GripperWidth = IIf(.GripperStyle = GripperStyles.NoGripper, 0, 11)
								gtk_layout_move(GTK_LAYOUT(widget), ChildWidget, .Left + GripperWidth, .Top)
								rb->bWithoutUpdate = True
								If j = i Then
									.Width = FWidth
								Else
									.Width = Max(.MinWidth, Min(.RequestedWidth, FWidth - FMinWidths))
								End If
								.Height = RowHeight
								rb->bWithoutUpdate = False
								gtk_widget_set_size_request(ChildWidget, .Width - GripperWidth, .Height - 2)
							End With
							FLeft += rb->Bands.Item(j)->Width
							FWidth -= rb->Bands.Item(j)->Width
						Next
						FWidth = allocation->width
						FLeft = 0
						FTop += RowHeight
						OldBandIndex = i + 1
					End If
				Next
				FHeight = Max(1, FHeight)
				If allocation->height <> FHeight Then 
					gtk_widget_set_size_request(widget, allocation->width, FHeight)
					rb->AllocatedHeight = FHeight
					rb->Height = FHeight
					If FHeight <> 1 Then
						If rb->Parent Then rb->Parent->RequestAlign , , True, rb
					End If
				End If
				If rb->OnResize Then rb->OnResize(*rb->Designer, *rb, rb->UnScaleX(allocation->width), rb->UnScaleY(allocation->height))
			End If
		End Sub
		
		Private Function ReBar.Layout_Draw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As Any Ptr) As gboolean
			Dim As ReBar Ptr rb = Cast(Any Ptr, data1)
			Dim allocation As GtkAllocation
			gtk_widget_get_allocation(widget, @allocation)
			#ifndef __USE_GTK4__
				If allocation.width <> rb->AllocatedWidth OrElse allocation.height <> rb->AllocatedHeight Then
					Layout_SizeAllocate(widget, @allocation, data1)
				End If
			#endif
			rb->Canvas.HandleSetted = True
			rb->Canvas.Handle = cr
			If rb->cr = 0 Then
				rb->cr = cr
				rb->pdisplay = gtk_widget_get_display(widget)
				#ifdef __USE_GTK4__
					rb->gdkCursorDefault = gdk_cursor_new_from_name("default", NULL)
				#else
					rb->gdkCursorDefault = gdk_cursor_new_from_name(rb->pdisplay, "default")
				#endif
				#ifdef __USE_GTK4__
					rb->gdkCursorWEResize = gdk_cursor_new_from_name(crSizeWE, NULL)
				#else
					rb->gdkCursorWEResize = gdk_cursor_new_from_name(rb->pdisplay, crSizeWE)
				#endif
				#ifdef __USE_GTK4__
					rb->gdkCursorColResize = gdk_cursor_new_from_name("col-resize", NULL)
				#else
					rb->gdkCursorColResize = gdk_cursor_new_from_name(rb->pdisplay, "col-resize")
				#endif
				#ifndef __USE_GTK2__
					rb->win = gtk_layout_get_bin_window(GTK_LAYOUT(widget))
				#endif
			End If
			For i As Integer = 0 To rb->Bands.Count - 1
				With *rb->Bands.Item(i)
					cairo_set_line_width(cr, 1)
					If g_darkModeEnabled Then
						cairo_set_source_rgb(cr, 0 / 255.0, 0 / 255.0, 0 / 255.0)
					Else
						cairo_set_source_rgb(cr, 222 / 255.0, 222 / 255.0, 222 / 255.0)
					End If
					cairo_rectangle cr, .Left + 0.5, .Top - 1 + 0.5, .Width, .Height
					cairo_stroke(cr)
					If .GripperStyle = GripperStyles.NoGripper Then Continue For
					For j As Integer = 0 To .Height - 6 Step 4
						If g_darkModeEnabled Then
							cairo_set_source_rgb(cr, 0 / 255.0, 0 / 255.0, 0 / 255.0)
						Else
							cairo_set_source_rgb(cr, 195 / 255.0, 195 / 255.0, 195 / 255.0)
						End If
						'cairo_move_to cr, .Left + 5 + 1 + 0.5, .Top + j + 3 + 0.5
						'cairo_line_to cr, .Left + 5 + 1 + 0.5, .Top + j + 3 + 1 + 0.5
						'cairo_line_to cr, .Left + 5 + 0.5, .Top + j + 3 + 1 + 0.5
						If g_darkModeEnabled Then
							cairo_set_source_rgb(cr, 0 / 255.0, 0 / 255.0, 0 / 255.0)
						Else
							cairo_rectangle cr, .Left + 5, .Top + j + 3, 2, 2
						End If
						cairo_fill(cr)
						If g_darkModeEnabled Then
							cairo_set_source_rgb(cr, 0 / 255.0, 0 / 255.0, 0 / 255.0)
						Else
							cairo_set_source_rgb(cr, 228 / 255.0, 228 / 255.0, 228 / 255.0)
						End If
						'cairo_move_to cr, .Left + 5 + 0.5, .Top + j + 3 + 0.5
						'cairo_line_to cr, .Left + 5 + 0.5, .Top + j + 3 + 0.5
						cairo_rectangle cr, .Left + 5, .Top + j + 3, 1, 1
						cairo_fill(cr)
					Next
				End With
			Next
			If rb->OnPaint Then rb->OnPaint(*rb->Designer, *rb, rb->Canvas)
			rb->Canvas.Handle = 0
			rb->Canvas.HandleSetted = False
			Return False
		End Function
		
		Private Function ReBar.Layout_ExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As Any Ptr) As gboolean
			Dim As ReBar Ptr rb = Cast(Any Ptr, data1)
			#ifdef __USE_GTK4__
				Dim As cairo_t Ptr cr = gdk_cairo_create(NULL)
			#else
				Dim As cairo_t Ptr cr = gdk_cairo_create(Event->window)
			#endif
			#ifdef __USE_GTK4__
				rb->win = NULL
			#else
				rb->win = Event->window
			#endif
			Layout_Draw(widget, cr, data1)
			cairo_destroy(cr)
			Return False
		End Function
	#endif
	
	Private Constructor ReBar
		#ifdef __USE_WINAPI__
			Dim ticc As INITCOMMONCONTROLSEX     ' specifies common control classes to register
			ticc.dwSize = SizeOf(ticc)
			ticc.dwICC  = ICC_COOL_CLASSES Or ICC_BAR_CLASSES
			INITCOMMONCONTROLSEX @ticc
		#endif
		Bands.Parent = @This
		With This
			WLet(FClassName, "ReBar")
			WLet(FClassAncestor, "ReBarWindow32")
			#ifdef __USE_GTK__
				widget = gtk_layout_new(NULL, NULL)
				layoutwidget = widget
				#ifndef __USE_GTK2__
					#ifdef __USE_GTK4__
						gtk4compat_signal_connect(widget, "draw", G_CALLBACK(@Layout_Draw), @This)
						gtk4compat_signal_connect(widget, "size-allocate", G_CALLBACK(@Layout_SizeAllocate), @This)
					#else
						g_signal_connect(widget, "draw", G_CALLBACK(@Layout_Draw), @This)
					#endif
				#else
					g_signal_connect(widget, "expose-event", G_CALLBACK(@Layout_ExposeEvent), @This)
					#ifdef __USE_GTK4__
						gtk4compat_signal_connect(widget, "size-allocate", G_CALLBACK(@Layout_SizeAllocate), @This)
					#else
						g_signal_connect(widget, "size-allocate", G_CALLBACK(@Layout_SizeAllocate), @This)
					#endif
				#endif
				.RegisterClass "ReBar", @This
			#elseif defined(__USE_WINAPI__)
				.RegisterClass "ReBar", "ReBarWindow32"
				.Style        = WS_CHILD Or RBS_VARHEIGHT Or CCS_NODIVIDER Or RBS_BANDBORDERS
				.ExStyle      = 0
				.ChildProc    = @WndProc
				.DoubleBuffered = True
				.OnHandleIsAllocated = @HandleIsAllocated
				.BackColor       = GetSysColor(COLOR_BTNFACE)
				FDefaultBackColor = .BackColor
			#endif
			.Width        = 100
			.Height       = 25
			.Child        = @This
		End With
	End Constructor
	
	Private Destructor ReBar
		#ifdef __USE_WINAPI__
			'UnregisterClass "ReBar", GetModuleHandle(NULL)
		#endif
	End Destructor
End Namespace
