/* All rights reserved */

#ifndef NSComboBox_H_INCLUDE
#define NSComboBox_H_INCLUDE

#import <AppKit/AppKit.h>

@interface NSComboBox : NSTextField
{
  IBOutlet id dataSource;
}


@end

#endif // NSComboBox_H_INCLUDE
