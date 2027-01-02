'##################################################################################
'#  ComExcel.bi - VB6 style Excel automation wrappers for MyFBFramework (Windows) #
'#  This file is part of MyFBFramework                                            #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                       #
'#  Built entirely on ComLate.bi / com.bi (IDispatch late binding). No Excel type #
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
'#  Every wrapper owns one IDispatch reference (ComLateDecl/Impl); collections    #
'#  get Count / Item(i) / GetIterator from ComLateCollectionDecl/Impl.            #
'#  Chain expressions such as ws.Range("A1").Font.Bold = True are safe: the       #
'#  temporary wrappers release their own references after the property write.     #
'##################################################################################
#ifndef __MFF_COMEXCEL_BI__
#define __MFF_COMEXCEL_BI__

#include once "mff/ComLate.bi"

' ==================== Excel.Font ====================
Type ExcelFont
	ComLateDecl(ExcelFont)
	Declare Property Bold() As ComVal
	Declare Property Bold(ByVal v As ComVal)
End Type
ComLateImpl(ExcelFont)
Private Property ExcelFont.Bold() As ComVal
	Return ComLateGet(disp, "Bold")
End Property
Private Property ExcelFont.Bold(ByVal v As ComVal)
	ComLatePut(disp, "Bold", Cast(ComArg, v))
End Property

' ==================== Excel.Interior ====================
Type ExcelInterior
	ComLateDecl(ExcelInterior)
	Declare Property Color() As ComVal
	Declare Property Color(ByVal v As ComVal)
End Type
ComLateImpl(ExcelInterior)
Private Property ExcelInterior.Color() As ComVal
	Return ComLateGet(disp, "Color")
End Property
Private Property ExcelInterior.Color(ByVal v As ComVal)
	ComLatePut(disp, "Color", Cast(ComArg, v))
End Property

' ==================== Excel.Range ====================
Type ExcelRange
	ComLateDecl(ExcelRange)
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
ComLateImpl(ExcelRange)
Private Property ExcelRange.Value() As ComVal
	Return ComLateGet(disp, "Value")
End Property
Private Property ExcelRange.Value(ByVal v As ComVal)
	ComLatePut(disp, "Value", Cast(ComArg, v))
End Property
Private Property ExcelRange.Formula() As ComVal
	Return ComLateGet(disp, "Formula")
End Property
Private Property ExcelRange.Formula(ByVal v As ComVal)
	ComLatePut(disp, "Formula", Cast(ComArg, v))
End Property
Private Property ExcelRange.NumberFormat() As ComVal
	Return ComLateGet(disp, "NumberFormat")
End Property
Private Property ExcelRange.NumberFormat(ByVal v As ComVal)
	ComLatePut(disp, "NumberFormat", Cast(ComArg, v))
End Property
Private Property ExcelRange.ColumnWidth() As ComVal
	Return ComLateGet(disp, "ColumnWidth")
End Property
Private Property ExcelRange.ColumnWidth(ByVal v As ComVal)
	ComLatePut(disp, "ColumnWidth", Cast(ComArg, v))
End Property
Private Property ExcelRange.Font() As ExcelFont
	Return ExcelFont(ComLateChild(disp, "Font"))
End Property
Private Property ExcelRange.Interior() As ExcelInterior
	Return ExcelInterior(ComLateChild(disp, "Interior"))
End Property
Private Function ExcelRange.Cells(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As ExcelRange
	Return ExcelRange(ComLateChild(disp, "Cells", rowIdx, colIdx))
End Function
Private Function ExcelRange.ReadArray(arr() As ComVal) As Boolean
	Return ComLateGetArr2D(disp, "Value", arr())
End Function
Private Sub ExcelRange.WriteArray(arr() As ComVal)
	ComLatePutArr(disp, "Value", arr())
End Sub

' ==================== Excel.ListObject / ListObjects ====================
' Also used by Word charts: ChartData.Workbook exposes its data grid as an
' Excel worksheet whose "Table1" ListObject must be resized before filling.
Type ExcelListObject
	ComLateDecl(ExcelListObject)
	Declare Sub Resize(ByRef rng As ExcelRange)
End Type
ComLateImpl(ExcelListObject)
Private Sub ExcelListObject.Resize(ByRef rng As ExcelRange)
	Dim objArg As ComArg = ComArg(rng.Handle)
	ComLateCall(disp, "Resize", objArg)
End Sub

Type ExcelListObjects
	ComLateDecl(ExcelListObjects)
	ComLateCollectionDecl(ExcelListObject)
End Type
ComLateImpl(ExcelListObjects)
ComLateCollectionImpl(ExcelListObjects, ExcelListObject)

' ==================== Excel.ChartTitle ====================
Type ExcelChartTitle
	ComLateDecl(ExcelChartTitle)
	Declare Property Text() As ComVal
	Declare Property Text(ByVal v As ComVal)
End Type
ComLateImpl(ExcelChartTitle)
Private Property ExcelChartTitle.Text() As ComVal
	Return ComLateGet(disp, "Text")
End Property
Private Property ExcelChartTitle.Text(ByVal v As ComVal)
	ComLatePut(disp, "Text", Cast(ComArg, v))
End Property

' ==================== Excel.Chart ====================
Type ExcelChart
	ComLateDecl(ExcelChart)
	Declare Property ChartType() As ComVal
	Declare Property ChartType(ByVal v As ComVal)
	Declare Property HasTitle() As ComVal
	Declare Property HasTitle(ByVal v As ComVal)
	Declare Property ChartTitle() As ExcelChartTitle
	Declare Sub SetSourceData(ByRef src As ExcelRange)
End Type
ComLateImpl(ExcelChart)
Private Property ExcelChart.ChartType() As ComVal
	Return ComLateGet(disp, "ChartType")
End Property
Private Property ExcelChart.ChartType(ByVal v As ComVal)
	ComLatePut(disp, "ChartType", Cast(ComArg, v))
End Property
Private Property ExcelChart.HasTitle() As ComVal
	Return ComLateGet(disp, "HasTitle")
End Property
Private Property ExcelChart.HasTitle(ByVal v As ComVal)
	ComLatePut(disp, "HasTitle", Cast(ComArg, v))
End Property
Private Property ExcelChart.ChartTitle() As ExcelChartTitle
	Return ExcelChartTitle(ComLateChild(disp, "ChartTitle"))
End Property
Private Sub ExcelChart.SetSourceData(ByRef src As ExcelRange)
	Dim objArg As ComArg = ComArg(src.Handle)
	ComLateCall(disp, "SetSourceData", objArg)
End Sub

' ==================== Excel.ChartObject ====================
Type ExcelChartObject
	ComLateDecl(ExcelChartObject)
	Declare Property Chart() As ExcelChart
End Type
ComLateImpl(ExcelChartObject)
Private Property ExcelChartObject.Chart() As ExcelChart
	Return ExcelChart(ComLateChild(disp, "Chart"))
End Property

' ==================== Excel.ChartObjects ====================
Type ExcelChartObjects
	ComLateDecl(ExcelChartObjects)
	ComLateCollectionDecl(ExcelChartObject)
	Declare Function Add(ByVal leftPos As ComArg, ByVal topPos As ComArg, ByVal wid As ComArg, ByVal hei As ComArg) As ExcelChartObject
End Type
ComLateImpl(ExcelChartObjects)
ComLateCollectionImpl(ExcelChartObjects, ExcelChartObject)
Private Function ExcelChartObjects.Add(ByVal leftPos As ComArg, ByVal topPos As ComArg, ByVal wid As ComArg, ByVal hei As ComArg) As ExcelChartObject
	Return ExcelChartObject(ComLateCallObj(disp, "Add", leftPos, topPos, wid, hei))
End Function

' ==================== Excel.Worksheet ====================
Type ExcelWorksheet
	ComLateDecl(ExcelWorksheet)
	Declare Property Name() As ComVal
	Declare Property Name(ByVal v As ComVal)
	Declare Property Range(ByRef addr As String) As ExcelRange
	Declare Property ChartObjects() As ExcelChartObjects
	Declare Property ListObjects() As ExcelListObjects
	Declare Property Cells() As ExcelRange
End Type
ComLateImpl(ExcelWorksheet)
Private Property ExcelWorksheet.Name() As ComVal
	Return ComLateGet(disp, "Name")
End Property
Private Property ExcelWorksheet.Name(ByVal v As ComVal)
	ComLatePut(disp, "Name", Cast(ComArg, v))
End Property
Private Property ExcelWorksheet.Range(ByRef addr As String) As ExcelRange
	Return ExcelRange(ComLateChild(disp, "Range", addr))
End Property
Private Property ExcelWorksheet.ChartObjects() As ExcelChartObjects
	Return ExcelChartObjects(ComLateChild(disp, "ChartObjects"))
End Property
Private Property ExcelWorksheet.ListObjects() As ExcelListObjects
	Return ExcelListObjects(ComLateChild(disp, "ListObjects"))
End Property
Private Property ExcelWorksheet.Cells() As ExcelRange
	Return ExcelRange(ComLateChild(disp, "Cells"))
End Property

' ==================== Excel.Sheets ====================
Type ExcelSheets
	ComLateDecl(ExcelSheets)
	ComLateCollectionDecl(ExcelWorksheet)
	Declare Function Add() As ExcelWorksheet
End Type
ComLateImpl(ExcelSheets)
ComLateCollectionImpl(ExcelSheets, ExcelWorksheet)
Private Function ExcelSheets.Add() As ExcelWorksheet
	Return ExcelWorksheet(ComLateCallObj0(disp, "Add"))
End Function

' ==================== Excel.Workbook ====================
Type ExcelWorkbook
	ComLateDecl(ExcelWorkbook)
	Declare Property Sheets() As ExcelSheets
	Declare Property Sheets(ByVal idx As ComArg) As ExcelWorksheet
	Declare Sub SaveAs(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	Declare Sub SaveAsNamed(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	Declare Sub Save()
	Declare Sub Close(ByVal saveChanges As ComArg)
End Type
ComLateImpl(ExcelWorkbook)
Private Property ExcelWorkbook.Sheets() As ExcelSheets
	Return ExcelSheets(ComLateChild(disp, "Sheets"))
End Property
Private Property ExcelWorkbook.Sheets(ByVal idx As ComArg) As ExcelWorksheet
	Return ExcelWorksheet(ComLateChild(disp, "Sheets", idx))
End Property
Private Sub ExcelWorkbook.SaveAs(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	ComLateCall(disp, "SaveAs", fileName, fileFormat)
End Sub
' VBA: wb.SaveAs Filename:="x.xlsx", FileFormat:=51
' Named arguments are tried first; servers that reject them fall back to the
' positional form, so this stays as reliable as SaveAs().
Private Sub ExcelWorkbook.SaveAsNamed(ByVal fileName As ComArg, ByVal fileFormat As ComArg)
	Dim nameArgs(1 To 2) As ComNA
	nameArgs(1) = Named("Filename", fileName)
	nameArgs(2) = Named("FileFormat", fileFormat)
	Dim savedRes As ComVal = ComLateCallNamed(disp, "SaveAs", nameArgs())
	If ComLastHResult() <> 0 Then ComLateCall(disp, "SaveAs", fileName, fileFormat)
End Sub
Private Sub ExcelWorkbook.Save()
	Dim unused As ComVal = ComLateCall0(disp, "Save")
End Sub
Private Sub ExcelWorkbook.Close(ByVal saveChanges As ComArg)
	ComLateCall(disp, "Close", saveChanges)
End Sub

' ==================== Excel.Workbooks ====================
Type ExcelWorkbooks
	ComLateDecl(ExcelWorkbooks)
	ComLateCollectionDecl(ExcelWorkbook)
	Declare Function Add() As ExcelWorkbook
	Declare Function Open(ByVal fileName As ComArg) As ExcelWorkbook
End Type
ComLateImpl(ExcelWorkbooks)
ComLateCollectionImpl(ExcelWorkbooks, ExcelWorkbook)
Private Function ExcelWorkbooks.Add() As ExcelWorkbook
	Return ExcelWorkbook(ComLateCallObj0(disp, "Add"))
End Function
Private Function ExcelWorkbooks.Open(ByVal fileName As ComArg) As ExcelWorkbook
	Return ExcelWorkbook(ComLateCallObj(disp, "Open", fileName))
End Function

' ==================== Excel.Application ====================
Type ExcelApplication
	ComLateDecl(ExcelApplication)
	Declare Property Visible() As ComVal
	Declare Property Visible(ByVal v As ComVal)
	Declare Property DisplayAlerts() As ComVal
	Declare Property DisplayAlerts(ByVal v As ComVal)
	Declare Property Workbooks() As ExcelWorkbooks
	Declare Sub Quit()
End Type
ComLateImpl(ExcelApplication)
Private Property ExcelApplication.Visible() As ComVal
	Return ComLateGet(disp, "Visible")
End Property
Private Property ExcelApplication.Visible(ByVal v As ComVal)
	ComLatePut(disp, "Visible", Cast(ComArg, v))
End Property
Private Property ExcelApplication.DisplayAlerts() As ComVal
	Return ComLateGet(disp, "DisplayAlerts")
End Property
Private Property ExcelApplication.DisplayAlerts(ByVal v As ComVal)
	ComLatePut(disp, "DisplayAlerts", Cast(ComArg, v))
End Property
Private Property ExcelApplication.Workbooks() As ExcelWorkbooks
	Return ExcelWorkbooks(ComLateChild(disp, "Workbooks"))
End Property
Private Sub ExcelApplication.Quit()
	Dim unused As ComVal = ComLateCall0(disp, "Quit")
End Sub

' VB6 CreateObject("Excel.Application") equivalent.
Private Function CreateExcelApplication(ByRef progid As String = "Excel.Application") As ExcelApplication
	Return ExcelApplication(ComLateCreate(progid))
End Function

#endif
