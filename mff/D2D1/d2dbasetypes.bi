'###############################################################################
' This file is part of MyFBFramework
' Authors: UEZ, Xusinboy Bekchanov, Liu XiaLin
' Based on UEZ's abstract version.
' Direct2D 1.2 API - FreeBASIC Translation
' Adapted by Xusinboy Bekchanov, Liu XiaLin
'###############################################################################
#pragma once
' ---------------------------------------------------------------------------
' D2D Base Types (from d2dbasetypes.h)
' ---------------------------------------------------------------------------
#ifndef _D2DBASETYPES_BI
#define _D2DBASETYPES_BI
' The name D3DCOLORVALUE is left to win/d3dtypes.bi and win/d3d9types.bi (used by SoundPlayer.bi)
#ifndef D2D_COLORVALUE_DEFINED
Type D2D_COLORVALUE
    r As Single
    g As Single
    b As Single
    a As Single
End Type
#define D2D_COLORVALUE_DEFINED
#endif
#endif ' _D2DBASETYPES_BI
