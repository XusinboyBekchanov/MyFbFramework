'###############################################################################
'#  Report.bas                                                                 #
'#  This file is part of MyFBFramework                                        #
'#  See Report.bi for an overview of the design.                              #
'###############################################################################

#include once "Report.bi"

'===============================================================================
' My.Sys.Forms.ReportBand
'===============================================================================
Namespace My.Sys.Forms
	'Guards ReportBand.Parent against re-entering ReportBandCollection.Add while Add is
	'itself the one assigning NewB->Parent = Parent to tag the freshly-inserted slot -
	'without this, that assignment would call back into Add, which inserts ANOTHER
	'(now-duplicated) band and assigns Parent again, and so on. Only a Parent assignment
	'coming from outside Add (e.g. "Dim b As New ReportBand : b.Parent = Rep") should
	'actually add the band.
	Dim Shared As Boolean RB_InAddBand

	'True while a change is being pushed from one side to the other: either ReportBand.Height
	'is resizing its Report (Report.Move must then just move, not hand the difference to the
	'last band again), or Report.Move is giving the last band its new Height (ReportBand.Height
	'must then just store it, not resize the Report a second time). Without it the two would
	'keep calling each other.
	Dim Shared As Boolean RB_Syncing

	Private Property ReportBand.Parent As Report Ptr
		Return FParent
	End Property

	Private Property ReportBand.Parent(Value As Report Ptr)
		FParent = Value
		'Value = 0 happens when a band is being torn down, to clear the slot - calling
		'Bands.Add(@This) on a null Report there would be a null-pointer call, so skip the
		'same way inside-Add re-entrancy is skipped.
		If Value <> 0 AndAlso Not RB_InAddBand Then
			'Add() allocates and owns its OWN copy of This - @This itself never ends up in
			'Value->Bands, so there is nothing more for THIS assignment to do: the copy's own
			'Parent assignment (below, with RB_InAddBand True) is what re-flows the bands.
			Value->Bands.Add(@This)
			Return
		End If

		If Value <> 0 Then
			'This is Add()'s own internal copy, already sitting in Value->Bands at its final
			'Index (FItems.Insert ran before this Parent assignment) - make room for it by
			'sliding every band (and its field controls) at/after it down by its Height.
			Dim As Integer MyIndex = Value->Bands.IndexOf(@This)
			ShiftControlsFrom(MyIndex + 1, FHeight)
		End If
	End Property

	Private Property ReportBand.Height As Integer
		Return FHeight
	End Property

	Private Property ReportBand.Height(Value As Integer)
		'Not attached to a Report yet (a brand-new band, or one whose properties are being
		'restored from a stream before its Parent is set, or the template band handed to
		'Bands.Add): nothing to re-flow, so just store the value as given. A freshly
		'constructed band is 0px tall on purpose - Bands.Add(NewBand) uses that to know it
		'should fall back to its default 32/24px.
		Dim As Report Ptr Rep = FParent
		If Rep = 0 Then
			FHeight = Value
			Return
		End If
		'Parent is set but this band isn't (yet) one of Rep's own - e.g. Bands.Add stores a
		'copy, not this instance - so there's still nothing below it to re-flow.
		Dim As Integer Index = Rep->Bands.IndexOf(@This)
		If Index < 0 Then
			FHeight = Value
			Return
		End If
		'Report.Move is the one driving this change (it is handing the last band whatever
		'Report.Height gained/lost and resizes the Report itself right afterwards, already
		'having kept Value >= 8) - just store it.
		If RB_Syncing Then
			FHeight = Value
			Return
		End If

		If Value < 8 Then Value = 8 'a band can never shrink to zero/negative height
		Dim As Integer Delta = Value - FHeight
		If Delta = 0 Then Return
		FHeight = Value

		'The report's own Height always follows the sum of its bands: growing/shrinking one
		'band grows/shrinks Report by the same Delta (every band below just slides, and the
		'last band is NOT touched - see Report.Move for the reverse direction). Order matters because Bands.ShiftControlsFrom re-clamps every control to
		'Report.Height:
		' - growing: enlarge Report FIRST, so the controls being pushed down aren't clamped
		'   back up against the old (too small) bottom edge;
		' - shrinking: shift the controls up FIRST, and only then shrink Report, so nothing is
		'   clamped against the new bottom edge before it has moved out of the way.
		RB_Syncing = True 'Report.Move must not hand this Delta to the last band again
		If Delta > 0 Then
			Rep->Height = Rep->Height + Delta
			ShiftControlsFrom(Index + 1, Delta)
		Else
			ShiftControlsFrom(Index + 1, Delta)
			Rep->Height = Rep->Height + Delta
		End If
		RB_Syncing = False
		Rep->Invalidate
	End Property
	
	Private Property ReportBand.Name ByRef As WString
		Return WGet(FName)
	End Property

	Private Property ReportBand.Name(ByRef Value As WString)
		WLet(FName, Value)
	End Property
	
	Private Function ReportBand.ToString ByRef As WString
		Return This.Name
	End Function

	Constructor ReportBand
		FParent       = 0
		BandType      = rbtDetail
		FHeight       = 0
		FName         = 0
		NewPageBefore = False
		NewPageAfter  = False
		WLet(FClassName, "ReportBand")
	End Constructor

	Destructor ReportBand
		If FName Then WDeAllocate(FName) : FName = 0
		Dim As Integer Index = 0
		If Parent <> 0 Then Index = Parent->Bands.IndexOf(@This)

		'Detach each report item before the band disappears so neither the Report's component
		'list nor the item's Parent property keeps a dangling pointer.
		For i As Integer = Components.Count - 1 To 0 Step -1
			Dim As ReportControl Ptr c = QReportControlPtr(Components.Item(i))
			If c = 0 Then Continue For
			c->DetachFromBand()
		Next

		'Close the gap: everything below moves up by the removed band's height.
		If Parent <> 0 Then ShiftControlsFrom(Index + 1, -FHeight)

		If FParent <> 0 Then Cast(Report Ptr, FParent)->Bands.Forget(@This)
	End Destructor

	#ifndef ReadProperty_Off
		Private Function ReportBand.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "bandtype":      Return @BandType
			Case "height":        Return @FHeight
			Case "name":    Return Cast(Any Ptr, FName)
			Case "newpagebefore": Return @NewPageBefore
			Case "newpageafter":  Return @NewPageAfter
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function ReportBand.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "bandtype":        If Value <> 0 Then This.BandType = *Cast(ReportBandType Ptr, Value)
			Case "height":          If Value <> 0 Then This.Height = QInteger(Value)
			Case "name":            If Value <> 0 Then This.Name = QWString(Value)
			Case "newpagebefore":   If Value <> 0 Then This.NewPageBefore = QBoolean(Value)
			Case "newpageafter":    If Value <> 0 Then This.NewPageAfter = QBoolean(Value)
			Case "parent":          This.Parent = Value
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
'My.Sys.Forms.ReportControl - component base for Report and its field components
'===============================================================================
Namespace My.Sys.Forms
	Constructor ReportControl
		FBackColor   = -1
		FTransparent = True
		FVisible     = True
		#ifdef __USE_GTK__
			FParentWidget = 0
		#elseif defined(__USE_WINAPI__)
			FParentHandle = 0
		#endif
		Canvas.Ctrl = @This
		WLet(FClassName, "ReportControl")
	End Constructor

	Destructor ReportControl
		DetachFromBand()
		If FText         Then _Deallocate((FText))          : FText         = 0
	End Destructor
	
	Private Property ReportControl.Parent As ReportBand Ptr
		Return FParent
	End Property

	Private Property ReportControl.Parent(Value As ReportBand Ptr)
		'Keep the band-local list and the Report's component list in sync. The band's Parent
		'(the Report) must already be set, as it is in the designer's serialized order.
		
		If FParent <> Value Then
			If FDesignMode Then DestroyHandle()
			If FParent <> 0 Then
				Dim As Integer idx = FParent->Components.IndexOf(@This)
				If idx >= 0 Then FParent->Components.Remove(idx)
				If FParent->Parent <> 0 Then
					idx = FParent->Parent->FComponents.IndexOf(@This)
					If idx >= 0 Then FParent->Parent->FComponents.Remove(idx)
				End If
			End If
			If Value <> 0 Then
				If Value->Components.IndexOf(@This) < 0 Then Value->Components.Add(@This)
				If Value->Parent <> 0 AndAlso Value->Parent->FComponents.IndexOf(@This) < 0 Then
					Value->Parent->FComponents.Add(@This)
				End If
			End If
		End If

		FParent = Value
		If Value <> 0 And FDesignMode Then CreateHandle
	End Property

	Private Sub ReportControl.DetachFromBand
		DestroyHandle()
		This.Parent = 0
	End Sub

	#ifdef __USE_WASM__
		Private Constructor ReportHost
			WLet(FClassAncestor, "div")
			WLet(FClassName, "ReportHost")
			'The text of a label or a field is shown like the STATIC window of Windows
			FElementStyle = "overflow: hidden; white-space: pre-wrap; word-break: break-word;"
		End Constructor

		Private Function ReportHost.GetContent() As UString
			If Owner = 0 OrElse Cast(Component Ptr, Owner)->ClassName = "Report" Then Return ""
			Return HtmlEscape(Cast(Component Ptr, Owner)->ReadProperty("text"))
		End Function
	#endif
	Private Sub ReportControl.CreateHandle
		#ifdef __USE_WASM__
			If FHandle <> 0 Then Return
			'The report is in the control of the designer, an item in the element of its report
			Dim As Control Ptr ParentCtrl
			If This Is Report Then
				ParentCtrl = FParentHandle
			ElseIf FParent <> 0 AndAlso FParent->Parent <> 0 Then
				ParentCtrl = FParent->Parent->Handle
			End If
			If ParentCtrl = 0 Then Return
			Dim As ReportHost Ptr Host = _New(ReportHost)
			Host->Owner = @This
			Host->DesignMode = True
			Host->SetBounds FLeft, FTop, FWidth, FHeight
			ParentCtrl->Add Host
			If Host->Handle = 0 Then Host->CreateWnd
			FHandle = Host->Handle
			'The panel of the designer shows the part of the report in it (scroll bars like a designed form, CREATEELEMENT)
			If This Is Report Then SetStyle(ParentCtrl->Handle, "overflow", "auto")
			If Not (This Is Report) Then ApplyAlignmentStyle()
		#elseif defined(__USE_WINAPI__)
			If FHandle <> 0 Then Return
			If This Is Report Then
				If FParentHandle = 0 Then Return
			'	Dim As WNDCLASSEX Wc
			'	Dim As WString * 7 ReportClassName = "Report"
			'	Dim As HINSTANCE ModuleHandle = GetModuleHandle(NULL)
			'	If GetClassInfoEx(ModuleHandle, ReportClassName, @Wc) = 0 Then
			'		ZeroMemory(@Wc, SizeOf(WNDCLASSEX))
			'		Wc.cbSize = SizeOf(WNDCLASSEX)
			'		Wc.lpfnWndProc = @DefWindowProc
			'		Wc.style = CS_DBLCLKS Or CS_HREDRAW Or CS_VREDRAW
			'		Wc.hInstance = ModuleHandle
			'		Wc.hCursor = LoadCursor(NULL, IDC_ARROW)
			'		Wc.lpszClassName = @ReportClassName
			'		If RegisterClassEx(@Wc) = 0 Then Return
			'	End If
				'WS_CLIPCHILDREN: the designer repaints the whole band surface on every resize -
				'without it that paint wipes the field controls and they flicker back afterwards.
				FHandle = CreateWindowExW(0, "STATIC", "", WS_CHILD Or WS_VISIBLE Or WS_CLIPCHILDREN Or WS_CLIPSIBLINGS, _
					FLeft, FTop, FWidth, FHeight, FParentHandle, 0, GetModuleHandle(NULL), 0)
					If FHandle <> 0 Then SetProp(FHandle, "MFFControl", @This)
				Exit Sub
			End If
			If FParent = 0 OrElse FParent->Parent = 0 Then Return
			Dim As HWND ParentHandle_ = FParent->Parent->Handle
			If ParentHandle_ = 0 Then Return
			FHandle = CreateWindowExW(0, "STATIC", FText, WS_CHILD Or WS_VISIBLE Or WS_CLIPSIBLINGS, _
				FLeft, FTop, FWidth, FHeight, ParentHandle_, 0, GetModuleHandle(NULL), 0)
			If FHandle <> 0 Then SetProp(FHandle, "MFFControl", @This)
			This.Font.Parent = @This
			ApplyAlignmentStyle()
		#elseif defined(__USE_GTK__)
			If This.ClassName = "Report" Then
				If widget <> 0 OrElse FParentWidget = 0 Then Return
				widget = gtk_layout_new(NULL, NULL)
				layoutwidget = widget
				If GTK_IS_LAYOUT(FParentWidget) Then
					gtk_layout_put(GTK_LAYOUT(FParentWidget), widget, FLeft, FTop)
				ElseIf GTK_IS_CONTAINER(FParentWidget) Then
					gtk_container_add(GTK_CONTAINER(FParentWidget), widget)
				Else
					gtk_widget_destroy(widget)
					widget = 0
					layoutwidget = 0
					Return
				End If
				gtk_widget_set_size_request(widget, FWidth, FHeight)
				gtk_widget_show(widget)
				g_object_set_data(G_OBJECT(widget), "MFFControl", @This)
				g_object_set_data(G_OBJECT(widget), "@@@Control2", @This)
				Exit Sub
			End If
			'Report's own widget IS the GtkLayout every field is placed into (see Report's
			'Constructor: widget = gtk_layout_new(NULL, NULL)) - FParent->Parent is the owning
			'Report (ReportBand.Parent), so its widget is that layout.
			If widget <> 0 OrElse FParent = 0 OrElse FParent->Parent = 0 Then Return
			Dim As GtkWidget Ptr ParentWidget_ = FParent->Parent->widget
			If ParentWidget_ = 0 Then Return

			Select Case LCase(*FClassName)
			Case "reportlabel", "reportfield"
				'Both are plain text display - a GtkLabel is enough for either.
				widget = gtk_label_new("")
				gtk_label_set_text(GTK_LABEL(widget), ToUtf8(*FText))
				ApplyAlignmentStyle()
			Case "reportimage"
				widget = gtk_image_new()
			Case "reportline"
				'No ready-made "ruling line" widget in GTK - self-drawn via its own "draw"
				'signal (hook that up wherever LineColor/LineWidth/Vertical are applied).
				widget = gtk_drawing_area_new()
			Case "reportshape"
				'Same story for a rectangle/ellipse - custom draw, no stock GTK widget.
				widget = gtk_drawing_area_new()
			Case Else
				widget = gtk_fixed_new()
			End Select

			gtk_widget_set_size_request(widget, FWidth, FHeight)
			If GTK_IS_LAYOUT(ParentWidget_) Then
				gtk_layout_put(GTK_LAYOUT(ParentWidget_), widget, FLeft, FTop)
			ElseIf GTK_IS_CONTAINER(ParentWidget_) Then
				gtk_container_add(GTK_CONTAINER(ParentWidget_), widget)
			Else
				gtk_widget_destroy(widget)
				widget = 0
				Return
			End If
			gtk_widget_show(widget)
			g_object_set_data(G_OBJECT(widget), "MFFControl", @This)
			g_object_set_data(G_OBJECT(widget), "@@@Control2", @This)
		#endif
	End Sub

	Private Sub ReportControl.Invalidate
		#ifdef __USE_WASM__
			If FHandle <> 0 Then Cast(Control Ptr, FHandle)->Repaint
		#elseif defined(__USE_WINAPI__)
			If FHandle <> 0 Then InvalidateRect(FHandle, NULL, True)
		#elseif defined(__USE_GTK__)
			If widget <> 0 Then gtk_widget_queue_draw(widget)
		#endif
	End Sub

	Private Sub ReportControl.Move(cLeft As Integer, cTop As Integer, cWidth As Integer, cHeight As Integer)
		Base.Move(cLeft, cTop, cWidth, cHeight)
		#ifdef __USE_WASM__
			If FHandle <> 0 Then Cast(Control Ptr, FHandle)->SetBounds FLeft, FTop, FWidth, FHeight
		#elseif defined(__USE_WINAPI__)
			If This.ClassName = "Report" AndAlso FHandle <> 0 Then
				SetWindowPos(FHandle, 0, FLeft, FTop, FWidth, FHeight, SWP_NOZORDER Or SWP_NOACTIVATE)
			End If
		#elseif defined(__USE_GTK__)
			If This.ClassName = "Report" AndAlso widget <> 0 Then
				If GTK_IS_LAYOUT(FParentWidget) Then
					gtk_layout_move(GTK_LAYOUT(FParentWidget), widget, FLeft, FTop)
				End If
				gtk_widget_set_size_request(widget, FWidth, FHeight)
			End If
		#endif
	End Sub

	Private Sub ReportControl.DestroyHandle
		#ifdef __USE_WASM__
			If FHandle <> 0 Then
				Dim As ReportHost Ptr Host = FHandle
				FHandle = 0
				If Host->Parent Then Host->Parent->Remove Host
				_Delete(Host)
			End If
		#elseif defined(__USE_WINAPI__)
			If This.Handle <> 0 Then
				DestroyWindow(This.Handle)
				This.Handle = 0
			End If
		#elseif defined(__USE_GTK__)
			If widget <> 0 Then
				gtk_widget_destroy(widget)
				widget = 0
				If This.ClassName = "Report" Then layoutwidget = 0
			End If
		#endif
	End Sub

	'See the declaration in Report.bi for the full rationale.
	Private Sub ReportControl.ApplyAlignmentStyle
		#ifdef __USE_WASM__
			If FHandle = 0 Then Return
			Dim As Any Ptr pAlign = This.ReadProperty("alignment")
			Dim As Any Ptr pWrap  = This.ReadProperty("wordwraps")
			If pAlign = 0 Then Return
			Dim As Integer Align = *Cast(Integer Ptr, pAlign)
			Dim As Boolean Wraps = IIf(pWrap <> 0, *Cast(Boolean Ptr, pWrap), True)
			SetStyle(FHandle, "text-align", IIf(Align = 1, "center", IIf(Align = 2, "right", "left")))
			SetStyle(FHandle, "white-space", IIf(Wraps, "pre-wrap", "pre"))
		#elseif defined(__USE_WINAPI__)
			If FHandle = 0 Then Return
			Dim As Any Ptr pAlign = This.ReadProperty("alignment")
			Dim As Any Ptr pWrap  = This.ReadProperty("wordwraps")
			If pAlign = 0 Then Return 'ReportImage/ReportLine/ReportShape have neither property
			Dim As Integer Align = *Cast(Integer Ptr, pAlign)
			Dim As Boolean Wraps = IIf(pWrap <> 0, *Cast(Boolean Ptr, pWrap), True)

			Dim As Long Style = GetWindowLongPtr(FHandle, GWL_STYLE)
			Style = Style And Not SS_TYPEMASK
			Select Case Align
				Case 1: Style Or= SS_CENTER
				Case 2: Style Or= SS_RIGHT
				Case Else: Style Or= IIf(Wraps, SS_LEFT, SS_LEFTNOWORDWRAP)
			End Select
			SetWindowLongPtr(FHandle, GWL_STYLE, Style)
			SetWindowPos(FHandle, 0, 0, 0, 0, 0, _
				SWP_NOMOVE Or SWP_NOSIZE Or SWP_NOZORDER Or SWP_NOACTIVATE Or SWP_FRAMECHANGED)
			InvalidateRect(FHandle, NULL, TRUE)
		#elseif defined(__USE_GTK__)
			If widget = 0 OrElse Not GTK_IS_LABEL(widget) Then Return
			Dim As Any Ptr pAlign = This.ReadProperty("alignment")
			Dim As Any Ptr pWrap  = This.ReadProperty("wordwraps")
			If pAlign = 0 Then Return
			Dim As Integer Align = *Cast(Integer Ptr, pAlign)
			Dim As Boolean Wraps = IIf(pWrap <> 0, *Cast(Boolean Ptr, pWrap), True)

			Select Case Align
				Case 1
					#ifndef __USE_GTK2__
						gtk_label_set_xalign(GTK_LABEL(widget), 0.5)
					#else
						gtk_misc_set_alignment(GTK_MISC(widget), 0.5, 0)
					#endif
					gtk_label_set_justify(GTK_LABEL(widget), GTK_JUSTIFY_CENTER)
				Case 2
					#ifndef __USE_GTK2__
						gtk_label_set_xalign(GTK_LABEL(widget), 1.0)
					#else
						gtk_misc_set_alignment(GTK_MISC(widget), 1, 0)
					#endif
					gtk_label_set_justify(GTK_LABEL(widget), GTK_JUSTIFY_RIGHT)
				Case Else
					#ifndef __USE_GTK2__
						gtk_label_set_xalign(GTK_LABEL(widget), 0.0)
					#else
						gtk_misc_set_alignment(GTK_MISC(widget), 0, 0)
					#endif
					gtk_label_set_justify(GTK_LABEL(widget), GTK_JUSTIFY_LEFT)
			End Select
			gtk_label_set_line_wrap(GTK_LABEL(widget), IIf(Wraps, GTK_TRUE, GTK_FALSE))
		#endif
	End Sub

	Private Property ReportControl.Visible As Boolean
		Return FVisible
	End Property

	Private Property ReportControl.Visible(Value As Boolean)
		FVisible = Value
		#ifdef __USE_WASM__
			If FHandle <> 0 Then Cast(Control Ptr, FHandle)->Visible = Value
		#elseif defined(__USE_WINAPI__)
			If FHandle <> 0 Then ShowWindow(FHandle, IIf(Value, SW_SHOW, SW_HIDE))
		#elseif defined(__USE_GTK__)
			If widget <> 0 Then gtk_widget_set_visible(widget, Value)
		#endif
	End Property

	Private Property ReportControl.DesignMode As Boolean
		Return FDesignMode
	End Property

	Private Property ReportControl.DesignMode(Value As Boolean)
		If Value = FDesignMode Then Return
		FDesignMode = Value
		If Value Then CreateHandle() Else DestroyHandle()
	End Property

	#ifdef __USE_GTK__
		Private Property ReportControl.ParentWidget As GtkWidget Ptr
			Return FParentWidget
		End Property

		Private Property ReportControl.ParentWidget(Value As GtkWidget Ptr)
			FParentWidget = Value
			If FDesignMode AndAlso This.ClassName = "Report" Then CreateHandle()
		End Property
	#elseif defined(__USE_WINAPI__)
		Private Property ReportControl.ParentHandle As HWND
			Return FParentHandle
		End Property

		Private Property ReportControl.ParentHandle(Value As HWND)
			FParentHandle = Value
			If FDesignMode AndAlso This.ClassName = "Report" Then CreateHandle()
		End Property
	#elseif defined(__USE_WASM__)
		Private Property ReportControl.ParentHandle As Any Ptr
			Return FParentHandle
		End Property

		Private Property ReportControl.ParentHandle(Value As Any Ptr)
			FParentHandle = Value
			If FDesignMode AndAlso This.ClassName = "Report" Then CreateHandle()
		End Property
	#endif
	
	#ifndef ReadProperty_Off
		Private Function ReportControl.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "visible":   Return @FVisible
			Case "canvas":    Return @Canvas
			Case "parent":    If This.ClassName <> "Report" Then Return FParent Else Return 0
			#ifdef __USE_GTK__
				Case "parentwidget": Return FParentWidget
			#elseif defined(__USE_WINAPI__) OrElse defined(__USE_WASM__)
				Case "parenthandle": Return @FParentHandle
			#endif
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function ReportControl.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "visible":   If Value <> 0 Then This.Visible   = QBoolean(Value)
			#ifdef __USE_GTK__
				Case "parentwidget": This.ParentWidget = Value
			#elseif defined(__USE_WINAPI__)
				Case "parenthandle": If Value <> 0 Then This.ParentHandle = *Cast(HWND Ptr, Value)
			#elseif defined(__USE_WASM__)
				Case "parenthandle": If Value <> 0 Then This.ParentHandle = *Cast(Any Ptr Ptr, Value)
			#endif
			Case "parent":   If This.ClassName <> "Report" Then This.Parent = Value
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
' My.Sys.Forms.ReportField
'===============================================================================
Namespace My.Sys.Forms
	Constructor ReportField
		FDataField    = 0
		FFormatString = 0
		FSummaryField = 0
		FSummaryType  = rsNone
		FCanGrow      = False
		FText         = 0
		FAlignment    = 0
		FWordWraps    = True
		WLet(FClassName, "ReportField")
	End Constructor

	Destructor ReportField
		If FDataField    Then _Deallocate((FDataField))    : FDataField    = 0
		If FFormatString Then _Deallocate((FFormatString)) : FFormatString = 0
		If FSummaryField Then _Deallocate((FSummaryField))  : FSummaryField = 0
	End Destructor

	Private Property ReportField.Text ByRef As WString
		Return WGet(FText)
	End Property

	Private Property ReportField.Text(ByRef Value As WString)
		WLet(FText, Value)
		#ifdef __USE_GTK__
			If widget <> 0 AndAlso GTK_IS_LABEL(widget) Then
				gtk_label_set_text(GTK_LABEL(widget), ToUtf8(Value))
			End If
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				SetWindowTextW FHandle, FText
			End If
		#elseif defined(__USE_WASM__)
			If FHandle Then SetInnerHTML(FHandle, ToUtf8(HtmlEscape(FText)))
		#endif
	End Property

	Private Property ReportField.Alignment As AlignmentConstants
		Return Cast(AlignmentConstants, FAlignment)
	End Property

	Private Property ReportField.Alignment(Value As AlignmentConstants)
		FAlignment = Value
		ApplyAlignmentStyle()
	End Property

	Private Property ReportField.WordWraps As Boolean
		Return FWordWraps
	End Property

	Private Property ReportField.WordWraps(Value As Boolean)
		FWordWraps = Value
		ApplyAlignmentStyle()
	End Property

	Private Property ReportField.DataField ByRef As WString
		Return WGet(FDataField)
	End Property

	Private Property ReportField.DataField(ByRef Value As WString)
		WLet(FDataField, Value)
		'Show "[FieldName]" as a design-time placeholder, like Crystal Reports' {table.field}.
		If Len(Value) > 0 Then This.Text = "[" & Value & "]"
	End Property

	Private Property ReportField.FormatString ByRef As WString
		Return WGet(FFormatString)
	End Property

	Private Property ReportField.FormatString(ByRef Value As WString)
		WLet(FFormatString, Value)
	End Property

	Private Property ReportField.SummaryType As ReportSummaryType
		Return FSummaryType
	End Property

	Private Property ReportField.SummaryType(Value As ReportSummaryType)
		FSummaryType = Value
	End Property

	Private Property ReportField.SummaryField ByRef As WString
		Return WGet(FSummaryField)
	End Property

	Private Property ReportField.SummaryField(ByRef Value As WString)
		WLet(FSummaryField, Value)
	End Property

	Private Property ReportField.CanGrow As Boolean
		Return FCanGrow
	End Property

	Private Property ReportField.CanGrow(Value As Boolean)
		FCanGrow = Value
	End Property

	Private Property ReportField.BackColor As Integer
		Return FBackColor
	End Property

	Private Property ReportField.BackColor(Value As Integer)
		FBackColor = Value
		Invalidate
	End Property

	Private Property ReportField.Transparent As Boolean
		Return FTransparent
	End Property

	Private Property ReportField.Transparent(Value As Boolean)
		FTransparent = Value
		Invalidate
	End Property

	#ifndef ReadProperty_Off
		Private Function ReportField.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "text":         Return Cast(Any Ptr, FText)
			Case "alignment":    Return @FAlignment
			Case "wordwraps":    Return @FWordWraps
			Case "datafield":    Return Cast(Any Ptr, FDataField)
			Case "formatstring": Return Cast(Any Ptr, FFormatString)
			Case "summarytype":  Return @FSummaryType
			Case "summaryfield": Return Cast(Any Ptr, FSummaryField)
			Case "cangrow":      Return @FCanGrow
			Case "transparent":  Return @FTransparent
			Case "backcolor":    Return @FBackColor
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function ReportField.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "text":         If Value <> 0 Then This.Text        = QWString(Value)
			Case "alignment":    If Value <> 0 Then This.Alignment   = *Cast(AlignmentConstants Ptr, Value)
			Case "wordwraps":    If Value <> 0 Then This.WordWraps   = QBoolean(Value)
			Case "datafield":    If Value <> 0 Then This.DataField   = QWString(Value)
			Case "formatstring": If Value <> 0 Then This.FormatString = QWString(Value)
			Case "summarytype":  If Value <> 0 Then This.SummaryType = *Cast(ReportSummaryType Ptr, Value)
			Case "summaryfield": If Value <> 0 Then This.SummaryField = QWString(Value)
			Case "cangrow":      If Value <> 0 Then This.CanGrow      = QBoolean(Value)
			Case "transparent":  If Value <> 0 Then This.Transparent  = QBoolean(Value)
			Case "backcolor":    If Value <> 0 Then This.BackColor    = QInteger(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
' My.Sys.Forms.ReportLabel
'===============================================================================
Namespace My.Sys.Forms
	Constructor ReportLabel
		FText      = 0
		FAlignment = 0
		FWordWraps = True
		WLet(FClassName, "ReportLabel")
	End Constructor

	Destructor ReportLabel
	End Destructor

	Private Property ReportLabel.Text ByRef As WString
		Return WGet(FText)
	End Property

	Private Property ReportLabel.Text(ByRef Value As WString)
		WLet(FText, Value)
		#ifdef __USE_GTK__
			If widget <> 0 AndAlso GTK_IS_LABEL(widget) Then
				gtk_label_set_text(GTK_LABEL(widget), ToUtf8(Value))
			End If
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				SetWindowTextW FHandle, FText
			End If
		#elseif defined(__USE_WASM__)
			If FHandle Then SetInnerHTML(FHandle, ToUtf8(HtmlEscape(FText)))
		#endif
	End Property

	Private Property ReportLabel.BackColor As Integer
		Return FBackColor
	End Property

	Private Property ReportLabel.BackColor(Value As Integer)
		FBackColor = Value
		Invalidate
	End Property

	Private Property ReportLabel.Transparent As Boolean
		Return FTransparent
	End Property

	Private Property ReportLabel.Transparent(Value As Boolean)
		FTransparent = Value
		Invalidate
	End Property

	Private Property ReportLabel.Alignment As AlignmentConstants
		Return Cast(AlignmentConstants, FAlignment)
	End Property

	Private Property ReportLabel.Alignment(Value As AlignmentConstants)
		FAlignment = Value
		ApplyAlignmentStyle()
	End Property

	Private Property ReportLabel.WordWraps As Boolean
		Return FWordWraps
	End Property

	Private Property ReportLabel.WordWraps(Value As Boolean)
		FWordWraps = Value
		ApplyAlignmentStyle()
	End Property

	#ifndef ReadProperty_Off
		Private Function ReportLabel.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "text":      Return Cast(Any Ptr, FText)
			Case "alignment": Return @FAlignment
			Case "wordwraps": Return @FWordWraps
			Case "transparent": Return @FTransparent
			Case "backcolor":   Return @FBackColor
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function ReportLabel.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "text":      If Value <> 0 Then This.Text      = QWString(Value)
			Case "alignment": If Value <> 0 Then This.Alignment = *Cast(AlignmentConstants Ptr, Value)
			Case "wordwraps": If Value <> 0 Then This.WordWraps = QBoolean(Value)
			Case "transparent": If Value <> 0 Then This.Transparent = QBoolean(Value)
			Case "backcolor":   If Value <> 0 Then This.BackColor = QInteger(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
' My.Sys.Forms.ReportImage
'===============================================================================
Namespace My.Sys.Forms
	Constructor ReportImage
		FDataField = 0
		'GraphicType only raises OnChange while Ctrl is non-zero (it never dereferences it
		'itself) - ReportImage is not a Control, so Ctrl is just that flag here; Designer
		'carries This back into GraphicChange.
		Graphic.Ctrl     = Cast(Any Ptr, @This)
		Graphic.Designer = @This
		Graphic.OnChange = @GraphicChange
		WLet(FClassName, "ReportImage")
	End Constructor

	Private Sub ReportImage.GraphicChange(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.GraphicType, Image As Any Ptr, ImageType As Integer)
		Cast(ReportImage Ptr, @Designer)->Invalidate
	End Sub

	Destructor ReportImage
		If FDataField Then _Deallocate((FDataField)) : FDataField = 0
	End Destructor

	Private Property ReportImage.DataField ByRef As WString
		Return WGet(FDataField)
	End Property

	Private Property ReportImage.DataField(ByRef Value As WString)
		WLet(FDataField, Value)
		Invalidate 'dizaynerda rasm yo'q bo'lsa [DataField] ko'rsatiladi
	End Property

	#ifndef ReadProperty_Off
		Private Function ReportImage.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "datafield": Return Cast(Any Ptr, FDataField)
			Case "graphic":   Return Cast(Any Ptr, @This.Graphic)
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function ReportImage.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "datafield": If Value <> 0 Then This.DataField = QWString(Value)
			Case "graphic":   If Value <> 0 Then This.Graphic = QWString(Value): This.Invalidate
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
' My.Sys.Forms.ReportLine
'===============================================================================
Namespace My.Sys.Forms
	Constructor ReportLine
		FLineWidth = 1
		FLineColor = RGB(0, 0, 0)
		FVertical  = False
		Height     = 2
		WLet(FClassName, "ReportLine")
	End Constructor

	Destructor ReportLine
	End Destructor

	Private Property ReportLine.LineWidth As Integer
		Return FLineWidth
	End Property

	Private Property ReportLine.LineWidth(Value As Integer)
		FLineWidth = Value
		If Not This.Vertical Then Height = Value Else Width = Value
	End Property

	Private Property ReportLine.LineColor As Integer
		Return FLineColor
	End Property

	Private Property ReportLine.LineColor(Value As Integer)
		FLineColor = Value
		Invalidate
	End Property

	Private Property ReportLine.Vertical As Boolean
		Return FVertical
	End Property

	Private Property ReportLine.Vertical(Value As Boolean)
		FVertical = Value
		Invalidate
	End Property

	#ifndef ReadProperty_Off
		Private Function ReportLine.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "linewidth": Return @FLineWidth
			Case "linecolor": Return @FLineColor
			Case "vertical":  Return @FVertical
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function ReportLine.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "linewidth": If Value <> 0 Then This.LineWidth = QInteger(Value)
			Case "linecolor": If Value <> 0 Then This.LineColor = QInteger(Value)
			Case "vertical":  If Value <> 0 Then This.Vertical  = QBoolean(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
' My.Sys.Forms.ReportShape
'===============================================================================
Namespace My.Sys.Forms
	Constructor ReportShape
		FShapeKind   = rshRectangle
		FBorderColor = RGB(0, 0, 0)
		FBorderWidth = 1
		FFilled      = False
		FFillColor   = RGB(255, 255, 255)
		WLet(FClassName, "ReportShape")
	End Constructor

	Destructor ReportShape
	End Destructor

	Private Property ReportShape.ShapeKind As ReportShapeKind
		Return FShapeKind
	End Property

	Private Property ReportShape.ShapeKind(Value As ReportShapeKind)
		FShapeKind = Value
		Invalidate
	End Property

	Private Property ReportShape.BorderColor As Integer
		Return FBorderColor
	End Property

	Private Property ReportShape.BorderColor(Value As Integer)
		FBorderColor = Value
		Invalidate
	End Property

	Private Property ReportShape.BorderWidth As Integer
		Return FBorderWidth
	End Property

	Private Property ReportShape.BorderWidth(Value As Integer)
		FBorderWidth = Value
		Invalidate
	End Property

	Private Property ReportShape.FillColor As Integer
		Return FFillColor
	End Property

	Private Property ReportShape.FillColor(Value As Integer)
		FFillColor = Value
		Invalidate
	End Property

	Private Property ReportShape.Filled As Boolean
		Return FFilled
	End Property

	Private Property ReportShape.Filled(Value As Boolean)
		FFilled = Value
		Invalidate
	End Property

	#ifndef ReadProperty_Off
		Private Function ReportShape.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "shapekind":   Return @FShapeKind
			Case "bordercolor": Return @FBorderColor
			Case "borderwidth": Return @FBorderWidth
			Case "filled":      Return @FFilled
			Case "fillcolor":   Return @FFillColor
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function ReportShape.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "shapekind":   If Value <> 0 Then This.ShapeKind   = *Cast(ReportShapeKind Ptr, Value)
			Case "bordercolor": If Value <> 0 Then This.BorderColor = QInteger(Value)
			Case "borderwidth": If Value <> 0 Then This.BorderWidth = QInteger(Value)
			Case "filled":      If Value <> 0 Then This.Filled      = QBoolean(Value)
			Case "fillcolor":   If Value <> 0 Then This.FillColor   = QInteger(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
End Namespace

'===============================================================================
' My.Sys.Forms.Report - the single band-based report design surface
'===============================================================================
Namespace My.Sys.Forms
	Constructor Report
		Bands.Parent     = @This
		With This
			.Canvas.Ctrl    = @This
			WLet(FClassName, "Report")
		End With
		FRowCount    = 0
		FCurrentRow  = 0
		Width       = 480
		Height      = 320
		FDocument.DocumentName = "Report"
	End Constructor

	'Nothing to do here any more - Bands is a plain (non-pointer) ReportBandCollection member,
	'so FreeBASIC automatically runs its Destructor (which calls Bands.Clear, freeing every
	'band) right after this Destructor's body finishes, the same way ReportControl's base
	'Destructor still runs afterwards for everything else.
	Destructor Report
	End Destructor

	Private Function Report.BandAt(y As Integer) As Integer
		Dim As Integer top = 0
		For i As Integer = 0 To Bands.Count - 1
			Dim As Integer h = Bands.Item(i)->Height
			If y >= top AndAlso y < top + h Then Return i
			top += h
		Next
		Return -1
	End Function

	Private Function Report.BandCaption(Index As Integer) As String
		If Index < 0 OrElse Index >= Bands.Count Then Return ""
		Dim As ReportBand Ptr b = Bands.Item(Index)
		Select Case b->BandType
		Case rbtReportHeader: Return "Report Header"
		Case rbtPageHeader:   Return "Page Header"
		Case rbtGroupHeader:  Return IIf(Len(WGet(b->Name)) > 0, "Group Header (" & WGet(b->Name) & ")", "Group Header")
		Case rbtDetail:       Return "Body" 'the Detail band, shown to the user as "Body"
		Case rbtGroupFooter:  Return IIf(Len(WGet(b->Name)) > 0, "Group Footer (" & WGet(b->Name) & ")", "Group Footer")
		Case rbtPageFooter:   Return "Page Footer"
		Case rbtReportFooter: Return "Report Footer"
		End Select
		Return ""
	End Function

	Private Sub Report.Move(cLeft As Integer, cTop As Integer, cWidth As Integer, cHeight As Integer)
		'ReportBand.Height is resizing the Report itself (the Report is following a band, not
		'the other way round) - the bands are already right, so just move.
		If RB_Syncing Then
			Base.Move(cLeft, cTop, cWidth, cHeight)
			Return
		End If

		Dim As Integer NewHeight = cHeight
		Dim As Integer LastIdx = Bands.Count - 1
		If LastIdx >= 0 Then
			Dim As ReportBand Ptr LastBand = Bands.Item(LastIdx)
			'Oxirgi banddan boshqa hamma bandlarning umumiy balandligi - bular
			'Reportning Height'i qanday o'zgarishidan qat'iy nazar joyidan qimirlamaydi.
			Dim As Integer OtherBandsTop = LastBand->TopOf(LastIdx)
			'Height oxirgi bandni hech bo'lmasa o'zining minimal balandligigacha (8px,
			'xuddi ReportBand.Height property'sidagidek) qisqartiradigan darajadan pastga
			'tushmasin.
			Dim As Integer MinHeight = OtherBandsTop + 8
			If NewHeight < MinHeight Then NewHeight = MinHeight

			'Farqni to'liq oxirgi bandga beramiz - shu bilan Report.Height o'zgarganda
			'boshqa bandlar joyida qoladi, faqat oxirgisi cho'ziladi/qisqaradi.
			RB_Syncing = True 'ReportBand.Height must only store it, not resize the Report again
			LastBand->Height = NewHeight - OtherBandsTop
			RB_Syncing = False
		End If
		Base.Move(cLeft, cTop, cWidth, NewHeight)
		Invalidate
	End Sub

	'Index into FComponents of the topmost (highest-index, i.e. most-recently-added)
	'ReportControl whose bounds contain (x, y), or -1 if none. Pure hit-testing helper -
	'Designer can call it through reflection if/when it needs to pick which field a click on
	'the design surface hits.
	Private Function Report.FieldAt(x As Integer, y As Integer) As Integer
		For i As Integer = This.FComponents.Count - 1 To 0 Step -1
			Dim As ReportControl Ptr c = QReportControlPtr(This.FComponents.Item(i))
			If c = 0 OrElse c->Visible = False Then Continue For
			If x >= c->Left AndAlso x < c->Left + c->Width AndAlso _
			   y >= c->Top  AndAlso y < c->Top  + c->Height Then Return i
		Next
		Return -1
	End Function

	'===============================================================================
	' My.Sys.Forms.ReportBandCollection - owns/manages a Report's bands (mirrors
	' ReBarBandCollection's role for ReBar's bands - see Report.bi)
	'===============================================================================
	Private Function ReportBandCollection.Count() As Integer
		Return FItems.Count
	End Function

	Private Property ReportBandCollection.Item(Index As Integer) As ReportBand Ptr
		If Index < 0 OrElse Index >= FItems.Count Then Return 0
		Return FItems.Item(Index)
	End Property

	Private Property ReportBandCollection.Item(Index As Integer, Value As ReportBand Ptr)
		If Index < 0 OrElse Index >= FItems.Count Then Return
		FItems.Item(Index) = Value
	End Property

	Private Function ReportBand.TopOf(Index As Integer) As Integer
		Dim As Integer y = 0
		For i As Integer = 0 To Index - 1
			If i >= Parent->Bands.Count Then Exit For
			y += QReportBand(Parent->Bands.Item(i)).Height
		Next
		Return y
	End Function

	Private Sub ReportBand.ClampControlVertically(c As Any Ptr)
		Dim As Component Ptr cc = Cast(Component Ptr, c)
		If cc = 0 OrElse Parent = 0 Then Return

		Dim As Integer NewTop = cc->Top
		Dim As Integer NewH   = cc->Height

		'Never taller than the Report itself, and never sticking out past its bottom edge.
		If NewH > Parent->Height Then NewH = Parent->Height
		If NewH < 1 Then NewH = 1
		If NewTop + NewH > Parent->Height Then NewTop = Parent->Height - NewH
		If NewTop < 0 Then NewTop = 0 'Report shorter than NewH

		If NewTop <> cc->Top OrElse NewH <> cc->Height Then
			cc->SetBounds(cc->Left, NewTop, cc->Width, NewH)
		End If
	End Sub

	'FromIndex is the first band whose components must move. Each band's Components list
	'defines exactly which report items move when band heights change.
	Private Sub ReportBand.ShiftControlsFrom(FromIndex As Integer, Delta As Integer)
		If Parent = 0 Then Return

		'Band-owned items: membership alone decides who moves, not pixel position.
		For bi As Integer = FromIndex To Parent->Bands.Count - 1
			Dim As ReportBand Ptr b = Parent->Bands.Item(bi)
			If b = 0 Then Continue For
			Dim As Integer m = b->Components.Count
			For i As Integer = 0 To m - 1
				Dim As Component Ptr c = Cast(Component Ptr, b->Components.Item(i))
				If c = 0 Then Continue For
				If Delta <> 0 Then c->SetBounds(c->Left, c->Top + Delta, c->Width, c->Height)
				ClampControlVertically(c)
			Next
		Next
	End Sub

	Private Function ReportBandCollection.Add(NewBandType As ReportBandType) As ReportBand Ptr
		If Parent = 0 Then Return 0

		'Insert in canonical print order (the ReportBandType enum's declaration order),
		'stable relative to existing bands that share the same type (e.g. nested groups).
		Dim As Integer InsertAt = FItems.Count
		For i As Integer = 0 To FItems.Count - 1
			If CInt(QReportBand(FItems.Item(i)).BandType) > CInt(NewBandType) Then InsertAt = i : Exit For
		Next

		Dim As Integer NewHeight = IIf(NewBandType = rbtReportHeader OrElse NewBandType = rbtReportFooter OrElse _
			NewBandType = rbtPageHeader OrElse NewBandType = rbtPageFooter, 32, 24)

		Dim As ReportBand Ptr NewB = _New(ReportBand)
		NewB->BandType      = NewBandType
		NewB->Height        = NewHeight
		NewB->Name          = ""
		NewB->NewPageBefore = False
		NewB->NewPageAfter  = False
		'FItems.Insert shifts every band at/after InsertAt up one slot for us - no manual loop
		'needed the way the old fixed-size array required.
		FItems.Insert(InsertAt, NewB)
		RB_InAddBand = True
		NewB->Parent = Parent
		RB_InAddBand = False
		
		Parent->Invalidate
		Return NewB
	End Function

	Private Sub ReportBandCollection.Add(NewBand As ReportBand Ptr)
		If Parent = 0 OrElse NewBand = 0 Then Return

		'Insert in canonical print order (the ReportBandType enum's declaration order),
		'stable relative to existing bands that share the same type (e.g. nested groups).
		Dim As Integer InsertAt = FItems.Count
		For i As Integer = 0 To FItems.Count - 1
			If CInt(QReportBand(FItems.Item(i)).BandType) > CInt(NewBand->BandType) Then InsertAt = i : Exit For
		Next

		'Respect an explicitly-set Height, but fall back to the same sensible default the
		'BandType overload uses (32/24px) - a freshly-constructed ReportBand.Height is 0 until
		'the caller sets it, and a 0-height band would be invisible/undraggable.
		
		FItems.Insert(InsertAt, NewBand)
		RB_InAddBand = True
		NewBand->Parent = Parent
		RB_InAddBand = False
		Parent->Invalidate
	End Sub

	Private Sub ReportBandCollection.Remove(Index As Integer)
		If Parent = 0 OrElse Index < 0 OrElse Index >= FItems.Count Then Return
		Dim As ReportBand Ptr b = FItems.Item(Index)
		If b Then
			Delete b
		Else
			FItems.Remove(Index)
			Parent->Invalidate
		End If
	End Sub

	Private Sub ReportBandCollection.Forget(Band As ReportBand Ptr)
		Dim As Integer Index = IndexOf(Band)
		If Index < 0 Then Return
		FItems.Remove(Index)
		If Parent <> 0 Then Parent->Invalidate
	End Sub

	'Overload: remove a band by pointer (as returned by Add) instead of by index. Ignores Band
	'if it's 0 or doesn't belong to this collection (already removed, or from another Report).
	Private Sub ReportBandCollection.Remove(Band As ReportBand Ptr)
		If Band = 0 Then Return
		Dim As Integer Idx = IndexOf(Band)
		If Idx >= 0 Then Remove(Idx)
	End Sub

	Private Sub ReportBandCollection.Clear
		For i As Integer = FItems.Count - 1 To 0 Step -1
			Dim As ReportBand Ptr b = FItems.Item(i)
			If b Then
				For j As Integer = b->Components.Count - 1 To 0 Step -1
					Dim As ReportControl Ptr c = QReportControlPtr(b->Components.Item(j))
					If c Then c->DetachFromBand()
				Next
				b->Parent = 0
				Delete b
			End If
			FItems.Remove(i)
		Next
		FItems.Clear
	End Sub

	Private Function ReportBandCollection.IndexOf(Band As ReportBand Ptr) As Integer
		If Band = 0 Then Return -1
		Return FItems.IndexOf(Band)
	End Function

	Private Function ReportBandCollection.IndexOf(BT As ReportBandType) As Integer
		For i As Integer = 0 To FItems.Count - 1
			If QReportBand(FItems.Item(i)).BandType = BT Then Return i
		Next
		Return -1
	End Function

	Private Function ReportBandCollection.Contains(Band As ReportBand Ptr) As Boolean
		Return IndexOf(Band) <> -1
	End Function

	Private Constructor ReportBandCollection
	End Constructor

	Private Destructor ReportBandCollection
		This.Clear
	End Destructor

	#ifndef ReadProperty_Off
		Private Function Report.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "bandcount":
				Static As Integer TmpBandCount
				TmpBandCount = This.Bands.Count
				Return @TmpBandCount
			Case "text": Return Cast(Any Ptr, FText)
			Case "backcolor": Return @FBackColor
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function Report.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "text": If Value <> 0 Then This.Text = QWString(Value)
			Case "backcolor": If Value <> 0 Then This.BackColor = QInteger(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif

	Private Property Report.BackColor As Integer
		Return FBackColor
	End Property

	Private Property Report.BackColor(Value As Integer)
		FBackColor = Value
		Invalidate
	End Property

	Private Property Report.Text ByRef As WString
		Return WGet(FText)
	End Property

	'The Report's own design-time window is painted entirely by the Designer, so the text is
	'not pushed to it with SetWindowText (a STATIC would draw it over the band surface).
	Private Property Report.Text(ByRef Value As WString)
		WLet(FText, Value)
		If Len(Value) > 0 Then
			FDocument.DocumentName = Value
		Else
			FDocument.DocumentName = "Report"
		End If
	End Property
End Namespace

'===============================================================================
' My.Sys.Forms.Report - print/paginate/render engine (merged from ReportDocument)
'===============================================================================
Namespace My.Sys.Forms
	Private Property Report.RowCount As Integer
		Return FRowCount
	End Property

	Private Property Report.RowCount(Value As Integer)
		FRowCount = Value
	End Property

	Private Property Report.PageNo As Integer
		Return FPageNo
	End Property

	Private Property Report.Document As PrintDocument Ptr
		Return @FDocument
	End Property

	Private Function Report.MeasureBand(BandIndex As Integer, ByRef Canvas As My.Sys.Drawing.Canvas) As Integer
		If BandIndex < 0 OrElse BandIndex >= Bands.Count Then Return 0
		Return Bands.Item(BandIndex)->Height
	End Function

	'Draws every field control of Report whose Top falls inside BandIndex's vertical span
	'onto Canvas, offset so the band's own top lines up with the given page position Top and
	'so the band-list strip's width is stripped back out (page X = design X - BAND_LIST_WIDTH).
	'RowIndex selects which data row bound fields use (ignored by header/footer bands where
	'DataField lookups still work if you want running totals, since OnGetFieldValue simply
	'receives the current RowIndex).
	Private Sub Report.DrawBand(ByRef Canvas As My.Sys.Drawing.Canvas, BandIndex As Integer, Top As Single, RowIndex As Integer)
		If BandIndex < 0 OrElse BandIndex >= Bands.Count Then Exit Sub
		Dim As Report Ptr Rep = @This
		Dim As Integer BandY0 = 0
		For i As Integer = 0 To BandIndex - 1
			BandY0 += Rep->Bands.Item(i)->Height
		Next
		Dim As Integer OffsetX = BAND_LIST_WIDTH

		'Each band owns exactly its own field components.
		Dim As Integer m = Rep->Bands.Item(BandIndex)->Components.Count
		For i As Integer = 0 To m - 1
			Dim As ReportControl Ptr c = QReportControlPtr(Rep->Bands.Item(BandIndex)->Components.Item(i))
			If c = 0 OrElse c->Visible = False Then Continue For

			Dim As Single X = c->Left - OffsetX
			Dim As Single Y = Top + (c->Top - BandY0)
			Rep->DrawReportControlContent(Canvas, c->ClassName, c, X, Y, c->Width, c->Height, RowIndex)
		Next
	End Sub

	'Draws one field's content at (X, Y) sized W x H on Canvas - shared by DrawBand (print/
	'PDF, page coordinates) and DrawDesignSurface (design surface, un-offset local
	'coordinates), so the two always agree pixel-for-pixel on what a field looks like.
	Private Sub Report.DrawReportControlContent(ByRef Canvas As My.Sys.Drawing.Canvas, ByRef cn As String, c As Any Ptr, X As Single, Y As Single, W As Integer, H As Integer, RowIndex As Integer)
		'Transparent = False bo'lsa matndan oldin fonni BackColor bilan bo'yaymiz.
		Dim As Boolean FillBack
		Dim As Integer BackClr = -1
		Select Case cn
		Case "ReportField"
			FillBack = Not Cast(ReportField Ptr, c)->Transparent
			BackClr  = Cast(ReportField Ptr, c)->BackColor
		Case "ReportLabel"
			FillBack = Not Cast(ReportLabel Ptr, c)->Transparent
			BackClr  = Cast(ReportLabel Ptr, c)->BackColor
		End Select
		If FillBack AndAlso BackClr <> -1 Then
			Canvas.Pen.Color   = BackClr
			Canvas.Pen.Size    = 1
			Canvas.Brush.Color = BackClr
			Canvas.Brush.Style = My.Sys.Drawing.BrushStyles.bsSolid
			Canvas.Rectangle(X, Y, X + W, Y + H)
		End If
		Select Case cn
		Case "ReportField"
			Dim As ReportField Ptr f = Cast(ReportField Ptr, c)
			Canvas.Font = f->Font
			Dim As WString * 2048 Txt
			If Len(f->DataField) > 0 Then
				If UCase(WGet(f->DataField)) = "PAGENUMBER" Then
					'Reserved field name - Report itself supplies the current page number, no
					'OnGetFieldValue handling needed. See Report.PageNo.
					Txt = Str(This.PageNo)
				ElseIf OnGetFieldValue Then
					Txt = OnGetFieldValue(This, f->DataField, RowIndex)
				End If
				If Len(f->FormatString) > 0 Then Txt = This.FormatValue(Txt, f->FormatString)
			Else
				Txt = f->Text
			End If
			Dim As Integer Align = f->Alignment
			If f->WordWraps Then
				Dim Lines(64) As String
				Dim As Integer LC
				WordWrapLines(Canvas, Txt, W, Lines(), LC)
				Dim As Integer LH = Canvas.TextHeight("Ag") + 2
				For li As Integer = 0 To LC - 1
					Dim As Integer tw = Canvas.TextWidth(Lines(li))
					Dim As Single tx = X
					If Align = 1 Then tx = X + (W - tw) / 2   'centre
					If Align = 2 Then tx = X + (W - tw)       'right
					Canvas.TextOut(tx, Y + li * LH, Lines(li))
				Next
			Else
				Dim As Integer tw = Canvas.TextWidth(Txt)
				Dim As Single tx = X
				If Align = 1 Then tx = X + (W - tw) / 2
				If Align = 2 Then tx = X + (W - tw)
				Canvas.TextOut(tx, Y, Txt)
			End If

		Case "ReportLabel"
			Dim As ReportLabel Ptr lb = Cast(ReportLabel Ptr, c)
			Canvas.Font = lb->Font
			Dim As Integer Align = lb->Alignment
			If lb->WordWraps Then
				Dim Lines(64) As String
				Dim As Integer LC
				WordWrapLines(Canvas, lb->Text, W, Lines(), LC)
				Dim As Integer LH = Canvas.TextHeight("Ag") + 2
				For li As Integer = 0 To LC - 1
					Dim As Integer tw = Canvas.TextWidth(Lines(li))
					Dim As Single tx = X
					If Align = 1 Then tx = X + (W - tw) / 2   'centre
					If Align = 2 Then tx = X + (W - tw)       'right
					Canvas.TextOut(tx, Y + li * LH, Lines(li))
				Next
			Else
				Dim As Integer tw = Canvas.TextWidth(lb->Text)
				Dim As Single tx = X
				If Align = 1 Then tx = X + (W - tw) / 2
				If Align = 2 Then tx = X + (W - tw)
				Canvas.TextOut(tx, Y, lb->Text)
			End If

		Case "ReportImage"
			Dim As ReportImage Ptr img = Cast(ReportImage Ptr, c)
			Dim As WString * 512 Path
			If Len(img->DataField) > 0 AndAlso OnGetFieldValue Then
				Path = OnGetFieldValue(This, img->DataField, RowIndex)
				If Len(Path) > 0 Then
					Dim As My.Sys.Drawing.GraphicType g
					g.LoadFromFile(Path)
					Canvas.DrawStretch(X, Y, W, H, g.Image)
				End If
			Else
				Canvas.DrawStretch(X, Y, W, H, img->Graphic.Image)
			End If

		Case "ReportLine"
			Dim As ReportLine Ptr ln = Cast(ReportLine Ptr, c)
			Canvas.Pen.Color = ln->LineColor
			Canvas.Pen.Size  = ln->LineWidth
			If ln->Vertical Then
				Canvas.Line(X, Y, X, Y + H)
			Else
				Canvas.Line(X, Y, X + W, Y)
			End If

		Case "ReportShape"
			Dim As ReportShape Ptr sh = Cast(ReportShape Ptr, c)
			Canvas.Pen.Color   = sh->BorderColor
			Canvas.Pen.Size    = sh->BorderWidth
			Canvas.Brush.Color = sh->FillColor
			Canvas.Brush.Style = IIf(sh->Filled AndAlso sh->FillColor <> -1, My.Sys.Drawing.BrushStyles.bsSolid, My.Sys.Drawing.BrushStyles.bsClear)
			Select Case sh->ShapeKind
			Case rshEllipse
				Canvas.Ellipse(X, Y, X + W, Y + H)
			Case Else
				Canvas.Rectangle(X, Y, X + W, Y + H)
			End Select

		End Select
	End Sub

	'Returns the value the report should group on for RowIndex, using the GroupHeader/
	'GroupFooter band's own GroupField and OnGetFieldValue.
	Private Function Report.GroupKeyOf(BandIndex As Integer, RowIndex As Integer) ByRef As WString
		If BandIndex < 0 OrElse OnGetFieldValue = 0 Then Return ""
		Dim As ReportBand Ptr b = Bands.Item(BandIndex)
		If b = 0 OrElse Len(b->Name) = 0 Then Return ""
		Return OnGetFieldValue(This, b->Name, RowIndex)
	End Function

	'Very small formatter: supports {0:N2} (fixed decimals) and a couple of common
	'printf-style specs (%.Nf). Anything else is returned unchanged.
	Private Function Report.FormatValue(ByRef Value As WString, ByRef strFormat As WString) As String
		Dim As String f = strFormat
		Dim As Double d
		Dim As Integer p
		If .Left(f, 3) = "{0:" Then
			Dim As String spec = Mid(f, 4, Len(f) - 4)
			If .Left(spec, 1) = "N" OrElse .Left(spec, 1) = "F" Then
				d = Val(Value)
				p = ValInt(Mid(spec, 2))
				Dim As String strF = String(p, Str("0"))
				If p > 0 Then
					 strF = strF & "." & String(p, Str("0"))
				End If
				Return Str(d) 'Format(d, strF)
			ElseIf spec = "C" Then
				d = Val(Value)
				Return Str(d) 'Format(d, "0.00")
			End If
			Return Value
		ElseIf .Left(f, 1) = "%" Then
			d = Val(Value)
			Return Str(d) 'Format(d, "0.00")
		End If
		Return Value
	End Function

	'Sums/averages/counts/min/max a ReportField's SummaryField across data rows FromRow..ToRow
	'(inclusive), via OnGetFieldValue. Used for GroupFooter/ReportFooter summary fields.
	Private Function Report.ComputeSummary(Field_ As Any Ptr, FromRow As Integer, ToRow As Integer) As Double
		Dim As ReportField Ptr f = Cast(ReportField Ptr, Field_)
		If f = 0 OrElse OnGetFieldValue = 0 Then Return 0
		Dim As WString * 64 fld = IIf(Len(f->SummaryField) > 0, f->SummaryField, f->DataField)
		Dim As Double total = 0, v
		Dim As Integer n = 0
		Dim As Double mn = 1e300, mx = -1e300
		For r As Integer = FromRow To ToRow
			v = Val(OnGetFieldValue(This, fld, r))
			total += v
			n += 1
			If v < mn Then mn = v
			If v > mx Then mx = v
		Next
		Select Case f->SummaryType
		Case rsSum:     Return total
		Case rsAverage: If n > 0 Then Return total / n Else Return 0
		Case rsCount:   Return n
		Case rsMin:     If n > 0 Then Return mn Else Return 0
		Case rsMax:     If n > 0 Then Return mx Else Return 0
		Case Else:      Return 0
		End Select
	End Function

	'Bound to PrintDocument.OnPrintPage. One call = one page. State (current data row,
	'whether the report header/footer and the current group have already been printed)
	'lives on the Report instance so printing resumes correctly across calls.
	Private Sub Report.PrintPageHandler(ByRef Designer As My.Sys.Object, ByRef Sender As PrintDocument, ByRef Canvas As My.Sys.Drawing.Canvas, ByRef HasMorePages As Boolean)
		Dim As Report Ptr Rep = Cast(Report Ptr, @Designer)
		
		If Rep = 0 Then HasMorePages = False : Exit Sub

		Dim As Integer ReportHeaderBand = Rep->Bands.IndexOf(rbtReportHeader)
		Dim As Integer ReportFooterBand = Rep->Bands.IndexOf(rbtReportFooter)
		Dim As Integer PageHeaderBand   = Rep->Bands.IndexOf(rbtPageHeader)
		Dim As Integer PageFooterBand   = Rep->Bands.IndexOf(rbtPageFooter)
		Dim As Integer GroupHeaderBand  = Rep->Bands.IndexOf(rbtGroupHeader)
		Dim As Integer GroupFooterBand  = Rep->Bands.IndexOf(rbtGroupFooter)
		Dim As Integer DetailBand       = Rep->Bands.IndexOf(rbtDetail)

		Dim As Integer LeftM = Rep->FDocument.PrinterSettings.MarginLeft
		Dim As Integer TopM  = Rep->FDocument.PrinterSettings.MarginTop
		Dim As Integer PageW = Rep->FDocument.PrinterSettings.PrintableWidth
		Dim As Integer PageH = Rep->FDocument.PrinterSettings.PrintableHeight
		Dim As Integer BottomM = Rep->FDocument.PrinterSettings.Marginbottom
		Dim As Integer BottomY = PageH - BottomM

		Dim As Integer PageFooterH = Rep->MeasureBand(PageFooterBand, Canvas)
		Dim As Single Y = TopM

		Static ReportHeaderDone As Boolean
		Static ReportFooterDone As Boolean
		Static GroupOpen As Boolean
		Static GroupStartRow As Integer
		Static CurrentGroupKey As String

		'ReportHeader prints once, at the very start of the whole report - so it has to come
		'before PageHeader (which prints at the top of EVERY page, this one included), not
		'after it.
		If Rep->FCurrentRow = 0 AndAlso Not ReportHeaderDone Then
			If ReportHeaderBand >= 0 Then
				Rep->DrawBand(Canvas, ReportHeaderBand, Y, 0)
				Y += Rep->MeasureBand(ReportHeaderBand, Canvas)
			End If
			ReportHeaderDone = True
		End If

		If PageHeaderBand >= 0 Then
			Rep->DrawBand(Canvas, PageHeaderBand, Y, Rep->FCurrentRow)
			Y += Rep->MeasureBand(PageHeaderBand, Canvas)
		End If

		Dim As Integer DetailH = Rep->MeasureBand(DetailBand, Canvas)
		Dim As Integer GroupHeaderH = Rep->MeasureBand(GroupHeaderBand, Canvas)
		Dim As Integer GroupFooterH = Rep->MeasureBand(GroupFooterBand, Canvas)

		Do
			If Rep->FCurrentRow >= Rep->FRowCount Then
				If GroupOpen AndAlso GroupFooterBand >= 0 Then
					Rep->DrawBand(Canvas, GroupFooterBand, Y, Rep->FCurrentRow - 1)
					Y += GroupFooterH
					GroupOpen = False
				End If
				If ReportFooterBand >= 0 AndAlso Not ReportFooterDone Then
					Rep->DrawBand(Canvas, ReportFooterBand, Y, Rep->FCurrentRow - 1)
					Y += Rep->MeasureBand(ReportFooterBand, Canvas)
					ReportFooterDone = True
				End If
				HasMorePages = False
				Exit Do
			End If

			If GroupHeaderBand >= 0 Then
				Dim As WString * 256 NewKey = Rep->GroupKeyOf(GroupHeaderBand, Rep->FCurrentRow)
				If (Not GroupOpen) OrElse NewKey <> CurrentGroupKey Then
					If GroupOpen AndAlso GroupFooterBand >= 0 Then
						Rep->DrawBand(Canvas, GroupFooterBand, Y, Rep->FCurrentRow - 1)
						Y += GroupFooterH
					End If
					Rep->DrawBand(Canvas, GroupHeaderBand, Y, Rep->FCurrentRow)
					Y += GroupHeaderH
					CurrentGroupKey = NewKey
					GroupStartRow = Rep->FCurrentRow
					GroupOpen = True
				End If
			End If

			If Y + DetailH + PageFooterH > BottomY Then
				HasMorePages = True
				Exit Do
			End If

			Rep->DrawBand(Canvas, DetailBand, Y, Rep->FCurrentRow)
			Y += DetailH
			Rep->FCurrentRow += 1
		Loop

		If PageFooterBand >= 0 Then
			Rep->DrawBand(Canvas, PageFooterBand, BottomY - PageFooterH, Rep->FCurrentRow - 1)
		End If
		Rep->FPageNo += 1

		If Not HasMorePages Then
			ReportHeaderDone = False
			ReportFooterDone = False
			GroupOpen = False
			GroupStartRow = 0
			CurrentGroupKey = ""
			Rep->FCurrentRow = 0
			Rep->FPageNo = 1
			If Rep->OnEndPrint Then Rep->OnEndPrint(*Rep->Designer, *Rep)
		End If
	End Sub

	Private Sub Report.Print()
		FCurrentRow = 0
		FPageNo = 1
		FDocument.Designer = Cast(My.Sys.Object Ptr, @This)
		FDocument.OnPrintPage = @PrintPageHandler
		If OnBeginPrint Then OnBeginPrint(*Designer, This)
		'The pages of the current data (the pages of an earlier printing or preview are old)
		FDocument.Repaint
		FDocument.Print()
	End Sub

	Private Sub Report.PrintPreview()
		FCurrentRow = 0
		FPageNo = 1
		FDocument.Designer = Cast(My.Sys.Object Ptr, @This)
		FDocument.OnPrintPage = @PrintPageHandler
		If OnBeginPrint Then OnBeginPrint(*Designer, This)
		Dim As PrintPreviewDialog PPD
		PPD.Document = @FDocument
		PPD.Execute
	End Sub

	Private Sub Report.ExportToPDF(ByRef FileName As WString = "", ByRef PrinterName1 As WString)
		FCurrentRow = 0
		FPageNo = 1
		FDocument.Designer = Cast(My.Sys.Object Ptr, @This)
		FDocument.OnPrintPage = @PrintPageHandler
		If OnBeginPrint Then OnBeginPrint(*Designer, This)
		FDocument.Repaint
		#if defined(__USE_WINAPI__) OrElse defined(__USE_GTK__)
			Dim As UString sFileName = FileName
			If sFileName = "" Then
				Dim As SaveFileDialog SFD
				SFD.Filter = "PDF (*.pdf)|*.pdf|"
				SFD.DefaultExt = "pdf"
				SFD.FileName = IIf(Len(FDocument.DocumentName), WStr(FDocument.DocumentName), This.Name) & ".pdf"
				If Not SFD.Execute Then Exit Sub
				sFileName = SFD.FileName
			End If
			#ifdef __USE_WINAPI__
				'"Microsoft Print to PDF" is the virtual printer built into Windows 10/11, it writes the file without its
				'Save dialog. When PrinterName1 isn't installed, the user picks a printer instead of failing silently.
				If Not FDocument.ExportToPDF(sFileName, PrinterName1) Then
					If FDocument.PrinterSettings.ChoosePrinter() <> "" Then FDocument.Print
				End If
			#else
				'GTK: the PDF export of GTK (no dialog)
				FDocument.ExportToPDF sFileName
			#endif
		#else
			'Android, macOS, iOS, Web: the print dialog of the system saves the pages as a PDF ("Save as PDF")
			FDocument.Print
		#endif
	End Sub

	'Splits Text on spaces so it fits within WidthPixels, using Canvas' current Font.
	Private Sub WordWrapLines(ByRef Canvas As My.Sys.Drawing.Canvas, ByRef Text As WString, WidthPixels As Integer, Lines() As String, ByRef LineCount As Integer)
		LineCount = 0
		Dim As String Cur = ""
		Dim As String AllText = Text
		Dim As String Word
		Dim As Integer sp
		Dim As Integer StartPos = 1
		Do
			sp = InStr(StartPos, AllText, " ")
			If sp = 0 Then
				Word = Mid(AllText, StartPos)
			Else
				Word = Mid(AllText, StartPos, sp - StartPos)
			End If
			Dim As String Test
			If Cur = "" Then
				Test = Word
			Else
				Test = Cur & " " & Word
			End If
			If Canvas.TextWidth(Test) > WidthPixels AndAlso Cur <> "" Then
				If LineCount < UBound(Lines) Then Lines(LineCount) = Cur : LineCount += 1
				Cur = Word
			Else
				Cur = Test
			End If
			If sp = 0 Then Exit Do
			StartPos = sp + 1
		Loop
		If Cur <> "" AndAlso LineCount < UBound(Lines) Then Lines(LineCount) = Cur : LineCount += 1
		If LineCount = 0 Then LineCount = 1 : Lines(0) = ""
	End Sub
End Namespace

#ifdef __EXPORT_PROCS__
	Function ReportBandByIndex cdecl Alias "ReportBandByIndex" (rpt As Any Ptr, Index As Integer) As Any Ptr __EXPORT__
		If rpt = 0 Then Return 0
		Return QReport(rpt).Bands.Item(Index)
	End Function
	
	Sub RemoveReportBand Alias "RemoveReportBand" (Parent As My.Sys.Forms.Report Ptr, Band As My.Sys.Forms.ReportBand Ptr) Export
		Parent->Bands.Remove Band
	End Sub
	
	Function IsReportControl Alias "IsReportControl" (Cpnt As My.Sys.ComponentModel.Component Ptr) As Boolean Export
		Return *Cpnt Is My.Sys.Forms.ReportControl
	End Function
#endif
