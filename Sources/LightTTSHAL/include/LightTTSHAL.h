#import <CoreAudio/CoreAudio.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// A single HAL subscription. Keep it for the subscription lifetime.
/// Already queued callbacks can finish after the observation is released.
__attribute__((objc_subclassing_restricted))
@interface LTHALObservation : NSObject
- (instancetype)init NS_UNAVAILABLE;
- (nullable instancetype)initWithObject:(AudioObjectID)object
                              property:(AudioObjectPropertyAddress)property
                                 queue:(dispatch_queue_t)queue
                               handler:(AudioObjectPropertyListenerBlock)handler
    NS_SWIFT_NAME(init(object:property:queue:handler:));
@end

NS_ASSUME_NONNULL_END
