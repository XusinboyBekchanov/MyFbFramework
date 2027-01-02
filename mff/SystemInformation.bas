#include once "SystemInformation.bi"

Namespace My.Sys.Forms
	Private Function SystemInformation.GetSize(iWidth As Integer, iHeight As Integer) As My.Sys.Drawing.Size
		#ifdef __USE_WINAPI__
			Return Type<My.Sys.Drawing.Size>(GetSystemMetrics(iWidth), GetSystemMetrics(iHeight))
		#else
			Return Type<My.Sys.Drawing.Size>(0, 0)
		#endif
	End Function
	
	Private Function SystemInformation.DragSize As My.Sys.Drawing.Size
		#ifdef __USE_WINAPI__
			Return GetSize(SM_CXDRAG, SM_CYDRAG)
		#else
			Return GetSize(0, 0)
		#endif
	End Function
	  ' Screen width 
   Function SystemInformation.ScreenWidth As Integer
   	#ifdef __USE_WINAPI__
       Return GetSystemMetrics(SM_CXSCREEN)
   	#elseif defined(__USE_GTK4__)
       Dim As GdkRectangle rc
       gdk_monitor_get_geometry(gdk_display_get_primary_monitor(gdk_display_get_default()), @rc)
       Return rc.width
   	#elseif defined(__USE_GTK__)
       Return gdk_screen_width()
   	#else
       Return 0
   	#endif
   End Function
   ' Screen height 
   Function SystemInformation.ScreenHeight As Integer
   	#ifdef __USE_WINAPI__
       Return GetSystemMetrics(SM_CYSCREEN)
   	#elseif defined(__USE_GTK4__)
       Dim As GdkRectangle rc
       gdk_monitor_get_geometry(gdk_display_get_primary_monitor(gdk_display_get_default()), @rc)
       Return rc.height
   	#elseif defined(__USE_GTK__)
       Return gdk_screen_height()
   	#else
       Return 0
   	#endif
   End Function
   ' Currently pressed mouse buttons 
   Function SystemInformation.MouseButtons As Integer
   	#ifdef __USE_WINAPI__
       Dim As Integer buttons
       If GetAsyncKeyState(VK_LBUTTON) And &H8000 Then buttons Or= 1  ' Left button 
       If GetAsyncKeyState(VK_RBUTTON) And &H8000 Then buttons Or= 2  ' Right button 
       If GetAsyncKeyState(VK_MBUTTON) And &H8000 Then buttons Or= 4  ' Middle button 
       Return buttons
   	#else
       Return 0
   	#endif
   End Function
   ' Valid double-click area size 
   Function SystemInformation.DoubleClickSize As My.Sys.Drawing.Size
   	#ifdef __USE_WINAPI__
       Dim As My.Sys.Drawing.Size iSize
       iSize.Width = GetSystemMetrics(SM_CXDOUBLECLK)
       iSize.Height = GetSystemMetrics(SM_CYDOUBLECLK)
       Return iSize
   	#elseif defined(__USE_GTK__)
       Dim As gint Distance
       g_object_get(gtk_settings_get_default(), "gtk-double-click-distance", @Distance, NULL)
       Return Type<My.Sys.Drawing.Size>(Distance * 2, Distance * 2)
   	#else
       Return Type<My.Sys.Drawing.Size>(0, 0)
   	#endif
   End Function
   ' Working area (excluding taskbar) 
   Function SystemInformation.WorkingArea As My.Sys.Drawing.Rect
   	#ifdef __USE_WINAPI__
       Dim As RECT rc
       SystemParametersInfo(SPI_GETWORKAREA, 0, @rc, 0)
       Return Type<My.Sys.Drawing.Rect>(rc.left, rc.top, rc.right - rc.left, rc.bottom - rc.top)
   	#elseif defined(__USE_GTK__)
       Dim As GdkRectangle rc
       #ifdef __USE_GTK4__
           gdk_monitor_get_workarea(gdk_display_get_primary_monitor(gdk_display_get_default()), @rc)
       #elseif defined(__USE_GTK2__)
           gdk_screen_get_monitor_geometry(gdk_screen_get_default(), gdk_screen_get_primary_monitor(gdk_screen_get_default()), @rc)
       #else
           gdk_screen_get_monitor_workarea(gdk_screen_get_default(), gdk_screen_get_primary_monitor(gdk_screen_get_default()), @rc)
       #endif
       Return Type<My.Sys.Drawing.Rect>(rc.x, rc.y, rc.width, rc.height)
   	#else
       Return Type<My.Sys.Drawing.Rect>(0, 0, 0, 0)
   	#endif
   End Function
   ' Window border size 
   Function SystemInformation.BorderSize As My.Sys.Drawing.Size
   	#ifdef __USE_WINAPI__
       Dim As My.Sys.Drawing.Size iSize
       iSize.Width = GetSystemMetrics(SM_CXBORDER)
       iSize.Height = GetSystemMetrics(SM_CYBORDER)
       Return iSize
   	#else
       Return Type<My.Sys.Drawing.Size>(0, 0)
   	#endif
   End Function
   ' Maximum draggable window size 
   Function SystemInformation.MaxWindowTrackSize As My.Sys.Drawing.Size
   	#ifdef __USE_WINAPI__
       Dim As My.Sys.Drawing.Size iSize
       iSize.Width = GetSystemMetrics(SM_CXMAXTRACK)
       iSize.Height = GetSystemMetrics(SM_CYMAXTRACK)
       Return iSize
   	#else
       Return Type<My.Sys.Drawing.Size>(0, 0)
   	#endif
   End Function
   
End Namespace

