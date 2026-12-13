// Same-host idle references. No event injection, microphone, player or speech model.
#import <AppKit/AppKit.h>
#import <libproc.h>
#import <sys/resource.h>
#import <unistd.h>
#import <mach/mach_time.h>
static struct rusage_info_v6 sample(void) {
    struct rusage_info_v6 r = {0};
    if (proc_pid_rusage(getpid(), RUSAGE_INFO_V6, (rusage_info_t *)&r)) abort();
    return r;
}
int main(int argc, char **argv) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [NSApp finishLaunching];
        NSStatusItem *item = nil;
        NSPanel *window = nil;
        if (argc > 1) {
            item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
            item.button.image = [NSImage imageWithSystemSymbolName:@"waveform" accessibilityDescription:nil];
            window = [[NSPanel alloc] initWithContentRect:NSMakeRect(10,10,180,60)
                    styleMask:NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:NO];
            [window orderFrontRegardless];
        }
        __block struct rusage_info_v6 initial;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{
            [window orderOut:nil];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,250*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
                initial = sample();
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,600LL*NSEC_PER_SEC),dispatch_get_main_queue(),^{
                    struct rusage_info_v6 last = sample();
                    mach_timebase_info_data_t info;
                    mach_timebase_info(&info);
                    printf("AppKit status_and_hidden_panel=%d CPU_ms=%.5f irq=%llu pkg=%llu footprint_MiB=%.3f\n",
                        item != nil, (last.ri_user_time+last.ri_system_time-initial.ri_user_time-initial.ri_system_time)
                        * (double)info.numer / info.denom / 1e6,
                        last.ri_interrupt_wkups-initial.ri_interrupt_wkups,
                        last.ri_pkg_idle_wkups-initial.ri_pkg_idle_wkups,last.ri_phys_footprint/1048576.);
                    exit(0);
                });
            });
        });
        [NSApp run];
    }
}
