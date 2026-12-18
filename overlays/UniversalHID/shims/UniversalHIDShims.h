// Copyright (C) 2026 Lubos Dolezel
//
// The HID event types that UniversalHID's interface uses: the IOHIDEventRef pointer type of IOKit's HID headers (declared
// again here: the SDK's IOKit module does not include them), and the Objective-C class HIDEvent that IOHIDEventRef bridges to.
#import <Foundation/Foundation.h>

typedef struct CF_BRIDGED_TYPE(id) __IOHIDEvent *IOHIDEventRef;

NS_ASSUME_NONNULL_BEGIN

@interface HIDEvent : NSObject
@end

NS_ASSUME_NONNULL_END
