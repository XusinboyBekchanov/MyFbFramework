'###############################################################################
'#  mff.bi                                                                     #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov                                                #
'###############################################################################
'#define __USE_GTK3__
#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__) OrElse defined(__FB_JS__) OrElse defined(__FB_ANDROID__)
	'Web and Android: no library, the program includes this file (the designer of VisualFBEditor creates the controls with it)
#elseif defined(__USE_COCOA__)
	'macOS (AppKit), this file itself: the library, with the host of AppKit libmffCocoa.a (mff/Cocoa/build-lib.sh).
	'A program which includes this file has __USE_APPLE__ (mff/SysUtils.bi) and gets the branch above
	#cmdline "-x ../libmff64_cocoa.dylib"
#elseif defined(__USE_WINAPI__) OrElse defined(__FB_WIN32__) AndAlso Not defined(__USE_GTK__)
	#ifdef __FB_64BIT__
		#cmdline "-x ../mff64.dll"
	#else
		#cmdline "-x ../mff32.dll"
	#endif
#elseif defined(__USE_GTK__) AndAlso defined(__FB_WIN32__)
	#ifdef __FB_64BIT__
		#ifdef __USE_GTK4__
			#cmdline "-x ../mff64_gtk4.dll"
		#elseif defined(__USE_GTK3__)
			#cmdline "-x ../mff64_gtk3.dll"
		#else
			#cmdline "-x ../mff64_gtk2.dll"
		#endif
	#else
		#ifdef __USE_GTK4__
			#cmdline "-x ../mff32_gtk4.dll"
		#elseif defined(__USE_GTK3__)
			#cmdline "-x ../mff32_gtk3.dll"
		#else
			#cmdline "-x ../mff32_gtk2.dll"
		#endif
	#endif
#else
	#ifdef __FB_64BIT__
		#ifdef __USE_GTK4__
			#cmdline "-x ../libmff64_gtk4.so"
		#elseif defined(__USE_GTK3__)
			#cmdline "-x ../libmff64_gtk3.so"
		#else
			#cmdline "-x ../libmff64_gtk2.so"
		#endif
	#else
		#ifdef __USE_GTK4__
			#cmdline "-x ../libmff32_gtk4.so"
		#elseif defined(__USE_GTK3__)
			#cmdline "-x ../libmff32_gtk3.so"
		#else
			#cmdline "-x ../libmff32_gtk2.so"
		#endif
	#endif
#endif

#define __EXPORT_PROCS__
#ifndef MEMCHECK
	#define MEMCHECK 0
#endif

#include once "Object.bi"
#include once "Form.bi"
#include once "Animate.bi"
#include once "Application.bi"
#include once "Bitmap.bi"
#include once "Brush.bi"
#include once "Button.bi"
#include once "Canvas.bi"
#include once "Chart.bi"
#include once "CheckBox.bi"
#include once "CheckedListBox.bi"
#include once "Classes.bi"
#include once "Clipboard.bi"
#include once "ColorPicker.bi"
#include once "ComboBoxEdit.bi"
#include once "ComboBoxEx.bi"
#include once "CommandButton.bi"
#include once "Component.bi"
#include once "ContainerControl.bi"
#include once "Control.bi"
#include once "Cursor.bi"
#include once "DateTimePicker.bi"
#include once "Dialogs.bi"
#include once "Font.bi"
#include once "Graphic.bi"
#include once "Graphics.bi"
#include once "Grid.bi"
#include once "GridData.bi"
#include once "GridDataEx.bi"
#include once "GroupBox.bi"
#include once "GUI.bi"
#include once "Header.bi"
#include once "HorizontalBox.bi"
#include once "HotKey.bi"
#include once "HTTP.bi"
#include once "HTTPServer.bi"
#include once "Icon.bi"
#include once "IconPanel.bi"
#include once "ImageBox.bi"
#include once "ImageList.bi"
#include once "IPAddress.bi"
#include once "IniFile.bi"
#include once "Label.bi"
#include once "LinkLabel.bi"
#include once "List.bi"
#include once "ListControl.bi"
#include once "ListView.bi"
#include once "Menus.bi"
#include once "MonthCalendar.bi"
#include once "NotifyIcon.bi"
#include once "NumericUpDown.bi"
#include once "Object.bi"
#include once "OpenFileControl.bi"
#include once "PagePanel.bi"
#include once "PageScroller.bi"
#include once "PageSetupDialog.bi"
#include once "Panel.bi"
#include once "Pen.bi"
#include once "Picture.bi"
#include once "PrintDialog.bi"
#include once "PrintDocument.bi"
#include once "PrintPreviewControl.bi"
#include once "PrintPreviewDialog.bi"
#include once "Printer.bi"
#include once "Progress.bi"
#include once "ProgressBar.bi"
#include once "QRCodegen.bi"
#include once "Barcode.bi"
#include once "QRCode.bi"
#include once "MarkdownRTF.bi"
#include once "Markdown.bi"
#include once "RadioButton.bi"
#include once "ReBar.bi"
#include once "Report.bi"
#include once "ReportDataBind.bi"
#include once "RichTextBox.bi"
#include once "Ruler.bi"
#include once "ScrollBarControl.bi"
#include once "ScrollControl.bi"
#include once "SearchBox.bi"
#include once "SelectBar.bi"
#include once "HScrollBar.bi"
#include once "VScrollBar.bi"
#include once "Splitter.bi"
#include once "StatusBar.bi"
#include once "StringList.bi"
#include once "SvgBox.bi"
#include once "SysUtils.bi"
#include once "TabControl.bi"
#include once "TextBox.bi"
#include once "TimerComponent.bi"
#include once "Toggle.bi"
#include once "ToolBar.bi"
#include once "ToolPalette.bi"
#include once "ToolTips.bi"
#include once "TrackBar.bi"
#include once "TreeListView.bi"
#include once "TreeView.bi"
#include once "UpDown.bi"
#include once "UserControl.bi"
#include once "VerticalBox.bi"
#if defined(__USE_WEBKITGTK__) Or Not defined(__USE_GTK__)
	#include once "WebBrowser.bi"
#endif
#ifdef __USE_WINAPI__
	'com.bi leaves out its functions which have the name of a function of the library (CreateObject)
	#define __FB_COM_IN_MFF__
	#include once "ComControl.bi"
	#include once "ComObjectEx.bi"
#endif
#include once "WStringList.bi"

Using My.Sys.Forms

#ifdef __USE_WINAPI__
	Private Function DllMain(hinstDLL As HINSTANCE, fdwReason As DWORD, lpvReserved As LPVOID) As Boolean
		Select Case fdwReason
		Case DLL_PROCESS_ATTACH
		Case DLL_PROCESS_DETACH
		Case DLL_THREAD_ATTACH
		Case DLL_THREAD_DETACH
		End Select
		Return True
	End Function
#endif

#ifdef __EXPORT_PROCS__
	Dim Shared Objects As List
	Dim Shared Ctrl As Control Ptr
	Function CreateControl Alias "CreateControl" (ByRef ClassName As String, ByRef sName As WString, ByRef Text As WString, lLeft As Integer, lTop As Integer, lWidth As Integer, lHeight As Integer, Parent As Control Ptr) As Control Ptr Export
		Ctrl = 0
		Select Case LCase(ClassName)
		Case "animate": Ctrl = _New( Animate)
		Case "button": Ctrl = _New( Button)
		Case "chart": Ctrl = _New( Chart)
		Case "checkbox": Ctrl = _New( CheckBox)
		Case "checkedlistbox": Ctrl = _New( CheckedListBox)
		Case "colorpicker": Ctrl = _New( ColorPicker)
		Case "comboboxedit": Ctrl = _New( ComboBoxEdit)
		Case "comboboxex": Ctrl = _New( ComboBoxEx)
		Case "commandbutton": Ctrl = _New( CommandButton)
		Case "qrcode": Ctrl = _New( QRCode)
		Case "markdown": Ctrl = _New( Markdown)
		Case "datetimepicker": Ctrl = _New( DateTimePicker)
		Case "form": Ctrl = _New( Form)
		Case "grid": Ctrl = _New( Grid)
		Case "griddata": Ctrl = _New( GridData)
		Case "griddataex": Ctrl = _New( GridDataEx)
		Case "groupbox": Ctrl = _New( GroupBox)
		Case "header": Ctrl = _New( Header)
		Case "horizontalbox": Ctrl = _New(HorizontalBox)
		Case "hotkey": Ctrl = _New( HotKey)
		Case "ipaddress": Ctrl = _New( IPAddress)
		Case "iconpanel": Ctrl = _New( IconPanel)
		Case "imagebox": Ctrl = _New( ImageBox)
		Case "label": Ctrl = _New( Label)
		Case "linklabel": Ctrl = _New( LinkLabel)
		Case "listcontrol": Ctrl = _New( ListControl)
		Case "listview": Ctrl = _New( ListView)
		Case "monthcalendar": Ctrl = _New( MonthCalendar)
		Case "numericupdown": Ctrl = _New(NumericUpDown)
		Case "openfilecontrol": Ctrl = _New( OpenFileControl)
		Case "pagepanel": Ctrl = _New( PagePanel)
		Case "pagescroller": Ctrl = _New( PageScroller)
		Case "panel": Ctrl = _New( Panel)
		Case "picture": Ctrl = _New( Picture)
		Case "printpreviewcontrol": Ctrl = _New(PrintPreviewControl)
		Case "progress": Ctrl = _New( Progress)
		Case "progressbar": Ctrl = _New( ProgressBar)
		Case "radiobutton": Ctrl = _New( RadioButton)
		Case "rebar": Ctrl = _New( ReBar)
		Case "richtextbox": Ctrl = _New( RichTextBox)
		Case "ruler": Ctrl = _New( Ruler)
		Case "tabcontrol": Ctrl = _New( TabControl)
		Case "tabpage": Ctrl = _New( TabPage)
		Case "scrollbarcontrol": Ctrl = _New( ScrollBarControl)
		Case "scrollcontrol": Ctrl = _New(ScrollControl)
		Case "searchbox": Ctrl = _New(SearchBox)
		Case "selectbar": Ctrl = _New( SelectBar)
		Case "hscrollbar": Ctrl = _New( HScrollBar)
		Case "vscrollbar": Ctrl = _New( VScrollBar)
		Case "splitter": Ctrl = _New( Splitter)
		Case "statusbar": Ctrl = _New( StatusBar)
		Case "svgbox": Ctrl = _New( SvgBox)
		Case "textbox": Ctrl = _New( TextBox)
		Case "toggle": Ctrl = _New( Toggle)
		Case "toolbar": Ctrl = _New( ToolBar)
		Case "toolpalette": Ctrl = _New( ToolPalette)
		Case "trackbar": Ctrl = _New( TrackBar)
		Case "treelistview": Ctrl = _New( TreeListView)
		Case "treeview": Ctrl = _New( TreeView)
		Case "updown": Ctrl = _New( UpDown)
		Case "usercontrol": Ctrl = _New( UserControl)
		Case "verticalbox": Ctrl = _New( VerticalBox)
		#if defined(__USE_WEBKITGTK__) Or Not defined(__USE_GTK__)
			Case "webbrowser": Ctrl = _New(WebBrowser)
		#endif
		#ifdef __USE_WINAPI__
			Case "comcontrol": Ctrl = _New(ComControl)
		#endif
		End Select
		If Ctrl Then
			Ctrl->Name = sName
			#ifndef WriteProperty_Off
				Ctrl->WriteProperty("Text", @Text)
			#endif
			Ctrl->SetBounds lLeft, lTop, lWidth, lHeight
			#ifndef WriteProperty_Off
				Ctrl->WriteProperty("Parent", Parent)
			#endif
			If Not Objects.Contains(Ctrl) Then Objects.Add Ctrl
		EndIf
		Return Ctrl
	End Function
	
	Dim Shared RptCtrl As ReportControl Ptr
	Function CreateReportControl Alias "CreateReportControl" (ByRef ClassName As String, ByRef sName As WString, ByRef Text As WString, lLeft As Integer, lTop As Integer, lWidth As Integer, lHeight As Integer, Parent As Any Ptr) As ReportControl Ptr Export
		RptCtrl = 0
		Select Case LCase(ClassName)
		Case "report": RptCtrl = _New(Report)
		Case "reportfield": RptCtrl = _New(ReportField)
		Case "reportimage": RptCtrl = _New(ReportImage)
		Case "reportlabel": RptCtrl = _New(ReportLabel)
		Case "reportline": RptCtrl = _New(ReportLine)
		Case "reportshape": RptCtrl = _New(ReportShape)
		End Select
		If RptCtrl Then
			RptCtrl->Name = sName
			#ifndef WriteProperty_Off
				RptCtrl->WriteProperty("Text", @Text)
			#endif
			RptCtrl->SetBounds lLeft, lTop, lWidth, lHeight
			If LCase(ClassName) <> "report" Then
				#ifndef WriteProperty_Off
					RptCtrl->WriteProperty("Parent", Parent)
				#endif
			End If
			If Not Objects.Contains(RptCtrl) Then Objects.Add RptCtrl
		EndIf
		Return RptCtrl
	End Function
	
	Dim Shared CreatedCpnt As Component Ptr
	Function CreateComponent Alias "CreateComponent" (ByRef ClassName As String, ByRef sName As WString, lLeft As Integer, lTop As Integer, Parent As Control Ptr) As Component Ptr Export
		CreatedCpnt = 0
		Select Case LCase(ClassName)
		Case "httpconnection": CreatedCpnt = _New(HTTPConnection)
		Case "httpserver": CreatedCpnt = _New(HTTPServer)
		Case "imagelist": CreatedCpnt = _New( ImageList)
		Case "timercomponent": CreatedCpnt = _New( TimerComponent)
		Case "tooltips": CreatedCpnt = _New( ToolTips)
		Case "mainmenu": CreatedCpnt = _New( MainMenu)
		Case "notifyicon": CreatedCpnt = _New(NotifyIcon)
		Case "popupmenu": CreatedCpnt = _New( PopupMenu)
		Case "colordialog": CreatedCpnt = _New( ColorDialog)
		Case "folderbrowserdialog": CreatedCpnt = _New( FolderBrowserDialog)
		Case "fontdialog": CreatedCpnt = _New( FontDialog)
		Case "openfiledialog": CreatedCpnt = _New( OpenFileDialog)
		Case "savefiledialog": CreatedCpnt = _New( SaveFileDialog)
		Case "pagesetupdialog": CreatedCpnt = _New( PageSetupDialog)
		Case "printdialog": CreatedCpnt = _New( PrintDialog)
		Case "printdocument": CreatedCpnt = _New(PrintDocument)
		Case "printpreviewdialog": CreatedCpnt = _New( PrintPreviewDialog)
		Case "printer": CreatedCpnt = _New( Printer)
		Case "report": CreatedCpnt = _New(Report)
		#ifdef __USE_WINAPI__
			Case "comobjectex": CreatedCpnt = _New(ComObjectEx)
		#endif
		Case Else
			CreatedCpnt = CreateControl(ClassName, sName, sName, lLeft, lTop, 10, 10, Parent)
			If CreatedCpnt = 0 Then
				CreatedCpnt = CreateReportControl(ClassName, sName, sName, lLeft, lTop, 10, 10, 0)
			End If
		End Select
		If CreatedCpnt Then
			CreatedCpnt->Name = sName
			CreatedCpnt->Left = lLeft
			CreatedCpnt->Top = lTop
			If LCase(ClassName) <> "report" Then
				#ifndef WriteProperty_Off
					CreatedCpnt->WriteProperty("Parent", Parent)
				#endif
			End If
			If Not Objects.Contains(CreatedCpnt) Then Objects.Add CreatedCpnt
		EndIf
		Return CreatedCpnt
	End Function
	
	Dim Shared Obj As My.Sys.Object Ptr
	Function CreateObject Alias "CreateObject"(ByRef ClassName As String) As Object Ptr Export
		Obj = 0
		Select Case LCase(ClassName)
		Case "bitmaptype": Obj = _New( My.Sys.Drawing.BitmapType)
		Case "menuitem": Obj = _New( MenuItem)
		Case "statuspanel": Obj = _New( StatusPanel)
		Case "toolbutton": Obj = _New( ToolButton)
		Case "reportband": Obj = _New(ReportBand)
		Case Else: Obj = CreateComponent(ClassName, "", 0, 0, 0)
		End Select
		If Obj Then
			If Not Objects.Contains(Obj) Then Objects.Add Obj
		End If
		Return Obj
	End Function
	
	Dim Shared bNotRemoveObject As Boolean
	Function DeleteComponent Alias "DeleteComponent"(Ctrl As Any Ptr) As Boolean Export
		If Ctrl = 0 Then Return False
		Select Case LCase(Cast(Component Ptr, Ctrl)->ClassName)
		Case "animate": _Delete( Cast(Animate Ptr, Ctrl))
		Case "button": _Delete( Cast(Button Ptr, Ctrl))
		Case "chart": _Delete( Cast(Chart Ptr, Ctrl))
		Case "checkbox" :_Delete( Cast(CheckBox Ptr, Ctrl))
		Case "checkedlistbox": _Delete( Cast(CheckedListBox Ptr, Ctrl))
		Case "colordialog": _Delete( Cast(ColorDialog Ptr, Ctrl))
		Case "colorpicker": _Delete( Cast(ColorPicker Ptr, Ctrl))
		Case "comboboxedit": _Delete( Cast(ComboBoxEdit Ptr, Ctrl))
		Case "comboboxex": _Delete( Cast(ComboBoxEx Ptr, Ctrl))
		Case "commandbutton": _Delete( Cast(CommandButton Ptr, Ctrl))
		Case "qrcode": _Delete( Cast(QRCode Ptr, Ctrl))
		Case "markdown": _Delete( Cast(Markdown Ptr, Ctrl))
		Case "datetimepicker": _Delete( Cast(DateTimePicker Ptr, Ctrl))
		Case "folderbrowserdialog": _Delete( Cast(FolderBrowserDialog Ptr, Ctrl))
		Case "fontdialog": _Delete( Cast(FontDialog Ptr, Ctrl))
		Case "form": _Delete( Cast(Form Ptr, Ctrl))
		Case "grid": _Delete( Cast(Grid Ptr, Ctrl))
		Case "griddata": _Delete( Cast(GridData Ptr, Ctrl))
		Case "griddataex": _Delete( Cast(GridDataEx Ptr, Ctrl))
		Case "groupbox": _Delete( Cast(GroupBox Ptr, Ctrl))
		Case "header": _Delete( Cast(Header Ptr, Ctrl))
		Case "horizontalbox": _Delete(Cast(HorizontalBox Ptr, Ctrl))
		Case "hotkey": _Delete( Cast(HotKey Ptr, Ctrl))
		Case "hscrollbar": _Delete( Cast(HScrollBar Ptr, Ctrl))
		Case "httpconnection": _Delete(Cast(HTTPConnection Ptr, Ctrl))
		Case "httpserver": _Delete(Cast(HTTPServer Ptr, Ctrl))
		Case "iconpanel": _Delete( Cast(IconPanel Ptr, Ctrl))
		Case "imagebox": _Delete( Cast(ImageBox Ptr, Ctrl))
		Case "imagelist": _Delete( Cast(ImageList Ptr, Ctrl))
		Case "ipaddress": _Delete( Cast(IPAddress Ptr, Ctrl))
		Case "label": _Delete( Cast(Label Ptr, Ctrl))
		Case "linklabel": _Delete( Cast(LinkLabel Ptr, Ctrl))
		Case "listcontrol": _Delete( Cast(ListControl Ptr, Ctrl))
		Case "listview": _Delete( Cast(ListView Ptr, Ctrl))
		Case "mainmenu": _Delete( Cast(MainMenu Ptr, Ctrl))
		Case "monthcalendar": _Delete( Cast(MonthCalendar Ptr, Ctrl))
		Case "notifyicon": _Delete( Cast(NotifyIcon Ptr, Ctrl))
		Case "numericupdown": _Delete( Cast(NumericUpDown Ptr, Ctrl))
		Case "openfilecontrol": _Delete( Cast(OpenFileControl Ptr, Ctrl))
		Case "openfiledialog": _Delete( Cast(OpenFileDialog Ptr, Ctrl))
		Case "pagepanel": _Delete( Cast(PagePanel Ptr, Ctrl))
		Case "pagescroller": _Delete( Cast(PageScroller Ptr, Ctrl))
		Case "pagesetupdialog": _Delete( Cast(PageSetupDialog Ptr, Ctrl))
		Case "panel": _Delete( Cast(Panel Ptr, Ctrl))
		Case "picture": _Delete( Cast(Picture Ptr, Ctrl))
		Case "popupmenu": _Delete( Cast(PopupMenu Ptr, Ctrl))
		Case "printdialog": _Delete( Cast(PrintDialog Ptr, Ctrl))
		Case "printdocument": _Delete( Cast(PrintDocument Ptr, Ctrl))
		Case "printer": _Delete( Cast(Printer Ptr, Ctrl))
		Case "printpreviewcontrol": _Delete( Cast(PrintPreviewControl Ptr, Ctrl))
		Case "printpreviewdialog": _Delete( Cast(PrintPreviewDialog Ptr, Ctrl))
		Case "progress": _Delete( Cast(Progress Ptr, Ctrl))
		Case "progressbar": _Delete( Cast(ProgressBar Ptr, Ctrl))
		Case "radiobutton": _Delete( Cast(RadioButton Ptr, Ctrl))
		Case "rebar": _Delete( Cast(ReBar Ptr, Ctrl))
		Case "report": _Delete( Cast(Report Ptr, Ctrl))
		Case "reportband": _Delete( Cast(ReportBand Ptr, Ctrl))
		Case "reportfield": _Delete( Cast(ReportField Ptr, Ctrl))
		Case "reportimage": _Delete( Cast(ReportImage Ptr, Ctrl))
		Case "reportlabel": _Delete( Cast(ReportLabel Ptr, Ctrl))
		Case "reportline": _Delete( Cast(ReportLine Ptr, Ctrl))
		Case "reportrecordset": _Delete( Cast(ReportRecordSet Ptr, Ctrl))
		Case "reportshape": _Delete( Cast(ReportShape Ptr, Ctrl))
		Case "richtextbox": _Delete( Cast(RichTextBox Ptr, Ctrl))
		Case "ruler": _Delete( Cast(Ruler Ptr, Ctrl))
		Case "savefiledialog": _Delete( Cast(SaveFileDialog Ptr, Ctrl))
		Case "scrollbarcontrol": _Delete( Cast(ScrollBarControl Ptr, Ctrl))
		Case "scrollcontrol": _Delete( Cast(ScrollControl Ptr, Ctrl))
		Case "searchbox": _Delete( Cast(SearchBox Ptr, Ctrl))
		Case "selectbar": _Delete( Cast(SelectBar Ptr, Ctrl))
		Case "splitter": _Delete( Cast(Splitter Ptr, Ctrl))
		Case "statusbar": _Delete( Cast(StatusBar Ptr, Ctrl))
		Case "svgbox": _Delete( Cast(SvgBox Ptr, Ctrl))
		Case "tabcontrol": _Delete( Cast(TabControl Ptr, Ctrl))
		Case "tabpage": _Delete( Cast(TabPage Ptr, Ctrl))
		Case "textbox": _Delete( Cast(TextBox Ptr, Ctrl))
		Case "timercomponent": _Delete( Cast(TimerComponent Ptr, Ctrl))
		Case "toggle": _Delete( Cast(Toggle Ptr, Ctrl))
		Case "toolbar": _Delete( Cast(ToolBar Ptr, Ctrl))
		Case "toolpalette": _Delete( Cast(ToolPalette Ptr, Ctrl))
		Case "tooltips": _Delete( Cast(ToolTips Ptr, Ctrl))
		Case "trackbar": _Delete( Cast(TrackBar Ptr, Ctrl))
		Case "treelistview": _Delete( Cast(TreeListView Ptr, Ctrl))
		Case "treeview": _Delete( Cast(TreeView Ptr, Ctrl))
		Case "updown": _Delete( Cast(UpDown Ptr, Ctrl))
		Case "usercontrol": _Delete( Cast(UserControl Ptr, Ctrl))
		Case "verticalbox": _Delete( Cast(VerticalBox Ptr, Ctrl))
		Case "vscrollbar": _Delete( Cast(VScrollBar Ptr, Ctrl))
		#if defined(__USE_WEBKITGTK__) Or Not defined(__USE_GTK__)
			Case "webbrowser": _Delete( Cast(WebBrowser Ptr, Ctrl))
		#endif
		#ifdef __USE_WINAPI__
			Case "comcontrol": _Delete( Cast(ComControl Ptr, Ctrl))
			Case "comobjectex": _Delete( Cast(ComObjectEx Ptr, Ctrl))
		#endif
		Case Else: Return False
		End Select
		If bNotRemoveObject = False Then 
			If Objects.Contains(Ctrl) Then
				Objects.Remove Objects.IndexOf(Ctrl)
			End If
		End If
		Return True
	End Function
	
	Function ObjectDelete Alias "ObjectDelete"(Obj As Any Ptr) As Boolean Export
		If Obj = 0 Then Return False
 		Select Case LCase(Cast(My.Sys.Object Ptr, Obj)->ClassName)
		Case "bitmaptype": _Delete( Cast(My.Sys.Drawing.BitmapType Ptr, Obj))
		Case "menuitem": _Delete( Cast(MenuItem Ptr, Obj))
		Case "statuspanel": _Delete( Cast(StatusPanel Ptr, Obj))
		Case "toolbutton": _Delete( Cast(ToolButton Ptr, Obj))
		Case Else: Return DeleteComponent(Obj)
		End Select
		If bNotRemoveObject = False Then
			If Objects.Contains(Obj) Then
				Objects.Remove Objects.IndexOf(Obj)
			End If
		End If
		Return True
	End Function
	
	Function DeleteAllObjects Alias "DeleteAllObjects"() As Boolean Export
		bNotRemoveObject = True
		For i As Integer = 0 To Objects.Count - 1
			ObjectDelete(Objects.Item(i))
		Next
		Objects.Clear
		bNotRemoveObject = False
		Return True
	End Function
	
	#ifndef ShowPropertyPage_Off
		Function ShowPropertyPage Alias "ShowPropertyPage"(Ctrl As Any Ptr) As Boolean Export
			If Objects.Contains(Ctrl) Then
				CreatedCpnt = Objects.Item(Objects.IndexOf(Ctrl))
			Else
				Return False
			End If
			If CreatedCpnt = 0 Then Return False
			Select Case LCase(CreatedCpnt->ClassName)
			Case "imagelist":
			End Select
			Return True
		End Function
	#endif
#endif

'#IfNDef __USE_MAKE__
'	#Include Once "mff.bas"
'#EndIf
