#import <QuartzCore/QuartzCore.h>
#import <AppKit/AppKit.h>
#import <mach/mach_time.h>
#import <libproc.h>
#import <sys/resource.h>

// External observer. No instrumentation in either binary.
int sample(int pid, uint64_t *v) {
    struct rusage_info_v6 r = {0};
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)&r)) return -1;
    v[0] = r.ri_user_time + r.ri_system_time;
    v[1] = r.ri_interrupt_wkups;
    v[2] = r.ri_pkg_idle_wkups;
    v[3] = r.ri_energy_nj;
    v[4] = r.ri_phys_footprint;
    v[5] = r.ri_lifetime_max_phys_footprint;
    return 0;
}

double scale(void) {
    mach_timebase_info_data_t t;
    mach_timebase_info(&t);
    return (double)t.numer / t.denom;
}

void toggle(const char *bundle) {
    @autoreleasepool {
        NSString *key = [@"com.lighttts.test.toggle." stringByAppendingString:@(bundle)];
        [NSDistributedNotificationCenter.defaultCenter postNotificationName:key object:nil userInfo:nil deliverImmediately:YES];
    }
}

int boardCount(void) {
    @autoreleasepool { return (int)NSPasteboard.generalPasteboard.changeCount; }
}

uint64_t render(int before, char *dest, size_t length) {
    @autoreleasepool {
        static NSPanel *panel;
        static NSTextField *field;
        if (!panel) {
            [NSApplication sharedApplication];
            panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(30, 200, 650, 50)
                styleMask:NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
            field = [NSTextField labelWithString:@""];
            field.frame = panel.contentView.bounds;
            [panel.contentView addSubview:field];
            [panel orderFrontRegardless];
        }
        if (before < 0) { field.stringValue = @""; [panel display]; return 0; }
        if (boardCount() == before) return 0;
        NSString *s = [NSPasteboard.generalPasteboard stringForType:NSPasteboardTypeString];
        if (!s.length || ![s getCString:dest maxLength:length encoding:NSUTF8StringEncoding]) return 0;
        field.stringValue = s;
        [panel display];
        [CATransaction flush];
        if (!panel.visible || ![field.stringValue isEqualToString:s]) return 0;
        return mach_absolute_time();
    }
}
