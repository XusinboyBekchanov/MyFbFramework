/*
 * mffCocoa.m - MyFbFramework: the AppKit host of macOS (-d __USE_COCOA__).
 * The program (the C code of fbc -gen gcc) is linked with it:
 *   clang -fobjc-arc -framework Cocoa mffCocoa.m Program.c libfb.a -o Program
 * The functions are described in Apple/mffApple.h.
 */
#import <ApplicationServices/ApplicationServices.h>
#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../Apple/mffMainThread.h"
#include "../Apple/mffApple.h"

// The frameworks of the host are in this object (LC_LINKER_OPTION): ld links them with every program and library which
// has it (libmffCocoa.a of mff/Apple/mffApple.bi), fbc does not need to know them
__asm__(".linker_option \"-framework\", \"Cocoa\"\n"
	".linker_option \"-framework\", \"WebKit\"\n"
	".linker_option \"-framework\", \"ApplicationServices\"");

static char kMffCtrlKey;
/* The host sets the frame of a window (no mffOnResize then) / the user moved or resized it (mffOnResize, mffOnMove:
   the bounds which the control sets meanwhile are the ones of the window already) */
static BOOL mffSettingFrame, mffInWindowEvent;
/* The program changes the selection (the events are for the changes of the user); a double click on a row of a table */
static BOOL mffSilent;
static int mffDblClick, mffPopupResult = -1;
/* The button of a ToolBar while its press is handled: a menu of mffPopupMenu then opens under it (a drop-down button) */
static NSView *mffPopupAnchor;
static char kMffTableKey, kMffChecksKey, kMffFileViewKey, kMffGridTableKey, kMffGapKey, kMffLeastKey;
/* The editing of the text of a row of a table with mffTableSetEditable (TreeView.EditLabels): mffOnChange with
   mffTableEditState 1 before it (the program gives the text to edit or cancels), 2 after it (the new text) */
static char kMffEditableKey;
static int mffEditState, mffEditCancel;
static BOOL mffEditStarting;
static NSInteger mffEditRow = -1;
static __weak NSTableView *mffEditTable;
static NSString *mffEditText;
static void mffStartSnapshotTest(void);
static void mffFileViewChoose(id table, id owner, NSInteger row, BOOL activate);

/* The Control Ptr of the FreeBASIC side which gets the events of the object */
static void mffSetCtrl(id obj, void *ctrl) {
	objc_setAssociatedObject(obj, &kMffCtrlKey, [NSValue valueWithPointer:ctrl], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void *mffGetCtrl(id obj) {
	NSValue *v = objc_getAssociatedObject(obj, &kMffCtrlKey);
	return v ? [v pointerValue] : NULL;
}

static NSString *mffStr(const char *s) {
	return s ? ([NSString stringWithUTF8String:s] ?: @"") : @"";
}

static char *mffDup(NSString *s) {
	return strdup(s ? [s UTF8String] : "");
}

/* The text of a button, a label, ... without the & of the access keys of Windows ("&&" is "&") */
static NSString *mffNoMnemonic(NSString *s) {
	NSMutableString *r = [NSMutableString stringWithCapacity:[s length]];
	for (NSUInteger i = 0; i < [s length]; i++) {
		unichar c = [s characterAtIndex:i];
		if (c == '&') {
			if (i + 1 < [s length] && [s characterAtIndex:i + 1] == '&') { [r appendString:@"&"]; i++; }
			continue;
		}
		[r appendFormat:@"%C", c];
	}
	return r;
}

/* BGR of Windows */
static NSColor *mffColor(int c) {
	return [NSColor colorWithSRGBRed:(c & 255) / 255.0 green:((c >> 8) & 255) / 255.0 blue:((c >> 16) & 255) / 255.0 alpha:1.0];
}

static int mffShift(NSEventModifierFlags f) {
	return ((f & NSEventModifierFlagShift) ? 1 : 0) | ((f & (NSEventModifierFlagCommand | NSEventModifierFlagControl)) ? 2 : 0) | ((f & NSEventModifierFlagOption) ? 4 : 0);
}

/* The key code of Windows (VK_*) of a key of the keyboard of the Mac */
static int mffVirtualKey(NSEvent *e) {
	switch ([e keyCode]) {
	case 36: case 76: return 0x0D;  /* Return, Enter */
	case 48: return 0x09;           /* Tab */
	case 49: return 0x20;           /* Space */
	case 51: return 0x08;           /* Backspace */
	case 53: return 0x1B;           /* Esc */
	case 117: return 0x2E;          /* Delete */
	case 115: return 0x24;          /* Home */
	case 119: return 0x23;          /* End */
	case 116: return 0x21;          /* Page Up */
	case 121: return 0x22;          /* Page Down */
	case 123: return 0x25;          /* Left */
	case 124: return 0x27;          /* Right */
	case 125: return 0x28;          /* Down */
	case 126: return 0x26;          /* Up */
	case 122: return 0x70; case 120: return 0x71; case 99: return 0x72; case 118: return 0x73;
	case 96: return 0x74; case 97: return 0x75; case 98: return 0x76; case 100: return 0x77;
	case 101: return 0x78; case 109: return 0x79; case 103: return 0x7A; case 111: return 0x7B;
	}
	NSString *ch = [[e charactersIgnoringModifiers] uppercaseString];
	if ([ch length] == 1) {
		unichar c = [ch characterAtIndex:0];
		if ((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')) return c;
		switch (c) {
		case '+': case '=': return 187; case '-': return 189; case ',': return 188; case '.': return 190;
		case '/': return 191; case '`': return 192; case '[': return 219; case '\\': return 220;
		case ']': return 221; case '\'': return 222; case ';': return 186;
		/* charactersIgnoringModifiers keeps Shift: the characters of the keys above with Shift */
		case '"': return 222; case ':': return 186; case '<': return 188; case '>': return 190; case '?': return 191;
		case '~': return 192; case '{': return 219; case '|': return 220; case '}': return 221; case '_': return 189;
		case '!': return '1'; case '@': return '2'; case '#': return '3'; case '$': return '4'; case '%': return '5';
		case '^': return '6'; case '&': return '7'; case '*': return '8'; case '(': return '9'; case ')': return '0';
		}
	}
	/* Another keyboard layout (Cyrillic letters...): the key of its place on the keyboard of the US layout, so Ctrl+C and
	   the other shortcuts still work. 0 would be a key without a character, whose character is not given then */
	static const int ansi[] = {
		'A', 'S', 'D', 'F', 'H', 'G', 'Z', 'X', 'C', 'V', 0, 'B', 'Q', 'W', 'E', 'R', 'Y', 'T', '1', '2', '3', '4', '6', '5',
		187, '9', '7', 189, '8', '0', 221, 'O', 'U', 219, 'I', 'P', 0, 'L', 'J', 222, 'K', 186, 220, 188, 191, 'N', 'M', 190,
		0, 0, 192
	};
	if ([e keyCode] < sizeof(ansi) / sizeof(ansi[0]) && ansi[[e keyCode]]) return ansi[[e keyCode]];
	return 0;
}

static void mffEnsureApp(void) {
	static BOOL done;
	if (done) return;
	done = YES;
	[NSApplication sharedApplication];
	[NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
	/* The menu of the program with Quit (Command+Q) */
	NSMenu *bar = [[NSMenu alloc] init];
	NSMenuItem *appItem = [[NSMenuItem alloc] init];
	[bar addItem:appItem];
	NSMenu *appMenu = [[NSMenu alloc] init];
	NSString *name = [[NSProcessInfo processInfo] processName];
	[appMenu addItemWithTitle:[@"Quit " stringByAppendingString:name] action:@selector(terminate:) keyEquivalent:@"q"];
	[appItem setSubmenu:appMenu];
	[NSApp setMainMenu:bar];
	/* After the event: the program can open a modal window in it */
	[[NSNotificationCenter defaultCenter] addObserverForName:NSApplicationDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) {
		dispatch_async(dispatch_get_main_queue(), ^{ mffOnActivateApp(1); });
	}];
	[[NSNotificationCenter defaultCenter] addObserverForName:NSApplicationDidResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) {
		dispatch_async(dispatch_get_main_queue(), ^{ mffOnActivateApp(0); });
	}];
	/* A program without a bundle, with forms before [NSApp run] (a splash, a modal form): without this the program does not
	   become the active one and the bar of its menu is not on the screen */
	[NSApp finishLaunching];
	/* Started from a terminal or another program macOS does not let it become active with the methods of NSApp alone
	   before the loop of the events: it is activated again when the loop runs */
	ProcessSerialNumber psn = {0, kCurrentProcess};
	TransformProcessType(&psn, kProcessTransformToForegroundApplication);
	[[NSRunningApplication currentApplication] activateWithOptions:NSApplicationActivateAllWindows];
	[NSApp activateIgnoringOtherApps:YES];
	dispatch_async(dispatch_get_main_queue(), ^{
		[[NSRunningApplication currentApplication] activateWithOptions:NSApplicationActivateAllWindows];
		[NSApp activateIgnoringOtherApps:YES];
	});
}

/* The view of a control without a view of its own kind (Panel, Picture, ...) and the content view of a window:
   the coordinates are from the top left corner like on Windows, it draws the Canvas of the control and gives the
   mouse and the keys to it */
@interface MffView : NSView {
	NSTrackingArea *trackingArea;
@public
	/* The drawing of the Canvas out of drawRect (lockFocus of a view is deprecated): a bitmap shown by drawRect */
	CGContextRef canvasCG;
	NSSize canvasSize;
	/* Between mffCanvasBegin and mffCanvasEnd: the bitmap is drawn now */
	BOOL canvasBusy;
}
@property (nonatomic, strong) NSColor *mffBackColor;
@property (nonatomic, strong) NSImage *mffImage;
@property (nonatomic) BOOL mffImageCenter;
@property (nonatomic) NSPoint mffHoverPoint;
@end

@implementation MffView
- (instancetype)initWithFrame:(NSRect)f {
	self = [super initWithFrame:f];
	/* Since macOS 14 a view can draw out of its bounds: it would paint over the views next to it */
	if (self && [self respondsToSelector:@selector(setClipsToBounds:)]) [self setValue:@YES forKey:@"clipsToBounds"];
	return self;
}
- (void)dealloc {
	if (canvasCG) CGContextRelease(canvasCG);
}
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return mffGetCtrl(self) != NULL; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }
- (void)drawRect:(NSRect)r {
	if (self.mffBackColor) {
		[self.mffBackColor setFill];
		/* The dirty rectangle can be larger than the view */
		NSRectFill(NSIntersectionRect(r, [self bounds]));
	}
	if (self.mffImage) {
		NSSize s = [self.mffImage size];
		NSRect b = [self bounds];
		NSRect to = self.mffImageCenter ? NSMakeRect((b.size.width - s.width) / 2, (b.size.height - s.height) / 2, s.width, s.height) : b;
		[self.mffImage drawInRect:to fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
	}
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnPaint(ctrl);
	if (canvasCG) {
		/* The drawing out of drawRect (mffCanvasBegin) is shown once over the one of the program, like the drawing on
		   the screen of Windows it goes away with the next drawing of the view (otherwise it covers what the program
		   draws later, like the frame of the selection of the designer of VisualFBEditor) */
		CGImageRef img = CGBitmapContextCreateImage(canvasCG);
		if (img) {
			NSImage *i = [[NSImage alloc] initWithCGImage:img size:canvasSize];
			[i drawInRect:NSMakeRect(0, 0, canvasSize.width, canvasSize.height) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
			CGImageRelease(img);
		}
		if (!canvasBusy) {
			CGContextRelease(canvasCG);
			canvasCG = NULL;
			canvasSize = NSZeroSize;
		}
	}
}
- (void)updateTrackingAreas {
	if (trackingArea) [self removeTrackingArea:trackingArea];
	trackingArea = [[NSTrackingArea alloc] initWithRect:NSZeroRect options:NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect owner:self userInfo:nil];
	[self addTrackingArea:trackingArea];
	[super updateTrackingAreas];
}
- (void)mouse:(NSEvent *)e action:(int)action button:(int)button {
	void *ctrl = mffGetCtrl(self);
	if (!ctrl) return;
	NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil];
	/* The hover like WM_MOUSEHOVER of Windows (TrackMouseEvent): the mouse stays without a button for a moment (OnMouseHover,
	   the tooltips of EditControl). Another event of the mouse cancels it */
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(mffHover) object:nil];
	mffOnMouse(ctrl, action, button, (int)p.x, (int)p.y, mffShift([e modifierFlags]));
	if (action == 2 && button == -1) {
		self.mffHoverPoint = p;
		[self performSelector:@selector(mffHover) withObject:nil afterDelay:0.4];
	}
}
- (void)mffHover {
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnMouse(ctrl, 6, -1, (int)self.mffHoverPoint.x, (int)self.mffHoverPoint.y, 0);
}
- (void)mouseDown:(NSEvent *)e {
	if ([self acceptsFirstResponder]) [[self window] makeFirstResponder:self];
	[self mouse:e action:0 button:0];
	if ([e clickCount] == 2 && mffGetCtrl(self)) mffOnDblClick(mffGetCtrl(self));
}
- (void)mouseUp:(NSEvent *)e {
	[self mouse:e action:1 button:0];
	if (mffGetCtrl(self) && [e clickCount] == 1 && [self superview] != nil && [[self window] contentView] != self) mffOnClick(mffGetCtrl(self));
}
- (void)rightMouseDown:(NSEvent *)e { [self mouse:e action:0 button:1]; }
- (void)rightMouseUp:(NSEvent *)e { [self mouse:e action:1 button:1]; }
- (void)otherMouseDown:(NSEvent *)e { [self mouse:e action:0 button:2]; }
- (void)otherMouseUp:(NSEvent *)e { [self mouse:e action:1 button:2]; }
- (void)mouseMoved:(NSEvent *)e { [self mouse:e action:2 button:-1]; }
- (void)mouseDragged:(NSEvent *)e { [self mouse:e action:2 button:0]; }
- (void)rightMouseDragged:(NSEvent *)e { [self mouse:e action:2 button:1]; }
- (void)mouseExited:(NSEvent *)e { [self mouse:e action:3 button:-1]; }
- (void)scrollWheel:(NSEvent *)e {
	void *ctrl = mffGetCtrl(self);
	if (!ctrl) { [super scrollWheel:e]; return; }
	NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil];
	if ([e scrollingDeltaY] != 0) mffOnMouse(ctrl, 4, [e scrollingDeltaY] > 0 ? 1 : -1, (int)p.x, (int)p.y, mffShift([e modifierFlags]));
	if ([e scrollingDeltaX] != 0) mffOnMouse(ctrl, 5, [e scrollingDeltaX] > 0 ? 1 : -1, (int)p.x, (int)p.y, mffShift([e modifierFlags]));
}
- (void)keyDown:(NSEvent *)e {
	void *ctrl = mffGetCtrl(self);
	int handled = 0;
	/* Ctrl of the shortcuts of the menus is the Command key: Control+C... (as on Windows, and of another keyboard layout)
	   chooses the item of Command+C too */
	NSEventModifierFlags mods = [e modifierFlags];
	if ((mods & NSEventModifierFlagControl) && !(mods & NSEventModifierFlagCommand)) {
		int vk = mffVirtualKey(e);
		NSString *key = ((vk >= 'A' && vk <= 'Z') || (vk >= '0' && vk <= '9')) ? [[NSString stringWithFormat:@"%C", (unichar)vk] lowercaseString] : [e charactersIgnoringModifiers];
		NSEvent *c = [NSEvent keyEventWithType:[e type] location:[e locationInWindow] modifierFlags:(mods & ~NSEventModifierFlagControl) | NSEventModifierFlagCommand timestamp:[e timestamp] windowNumber:[e windowNumber] context:nil characters:key charactersIgnoringModifiers:key isARepeat:[e isARepeat] keyCode:[e keyCode]];
		if ([[NSApp mainMenu] performKeyEquivalent:c]) return;
	}
	if (ctrl) {
		handled = mffOnKey(ctrl, 0, mffVirtualKey(e), mffShift([e modifierFlags]));
		NSString *chars = [e characters];
		if (!handled && [chars length] == 1 && !([e modifierFlags] & NSEventModifierFlagCommand)) {
			unichar c = [chars characterAtIndex:0];
			if (c >= 32 && c != 127 && (c < 0xF700 || c > 0xF8FF)) handled = mffOnKey(ctrl, 2, c, mffShift([e modifierFlags]));
			else if (c == 13 || c == 9 || c == 8 || c == 27) handled = mffOnKey(ctrl, 2, c, mffShift([e modifierFlags]));
		}
	}
	if (!handled) [super keyDown:e];
}
- (void)keyUp:(NSEvent *)e {
	void *ctrl = mffGetCtrl(self);
	if (!ctrl || !mffOnKey(ctrl, 1, mffVirtualKey(e), mffShift([e modifierFlags]))) [super keyUp:e];
}
- (BOOL)becomeFirstResponder {
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnKey(ctrl, 3, 0, 0);
	return YES;
}
- (BOOL)resignFirstResponder {
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnKey(ctrl, 4, 0, 0);
	return YES;
}
@end

/* The actions of the controls and the notifications of the windows, the text fields and the tables */
@interface MffTarget : NSObject <NSWindowDelegate, NSTextFieldDelegate, NSSearchFieldDelegate, NSTextViewDelegate, NSTableViewDataSource, NSTableViewDelegate, NSComboBoxDelegate>
- (void)tableDoubleClick:(NSTableView *)t;
@property (nonatomic, strong) NSMutableDictionary<NSValue *, NSTimer *> *timers;
@end

static MffTarget *mffTarget(void) {
	static MffTarget *t;
	if (!t) {
		t = [[MffTarget alloc] init];
		t.timers = [NSMutableDictionary dictionary];
	}
	return t;
}

/* The checked rows of a CheckedListBox (nil - a list without check boxes) */
static NSMutableIndexSet *mffChecks(id table) {
	NSMutableIndexSet *s = objc_getAssociatedObject(table, &kMffChecksKey);
	if (!s) {
		s = [NSMutableIndexSet indexSet];
		objc_setAssociatedObject(table, &kMffChecksKey, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	}
	return s;
}

/* The text of a cell without Chr(1) picture Chr(1) */
static NSString *mffCellText(NSString *s) {
	if ([s hasPrefix:@"\x01"]) {
		NSRange end = [s rangeOfString:@"\x01" options:0 range:NSMakeRange(1, [s length] - 1)];
		if (end.location != NSNotFound) return [s substringFromIndex:end.location + 1];
	}
	return s;
}

/* The text of a cell with the picture of Chr(1) path Chr(1) in its place */
static id mffCellValue(NSString *s) {
	NSRange start = [s rangeOfString:@"\x01"];
	if (start.location == NSNotFound) return s;
	NSRange end = [s rangeOfString:@"\x01" options:0 range:NSMakeRange(start.location + 1, [s length] - start.location - 1)];
	if (end.location == NSNotFound) return s;
	static NSCache *images;
	if (!images) images = [[NSCache alloc] init];
	NSString *path = [s substringWithRange:NSMakeRange(start.location + 1, end.location - start.location - 1)];
	NSDictionary *attrs = @{NSFontAttributeName: [NSFont systemFontOfSize:[NSFont systemFontSize]], NSForegroundColorAttributeName: [NSColor controlTextColor]};
	/* The indent and the sign are in the columns of a tab stop: they are spaces and a sign of a font with different widths, the pictures were not one under the other */
	NSString *prefix = [s substringToIndex:start.location];
	NSString *sign = [prefix stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	NSUInteger spaces = 0;
	while (spaces < [prefix length] && [prefix characterAtIndex:spaces] == ' ') spaces++;
	if ([prefix length]) {
		CGFloat stop = (spaces / 4 + 1) * 14;
		NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
		[ps setTabStops:@[[[NSTextTab alloc] initWithType:NSLeftTabStopType location:stop]]];
		[ps setFirstLineHeadIndent:[sign length] ? stop - 14 : 0];
		NSMutableDictionary *m = [attrs mutableCopy];
		m[NSParagraphStyleAttributeName] = ps;
		attrs = m;
		prefix = [sign stringByAppendingString:@"\t"];
	}
	NSMutableAttributedString *r = [[NSMutableAttributedString alloc] initWithString:prefix attributes:attrs];
	NSImage *img = [path length] ? [images objectForKey:path] : nil;
	if (!img && [path length]) {
		img = [[NSImage alloc] initWithContentsOfFile:path];
		if (img) [images setObject:img forKey:path];
	}
	if (img) {
		NSTextAttachment *a = [[NSTextAttachment alloc] init];
		[a setImage:img];
		[a setBounds:NSMakeRect(0, -3, 16, 16)];
		[r appendAttributedString:[NSAttributedString attributedStringWithAttachment:a]];
		[r appendAttributedString:[[NSAttributedString alloc] initWithString:@" " attributes:attrs]];
	}
	[r appendAttributedString:[[NSAttributedString alloc] initWithString:[s substringFromIndex:end.location + 1] attributes:attrs]];
	return r;
}

/* The items of a list (NSTableView of a ListControl) */
static char kMffItemsKey;
static NSMutableArray<NSString *> *mffItems(id table) {
	NSMutableArray *a = objc_getAssociatedObject(table, &kMffItemsKey);
	if (!a) {
		a = [NSMutableArray array];
		objc_setAssociatedObject(table, &kMffItemsKey, a, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	}
	return a;
}

/* The views of a ListView other than the rows: the grid shows the items of its table, which stays the model of the list
   (its selection, its events) without being in the scroll view */
static char kMffTableScrollKey;
static NSScrollView *mffTableScroll(NSTableView *t) {
	return [t enclosingScrollView] ?: objc_getAssociatedObject(t, &kMffTableScrollKey);
}

@class MffIconSource;

@interface MffIconGrid : NSCollectionView
@property (nonatomic, weak) NSTableView *table;
/* The data source and the delegate (NSCollectionView sends the delegate methods of itself on to its delegate: not itself) */
@property (nonatomic, strong) MffIconSource *source;
@property (nonatomic) BOOL small;
@property (nonatomic) NSInteger clickedRow;
- (void)refresh;
- (void)syncSelection;
- (BOOL)mffSyncing;
- (NSRect)rectOfItem:(NSInteger)i;
@end

@interface MffTableView : NSTableView
@property (nonatomic, weak) MffIconGrid *grid;
@end

@implementation MffTableView
- (void)reloadData { [super reloadData]; [self.grid refresh]; }
- (void)selectRowIndexes:(NSIndexSet *)i byExtendingSelection:(BOOL)e { [super selectRowIndexes:i byExtendingSelection:e]; [self.grid syncSelection]; }
- (void)deselectAll:(id)sender { [super deselectAll:sender]; [self.grid syncSelection]; }
/* The right button: NSTableView keeps it for its own menu (none), the control gets it like the other views (mffOnMouse:
   OnMouseDown, OnMouseUp, its ContextMenu). The row under the mouse is selected first, as the commands of the menu use it */
- (void)rightMouseDown:(NSEvent *)e {
	NSScrollView *s = mffTableScroll(self);
	void *ctrl = s ? mffGetCtrl(s) : NULL;
	if (!ctrl) { [super rightMouseDown:e]; return; }
	NSInteger row = [self rowAtPoint:[self convertPoint:[e locationInWindow] fromView:nil]];
	if (row >= 0 && ![self isRowSelected:row]) [self selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
	NSPoint p = [s convertPoint:[e locationInWindow] fromView:nil];
	int y = [s isFlipped] ? (int)p.y : (int)(NSHeight([s bounds]) - p.y);
	mffOnMouse(ctrl, 0, 1, (int)p.x, y, mffShift([e modifierFlags]));
	/* the menu tracking of the right button takes its release: up at once */
	mffOnMouse(ctrl, 1, 1, (int)p.x, y, mffShift([e modifierFlags]));
}
@end

/* ---- TreeView: NSOutlineView. The nodes of mffTreeSet (their index is the one of the FreeBASIC side), the rows are
   views of the table (NSTableCellView: the picture and the text in the middle of the row) ---- */
@interface MffTreeItem : NSObject
@property (nonatomic) int index;
@property (nonatomic) BOOL expanded;
@property (nonatomic, copy) NSString *text;
/* TreeListView: the texts of the other columns */
@property (nonatomic, strong) NSArray<NSString *> *cells;
@property (nonatomic, strong) NSImage *image;
@property (nonatomic, strong) NSMutableArray<MffTreeItem *> *children;
@end

@implementation MffTreeItem
@end

@interface MffOutlineView : NSOutlineView <NSOutlineViewDataSource, NSOutlineViewDelegate, NSTextFieldDelegate>
@property (nonatomic, strong) NSMutableArray<MffTreeItem *> *roots;
/* The program gives the nodes, opens or selects them: no events */
@property (nonatomic) BOOL program;
@property (nonatomic) BOOL editable;
@end

@implementation MffOutlineView
- (void *)ctrl {
	NSScrollView *s = [self enclosingScrollView];
	return s ? mffGetCtrl(s) : NULL;
}
- (MffTreeItem *)itemOfView:(NSView *)v {
	NSInteger row = [self rowForView:v];
	return row >= 0 ? [self itemAtRow:row] : nil;
}
/* The right button like MffTableView: the row under the mouse is selected, then the mouse events of the control */
- (void)rightMouseDown:(NSEvent *)e {
	NSScrollView *s = [self enclosingScrollView];
	void *ctrl = [self ctrl];
	if (!ctrl) { [super rightMouseDown:e]; return; }
	NSInteger row = [self rowAtPoint:[self convertPoint:[e locationInWindow] fromView:nil]];
	if (row >= 0 && ![self isRowSelected:row]) [self selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
	NSPoint p = [s convertPoint:[e locationInWindow] fromView:nil];
	int y = [s isFlipped] ? (int)p.y : (int)(NSHeight([s bounds]) - p.y);
	mffOnMouse(ctrl, 0, 1, (int)p.x, y, mffShift([e modifierFlags]));
	mffOnMouse(ctrl, 1, 1, (int)p.x, y, mffShift([e modifierFlags]));
}
- (NSArray *)nodesOf:(id)item { return item ? ((MffTreeItem *)item).children : self.roots; }
- (NSInteger)outlineView:(NSOutlineView *)o numberOfChildrenOfItem:(id)item { return [[self nodesOf:item] count]; }
- (id)outlineView:(NSOutlineView *)o child:(NSInteger)i ofItem:(id)item { return [self nodesOf:item][i]; }
- (BOOL)outlineView:(NSOutlineView *)o isItemExpandable:(id)item { return [((MffTreeItem *)item).children count] > 0; }
- (NSView *)outlineView:(NSOutlineView *)o viewForTableColumn:(NSTableColumn *)c item:(id)item {
	MffTreeItem *it = item;
	NSUInteger column = c ? [[o tableColumns] indexOfObject:c] : 0;
	if (column > 0 && column != NSNotFound) {
		/* TreeListView: the text of another column */
		NSTableCellView *tv = [o makeViewWithIdentifier:@"mffCell" owner:self];
		if (!tv) {
			tv = [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
			[tv setIdentifier:@"mffCell"];
			NSTextField *tf = [NSTextField labelWithString:@""];
			[tf setLineBreakMode:NSLineBreakByTruncatingTail];
			[tf setTranslatesAutoresizingMaskIntoConstraints:NO];
			[tv addSubview:tf];
			[tv setTextField:tf];
			[NSLayoutConstraint activateConstraints:@[
				[tf.leadingAnchor constraintEqualToAnchor:tv.leadingAnchor constant:2],
				[tf.trailingAnchor constraintEqualToAnchor:tv.trailingAnchor constant:-2],
				[tf.centerYAnchor constraintEqualToAnchor:tv.centerYAnchor]]];
		}
		[tv.textField setStringValue:column - 1 < [it.cells count] ? it.cells[column - 1] : @""];
		return tv;
	}
	NSTableCellView *cv = [o makeViewWithIdentifier:@"mffNode" owner:self];
	if (!cv) {
		cv = [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
		[cv setIdentifier:@"mffNode"];
		NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, 16, 16)];
		[iv setImageScaling:NSImageScaleProportionallyUpOrDown];
		NSTextField *tf = [NSTextField labelWithString:@""];
		[tf setLineBreakMode:NSLineBreakByTruncatingTail];
		[tf setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
		[tf setDelegate:self];
		/* the picture and the text side by side (a hidden picture takes no place) in the middle of the row */
		NSStackView *sv = [NSStackView stackViewWithViews:@[iv, tf]];
		[sv setOrientation:NSUserInterfaceLayoutOrientationHorizontal];
		[sv setAlignment:NSLayoutAttributeCenterY];
		[sv setSpacing:4];
		[sv setTranslatesAutoresizingMaskIntoConstraints:NO];
		[cv addSubview:sv];
		[cv setImageView:iv];
		[cv setTextField:tf];
		[NSLayoutConstraint activateConstraints:@[
			[iv.widthAnchor constraintEqualToConstant:16], [iv.heightAnchor constraintEqualToConstant:16],
			[sv.leadingAnchor constraintEqualToAnchor:cv.leadingAnchor constant:2],
			[sv.trailingAnchor constraintLessThanOrEqualToAnchor:cv.trailingAnchor constant:-2],
			[sv.centerYAnchor constraintEqualToAnchor:cv.centerYAnchor]]];
	}
	[cv.imageView setImage:it.image];
	[cv.imageView setHidden:it.image == nil];
	[cv.textField setStringValue:it.text ?: @""];
	[cv.textField setEditable:self.editable];
	return cv;
}
- (BOOL)outlineView:(NSOutlineView *)o shouldExpandItem:(id)item {
	void *ctrl = [self ctrl];
	if (self.program || !ctrl) return YES;
	int r = mffOnExpand(ctrl, ((MffTreeItem *)item).index, 1);
	if (r == 2) dispatch_async(dispatch_get_main_queue(), ^{ mffOnExpand(ctrl, -1, 2); });
	return r == 1;
}
- (BOOL)outlineView:(NSOutlineView *)o shouldCollapseItem:(id)item {
	void *ctrl = [self ctrl];
	if (self.program || !ctrl) return YES;
	int r = mffOnExpand(ctrl, ((MffTreeItem *)item).index, 0);
	if (r == 2) dispatch_async(dispatch_get_main_queue(), ^{ mffOnExpand(ctrl, -1, 2); });
	return r == 1;
}
/* The open nodes in an opened node are opened too (NSOutlineView keeps them closed after mffTreeSet) */
- (void)outlineViewItemDidExpand:(NSNotification *)n {
	MffTreeItem *it = [n userInfo][@"NSObject"];
	it.expanded = YES;
	BOOL p = self.program;
	self.program = YES;
	for (MffTreeItem *c in it.children) if (c.expanded && ![self isItemExpanded:c]) [self expandItem:c];
	self.program = p;
}
- (void)outlineViewItemDidCollapse:(NSNotification *)n {
	((MffTreeItem *)[n userInfo][@"NSObject"]).expanded = NO;
}
- (void)outlineViewSelectionDidChange:(NSNotification *)n {
	void *ctrl = [self ctrl];
	if (self.program || mffSilent || !ctrl) return;
	MffTreeItem *it = [self selectedRow] >= 0 ? [self itemAtRow:[self selectedRow]] : nil;
	mffOnChange(ctrl, it ? it.index : -1);
}
- (void)nodeClick:(id)sender {
	void *ctrl = [self ctrl];
	MffTreeItem *it = [self clickedRow] >= 0 ? [self itemAtRow:[self clickedRow]] : nil;
	if (!ctrl || !it) return;
	mffDblClick = 2;
	mffOnChange(ctrl, it.index);
	mffDblClick = 0;
}
- (void)nodeDblClick:(id)sender {
	void *ctrl = [self ctrl];
	MffTreeItem *it = [self clickedRow] >= 0 ? [self itemAtRow:[self clickedRow]] : nil;
	if (!ctrl) return;
	if (it) {
		mffDblClick = 1;
		mffOnChange(ctrl, it.index);
		mffDblClick = 0;
	}
	mffOnDblClick(ctrl);
}
/* EditLabels: the program is asked before the text is changed (mffTableEditState 1), it gets the new text at the end (2) */
- (BOOL)control:(NSControl *)c textShouldBeginEditing:(NSText *)t {
	MffTreeItem *it = [self itemOfView:c];
	void *ctrl = [self ctrl];
	if (!it || !ctrl) return NO;
	mffEditText = nil;
	mffEditCancel = 0;
	mffEditState = 1;
	mffOnChange(ctrl, it.index);
	mffEditState = 0;
	mffEditText = nil;
	return !mffEditCancel;
}
/* Esc: the text of the node again, no change */
- (BOOL)control:(NSControl *)c textView:(NSTextView *)tv doCommandBySelector:(SEL)sel {
	if (sel != @selector(cancelOperation:)) return NO;
	MffTreeItem *it = [self itemOfView:c];
	[c abortEditing];
	[(NSTextField *)c setStringValue:it.text ?: @""];
	[[self window] makeFirstResponder:self];
	return YES;
}
- (void)controlTextDidEndEditing:(NSNotification *)n {
	NSTextField *f = [n object];
	MffTreeItem *it = [self itemOfView:f];
	void *ctrl = [self ctrl];
	if (!it || !ctrl) return;
	NSString *s = [f stringValue];
	if ([s isEqualToString:it.text ?: @""]) return;
	int index = it.index;
	dispatch_async(dispatch_get_main_queue(), ^{
		mffEditText = s;
		mffEditState = 2;
		mffOnChange(ctrl, index);
		mffEditState = 0;
		mffEditText = nil;
	});
}
@end

static NSInteger mffClickedRow(NSTableView *t) {
	MffIconGrid *g = [t isKindOfClass:[MffTableView class]] ? ((MffTableView *)t).grid : nil;
	return g ? g.clickedRow : [t clickedRow];
}

/* An item of the icon view: the picture and the text (under the picture, or beside it in the small icons and the list) */
@interface MffFlipView : NSView
@end

@implementation MffFlipView
- (BOOL)isFlipped { return YES; }
@end

@interface MffIconItem : NSCollectionViewItem
@property (nonatomic) BOOL small;
@end

@implementation MffIconItem
- (void)loadView {
	MffFlipView *v = [[MffFlipView alloc] initWithFrame:NSMakeRect(0, 0, 112, 92)];
	[v setWantsLayer:YES];
	NSImageView *iv = [[NSImageView alloc] initWithFrame:NSZeroRect];
	[iv setImageScaling:NSImageScaleProportionallyUpOrDown];
	NSTextField *tf = [NSTextField wrappingLabelWithString:@""];
	[tf setFont:[NSFont systemFontOfSize:12]];
	[v addSubview:iv];
	[v addSubview:tf];
	[self setView:v];
	[self setImageView:iv];
	[self setTextField:tf];
}
- (void)viewDidLayout {
	[super viewDidLayout];
	NSRect r = [[self view] bounds];
	if (self.small) {
		[[self imageView] setFrame:NSMakeRect(4, (NSHeight(r) - 16) / 2, 16, 16)];
		[[self textField] setFrame:NSMakeRect(24, (NSHeight(r) - 17) / 2, NSWidth(r) - 28, 17)];
		[[self textField] setAlignment:NSTextAlignmentLeft];
		[[[self textField] cell] setLineBreakMode:NSLineBreakByTruncatingTail];
		[[self textField] setMaximumNumberOfLines:1];
	} else {
		[[self imageView] setFrame:NSMakeRect(NSMidX(r) - 24, 6, 48, 48)];
		[[self textField] setFrame:NSMakeRect(4, 56, NSWidth(r) - 8, 34)];
		[[self textField] setAlignment:NSTextAlignmentCenter];
		[[[self textField] cell] setLineBreakMode:NSLineBreakByWordWrapping];
		[[self textField] setMaximumNumberOfLines:2];
	}
}
- (void)mffShowSelected {
	BOOL s = [self isSelected];
	[[self view] layer].backgroundColor = s ? [[NSColor selectedContentBackgroundColor] CGColor] : [[NSColor clearColor] CGColor];
	[[self view] layer].cornerRadius = 4;
	[[self textField] setTextColor:s ? [NSColor alternateSelectedControlTextColor] : [NSColor controlTextColor]];
}
- (void)setSelected:(BOOL)s {
	[super setSelected:s];
	[self mffShowSelected];
}
@end

@interface MffIconSource : NSObject <NSCollectionViewDataSource, NSCollectionViewDelegate>
@property (nonatomic, weak) MffIconGrid *grid;
@end

/* The icons, the small icons and the list of a ListView: NSCollectionView with the items of its table, the table keeps the
   selection and gives the events */
@implementation MffIconGrid {
	BOOL syncing;
}
- (instancetype)initWithFrame:(NSRect)f {
	self = [super initWithFrame:f];
	if (!self) return nil;
	NSCollectionViewFlowLayout *l = [[NSCollectionViewFlowLayout alloc] init];
	[l setMinimumInteritemSpacing:0];
	[l setMinimumLineSpacing:0];
	[l setItemSize:NSMakeSize(112, 92)];
	[self setCollectionViewLayout:l];
	self.source = [[MffIconSource alloc] init];
	self.source.grid = self;
	[self setDataSource:self.source];
	[self setDelegate:self.source];
	[self setSelectable:YES];
	[self setBackgroundColors:@[[NSColor controlBackgroundColor]]];
	[self registerClass:[MffIconItem class] forItemWithIdentifier:@"mffIcon"];
	return self;
}
- (BOOL)mffSyncing { return syncing; }
/* The selection of the table on the grid */
- (void)syncSelection {
	NSInteger sel = [self.table selectedRow];
	syncing = YES;
	[self setSelectionIndexPaths:sel >= 0 && sel < [self numberOfItemsInSection:0] ? [NSSet setWithObject:[NSIndexPath indexPathForItem:sel inSection:0]] : [NSSet set]];
	syncing = NO;
}
- (void)refresh {
	[(NSCollectionViewFlowLayout *)[self collectionViewLayout] setItemSize:self.small ? NSMakeSize(190, 24) : NSMakeSize(112, 92)];
	syncing = YES;
	[self reloadData];
	syncing = NO;
	[self syncSelection];
}
- (NSRect)rectOfItem:(NSInteger)i {
	return [[self layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForItem:i inSection:0]] frame];
}
- (void)mouseDown:(NSEvent *)e {
	NSIndexPath *ip = [self indexPathForItemAtPoint:[self convertPoint:[e locationInWindow] fromView:nil]];
	self.clickedRow = ip ? [ip item] : -1;
	[super mouseDown:e];
	if ([e clickCount] == 2 && self.clickedRow >= 0) [mffTarget() tableDoubleClick:self.table];
}
@end

@implementation MffIconSource
- (NSInteger)collectionView:(NSCollectionView *)c numberOfItemsInSection:(NSInteger)section {
	return [mffItems(self.grid.table) count];
}
- (NSCollectionViewItem *)collectionView:(NSCollectionView *)c itemForRepresentedObjectAtIndexPath:(NSIndexPath *)ip {
	MffIconGrid *g = self.grid;
	MffIconItem *it = [c makeItemWithIdentifier:@"mffIcon" forIndexPath:ip];
	NSArray *items = mffItems(g.table);
	NSInteger i = [ip item];
	id item = i < (NSInteger)[items count] ? items[i] : @"";
	NSString *cell = [item isKindOfClass:[NSArray class]] ? ([item count] ? item[0] : @"") : item;
	NSImage *img = nil;
	if ([cell hasPrefix:@"\x01"]) {
		NSRange end = [cell rangeOfString:@"\x01" options:0 range:NSMakeRange(1, [cell length] - 1)];
		if (end.location != NSNotFound) img = [[NSImage alloc] initWithContentsOfFile:[cell substringWithRange:NSMakeRange(1, end.location - 1)]];
	}
	it.small = g.small;
	[[it imageView] setImage:img ?: [NSImage imageNamed:NSImageNameMultipleDocuments]];
	[[it textField] setStringValue:mffCellText(cell)];
	[it mffShowSelected];
	[[it view] setNeedsLayout:YES];
	return it;
}
/* The user selects: the table selects the row (its events) */
- (void)collectionView:(NSCollectionView *)c didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)ips {
	MffIconGrid *g = self.grid;
	if ([g mffSyncing]) return;
	NSInteger i = [[ips anyObject] item];
	if (i != [g.table selectedRow]) [g.table selectRowIndexes:[NSIndexSet indexSetWithIndex:i] byExtendingSelection:NO];
}
- (void)collectionView:(NSCollectionView *)c didDeselectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)ips {
	MffIconGrid *g = self.grid;
	if ([g mffSyncing] || [[g selectionIndexPaths] count]) return;
	[g.table deselectAll:nil];
}
@end

@implementation MffTarget
- (void)action:(id)sender {
	void *ctrl = mffGetCtrl(sender);
	if (!ctrl) return;
	if ([sender isKindOfClass:[NSDatePicker class]]) {
		mffOnChange(ctrl, mffPositionGet((__bridge void *)sender));
		return;
	}
	if ([sender isKindOfClass:[NSPopUpButton class]] || [sender isKindOfClass:[NSSlider class]] || [sender isKindOfClass:[NSStepper class]]) {
		mffOnChange(ctrl, [sender isKindOfClass:[NSPopUpButton class]] ? (int)[sender indexOfSelectedItem] : [sender intValue]);
		return;
	}
	mffOnClick(ctrl);
}
- (BOOL)windowShouldClose:(NSWindow *)w {
	void *ctrl = mffGetCtrl(w);
	if (!ctrl) return YES;
	/* The form decides (OnClose): it hides the window itself */
	mffOnClose(ctrl);
	return NO;
}
- (void)windowDidResize:(NSNotification *)n {
	NSWindow *w = [n object];
	void *ctrl = mffGetCtrl(w);
	if (!ctrl || mffSettingFrame) return;
	NSRect f = [w frame];
	NSRect s = [[[NSScreen screens] firstObject] frame];
	mffInWindowEvent = YES;
	/* Resized at its left or top edge the window moved too */
	mffOnMove(ctrl, (int)f.origin.x, (int)(s.size.height - f.origin.y - f.size.height));
	mffOnResize(ctrl, (int)f.size.width, (int)f.size.height);
	mffInWindowEvent = NO;
}
- (void)windowDidMove:(NSNotification *)n {
	NSWindow *w = [n object];
	void *ctrl = mffGetCtrl(w);
	if (!ctrl || mffSettingFrame) return;
	NSRect f = [w frame];
	NSRect s = [[[NSScreen screens] firstObject] frame];
	mffInWindowEvent = YES;
	mffOnMove(ctrl, (int)f.origin.x, (int)(s.size.height - f.origin.y - f.size.height));
	mffInWindowEvent = NO;
}
- (void)controlTextDidChange:(NSNotification *)n {
	void *ctrl = mffGetCtrl([n object]);
	if (ctrl) mffOnChange(ctrl, 0);
}
- (void)textDidChange:(NSNotification *)n {
	/* The NSTextView of a TextArea: the control is the one of its scroll view */
	NSView *v = [n object];
	while (v && !mffGetCtrl(v)) v = [v superview];
	if (v) mffOnChange(mffGetCtrl(v), 0);
}
- (void)comboBoxSelectionDidChange:(NSNotification *)n {
	NSComboBox *c = [n object];
	void *ctrl = mffGetCtrl(c);
	if (ctrl) mffOnChange(ctrl, (int)[c indexOfSelectedItem]);
}
- (NSInteger)numberOfRowsInTableView:(NSTableView *)t { return [mffItems(t) count]; }
- (id)tableView:(NSTableView *)t objectValueForTableColumn:(NSTableColumn *)c row:(NSInteger)row {
	/* The row being edited: its text without the indent, the sign and the picture */
	if (mffEditText && t == mffEditTable && row == mffEditRow && (mffEditStarting || [t editedRow] == row)) return mffEditText;
	NSArray *a = mffItems(t);
	if (row >= (NSInteger)[a count]) return @"";
	id item = a[row];
	if ([item isKindOfClass:[NSArray class]]) {
		NSUInteger i = [[t tableColumns] indexOfObject:c];
		return i < [item count] ? mffCellValue(item[i]) : @"";
	}
	if (objc_getAssociatedObject(t, &kMffChecksKey)) return [([mffChecks(t) containsIndex:row] ? @"\u2611 " : @"\u2610 ") stringByAppendingString:item];
	return mffCellValue(item);
}
/* A click on the selected row of an editable column: the program is asked (the tables without mffTableSetEditable
   keep the editing of NSTableView) */
- (BOOL)tableView:(NSTableView *)t shouldEditTableColumn:(NSTableColumn *)c row:(NSInteger)row {
	if (!objc_getAssociatedObject(t, &kMffEditableKey)) return YES;
	NSView *v = mffTableScroll(t);
	void *ctrl = v ? mffGetCtrl(v) : NULL;
	if (!ctrl || row < 0) return NO;
	mffEditText = nil;
	mffEditCancel = 0;
	mffEditState = 1;
	mffOnChange(ctrl, (int)row);
	mffEditState = 0;
	if (mffEditCancel) { mffEditText = nil; return NO; }
	mffEditTable = t;
	mffEditRow = row;
	/* The editor takes the text of the row right after this: then [t editedRow] is the row */
	mffEditStarting = YES;
	dispatch_async(dispatch_get_main_queue(), ^{ mffEditStarting = NO; });
	return YES;
}
/* The end of the editing (not after Esc): the program changes the text of the row after it */
- (void)tableView:(NSTableView *)t setObjectValue:(id)o forTableColumn:(NSTableColumn *)c row:(NSInteger)row {
	if (!objc_getAssociatedObject(t, &kMffEditableKey)) return;
	NSView *v = mffTableScroll(t);
	void *ctrl = v ? mffGetCtrl(v) : NULL;
	NSString *s = [o isKindOfClass:[NSString class]] ? o : ([o isKindOfClass:[NSAttributedString class]] ? [o string] : [o description]);
	mffEditText = nil;
	mffEditRow = -1;
	if (!ctrl || row < 0) return;
	dispatch_async(dispatch_get_main_queue(), ^{
		mffEditText = s;
		mffEditState = 2;
		mffOnChange(ctrl, (int)row);
		mffEditState = 0;
		mffEditText = nil;
	});
}
- (void)tableViewSelectionDidChange:(NSNotification *)n {
	if (mffSilent) return;
	NSTableView *t = [n object];
	NSView *v = mffTableScroll(t);
	void *ctrl = v ? mffGetCtrl(v) : NULL;
	if (objc_getAssociatedObject(t, &kMffFileViewKey)) { mffFileViewChoose(t, v, [t selectedRow], NO); return; }
	if (ctrl) mffOnChange(ctrl, (int)[t selectedRow]);
}
/* A click on a row of a CheckedListBox changes its check box */
- (void)tableClick:(NSTableView *)t {
	NSInteger row = mffClickedRow(t);
	if (row < 0 || !objc_getAssociatedObject(t, &kMffChecksKey)) return;
	if ([mffChecks(t) containsIndex:row]) [mffChecks(t) removeIndex:row]; else [mffChecks(t) addIndex:row];
	[t reloadData];
	void *ctrl = mffGetCtrl([t enclosingScrollView]);
	if (ctrl) mffOnChange(ctrl, (int)row);
}
- (void)buttonsClick:(NSButton *)b {
	void *ctrl = mffGetCtrl([b superview]);
	if (!ctrl) return;
	mffPopupAnchor = b;
	mffOnChange(ctrl, (int)[b tag]);
	mffPopupAnchor = nil;
}
- (void)popupChosen:(NSMenuItem *)m {
	mffPopupResult = (int)[m tag];
}
- (void)menuBarChosen:(NSMenuItem *)m {
	mffOnMenu((int)[m tag]);
}
- (BOOL)validateMenuItem:(NSMenuItem *)m {
	if ([m action] != @selector(menuBarChosen:)) return [m isEnabled];
	int state = mffMenuState((int)[m tag]);
	if (state < 0) return [m isEnabled];
	[m setState:(state & 2) ? NSControlStateValueOn : NSControlStateValueOff];
	return (state & 1) != 0;
}
- (void)tableDoubleClick:(NSTableView *)t {
	NSView *v = mffTableScroll(t);
	void *ctrl = v ? mffGetCtrl(v) : NULL;
	if (!ctrl) return;
	if (objc_getAssociatedObject(t, &kMffFileViewKey)) { mffFileViewChoose(t, v, [t clickedRow], YES); return; }
	/* ListView, TreeView: the double click is a change with TableDblClick */
	if (objc_getAssociatedObject(t, &kMffTableKey)) {
		mffDblClick = 1;
		mffOnChange(ctrl, (int)mffClickedRow(t));
		mffDblClick = 0;
	}
	mffOnDblClick(ctrl);
}
- (void)timerFired:(NSTimer *)t {
	mffOnTimer([[t userInfo] pointerValue]);
}
@end

/* ScrollControl: a scroll view, its controls are in the document view (flipped like MffView). The document has the size
   of the visible area or more, up to the right and the bottom edge of the controls: it is computed again after a control
   was added, removed or moved (mffViewSetBounds) and after a new size of the scroll view, once for all of them */
@interface MffScrollDocument : MffView
@property (nonatomic) BOOL mffUpdatePending;
- (void)mffScheduleUpdate;
@end

@interface MffScrollControl : NSScrollView
@end

@implementation MffScrollDocument
- (void)didAddSubview:(NSView *)v { [super didAddSubview:v]; [self mffScheduleUpdate]; }
- (void)willRemoveSubview:(NSView *)v { [super willRemoveSubview:v]; [self mffScheduleUpdate]; }
- (void)mffScheduleUpdate {
	if (self.mffUpdatePending) return;
	self.mffUpdatePending = YES;
	__weak MffScrollDocument *me = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		MffScrollDocument *d = me;
		if (!d) return;
		d.mffUpdatePending = NO;
		[d mffUpdateSize];
	});
}
- (void)mffUpdateSize {
	NSScrollView *s = [self enclosingScrollView];
	if (!s) return;
	NSSize c = [s contentSize];
	CGFloat w = c.width, h = c.height;
	for (NSView *v in [self subviews]) {
		if ([v isHidden]) continue;
		w = MAX(w, NSMaxX([v frame]));
		h = MAX(h, NSMaxY([v frame]));
	}
	if (!NSEqualSizes([self frame].size, NSMakeSize(w, h))) [self setFrameSize:NSMakeSize(w, h)];
}
@end

@implementation MffScrollControl
- (BOOL)isFlipped { return YES; }
- (void)setFrameSize:(NSSize)s {
	[super setFrameSize:s];
	if ([[self documentView] isKindOfClass:[MffScrollDocument class]]) [(MffScrollDocument *)[self documentView] mffScheduleUpdate];
}
@end

/* The object of a handle: the NSWindow of a form or a view */
static id mffObj(void *view) {
	return (__bridge id)view;
}

static NSWindow *mffWindow(void *view) {
	id o = mffObj(view);
	return [o isKindOfClass:[NSWindow class]] ? o : nil;
}

static NSView *mffView(void *view) {
	id o = mffObj(view);
	return [o isKindOfClass:[NSView class]] ? o : nil;
}

/* The table of a ListControl in its scroll view */
static NSTableView *mffTable(void *view) {
	NSView *v = mffView(view);
	if ([v isKindOfClass:[NSScrollView class]] && [[(NSScrollView *)v documentView] isKindOfClass:[MffIconGrid class]]) return ((MffIconGrid *)[(NSScrollView *)v documentView]).table;
	if ([v isKindOfClass:[NSScrollView class]] && [[(NSScrollView *)v documentView] isKindOfClass:[NSTableView class]]) return [(NSScrollView *)v documentView];
	return nil;
}

static NSTextView *mffTextView(void *view) {
	NSView *v = mffView(view);
	if ([v isKindOfClass:[NSScrollView class]] && [[(NSScrollView *)v documentView] isKindOfClass:[NSTextView class]]) return [(NSScrollView *)v documentView];
	return nil;
}

/* A GroupBox: the coordinates of its controls are from the top left corner of its frame like on Windows (the content
   view of NSBox is smaller than the box by the title and the margins) */
/* A scroll bar with the thumb of the size of the page (NSSlider has no page, NSScroller of the system hides itself) */
/* HScrollBar, VScrollBar, ScrollBarControl: NSScroller with the range, the page and the position of the control. NSScroller
   takes its direction from its first frame: the view has a new one when it becomes higher than wide or the other way */
@interface MffScrollBar : NSView
@property (nonatomic) int mffMin, mffMax, mffPage, mffPos;
@property (nonatomic, strong) NSScroller *scroller;
/* The direction of the scroller (its frame follows the one of the view before it is made again) */
@property (nonatomic) BOOL vertical;
- (void)mffMake;
- (void)mffSync;
@end

@implementation MffScrollBar
- (void)mffMake {
	NSRect b = [self bounds];
	BOOL vertical = b.size.height > b.size.width;
	if (self.scroller && self.vertical == vertical) {
		[self.scroller setFrame:b];
		return;
	}
	[self.scroller removeFromSuperview];
	/* The first frame gives the direction */
	NSScroller *s = [[NSScroller alloc] initWithFrame:vertical ? NSMakeRect(0, 0, 16, MAX(NSHeight(b), 32)) : NSMakeRect(0, 0, MAX(NSWidth(b), 32), 16)];
	[s setFrame:b];
	/* Always on the screen with its track (an overlay scroller is hidden until it scrolls) */
	[s setScrollerStyle:NSScrollerStyleLegacy];
	[s setTarget:self];
	[s setAction:@selector(mffScroll:)];
	[s setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
	[self addSubview:s];
	self.scroller = s;
	self.vertical = vertical;
	[self mffSync];
}
- (void)setFrameSize:(NSSize)s {
	[super setFrameSize:s];
	[self mffMake];
}
- (void)mffSync {
	NSScroller *s = self.scroller;
	int range = self.mffMax - self.mffMin;
	[s setEnabled:range > 0];
	[s setDoubleValue:range > 0 ? (double)(self.mffPos - self.mffMin) / range : 0];
	[s setKnobProportion:range <= 0 ? 1 : self.mffPage > 0 ? MIN(1.0, (double)self.mffPage / (range + self.mffPage)) : 0.1];
}
- (void)mffScroll:(NSScroller *)s {
	int range = self.mffMax - self.mffMin, step = self.mffPage > 0 ? self.mffPage : 1, v = self.mffPos;
	switch ([s hitPart]) {
	case NSScrollerDecrementPage: v -= step; break;
	case NSScrollerIncrementPage: v += step; break;
	case NSScrollerKnob:
	case NSScrollerKnobSlot: v = self.mffMin + (int)lround([s doubleValue] * range); break;
	default: return;
	}
	v = MAX(self.mffMin, MIN(v, self.mffMax));
	if (v == self.mffPos) { [self mffSync]; return; }
	self.mffPos = v;
	[self mffSync];
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnChange(ctrl, v);
}
@end

/* A LinkLabel: a text with links (the markup of a SysLink) */
@interface MffLinkField : NSTextField
@end

static NSString *mffLastLink = @"";

@implementation MffLinkField
- (void)mouseDown:(NSEvent *)e {
	NSAttributedString *text = [self attributedStringValue];
	NSTextStorage *storage = [[NSTextStorage alloc] initWithAttributedString:text];
	NSLayoutManager *layout = [[NSLayoutManager alloc] init];
	NSTextContainer *box = [[NSTextContainer alloc] initWithContainerSize:NSMakeSize(NSWidth([self bounds]) - 4, CGFLOAT_MAX)];
	[box setLineFragmentPadding:0];
	[layout addTextContainer:box];
	[storage addLayoutManager:layout];
	NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil];
	p.x -= 2;
	CGFloat part = 1;
	NSUInteger i = [layout characterIndexForPoint:p inTextContainer:box fractionOfDistanceBetweenInsertionPoints:&part];
	id link = i < [text length] ? [text attribute:NSLinkAttributeName atIndex:i effectiveRange:NULL] : nil;
	void *ctrl = mffGetCtrl(self);
	if (!link || !ctrl) { [super mouseDown:e]; return; }
	mffLastLink = [link isKindOfClass:[NSURL class]] ? ([[(NSURL *)link relativeString] stringByRemovingPercentEncoding] ?: [(NSURL *)link relativeString]) : [link description];
	mffOnChange(ctrl, 0);
}
@end

/* A designed form: a view in the panel of the designer, its title bar is a view above it (the place of the frame of a window) */
@interface MffDesignBar : NSView
@property (nonatomic, copy) NSString *mffTitle;
@end

@implementation MffDesignBar
- (BOOL)isFlipped { return YES; }
- (NSView *)hitTest:(NSPoint)p { return nil; }
- (void)drawRect:(NSRect)r {
	NSRect b = [self bounds];
	[[NSColor windowBackgroundColor] setFill];
	NSRectFill(b);
	[[NSColor separatorColor] setFill];
	NSRectFill(NSMakeRect(0, NSHeight(b) - 1, NSWidth(b), 1));
	NSArray *lights = @[[NSColor systemRedColor], [NSColor systemYellowColor], [NSColor systemGreenColor]];
	for (NSUInteger i = 0; i < 3; i++) {
		[(NSColor *)lights[i] setFill];
		[[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(8 + i * 20, (NSHeight(b) - 12) / 2, 12, 12)] fill];
	}
	NSDictionary *a = @{NSFontAttributeName: [NSFont titleBarFontOfSize:13], NSForegroundColorAttributeName: [NSColor labelColor]};
	NSSize s = self.mffTitle ? [self.mffTitle sizeWithAttributes:a] : NSZeroSize;
	[self.mffTitle drawAtPoint:NSMakePoint(MAX(72, (NSWidth(b) - s.width) / 2), (NSHeight(b) - s.height) / 2) withAttributes:a];
}
@end

@interface MffDesignedForm : MffView
@property (nonatomic, strong) MffDesignBar *bar;
/* The native control (NSButton, NSTextField...) under the mouse and the one which got the press */
@property (nonatomic, weak) NSView *mffHitView, *mffMouseView;
- (void)placeBar;
@end

@implementation MffDesignedForm
/* The native controls of the designed form do not take the mouse (a button would be pressed): the form gets the events
   and gives them to the designer as the ones of the control, like the views of MyFbFramework (its clicks and double
   clicks select the control and open its event) */
- (NSView *)hitTest:(NSPoint)p {
	NSView *hit = [super hitTest:p];
	self.mffHitView = nil;
	if (hit && hit != self && ![hit isKindOfClass:[MffView class]]) {
		NSView *v = hit;
		while (v && v != self && !mffGetCtrl(v)) v = [v superview];
		if (v && v != self) { self.mffHitView = v; return self; }
	}
	return hit;
}
- (void)mouse:(NSEvent *)e action:(int)action button:(int)button {
	NSView *v = self.mffMouseView;
	if (!v || !mffGetCtrl(v)) { [super mouse:e action:action button:button]; return; }
	NSPoint p = [v convertPoint:[e locationInWindow] fromView:nil];
	mffOnMouse(mffGetCtrl(v), action, button, (int)p.x, (int)p.y, mffShift([e modifierFlags]));
}
- (void)mouseDown:(NSEvent *)e {
	self.mffMouseView = self.mffHitView;
	if (!self.mffMouseView) { [super mouseDown:e]; return; }
	[self mouse:e action:0 button:0];
}
- (void)mouseUp:(NSEvent *)e {
	if (!self.mffMouseView) { [super mouseUp:e]; return; }
	[self mouse:e action:1 button:0];
	self.mffMouseView = nil;
}
- (void)rightMouseDown:(NSEvent *)e { self.mffMouseView = self.mffHitView; [self mouse:e action:0 button:1]; }
- (void)rightMouseUp:(NSEvent *)e { [self mouse:e action:1 button:1]; self.mffMouseView = nil; }
- (void)placeBar {
	NSView *p = [self superview];
	if (!p) { [self.bar removeFromSuperview]; return; }
	if (!self.bar) self.bar = [[MffDesignBar alloc] initWithFrame:NSZeroRect];
	if ([self.bar superview] != p) [p addSubview:self.bar positioned:NSWindowAbove relativeTo:self];
	NSRect f = [self frame];
	[self.bar setFrame:NSMakeRect(NSMinX(f), NSMinY(f) - 28, NSWidth(f), 28)];
	[self.bar setHidden:[self isHidden]];
}
- (void)viewDidMoveToSuperview { [super viewDidMoveToSuperview]; [self placeBar]; }
- (void)setFrame:(NSRect)f { [super setFrame:f]; [self placeBar]; }
- (void)setHidden:(BOOL)h { [super setHidden:h]; [self placeBar]; }
@end

/* A GroupBox: NSBox with its title; the child controls are in the client view over the whole box (flipped), Top 0 is
   the top of the group box like on Windows */
@interface MffBox : NSBox
@property (nonatomic, strong) MffView *client;
@end

@implementation MffBox
- (void)setFrameSize:(NSSize)s {
	[super setFrameSize:s];
	[self.client setFrame:[self bounds]];
}
@end

/* An ImageBox: the picture is NSImageView; the mouse and the Canvas are the ones of the view under it */
@interface MffImageView : NSImageView
@end

@implementation MffImageView
- (NSView *)hitTest:(NSPoint)p { return nil; }
@end

/* A tab of a TabControl: its picture before its text, its close button after it (the tabs at the top or at the bottom).
   Its size is the whole one also as the least one: the tabs that do not fit are scrolled, NSTabView does not shorten them */
@interface MffTabItem : NSTabViewItem
@property (nonatomic, strong) NSImage *mffImage;
@property (nonatomic) BOOL mffClosable;
/* The close button in the tab view, where the label was drawn */
@property (nonatomic) NSRect mffCloseRect;
@end

/* The NSTabView of a TabControl: the mouse is also the one of the control (OnClick, OnDblClick, its menu); the close
   buttons of the tabs are lit under the mouse, a click on one is a change with -1 - Index (TabControl.ProcessMessage) */
@interface MffTabStrip : NSTabView
@property (nonatomic, weak) MffTabItem *mffHot, *mffPressed;
/* The index of the first tab of the strip in the tabs of the control (the tabs that do not fit are scrolled) */
@property (nonatomic) NSInteger mffFirst;
@end

@implementation MffTabItem
- (BOOL)mffHorizontal {
	NSTabViewType t = [[self tabView] tabViewType];
	return t == NSTopTabsBezelBorder || t == NSBottomTabsBezelBorder;
}
- (NSSize)sizeOfLabel:(BOOL)computeMin {
	NSSize s = [super sizeOfLabel:NO];
	if (![self mffHorizontal]) return s;
	if (self.mffImage) s.width += 20;
	if (self.mffClosable) s.width += 20;
	return s;
}
- (void)drawLabel:(BOOL)shouldTruncate inRect:(NSRect)r {
	if ([self mffHorizontal]) {
		if (self.mffImage) {
			[self.mffImage drawInRect:NSMakeRect(NSMinX(r), NSMidY(r) - 8, 16, 16) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
			r.origin.x += 20;
			r.size.width -= 20;
		}
		if (self.mffClosable) {
			r.size.width -= 20;
			NSRect c = NSMakeRect(NSMaxX(r) + 4, NSMidY(r) - 8, 16, 16);
			self.mffCloseRect = c;
			MffTabStrip *strip = (MffTabStrip *)[self tabView];
			BOOL hot = strip.mffHot == self;
			if (hot) {
				[(strip.mffPressed == self ? [NSColor tertiaryLabelColor] : [NSColor quaternaryLabelColor]) setFill];
				[[NSBezierPath bezierPathWithRoundedRect:c xRadius:4 yRadius:4] fill];
			}
			NSBezierPath *x = [NSBezierPath bezierPath];
			NSRect g = NSInsetRect(c, 4.5, 4.5);
			[x moveToPoint:g.origin];
			[x lineToPoint:NSMakePoint(NSMaxX(g), NSMaxY(g))];
			[x moveToPoint:NSMakePoint(NSMinX(g), NSMaxY(g))];
			[x lineToPoint:NSMakePoint(NSMaxX(g), NSMinY(g))];
			[x setLineWidth:1.5];
			[x setLineCapStyle:NSLineCapStyleRound];
			[(hot ? [NSColor labelColor] : [NSColor secondaryLabelColor]) setStroke];
			[x stroke];
		}
	}
	[super drawLabel:shouldTruncate inRect:r];
}
@end

/* The fields "Caption Tab x Tab Picture" of a tab */
static void mffTabsItemSet(MffTabItem *item, NSArray<NSString *> *f) {
	[item setLabel:mffNoMnemonic(f[0])];
	item.mffClosable = [f count] > 1 && [f[1] length];
	item.mffImage = ([f count] > 2 && [f[2] length]) ? [[NSImage alloc] initWithContentsOfFile:f[2]] : nil;
	item.mffCloseRect = NSZeroRect;
}

@implementation MffTabStrip {
	NSTrackingArea *trackingArea;
}
- (void)updateTrackingAreas {
	if (trackingArea) [self removeTrackingArea:trackingArea];
	trackingArea = [[NSTrackingArea alloc] initWithRect:NSZeroRect options:NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect owner:self userInfo:nil];
	[self addTrackingArea:trackingArea];
	[super updateTrackingAreas];
}
/* The tab whose close button is under the point of the event */
- (MffTabItem *)mffCloseAt:(NSEvent *)e {
	NSPoint p = [self convertPoint:[e locationInWindow] fromView:nil];
	for (MffTabItem *item in [self tabViewItems])
		if ([item isKindOfClass:[MffTabItem class]] && item.mffClosable && NSPointInRect(p, item.mffCloseRect)) return item;
	return nil;
}
- (void)mffSetHot:(MffTabItem *)item {
	if (item == self.mffHot) return;
	self.mffHot = item;
	[self setNeedsDisplay:YES];
}
- (void)mouseMoved:(NSEvent *)e {
	[self mffSetHot:[self mffCloseAt:e]];
	[(NSView *)[self superview] mouseMoved:e];
}
- (void)mouseExited:(NSEvent *)e {
	[self mffSetHot:nil];
	[(NSView *)[self superview] mouseExited:e];
}
- (void)mouseDown:(NSEvent *)e {
	MffTabItem *c = [self mffCloseAt:e];
	if (c) {
		/* The close button: the tab is not selected */
		self.mffPressed = c;
		self.mffHot = c;
		[self setNeedsDisplay:YES];
		return;
	}
	[super mouseDown:e];
	[(NSView *)[self superview] mouseDown:e];
}
- (void)mouseDragged:(NSEvent *)e {
	if (self.mffPressed) {
		[self mffSetHot:[self mffCloseAt:e] == self.mffPressed ? self.mffPressed : nil];
		return;
	}
	[super mouseDragged:e];
}
- (void)mouseUp:(NSEvent *)e {
	MffTabItem *pressed = self.mffPressed;
	if (pressed) {
		self.mffPressed = nil;
		[self setNeedsDisplay:YES];
		void *ctrl = mffGetCtrl([self superview]);
		int index = (int)(self.mffFirst + [self indexOfTabViewItem:pressed]);
		if (ctrl && [self mffCloseAt:e] == pressed) dispatch_async(dispatch_get_main_queue(), ^{ mffOnChange(ctrl, -1 - index); });
		return;
	}
	[super mouseUp:e];
	[(NSView *)[self superview] mouseUp:e];
}
- (void)rightMouseDown:(NSEvent *)e { [(NSView *)[self superview] rightMouseDown:e]; }
- (void)rightMouseUp:(NSEvent *)e { [(NSView *)[self superview] rightMouseUp:e]; }
@end

/* A TabControl: NSTabView under its pages, the pages are its child controls over the content of the NSTabView (the
   margins of mffTabsMargins), only the one of the selected tab is visible. The tabs that do not fit: NSTabView has the
   ones around the selected tab, the arrows at its ends select the tab before or after it (like GtkNotebook) */
@interface MffTabsView : MffView <NSTabViewDelegate>
@property (nonatomic, strong) MffTabStrip *tabs;
@property (nonatomic, strong) NSArray<NSArray<NSString *> *> *titles;
@property (nonatomic, strong) NSButton *prev, *next;
@property (nonatomic) NSInteger first, selected;
@property (nonatomic) BOOL syncing;
- (void)mffLayout;
@end

/* A strip of the direction of the one of t for the measures: its least length (minimumSize) is the one of its ends and
   the sum of the lengths of its tabs */
static NSTabView *mffTabsMeasure(NSTabView *t) {
	static NSTabView *measure;
	if (!measure) {
		measure = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)];
		[measure addTabViewItem:[[MffTabItem alloc] initWithIdentifier:nil]];
	}
	[measure setTabViewType:[t tabViewType]];
	[measure setFont:[t font]];
	return measure;
}

static CGFloat mffTabsMin(NSTabView *m) {
	BOOL vertical = [m tabViewType] == NSLeftTabsBezelBorder || [m tabViewType] == NSRightTabsBezelBorder;
	return vertical ? [m minimumSize].height : [m minimumSize].width;
}

/* The length of the strip with the tab of the fields only */
static CGFloat mffTabsLength(NSTabView *m, NSArray<NSString *> *f) {
	mffTabsItemSet((MffTabItem *)[m tabViewItemAtIndex:0], f);
	return mffTabsMin(m);
}

/* The ends of the strip: the strip with a tab once and the one with it twice */
static CGFloat mffTabsEnds(NSTabView *m) {
	CGFloat one = mffTabsLength(m, @[@"x"]), two;
	MffTabItem *item = [[MffTabItem alloc] initWithIdentifier:nil];
	mffTabsItemSet(item, @[@"x"]);
	[m addTabViewItem:item];
	two = mffTabsMin(m);
	[m removeTabViewItem:item];
	return 2 * one - two;
}

@implementation MffTabsView
- (BOOL)mffVertical {
	return [self.tabs tabViewType] == NSLeftTabsBezelBorder || [self.tabs tabViewType] == NSRightTabsBezelBorder;
}
- (NSButton *)mffArrow:(BOOL)forward {
	BOOL vertical = [self mffVertical];
	NSImage *img = nil;
	if (@available(macOS 11.0, *)) img = [NSImage imageWithSystemSymbolName:vertical ? (forward ? @"chevron.down" : @"chevron.up") : (forward ? @"chevron.right" : @"chevron.left") accessibilityDescription:nil];
	if (!img) img = [NSImage imageNamed:forward ? NSImageNameGoRightTemplate : NSImageNameGoLeftTemplate];
	NSButton *a = [NSButton buttonWithImage:img target:self action:@selector(mffArrowClick:)];
	[a setBordered:NO];
	[a setTag:forward ? 1 : -1];
	[a setHidden:YES];
	[self addSubview:a positioned:NSWindowAbove relativeTo:self.tabs];
	return a;
}
/* An arrow: the tab before or after the selected one, like a click on it */
- (void)mffArrowClick:(NSButton *)a {
	NSInteger i = self.selected + [a tag];
	if (i < 0 || i >= (NSInteger)[self.titles count]) return;
	self.selected = i;
	[self mffLayout];
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnChange(ctrl, (int)i);
}
- (void)mffLayout {
	MffTabStrip *t = self.tabs;
	[t setFrame:[self bounds]];
	if (!self.prev) { self.prev = [self mffArrow:NO]; self.next = [self mffArrow:YES]; }
	NSInteger n = [self.titles count], sel = MAX(0, MIN(self.selected, n - 1)), first = 0, last = n - 1;
	BOOL vertical = [self mffVertical];
	CGFloat room = vertical ? NSHeight([self bounds]) : NSWidth([self bounds]), arrow = 22;
	/* The lengths of the tabs and the one of the ends of the strip */
	NSTabView *m = mffTabsMeasure(t);
	CGFloat ends = mffTabsEnds(m), total = ends;
	CGFloat lengths[MAX(n, 1)];
	for (NSInteger i = 0; i < n; i++) {
		lengths[i] = mffTabsLength(m, self.titles[i]) - ends;
		total += lengths[i];
	}
	BOOL scroll = n > 1 && total > room;
	if (scroll) {
		/* The arrows are at the ends of the strip, the tabs are in its middle */
		CGFloat avail = room - 2 * arrow, used;
		first = MIN(MAX(0, self.first), sel);
		used = ends + lengths[first];
		for (last = first; last + 1 < n && used + lengths[last + 1] <= avail; last++) used += lengths[last + 1];
		if (sel > last) {
			first = last = sel;
			used = ends + lengths[sel];
		}
		while (first > 0 && used + lengths[first - 1] <= avail) used += lengths[--first];
	}
	self.first = first;
	self.selected = n ? sel : -1;
	/* The tabs of NSTabView: the ones from first to last */
	self.syncing = YES;
	NSInteger count = n ? last - first + 1 : 0;
	while ([t numberOfTabViewItems] > count) [t removeTabViewItem:[t tabViewItemAtIndex:[t numberOfTabViewItems] - 1]];
	while ([t numberOfTabViewItems] < count) [t addTabViewItem:[[MffTabItem alloc] initWithIdentifier:nil]];
	for (NSInteger i = 0; i < count; i++) mffTabsItemSet((MffTabItem *)[t tabViewItemAtIndex:i], self.titles[first + i]);
	t.mffFirst = first;
	t.mffHot = nil;
	if (count) [t selectTabViewItemAtIndex:sel - first];
	self.syncing = NO;
	[t setNeedsDisplay:YES];
	/* The arrows in the strip of the tabs */
	[self.prev setHidden:!scroll];
	[self.next setHidden:!scroll];
	if (scroll) {
		NSRect b = [self bounds], c = [t contentRect], band;
		CGFloat s = 20;
		switch ([t tabViewType]) {
		case NSLeftTabsBezelBorder: band = NSMakeRect(0, 0, NSMinX(c), NSHeight(b)); break;
		case NSRightTabsBezelBorder: band = NSMakeRect(NSMaxX(c), 0, NSWidth(b) - NSMaxX(c), NSHeight(b)); break;
		case NSBottomTabsBezelBorder: band = NSMakeRect(0, NSMaxY(c), NSWidth(b), NSHeight(b) - NSMaxY(c)); break;
		default: band = NSMakeRect(0, 0, NSWidth(b), NSMinY(c)); break;
		}
		if (vertical) {
			[self.prev setFrame:NSMakeRect(NSMidX(band) - s / 2, NSMinY(band) + 1, s, s)];
			[self.next setFrame:NSMakeRect(NSMidX(band) - s / 2, NSMaxY(band) - s - 1, s, s)];
		} else {
			[self.prev setFrame:NSMakeRect(NSMinX(band) + 1, NSMidY(band) - s / 2, s, s)];
			[self.next setFrame:NSMakeRect(NSMaxX(band) - s - 1, NSMidY(band) - s / 2, s, s)];
		}
		[self.prev setEnabled:sel > 0];
		[self.next setEnabled:sel < n - 1];
	}
}
- (void)setFrameSize:(NSSize)s {
	[super setFrameSize:s];
	[self mffLayout];
}
- (void)tabView:(NSTabView *)t didSelectTabViewItem:(NSTabViewItem *)item {
	if (self.syncing) return;
	self.selected = self.first + [t indexOfTabViewItem:item];
	[self mffLayout];
	void *ctrl = mffGetCtrl(self);
	if (ctrl) mffOnChange(ctrl, (int)self.selected);
}
@end

/* A ToolBar, a ToolPalette: its row of buttons */
@interface MffButtonsView : MffView
@property (nonatomic, strong) NSMutableArray *buttons;
@property (nonatomic) CGFloat contentWidth;
@property (nonatomic) CGFloat contentHeight;
@property (nonatomic) BOOL column;
@property (nonatomic, strong) NSMutableSet *expandGaps;
- (void)layoutExpand;
@end

@implementation MffButtonsView
/* The gaps of Expand (flag 7) share the free width of the bar, what is after them moves */
- (void)layoutExpand {
	if (self.column || ![self.expandGaps count]) return;
	CGFloat free = [self bounds].size.width - self.contentWidth, x, end = 0;
	CGFloat more = MAX(0, free) / [self.expandGaps count];
	for (id b in self.buttons) {
		if (![b isKindOfClass:[NSView class]]) continue;
		NSView *view = b;
		BOOL expand = [self.expandGaps containsObject:view];
		NSRect f = [view frame];
		/* The gap of a separator before the view stays */
		CGFloat gap = [objc_getAssociatedObject(view, &kMffGapKey) doubleValue];
		x = end + gap;
		f.origin.x = x;
		if (expand) f.size.width = [objc_getAssociatedObject(view, &kMffLeastKey) doubleValue] + more;
		[view setFrame:f];
		end = x + f.size.width;
	}
}
- (void)setFrameSize:(NSSize)s {
	[super setFrameSize:s];
	[self layoutExpand];
}
/* A palette (a column of items) scrolls with the wheel */
- (void)scrollWheel:(NSEvent *)e {
	if (!self.column) { [super scrollWheel:e]; return; }
	CGFloat most = MAX(0, self.contentHeight - [self bounds].size.height);
	[self setBoundsOrigin:NSMakePoint(0, MIN(most, MAX(0, [self bounds].origin.y - [e scrollingDeltaY])))];
	[self setNeedsDisplay:YES];
}
@end

void *mffViewCreate(const char *kind, void *ctrl) {
	mffEnsureApp();
	NSString *k = mffStr(kind);
	NSRect r = NSMakeRect(0, 0, 100, 30);
	id obj = nil;
	MffTarget *t = mffTarget();
	if ([k isEqualToString:@"DesignedForm"]) {
		obj = [[MffDesignedForm alloc] initWithFrame:r];
	} else if ([k isEqualToString:@"Form"]) {
		NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 350, 300) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable backing:NSBackingStoreBuffered defer:NO];
		[w setReleasedWhenClosed:NO];
		MffView *content = [[MffView alloc] initWithFrame:[[w contentView] frame]];
		mffSetCtrl(content, ctrl);
		[w setContentView:content];
		[w setDelegate:t];
		obj = w;
	} else if ([k isEqualToString:@"CommandButton"] || [k isEqualToString:@"CheckBox"] || [k isEqualToString:@"RadioButton"]) {
		NSButton *b = [[NSButton alloc] initWithFrame:r];
		if ([k isEqualToString:@"CheckBox"]) [b setButtonType:NSButtonTypeSwitch];
		else if ([k isEqualToString:@"RadioButton"]) [b setButtonType:NSButtonTypeRadio];
		else [b setBezelStyle:NSBezelStyleRounded];
		[b setTitle:@""];
		[b setTarget:t];
		[b setAction:@selector(action:)];
		obj = b;
	} else if ([k isEqualToString:@"UpDown"]) {
		NSStepper *s = [[NSStepper alloc] initWithFrame:r];
		[s setMinValue:0];
		[s setMaxValue:100];
		[s setTarget:t];
		[s setAction:@selector(action:)];
		obj = s;
	} else if ([k isEqualToString:@"Label"] || [k isEqualToString:@"LinkLabel"] || [k isEqualToString:@"StatusBar"]) {
		NSTextField *f = [k isEqualToString:@"LinkLabel"] ? [MffLinkField labelWithString:@""] : [NSTextField labelWithString:@""];
		[f setFrame:r];
		[[f cell] setWraps:YES];
		[f setLineBreakMode:NSLineBreakByWordWrapping];
		obj = f;
	} else if ([k isEqualToString:@"SearchBox"]) {
		/* A text field with the search glass and the clear button: the functions of the text of NSTextField */
		NSSearchField *f = [[NSSearchField alloc] initWithFrame:r];
		[f setDelegate:t];
		[[f cell] setScrollable:YES];
		obj = f;
	} else if ([k isEqualToString:@"DateTimePicker"] || [k isEqualToString:@"MonthCalendar"]) {
		/* NSDatePicker: the date (and the time) in the text field with the calendar under it when it is edited, the
		   calendar of the month of MonthCalendar */
		NSDatePicker *d = [[NSDatePicker alloc] initWithFrame:r];
		if ([k isEqualToString:@"MonthCalendar"]) {
			[d setDatePickerStyle:NSDatePickerStyleClockAndCalendar];
			[d setBezeled:NO];
			[d setDrawsBackground:NO];
		} else {
			[d setDatePickerStyle:NSDatePickerStyleTextField];
			if (@available(macOS 10.15.4, *)) [d setPresentsCalendarOverlay:YES];
		}
		[d setDatePickerElements:NSDatePickerElementFlagYearMonthDay];
		[d setDateValue:[NSDate date]];
		[d setTarget:t];
		[d setAction:@selector(action:)];
		obj = d;
	} else if ([k isEqualToString:@"TextBox"] || [k isEqualToString:@"IPAddress"] || [k isEqualToString:@"HotKey"]) {
		NSTextField *f = [[NSTextField alloc] initWithFrame:r];
		[f setDelegate:t];
		[[f cell] setScrollable:YES];
		obj = f;
	} else if ([k isEqualToString:@"TextArea"] || [k isEqualToString:@"RichTextBox"]) {
		NSScrollView *s = [[NSScrollView alloc] initWithFrame:r];
		[s setHasVerticalScroller:YES];
		[s setBorderType:NSBezelBorder];
		NSTextView *tv = [[NSTextView alloc] initWithFrame:[[s contentView] bounds]];
		[tv setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
		[tv setRichText:NO];
		[tv setDelegate:t];
		[s setDocumentView:tv];
		obj = s;
	} else if ([k isEqualToString:@"GroupBox"]) {
		MffBox *b = [[MffBox alloc] initWithFrame:r];
		[b setTitlePosition:NSNoTitle];
		[b setTitleFont:[NSFont systemFontOfSize:[NSFont smallSystemFontSize]]];
		b.client = [[MffView alloc] initWithFrame:[b bounds]];
		mffSetCtrl(b.client, ctrl);
		[b addSubview:b.client];
		obj = b;
	} else if ([k isEqualToString:@"ImageBox"]) {
		MffView *v = [[MffView alloc] initWithFrame:r];
		MffImageView *i = [[MffImageView alloc] initWithFrame:[v bounds]];
		[i setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
		[i setImageScaling:NSImageScaleAxesIndependently];
		[i setEditable:NO];
		[v addSubview:i];
		obj = v;
	} else if ([k isEqualToString:@"TabControl"]) {
		MffTabsView *v = [[MffTabsView alloc] initWithFrame:r];
		v.tabs = [[MffTabStrip alloc] initWithFrame:[v bounds]];
		[v.tabs setDelegate:v];
		[v addSubview:v.tabs];
		v.titles = @[];
		v.selected = -1;
		obj = v;
	} else if ([k isEqualToString:@"ToolBar"] || [k isEqualToString:@"ToolPalette"]) {
		MffButtonsView *v = [[MffButtonsView alloc] initWithFrame:r];
		v.buttons = [NSMutableArray array];
		obj = v;
	} else if ([k isEqualToString:@"WebBrowser"]) {
		obj = [[WKWebView alloc] initWithFrame:r configuration:[[WKWebViewConfiguration alloc] init]];
	} else if ([k isEqualToString:@"TreeView"] || [k isEqualToString:@"TreeListView"]) {
		NSScrollView *s = [[NSScrollView alloc] initWithFrame:r];
		[s setHasVerticalScroller:YES];
		[s setAutohidesScrollers:YES];
		[s setBorderType:NSBezelBorder];
		MffOutlineView *o = [[MffOutlineView alloc] initWithFrame:[[s contentView] bounds]];
		NSTableColumn *col = [[NSTableColumn alloc] initWithIdentifier:@"mff"];
		[col setResizingMask:NSTableColumnAutoresizingMask];
		[col setEditable:NO];
		[o addTableColumn:col];
		[o setOutlineTableColumn:col];
		[o setHeaderView:nil];
		if (@available(macOS 11.0, *)) [o setStyle:NSTableViewStyleFullWidth];
		[o setColumnAutoresizingStyle:NSTableViewUniformColumnAutoresizingStyle];
		o.roots = [NSMutableArray array];
		[o setDataSource:o];
		[o setDelegate:o];
		[o setTarget:o];
		[o setAction:@selector(nodeClick:)];
		[o setDoubleAction:@selector(nodeDblClick:)];
		[s setDocumentView:o];
		obj = s;
	} else if ([k isEqualToString:@"ListControl"] || [k isEqualToString:@"CheckedListBox"] || [k isEqualToString:@"ListView"] || [k isEqualToString:@"GridData"] || [k isEqualToString:@"Grid"] || [k isEqualToString:@"OpenFileControl"]) {
		NSScrollView *s = [[NSScrollView alloc] initWithFrame:r];
		[s setHasVerticalScroller:YES];
		[s setBorderType:NSBezelBorder];
		NSTableView *tv = [[MffTableView alloc] initWithFrame:[[s contentView] bounds]];
		NSTableColumn *col = [[NSTableColumn alloc] initWithIdentifier:@"mff"];
		[col setResizingMask:NSTableColumnAutoresizingMask];
		/* NSTableColumn is editable by default: a click on the selected row would start editing its text */
		[col setEditable:NO];
		[tv addTableColumn:col];
		[tv setHeaderView:nil];
		[tv setColumnAutoresizingStyle:NSTableViewUniformColumnAutoresizingStyle];
		[tv setDataSource:t];
		[tv setDelegate:t];
		[tv setTarget:t];
		[tv setDoubleAction:@selector(tableDoubleClick:)];
		if ([k isEqualToString:@"CheckedListBox"]) {
			(void)mffChecks(tv);
			[tv setAction:@selector(tableClick:)];
		}
		[s setDocumentView:tv];
		obj = s;
	} else if ([k isEqualToString:@"ComboBoxEdit"] || [k isEqualToString:@"ComboBoxEx"]) {
		NSPopUpButton *p = [[NSPopUpButton alloc] initWithFrame:r pullsDown:NO];
		[p setTarget:t];
		[p setAction:@selector(action:)];
		obj = p;
	} else if ([k isEqualToString:@"ComboBox"]) {
		NSComboBox *c = [[NSComboBox alloc] initWithFrame:r];
		[c setDelegate:t];
		obj = c;
	} else if ([k isEqualToString:@"ProgressBar"]) {
		NSProgressIndicator *p = [[NSProgressIndicator alloc] initWithFrame:r];
		[p setIndeterminate:NO];
		[p setMinValue:0];
		[p setMaxValue:100];
		obj = p;
	} else if ([k isEqualToString:@"HScrollBar"] || [k isEqualToString:@"VScrollBar"] || [k isEqualToString:@"ScrollBarControl"]) {
		MffScrollBar *s = [[MffScrollBar alloc] initWithFrame:r];
		s.mffMax = 10;
		[s mffMake];
		obj = s;
	} else if ([k isEqualToString:@"ScrollControl"]) {
		MffScrollControl *s = [[MffScrollControl alloc] initWithFrame:r];
		[s setHasVerticalScroller:YES];
		[s setHasHorizontalScroller:YES];
		[s setAutohidesScrollers:YES];
		[s setDrawsBackground:NO];
		MffScrollDocument *d = [[MffScrollDocument alloc] initWithFrame:r];
		/* A press on the free place of the control: its mouse events */
		mffSetCtrl(d, ctrl);
		[s setDocumentView:d];
		obj = s;
	} else if ([k isEqualToString:@"TrackBar"]) {
		NSSlider *s = [[NSSlider alloc] initWithFrame:r];
		[s setMinValue:0];
		[s setMaxValue:10];
		[s setTarget:t];
		[s setAction:@selector(action:)];
		obj = s;
	} else {
		obj = [[MffView alloc] initWithFrame:r];
	}
	mffSetCtrl(obj, ctrl);
	return (__bridge_retained void *)obj;
}

void mffViewFree(void *view) {
	if (!view) return;
	id o = (__bridge_transfer id)view;
	mffSetCtrl(o, NULL);
	if ([o isKindOfClass:[NSWindow class]]) {
		NSWindow *w = o;
		if ([NSApp modalWindow] == w) [NSApp stopModal];
		mffSetCtrl([w contentView], NULL);
		[w setDelegate:nil];
		[w orderOut:nil];
		[w close];
	} else if ([o isKindOfClass:[NSView class]]) {
		[(NSView *)o removeFromSuperview];
	}
}

void *mffViewControl(void *view) {
	return view ? mffGetCtrl(mffObj(view)) : NULL;
}

void *mffViewLayout(void *view) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSWindow class]]) return (__bridge void *)[(NSWindow *)o contentView];
	if ([o isKindOfClass:[MffBox class]]) return (__bridge void *)((MffBox *)o).client;
	if ([o isKindOfClass:[NSBox class]]) return (__bridge void *)[(NSBox *)o contentView];
	if ([o isKindOfClass:[MffScrollControl class]]) return (__bridge void *)[(MffScrollControl *)o documentView];
	return view;
}

void mffViewAddChild(void *parent, void *child) {
	/* A table: the child (an editor of a cell) is in the table, it scrolls with its rows */
	NSView *p = mffTable(parent) ?: (__bridge NSView *)mffViewLayout(parent);
	NSView *c = mffView(child);
	if (p && c && [c superview] != p) [p addSubview:c];
}

void mffViewSetBounds(void *view, int x, int y, int w, int h) {
	NSWindow *win = mffWindow(view);
	if (win) {
		if (mffInWindowEvent) return;
		/* The outer frame from the top left corner of the main screen like on Windows */
		NSRect s = [[[NSScreen screens] firstObject] frame];
		NSRect f = NSMakeRect(x, s.size.height - y - h, w, h);
		if (NSEqualRects(f, [win frame])) return;
		mffSettingFrame = YES;
		[win setFrame:f display:YES];
		mffSettingFrame = NO;
		return;
	}
	NSView *v = mffView(view);
	if (!v) return;
	/* The parent of the view is flipped (MffView): the coordinates are from its top left corner */
	NSRect f = NSMakeRect(x, y, w, h);
	if (NSEqualRects(f, [v frame])) return;
	[v setFrame:f];
	/* A control of a ScrollControl: the size of the document */
	if ([[v superview] isKindOfClass:[MffScrollDocument class]]) [(MffScrollDocument *)[v superview] mffScheduleUpdate];
}

int mffViewClientSize(void *view, int vertical) {
	/* ScrollControl: the visible area (the document can be larger) */
	if ([mffObj(view) isKindOfClass:[MffScrollControl class]]) {
		NSSize c = [(MffScrollControl *)mffObj(view) contentSize];
		return (int)(vertical ? c.height : c.width);
	}
	NSView *v = (__bridge NSView *)mffViewLayout(view);
	if (![v isKindOfClass:[NSView class]]) return -1;
	return (int)(vertical ? [v bounds].size.height : [v bounds].size.width);
}

void mffViewSetText(void *view, const char *text) {
	id o = mffObj(view);
	NSString *s = mffStr(text);
	if ([o isKindOfClass:[MffDesignedForm class]]) {
		((MffDesignedForm *)o).bar.mffTitle = s;
		[((MffDesignedForm *)o).bar setNeedsDisplay:YES];
	}
	if ([o isKindOfClass:[NSWindow class]]) [(NSWindow *)o setTitle:s];
	else if ([o isKindOfClass:[NSButton class]] && ![o isKindOfClass:[NSPopUpButton class]]) [(NSButton *)o setTitle:mffNoMnemonic(s)];
	else if ([o isKindOfClass:[NSBox class]]) {
		[(NSBox *)o setTitle:mffNoMnemonic(s)];
		[(NSBox *)o setTitlePosition:[s length] ? NSAtTop : NSNoTitle];
	}
	else if ([o isKindOfClass:[NSTextField class]]) [(NSTextField *)o setStringValue:[(NSTextField *)o isEditable] ? s : mffNoMnemonic(s)];
	else if (mffTextView(view)) [mffTextView(view) setString:s];
}

char *mffViewGetText(void *view) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSWindow class]]) return mffDup([(NSWindow *)o title]);
	if ([o isKindOfClass:[NSPopUpButton class]]) return mffDup([(NSPopUpButton *)o titleOfSelectedItem]);
	if ([o isKindOfClass:[NSButton class]]) return mffDup([(NSButton *)o title]);
	if ([o isKindOfClass:[NSBox class]]) return mffDup([(NSBox *)o title]);
	if ([o isKindOfClass:[NSTextField class]]) return mffDup([(NSTextField *)o stringValue]);
	if (mffTextView(view)) return mffDup([mffTextView(view) string]);
	return mffDup(@"");
}

void mffViewSetHint(void *view, const char *text) {
	NSView *v = mffView(view);
	if (v) [v setToolTip:[mffStr(text) length] ? mffStr(text) : nil];
}

/* The cursor of a view (Control.Cursor): a tracking area of the view sends cursorUpdate: to its MffCursorOwner,
   which sets the NSCursor. The names are the CSS ones of Cursor.bi; macOS has no public cursor for wait, progress
   and the diagonal sizes: they are the arrow */
static char kMffCursorKey;

@interface MffCursorOwner : NSObject
@property (strong) NSCursor *cursor;
@property (strong) NSTrackingArea *area;
@end

@implementation MffCursorOwner
- (void)cursorUpdate:(NSEvent *)event {
	(void)event;
	[self.cursor set];
}
@end

static NSCursor *mffCursorFromName(NSString *name) {
	if ([name isEqualToString:@"pointer"]) return [NSCursor pointingHandCursor];
	if ([name isEqualToString:@"text"]) return [NSCursor IBeamCursor];
	if ([name isEqualToString:@"vertical-text"]) return [NSCursor IBeamCursorForVerticalLayout];
	if ([name isEqualToString:@"crosshair"]) return [NSCursor crosshairCursor];
	if ([name isEqualToString:@"not-allowed"] || [name isEqualToString:@"no-drop"]) return [NSCursor operationNotAllowedCursor];
	if ([name isEqualToString:@"grab"] || [name isEqualToString:@"move"] || [name isEqualToString:@"all-scroll"]) return [NSCursor openHandCursor];
	if ([name isEqualToString:@"grabbing"]) return [NSCursor closedHandCursor];
	if ([name isEqualToString:@"ew-resize"] || [name isEqualToString:@"col-resize"]) return [NSCursor resizeLeftRightCursor];
	if ([name isEqualToString:@"ns-resize"] || [name isEqualToString:@"row-resize"]) return [NSCursor resizeUpDownCursor];
	if ([name isEqualToString:@"copy"]) return [NSCursor dragCopyCursor];
	if ([name isEqualToString:@"alias"]) return [NSCursor dragLinkCursor];
	if ([name isEqualToString:@"context-menu"]) return [NSCursor contextualMenuCursor];
	return [NSCursor arrowCursor];
}

void mffViewSetCursor(void *view, const char *name) {
	NSView *v = mffView(view);
	if (!v && mffWindow(view)) v = [mffWindow(view) contentView];
	if (!v) return;
	MffCursorOwner *owner = objc_getAssociatedObject(v, &kMffCursorKey);
	if (owner.area) [v removeTrackingArea:owner.area];
	NSString *s = mffStr(name);
	NSCursor *cursor = nil;
	if ([s length] && ![s isEqualToString:@"default"]) {
		if (!owner) {
			owner = [[MffCursorOwner alloc] init];
			objc_setAssociatedObject(v, &kMffCursorKey, owner, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
		}
		cursor = mffCursorFromName(s);
		owner.cursor = cursor;
		owner.area = [[NSTrackingArea alloc] initWithRect:NSZeroRect options:NSTrackingCursorUpdate | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect owner:owner userInfo:nil];
		[v addTrackingArea:owner.area];
	} else if (owner) {
		owner.area = nil;
		owner.cursor = nil;
	}
	/* The mouse is over the view now: the cursor changes at once (e.g. crWait before a long work) */
	NSWindow *w = [v window];
	if (w && [w isKeyWindow]) {
		NSPoint p = [v convertPoint:[w mouseLocationOutsideOfEventStream] fromView:nil];
		if (NSPointInRect(p, [v visibleRect])) [cursor ? cursor : [NSCursor arrowCursor] set];
	}
}

void mffViewSetVisible(void *view, int value) {
	NSWindow *w = mffWindow(view);
	if (w) {
		if (value) [w makeKeyAndOrderFront:nil]; else [w orderOut:nil];
		return;
	}
	[mffView(view) setHidden:!value];
}

void mffViewSetEnabled(void *view, int value) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSControl class]]) [(NSControl *)o setEnabled:value != 0];
	else if (mffTable(view)) [mffTable(view) setEnabled:value != 0];
	else if (mffTextView(view)) [mffTextView(view) setEditable:value != 0];
}

void mffViewSetFocus(void *view) {
	NSWindow *w = mffWindow(view);
	if (w) { [w makeKeyAndOrderFront:nil]; return; }
	NSView *v = mffView(view);
	if (mffTable(view)) v = mffTable(view);
	else if (mffTextView(view)) v = mffTextView(view);
	[[v window] makeFirstResponder:v];
}

int mffViewHasFocus(void *view) {
	NSWindow *w = mffWindow(view);
	if (w) return [w isKeyWindow];
	NSView *v = mffView(view);
	id r = [[v window] firstResponder];
	if (!r) return 0;
	if (r == v) return 1;
	/* The field editor of a text field */
	if ([r isKindOfClass:[NSText class]] && [(NSText *)r delegate] == (id)v) return 1;
	return [r isKindOfClass:[NSView class]] && [(NSView *)r isDescendantOf:v];
}

void mffViewSetBackColor(void *view, int color) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSWindow class]]) {
		[(NSWindow *)o setBackgroundColor:color < 0 ? [NSColor windowBackgroundColor] : mffColor(color)];
		o = [(NSWindow *)o contentView];
	}
	if ([o isKindOfClass:[MffScrollControl class]]) o = [(MffScrollControl *)o documentView];
	if ([o isKindOfClass:[MffView class]]) {
		((MffView *)o).mffBackColor = color < 0 ? nil : mffColor(color);
		[(NSView *)o setNeedsDisplay:YES];
	} else if ([o isKindOfClass:[NSTextField class]]) {
		NSTextField *f = o;
		if (color < 0) {
			[f setDrawsBackground:[f isEditable]];
			[f setBackgroundColor:[NSColor textBackgroundColor]];
		} else {
			[f setDrawsBackground:YES];
			[f setBackgroundColor:mffColor(color)];
		}
	} else if ([o isKindOfClass:[NSBox class]]) {
		/* A color: the custom box (NSBoxPrimary has no color of its own); -1: the box of the system again */
		NSBox *b = o;
		if (color >= 0) {
			[b setBoxType:NSBoxCustom];
			[b setFillColor:mffColor(color)];
			[b setBorderColor:[NSColor separatorColor]];
			[b setCornerRadius:5];
		} else {
			[b setBoxType:NSBoxPrimary];
		}
	} else if (mffTextView(view)) {
		[mffTextView(view) setBackgroundColor:color < 0 ? [NSColor textBackgroundColor] : mffColor(color)];
	} else if ([o isKindOfClass:[NSButton class]] && color >= 0) {
		[(NSButton *)o setBezelColor:mffColor(color)];
	}
}

void mffViewSetForeColor(void *view, int color) {
	id o = mffObj(view);
	NSColor *c = color < 0 ? nil : mffColor(color);
	if ([o isKindOfClass:[NSTextField class]]) [(NSTextField *)o setTextColor:c ?: [NSColor controlTextColor]];
	else if (mffTextView(view)) [mffTextView(view) setTextColor:c ?: [NSColor textColor]];
	else if ([o isKindOfClass:[NSButton class]] && ![o isKindOfClass:[NSPopUpButton class]] && c) {
		NSButton *b = o;
		NSMutableAttributedString *s = [[NSMutableAttributedString alloc] initWithString:[b title]];
		[s addAttribute:NSForegroundColorAttributeName value:c range:NSMakeRange(0, [s length])];
		[b setAttributedTitle:s];
	}
}

void mffViewSetFont(void *view, const char *name, float size, int style) {
	id o = mffObj(view);
	if (mffTextView(view)) o = mffTextView(view);
	if (![o respondsToSelector:@selector(setFont:)]) return;
	CGFloat sz = size > 0 ? size * 96.0 / 72.0 : [NSFont systemFontSize];
	NSFont *f = (name && *name) ? [NSFont fontWithName:mffStr(name) size:sz] : nil;
	if (!f) f = [NSFont systemFontOfSize:sz];
	NSFontManager *m = [NSFontManager sharedFontManager];
	if (style & 1) f = [m convertFont:f toHaveTrait:NSBoldFontMask];
	if (style & 2) f = [m convertFont:f toHaveTrait:NSItalicFontMask];
	[o setFont:f];
}

void mffViewZOrder(void *view, int toFront) {
	NSView *v = mffView(view);
	NSView *p = [v superview];
	if (!p) return;
	[v removeFromSuperviewWithoutNeedingDisplay];
	[p addSubview:v positioned:toFront ? NSWindowAbove : NSWindowBelow relativeTo:nil];
}

void mffViewRepaint(void *view) {
	NSWindow *w = mffWindow(view);
	if (w) { [[w contentView] setNeedsDisplay:YES]; return; }
	[mffView(view) setNeedsDisplay:YES];
}

void mffViewSetChecked(void *view, int value) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSButton class]]) {
		NSButton *b = o;
		if (value == 2) [b setAllowsMixedState:YES];
		[b setState:value == 1 ? NSControlStateValueOn : (value == 2 ? NSControlStateValueMixed : NSControlStateValueOff)];
	}
}

int mffViewGetChecked(void *view) {
	id o = mffObj(view);
	if (![o isKindOfClass:[NSButton class]]) return 0;
	NSControlStateValue s = [(NSButton *)o state];
	return s == NSControlStateValueOn ? 1 : (s == NSControlStateValueMixed ? 2 : 0);
}

void mffViewSetReadOnly(void *view, int value) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSTextField class]]) [(NSTextField *)o setEditable:!value];
	else if (mffTextView(view)) [mffTextView(view) setEditable:!value];
}

void mffViewSetAlignment(void *view, int value) {
	id o = mffObj(view);
	NSTextAlignment a = value == 1 ? NSTextAlignmentCenter : (value == 2 ? NSTextAlignmentRight : NSTextAlignmentLeft);
	if ([o isKindOfClass:[NSTextField class]]) [(NSTextField *)o setAlignment:a];
	else if (mffTextView(view)) [mffTextView(view) setAlignment:a];
}

void mffTextSetSelection(void *view, int start, int length) {
	id o = mffObj(view);
	NSText *t = mffTextView(view);
	if (!t && [o isKindOfClass:[NSTextField class]]) t = [(NSTextField *)o currentEditor];
	if (t) [t setSelectedRange:NSMakeRange(start, length)];
}

void mffTextScrollTo(void *view, int toEnd) {
	NSTextView *t = mffTextView(view);
	if (t) [t scrollRangeToVisible:toEnd ? NSMakeRange([[t string] length], 0) : [t selectedRange]];
}

int mffTextGetSelection(void *view, int getLength) {
	id o = mffObj(view);
	NSText *t = mffTextView(view);
	if (!t && [o isKindOfClass:[NSTextField class]]) t = [(NSTextField *)o currentEditor];
	if (!t) return 0;
	NSRange r = [t selectedRange];
	return (int)(getLength ? r.length : r.location);
}

void mffTextSetPassword(void *view, int value) {
	/* NSSecureTextField is another class: the TextBox of a password is made with the kind "PasswordBox" */
	(void)view; (void)value;
}

const char *mffLinkClicked(void) {
	return [mffLastLink UTF8String];
}

/* The text with its formatting: {\\rtf or {\\urtf (the text is not in code pages) */
void mffTextSetRTF(void *view, const char *rtf) {
	NSTextView *tv = mffTextView(view);
	if (!tv) return;
	NSString *s = mffStr(rtf);
	s = [s stringByReplacingOccurrencesOfString:@"\\urtf1" withString:@"\\rtf1\\ansi "];
	/* Lines of a comment and the letters which are not ASCII */
	s = [[s stringByReplacingOccurrencesOfString:@"\r\n" withString:@"\\par "] stringByReplacingOccurrencesOfString:@"\n" withString:@"\\par "];
	NSMutableString *out = [NSMutableString string];
	for (NSUInteger i = 0; i < [s length]; i++) {
		unichar c = [s characterAtIndex:i];
		if (c > 126) [out appendFormat:@"\\u%d?", (int)(short)c]; else [out appendFormat:@"%C", c];
	}
	NSMutableAttributedString *a = [[NSMutableAttributedString alloc] initWithRTF:[out dataUsingEncoding:NSASCIIStringEncoding] documentAttributes:nil];
	if (!a) { [tv setString:mffStr(rtf)]; return; }
	[a addAttribute:NSForegroundColorAttributeName value:[NSColor labelColor] range:NSMakeRange(0, [a length])];
	[tv setRichText:YES];
	[[tv textStorage] setAttributedString:a];
	[tv setNeedsDisplay:YES];
}

void mffLinkSetMarkup(void *view, const char *markup) {
	id o = mffObj(view);
	if (![o isKindOfClass:[NSTextField class]]) return;
	NSTextField *f = o;
	NSString *html = [NSString stringWithFormat:@"<meta charset=\"utf-8\"><span style=\"font-family:-apple-system;font-size:12px\">%@</span>", mffStr(markup)];
	NSMutableAttributedString *a = [[NSMutableAttributedString alloc] initWithHTML:[html dataUsingEncoding:NSUTF8StringEncoding] documentAttributes:nil];
	if (!a) { [f setStringValue:mffStr(markup)]; return; }
	NSRange all = NSMakeRange(0, [a length]);
	NSColor *color = [f textColor] ?: [NSColor labelColor];
	[a addAttribute:NSForegroundColorAttributeName value:color range:all];
	[a enumerateAttribute:NSLinkAttributeName inRange:all options:0 usingBlock:^(id link, NSRange r, BOOL *stop) {
		if (link) [a addAttribute:NSForegroundColorAttributeName value:[NSColor linkColor] range:r];
	}];
	[f setAttributedStringValue:a];
}

void mffSelectItemImage(void *view, int index, const char *path, int indent) {
	id o = mffObj(view);
	NSTableView *t = mffTable(view);
	/* A ComboBoxEx with UseListView: the picture in the text of its row */
	if (t) {
		NSMutableArray *rows = mffItems(t);
		if (index < 0 || index >= (int)[rows count] || !path || !*path || ![rows[index] isKindOfClass:[NSString class]]) return;
		rows[index] = [NSString stringWithFormat:@"\x01%@\x01%@", mffStr(path), rows[index]];
		[t reloadData];
		return;
	}
	if (![o isKindOfClass:[NSPopUpButton class]] || index < 0 || index >= [(NSPopUpButton *)o numberOfItems]) return;
	NSMenuItem *m = [(NSPopUpButton *)o itemAtIndex:index];
	NSImage *img = (path && *path) ? [[NSImage alloc] initWithContentsOfFile:mffStr(path)] : nil;
	[img setSize:NSMakeSize(16, 16)];
	[m setImage:img];
	[m setIndentationLevel:MAX(0, MIN(indent, 15))];
}

void mffListInsert(void *view, int index, const char *text) {
	id o = mffObj(view);
	NSString *s = mffStr(text);
	NSTableView *t = mffTable(view);
	if (t) {
		NSMutableArray *a = mffItems(t);
		if (index < 0 || index > (int)[a count]) [a addObject:s]; else [a insertObject:s atIndex:index];
		[t reloadData];
	} else if ([o isKindOfClass:[NSPopUpButton class]]) {
		NSPopUpButton *p = o;
		/* The titles of the items of NSPopUpButton must be different: the item is made with an empty title */
		NSInteger i = (index < 0 || index > [p numberOfItems]) ? [p numberOfItems] : index;
		[p insertItemWithTitle:@"" atIndex:i];
		[[p itemAtIndex:i] setTitle:s];
	} else if ([o isKindOfClass:[NSComboBox class]]) {
		NSComboBox *c = o;
		if (index < 0 || index > [c numberOfItems]) [c addItemWithObjectValue:s]; else [c insertItemWithObjectValue:s atIndex:index];
	}
}

void mffListRemove(void *view, int index) {
	id o = mffObj(view);
	NSTableView *t = mffTable(view);
	if (t) {
		NSMutableArray *a = mffItems(t);
		if (index >= 0 && index < (int)[a count]) [a removeObjectAtIndex:index];
		[t reloadData];
	} else if ([o isKindOfClass:[NSPopUpButton class]]) {
		if (index >= 0 && index < [(NSPopUpButton *)o numberOfItems]) [(NSPopUpButton *)o removeItemAtIndex:index];
	} else if ([o isKindOfClass:[NSComboBox class]]) {
		if (index >= 0 && index < [(NSComboBox *)o numberOfItems]) [(NSComboBox *)o removeItemAtIndex:index];
	}
}

void mffListClear(void *view) {
	id o = mffObj(view);
	NSTableView *t = mffTable(view);
	if (t) { [mffItems(t) removeAllObjects]; [t reloadData]; }
	else if ([o isKindOfClass:[NSPopUpButton class]]) [(NSPopUpButton *)o removeAllItems];
	else if ([o isKindOfClass:[NSComboBox class]]) [(NSComboBox *)o removeAllItems];
}

int mffListGetIndex(void *view) {
	id o = mffObj(view);
	NSTableView *t = mffTable(view);
	if (t) return (int)[t selectedRow];
	if ([o isKindOfClass:[NSPopUpButton class]]) return (int)[(NSPopUpButton *)o indexOfSelectedItem];
	if ([o isKindOfClass:[NSComboBox class]]) return (int)[(NSComboBox *)o indexOfSelectedItem];
	return -1;
}

void mffListSetIndex(void *view, int index) {
	id o = mffObj(view);
	NSTableView *t = mffTable(view);
	if (t) {
		if (index < 0) { mffSilent = YES; [t deselectAll:nil]; mffSilent = NO; }
		else {
			/* Like the messages of Windows: only a change of the user raises the event */
			mffSilent = YES;
			[t selectRowIndexes:[NSIndexSet indexSetWithIndex:index] byExtendingSelection:NO];
			mffSilent = NO;
			[t scrollRowToVisible:index];
		}
	} else if ([o isKindOfClass:[NSPopUpButton class]]) [(NSPopUpButton *)o selectItemAtIndex:index];
	else if ([o isKindOfClass:[NSComboBox class]]) {
		if (index < 0) [(NSComboBox *)o deselectItemAtIndex:[(NSComboBox *)o indexOfSelectedItem]];
		else [(NSComboBox *)o selectItemAtIndex:index];
	}
}

void mffRangeSet(void *view, int minValue, int maxValue) {
	id o = mffObj(view);
	if ([o isKindOfClass:[NSProgressIndicator class]]) { [(NSProgressIndicator *)o setMinValue:minValue]; [(NSProgressIndicator *)o setMaxValue:maxValue]; }
	else if ([o isKindOfClass:[NSSlider class]]) { [(NSSlider *)o setMinValue:minValue]; [(NSSlider *)o setMaxValue:maxValue]; }
	else if ([o isKindOfClass:[NSStepper class]]) { [(NSStepper *)o setMinValue:minValue]; [(NSStepper *)o setMaxValue:maxValue]; }
	else if ([o isKindOfClass:[MffScrollBar class]]) { MffScrollBar *b = o; b.mffMin = minValue; b.mffMax = maxValue; b.mffPos = MAX(minValue, MIN(b.mffPos, maxValue)); [b mffSync]; }
}

void mffScrollPageSet(void *view, int page) {
	id o = mffObj(view);
	if ([o isKindOfClass:[MffScrollBar class]]) { ((MffScrollBar *)o).mffPage = page; [(MffScrollBar *)o mffSync]; }
}

void mffPositionSet(void *view, int value) {
	id o = mffObj(view);
	if ([o isKindOfClass:[MffTabsView class]]) {
		/* -1 (a closed panel of the IDE): NSTabView keeps its selected tab */
		MffTabsView *v = o;
		if (value >= 0 && value < (int)[v.titles count] && value != v.selected) {
			v.selected = value;
			[v mffLayout];
		}
	}
	else if ([o isKindOfClass:[NSProgressIndicator class]]) [(NSProgressIndicator *)o setDoubleValue:value];
	else if ([o isKindOfClass:[NSSlider class]]) [(NSSlider *)o setIntValue:value];
	else if ([o isKindOfClass:[NSStepper class]]) [(NSStepper *)o setIntValue:value];
	else if ([o isKindOfClass:[MffScrollBar class]]) { ((MffScrollBar *)o).mffPos = value; [(MffScrollBar *)o mffSync]; }
	else if ([o isKindOfClass:[NSDatePicker class]] && value > 0) {
		/* NSDatePicker: the date YYYYMMDD, its time stays */
		NSDatePicker *d = o;
		NSCalendar *c = [NSCalendar currentCalendar];
		NSDateComponents *p = [c components:NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond fromDate:[d dateValue]];
		[p setYear:value / 10000];
		[p setMonth:value / 100 % 100];
		[p setDay:value % 100];
		NSDate *n = [c dateFromComponents:p];
		if (n) [d setDateValue:n];
	}
}

/* NSDatePicker: the time HHMMSS, its date stays */
void mffTimeSet(void *view, int hms) {
	id o = mffObj(view);
	if (![o isKindOfClass:[NSDatePicker class]]) return;
	NSDatePicker *d = o;
	NSCalendar *c = [NSCalendar currentCalendar];
	NSDateComponents *p = [c components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:[d dateValue]];
	[p setHour:hms / 10000];
	[p setMinute:hms / 100 % 100];
	[p setSecond:hms % 100];
	NSDate *n = [c dateFromComponents:p];
	if (n) [d setDateValue:n];
}

int mffTimeGet(void *view) {
	id o = mffObj(view);
	if (![o isKindOfClass:[NSDatePicker class]]) return 0;
	NSDateComponents *p = [[NSCalendar currentCalendar] components:NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond fromDate:[(NSDatePicker *)o dateValue]];
	return (int)([p hour] * 10000 + [p minute] * 100 + [p second]);
}

/* NSDatePicker of DateTimePicker: elements 1 - the date, 2 - the time, 3 - both; stepper - the arrows (ShowUpDown)
   instead of the calendar */
void mffDateSetStyle(void *view, int elements, int stepper) {
	id o = mffObj(view);
	if (![o isKindOfClass:[NSDatePicker class]]) return;
	NSDatePicker *d = o;
	NSDatePickerElementFlags f = 0;
	if (elements & 1) f |= NSDatePickerElementFlagYearMonthDay;
	if (elements & 2) f |= NSDatePickerElementFlagHourMinuteSecond;
	[d setDatePickerElements:f ?: NSDatePickerElementFlagYearMonthDay];
	if ([d datePickerStyle] == NSDatePickerStyleClockAndCalendar) return;
	[d setDatePickerStyle:stepper ? NSDatePickerStyleTextFieldAndStepper : NSDatePickerStyleTextField];
	if (@available(macOS 10.15.4, *)) [d setPresentsCalendarOverlay:!stepper && (elements & 1)];
}

void mffMarqueeSet(void *view, int marqueeOn) {
	id o = mffObj(view);
	if (![o isKindOfClass:[NSProgressIndicator class]]) return;
	NSProgressIndicator *p = o;
	[p setIndeterminate:marqueeOn != 0];
	if (marqueeOn) [p startAnimation:nil]; else [p stopAnimation:nil];
}

int mffPositionGet(void *view) {
	id o = mffObj(view);
	if ([o isKindOfClass:[MffTabsView class]]) return (int)((MffTabsView *)o).selected;
	if ([o isKindOfClass:[NSProgressIndicator class]]) return (int)[(NSProgressIndicator *)o doubleValue];
	if ([o isKindOfClass:[NSSlider class]]) return [(NSSlider *)o intValue];
	if ([o isKindOfClass:[NSStepper class]]) return [(NSStepper *)o intValue];
	if ([o isKindOfClass:[MffScrollBar class]]) return ((MffScrollBar *)o).mffPos;
	if ([o isKindOfClass:[NSDatePicker class]]) {
		NSDateComponents *p = [[NSCalendar currentCalendar] components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:[(NSDatePicker *)o dateValue]];
		return (int)([p year] * 10000 + [p month] * 100 + [p day]);
	}
	return 0;
}

void mffFormShow(void *view, int modal) {
	NSWindow *w = mffWindow(view);
	if (!w) return;
	/* The test starts with the first window: a program can show a modal form before App.Run */
	mffStartSnapshotTest();
	[w makeKeyAndOrderFront:nil];
	if (modal) [NSApp runModalForWindow:w];
}

void mffFormHide(void *view) {
	NSWindow *w = mffWindow(view);
	if (!w) return;
	if ([NSApp modalWindow] == w) [NSApp stopModal];
	[w orderOut:nil];
}

void mffFormSetState(void *view, int state) {
	NSWindow *w = mffWindow(view);
	if (!w) return;
	if (state == 1) [w miniaturize:nil];
	else {
		if ([w isMiniaturized]) [w deminiaturize:nil];
		if ((state == 2) != [w isZoomed]) [w zoom:nil];
	}
}

void mffFormSetBorder(void *view, int style) {
	NSWindow *w = mffWindow(view);
	if (!w) return;
	NSWindowStyleMask m;
	switch (style) {
	case 0: m = NSWindowStyleMaskBorderless; break;
	case 1: case 3: m = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable; break;
	case 6: m = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable; break;
	default: m = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable; break;
	}
	if ([w styleMask] == m) return;
	NSRect f = [w frame];
	mffSettingFrame = YES;
	[w setStyleMask:m];
	[w setFrame:f display:YES];
	mffSettingFrame = NO;
}

/* FormStyle fsStayOnTop: the level of the floating windows (over the normal windows of all programs, like
   HWND_TOPMOST of Windows) */
void mffFormSetOnTop(void *view, int onTop) {
	NSWindow *w = mffWindow(view);
	if (w) [w setLevel:onTop ? NSFloatingWindowLevel : NSNormalWindowLevel];
}

/* CM_MOUSEACTIVATE (mffOnMouse action 7): one local monitor of the presses of the program looks for a marked view
   from the view under the mouse up to the window; the event goes on unchanged (to the view under the mouse) */
static char kMffActivateKey;
void mffViewSetActivateEvent(void *view) {
	NSView *v = mffView(view);
	if (!v) return;
	objc_setAssociatedObject(v, &kMffActivateKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	static id monitor = nil;
	if (monitor) return;
	monitor = [NSEvent addLocalMonitorForEventsMatchingMask:(NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown | NSEventMaskOtherMouseDown) handler:^NSEvent *(NSEvent *e) {
		NSView *content = [[e window] contentView];
		if (!content) return e;
		NSView *hit = [content hitTest:[[content superview] convertPoint:[e locationInWindow] fromView:nil]];
		for (NSView *s = hit; s; s = [s superview]) {
			if (objc_getAssociatedObject(s, &kMffActivateKey)) {
				void *ctrl = mffGetCtrl(s);
				if (ctrl) {
					NSPoint p = [s convertPoint:[e locationInWindow] fromView:nil];
					mffOnMouse(ctrl, 7, 0, (int)p.x, (int)p.y, 0);
				}
				break;
			}
		}
		return e;
	}];
}

void mffFormSetMainMenu(void *view, const char *items) {
	(void)view; (void)items;
}

/* Icon.Handle: the picture of a file (.icns, .png, .ico) as a retained NSImage, NULL if the file is not a picture */
void *mffIconLoad(const char *path) {
	if (!path || !*path) return NULL;
	NSImage *img = [[NSImage alloc] initWithContentsOfFile:[NSString stringWithUTF8String:path]];
	if (!img || ![img isValid]) return NULL;
	return (void *)CFBridgingRetain(img);
}

void *mffIconRetain(void *icon) {
	if (icon) CFRetain(icon);
	return icon;
}

void mffIconFree(void *icon) {
	if (icon) CFRelease(icon);
}

/* The windows of macOS have no icons: the icon of the main form is the one of the program in the Dock (a program without
   a bundle with an icon has the one of a terminal program there). force 0: only when the program has none of a form yet */
static BOOL mffAppIconSet;
void mffAppSetIcon(void *icon, int force) {
	if (!icon || (!force && mffAppIconSet)) return;
	mffEnsureApp();
	[NSApp setApplicationIconImage:(__bridge NSImage *)icon];
	mffAppIconSet = YES;
}

int mffScreenSize(int vertical) {
	mffEnsureApp();
	NSRect s = [[[NSScreen screens] firstObject] frame];
	return (int)(vertical ? s.size.height : s.size.width);
}

/* The test of a program without a screen recording (CI): MFF_SNAPSHOT=Name saves the windows as Name_1.png, ...
   two seconds (MFF_SNAPSHOT_DELAY) after the start; MFF_CLICK=Caption clicks the button with that caption then, and the windows (a
   message box too) are saved again as Name_2_*.png; then the program ends */
static void mffSnapshot(NSString *base, int step) {
	int n = 0;
	for (NSWindow *w in [NSApp windows]) {
		if (![w isVisible]) continue;
		NSView *v = [[w contentView] superview] ?: [w contentView];
		NSBitmapImageRep *rep = [v bitmapImageRepForCachingDisplayInRect:[v bounds]];
		if (!rep) continue;
		/* The first drawing out of the screen can leave the tabs of NSTabView empty: the second one is saved */
		[v cacheDisplayInRect:[v bounds] toBitmapImageRep:rep];
		rep = [v bitmapImageRepForCachingDisplayInRect:[v bounds]];
		[v cacheDisplayInRect:[v bounds] toBitmapImageRep:rep];
		/* These tabs are translucent: the color of the window under them, without it they are white in a viewer of pictures */
		[NSGraphicsContext saveGraphicsState];
		[NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:rep]];
		[[w effectiveAppearance] performAsCurrentDrawingAppearance:^{
			[[NSColor windowBackgroundColor] setFill];
			NSRectFillUsingOperation(NSMakeRect(0, 0, [rep size].width, [rep size].height), NSCompositingOperationDestinationOver);
		}];
		[NSGraphicsContext restoreGraphicsState];
		NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
		[png writeToFile:[NSString stringWithFormat:@"%@_%d_%d.png", base, step, ++n] atomically:YES];
	}
	/* The bar of the menu is not in the windows: its items in a text */
	NSMutableString *menu = [NSMutableString string];
	__block __weak void (^weakDump)(NSMenu *, int);
	void (^dump)(NSMenu *, int) = ^(NSMenu *m, int level) {
		for (NSMenuItem *mi in [m itemArray]) {
			[menu appendFormat:@"%*s%@%@\n", level * 2, "", [mi isSeparatorItem] ? @"-" : [mi title], [mi isEnabled] ? @"" : @" (disabled)"];
			if ([mi submenu]) weakDump([mi submenu], level + 1);
		}
	};
	weakDump = dump;
	dump([NSApp mainMenu], 0);
	[menu writeToFile:[NSString stringWithFormat:@"%@_%d_menu.txt", base, step] atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

static NSButton *mffFindButton(NSView *v, NSString *title) {
	if ([v isKindOfClass:[NSButton class]] && [mffNoMnemonic([(NSButton *)v title]) isEqualToString:title]) return (NSButton *)v;
	for (NSView *s in [v subviews]) {
		NSButton *b = mffFindButton(s, title);
		if (b) return b;
	}
	return nil;
}

static MffIconGrid *mffFindGrid(NSView *v) {
	if ([v isKindOfClass:[MffIconGrid class]] && ![v isHiddenOrHasHiddenAncestor]) return (MffIconGrid *)v;
	for (NSView *s in [v subviews]) {
		MffIconGrid *g = mffFindGrid(s);
		if (g) return g;
	}
	return nil;
}

/* The events of a double click on the item of an icon view with that text */
static BOOL mffDoubleClickItem(NSString *text) {
	for (NSWindow *w in [NSApp windows]) {
		if (![w isVisible]) continue;
		MffIconGrid *g = mffFindGrid([w contentView]);
		NSArray *items = g ? mffItems(g.table) : nil;
		for (NSInteger i = 0; i < (NSInteger)[items count]; i++) {
			id item = items[i];
			if (![mffCellText([item isKindOfClass:[NSArray class]] ? item[0] : item) isEqualToString:text]) continue;
			NSRect r = [g rectOfItem:i];
			NSPoint p = [g convertPoint:NSMakePoint(NSMidX(r), NSMidY(r)) toView:nil];
			for (int n = 1; n <= 2; n++) {
				for (int up = 0; up <= 1; up++) {
					[w sendEvent:[NSEvent mouseEventWithType:up ? NSEventTypeLeftMouseUp : NSEventTypeLeftMouseDown location:p modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil eventNumber:n clickCount:n pressure:up ? 0 : 1]];
				}
			}
			return YES;
		}
	}
	return NO;
}

/* The mouse events of a click on the button (not performClick) */
static BOOL mffRealClick(NSString *title) {
	for (NSWindow *w in [NSApp windows]) {
		if (![w isVisible]) continue;
		NSButton *b = mffFindButton([w contentView], title);
		if (!b) continue;
		NSPoint p = [b convertPoint:NSMakePoint(NSMidX([b bounds]), NSMidY([b bounds])) toView:nil];
		fprintf(stderr, "MFF_WINDOW %ld\n", (long)[w windowNumber]);
		[NSApp postEvent:[NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:p modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil eventNumber:2 clickCount:1 pressure:0] atStart:NO];
		[w sendEvent:[NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:p modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil eventNumber:1 clickCount:1 pressure:1]];
		return YES;
	}
	return NO;
}

/* MFF_SCRIPT=btn:Caption;dbl:Item;pt:x,y;drag:x1,y1,x2,y2;key:Text;ctrl:Key the events one after the other (x, y: the points of a
   window picture of mffSnapshot in the key window); a picture as Name_10+i_*.png after each one, then the program ends */
static void mffSendMouse(NSWindow *w, NSEventType type, NSPoint p, int count) {
	[w sendEvent:[NSEvent mouseEventWithType:type location:p modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil eventNumber:0 clickCount:count pressure:type == NSEventTypeLeftMouseUp ? 0 : 1]];
}

static void mffRunScript(NSString *base, NSArray *steps, NSUInteger i) {
	if (i >= [steps count]) exit(0);
	NSString *step = steps[i];
	NSRange colon = [step rangeOfString:@":"];
	NSString *cmd = colon.location == NSNotFound ? step : [step substringToIndex:colon.location];
	NSString *arg = colon.location == NSNotFound ? @"" : [step substringFromIndex:colon.location + 1];
	/* The biggest window: the program may not be the active one */
	NSWindow *w = nil;
	for (NSWindow *o in [NSApp windows]) if ([o isVisible] && (!w || NSWidth([o frame]) * NSHeight([o frame]) > NSWidth([w frame]) * NSHeight([w frame]))) w = o;
	[NSApp activateIgnoringOtherApps:YES];
	[w makeKeyAndOrderFront:nil];
	NSArray *n = [arg componentsSeparatedByString:@","];
	CGFloat h = NSHeight([w frame]);
	if ([cmd isEqualToString:@"btn"]) { if (!mffRealClick(arg)) fprintf(stderr, "MFF_SCRIPT: no button \"%s\"\n", [arg UTF8String]); }
	else if ([cmd isEqualToString:@"dbl"]) { if (!mffDoubleClickItem(arg)) fprintf(stderr, "MFF_SCRIPT: no item \"%s\"\n", [arg UTF8String]); }
	else if ([cmd isEqualToString:@"pt"] && [n count] == 2) {
		NSPoint p = NSMakePoint([n[0] doubleValue], h - [n[1] doubleValue]);
		/* A window of a program which is not the active one takes the first click of a table for itself: its row is selected here */
		NSView *hit = [[[w contentView] superview] hitTest:p];
		if ([hit isKindOfClass:[NSTableView class]]) {
			NSInteger row = [(NSTableView *)hit rowAtPoint:[hit convertPoint:p fromView:nil]];
			if (row >= 0) [(NSTableView *)hit selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
		} else {
				/* The up event is waiting: a table or a button follows the mouse in a loop of its own */
		[NSApp postEvent:[NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:p modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil eventNumber:0 clickCount:1 pressure:0] atStart:NO];
		mffSendMouse(w, NSEventTypeLeftMouseDown, p, 1);
		}
	} else if ([cmd isEqualToString:@"drag"] && [n count] == 4) {
		NSPoint a = NSMakePoint([n[0] doubleValue], h - [n[1] doubleValue]), b = NSMakePoint([n[2] doubleValue], h - [n[3] doubleValue]);
		mffSendMouse(w, NSEventTypeLeftMouseDown, a, 1);
		mffSendMouse(w, NSEventTypeLeftMouseDragged, NSMakePoint((a.x + b.x) / 2, (a.y + b.y) / 2), 1);
		mffSendMouse(w, NSEventTypeLeftMouseDragged, b, 1);
		mffSendMouse(w, NSEventTypeLeftMouseUp, b, 1);
	} else if ([cmd isEqualToString:@"ctrl"] && [arg length] == 1) {
		/* ctrl:C - the key with the Control key (the shortcuts of the menus) */
		NSString *ch = [arg lowercaseString];
		static const unsigned short codes[26] = {0, 11, 8, 2, 14, 3, 5, 4, 34, 38, 40, 37, 46, 45, 31, 35, 12, 15, 1, 17, 32, 9, 13, 7, 16, 6};
		unichar u = [ch characterAtIndex:0];
		unsigned short code = (u >= 'a' && u <= 'z') ? codes[u - 'a'] : 0;
		[w sendEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:NSEventModifierFlagControl timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil characters:ch charactersIgnoringModifiers:ch isARepeat:NO keyCode:code]];
		[w sendEvent:[NSEvent keyEventWithType:NSEventTypeKeyUp location:NSZeroPoint modifierFlags:NSEventModifierFlagControl timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil characters:ch charactersIgnoringModifiers:ch isARepeat:NO keyCode:code]];
	} else if ([cmd isEqualToString:@"key"]) {
		for (NSUInteger c = 0; c < [arg length]; c++) {
			NSString *ch = [arg substringWithRange:NSMakeRange(c, 1)];
			[w sendEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil characters:ch charactersIgnoringModifiers:ch isARepeat:NO keyCode:[ch isEqualToString:@" "] ? 49 : 0]];
			[w sendEvent:[NSEvent keyEventWithType:NSEventTypeKeyUp location:NSZeroPoint modifierFlags:0 timestamp:[NSProcessInfo processInfo].systemUptime windowNumber:[w windowNumber] context:nil characters:ch charactersIgnoringModifiers:ch isARepeat:NO keyCode:[ch isEqualToString:@" "] ? 49 : 0]];
		}
	}
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
		mffSnapshot(base, (int)(10 + i));
		mffRunScript(base, steps, i + 1);
	});
}

static void mffStartSnapshotTest(void) {
	static BOOL started;
	const char *snap = getenv("MFF_SNAPSHOT");
	if (started || !snap || !*snap) return;
	started = YES;
	NSString *base = mffStr(snap);
	NSString *click = mffStr(getenv("MFF_CLICK"));
	__block int step = 0;
	const char *delay = getenv("MFF_SNAPSHOT_DELAY");
	NSTimer *tm = [NSTimer timerWithTimeInterval:(delay && atof(delay) > 0) ? atof(delay) : 2.0 repeats:YES block:^(NSTimer *t) {
		step++;
		mffSnapshot(base, step);
		if (step == 1 && getenv("MFF_SCRIPT")) {
			[t invalidate];
			mffRunScript(base, [mffStr(getenv("MFF_SCRIPT")) componentsSeparatedByString:@";"], 0);
			return;
		}
		if (step == 1 && [click length]) {
			for (NSWindow *w in [NSApp windows]) {
				NSButton *b = mffFindButton([w contentView], click);
				if (b) {
					/* After this timer: the click can open a modal loop (MsgBox) where the timer runs again */
					dispatch_async(dispatch_get_main_queue(), ^{ [b performClick:nil]; });
					return;
				}
			}
			fprintf(stderr, "MFF_CLICK: no button \"%s\"\n", [click UTF8String]);
		}
		[t invalidate];
		exit(0);
	}];
	[[NSRunLoop currentRunLoop] addTimer:tm forMode:NSRunLoopCommonModes];
}

void mffAppRun(void) {
	mffEnsureApp();
	[NSApp activateIgnoringOtherApps:YES];
	mffStartSnapshotTest();
	[NSApp run];
}

void mffAppTerminate(void) {
	/* The run loop stops: mffAppRun returns and the program ends its main like on the other systems */
	[NSApp stop:nil];
	NSEvent *e = [NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0];
	[NSApp postEvent:e atStart:YES];
}

void mffAppDoEvents(void) {
	mffEnsureApp();
	NSEvent *e;
	while ((e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:[NSDate distantPast] inMode:NSDefaultRunLoopMode dequeue:YES])) {
		[NSApp sendEvent:e];
	}
	[NSApp updateWindows];
}

void mffAppSetDarkMode(int value) {
	mffEnsureApp();
	if (value < 0) [NSApp setAppearance:nil];
	else [NSApp setAppearance:[NSAppearance appearanceNamed:value ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua]];
}

int mffAppDarkMode(void) {
	mffEnsureApp();
	NSAppearanceName n = [[NSApp effectiveAppearance] bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
	return [n isEqualToString:NSAppearanceNameDarkAqua];
}

int mffMessageBox(const char *msg, const char *caption, int messageType, int buttonsType) {
	mffEnsureApp();
	NSAlert *a = [[NSAlert alloc] init];
	/* A message box always has a title: App.Title can be empty */
	[a setMessageText:(caption && *caption) ? mffStr(caption) : [[NSProcessInfo processInfo] processName]];
	[a setInformativeText:mffStr(msg)];
	/* A program without a bundle would have the icon of a folder */
	if (messageType != 1 && messageType != 3) [a setIcon:[NSImage imageNamed:NSImageNameInfo]];
	[a setAlertStyle:messageType == 3 ? NSAlertStyleCritical : (messageType == 1 ? NSAlertStyleWarning : NSAlertStyleInformational)];
	/* The results of the buttons in their order (MessageResult) */
	int results[3] = {4, 1, 1};
	switch (buttonsType) {
	case 2: [a addButtonWithTitle:@"Yes"]; [a addButtonWithTitle:@"No"]; results[0] = 6; results[1] = 3; break;
	case 3: [a addButtonWithTitle:@"Yes"]; [a addButtonWithTitle:@"No"]; [a addButtonWithTitle:@"Cancel"]; results[0] = 6; results[1] = 3; results[2] = 1; break;
	case 4: [a addButtonWithTitle:@"OK"]; [a addButtonWithTitle:@"Cancel"]; results[0] = 4; results[1] = 1; break;
	default: [a addButtonWithTitle:@"OK"]; results[0] = 4; break;
	}
	[NSApp activateIgnoringOtherApps:YES];
	NSModalResponse r = [a runModal];
	int i = (int)(r - NSAlertFirstButtonReturn);
	return (i >= 0 && i < 3) ? results[i] : 1;
}

/* InputBox: an NSAlert with a text field, OK and Cancel */
char *mffInputBox(const char *caption, const char *msg, const char *defaultText, int password) {
	mffEnsureApp();
	NSAlert *a = [[NSAlert alloc] init];
	[a setMessageText:(caption && *caption) ? mffStr(caption) : [[NSProcessInfo processInfo] processName]];
	[a setInformativeText:mffStr(msg)];
	[a setIcon:[NSImage imageNamed:NSImageNameInfo]];
	[a addButtonWithTitle:@"OK"];
	[a addButtonWithTitle:@"Cancel"];
	NSTextField *f = password ? [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, 0, 300, 24)] : [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 300, 24)];
	[f setStringValue:mffStr(defaultText)];
	[a setAccessoryView:f];
	[[a window] setInitialFirstResponder:f];
	[NSApp activateIgnoringOtherApps:YES];
	if ([a runModal] != NSAlertFirstButtonReturn) return NULL;
	return mffDup([f stringValue]);
}

void mffTimerStart(void *id_, int interval) {
	mffTimerStop(id_);
	MffTarget *t = mffTarget();
	NSValue *key = [NSValue valueWithPointer:id_];
	NSTimer *tm = [NSTimer timerWithTimeInterval:interval / 1000.0 target:t selector:@selector(timerFired:) userInfo:key repeats:YES];
	/* The common modes: the timer runs also in a modal loop (ShowModal, MsgBox) and while a menu is open */
	[[NSRunLoop currentRunLoop] addTimer:tm forMode:NSRunLoopCommonModes];
	t.timers[key] = tm;
}

void mffTimerStop(void *id_) {
	MffTarget *t = mffTarget();
	NSValue *key = [NSValue valueWithPointer:id_];
	[t.timers[key] invalidate];
	[t.timers removeObjectForKey:key];
}

void mffClipboardSetText(const char *text) {
	NSPasteboard *p = [NSPasteboard generalPasteboard];
	[p clearContents];
	[p setString:mffStr(text) forType:NSPasteboardTypeString];
}

char *mffClipboardGetText(void) {
	NSString *s = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString];
	return s ? mffDup(s) : NULL;
}

void mffOpenURL(const char *url) {
	NSURL *u = [NSURL URLWithString:mffStr(url)];
	if (u) [[NSWorkspace sharedWorkspace] openURL:u];
}

/* ---- CheckedListBox, tables ---- */

void mffListSetChecked(void *view, int index, int value) {
	NSTableView *t = mffTable(view);
	if (!t || index < 0) return;
	if (value) [mffChecks(t) addIndex:index]; else [mffChecks(t) removeIndex:index];
	[t reloadData];
}

int mffListGetChecked(void *view, int index) {
	NSTableView *t = mffTable(view);
	return (t && index >= 0 && [mffChecks(t) containsIndex:index]) ? 1 : 0;
}

void mffTableInit(void *view) {
	NSTableView *t = mffTable(view);
	if (t) objc_setAssociatedObject(t, &kMffTableKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void mffTableSetView(void *view, const char *viewName) {
	NSTableView *t = mffTable(view);
	NSScrollView *s = (NSScrollView *)mffView(view);
	if (![t isKindOfClass:[MffTableView class]]) return;
	NSString *name = mffStr(viewName);
	MffIconGrid *g = ((MffTableView *)t).grid;
	if ([name isEqualToString:@"report"] || ![name length]) {
		if (g) { objc_setAssociatedObject(t, &kMffTableScrollKey, nil, OBJC_ASSOCIATION_ASSIGN); ((MffTableView *)t).grid = nil; [s setDocumentView:t]; }
		return;
	}
	if (!g) {
		g = [[MffIconGrid alloc] initWithFrame:[[s contentView] bounds]];
		g.table = t;
		g.clickedRow = -1;
		((MffTableView *)t).grid = g;
		objc_setAssociatedObject(t, &kMffTableScrollKey, s, OBJC_ASSOCIATION_ASSIGN);
		/* The scroll view keeps the table, the document view is now the grid */
		objc_setAssociatedObject(s, &kMffGridTableKey, t, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
		[s setDocumentView:g];
	}
	g.small = ![name isEqualToString:@"icon"];
	[g refresh];
}

void mffTableSetColumns(void *view, const char *captions, const char *widths) {
	NSTableView *t = mffTable(view);
	if (!t) return;
	if ([t isKindOfClass:[MffOutlineView class]]) {
		/* TreeListView: the first column has the tree; no captions - no header, the widths stay */
		NSString *cs = mffStr(captions), *ws = mffStr(widths);
		NSArray *caps = [cs length] ? [cs componentsSeparatedByString:@"\n"] : @[];
		NSArray *wids = [ws length] ? [ws componentsSeparatedByString:@"\n"] : @[];
		NSUInteger count = MAX(1, MAX([caps count], [wids count]));
		MffOutlineView *o = (MffOutlineView *)t;
		NSTableColumn *first = [o outlineTableColumn];
		while ([[o tableColumns] count] > 1) [o removeTableColumn:[[o tableColumns] lastObject]];
		for (NSUInteger i = 0; i < count; i++) {
			NSTableColumn *c = i == 0 ? first : [[NSTableColumn alloc] initWithIdentifier:[NSString stringWithFormat:@"%lu", (unsigned long)i]];
			[[c headerCell] setStringValue:i < [caps count] ? caps[i] : @""];
			if (i < [wids count] && [wids[i] intValue] > 0) [c setWidth:[wids[i] intValue]];
			[c setResizingMask:count > 1 ? NSTableColumnUserResizingMask : NSTableColumnAutoresizingMask];
			[c setEditable:NO];
			if (i) [o addTableColumn:c];
		}
		[o setHeaderView:[caps count] ? [[NSTableHeaderView alloc] init] : nil];
		[o setColumnAutoresizingStyle:count > 1 ? NSTableViewLastColumnOnlyAutoresizingStyle : NSTableViewUniformColumnAutoresizingStyle];
		[[o enclosingScrollView] tile];
		[o reloadData];
		return;
	}
	NSArray *caps = [mffStr(captions) componentsSeparatedByString:@"\n"];
	NSArray *wids = [mffStr(widths) componentsSeparatedByString:@"\n"];
	while ([[t tableColumns] count]) [t removeTableColumn:[[t tableColumns] lastObject]];
	for (NSUInteger i = 0; i < [caps count]; i++) {
		NSTableColumn *c = [[NSTableColumn alloc] initWithIdentifier:[NSString stringWithFormat:@"%lu", (unsigned long)i]];
		[[c headerCell] setStringValue:caps[i]];
		if (i < [wids count] && [wids[i] intValue] > 0) [c setWidth:[wids[i] intValue]];
		[c setResizingMask:NSTableColumnUserResizingMask];
		[t addTableColumn:c];
	}
	[t setHeaderView:[[NSTableHeaderView alloc] init]];
	[t setColumnAutoresizingStyle:NSTableViewNoColumnAutoresizing];
	[[t enclosingScrollView] tile];
	[t reloadData];
}

void mffTableInsertRow(void *view, int index, const char *cells) {
	NSTableView *t = mffTable(view);
	if (!t) return;
	NSMutableArray *a = mffItems(t);
	NSArray *row = [mffStr(cells) componentsSeparatedByString:@"\t"];
	if (index < 0 || index > (int)[a count]) [a addObject:row]; else [a insertObject:row atIndex:index];
	mffSilent = YES;
	[t reloadData];
	mffSilent = NO;
}

void mffTableSetRow(void *view, int index, const char *cells) {
	NSTableView *t = mffTable(view);
	if (!t) return;
	NSMutableArray *a = mffItems(t);
	if (index < 0 || index >= (int)[a count]) return;
	a[index] = [mffStr(cells) componentsSeparatedByString:@"\t"];
	[t reloadData];
}

void mffTableCellRect(void *view, int row, int col, void *pRect) {
	NSTableView *t = mffTable(view);
	int *r = pRect;
	if (!t || !r) return;
	NSRect f = NSZeroRect;
	if (row >= 0 && row < [t numberOfRows] && col >= 0 && col < [t numberOfColumns]) f = [t frameOfCellAtColumn:col row:row];
	/* A column wider than the visible part of the table (the last one goes under the scroller): the visible part, an
	   editor over the cell (the value of a property of the IDE) is not cut */
	NSRect vis = [t visibleRect];
	if (NSWidth(f) > 0 && NSMaxX(f) > NSMaxX(vis) && NSMinX(f) < NSMaxX(vis)) f.size.width = NSMaxX(vis) - NSMinX(f);
	r[0] = (int)NSMinX(f); r[1] = (int)NSMinY(f); r[2] = (int)NSMaxX(f); r[3] = (int)NSMaxY(f);
}

int mffTableDblClick(void) {
	return mffDblClick;
}

/* The text of the rows of the table is edited by the user (a click on the selected row) */
void mffTableSetEditable(void *view, int value) {
	NSTableView *t = mffTable(view);
	if (!t) return;
	if ([t isKindOfClass:[MffOutlineView class]]) {
		((MffOutlineView *)t).editable = value != 0;
		[t reloadData];
		return;
	}
	objc_setAssociatedObject(t, &kMffEditableKey, value ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	for (NSTableColumn *c in [t tableColumns]) [c setEditable:value != 0];
}

/* In mffOnChange: 0 - a click, 1 - the editing begins, 2 - the editing ended (mffTableEditText is the new text) */
int mffTableEditState(void) {
	return mffEditState;
}

/* State 1: the text to edit (without the indent and the sign of the row) */
void mffTableEditSetText(const char *text) {
	if (mffEditState == 1) mffEditText = mffStr(text);
}

/* State 1: no editing */
void mffTableEditCancel(void) {
	if (mffEditState == 1) mffEditCancel = 1;
}

/* State 2: the new text (free it) */
char *mffTableEditText(void) {
	return mffDup(mffEditText);
}

/* TreeView: all the nodes, lines "level Tab flags Tab picture Tab text" (flags: 1 - expanded, 2 - selected) */
void mffTreeSet(void *view, const char *nodes) {
	NSTableView *t = mffTable(view);
	if (![t isKindOfClass:[MffOutlineView class]]) return;
	MffOutlineView *o = (MffOutlineView *)t;
	static NSCache *images;
	if (!images) images = [[NSCache alloc] init];
	NSMutableArray<MffTreeItem *> *roots = [NSMutableArray array], *all = [NSMutableArray array], *path = [NSMutableArray array];
	MffTreeItem *sel = nil;
	NSString *s = mffStr(nodes);
	for (NSString *line in [s componentsSeparatedByString:@"\n"]) {
		NSArray<NSString *> *f = [line componentsSeparatedByString:@"\t"];
		if ([f count] < 4) continue;
		NSInteger level = [f[0] integerValue];
		int flags = [f[1] intValue];
		MffTreeItem *it = [[MffTreeItem alloc] init];
		it.index = (int)[all count];
		it.expanded = (flags & 1) != 0;
		NSArray<NSString *> *cells = [[[f subarrayWithRange:NSMakeRange(3, [f count] - 3)] componentsJoinedByString:@"\t"] componentsSeparatedByString:@"\x1f"];
		it.text = cells[0];
		it.cells = [cells count] > 1 ? [cells subarrayWithRange:NSMakeRange(1, [cells count] - 1)] : @[];
		it.children = [NSMutableArray array];
		if ([f[2] length]) {
			NSImage *img = [images objectForKey:f[2]];
			if (!img) {
				img = [[NSImage alloc] initWithContentsOfFile:f[2]];
				if (img) [images setObject:img forKey:f[2]];
			}
			it.image = img;
		}
		/* path: the parents of the node */
		while ((NSInteger)[path count] > MAX(level, 0)) [path removeLastObject];
		if ([path count]) [[path lastObject].children addObject:it]; else [roots addObject:it];
		[path addObject:it];
		[all addObject:it];
		if (flags & 2) sel = it;
	}
	BOOL p = o.program;
	o.program = YES;
	o.roots = roots;
	[o reloadData];
	/* a parent before its nodes: the open nodes of a closed node are opened when it is opened (outlineViewItemDidExpand) */
	for (MffTreeItem *it in all) if (it.expanded && [o rowForItem:it] >= 0 && ![o isItemExpanded:it]) [o expandItem:it];
	NSInteger row = sel ? [o rowForItem:sel] : -1;
	if (row >= 0) [o selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO]; else [o deselectAll:nil];
	o.program = p;
}

/* ---- TabControl: NSTabView, its tabs "Caption Tab x Tab Picture" (x - the close button) ---- */

void mffTabsSet(void *view, const char *titles) {
	id o = mffObj(view);
	if (![o isKindOfClass:[MffTabsView class]]) return;
	MffTabsView *v = o;
	NSArray *lines = [mffStr(titles) length] ? [mffStr(titles) componentsSeparatedByString:@"\n"] : @[];
	NSMutableArray *f = [NSMutableArray array];
	for (NSString *line in lines) [f addObject:[line componentsSeparatedByString:@"\t"]];
	v.titles = f;
	[v mffLayout];
}

/* 0 - on the left, 1 - on the right, 2 - at the top, 3 - at the bottom */
static NSTabViewType mffTabsType(int position) {
	switch (position) {
	case 0: return NSLeftTabsBezelBorder;
	case 1: return NSRightTabsBezelBorder;
	case 3: return NSBottomTabsBezelBorder;
	default: return NSTopTabsBezelBorder;
	}
}

void mffTabsSetPosition(void *view, int position) {
	id o = mffObj(view);
	if ([o isKindOfClass:[MffTabsView class]]) {
		MffTabsView *v = o;
		[v.tabs setTabViewType:mffTabsType(position)];
		/* The arrows of the other direction */
		[v.prev removeFromSuperview];
		[v.next removeFromSuperview];
		v.prev = v.next = nil;
		[v mffLayout];
	}
}

/* The place of the pages: the content of NSTabView in its bounds (left, top, right, bottom) */
void mffTabsMargins(int position, void *pRect) {
	static NSTabView *measure;
	int *r = pRect;
	if (!r) return;
	mffEnsureApp();
	if (!measure) measure = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)];
	[measure setTabViewType:mffTabsType(position)];
	NSRect b = [measure bounds], c = [measure contentRect];
	r[0] = (int)NSMinX(c);
	r[2] = (int)(NSMaxX(b) - NSMaxX(c));
	r[1] = (int)([measure isFlipped] ? NSMinY(c) : NSMaxY(b) - NSMaxY(c));
	r[3] = (int)([measure isFlipped] ? NSMaxY(b) - NSMaxY(c) : NSMinY(c));
}

/* The tabs at the top: the height of the strip above the pages (a closed panel of the IDE) */
int mffTabsStripHeight(void) {
	int r[4] = {0};
	mffTabsMargins(2, r);
	return r[1];
}

/* ---- ToolBar, ToolPalette: a row of buttons, which goes on in the next row ---- */

void mffButtonsSet(void *view, const char *items) {
	id o = mffObj(view);
	if (![o isKindOfClass:[MffButtonsView class]]) return;
	MffButtonsView *v = o;
	for (id b in v.buttons) if ([b isKindOfClass:[NSView class]]) [(NSView *)b removeFromSuperview];
	[v.buttons removeAllObjects];
	NSArray *lines = [mffStr(items) length] ? [mffStr(items) componentsSeparatedByString:@"\n"] : @[];
	CGFloat x = 0, y = 0, rowHeight = 0, width = [v bounds].size.width, right = 0, rowEnd = 0;
	v.expandGaps = [NSMutableSet set];
	/* The first item 5: the items are in a column (ToolPalette), it is not an item of the control */
	v.column = [lines count] > 0 && [lines[0] isEqualToString:@"5"];
	NSUInteger firstLine = v.column ? 1 : 0;
	for (NSUInteger i = firstLine; i < [lines count]; i++) {
		NSArray *f = [lines[i] componentsSeparatedByString:@"\t"];
		NSString *first = f[0];
		unichar flag = [first length] ? [first characterAtIndex:0] : '0';
		if (flag == '4' || flag == '3') {
			[v.buttons addObject:[NSNull null]];
			if (flag == '3') x += 8;
			continue;
		}
		/* A custom button: the gap of its control (ToolBar puts the control over it) */
		if (flag == '6' || flag == '7') {
			CGFloat gap = [[first substringFromIndex:1] doubleValue];
			NSView *g = [[NSView alloc] initWithFrame:NSMakeRect(x, y, gap, 24)];
			[v addSubview:g];
			[v.buttons addObject:g];
			objc_setAssociatedObject(g, &kMffGapKey, @(x - rowEnd), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
			if (flag == '7') {
				objc_setAssociatedObject(g, &kMffLeastKey, @(gap), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
				[v.expandGaps addObject:g];
			}
			x += gap;
			rowEnd = x;
			right = MAX(right, x);
			rowHeight = MAX(rowHeight, 24);
			continue;
		}
		NSString *text = [first length] > 1 ? mffNoMnemonic([first substringFromIndex:1]) : @"";
		NSString *options = [f count] > 2 ? f[2] : @"";
		NSImage *img = ([f count] > 1 && [f[1] length]) ? [[NSImage alloc] initWithContentsOfFile:f[1]] : nil;
		NSButton *b = [[NSButton alloc] initWithFrame:NSZeroRect];
		[b setBordered:NO];
		[b setButtonType:flag == '2' ? NSButtonTypePushOnPushOff : NSButtonTypeMomentaryChange];
		/* The cell shows no alternate image (it is empty): without this the picture goes away while pressed and when checked */
		[[b cell] setHighlightsBy:NSNoCellMask];
		[[b cell] setShowsStateBy:NSNoCellMask];
		if (flag == '2') {
			[b setState:NSControlStateValueOn];
			[b setWantsLayer:YES];
			[[b layer] setBackgroundColor:[[[NSColor controlAccentColor] colorWithAlphaComponent:0.3] CGColor]];
			[[b layer] setCornerRadius:4];
		}
		[b setEnabled:flag != '1'];
		if (img) {
			[b setImage:img];
			[b setImagePosition:[options rangeOfString:@"S"].location != NSNotFound ? NSImageLeft : NSImageOnly];
		}
		[b setTitle:(!img || [options rangeOfString:@"S"].location != NSNotFound) ? text : @""];
		/* The arrow of a button with a drop-down menu */
		if ([options rangeOfString:@"D"].location != NSNotFound || [options rangeOfString:@"W"].location != NSNotFound) {
			[b setTitle:[[b title] stringByAppendingString:@"\u25BE"]];
			if (img) [b setImagePosition:NSImageLeft];
		}
		if ([f count] > 3 && [f[3] length]) [b setToolTip:f[3]];
		[b setTag:i - firstLine];
		[b setTarget:mffTarget()];
		[b setAction:@selector(buttonsClick:)];
		[b sizeToFit];
		NSSize s = [b frame].size;
		s.width = MAX(s.width + 6, 24);
		s.height = MAX(s.height + 4, 24);
		/* Only a tall view (ToolPalette) has more rows: a ToolBar gets its width after its buttons (ReBar) */
		if (x > 0 && width > 0 && x + s.width > width && [v bounds].size.height >= s.height * 2) { x = 0; y += rowHeight; rowHeight = 0; }
		[b setFrame:NSMakeRect(x, y, s.width, s.height)];
		[v addSubview:b];
		[v.buttons addObject:b];
		objc_setAssociatedObject(b, &kMffGapKey, @(x - rowEnd), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
		rowEnd = x + s.width;
		if (v.column) {
			y += s.height;
			right = MAX(right, s.width);
			continue;
		}
		x += s.width;
		right = MAX(right, x);
		rowHeight = MAX(rowHeight, s.height);
	}
	v.contentWidth = right;
	v.contentHeight = y + rowHeight;
	/* A palette is set again on each selection: it stays where it was scrolled */
	[v setBoundsOrigin:NSMakePoint(0, v.column ? MIN([v bounds].origin.y, MAX(0, v.contentHeight - [v bounds].size.height)) : 0)];
	[v layoutExpand];
}

int mffButtonsItem(void *view, int index, int what) {
	id o = mffObj(view);
	if (![o isKindOfClass:[MffButtonsView class]]) return -1;
	MffButtonsView *v = o;
	if (index < 0) return (int)v.contentWidth;
	if (index >= (int)[v.buttons count] || ![v.buttons[index] isKindOfClass:[NSView class]]) return -1;
	NSRect f = [(NSView *)v.buttons[index] frame];
	return (int)(what ? f.size.width : f.origin.x);
}

int mffViewFittingWidth(void *view) {
	NSView *v = mffView(view);
	return v ? (int)[v fittingSize].width : 0;
}

/* ---- WebBrowser, pictures ---- */

void mffWebLoadURL(void *view, const char *url) {
	id o = mffObj(view);
	NSURL *u = [NSURL URLWithString:mffStr(url)];
	if ([o isKindOfClass:[WKWebView class]] && u) [(WKWebView *)o loadRequest:[NSURLRequest requestWithURL:u]];
}

void mffWebLoadHTML(void *view, const char *html) {
	id o = mffObj(view);
	if ([o isKindOfClass:[WKWebView class]]) [(WKWebView *)o loadHTMLString:mffStr(html) baseURL:nil];
}

void mffWebAction(void *view, int action) {
	id o = mffObj(view);
	if (![o isKindOfClass:[WKWebView class]]) return;
	WKWebView *w = o;
	switch (action) {
	case 0: [w goBack]; break;
	case 1: [w goForward]; break;
	case 2: [w reload]; break;
	case 3: [w stopLoading]; break;
	}
}

void mffViewLoadImage(void *view, const char *path, int center) {
	id o = mffObj(view);
	if (![o isKindOfClass:[MffView class]]) return;
	for (NSView *sub in [(NSView *)o subviews]) {
		if (![sub isKindOfClass:[MffImageView class]]) continue;
		/* ImageBox: CenterImage - the size of the picture in the middle, else stretched over the box */
		MffImageView *i = (MffImageView *)sub;
		[i setImage:[[NSImage alloc] initWithContentsOfFile:mffStr(path)]];
		[i setImageScaling:center ? NSImageScaleNone : NSImageScaleAxesIndependently];
		[i setImageAlignment:NSImageAlignCenter];
		return;
	}
	((MffView *)o).mffImage = [[NSImage alloc] initWithContentsOfFile:mffStr(path)];
	((MffView *)o).mffImageCenter = center != 0;
	[(NSView *)o setNeedsDisplay:YES];
}

/* ---- Menus ---- */

/* The lines "Level Tab Enabled Tab Checked Tab Caption" (the caption can begin with Chr(1) picture Chr(1) and end with
   Tab shortcut). The tag of an item is the index of its line */
static NSMenu *mffBuildMenu(const char *items, SEL action) {
	NSMenu *root = [[NSMenu alloc] init];
	[root setAutoenablesItems:NO];
	NSMutableArray<NSMenu *> *stack = [NSMutableArray arrayWithObject:root];
	NSMenuItem *last = nil;
	NSArray *lines = [mffStr(items) componentsSeparatedByString:@"\n"];
	for (NSUInteger i = 0; i < [lines count]; i++) {
		NSArray *f = [lines[i] componentsSeparatedByString:@"\t"];
		if ([f count] < 4) continue;
		int level = [f[0] intValue];
		while ((int)[stack count] - 1 > level) [stack removeLastObject];
		if ((int)[stack count] - 1 < level && last) {
			NSMenu *sub = [[NSMenu alloc] initWithTitle:[last title]];
			[sub setAutoenablesItems:NO];
			[last setSubmenu:sub];
			[stack addObject:sub];
		}
		NSString *caption = f[3];
		NSImage *img = nil;
		if ([caption hasPrefix:@"\x01"]) {
			NSRange end = [caption rangeOfString:@"\x01" options:0 range:NSMakeRange(1, [caption length] - 1)];
			if (end.location != NSNotFound) {
				img = [[NSImage alloc] initWithContentsOfFile:[caption substringWithRange:NSMakeRange(1, end.location - 1)]];
				caption = [caption substringFromIndex:end.location + 1];
			}
		}
		if ([caption isEqualToString:@"-"]) {
			[[stack lastObject] addItem:[NSMenuItem separatorItem]];
			last = nil;
			continue;
		}
		NSMenuItem *mi = [[NSMenuItem alloc] initWithTitle:mffNoMnemonic(caption) action:action keyEquivalent:@""];
		[mi setTarget:mffTarget()];
		[mi setTag:i];
		[mi setEnabled:[f[1] intValue] != 0];
		[mi setState:[f[2] intValue] ? NSControlStateValueOn : NSControlStateValueOff];
		if (img) { [img setSize:NSMakeSize(16, 16)]; [mi setImage:img]; }
		/* The shortcut after the caption: Ctrl is the Command key of the Mac */
		if ([f count] > 4) {
			NSString *keys = [f[4] uppercaseString];
			NSString *key = [[keys componentsSeparatedByString:@"+"] lastObject];
			NSEventModifierFlags mask = 0;
			if ([keys rangeOfString:@"CTRL"].location != NSNotFound) mask |= NSEventModifierFlagCommand;
			if ([keys rangeOfString:@"SHIFT"].location != NSNotFound) mask |= NSEventModifierFlagShift;
			if ([keys rangeOfString:@"ALT"].location != NSNotFound) mask |= NSEventModifierFlagOption;
			/* F1 - F12 also without the modifiers, the other keys without them stay with the editor */
			int fn = ([key length] > 1 && [key hasPrefix:@"F"]) ? [[key substringFromIndex:1] intValue] : 0;
			NSString *equivalent = nil;
			if ([key length] == 1) equivalent = [key lowercaseString];
			else if (fn >= 1 && fn <= 35) equivalent = [NSString stringWithFormat:@"%C", (unichar)(NSF1FunctionKey + fn - 1)];
			else if (mask) {
				unichar c = 0;
				if ([key isEqualToString:@"DEL"] || [key isEqualToString:@"DELETE"]) c = NSDeleteFunctionKey;
				else if ([key isEqualToString:@"INS"] || [key isEqualToString:@"INSERT"]) c = NSInsertFunctionKey;
				else if ([key isEqualToString:@"HOME"]) c = NSHomeFunctionKey;
				else if ([key isEqualToString:@"END"]) c = NSEndFunctionKey;
				else if ([key isEqualToString:@"PGUP"] || [key isEqualToString:@"PAGEUP"]) c = NSPageUpFunctionKey;
				else if ([key isEqualToString:@"PGDN"] || [key isEqualToString:@"PAGEDOWN"]) c = NSPageDownFunctionKey;
				else if ([key isEqualToString:@"UP"]) c = NSUpArrowFunctionKey;
				else if ([key isEqualToString:@"DOWN"]) c = NSDownArrowFunctionKey;
				else if ([key isEqualToString:@"LEFT"]) c = NSLeftArrowFunctionKey;
				else if ([key isEqualToString:@"RIGHT"]) c = NSRightArrowFunctionKey;
				else if ([key isEqualToString:@"BREAK"] || [key isEqualToString:@"PAUSE"]) c = NSPauseFunctionKey;
				else if ([key isEqualToString:@"TAB"]) c = '\t';
				else if ([key isEqualToString:@"ENTER"]) c = '\r';
				else if ([key isEqualToString:@"SPACE"]) c = ' ';
				else if ([key isEqualToString:@"BACKSPACE"]) c = 8;
				if (c) equivalent = [NSString stringWithFormat:@"%C", c];
			}
			if (equivalent && (mask || fn)) { [mi setKeyEquivalent:equivalent]; [mi setKeyEquivalentModifierMask:mask]; }
		}
		[[stack lastObject] addItem:mi];
		last = mi;
	}
	return root;
}

int mffPopupMenu(const char *items, int x, int y) {
	(void)x; (void)y;
	mffEnsureApp();
	NSMenu *m = mffBuildMenu(items, @selector(popupChosen:));
	mffPopupResult = -1;
	NSView *a = mffPopupAnchor;
	if (a && [a window]) {
		/* The menu of a drop-down button: under the button, at its left edge */
		NSRect b = [a bounds];
		[m popUpMenuPositioningItem:nil atLocation:NSMakePoint(NSMinX(b), [a isFlipped] ? NSMaxY(b) + 2 : NSMinY(b) - 2) inView:a];
	} else {
		[m popUpMenuPositioningItem:nil atLocation:[NSEvent mouseLocation] inView:nil];
	}
	return mffPopupResult;
}

static void mffMenuAutoenable(NSMenu *m) {
	[m setAutoenablesItems:YES];
	for (NSMenuItem *mi in [m itemArray]) if ([mi submenu]) mffMenuAutoenable([mi submenu]);
}

void mffMenuBarSet(const char *items) {
	mffEnsureApp();
	/* A new menu with setMainMenu: the items added to the menu of an active program are not shown in the bar */
	NSMenu *old = [NSApp mainMenu];
	NSMenuItem *appItem = [old itemAtIndex:0];
	[old removeItemAtIndex:0];
	NSMenu *bar = [[NSMenu alloc] init];
	[bar addItem:appItem];
	NSMenu *m = mffBuildMenu(items, @selector(menuBarChosen:));
	while ([m numberOfItems]) {
		NSMenuItem *mi = [m itemAtIndex:0];
		[m removeItemAtIndex:0];
		if ([mi isSeparatorItem]) continue;
		/* An item of the bar only opens a menu: an item without items is the only item of its menu */
		if (![mi submenu]) {
			NSMenu *sub = [[NSMenu alloc] initWithTitle:[mi title]];
			NSMenuItem *only = [[NSMenuItem alloc] initWithTitle:[mi title] action:@selector(menuBarChosen:) keyEquivalent:@""];
			[only setTarget:mffTarget()];
			[only setTag:[mi tag]];
			[sub addItem:only];
			[mi setAction:NULL];
			[mi setSubmenu:sub];
		}
		[bar addItem:mi];
		/* Enabled and Checked of the items change after it: they are asked before the menu opens and before a shortcut (validateMenuItem:) */
		mffMenuAutoenable([mi submenu]);
	}
	[NSApp setMainMenu:bar];
}

/* ---- Dialogs ---- */

/* "Text files|*.txt;*.log|All files|*.*": the extensions of the filter FilterIndex (from 1), nil - all the files */
static NSArray *mffFilterTypes(NSString *filter, int index) {
	NSArray *parts = [filter componentsSeparatedByString:@"|"];
	NSUInteger i = (index > 0 ? index - 1 : 0) * 2 + 1;
	if (i >= [parts count]) return nil;
	NSMutableArray *types = [NSMutableArray array];
	for (NSString *p in [parts[i] componentsSeparatedByString:@";"]) {
		NSString *e = [[p stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] pathExtension];
		if ([e isEqualToString:@"*"] || ![e length]) return nil;
		[types addObject:e];
	}
	return types;
}

char *mffFileDialog(int mode, const char *caption, const char *initialDir, const char *fileName, const char *filter, int filterIndex) {
	mffEnsureApp();
	NSSavePanel *panel;
	if (mode == 2) {
		panel = [NSSavePanel savePanel];
	} else {
		NSOpenPanel *open = [NSOpenPanel openPanel];
		[open setAllowsMultipleSelection:mode == 1];
		[open setCanChooseDirectories:mode == 3];
		[open setCanChooseFiles:mode != 3];
		panel = open;
	}
	if (caption && *caption) [panel setMessage:mffStr(caption)];
	if (initialDir && *initialDir) [panel setDirectoryURL:[NSURL fileURLWithPath:mffStr(initialDir)]];
	if (fileName && *fileName) [panel setNameFieldStringValue:[mffStr(fileName) lastPathComponent]];
	if (mode != 3) {
		NSArray *types = mffFilterTypes(mffStr(filter), filterIndex);
		#pragma clang diagnostic push
		#pragma clang diagnostic ignored "-Wdeprecated-declarations"
		if (types) [panel setAllowedFileTypes:types];
		#pragma clang diagnostic pop
	}
	if ([panel runModal] != NSModalResponseOK) return NULL;
	if (mode == 2) return mffDup([[panel URL] path]);
	NSMutableArray *paths = [NSMutableArray array];
	for (NSURL *u in [(NSOpenPanel *)panel URLs]) [paths addObject:[u path]];
	return mffDup([paths componentsJoinedByString:@"\n"]);
}

/* A message box with the list of the font families and the size: NSFontPanel is not modal */
char *mffFontDialog(const char *fontName, int size, int style, int fontColor) {
	mffEnsureApp();
	NSAlert *a = [[NSAlert alloc] init];
	[a setMessageText:@"Font"];
	[a addButtonWithTitle:@"OK"];
	[a addButtonWithTitle:@"Cancel"];
	NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 280, 28)];
	NSPopUpButton *names = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0, 0, 210, 26) pullsDown:NO];
	[names addItemsWithTitles:[[NSFontManager sharedFontManager] availableFontFamilies]];
	if (fontName && *fontName) [names selectItemWithTitle:mffStr(fontName)];
	NSTextField *sizeField = [[NSTextField alloc] initWithFrame:NSMakeRect(220, 2, 60, 22)];
	[sizeField setIntValue:size > 0 ? size : 10];
	[box addSubview:names];
	[box addSubview:sizeField];
	[a setAccessoryView:box];
	if ([a runModal] != NSAlertFirstButtonReturn) return NULL;
	return mffDup([NSString stringWithFormat:@"%@\n%d\n%d\n%d", [names titleOfSelectedItem], [sizeField intValue], style, fontColor]);
}

/* NSColorPanel is not modal: the modal loop runs until the panel is closed */
int mffColorDialog(const char *caption, int colorValue) {
	mffEnsureApp();
	NSColorPanel *p = [NSColorPanel sharedColorPanel];
	if (caption && *caption) [p setTitle:mffStr(caption)];
	if (colorValue >= 0) [p setColor:mffColor(colorValue)];
	id token = [[NSNotificationCenter defaultCenter] addObserverForName:NSWindowWillCloseNotification object:p queue:nil usingBlock:^(NSNotification *n) {
		[NSApp stopModal];
	}];
	[p makeKeyAndOrderFront:nil];
	[NSApp runModalForWindow:p];
	[[NSNotificationCenter defaultCenter] removeObserver:token];
	NSColor *c = [[p color] colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
	if (!c) return -1;
	return ((int)lround([c redComponent] * 255)) | ((int)lround([c greenComponent] * 255) << 8) | ((int)lround([c blueComponent] * 255) << 16);
}

/* ---- Regular expressions ---- */

static NSMutableDictionary<NSNumber *, NSRegularExpression *> *mffRegexes;
static NSString *mffRegexLastError;
static int mffRegexNext;

int mffRegexCompile(const char *pattern, int flags) {
	NSRegularExpressionOptions o = 0;
	if (flags & 1) o |= NSRegularExpressionCaseInsensitive;
	if (flags & 2) o |= NSRegularExpressionAnchorsMatchLines;
	if (flags & 4) o |= NSRegularExpressionDotMatchesLineSeparators;
	if (flags & 8) o |= NSRegularExpressionAllowCommentsAndWhitespace;
	NSError *err = nil;
	NSRegularExpression *r = [NSRegularExpression regularExpressionWithPattern:mffStr(pattern) options:o error:&err];
	if (!r) {
		mffRegexLastError = [err localizedDescription];
		return 0;
	}
	if (!mffRegexes) mffRegexes = [NSMutableDictionary dictionary];
	mffRegexes[@(++mffRegexNext)] = r;
	return mffRegexNext;
}

char *mffRegexError(void) {
	return mffDup(mffRegexLastError ?: @"");
}

void mffRegexFree(int id_) {
	[mffRegexes removeObjectForKey:@(id_)];
}

/* The offsets are the ones of the bytes of UTF-8 like in the other versions */
int mffRegexExec(int id_, const char *subject, int startByte, int *offsets, int maxGroups) {
	NSRegularExpression *r = mffRegexes[@(id_)];
	if (!r || !subject) return 0;
	NSString *s = [NSString stringWithUTF8String:subject];
	if (!s) return 0;
	NSString *head = [[NSString alloc] initWithBytes:subject length:startByte encoding:NSUTF8StringEncoding];
	NSUInteger start = head ? [head length] : 0;
	NSTextCheckingResult *m = [r firstMatchInString:s options:0 range:NSMakeRange(start, [s length] - start)];
	if (!m) return 0;
	int count = (int)[m numberOfRanges];
	for (int i = 0; i < count && i < maxGroups; i++) {
		NSRange g = [m rangeAtIndex:i];
		if (g.location == NSNotFound) {
			offsets[i * 2] = -1;
			offsets[i * 2 + 1] = -1;
		} else {
			offsets[i * 2] = (int)[[s substringToIndex:g.location] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
			offsets[i * 2 + 1] = offsets[i * 2] + (int)[[s substringWithRange:g] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
		}
	}
	return count;
}

/* ---- Canvas: draws on the current graphics context, the path works like the one of cairo ---- */

static NSBezierPath *mffPath;
static MffView *mffLockedView;
static NSImage *mffLockedPage;

static NSBezierPath *mffCurrentPath(void) {
	if (!mffPath) mffPath = [NSBezierPath bezierPath];
	return mffPath;
}

static NSColor *mffColorAlpha(int color, int alpha) {
	return [mffColor(color < 0 ? 0 : color) colorWithAlphaComponent:alpha / 255.0];
}

void mffCanvasBegin(void *id_) {
	mffPath = nil;
	if (id_ && [mffObj(id_) isKindOfClass:[NSImage class]]) {
		/* A page of a PrintDocument */
		[(NSImage *)mffObj(id_) lockFocusFlipped:YES];
		mffLockedPage = mffObj(id_);
		return;
	}
	if ([NSGraphicsContext currentContext] || !id_) return;
	/* Out of the drawing of the view: on the bitmap of the view, drawRect shows it */
	MffView *v = (__bridge MffView *)mffViewLayout(id_);
	if (![v isKindOfClass:[MffView class]]) return;
	NSSize s = [v bounds].size;
	if (s.width < 1 || s.height < 1) return;
	CGFloat sc = [[v window] backingScaleFactor];
	if (sc < 1) sc = 1;
	if (!v->canvasCG || !NSEqualSizes(v->canvasSize, s)) {
		if (v->canvasCG) CGContextRelease(v->canvasCG);
		CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
		size_t pw = (size_t)ceil(s.width * sc), ph = (size_t)ceil(s.height * sc);
		v->canvasCG = CGBitmapContextCreate(NULL, pw, ph, 8, 0, cs, kCGImageAlphaPremultipliedLast);
		CGColorSpaceRelease(cs);
		if (!v->canvasCG) return;
		/* From the top left corner in points like the view */
		CGContextTranslateCTM(v->canvasCG, 0, ph);
		CGContextScaleCTM(v->canvasCG, sc, -sc);
		v->canvasSize = s;
	}
	CGContextSaveGState(v->canvasCG);
	v->canvasBusy = YES;
	[NSGraphicsContext saveGraphicsState];
	[NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithCGContext:v->canvasCG flipped:YES]];
	mffLockedView = v;
}

void mffCanvasEnd(void *id_) {
	(void)id_;
	if (mffLockedPage) {
		[mffLockedPage unlockFocus];
		mffLockedPage = nil;
		return;
	}
	if (mffLockedView) {
		[NSGraphicsContext restoreGraphicsState];
		CGContextRestoreGState(mffLockedView->canvasCG);
		mffLockedView->canvasBusy = NO;
		[mffLockedView setNeedsDisplay:YES];
		mffLockedView = nil;
	}
}

void mffCanvasNewPath(void) { mffPath = nil; }
void mffCanvasMoveTo(double x, double y) { [mffCurrentPath() moveToPoint:NSMakePoint(x, y)]; }
void mffCanvasLineTo(double x, double y) {
	NSBezierPath *p = mffCurrentPath();
	if ([p isEmpty]) [p moveToPoint:NSMakePoint(x, y)]; else [p lineToPoint:NSMakePoint(x, y)];
}
void mffCanvasCurveTo(double x1, double y1, double x2, double y2, double x3, double y3) {
	NSBezierPath *p = mffCurrentPath();
	if ([p isEmpty]) [p moveToPoint:NSMakePoint(x1, y1)];
	[p curveToPoint:NSMakePoint(x3, y3) controlPoint1:NSMakePoint(x1, y1) controlPoint2:NSMakePoint(x2, y2)];
}
void mffCanvasArc(double cx, double cy, double r, double a1, double a2, int negative) {
	[mffCurrentPath() appendBezierPathWithArcWithCenter:NSMakePoint(cx, cy) radius:r startAngle:a1 * 180.0 / M_PI endAngle:a2 * 180.0 / M_PI clockwise:negative != 0];
}
void mffCanvasRectPath(double x, double y, double w, double h) { [mffCurrentPath() appendBezierPathWithRect:NSMakeRect(x, y, w, h)]; }
void mffCanvasClosePath(void) { if (![mffCurrentPath() isEmpty]) [mffCurrentPath() closePath]; }
void mffCanvasClip(void) {
	if (![NSGraphicsContext currentContext]) return;
	[mffCurrentPath() addClip];
	mffPath = nil;
}
void mffCanvasFill(int color, int alpha) {
	if (![NSGraphicsContext currentContext]) return;
	[mffColorAlpha(color, alpha) setFill];
	[mffCurrentPath() fill];
}
void mffCanvasStroke(int color, int alpha, double lineWidth, const char *dash) {
	if (![NSGraphicsContext currentContext]) return;
	NSBezierPath *p = mffCurrentPath();
	[mffColorAlpha(color, alpha) setStroke];
	[p setLineWidth:lineWidth];
	NSArray *parts = (dash && *dash) ? [mffStr(dash) componentsSeparatedByString:@","] : @[];
	CGFloat pattern[8];
	NSInteger n = 0;
	for (NSString *s in parts) if (n < 8) pattern[n++] = [s doubleValue];
	[p setLineDash:n ? pattern : NULL count:n phase:0];
	[p stroke];
}
void mffCanvasFillRect(double x, double y, double w, double h, int color, int alpha) {
	if (![NSGraphicsContext currentContext]) return;
	[mffColorAlpha(color, alpha) setFill];
	[NSBezierPath fillRect:NSMakeRect(x, y, w, h)];
}
void mffCanvasInvertRect(double x, double y, double w, double h) {
	NSGraphicsContext *g = [NSGraphicsContext currentContext];
	if (!g) return;
	CGContextRef c = [g CGContext];
	CGContextSaveGState(c);
	CGContextSetBlendMode(c, kCGBlendModeDifference);
	CGContextSetRGBFillColor(c, 1, 1, 1, 1);
	CGContextFillRect(c, CGRectMake(x, y, w, h));
	CGContextRestoreGState(c);
}
void mffCanvasRotate(double x, double y, double angle) {
	if (![NSGraphicsContext currentContext]) return;
	NSAffineTransform *t = [NSAffineTransform transform];
	[t translateXBy:x yBy:y];
	/* The view is flipped: counterclockwise on the screen */
	[t rotateByDegrees:-angle];
	[t translateXBy:-x yBy:-y];
	[t concat];
}
void mffCanvasSave(void) { if ([NSGraphicsContext currentContext]) [NSGraphicsContext saveGraphicsState]; }
void mffCanvasRestore(void) { if ([NSGraphicsContext currentContext]) [NSGraphicsContext restoreGraphicsState]; }

/* FontSize is in the points of the view */
static NSFont *mffCanvasFont(const char *name, double size, int bold, int italic) {
	CGFloat sz = size > 0 ? size : [NSFont systemFontSize];
	NSFont *f = (name && *name && strcmp(name, "System")) ? [NSFont fontWithName:mffStr(name) size:sz] : nil;
	if (!f) f = [NSFont systemFontOfSize:sz];
	NSFontManager *m = [NSFontManager sharedFontManager];
	if (bold) f = [m convertFont:f toHaveTrait:NSBoldFontMask];
	if (italic) f = [m convertFont:f toHaveTrait:NSItalicFontMask];
	return f;
}

void mffCanvasText(double x, double y, const char *text, int color, int bkColor, const char *fontName, double fontSize, int bold, int italic) {
	if (![NSGraphicsContext currentContext]) return;
	NSMutableDictionary *a = [NSMutableDictionary dictionary];
	a[NSFontAttributeName] = mffCanvasFont(fontName, fontSize, bold, italic);
	a[NSForegroundColorAttributeName] = mffColor(color < 0 ? 0 : color);
	if (bkColor >= 0) a[NSBackgroundColorAttributeName] = mffColor(bkColor);
	[mffStr(text) drawAtPoint:NSMakePoint(x, y) withAttributes:a];
}

int mffCanvasTextWidth(const char *text, const char *fontName, double fontSize, int bold, int italic) {
	return (int)ceil([mffStr(text) sizeWithAttributes:@{NSFontAttributeName: mffCanvasFont(fontName, fontSize, bold, italic)}].width);
}

int mffCanvasTextHeight(const char *fontName, double fontSize, int bold, int italic) {
	return (int)ceil([@"Wg" sizeWithAttributes:@{NSFontAttributeName: mffCanvasFont(fontName, fontSize, bold, italic)}].height);
}

/* The pixels of the view can not be read while it draws */
int mffCanvasGetPixel(double x, double y) {
	(void)x; (void)y;
	return -1;
}

void mffCanvasImage(const char *path, double x, double y, double w, double h, int alpha) {
	if (![NSGraphicsContext currentContext] || !path || !*path) return;
	NSImage *img = [[NSImage alloc] initWithContentsOfFile:mffStr(path)];
	if (!img) return;
	NSSize s = [img size];
	[img drawInRect:NSMakeRect(x, y, w > 0 ? w : s.width, h > 0 ? h : s.height) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:alpha / 255.0 respectFlipped:YES hints:nil];
}

static id mffFileTable(void *view) { return mffTable(view); }

/* ---- OpenFileControl: the file list in a table ---- */

static NSMutableDictionary *mffFileState(id table) {
	return objc_getAssociatedObject(table, &kMffFileViewKey);
}

static void mffFileViewList(id table) {
	NSMutableDictionary *st = mffFileState(table);
	NSMutableArray *items = mffItems(table);
	[items removeAllObjects];
	NSArray *names = [[[NSFileManager defaultManager] contentsOfDirectoryAtPath:st[@"dir"] error:nil] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
	NSMutableArray *dirs = [NSMutableArray array], *files = [NSMutableArray array];
	NSArray *patterns = [st[@"patterns"] componentsSeparatedByString:@";"];
	for (NSString *n in names) {
		if ([n hasPrefix:@"."]) continue;
		BOOL isDir = NO;
		[[NSFileManager defaultManager] fileExistsAtPath:[st[@"dir"] stringByAppendingPathComponent:n] isDirectory:&isDir];
		if (isDir) { [dirs addObject:n]; continue; }
		for (NSString *p in patterns) {
			NSString *t = [p stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
			if (![t length] || [t isEqualToString:@"*"] || [t isEqualToString:@"*.*"] || [[NSPredicate predicateWithFormat:@"SELF LIKE[c] %@", t] evaluateWithObject:n]) { [files addObject:n]; break; }
		}
	}
	[items addObject:@".."];
	for (NSString *d in dirs) [items addObject:[d stringByAppendingString:@"/"]];
	[items addObjectsFromArray:files];
	[table reloadData];
}

/* A choice in the file list: "select" (the file), "activate" (Activate: a double click), "folder" (another folder) */
static void mffFileViewChoose(id table, id owner, NSInteger row, BOOL activate) {
	NSMutableDictionary *st = mffFileState(table);
	NSArray *items = mffItems(table);
	if (!st || row < 0 || row >= (NSInteger)[items count]) return;
	NSString *name = items[row];
	if ([name isEqualToString:@".."] || [name hasSuffix:@"/"]) {
		if (!activate) return;
		st[@"dir"] = [name isEqualToString:@".."] ? [st[@"dir"] stringByDeletingLastPathComponent] : [st[@"dir"] stringByAppendingPathComponent:[name substringToIndex:[name length] - 1]];
		st[@"event"] = @"folder";
		st[@"files"] = @"";
		mffFileViewList(table);
	} else {
		st[@"event"] = activate ? @"activate" : @"select";
		st[@"files"] = [st[@"dir"] stringByAppendingPathComponent:name];
	}
	void *ctrl = mffGetCtrl(owner);
	if (ctrl) mffOnChange(ctrl, (int)row);
}

char *mffFileViewAttr(void *view, const char *name) {
	id t = mffFileTable(view);
	NSMutableDictionary *st = t ? mffFileState(t) : nil;
	NSString *n = mffStr(name);
	if (!st) return NULL;
	if ([n isEqualToString:@"data-event"]) return mffDup(st[@"event"]);
	if ([n isEqualToString:@"data-dir"]) return mffDup(st[@"dir"]);
	if ([n isEqualToString:@"data-files"]) return mffDup(st[@"files"]);
	return NULL;
}

void mffFileViewFill(void *view, const char *dir, const char *patterns, int multiple) {
	(void)multiple;
	id t = mffFileTable(view);
	if (!t) return;
	NSMutableDictionary *st = mffFileState(t);
	if (!st) {
		st = [NSMutableDictionary dictionary];
		objc_setAssociatedObject(t, &kMffFileViewKey, st, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	}
	st[@"dir"] = mffStr(dir);
	st[@"patterns"] = mffStr(patterns);
	st[@"event"] = @"";
	st[@"files"] = @"";
	mffFileViewList(t);
}

/* ---- The pages of a PrintDocument: pictures, the Canvas draws in them between mffCanvasBegin and mffCanvasEnd ---- */

void *mffPageCreate(int width, int height) {
	NSImage *img = [[NSImage alloc] initWithSize:NSMakeSize(width > 0 ? width : 1, height > 0 ? height : 1)];
	return (__bridge_retained void *)img;
}

void mffPageFree(void *page) {
	if (page) (void)(__bridge_transfer id)page;
}

void mffPageDraw(void *page, int x, int y, int w, int h) {
	if (!page || ![NSGraphicsContext currentContext]) return;
	NSImage *img = (__bridge NSImage *)page;
	[[NSColor whiteColor] setFill];
	NSRectFill(NSMakeRect(x, y, w, h));
	[img drawInRect:NSMakeRect(x, y, w, h) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
}

/* The view of the print operation: one page of the paper for each picture */
@interface MffPagesView : NSView
@property (nonatomic, strong) NSArray<NSImage *> *pages;
@end

@implementation MffPagesView
- (BOOL)isFlipped { return YES; }
- (BOOL)knowsPageRange:(NSRangePointer)r {
	*r = NSMakeRange(1, [self.pages count]);
	return YES;
}
- (NSRect)rectForPage:(NSInteger)n {
	NSSize s = [self bounds].size;
	CGFloat h = s.height / MAX([self.pages count], 1);
	return NSMakeRect(0, (n - 1) * h, s.width, h);
}
- (void)drawRect:(NSRect)r {
	NSSize s = [self bounds].size;
	CGFloat h = s.height / MAX([self.pages count], 1);
	for (NSUInteger i = 0; i < [self.pages count]; i++) {
		NSRect to = NSMakeRect(0, i * h, s.width, h);
		if (NSIntersectsRect(to, r)) [self.pages[i] drawInRect:to fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES hints:nil];
	}
}
@end

void mffPagesPrint(void **pages, int count, const char *name) {
	mffEnsureApp();
	if (count <= 0) return;
	NSMutableArray *a = [NSMutableArray array];
	for (int i = 0; i < count; i++) [a addObject:(__bridge NSImage *)pages[i]];
	NSSize s = [(NSImage *)a[0] size];
	MffPagesView *v = [[MffPagesView alloc] initWithFrame:NSMakeRect(0, 0, s.width, s.height * count)];
	v.pages = a;
	NSPrintInfo *info = [[NSPrintInfo sharedPrintInfo] copy];
	[info setHorizontalPagination:NSPrintingPaginationModeFit];
	[info setVerticalPagination:NSPrintingPaginationModeAutomatic];
	NSPrintOperation *op = [NSPrintOperation printOperationWithView:v printInfo:info];
	[op setJobTitle:mffStr(name)];
	[op runOperation];
}

#define MFF_MAIN_THREAD_WRAPPERS
#include "../Apple/mffMainThread.h"
