#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>
// Bound to the private board supplied by the regression harness.
// One independent handle per item representation. Experiment only.
NSData* independent(NSString* name, NSInteger i, NSString* type){
    if([name isEqualToString:NSPasteboardNameGeneral]) abort();
    PasteboardRef board = NULL;
    if(PasteboardCreate((__bridge CFStringRef)name, &board) != noErr || !board) return nil;
    PasteboardSynchronize(board);
    PasteboardItemID item = NULL;
    CFDataRef data = NULL;
    if(PasteboardGetItemIdentifier(board,i+1,&item) == noErr && item != NULL) {
        if(PasteboardCopyItemFlavorData(board,item,(__bridge CFStringRef)type,&data)!=noErr) {
            CFRelease(board);
            return nil;
        }
    }
    CFRelease(board);
    return CFBridgingRelease(data);
}
