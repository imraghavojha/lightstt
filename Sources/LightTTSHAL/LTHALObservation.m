#import "LightTTSHAL.h"

@implementation LTHALObservation {
    AudioObjectID _object;
    AudioObjectPropertyAddress _property;
    dispatch_queue_t _queue;
    AudioObjectPropertyListenerBlock _listener;
}

- (nullable instancetype)initWithObject:(AudioObjectID)object
                              property:(AudioObjectPropertyAddress)property
                                 queue:(dispatch_queue_t)queue
                               handler:(AudioObjectPropertyListenerBlock)handler {
    if ((self = [super init])) {
        _object = object;
        _property = property;
        _queue = queue;
        // HAL keys removal by block identity. Crossing the Swift bridge
        // twice can produce distinct blocks even from a stored closure.
        AudioObjectPropertyListenerBlock listener = [handler copy];
        if (AudioObjectAddPropertyListenerBlock(object, &_property, queue, listener) != noErr) {
            return nil;
        }
        _listener = listener;
    }
    return self;
}

- (void)dealloc {
    if (_listener) {
        AudioObjectRemovePropertyListenerBlock(_object, &_property, _queue, _listener);
    }
}

@end
