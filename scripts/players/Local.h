#import <Foundation/Foundation.h>
void prepareLocalPlayer(void);
void commandLocalPlayer(unsigned char key, unsigned char *result);
NSAppleEventDescriptor *decodeLocalEvent(NSAppleEventDescriptor *event);
