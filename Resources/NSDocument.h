/* All rights reserved */

#ifndef NSDocument_H_INCLUDE
#define NSDocument_H_INCLUDE

#import <AppKit/AppKit.h>

@interface NSDocument : NSObject
{
  IBOutlet id _window;
}

- (IBAction) printDocument: (id)sender;
- (IBAction) revertDocumentToSaved: (id)sender;
- (IBAction) runPageLayout: (id)sender;
- (IBAction) saveDocument: (id)sender;
- (IBAction) saveDocumentAs: (id)sender;
- (IBAction) saveDocumentTo: (id)sender;

@end

#endif // NSDocument_H_INCLUDE
