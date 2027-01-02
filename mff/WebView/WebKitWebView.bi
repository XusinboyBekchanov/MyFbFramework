' __USE_WEBKIT2__: the API of WebKit2 (GTK3, GTK4), without it: the API of WebKit1 (GTK2)
#ifdef __USE_GTK4__
	#define __USE_WEBKIT2__
	#inclib "webkitgtk-6.0"
	#inclib "javascriptcoregtk-6.0"
#elseif defined(__USE_GTK3__)
	#define __USE_WEBKIT2__
	#inclib "webkit2gtk-4.1"
	#inclib "javascriptcoregtk-4.1"
#else
	#inclib "webkitgtk-1.0"
#endif
Extern "C"
	Declare Function webkit_web_view_new() As GtkWidget Ptr
	Declare Sub webkit_web_view_load_uri(web_view As Any Ptr, uri As gchar Ptr)
	Declare Sub webkit_web_view_reload_bypass_cache(web_view As Any Ptr) 
	Declare Function webkit_web_view_get_uri(web_view As Any Ptr) As gchar Ptr 
	Declare Function webkit_web_view_can_go_back(web_view As Any Ptr) As gboolean
	Declare Sub webkit_web_view_go_back(web_view As Any Ptr)
	Declare Function webkit_web_view_can_go_forward(web_view As Any Ptr) As gboolean
	Declare Sub webkit_web_view_go_forward(web_view As Any Ptr) 
	Declare Sub webkit_web_view_stop_loading(web_view As Any Ptr)
	Declare Function webkit_web_view_get_title(web_view As Any Ptr) As gchar Ptr
	#ifdef __USE_WEBKIT2__
		Declare Sub webkit_web_view_load_html(web_view As Any Ptr, text As gchar Ptr, base_uri As gchar Ptr = 0)
		Declare Function webkit_web_view_is_loading(web_view As Any Ptr) As gboolean
		Declare Sub webkit_web_view_evaluate_javascript(web_view As Any Ptr, script As gchar Ptr, length As gssize, world_name As gchar Ptr, source_uri As gchar Ptr, cancellable As Any Ptr, callback As Any Ptr, user_data As Any Ptr)
		Declare Function webkit_web_view_evaluate_javascript_finish(web_view As Any Ptr, result As Any Ptr, error_ As GError Ptr Ptr) As Any Ptr
		Declare Function jsc_value_to_string(value As Any Ptr) As gchar Ptr
		Declare Function webkit_navigation_policy_decision_get_navigation_action(decision As Any Ptr) As Any Ptr
		Declare Function webkit_navigation_action_get_request(navigation As Any Ptr) As Any Ptr
		Declare Function webkit_navigation_action_is_user_gesture(navigation As Any Ptr) As gboolean
		Declare Function webkit_navigation_action_is_redirect(navigation As Any Ptr) As gboolean
		Declare Function webkit_uri_request_get_uri(request As Any Ptr) As gchar Ptr
		Declare Sub webkit_policy_decision_ignore(decision As Any Ptr)
	#else
		Declare Sub webkit_web_view_load_html_string(web_view As Any Ptr, text As gchar Ptr, base_uri As gchar Ptr = 0)
		Declare Function webkit_web_view_get_load_status(web_view As Any Ptr) As Long
		Declare Function webkit_web_resource_get_data(resource As Any Ptr) As String Ptr
		Declare Function webkit_web_view_get_main_resource(web_view As Any Ptr) As Any Ptr
		Declare Function webkit_web_view_get_main_frame(web_view As Any Ptr) As Any Ptr
		Declare Function webkit_network_request_get_uri(request As Any Ptr) As gchar Ptr
		Declare Function webkit_web_navigation_action_get_reason(navigationAction As Any Ptr) As Long
		Declare Sub webkit_web_policy_decision_ignore(decision As Any Ptr)
	#endif
End Extern
