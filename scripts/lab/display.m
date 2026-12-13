#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <mach/mach_time.h>

// The timed endpoint is this process's visible, nonactivating AppKit control.
// An actual third-party target would require its own observation.
int boardCount(void) {
    @autoreleasepool { return (int)NSPasteboard.generalPasteboard.changeCount; }
}

void toggle(const char *bundle) {
    @autoreleasepool {
        NSString *key = [@"com.lighttts.test.toggle." stringByAppendingString:@(bundle)];
        [NSDistributedNotificationCenter.defaultCenter postNotificationName:key object:nil
            userInfo:nil deliverImmediately:YES];
    }
}

uint64_t displayText(int before, char *dest, size_t length) {
    @autoreleasepool {
        static NSPanel *panel;
        static NSTextView *view;
        if (!panel) {
            [NSApplication sharedApplication];
            panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(40, 100, 720, 380)
                styleMask:NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
            view = [[NSTextView alloc] initWithFrame:panel.contentView.bounds];
            view.richText = NO;
            view.allowsUndo = NO;
            view.font = [NSFont systemFontOfSize:15];
            [panel.contentView addSubview:view];
            [panel orderFrontRegardless];
        }
        if (before < 0) {
            view.string = @"";
            [panel display];
            return 0;
        }
        if (before == boardCount()) return 0;
        NSString *s = [NSPasteboard.generalPasteboard stringForType:NSPasteboardTypeString];
        if (s.length == 0) return 0;
        [view pasteAsPlainText:nil];
        NSLayoutManager *layout = view.layoutManager;
        [layout ensureLayoutForTextContainer:view.textContainer];
        NSRect used = [layout usedRectForTextContainer:view.textContainer];
        [panel display];
        [CATransaction flush];
        if (!panel.visible || ![view.string isEqualToString:s] ||
            NSMaxY(used) > NSHeight(panel.contentView.bounds) || NSIsEmptyRect(used) ||
            ![view.string getCString:dest maxLength:length encoding:NSUTF8StringEncoding]) abort();
        return mach_absolute_time();
    }
}
