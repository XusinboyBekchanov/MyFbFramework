'###############################################################################
'#  Generate Wrapper.bas - VB6 "Project > References" equivalent                  #
'#                                                                              #
'#  Usage:                                                                      #
'#    Generate Wrapper.exe <typeLibPath|ProgID> <output.bi> <prefix> [typeList]  #
'#                                                                              #
'#  Examples:                                                                   #
'#    Generate Wrapper.exe C:\Windows\System32\scrrun.dll generated\ScrrunVB6.bi SCR
'#    Generate Wrapper.exe "C:\...\EXCEL.EXE" generated\ExcelVB6.bi XL "Application,Workbook,Worksheet,Range"
'#    Generate Wrapper.exe Scripting.FileSystemObject generated\ScrrunVB6.bi SCR  #
'#                                                                              #
'#  Then: #include once "generated/ScrrunVB6.bi" and use the generated types.   #
'###############################################################################

#include once "mff/ComLateGen.bi"

ComInit()

Dim sourceText As String = Command(1)
Dim outputText As String = Command(2)
Dim prefixText As String = Command(3)
Dim filterText As String = Command(4)

If Len(sourceText) = 0 Then sourceText = "C:\Windows\System32\scrrun.dll"
If Len(outputText) = 0 Then outputText = "ScrrunVB6.bi"
If Len(prefixText) = 0 Then prefixText = "SCR"

Print "source  = "; sourceText
Print "output  = "; outputText
Print "prefix  = "; prefixText
Dim filterLabel As String = filterText
If Len(filterLabel) = 0 Then filterLabel = "(all dispinterfaces)"
Print "filter  = "; filterLabel

Dim generatedOk As Boolean
If Len(Dir(sourceText)) > 0 Then
	generatedOk = ComLateGenFromTypeLib(sourceText, outputText, prefixText, filterText, 40)
Else
	generatedOk = ComLateGenFromProgId(sourceText, outputText, prefixText, filterText, 40)
End If

If generatedOk Then
	Print "OK: wrapper generated -> "; outputText
Else
	Print "FAILED: could not load the type library or no dispinterface matched"
End If

ComUninit()
