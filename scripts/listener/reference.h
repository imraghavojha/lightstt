#import <CoreAudio/CoreAudio.h>
#import "LightTTSHAL.h"
#include <stdint.h>
void current_totals(uint64_t *counts);
int pair_retained(AudioObjectID object, const AudioObjectPropertyAddress *address,
        dispatch_queue_t queue, AudioObjectPropertyListenerBlock block);
