// Only an Apple-event state machine. There is no audio engine, file or output.
#import <AppKit/AppKit.h>
#import <unistd.h>

@interface Player : NSObject <NSApplicationDelegate>
@end
@implementation Player {
    BOOL second;
    BOOL playing;
    BOOL stopped;
    unsigned char pauses, resumes, reads, errors, scenario, track;
    unsigned int generation, trackReads;
}
- (void)announce {
    if (scenario == 'n') return;
    NSString *event = second ? @"test.lighttts.ensemble.PlaybackStateChanged" : @"test.lighttts.solo.playerInfo";
    NSDictionary *values = @{@"Player State": stopped ? @"Stopped" : (playing ? @"Playing" : @"Paused"),
                              (second ? @"Track ID" : @"PersistentID"): @(track)};
    [[NSDistributedNotificationCenter defaultCenter] postNotificationName:event
        object:nil userInfo:values deliverImmediately:YES];
}
- (void)snapshot:(unsigned char *)target {
    unsigned char status[] = {stopped ? 2 : (playing ? 1 : 0), pauses, resumes, reads, errors};
    memcpy(target, status, sizeof(status));
}
- (void)reply {
#ifndef LOCAL_SENDER
    unsigned char status[5];
    [self snapshot:status];
    if (write(STDOUT_FILENO, status, sizeof(status)) != sizeof(status)) exit(13);
#endif
}
- (void)control:(unsigned char)command {
    if (command == 'q') exit(0);
    if (command == '?') { [self reply]; return; }
    if (command == 'u') {
        playing = YES; [self announce]; playing = NO; [self announce];
    } else if (command == 'v') {
        track++;
    } else if (command == 't') {
        track++;
        scenario = 'a';
        [self announce];
    } else if (command == 's') {
        stopped = YES; playing = NO; [self announce];
    } else {
        generation++;
        pauses = resumes = reads = errors = trackReads = 0;
        playing = command != 'p'; stopped = NO; track = 1;
        scenario = command;
    }
    [self reply];
}
- (void)handle:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    if (event.eventID == 'getd') {
        reads++;
        NSAppleEventDescriptor *specifier = [event paramDescriptorForKeyword:keyDirectObject];
        NSAppleEventDescriptor *record = [specifier coerceToDescriptorType:typeAERecord];
        OSType property = [record descriptorForKeyword:'seld'].typeCodeValue;
        if (property == (second ? 'ID  ' : 'pPID')) {
            NSAppleEventDescriptor *outer = [[record descriptorForKeyword:'from'] coerceToDescriptorType:typeAERecord];
            if ([outer descriptorForKeyword:'seld'].typeCodeValue != 'pTrk') {
                errors++;
                return;
            }
            trackReads++;
            // A user changes the transport during the potentially slow item
            // query. No distributed notification arrives on these edges.
            if (trackReads == 1 && (scenario == 'o' || scenario == 'h')) {
                playing = NO;
                stopped = scenario == 'h';
            }
            if (trackReads == 3 && (scenario == 'g' || scenario == 'y')) {
                stopped = scenario == 'g';
                playing = !stopped;
            }
            if ((scenario == 'm' && trackReads >= 3) ||
                (scenario == 'c' && trackReads == 1) ||
                (scenario == 'w' && trackReads == 2)) return;
            if (scenario == 'k') {
                [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithTypeCode:'msng'] forKeyword:keyDirectObject];
                return;
            }
            NSString *token = [NSString stringWithFormat:@"test-%i",track];
            [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithString:token] forKeyword:keyDirectObject];
            return;
        }
        if (specifier.descriptorType != typeObjectSpecifier ||
            [record descriptorForKeyword:'seld'].typeCodeValue != 'pPlS') {
            errors++;
            [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithInt32:errAEParamMissed]
               forKeyword:keyErrorNumber];
            return;
        }
        if (scenario == 'e' || (scenario == 'r' && reads == 1)) {
            [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithInt32:errAEEventFailed]
               forKeyword:keyErrorNumber];
            return;
        }
        // Advance silently while the application rechecks the paused state
        // after looking up the previously owned item.
        if (scenario == 'x' && trackReads == 3 && !playing && !stopped) track++;
        OSType state = stopped ? 'kPSS' : playing ? 'kPSP' : 'kPSp';
        [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithEnumCode:state]
               forKeyword:keyDirectObject];
        return;
    }
    BOOL start = event.eventID == 'Play';
    if (start) resumes++; else pauses++;
    if ((!start && scenario == 'i') || (start && scenario == 'j')) return;
    unsigned int expected = generation;
    void (^apply)(void) = ^{
        if (expected == self->generation) {
            // Change the item silently while the pause reply is outstanding.
            if (!start && self->scenario == 'b') self->track++;
            self->playing = start;
            [self announce];
        }
    };
    if (scenario == 'd') dispatch_after(dispatch_time(DISPATCH_TIME_NOW,80*NSEC_PER_MSEC),
                                         dispatch_get_main_queue(),apply);
    else apply();
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    second = [[NSBundle mainBundle].bundleIdentifier isEqualToString:@"test.lighttts.ensemble"];
    if (!second && ![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"test.lighttts.solo"]) exit(11);
    NSAppleEventManager *manager = [NSAppleEventManager sharedAppleEventManager];
    for (NSNumber *operation in @[@((UInt32)'getd'),@((UInt32)'Paus'),@((UInt32)'Play')]) {
        [manager setEventHandler:self andSelector:@selector(handle:reply:)
            forEventClass:operation.unsignedIntValue == 'getd' ? 'core' : (second ? 'spfy' : 'hook')
            andEventID:operation.unsignedIntValue];
    }
#ifndef LOCAL_SENDER
    [self reply];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        unsigned char c;
        while (read(STDIN_FILENO,&c,1) == 1) {
            unsigned char cmd = c;
            dispatch_async(dispatch_get_main_queue(), ^{ [self control:cmd]; });
        }
        exit(0);
    });
#endif
}
@end
#ifdef LOCAL_SENDER
static Player *local;
void prepareLocalPlayer(void) {
    local = [Player new];
    [local applicationDidFinishLaunching:[NSNotification notificationWithName:NSApplicationDidFinishLaunchingNotification object:NSApp]];
}
NSAppleEventDescriptor *decodeLocalEvent(NSAppleEventDescriptor *event) {
    BOOL second = [[NSBundle mainBundle].bundleIdentifier isEqualToString:@"test.lighttts.ensemble"];
    if (event.eventID == 'getd') {
        if (event.eventClass != 'core') return nil;
    } else if ((event.eventID != 'Play' && event.eventID != 'Paus') ||
               event.eventClass != (second ? 'spfy' : 'hook')) return nil;
    NSAppleEventDescriptor *reply = [NSAppleEventDescriptor appleEventWithEventClass:'aevt'
        eventID:'ansr' targetDescriptor:nil returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    dispatch_sync(dispatch_get_main_queue(), ^{ [local handle:event reply:reply]; });
    return reply;
}
void commandLocalPlayer(unsigned char key, unsigned char *result) {
    dispatch_sync(dispatch_get_main_queue(), ^{
        [local control:key];
        [local snapshot:result];
    });
}
#else
int main(void) {
    @autoreleasepool {
        if (!getenv("GITHUB_ACTIONS") || !getenv("RUNNER_ENVIRONMENT") ||
            strcmp(getenv("RUNNER_ENVIRONMENT"),"github-hosted")) return 12;
        __attribute__((objc_precise_lifetime)) Player *delegate = [Player new];
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        NSApp.delegate = delegate;
        [NSApp run];
        (void)delegate;
    }
}
#endif
