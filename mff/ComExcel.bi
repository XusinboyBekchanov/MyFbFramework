'##################################################################################
'#  ComExcel.bi - VB6 style Excel automation wrappers for MyFBFramework (Windows) #
'#  This file is part of MyFBFramework                                            #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                       #
'#  Built entirely on ComVB6.bi / com.bi (IDispatch late binding). No Excel type  #
'#  library import, no early-bound vtable: Office only has to be installed at     #
'#  runtime, and the wrappers can be extended by copying one property pair.       #
'#                                                                                #
'#  VB6 / VBA code                     FreeBASIC with this header                 #
'#  ----------------------------------------------------------------------------- #
'#  Set xl = CreateObject(...)         Dim xl As ExcelApplication = _             #
'#                                        CreateExcelApplication()                #
'#  xl.Visible = True                  xl.Visible = True                          #
'#  Set wb = xl.Workbooks.Add          Dim wb As ExcelWorkbook = xl.Workbooks.Add #
'#  Set ws = wb.Sheets(1)              Dim ws As ExcelWorksheet = wb.Sheets(1)    #
'#  ws.Range("A1").Value = "name"      ws.Range("A1").Value = "name"              #
'#  n = ws.Range("B6").Value           Dim n As Double = ws.Range("B6").Value     #
'#  ws.Range("A1").Font.Bold = True    ws.Range("A1").Font.Bold = True            #
'#  wb.SaveAs path, 51                 wb.SaveAs path, 51  (no parentheses)       #
'#  wb.SaveAs Filename:=f, _          wb.SaveAsNamed f, 51 (or by position)       #
'#      FileFormat:=51                                                            #
'#  wb.Close False : xl.Quit           wb.Close False : xl.Quit                   #
'#  With ws.Range("A1") ... End With  With ws.Range("A1") ... End With            #
'#  arr = rng.Value                   rng.ReadArray(arr())                        #
'#  rng.Cells(1, 2).Value = "x"       rng.Cells(1, 2).Value = "x"                 #
'#  For Each ws In wb.Sheets          wb.Sheets.GetIterator() (MoveNext / Value)  #
'#                                                                                #
'#  Every wrapper owns one IDispatch reference (ComVB6Decl/Impl); collections     #
'#  get Count / Item(i) / GetIterator from ComVB6CollectionDecl/Impl.             #
'#  Chain expressions such as ws.Range("A1").Font.Bold = True are safe: the       #
'#  temporary wrappers release their own references after the property write.     #
'##################################################################################
#ifndef __MFF_COMEXCEL_BI__
#define __MFF_COMEXCEL_BI__

#include once "mff/ComVB6.bi"

' ==================== Excel.Font ====================
Type ExcelFont
	ComVB6Decl(ExcelFont)
	Declare Property Bold() As ComVal
	Declare Property Bold(ByVal v As ComVal)
End Type
ComVB6Impl(ExcelFont)
Private Property ExcelFont.Bold() As ComVal
	Return ComVB6Get(disp, "Bold")
End Property
Private Property ExcelFont.Bold(ByVal v As ComVal)
	ComVB6Put(disp, "Bold", Cast(ComArg, v))
End Property

' ==================== Excel.Interior ====================
Type ExcelInterior
	ComVB6Decl(ExcelInterior)
	Declare Property Color() As ComVal
	Declare Property Color(ByVal v As ComVal)
End Type
ComVB6Impl(ExcelInterior)
Private Property ExcelInterior.Color() As ComVal
	Return ComVB6Get(disp, "Color")
End Property
Private Property ExcelInterior.Color(ByVal v As ComVal)
	ComVB6Put(disp, "Color", Cast(ComArg, v))
End Property

' ==================== Excel.Range ====================
Type ExcelRange
	ComVB6Decl(ExcelRange)
	Declare Property Value() As ComVal
	Declare Property Value(ByVal v As ComVal)
	Declare Property Formula() As ComVal
	Declare Property Formula(ByVal v As ComVal)
	Declare Property NumberFormat() As ComVal
	Declare Property NumberFormat(ByVal v As ComVal)
	Declare Property ColumnWidth() As ComVal
	Declare Property ColumnWidth(ByVal v As ComVal)
	Declare Property Font() As ExcelFont
	Declare Property Interior() As ExcelInterior
	Declare Function Cells(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As ExcelRange
	Declare Function ReadArray(arr() As ComVal) As Boolean
	Declare Sub WriteArray(arr() As ComVal)
End Type
ComVB6Impl(ExcelRange)
Private Property ExcelRange.Value() As ComVal
	Return ComVB6Get(disp, "Value")
End Property
Private Property ExcelRange.Value(ByVal v As ComVal)
	ComVB6Put(disp, "Value", Cast(ComArg, v))
End Property
Private Property ExcelRange.Formula() As ComVal
	Return ComVB6Get(disp, "Formula")
End Property
Private Property ExcelRange.Formula(ByVal v As ComVal)
	ComVB6Put(disp, "Formula", Cast(ComArg, v))
End Property
Private Property ExcelRange.NumberFormat() As ComVal
	Return ComVB6Get(disp, "NumberFormat")
End Property
Private Property ExcelRange.NumberFormat(ByVal v As ComVal)
	ComVB6Put(disp, "NumberFormat", Cast(ComArg, v))
End Property
Private Property ExcelRange.ColumnWidth() As ComVal
	Return ComVB6Get(disp, "ColumnWidth")
End Property
Private Property ExcelRange.ColumnWidth(ByVal v As ComVal)
	ComVB6Put(disp, "ColumnWidth", Cast(ComArg, v))
End Property
Private Property ExcelRange.Font() As ExcelFont
	Return ExcelFont(ComVB6Child(disp, "Font"))
End Property
Private Property ExcelRange.Interior() As ExcelInterior
	Return ExcelInterior(ComVB6Child(disp, "Interior"))
End Property
Private Function ExcelRange.Cells(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As ExcelRange
	Return ExcelRange(ComVB6Child(disp, "Cells", rowIdx, colIdx))
End Function
Private Function ExcelRange.ReadArray(arr() As ComVal) As Boolean
	Return ComVB6GetArr2D(disp, "Value", arr())
End Function
Private Sub ExcelRange.WriteArray(arr() As ComVal)
	ComVB6PutArr(disp, "Value", arr())
End Sub

' ==================== Excel.ListObject / ListObjects ====================
' Also used by Word charts: ChartData.Workbook exposes its data grid as an
' Excel worksheet whose "Table1" ListObject must be resized before filling.
Type ExcelListObject
	ComVB6Decl(ExcelListObject)
	Declare Sub Resize(ByRef rng As ExcelRange)
End Type
ComVB6Impl(ExcelListObject)
Private Sub ExcelListObject.Resize(ByRef rng As ExcelRange)
	Dim objArg As ComArg = ComArg(rng.Handle)
	ComVB6Call(disp, "Resize", objArg)
End Sub

Type ExcelListObjects
	ComVB6Decl(ExcelListObjects)
	ComVB6CollectionDecl(ExcelListObject)
End Type
ComVB6Impl(ExcelListObjects)
ComVB6CollectionImpl(ExcelListObjects, ExcelListObject)

' ==================== Excel.ChartTitle ====================
Type ExcelChartTitle
	ComVB6Decl(ExcelChartTitle)
	Declare Property Text() As ComVal
	Declare Property Text(ByVal v As ComVal)
End Type
ComVB6Impl(ExcelChartTitle)
Private Property ExcelChartTitle.Text() As ComVal
	Return ComVB6Get(disp, "Text")
End Property
Private Property ExcelChartTitle.Text(ByVal v As ComVal)
	ComVB6Put(disp, "Text", Cast(ComArg, v))
End Property

' ==================== Excel.Chart ====================
Type ExcelChart
	ComVB6Decl(ExcelChart)
	Declare Property ChartType() As ComVal
	Declare Property ChartType(ByVal v As ComVal)
	Declare Property HasTitle() As ComVal
	Declare Property HasTitle(ByVal v As ComVal)
	Declare Property ChartTitle() As ExcelChartTitle
	Declare Sub SetSourceData(ByRef src As ExcelRange)
End Type
ComVB6Impl(ExcelChart)
Private Property ExcelChart.ChartType() As ComVal
	Return ComVB6Get(disp, "ChartType")
End Property
Private Property ExcelChart.ChartType(ByVal v As ComVal)
	ComVB6Put(disp, "ChartType", Cast(ComArg, v))
End Property
Private Property ExcelChart.HasTitle() As ComVal
	Return ComVB6Get(disp, "HasTitle")
End Property
Private Property ExcelChart.HasTitle(ByVal v As ComVal)
	ComVB6Put(disp, "HasTitle", Cast(ComArg, v))
End Property
Private Property ExcelChart.ChartTitle() As ExcelChartTitle
	Return ExcelChartTitle(ComVB6Child(disp, "ChartTitle"))
End Property
Private Sub ExcelChart.SetSourceData(ByRef src As ExcelRange)
	Dim objArg As ComArg = ComArg(src.Handle)
	ComVB6Call(disp, "SetSourceData", objArg)
End Sub

' ==================== Excel.ChartObject ====================
Type ExcelChartObject
	ComVB6Decl(ExcelChartObject)
	Declare Property Chart() As ExcelChart
End Type
ComVB6Impl(ExcelChartObject)
Private Property ExcelChartObject.Chart() As ExcelChart
	Return ExcelChart(ComVB6Child(disp, "Chart"))
End Property

' ==================== Excel.ChartObjects ====================
Type ExcelChartObjects
	ComVB6Decl(ExcelChartObjects)
	ComVB6CollectionDecl(ExcelChartObject)
	Declare Function Add(ByVal leftPos As ComArg, ByVal topPos As ComArg, ByVal wid As ComArg, ByVal hei As ComArg) As ExcelChartObject
End Type
ComVB6Impl(ExcelChartObjects)
ComVB6CollectionImpl(ExcelChartObjects, ExcelChartObject)
Private Function ExcelChartObjects.Add(ByVal leftPos As ComArg, ByVal topPos As ComArg, ByVal wid As ComArg, ByVal hei As ComArg) As ExcelChartObject
	Return ExcelChartObject(ComVB6CallObj(disp, "Add", leftPos, topPos, wid, hei))
End Function

' ==================== Excel.Worksheet ====================
Type ExcelWorksheet
	ComVB6Decl(ExcelWorksheet)
	Declare Property Name() As ComVal
	Declare Property Name(ByVal v As ComVal)
	Declare Property Range(ByRef addr As String) As ExcelRange
	Declare Property ChartObjects() As ExcelChartObjects
	Declare Property ListObjects() As ExcelListObjects
	Declare Property Cells() As ExcelRange
End Type
ComVB6Impl(ExcelWorksheet)
Private Property ExcelWorksheet.Name() As ComVal
	Return ComVB6Get(disp, "Name")
End Property
Private Property ExcelWorksheet.Name(ByVal v As ComVal)
	ComVB6Put(disp, "Name", Cast(ComArg, v))
End Property
Private Property ExcelWorksheet.Range(ByRef addr As String) As ExcelRange
	Return ExcelRange(ComVB6Child(disp, "Range", addr))
End Property
Private Property ExcelWorksheet.ChartObjects() As ExcelChartObjects
	Return ExcelChartObjects(ComVB6Child(disp, "ChartObjects"))
End Property
Private Property ExcelWorksheet.ListObjects() As ExcelListObjects
	Return ExcelListObjects(ComVB6Child(disp, "ListObjects"))
End Property
Private Property ExcelWorksheet.Cells() As ExcelRange
	Return ExcelRange(ComVB6Child(disp, "Cells"))
End Property

' ==================== Excel.Sheets ====================
Type ExcelSheets
	ComVB6Decl(ExcelSheets)
	ComVB6CollectionDecl(ExcelWorksheet)
	Declare Function Add() As ExcelWorksheet
End Type
ComVB6Impl(ExcelSheets)
ComVB6CollectionImpl(ExcelSheets, ExcelWorksheet)
Private Function ExcelSheets.Add() As ExcelWorksheet
	Return ExcelWorksheet(ComVB6CallObj0(disp, "Add"))
End Function

' ==================== Excel.Workbook ====================
Type ExcelWorkbook
	ComVB6Decl(ExcelWorkbook)
	Declare Property Sheets() As ExcelSheets
	Declare Property Sheets(ByVal idx As ComArg) As ExcelWorksheet
	Declare Sub SaveAs(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	Declare Sub SaveAsNamed(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	Declare Sub Save()
	Declare Sub Close(ByVal saveChanges As ComArg)
End Type
ComVB6Impl(ExcelWorkbook)
Private Property ExcelWorkbook.Sheets() As ExcelSheets
	Return ExcelSheets(ComVB6Child(disp, "Sheets"))
End Property
Private Property ExcelWorkbook.Sheets(ByVal idx As ComArg) As ExcelWorksheet
	Return ExcelWorksheet(ComVB6Child(disp, "Sheets", idx))
End Property
Private Sub ExcelWorkbook.SaveAs(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	ComVB6Call(disp, "SaveAs", fileName, fileFormat)
End Sub
' VBA: wb.SaveAs Filename:="x.xlsx", FileFormat:=51
' Named arguments are tried first; servers that reject them fall back to the
' positional form, so this stays as reliable as SaveAs().
Private Sub ExcelWorkbook.SaveAsNamed(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	Dim nameArgs(1 To 2) As ComNA
	nameArgs(1) = Named("Filename", fileName)
	nameArgs(2) = Named("FileFormat", fileFormat)
	Dim savedRes As ComVal = ComVB6CallNamed(disp, "SaveAs", nameArgs())
	If ComLastHResult() <> 0 Then ComVB6Call(disp, "SaveAs", fileName, fileFormat)
End Sub
Private Sub ExcelWorkbook.Save()
	Dim unused As ComVal = ComVB6Call0(disp, "Save")
End Sub
Private Sub ExcelWorkbook.Close(ByVal saveChanges As ComArg)
	ComVB6Call(disp, "Close", saveChanges)
End Sub

' ==================== Excel.Workbooks ====================
Type ExcelWorkbooks
	ComVB6Decl(ExcelWorkbooks)
	ComVB6CollectionDecl(ExcelWorkbook)
	Declare Function Add() As ExcelWorkbook
	Declare Function Open(ByVal fileName As ComArg) As ExcelWorkbook
End Type
ComVB6Impl(ExcelWorkbooks)
ComVB6CollectionImpl(ExcelWorkbooks, ExcelWorkbook)
Private Function ExcelWorkbooks.Add() As ExcelWorkbook
	Return ExcelWorkbook(ComVB6CallObj0(disp, "Add"))
End Function
Private Function ExcelWorkbooks.Open(ByVal fileName As ComArg) As ExcelWorkbook
	Return ExcelWorkbook(ComVB6CallObj(disp, "Open", fileName))
End Function

' ==================== Excel.Application ====================
Type ExcelApplication
	ComVB6Decl(ExcelApplication)
	Declare Property Visible() As ComVal
	Declare Property Visible(ByVal v As ComVal)
	Declare Property DisplayAlerts() As ComVal
	Declare Property DisplayAlerts(ByVal v As ComVal)
	Declare Property Workbooks() As ExcelWorkbooks
	Declare Sub Quit()
End Type
ComVB6Impl(ExcelApplication)
Private Property ExcelApplication.Visible() As ComVal
	Return ComVB6Get(disp, "Visible")
End Property
Private Property ExcelApplication.Visible(ByVal v As ComVal)
	ComVB6Put(disp, "Visible", Cast(ComArg, v))
End Property
Private Property ExcelApplication.DisplayAlerts() As ComVal
	Return ComVB6Get(disp, "DisplayAlerts")
End Property
Private Property ExcelApplication.DisplayAlerts(ByVal v As ComVal)
	ComVB6Put(disp, "DisplayAlerts", Cast(ComArg, v))
End Property
Private Property ExcelApplication.Workbooks() As ExcelWorkbooks
	Return ExcelWorkbooks(ComVB6Child(disp, "Workbooks"))
End Property
Private Sub ExcelApplication.Quit()
	Dim unused As ComVal = ComVB6Call0(disp, "Quit")
End Sub

' VB6 CreateObject("Excel.Application") equivalent.
Private Function CreateExcelApplication(ByRef progid As String = "Excel.Application") As ExcelApplication
	Return ExcelApplication(ComVB6Create(progid))
End Function

#endif
