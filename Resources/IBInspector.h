/* All rights reserved */

#ifndef IBInspector_H_INCLUDE
#define IBInspector_H_INCLUDE

#import <AppKit/AppKit.h>

@interface IBInspector : NSObject
{
  IBOutlet id okButton;
  IBOutlet id revertButton;
  IBOutlet id window;
}

- (IBAction) ok: (id)sender;
- (IBAction) revert: (id)sender;
- (IBAction) touch: (id)sender;

@end

#endif // IBInspector_H_INCLUDE
