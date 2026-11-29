/* All rights reserved */

#ifndef NSWindowController_H_INCLUDE
#define NSWindowController_H_INCLUDE

#import <AppKit/AppKit.h>

@interface NSWindowController : NSResponder
{
  IBOutlet id document;
  IBOutlet id window;
}

- (IBAction) showWindow: (id)sender;

@end

#endif // NSWindowController_H_INCLUDE
