/* 
   Project: KEIRI-Input

   Author: Noboru Mizoguchi,,,

   Created: 2026-11-23 20:58:48 +0900 by noboru
   
   Application Controller
*/
 
#ifndef _PCAPPPROJ_APPCONTROLLER_H
#define _PCAPPPROJ_APPCONTROLLER_H

#import <AppKit/AppKit.h>
// Uncomment if your application is Renaissance-based
//#import <Renaissance/Renaissance.h>

@interface AppController : NSObject <NSTextFieldDelegate>
{
  IBOutlet NSTextField *amountField;
  IBOutlet NSTextField *dayField;
  IBOutlet NSTextField *targetBalanceField;
  IBOutlet NSTextField *balanceGapField;
  IBOutlet NSTextField *targetBalanceLabel;
  IBOutlet NSTextField *balanceGapLabel;
  IBOutlet NSTextField *overallBalanceField;
  IBOutlet NSTextField *selectedAccountBalanceField;
  IBOutlet NSButton *fixBalanceButton;
  IBOutlet NSControl *accountField;
  IBOutlet NSControl *shiwakeField;
  IBOutlet NSControl *summaryField;
  IBOutlet NSButton *addButton;
  IBOutlet NSButton *updateButton;
  IBOutlet NSTableView *accountList;
  IBOutlet NSOutlineView *transactionTable;

  NSMutableArray *transactions;
  NSMutableArray *configuredAccountNames;
  NSMutableDictionary *editingTransaction;
  NSArray *accounts;
  NSMutableDictionary *accountTotals;
  NSMutableDictionary *accountIDs;
  NSMutableDictionary *accountTargets;
  NSMutableDictionary *accountGaps;
  NSString *selectedAccount;
  NSString *savedShiwakeName;
  NSNumberFormatter *numberFormatter;
  NSUInteger nextTransactionID;
  NSUInteger nextAccountID;
  BOOL transactionStorageReady;
  BOOL accountNameStorageReady;
  BOOL accountRenamingMode;
  BOOL accountMovingMode;

  NSWindow *shiwakeReportWindow;
  NSPopUpButton *reportShiwakeFilter;
  NSTextField *reportStartDateField;
  NSTextField *reportEndDateField;
  NSTableView *shiwakeReportTable;
  NSTextField *shiwakeReportTotalField;
  NSArray *shiwakeReportRows;
}

+ (void)  initialize;

- (id) init;
- (void) dealloc;

- (void) awakeFromNib;

- (void) applicationDidFinishLaunching: (NSNotification *)aNotif;
- (BOOL) applicationShouldTerminate: (id)sender;
- (void) applicationWillTerminate: (NSNotification *)aNotif;
- (BOOL) application: (NSApplication *)application
	    openFile: (NSString *)fileName;

- (void) showPrefPanel: (id)sender;
- (IBAction) addTransaction: (id)sender;
- (IBAction) updateTransaction: (id)sender;
- (IBAction) fixAccountBalance: (id)sender;
- (IBAction) showShiwakeReport: (id)sender;
- (IBAction) refreshShiwakeReport: (id)sender;
- (void) outlineViewSelectionDidChange: (NSNotification *)notification;
- (void) tableViewSelectionDidChange: (NSNotification *)notification;
- (void) controlTextDidChange: (NSNotification *)notification;
- (void) configureTable: (NSTableView *)table
            identifiers: (NSArray *)identifiers
                titles: (NSArray *)titles
                 widths: (NSArray *)widths;
- (void) configureTransactionTable;
- (void) configureAccountList;
- (void) fitAccountNameColumn;
- (NSString *) transactionStoragePath;
- (NSString *) accountNameStoragePath;
- (BOOL) loadConfiguredAccountNames;
- (BOOL) saveConfiguredAccountNames;
- (void) loadTransactions;
- (BOOL) saveTransactions;
- (NSArray *) visibleTransactions;
- (void) refreshAccountBalances;
- (void) refreshViews;
- (void) refreshBalanceFields;
- (void) updateActionButtonTitle;
- (void) beginAccountRenaming;
- (void) endAccountRenaming;
- (void) beginAccountMoving;
- (void) endAccountMoving;
- (void) renameSelectedAccount;
- (void) showInputError: (NSString *)message;
- (NSMutableDictionary *) transactionAtVisibleRow: (NSInteger)row;
- (NSString *) currentDayString;
- (void) clearEntryFields;
- (NSDecimalNumber *) decimalNumberFromString: (NSString *)string;
- (NSDecimalNumber *) amount: (NSDecimalNumber *)amount
                 forShiwake: (NSString *)shiwake
                     summary: (NSString *)summary;
- (BOOL) isIncomeShiwake: (NSString *)shiwake;
- (void) configureShiwakeReportWindow;
- (void) refreshShiwakeReportFilters;
- (void) addReportLabel: (NSString *)title
                  frame: (NSRect)frame
              toContent: (NSView *)contentView;
- (BOOL) isValidDayString: (NSString *)string;
- (NSString *) firstDayOfCurrentMonth;
- (NSArray *) defaultAccountNames;
- (NSArray *) builtInAccountNames;
- (NSArray *) defaultShiwakeNames;
- (NSString *) selectedShiwakeName;
- (void) setShiwakeNames: (NSArray *)names;
- (void) setSelectedShiwakeName: (NSString *)name;

@end

#endif
