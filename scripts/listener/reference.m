#import <Foundation/Foundation.h>
#import "reference.h"
#include <malloc/malloc.h>

void current_totals(uint64_t *counts) {
    malloc_statistics_t heap = {0};
    malloc_zone_statistics(NULL, &heap);
    counts[0] = heap.blocks_in_use;
    counts[1] = heap.size_in_use;
}
// Both native calls receive the exact same block.
int pair_retained(AudioObjectID object, const AudioObjectPropertyAddress *address,
        dispatch_queue_t queue, AudioObjectPropertyListenerBlock block) {
    AudioObjectPropertyListenerBlock copied = [block copy];
    OSStatus first = AudioObjectAddPropertyListenerBlock(object, address, queue, copied);
    if (first) return 1;
    return AudioObjectRemovePropertyListenerBlock(object, address, queue, copied) == noErr ? 0 : 2;
}
