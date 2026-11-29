/* All rights reserved */

#ifndef NSDocumentController_H_INCLUDE
#define NSDocumentController_H_INCLUDE

#import <AppKit/AppKit.h>

@interface NSDocumentController : NSObject
{
}

- (IBAction) clearRecentDocuments: (id)sender;
- (IBAction) newDocument: (id)sender;
- (IBAction) openDocument: (id)sender;
- (IBAction) saveAllDocuments: (id)sender;

@end

#endif // NSDocumentController_H_INCLUDE
