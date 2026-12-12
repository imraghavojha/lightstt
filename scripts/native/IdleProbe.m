// Disposable native controls. No global input, polling, dictation or sleep-policy change.
#import <AppKit/AppKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <stdio.h>
#import <unistd.h>

static NSUInteger wake, waits, events, systemEvents, updates;
static BOOL tracking;
static NSStatusItem *item;
static NSPanel *panel;

@interface ControlApp : NSApplication
@end
@implementation ControlApp
- (void)sendEvent:(NSEvent *)event {
    if (event.type == NSEventTypeApplicationDefined && event.subtype == 77) {
        printf("OK %lu %lu %lu %lu %lu\n",wake,waits,events,systemEvents,updates);
        fflush(stdout);
        exit(0);
    }
    if (tracking) {
        events++;
        if (event.type == NSEventTypeSystemDefined || event.type == NSEventTypeAppKitDefined) systemEvents++;
    }
    [super sendEvent:event];
}
- (void)updateWindows {
    if (tracking) updates++;
    [super updateWindows];
}
@end

static void begin() {
    tracking = YES;
    puts("ready");
    fflush(stdout);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        unsigned char key;
        if (read(STDIN_FILENO, &key, 1) != 1 || key != 84) exit(6);
        dispatch_async(dispatch_get_main_queue(), ^{
            tracking = NO;
            if (item && (item.button.image == nil || !item.visible)) exit(3);
            if (panel && panel.visible) exit(4);
            if (!NSApp) {
                printf("OK %lu %lu 0 0 0\n",wake,waits); fflush(stdout); exit(0);
            }
            [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined
                location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil
                subtype:77 data1:0 data2:0] atStart:YES];
        });
    });
}

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc != 2 || !getenv("RUNNER_ENVIRONMENT") || strcmp(getenv("RUNNER_ENVIRONMENT"),"github-hosted")) return 1;
        NSString *mode = [NSString stringWithUTF8String:argv[1]];
        BOOL noUI = [mode isEqualToString:@"foundation"];
        BOOL observe = ![mode isEqualToString:@"stock"];
        BOOL manual = [mode hasPrefix:@"manual"];
        BOOL isPanel = [mode hasSuffix:@"panel"] || !observe;
        if (!noUI) {
            [ControlApp sharedApplication];
            [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
            if (manual) [NSApp finishLaunching];
            if (![mode isEqualToString:@"application"]) {
                item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
                if ([mode hasPrefix:@"drawn"]) {
                    NSImage *mark = [NSImage imageWithSize:NSMakeSize(17, 17) flipped:NO drawingHandler:^BOOL(NSRect rect){
                        [[NSColor blackColor] setFill];
                        for (int i=0;i<5;i++) NSRectFill(NSMakeRect(1+i*3,abs(i-2)*2+1,2,15-4*abs(i-2)));
                        return YES;
                    }];
                    mark.template = YES;
                    item.button.image = mark;
                } else {
                    item.button.image = [NSImage imageWithSystemSymbolName:@"waveform" accessibilityDescription:nil];
                }
            }
            if (isPanel) {
                panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(30,20,400,160)
                    styleMask:NSWindowStyleMaskNonactivatingPanel | NSWindowStyleMaskBorderless
                    backing:NSBackingStoreBuffered defer:YES];
                panel.animationBehavior = NSWindowAnimationBehaviorNone;
                panel.opaque = NO;
                panel.backgroundColor = NSColor.clearColor;
                panel.hasShadow = NO;
                panel.collectionBehavior=NSWindowCollectionBehaviorCanJoinAllSpaces|NSWindowCollectionBehaviorFullScreenAuxiliary;
                panel.contentView.wantsLayer = YES;
                [panel orderFrontRegardless];
                [panel display];
                if (!panel.visible) return 5;
            }
        }
        if (observe) {
            CFRunLoopObserverRef listener = CFRunLoopObserverCreateWithHandler(NULL,
                kCFRunLoopBeforeWaiting | kCFRunLoopAfterWaiting, true, 0,
                ^(CFRunLoopObserverRef o,CFRunLoopActivity action){
                    if (!tracking) return;
                    if (action == kCFRunLoopBeforeWaiting) waits++;
                    if (action == kCFRunLoopAfterWaiting) wake++;
                });
            CFRunLoopAddObserver(CFRunLoopGetMain(), listener,kCFRunLoopCommonModes);
            CFRelease(listener);
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,300*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
            [panel orderOut:nil];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,450*NSEC_PER_MSEC),dispatch_get_main_queue(),^{ begin(); });
        });
        if (noUI) {
            [NSRunLoop.mainRunLoop addPort:NSPort.port forMode:NSDefaultRunLoopMode];
            CFRunLoopRun();
        } else if (manual) {
            for (;;) {
                @autoreleasepool {
                    NSEvent *event = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:NSDate.distantFuture
                            inMode:NSDefaultRunLoopMode dequeue:YES];
                    if (event) [NSApp sendEvent:event];
                    [NSApp updateWindows];
                }
            }
        } else {
            [NSApp run];
        }
    }
    return 9;
}
