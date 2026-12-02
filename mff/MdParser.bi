'###############################################################################
'#  MdParser.bi - Markdown parser written in FreeBASIC                         #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov                                                #
'#  The interface follows md4c (https://github.com/mity/md4c, MIT): the same   #
'#  MD_* constants, detail types, MD_PARSER callbacks and md_parse, so a       #
'#  renderer written for md4c works without changes. No C library is needed:  #
'#  the parser is compiled with the framework on every platform.               #
'#  Supported: ATX and setext headings, paragraphs, hard and soft breaks,      #
'#  block quotes, bullet/ordered/task lists, fenced and indented code,         #
'#  thematic breaks, HTML blocks, GitHub tables, emphasis, strong, strike,     #
'#  code spans, links (inline, reference, autolinks, permissive), images,      #
'#  wiki links, entities and the md4c extensions ==mark==, ++ins++, ^sup^,     #
'#  ~sub~ and ||spoiler||.                                                     #
'###############################################################################

#ifndef __MDPARSER_BI__
#define __MDPARSER_BI__

Type MD_CHAR As Byte
Type MD_SIZE As ULong
Type MD_OFFSET As ULong

'--- MD_BLOCKTYPE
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

'--- Parser flags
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

'--- String attribute: text is not NUL-terminated, use size
Type MD_ATTRIBUTE
	text           As ZString Ptr
	size           As ULong
	substr_types   As Long Ptr
	substr_offsets As ULong Ptr
End Type

'--- Block details
Type MD_BLOCK_UL_DETAIL
	is_tight As Long
	mark     As MD_CHAR
End Type

Type MD_BLOCK_OL_DETAIL
	start          As ULong
	is_tight       As Long
	mark_delimiter As MD_CHAR
End Type

Type MD_BLOCK_LI_DETAIL
	is_task          As Long
	task_mark        As MD_CHAR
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
	align As Long
End Type

'--- Span details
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

'--- Parser: the callbacks return 0 to go on; any other value stops parsing
'    and md_parse returns it
Type MD_PARSER
	abiVersion As ULong   'reserved, 0
	flags      As ULong
	enterBlock As Function CDecl(ByVal nBlockType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	leaveBlock As Function CDecl(ByVal nBlockType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	enterSpan  As Function CDecl(ByVal nSpanType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	leaveSpan  As Function CDecl(ByVal nSpanType As Long, ByVal pDetail As Any Ptr, ByVal pUserData As Any Ptr) As Long
	onText     As Function CDecl(ByVal nTextType As Long, ByVal pText As Const ZString Ptr, ByVal nSize As ULong, ByVal pUserData As Any Ptr) As Long
	debugLog   As Sub CDecl(ByVal pMsg As Const ZString Ptr, ByVal pUserData As Any Ptr)
	syntax     As Sub CDecl()   'reserved, 0
End Type

Type MD_RENDERER As MD_PARSER

'Parses nSize bytes of UTF-8 Markdown at pText and reports the document
'through the callbacks of pParser (Windows, Linux, Android, Web, macOS, iOS).
'Returns 0, or the non-zero value a callback returned to stop the parsing.
Declare Function md_parse(ByVal pText As Const ZString Ptr, ByVal nSize As ULong, ByVal pParser As Const MD_PARSER Ptr, ByVal pUserData As Any Ptr) As Long

#ifndef __USE_MAKE__
	#include once "MdParser.bas"
#endif

#endif ' __MDPARSER_BI__
