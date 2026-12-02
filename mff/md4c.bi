'###############################################################################
'#  md4c.bi - 手写完整 FB 声明（对应 mff/md4c/md4c.h，跨平台，不依赖 C 头直译）    #
'#                                                                             #
'#  md4c : Copyright (c) 2016-2026 Martin Mitas, MIT License                   #
'#        https://github.com/mity/md4c  (md4c.h / md4c.c 位于 mff/md4c/)       #
'#                                                                             #
'#  链接方式：本文件用 #inclib "md4c" 链接预编译静态库 libmd4c.a。              #
'#  构建脚本：Build-MD4C.bat（Windows x86/x64）、build-md4c.sh（Linux/macOS）。  #
'#  框架不再 #include "md4c/md4c.h"，因此不触发 fbc 的 C 头直译 / C 混编，      #
'#  也不再依赖自动生成的 mff/md4c/md4c.bi。                                    #
'#                                                                             #
'#  ABI 对齐要点（跨平台）：                                                    #
'#   - C int / unsigned int / enum -> FB Long / ULong（固定 4 字节）；          #
'#     绝不用 Integer / UInteger（x64 上是 8 字节）或 FB Enum（本构建为 8 字节）。#
'#   - C char -> MD_CHAR(=Byte)；const char* -> ZString Ptr（指针宽度自适应）。  #
'#   - 所有 Type 使用 FB 默认对齐（与 C 结构体布局一致），不用 Field = 1；      #
'#     MD_ATTRIBUTE 在 x64 为 32 字节、x86 为 16 字节。                         #
'#   - MD_ATTRIBUTE::text 指向源串内部且不以 NUL 结尾，读取必须按 size 切片。   #
'#   - 回调参数里的 C enum 一律用 Long（4 字节），回调约定 CDecl。              #
'###############################################################################

#ifndef __MD4C_BI__
#define __MD4C_BI__

#inclib "md4c"

Type MD_CHAR As Byte
Type MD_SIZE As ULong
Type MD_OFFSET As ULong

'--- MD_BLOCKTYPE（C enum = 4 字节，故用 Const As Long 而非 FB Enum）
Const MD_BLOCK_DOC                  As Long = 0
Const MD_BLOCK_QUOTE                As Long = 1
Const MD_BLOCK_UL                   As Long = 2
Const MD_BLOCK_OL                   As Long = 3
Const MD_BLOCK_LI                   As Long = 4
Const MD_BLOCK_HR                   As Long = 5
Const MD_BLOCK_H                    As Long = 6
Const MD_BLOCK_CODE                 As Long = 7
Const MD_BLOCK_HTML                 As Long = 8
Const MD_BLOCK_P                    As Long = 9
Const MD_BLOCK_TABLE                As Long = 10
Const MD_BLOCK_THEAD                As Long = 11
Const MD_BLOCK_TBODY                As Long = 12
Const MD_BLOCK_TR                   As Long = 13
Const MD_BLOCK_TH                   As Long = 14
Const MD_BLOCK_TD                   As Long = 15
Const MD_BLOCK_FOOTNOTE_DEF_SECTION As Long = 16
Const MD_BLOCK_FOOTNOTE_DEF         As Long = 17
Const MD_BLOCK_ADMONITION           As Long = 18
Const MD_BLOCK_BLANK                As Long = 19

'--- MD_SPANTYPE
Const MD_SPAN_EM                As Long = 0
Const MD_SPAN_STRONG            As Long = 1
Const MD_SPAN_A                 As Long = 2
Const MD_SPAN_IMG               As Long = 3
Const MD_SPAN_CODE              As Long = 4
Const MD_SPAN_INS               As Long = 5
Const MD_SPAN_DEL               As Long = 6
Const MD_SPAN_LATEXMATH         As Long = 7
Const MD_SPAN_LATEXMATH_DISPLAY As Long = 8
Const MD_SPAN_WIKILINK          As Long = 9
Const MD_SPAN_U                 As Long = 10
Const MD_SPAN_SPOILER           As Long = 11
Const MD_SPAN_SUPERSCRIPT       As Long = 12
Const MD_SPAN_SUBSCRIPT         As Long = 13
Const MD_SPAN_FOOTNOTE_REF      As Long = 14
Const MD_SPAN_MARK              As Long = 15

'--- MD_TEXTTYPE
Const MD_TEXT_NORMAL    As Long = 0
Const MD_TEXT_NULLCHAR  As Long = 1
Const MD_TEXT_BR        As Long = 2
Const MD_TEXT_SOFTBR    As Long = 3
Const MD_TEXT_ENTITY    As Long = 4
Const MD_TEXT_CODE      As Long = 5
Const MD_TEXT_HTML      As Long = 6
Const MD_TEXT_LATEXMATH As Long = 7

'--- MD_ALIGN
Const MD_ALIGN_DEFAULT As Long = 0
Const MD_ALIGN_LEFT    As Long = 1
Const MD_ALIGN_CENTER  As Long = 2
Const MD_ALIGN_RIGHT   As Long = 3

'--- 解析器 flags（md4c.h 中均为 #define）
Const MD_FLAG_COLLAPSEWHITESPACE       As Long = &H1
Const MD_FLAG_PERMISSIVEATXHEADERS     As Long = &H2
Const MD_FLAG_PERMISSIVEURLAUTOLINKS   As Long = &H4
Const MD_FLAG_PERMISSIVEEMAILAUTOLINKS As Long = &H8
Const MD_FLAG_NOINDENTEDCODEBLOCKS     As Long = &H10
Const MD_FLAG_NOHTMLBLOCKS             As Long = &H20
Const MD_FLAG_NOHTMLSPANS              As Long = &H40
Const MD_FLAG_TABLES                   As Long = &H100
Const MD_FLAG_STRIKETHROUGH            As Long = &H200
Const MD_FLAG_PERMISSIVEWWWAUTOLINKS   As Long = &H400
Const MD_FLAG_TASKLISTS                As Long = &H800
Const MD_FLAG_LATEXMATHSPANS           As Long = &H1000
Const MD_FLAG_WIKILINKS                As Long = &H2000
Const MD_FLAG_UNDERLINE                As Long = &H4000
Const MD_FLAG_HARD_SOFT_BREAKS         As Long = &H8000
Const MD_FLAG_SPOILERS                 As Long = &H10000
Const MD_FLAG_SUPERSCRIPTS             As Long = &H20000
Const MD_FLAG_SUBSCRIPTS               As Long = &H40000
Const MD_FLAG_ADMONITIONS              As Long = &H80000
Const MD_FLAG_FOOTNOTES                As Long = &H100000
Const MD_FLAG_HIGHLIGHT                As Long = &H200000
Const MD_FLAG_PRESERVEBLANKLINES       As Long = &H400000
Const MD_FLAG_INSERT                   As Long = &H800000
Const MD_FLAG_PERMISSIVEAUTOLINKS      As Long = MD_FLAG_PERMISSIVEURLAUTOLINKS Or MD_FLAG_PERMISSIVEEMAILAUTOLINKS Or MD_FLAG_PERMISSIVEWWWAUTOLINKS
Const MD_FLAG_NOHTML                   As Long = MD_FLAG_NOHTMLBLOCKS Or MD_FLAG_NOHTMLSPANS
Const MD_DIALECT_COMMONMARK            As Long = 0
Const MD_DIALECT_GITHUB                As Long = MD_FLAG_PERMISSIVEAUTOLINKS Or MD_FLAG_TABLES Or _
	MD_FLAG_STRIKETHROUGH Or MD_FLAG_TASKLISTS Or MD_FLAG_ADMONITIONS Or MD_FLAG_FOOTNOTES

'--- 字符串属性：{ const MD_CHAR* text; MD_SIZE size; const MD_TEXTTYPE* substr_types; const MD_OFFSET* substr_offsets; }
'    C x64 布局：text@0(8) size@8(4) pad4 substr_types@16(8) substr_offsets@24(8) = 32 字节
'    C x86 布局：text@0(4) size@4(4) substr_types@8(4) substr_offsets@12(4) = 16 字节
Type MD_ATTRIBUTE
	text          As ZString Ptr   ' const MD_CHAR*，非 NUL 结尾，按 size 切片
	size          As ULong         ' MD_SIZE
	substr_types  As Long Ptr      ' const MD_TEXTTYPE*（C enum = 4 字节）
	substr_offsets As ULong Ptr    ' const MD_OFFSET*
End Type

'--- 块级 DETAIL
Type MD_BLOCK_UL_DETAIL
	is_tight As Long
	mark     As MD_CHAR
End Type

Type MD_BLOCK_OL_DETAIL
	start         As ULong
	is_tight      As Long
	mark_delimiter As MD_CHAR
End Type

Type MD_BLOCK_LI_DETAIL
	is_task        As Long
	task_mark      As MD_CHAR
	task_mark_offset As MD_OFFSET
End Type

Type MD_BLOCK_H_DETAIL
	level As ULong
End Type

Type MD_BLOCK_CODE_DETAIL
	info       As MD_ATTRIBUTE
	lang       As MD_ATTRIBUTE
	fence_char As MD_CHAR
End Type

Type MD_BLOCK_TABLE_DETAIL
	col_count      As ULong
	head_row_count As ULong
	body_row_count As ULong
End Type

Type MD_BLOCK_TD_DETAIL
	align As Long    ' C 字段名为 align（MD_ALIGN enum，4 字节）
End Type

Type MD_BLOCK_ADMONITION_DETAIL
	attrType As MD_ATTRIBUTE   ' C 字段名为 type（FB 关键字），此处改名，偏移不变
End Type

Type MD_BLOCK_FOOTNOTE_DEF_DETAIL
	id        As ULong
	ref_count As ULong
	label     As MD_ATTRIBUTE
End Type

Type MD_BLOCK_BLANK_DETAIL
	line_count As ULong
End Type

'--- 行内 DETAIL
Type MD_SPAN_A_DETAIL
	href        As MD_ATTRIBUTE
	title       As MD_ATTRIBUTE
	is_autolink As Long
End Type

Type MD_SPAN_IMG_DETAIL
	src   As MD_ATTRIBUTE
	title As MD_ATTRIBUTE
End Type

Type MD_SPAN_WIKILINK_DETAIL
	target As MD_ATTRIBUTE
End Type

Type MD_SPAN_FOOTNOTE_REF_DETAIL
	id     As ULong
	ref_id As ULong
	label  As MD_ATTRIBUTE
End Type

'--- 解析器：函数指针字段，手写即可，不依赖 C 头直译
Type MD_PARSER
	abiVersion As ULong   ' 保留，置 0
	flags      As ULong
	enterBlock As Function CDecl(ByVal nBlockType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	leaveBlock As Function CDecl(ByVal nBlockType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	enterSpan  As Function CDecl(ByVal nSpanType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	leaveSpan  As Function CDecl(ByVal nSpanType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	onText     As Function CDecl(ByVal nTextType As Long, ByVal pText As Const ZString Ptr, ByVal nSize As ULong, ByVal pUserData As Any Ptr) As Long
	debugLog   As Sub CDecl(ByVal pMsg As Const ZString Ptr, ByVal pUserData As Any Ptr)
	syntax     As Sub CDecl()   ' 保留，置 0
End Type

Type MD_RENDERER As MD_PARSER   ' C 头里的向后兼容别名

Extern "C"
	Declare Function md_parse(ByVal pText As Const ZString Ptr, ByVal nSize As ULong, _
		ByVal pParser As Const MD_PARSER Ptr, ByVal pUserData As Any Ptr) As Long
End Extern

#endif ' __MD4C_BI__
