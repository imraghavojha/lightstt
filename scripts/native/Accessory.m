#import <AppKit/AppKit.h>

// Same AppKit work in each host. Isolate the runtime floor before any capture/inference.
static void phase(const char *stage) {
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:.38];
    while (limit.timeIntervalSinceNow > 0) {
        @autoreleasepool {
            [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:limit];
        }
    }
    puts(stage);
    fflush(stdout);
}

typedef void *(*PanelContent)(void);
int run_control(PanelContent makeView) {
    @autoreleasepool {
        if (getenv("GITHUB_ACTIONS") == NULL) return 1;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [NSApp finishLaunching];
        phase("app");
        NSStatusItem *status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        status.button.image = [NSImage imageWithSystemSymbolName:@"waveform" accessibilityDescription:@"Recorder"];
        phase("status");
        NSPanel *window;
        @autoreleasepool {
            window = [[NSPanel alloc] initWithContentRect:NSMakeRect(200,200,400,160)
              styleMask:NSWindowStyleMaskNonactivatingPanel | NSWindowStyleMaskBorderless
              backing:NSBackingStoreBuffered defer:YES];
            window.releasedWhenClosed = NO;
            window.opaque = NO;
            window.backgroundColor = NSColor.clearColor;
            window.hasShadow = NO;
            window.animationBehavior = NSWindowAnimationBehaviorNone;
            window.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
            if (makeView) {
                window.contentView = (__bridge_transfer NSView *)makeView();
            } else {
                NSTextField *field = [NSTextField labelWithString:@"Recording"];
                field.textColor = NSColor.whiteColor;
                field.alignment = NSTextAlignmentCenter;
                field.font = [NSFont systemFontOfSize:13 weight:NSFontWeightMedium];
                field.drawsBackground = YES;
                field.backgroundColor = NSColor.blackColor;
                window.contentView = field;
            }
            [window orderFrontRegardless];
            [window display];
        }
        phase("shown");
        if (!window.visible) return 2;
        @autoreleasepool { [window orderOut:nil]; }
        phase("hidden");
        @autoreleasepool {
            [window close];
            window.contentView = nil;
            window = nil;
        }
        phase("closed");
        if (!status.button.image) return 3;
        [NSThread sleepForTimeInterval:.2];
    }
    return 0;
}

#if ENTRY
int main(void) { return run_control(NULL); }
#endif
