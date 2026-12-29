'###############################################################################
'#  Generated Example.bas - VB6 式流程：引用类型库 -> 生成包装 -> 强类型调用       #
'#                                                                              #
'#  第 1 步（只需做一次，等同 VB6 的 Project > References）：                     #
'#    Generate Wrapper.exe C:\Windows\System32\scrrun.dll generated\ScrrunVB6.bi SCR
'#  第 2 步：#include 生成的 .bi，然后按成员名直接调用（无需手写包装）。          #
'#                                                                              #
'#  生成产物由 mff/ComVB6Gen.bi 从类型库枚举 dispinterface 成员而来，运行时仍    #
'#  走 IDispatch::Invoke 晚绑定；返回对象用 ComVal -> 生成类型的构造函数衔接。     #
'###############################################################################

#include once "generated/ScrrunVB6.bi"

Sub CheckIt(ByVal cond As Boolean, ByVal what As String)
	If cond Then Print "PASS: "; what Else Print "FAIL: "; what
End Sub

ComInit()

' VB6: Set fso = CreateObject("Scripting.FileSystemObject")
Dim fso As SCR_IFileSystem
fso.Create("Scripting.FileSystemObject")
CheckIt(Not fso.IsNothing, "Create(Scripting.FileSystemObject) / IsNothing")
Print "  TypeName = "; fso.TypeName

Dim sFile As String = ExePath & "\GeneratedVB6_demo.txt"
If Cast(Boolean, fso.FileExists(sFile)) Then fso.DeleteFile(sFile)

' 生成的 CreateTextFile 返回 ComVal；交给同一次生成的 SCR_ITextStream 包装即可继续强类型调用
Dim createdVal As ComVal = fso.CreateTextFile(sFile, True)
Dim outStream As SCR_ITextStream = SCR_ITextStream(createdVal)
outStream.WriteLine("Generated wrapper works")
outStream.Close()
CheckIt(Cast(Boolean, fso.FileExists(sFile)), "CreateTextFile + WriteLine")

Dim openedVal As ComVal = fso.OpenTextFile(sFile)
Dim inStream As SCR_ITextStream = SCR_ITextStream(openedVal)
Dim sContent As String = Cast(String, inStream.ReadAll())
inStream.Close()
CheckIt(InStr(sContent, "Generated wrapper") > 0, "OpenTextFile + ReadAll")

' 同一类型库里的另一个 coclass：Scripting.Dictionary
Dim dict As SCR_IDictionary
dict.Create("Scripting.Dictionary")
dict.Add("Excel", "Spreadsheet")
CheckIt(Cast(Long, dict.Count) = 1, "Dictionary.Add / Count")
CheckIt(Cast(Boolean, dict.Exists("Excel")), "Dictionary.Exists")
CheckIt(Cast(String, dict.Item("Excel")) = "Spreadsheet", "Dictionary.Item")

fso.DeleteFile(sFile)
CheckIt(Not Cast(Boolean, fso.FileExists(sFile)), "DeleteFile 清理")
ComUninit()
