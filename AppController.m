/* 
   Project: KEIRI-Input

   Author: Noboru Mizoguchi,,,

   Created: 2026-11-23 20:58:48 +0900 by noboru
   
   Application Controller
*/

#import "AppController.h"

@implementation AppController

+ (void) initialize
{
  NSMutableDictionary *defaults = [NSMutableDictionary dictionary];

  /*
   * Register your app's defaults here by adding objects to the
   * dictionary, eg
   *
   * [defaults setObject:anObject forKey:keyForThatObject];
   *
   */
  
  [[NSUserDefaults standardUserDefaults] registerDefaults: defaults];
  [[NSUserDefaults standardUserDefaults] synchronize];
}

- (id) init
{
  if ((self = [super init]))
    {
    }
  return self;
}

- (void) dealloc
{
  [transactions release];
  [configuredAccountNames release];
  [accounts release];
  [accountTotals release];
  [accountIDs release];
  [accountTargets release];
  [accountGaps release];
  [selectedAccount release];
  [savedShiwakeName release];
  [numberFormatter release];
  [shiwakeReportWindow release];
  [shiwakeReportRows release];
  [super dealloc];
}

- (void) awakeFromNib
{
  transactions = [[NSMutableArray alloc] init];
  accounts = [[NSArray alloc] init];
  accountTotals = [[NSMutableDictionary alloc] init];
  accountIDs = [[NSMutableDictionary alloc] init];
  accountTargets = [[NSMutableDictionary alloc] init];
  accountGaps = [[NSMutableDictionary alloc] init];
  numberFormatter = [[NSNumberFormatter alloc] init];
  nextTransactionID = 1;
  nextAccountID = 1;
  accountNameStorageReady = [self loadConfiguredAccountNames];
  [numberFormatter setNumberStyle: NSNumberFormatterDecimalStyle];
  [numberFormatter setMaximumFractionDigits: 2];

  if (amountField == nil || shiwakeField == nil ||
      summaryField == nil ||
      dayField == nil || targetBalanceField == nil || balanceGapField == nil ||
      addButton == nil || accountList == nil || transactionTable == nil)
    {
      NSLog(@"KEIRI Input: connect the amount, day, target-balance, balance-gap, Shiwake, summary, button, account-list, and transaction-table outlets in Gorm.");
      return;
    }

  [NSApp setDelegate: self];
  [[transactionTable window] setTitle: @"KEIRI Input"];
  [addButton setTitle: @"Add"];
  if (updateButton != nil)
    {
      [updateButton setTitle: @"Update"];
      [updateButton setTarget: self];
      [updateButton setAction: @selector(updateTransaction:)];
      [updateButton setEnabled: NO];
    }
  else
    NSLog(@"KEIRI Input: connect the Update button outlet in Gorm.");
  if (fixBalanceButton != nil)
    {
      [fixBalanceButton setTitle: @"Fix Balance"];
      [fixBalanceButton setTarget: self];
      [fixBalanceButton setAction: @selector(fixAccountBalance:)];
    }
  else
    NSLog(@"KEIRI Input: connect the Fix Balance button outlet in Gorm.");
  [balanceGapField setEditable: NO];
  [balanceGapField setSelectable: YES];
  [overallBalanceField setEditable: NO];
  [overallBalanceField setSelectable: YES];
  [selectedAccountBalanceField setEditable: NO];
  [selectedAccountBalanceField setSelectable: YES];
  [dayField setDelegate: self];
  if ([summaryField isKindOfClass: [NSTextField class]])
    [(NSTextField *)summaryField setDelegate: self];
  [targetBalanceField setDelegate: self];
  if (targetBalanceLabel != nil)
    [targetBalanceLabel setStringValue: @"Real balance:"];
  if (balanceGapLabel != nil)
    [balanceGapLabel setStringValue: @"Gap:"];
  [self setSelectedShiwakeName: @"Unfind amount"];
  if ([[dayField stringValue] length] == 0)
    [dayField setStringValue: [self currentDayString]];
  [self loadTransactions];
  [self configureTransactionTable];
  [self configureAccountList];
  [self refreshViews];
}

- (NSString *) transactionStoragePath
{
  NSString *directory = [NSHomeDirectory()
                          stringByAppendingPathComponent:
                            @"GNUstep/Library/ApplicationSupport/KEIRI-Input"];
  return [directory stringByAppendingPathComponent: @"transactions.plist"];
}

- (NSString *) accountNameStoragePath
{
  NSString *directory = [NSHomeDirectory()
                          stringByAppendingPathComponent:
                            @"GNUstep/Library/ApplicationSupport/KEIRI-Input"];
  return [directory stringByAppendingPathComponent: @"account-names.plist"];
}

- (BOOL) loadConfiguredAccountNames
{
  configuredAccountNames =
    [[NSMutableArray alloc] initWithArray: [self builtInAccountNames]];
  NSString *path = [self accountNameStoragePath];
  if (![[NSFileManager defaultManager] fileExistsAtPath: path])
    return YES;

  NSArray *savedNames = [NSArray arrayWithContentsOfFile: path];
  if (savedNames == nil ||
      [savedNames count] != [configuredAccountNames count])
    goto invalidAccountNames;

  NSMutableSet *uniqueNames = [NSMutableSet set];
  NSEnumerator *enumerator = [savedNames objectEnumerator];
  id name;
  while ((name = [enumerator nextObject]) != nil)
    {
      if (![name isKindOfClass: [NSString class]] ||
          [[name stringByTrimmingCharactersInSet:
             [NSCharacterSet whitespaceAndNewlineCharacterSet]] length] == 0 ||
          [uniqueNames containsObject: name])
        goto invalidAccountNames;
      [uniqueNames addObject: name];
    }

  [configuredAccountNames setArray: savedNames];
  return YES;

invalidAccountNames:
  NSLog(@"KEIRI Input: invalid account names in %@", path);
  NSRunAlertPanel(@"Could not load account names",
                  @"The saved account names could not be read:\n%@\n\nAccount renaming is disabled until this file is fixed.",
                  @"OK", nil, nil, path);
  return NO;
}

- (BOOL) saveConfiguredAccountNames
{
  if (!accountNameStorageReady)
    {
      NSRunAlertPanel(@"Account name not saved",
                      @"The saved account names could not be loaded, so account names will not be changed:\n%@",
                      @"OK", nil, nil, [self accountNameStoragePath]);
      return NO;
    }

  NSString *path = [self accountNameStoragePath];
  NSString *directory = [path stringByDeletingLastPathComponent];
  NSError *error = nil;
  if (![[NSFileManager defaultManager]
         createDirectoryAtPath: directory
   withIntermediateDirectories: YES
                    attributes: nil
                         error: &error])
    {
      NSLog(@"KEIRI Input: could not create account-name directory %@: %@",
            directory, error);
      NSRunAlertPanel(@"Could not save account names",
                      @"Could not create the account-name folder:\n%@",
                      @"OK", nil, nil, directory);
      return NO;
    }

  if (![configuredAccountNames writeToFile: path atomically: YES])
    {
      NSLog(@"KEIRI Input: could not write account names to %@", path);
      NSRunAlertPanel(@"Could not save account names",
                      @"The account names could not be written:\n%@",
                      @"OK", nil, nil, path);
      return NO;
    }
  return YES;
}

- (void) loadTransactions
{
  NSString *path = [self transactionStoragePath];
  NSFileManager *fileManager = [NSFileManager defaultManager];
  if (![fileManager fileExistsAtPath: path])
    {
      transactionStorageReady = YES;
      return;
    }

  NSArray *savedTransactions = [NSArray arrayWithContentsOfFile: path];
  if (savedTransactions == nil)
    {
      NSLog(@"KEIRI Input: could not read transactions from %@", path);
      NSRunAlertPanel(@"Could not load transactions",
                      @"The saved transaction file could not be read:\n%@\n\nIt will not be overwritten.",
                      @"OK", nil, nil, path);
      return;
    }

  NSMutableArray *loadedTransactions = [NSMutableArray array];
  NSMutableSet *loadedIDs = [NSMutableSet set];
  NSUInteger maxTransactionID = 0;
  NSEnumerator *enumerator = [savedTransactions objectEnumerator];
  id savedTransaction;
  while ((savedTransaction = [enumerator nextObject]) != nil)
    {
      if (![savedTransaction isKindOfClass: [NSDictionary class]])
        goto invalidTransactionFile;

      NSDictionary *record = savedTransaction;
      id transactionID = [record objectForKey: @"id"];
      id day = [record objectForKey: @"day"];
      id account = [record objectForKey: @"account"];
      id shiwake = [record objectForKey: @"shiwake"];
      id summary = [record objectForKey: @"summary"];
      id amountString = [record objectForKey: @"value"];
      if (![transactionID isKindOfClass: [NSNumber class]] ||
          [transactionID longLongValue] <= 0 ||
          ![day isKindOfClass: [NSString class]] ||
          ![self isValidDayString: day] ||
          ![account isKindOfClass: [NSString class]] ||
          [account length] == 0 ||
          ![shiwake isKindOfClass: [NSString class]] ||
          ![summary isKindOfClass: [NSString class]] ||
          ![amountString isKindOfClass: [NSString class]] ||
          [loadedIDs containsObject: transactionID])
        goto invalidTransactionFile;

      NSDecimalNumber *amount =
        [NSDecimalNumber decimalNumberWithString: amountString
                                           locale: [NSLocale
                                             localeWithLocaleIdentifier:
                                               @"en_US_POSIX"]];
      if ([amount isEqualToNumber: [NSDecimalNumber notANumber]])
        goto invalidTransactionFile;

      NSMutableDictionary *transaction =
        [NSMutableDictionary dictionaryWithObjectsAndKeys:
          transactionID, @"id",
          day, @"day",
          account, @"account",
          shiwake, @"shiwake",
          summary, @"summary",
          amount, @"value", nil];
      [loadedTransactions addObject: transaction];
      [loadedIDs addObject: transactionID];
      if ([transactionID unsignedIntegerValue] > maxTransactionID)
        maxTransactionID = [transactionID unsignedIntegerValue];
    }

  [transactions addObjectsFromArray: loadedTransactions];
  nextTransactionID = maxTransactionID + 1;
  transactionStorageReady = YES;
  return;

invalidTransactionFile:
  NSLog(@"KEIRI Input: invalid transaction data in %@", path);
  NSRunAlertPanel(@"Could not load transactions",
                  @"The saved transaction file contains invalid data:\n%@\n\nIt will not be overwritten.",
                  @"OK", nil, nil, path);
}

- (BOOL) saveTransactions
{
  NSString *path = [self transactionStoragePath];
  if (!transactionStorageReady)
    {
      NSRunAlertPanel(@"Transactions not saved",
                      @"The saved transaction file could not be loaded, so new changes will not be saved:\n%@",
                      @"OK", nil, nil, path);
      return NO;
    }

  NSString *directory = [path stringByDeletingLastPathComponent];
  NSError *error = nil;
  if (![[NSFileManager defaultManager]
         createDirectoryAtPath: directory
   withIntermediateDirectories: YES
                    attributes: nil
                         error: &error])
    {
      NSLog(@"KEIRI Input: could not create transaction directory %@: %@",
            directory, error);
      NSRunAlertPanel(@"Could not save transactions",
                      @"Could not create the transaction folder:\n%@",
                      @"OK", nil, nil, directory);
      return NO;
    }

  NSMutableArray *savedTransactions = [NSMutableArray array];
  NSEnumerator *enumerator = [transactions objectEnumerator];
  NSDictionary *transaction;
  while ((transaction = [enumerator nextObject]) != nil)
    {
      NSDictionary *record = [NSDictionary dictionaryWithObjectsAndKeys:
        [transaction objectForKey: @"id"], @"id",
        [transaction objectForKey: @"day"], @"day",
        [transaction objectForKey: @"account"], @"account",
        [transaction objectForKey: @"shiwake"], @"shiwake",
        [transaction objectForKey: @"summary"], @"summary",
        [[transaction objectForKey: @"value"] stringValue], @"value", nil];
      [savedTransactions addObject: record];
    }

  if (![savedTransactions writeToFile: path atomically: YES])
    {
      NSLog(@"KEIRI Input: could not write transactions to %@", path);
      NSRunAlertPanel(@"Could not save transactions",
                      @"The transaction file could not be written:\n%@",
                      @"OK", nil, nil, path);
      return NO;
    }
  return YES;
}

- (void) configureTable: (NSTableView *)table
             identifiers: (NSArray *)identifiers
                 titles: (NSArray *)titles
                  widths: (NSArray *)widths
{
  while ([[table tableColumns] count] > 0)
    [table removeTableColumn: [[table tableColumns] objectAtIndex: 0]];

  NSUInteger index;
  for (index = 0; index < [identifiers count]; index++)
    {
      NSTableColumn *column = [[NSTableColumn alloc]
                                initWithIdentifier: [identifiers objectAtIndex: index]];
      [[column headerCell] setStringValue: [titles objectAtIndex: index]];
      [[column headerCell] setAlignment: NSCenterTextAlignment];
      [column setWidth: [[widths objectAtIndex: index] doubleValue]];
      NSString *identifier = [identifiers objectAtIndex: index];
      if ([identifier isEqual: @"id"] ||
          [identifier isEqual: @"accountID"] ||
          [identifier isEqual: @"value"] ||
          [identifier isEqual: @"balance"] ||
          [identifier isEqual: @"gap"])
        {
          [[column dataCell] setAlignment: NSRightTextAlignment];
        }
      [table addTableColumn: column];
      [column release];
    }

  [table setDataSource: self];
  [table setDelegate: self];
}

- (void) configureTransactionTable
{
  [self configureTable: transactionTable
          identifiers: [NSArray arrayWithObjects: @"id", @"day",
                       @"shiwake", @"summary", @"value", @"balance", nil]
              titles: [NSArray arrayWithObjects: @"ID", @"Day",
                       @"Shiwake", @"Summary", @"Value", @"Balance", nil]
               widths: [NSArray arrayWithObjects:
                        [NSNumber numberWithInt: 35],
                        [NSNumber numberWithInt: 90],
                        [NSNumber numberWithInt: 135],
                        [NSNumber numberWithInt: 145],
                        [NSNumber numberWithInt: 90],
                        [NSNumber numberWithInt: 110], nil]];
  [transactionTable setAllowsMultipleSelection: NO];
  NSScrollView *scrollView = [transactionTable enclosingScrollView];
  if (scrollView != nil)
    [scrollView setHasVerticalScroller: YES];
}

- (void) configureAccountList
{
  [self configureTable: accountList
          identifiers: [NSArray arrayWithObjects: @"accountID", @"account",
                       @"balance", @"gap", nil]
              titles: [NSArray arrayWithObjects: @"ID", @"Account",
                       @"Balance", @"Gap", nil]
               widths: [NSArray arrayWithObjects:
                        [NSNumber numberWithInt: 35],
                        [NSNumber numberWithInt: 85],
                        [NSNumber numberWithInt: 85],
                        [NSNumber numberWithInt: 65], nil]];
  [accountList setAllowsMultipleSelection: NO];
  NSScrollView *scrollView = [accountList enclosingScrollView];
  if (scrollView != nil)
    {
      [scrollView setHasVerticalScroller: YES];
      [scrollView setHasHorizontalScroller: YES];
    }
}

- (void) fitAccountNameColumn
{
  NSTableColumn *column = [accountList tableColumnWithIdentifier: @"account"];
  if (column == nil)
    return;

  NSFont *font = [[column dataCell] font];
  if (font == nil)
    font = [NSFont systemFontOfSize: [NSFont systemFontSize]];
  NSDictionary *attributes =
    [NSDictionary dictionaryWithObject: font forKey: NSFontAttributeName];
  CGFloat width = 85.0;
  NSEnumerator *enumerator = [accounts objectEnumerator];
  NSString *account;
  while ((account = [enumerator nextObject]) != nil)
    {
      CGFloat accountWidth = [account sizeWithAttributes: attributes].width + 16.0;
      if (accountWidth > width)
        width = accountWidth;
    }
  [column setWidth: width];
}

- (NSArray *) defaultAccountNames
{
  return configuredAccountNames;
}

- (NSArray *) builtInAccountNames
{
  return [NSArray arrayWithObjects:
           @"Saifu", @"Kinko", @"Genkin", @"Bank1", @"Bank2", @"Bank3",
           @"Bank4", @"Bank5", @"Bank6", @"Point1", @"Point2",
           @"Securities1", @"Securities2", nil];
}

- (NSArray *) defaultShiwakeNames
{
  return [NSArray arrayWithObjects:
           @"Unfind amount",
           @"Syokuhi", @"Syoumouhinhi", @"Yachin", @"Tesuryou",
           @"Tsusinhi", @"Zappi",
           @"Suidoukounetsuhi", @"Gasorindai", @"Denwadai", @"Fumeikin",
           @"Kouseihi", @"Syunyu1", @"Syunyu2", @"Zassyunyu",
           @"Toushisoneki", nil];
}

- (NSString *) selectedShiwakeName
{
  if ([shiwakeField isKindOfClass: [NSPopUpButton class]])
    return [(NSPopUpButton *)shiwakeField titleOfSelectedItem];
  return [shiwakeField stringValue];
}

- (void) setSelectedShiwakeName: (NSString *)name
{
  if ([shiwakeField isKindOfClass: [NSPopUpButton class]])
    {
      NSPopUpButton *popup = (NSPopUpButton *)shiwakeField;
      if ([popup itemWithTitle: name] == nil)
        [popup addItemWithTitle: name];
      [popup selectItemWithTitle: name];
    }
  else
    [shiwakeField setStringValue: name];
}

- (void) setShiwakeNames: (NSArray *)names
{
  NSString *selectedName = [self selectedShiwakeName];
  if ([shiwakeField isKindOfClass: [NSComboBox class]])
    {
      NSComboBox *comboBox = (NSComboBox *)shiwakeField;
      [comboBox removeAllItems];
      [comboBox addItemsWithObjectValues: names];
      if ([selectedName length] > 0)
        [comboBox setStringValue: selectedName];
    }
  else if ([shiwakeField isKindOfClass: [NSPopUpButton class]])
    {
      NSPopUpButton *popup = (NSPopUpButton *)shiwakeField;
      [popup removeAllItems];
      [popup addItemsWithTitles: names];
      if ([selectedName length] > 0 &&
          [popup itemWithTitle: selectedName] != nil)
        [popup selectItemWithTitle: selectedName];
    }
}

- (void) refreshAccountBalances
{
  [accountTotals removeAllObjects];
  NSMutableDictionary *runningBalances = [NSMutableDictionary dictionary];
  NSDecimalNumber *zero = [NSDecimalNumber zero];

  NSArray *defaultAccountNames = [self defaultAccountNames];
  NSEnumerator *defaultEnumerator = [defaultAccountNames objectEnumerator];
  NSString *defaultAccount;
  while ((defaultAccount = [defaultEnumerator nextObject]) != nil)
    {
      [accountTotals setObject: zero forKey: defaultAccount];
      if ([accountIDs objectForKey: defaultAccount] == nil)
        [accountIDs setObject:
          [NSNumber numberWithUnsignedInteger: nextAccountID++]
                       forKey: defaultAccount];
    }

  NSEnumerator *enumerator = [transactions objectEnumerator];
  NSMutableDictionary *transaction;
  while ((transaction = [enumerator nextObject]) != nil)
    {
      NSString *account = [transaction objectForKey: @"account"];
      NSDecimalNumber *value = [transaction objectForKey: @"value"];
      NSDecimalNumber *total = [accountTotals objectForKey: account];
      NSDecimalNumber *balance = [runningBalances objectForKey: account];
      if ([accountIDs objectForKey: account] == nil)
        [accountIDs setObject: [NSNumber numberWithUnsignedInteger: nextAccountID++]
                       forKey: account];
      if (total == nil)
        total = zero;
      if (balance == nil)
        balance = zero;

      total = [total decimalNumberByAdding: value];
      balance = [balance decimalNumberByAdding: value];
      [accountTotals setObject: total forKey: account];
      [runningBalances setObject: balance forKey: account];
      [transaction setObject: balance forKey: @"balance"];
    }

  NSMutableArray *allAccounts = [NSMutableArray arrayWithArray: defaultAccountNames];
  NSMutableArray *customAccounts = [NSMutableArray array];
  enumerator = [[accountTotals allKeys] objectEnumerator];
  NSString *account;
  while ((account = [enumerator nextObject]) != nil)
    if (![allAccounts containsObject: account])
      [customAccounts addObject: account];
  [customAccounts sortUsingSelector:
    @selector(localizedCaseInsensitiveCompare:)];
  [allAccounts addObjectsFromArray: customAccounts];
  [accounts release];
  accounts = [allAccounts copy];

  enumerator = [accounts objectEnumerator];
  NSDecimalNumber *overallBalance = zero;
  while ((account = [enumerator nextObject]) != nil)
    {
      overallBalance = [overallBalance decimalNumberByAdding:
                         [accountTotals objectForKey: account]];
      NSDecimalNumber *target = [accountTargets objectForKey: account];
      if (target == nil)
        {
          target = [accountTotals objectForKey: account];
          [accountTargets setObject: target forKey: account];
        }
      NSDecimalNumber *gap = [target decimalNumberBySubtracting:
                                [accountTotals objectForKey: account]];
      [accountGaps setObject: gap forKey: account];
    }
  if (overallBalanceField != nil)
    [overallBalanceField setStringValue:
      [numberFormatter stringFromNumber: overallBalance]];
}

- (void) refreshViews
{
  [self refreshAccountBalances];

  if ([shiwakeField isKindOfClass: [NSComboBox class]] ||
      [shiwakeField isKindOfClass: [NSPopUpButton class]])
    {
      if (accountRenamingMode)
        {
          [self setShiwakeNames: accounts];
        }
      else if (accountMovingMode)
        {
          [self setShiwakeNames: accounts];
        }
      else
        {
              NSMutableArray *shiwakeNames = [NSMutableArray arrayWithArray:
                                               [self defaultShiwakeNames]];
              NSMutableArray *customShiwakeNames = [NSMutableArray array];
              NSEnumerator *enumerator = [transactions objectEnumerator];
              NSDictionary *transaction;
              while ((transaction = [enumerator nextObject]) != nil)
                {
                  NSString *name = [transaction objectForKey: @"shiwake"];
                  if ([name length] > 0 &&
                      ![shiwakeNames containsObject: name] &&
                      ![customShiwakeNames containsObject: name])
                    [customShiwakeNames addObject: name];
                }
              [customShiwakeNames sortUsingSelector:
                @selector(localizedCaseInsensitiveCompare:)];
              [shiwakeNames addObjectsFromArray: customShiwakeNames];
              [self setShiwakeNames: shiwakeNames];
        }
    }

  [self fitAccountNameColumn];
  [accountList reloadData];
  if (selectedAccount != nil)
    {
      NSUInteger selectedRow = [accounts indexOfObject: selectedAccount];
      if (selectedRow != NSNotFound)
        [accountList selectRowIndexes: [NSIndexSet indexSetWithIndex: selectedRow]
                 byExtendingSelection: NO];
    }
  [self refreshBalanceFields];
  [transactionTable reloadData];
}

- (void) refreshBalanceFields
{
  if (selectedAccount == nil)
    {
      [targetBalanceField setStringValue: @""];
      [balanceGapField setStringValue: @""];
      [selectedAccountBalanceField setStringValue: @""];
      [fixBalanceButton setEnabled: NO];
      [self updateActionButtonTitle];
      return;
    }

  [fixBalanceButton setEnabled: YES];
  if (accountRenamingMode)
    [fixBalanceButton setEnabled: NO];
  NSDecimalNumber *total = [accountTotals objectForKey: selectedAccount];
  if (total == nil)
    total = [NSDecimalNumber zero];
  [selectedAccountBalanceField setStringValue:
    [numberFormatter stringFromNumber: total]];
  NSDecimalNumber *target = [accountTargets objectForKey: selectedAccount];
  NSDecimalNumber *gap = [accountGaps objectForKey: selectedAccount];
  if (target != nil)
    [targetBalanceField setStringValue: [target stringValue]];
  if (gap != nil)
    [balanceGapField setStringValue: [numberFormatter stringFromNumber: gap]];
  else if (total != nil)
    [balanceGapField setStringValue: @"0"];

  [self updateActionButtonTitle];
}

- (NSArray *) visibleTransactions
{
  NSMutableArray *visible = [NSMutableArray array];
  NSEnumerator *enumerator = [transactions objectEnumerator];
  NSDictionary *transaction;
  while ((transaction = [enumerator nextObject]) != nil)
    if ([[transaction objectForKey: @"account"] isEqual: selectedAccount])
      [visible addObject: transaction];
  return visible;
}

- (void) updateActionButtonTitle
{
  [addButton setTitle: @"Add"];
  if (addButton != nil)
    [addButton setEnabled: !accountRenamingMode];
  if (updateButton != nil)
    {
      NSString *dayCommand = [[dayField stringValue]
                               stringByTrimmingCharactersInSet:
                                 [NSCharacterSet whitespaceAndNewlineCharacterSet]];
      NSString *summaryCommand = [[summaryField stringValue]
                                   stringByTrimmingCharactersInSet:
                                     [NSCharacterSet whitespaceAndNewlineCharacterSet]];
      BOOL startRenameCommand =
        [dayCommand caseInsensitiveCompare: @"account"] == NSOrderedSame;
      BOOL startMoveCommand =
        [summaryCommand caseInsensitiveCompare: @"move"] == NSOrderedSame;
      [updateButton setEnabled: accountRenamingMode ||
                                (!accountMovingMode &&
                                 (editingTransaction != nil ||
                                  selectedAccount != nil ||
                                  startRenameCommand ||
                                  startMoveCommand))];
    }
}

- (void) beginAccountRenaming
{
  NSString *initialAccount = selectedAccount;
  if ([initialAccount length] == 0 ||
      [accounts indexOfObject: initialAccount] == NSNotFound)
    initialAccount = [accounts count] > 0 ? [accounts objectAtIndex: 0] : nil;
  if (initialAccount == nil)
    {
      [self showInputError: @"No accounts are available to rename."];
      return;
    }

  accountRenamingMode = YES;
  [savedShiwakeName release];
  savedShiwakeName = [[self selectedShiwakeName] copy];
  editingTransaction = nil;
  [transactionTable deselectAll: self];
  [transactionTable setEnabled: NO];
  [addButton setEnabled: NO];
  if (fixBalanceButton != nil)
    [fixBalanceButton setEnabled: NO];
  [amountField setStringValue: @""];
  [dayField setStringValue: [self currentDayString]];
  [summaryField setStringValue: @""];
  [self setShiwakeNames: accounts];
  [self setSelectedShiwakeName: initialAccount];
  [self updateActionButtonTitle];
}

- (void) endAccountRenaming
{
  accountRenamingMode = NO;
  editingTransaction = nil;
  [transactionTable setEnabled: YES];
  [self refreshViews];
  [amountField setStringValue: @""];
  [dayField setStringValue: [self currentDayString]];
  [summaryField setStringValue: @""];
  [self setSelectedShiwakeName:
    savedShiwakeName == nil ? @"Unfind amount" : savedShiwakeName];
  [savedShiwakeName release];
  savedShiwakeName = nil;
  [self updateActionButtonTitle];
}

- (void) beginAccountMoving
{
  if ([accounts count] < 2)
    {
      [self showInputError: @"At least two accounts are required to move money."];
      return;
    }

  accountMovingMode = YES;
  [savedShiwakeName release];
  savedShiwakeName = [[self selectedShiwakeName] copy];
  editingTransaction = nil;
  [transactionTable deselectAll: self];
  [transactionTable setEnabled: NO];
  [amountField setStringValue: @""];
  [self setShiwakeNames: accounts];

  NSString *destination = [self selectedShiwakeName];
  if (![accounts containsObject: destination] ||
      [destination isEqualToString: selectedAccount])
    {
      NSEnumerator *enumerator = [accounts objectEnumerator];
      destination = nil;
      NSString *account;
      while ((account = [enumerator nextObject]) != nil)
        if (![account isEqualToString: selectedAccount])
          {
            destination = account;
            break;
          }
    }
  if (destination != nil)
    [self setSelectedShiwakeName: destination];
  [summaryField setStringValue: @"move"];
  [self updateActionButtonTitle];
}

- (void) endAccountMoving
{
  accountMovingMode = NO;
  editingTransaction = nil;
  [transactionTable setEnabled: YES];
  [self refreshViews];
  [amountField setStringValue: @""];
  [dayField setStringValue: [self currentDayString]];
  [summaryField setStringValue: @""];
  [self setSelectedShiwakeName:
    savedShiwakeName == nil ? @"Unfind amount" : savedShiwakeName];
  [savedShiwakeName release];
  savedShiwakeName = nil;
  [self updateActionButtonTitle];
}

- (void) renameSelectedAccount
{
  NSString *oldName = [[self selectedShiwakeName]
                        stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSString *newName = [[summaryField stringValue]
                        stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([oldName length] == 0 || [accounts indexOfObject: oldName] == NSNotFound)
    {
      [self showInputError: @"Select an existing account in the Shiwake list."];
      return;
    }
  if ([newName length] == 0)
    {
      [self showInputError: @"Enter the new account name in Summary."];
      return;
    }
  if ([oldName isEqualToString: newName])
    {
      [self showInputError: @"Enter a different account name in Summary."];
      return;
    }

  NSEnumerator *accountEnumerator = [accounts objectEnumerator];
  NSString *existingName;
  while ((existingName = [accountEnumerator nextObject]) != nil)
    if ([existingName caseInsensitiveCompare: newName] == NSOrderedSame)
      {
        [self showInputError: @"That account name is already in use."];
        return;
      }

  NSUInteger defaultIndex = [configuredAccountNames indexOfObject: oldName];
  NSArray *originalDefaultNames = [configuredAccountNames copy];
  if (defaultIndex != NSNotFound)
    {
      [configuredAccountNames replaceObjectAtIndex: defaultIndex
                                         withObject: newName];
      if (![self saveConfiguredAccountNames])
        {
          [configuredAccountNames setArray: originalDefaultNames];
          [originalDefaultNames release];
          return;
        }
    }

  NSMutableArray *renamedTransactions = [NSMutableArray array];
  NSEnumerator *transactionEnumerator = [transactions objectEnumerator];
  NSMutableDictionary *transaction;
  while ((transaction = [transactionEnumerator nextObject]) != nil)
    if ([[transaction objectForKey: @"account"] isEqualToString: oldName])
      {
        [renamedTransactions addObject: transaction];
        [transaction setObject: newName forKey: @"account"];
      }

  if (![self saveTransactions])
    {
      transactionEnumerator = [renamedTransactions objectEnumerator];
      while ((transaction = [transactionEnumerator nextObject]) != nil)
        [transaction setObject: oldName forKey: @"account"];
      if (defaultIndex != NSNotFound)
        {
          [configuredAccountNames setArray: originalDefaultNames];
          [self saveConfiguredAccountNames];
        }
      [originalDefaultNames release];
      return;
    }
  [originalDefaultNames release];

  NSNumber *accountID = [[accountIDs objectForKey: oldName] retain];
  [accountIDs removeObjectForKey: oldName];
  if (accountID != nil)
    {
      [accountIDs setObject: accountID forKey: newName];
      [accountID release];
    }

  id target = [[accountTargets objectForKey: oldName] retain];
  [accountTargets removeObjectForKey: oldName];
  if (target != nil)
    {
      [accountTargets setObject: target forKey: newName];
      [target release];
    }
  [accountGaps removeObjectForKey: oldName];

  [selectedAccount release];
  selectedAccount = [newName copy];
  [self refreshViews];
  [self setSelectedShiwakeName: newName];
  [summaryField setStringValue: @""];
  [self updateActionButtonTitle];
}

- (NSDecimalNumber *) decimalNumberFromString: (NSString *)string
{
  if ([string length] == 0)
    return nil;
  NSDecimalNumber *number = [NSDecimalNumber decimalNumberWithString: string
                                                               locale: [NSLocale currentLocale]];
  if ([number isEqualToNumber: [NSDecimalNumber notANumber]])
    return nil;
  return number;
}

- (BOOL) isIncomeShiwake: (NSString *)shiwake
{
  NSArray *incomeNames = [NSArray arrayWithObjects:
                           @"Syunyu1", @"Syunyu2", @"Zassyunyu",
                           @"Toushisoneki", nil];
  return [incomeNames containsObject: shiwake];
}

- (NSDecimalNumber *) amount: (NSDecimalNumber *)amount
                 forShiwake: (NSString *)shiwake
                     summary: (NSString *)summary
{
  if ([shiwake isEqual: @"Fumeikin"] && [summary isEqual: @"Chyousei"])
    return amount;

  NSArray *expenseNames = [NSArray arrayWithObjects:
                            @"Syokuhi", @"Syoumouhinhi", @"Yachin",
                            @"Tesuryou", @"Tsusinhi", @"Zappi",
                            @"Suidoukounetsuhi",
                            @"Gasorindai", @"Denwadai", @"Fumeikin",
                            @"Kouseihi", nil];
  if (![expenseNames containsObject: shiwake] ||
      [amount compare: [NSDecimalNumber zero]] != NSOrderedDescending)
    return amount;

  return [amount decimalNumberByMultiplyingBy:
            [NSDecimalNumber decimalNumberWithString: @"-1"]];
}

- (void) controlTextDidChange: (NSNotification *)notification
{
  if ([notification object] == dayField)
    {
      NSString *command = [[dayField stringValue]
                            stringByTrimmingCharactersInSet:
                              [NSCharacterSet whitespaceAndNewlineCharacterSet]];
      if ([command caseInsensitiveCompare: @"set"] == NSOrderedSame)
        {
          if (accountRenamingMode)
            [self endAccountRenaming];
          else if (accountMovingMode)
            [self endAccountMoving];
        }
      else
        [self updateActionButtonTitle];
      return;
    }

  if ([notification object] == summaryField)
    {
      [self updateActionButtonTitle];
      return;
    }

  if ([notification object] != targetBalanceField || selectedAccount == nil)
    return;

  NSDecimalNumber *target = [self decimalNumberFromString:
                               [targetBalanceField stringValue]];
  NSDecimalNumber *total = [accountTotals objectForKey: selectedAccount];
  if (target == nil)
    {
      [balanceGapField setStringValue: @"Invalid"];
      [accountGaps removeObjectForKey: selectedAccount];
      [accountList reloadData];
      [self updateActionButtonTitle];
      return;
    }

  if (total == nil)
    total = [NSDecimalNumber zero];
  [accountTargets setObject: target forKey: selectedAccount];
  NSDecimalNumber *gap = [target decimalNumberBySubtracting: total];
  [accountGaps setObject: gap forKey: selectedAccount];
  [balanceGapField setStringValue: [numberFormatter stringFromNumber: gap]];
  [accountList reloadData];
  [self updateActionButtonTitle];
}

- (void) showInputError: (NSString *)message
{
  NSRunAlertPanel(@"Invalid transaction", message, @"OK", nil, nil);
}

- (IBAction) fixAccountBalance: (id)sender
{
  if (selectedAccount == nil)
    {
      [self showInputError: @"Select an account before fixing its balance."];
      return;
    }

  NSDecimalNumber *target = [self decimalNumberFromString:
                               [targetBalanceField stringValue]];
  if (target == nil)
    {
      [self showInputError: @"Enter a valid real account balance."];
      return;
    }

  NSDecimalNumber *total = [accountTotals objectForKey: selectedAccount];
  if (total == nil)
    total = [NSDecimalNumber zero];
  NSDecimalNumber *gap = [target decimalNumberBySubtracting: total];
  [accountTargets setObject: target forKey: selectedAccount];
  [accountGaps setObject: gap forKey: selectedAccount];

  if ([gap isEqualToNumber: [NSDecimalNumber zero]])
    {
      [self refreshBalanceFields];
      [accountList reloadData];
      return;
    }

  NSMutableDictionary *adjustment = [NSMutableDictionary dictionary];
  [adjustment setObject: [NSNumber numberWithUnsignedInteger:
                               nextTransactionID++]
                 forKey: @"id"];
  [adjustment setObject: [self currentDayString] forKey: @"day"];
  [adjustment setObject: selectedAccount forKey: @"account"];
  [adjustment setObject: @"Fumeikin" forKey: @"shiwake"];
  [adjustment setObject: @"Chyousei" forKey: @"summary"];
  [adjustment setObject: gap forKey: @"value"];
  [transactions addObject: adjustment];

  [self saveTransactions];
  editingTransaction = nil;
  [self updateActionButtonTitle];
  [transactionTable deselectAll: self];
  [self refreshViews];
  [self clearEntryFields];
}

- (IBAction) addTransaction: (id)sender
{
  if (accountRenamingMode)
    return;

  if (accountMovingMode)
    {
      NSString *destination = [[self selectedShiwakeName]
                                stringByTrimmingCharactersInSet:
                                  [NSCharacterSet whitespaceAndNewlineCharacterSet]];
      NSString *day = [[dayField stringValue]
                        stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
      NSString *amountString = [[amountField stringValue]
                                 stringByTrimmingCharactersInSet:
                                   [NSCharacterSet whitespaceAndNewlineCharacterSet]];
      if ([day length] == 0)
        day = [self currentDayString];
      if (![self isValidDayString: day])
        {
          [self showInputError: @"Enter the date as YYYY-MM-DD."];
          return;
        }
      if ([selectedAccount length] == 0)
        {
          [self showInputError: @"Select the account to move money from."];
          return;
        }
      if ([destination length] == 0 ||
          ![accounts containsObject: destination])
        {
          [self showInputError: @"Select the account to move money to."];
          return;
        }
      if ([selectedAccount isEqualToString: destination])
        {
          [self showInputError: @"Choose a different destination account."];
          return;
        }
      if ([amountString length] == 0)
        {
          [self showInputError: @"Enter a transaction amount."];
          return;
        }

      NSDecimalNumber *amount = [self decimalNumberFromString: amountString];
      if (amount == nil ||
          [amount compare: [NSDecimalNumber zero]] != NSOrderedDescending)
        {
          [self showInputError: @"Enter a valid amount greater than zero."];
          return;
        }

      NSMutableDictionary *outgoing = [NSMutableDictionary dictionary];
      [outgoing setObject: [NSNumber numberWithUnsignedInteger:
                              nextTransactionID]
                   forKey: @"id"];
      [outgoing setObject: day forKey: @"day"];
      [outgoing setObject: selectedAccount forKey: @"account"];
      [outgoing setObject: destination forKey: @"shiwake"];
      [outgoing setObject: @"move" forKey: @"summary"];
      [outgoing setObject: [amount decimalNumberByMultiplyingBy:
                              [NSDecimalNumber decimalNumberWithString: @"-1"]]
                   forKey: @"value"];

      NSMutableDictionary *incoming = [NSMutableDictionary dictionary];
      [incoming setObject: [NSNumber numberWithUnsignedInteger:
                              nextTransactionID + 1]
                   forKey: @"id"];
      [incoming setObject: day forKey: @"day"];
      [incoming setObject: destination forKey: @"account"];
      [incoming setObject: selectedAccount forKey: @"shiwake"];
      [incoming setObject: @"move" forKey: @"summary"];
      [incoming setObject: amount forKey: @"value"];

      [transactions addObject: outgoing];
      [transactions addObject: incoming];
      if (![self saveTransactions])
        {
          [transactions removeObject: outgoing];
          [transactions removeObject: incoming];
          return;
        }

      nextTransactionID += 2;
      [self refreshViews];
      [transactionTable deselectAll: self];
      [amountField setStringValue: @""];
      [summaryField setStringValue: @"move"];
      [self updateActionButtonTitle];
      return;
    }

  NSString *account = selectedAccount;
  NSString *shiwake = [[self selectedShiwakeName]
                        stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSString *day = [[dayField stringValue]
                    stringByTrimmingCharactersInSet:
                      [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([day length] == 0)
    day = [self currentDayString];
  if (![self isValidDayString: day])
    {
      [self showInputError: @"Enter the date as YYYY-MM-DD."];
      return;
    }

  NSString *amountString = [[amountField stringValue]
                             stringByTrimmingCharactersInSet:
                               [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([account length] == 0)
    {
      [self showInputError: @"Enter or select an account."];
      return;
    }
  if ([amountString length] == 0)
    {
      [self showInputError: @"Enter a transaction amount."];
      return;
    }
  if ([shiwake length] == 0)
    {
      [self showInputError: @"Select or enter a Shiwake name."];
      return;
    }

  NSDecimalNumber *amount = [NSDecimalNumber decimalNumberWithString: amountString
                                                              locale: [NSLocale currentLocale]];
  if ([amount isEqualToNumber: [NSDecimalNumber notANumber]])
    {
      [self showInputError: @"Enter a valid transaction amount."];
      return;
    }
  amount = [self amount: amount
              forShiwake: shiwake
                  summary: [summaryField stringValue]];

  NSMutableDictionary *transaction = [NSMutableDictionary dictionary];
  [transaction setObject: [NSNumber numberWithUnsignedInteger: nextTransactionID++]
                  forKey: @"id"];
  [transaction setObject: day forKey: @"day"];
  [transaction setObject: account forKey: @"account"];
  [transaction setObject: shiwake forKey: @"shiwake"];
  [transaction setObject: [summaryField stringValue] forKey: @"summary"];
  [transaction setObject: amount forKey: @"value"];
  [transactions addObject: transaction];

  [self saveTransactions];
  editingTransaction = nil;
  [self updateActionButtonTitle];
  [self refreshViews];
  [transactionTable deselectAll: self];
  [self clearEntryFields];
}

- (IBAction) updateTransaction: (id)sender
{
  if (accountRenamingMode)
    {
      [self renameSelectedAccount];
      return;
    }

  NSString *dayCommand = [[dayField stringValue]
                           stringByTrimmingCharactersInSet:
                             [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([dayCommand caseInsensitiveCompare: @"account"] == NSOrderedSame)
    {
      [self beginAccountRenaming];
      return;
    }

  NSString *summaryCommand = [[summaryField stringValue]
                               stringByTrimmingCharactersInSet:
                                 [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([summaryCommand caseInsensitiveCompare: @"move"] == NSOrderedSame)
    {
      [self beginAccountMoving];
      return;
    }

  if (accountMovingMode)
    return;

  if (editingTransaction == nil)
    {
      [self beginAccountRenaming];
      return;
    }

  NSString *shiwake = [[self selectedShiwakeName]
                        stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSString *day = [[dayField stringValue]
                    stringByTrimmingCharactersInSet:
                      [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([day length] == 0)
    day = [self currentDayString];
  if (![self isValidDayString: day])
    {
      [self showInputError: @"Enter the date as YYYY-MM-DD."];
      return;
    }

  NSString *amountString = [[amountField stringValue]
                             stringByTrimmingCharactersInSet:
                               [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if ([amountString length] == 0)
    {
      [self showInputError: @"Enter a transaction amount."];
      return;
    }
  if ([shiwake length] == 0)
    {
      [self showInputError: @"Select or enter a Shiwake name."];
      return;
    }

  NSDecimalNumber *amount = [NSDecimalNumber decimalNumberWithString: amountString
                                                              locale: [NSLocale currentLocale]];
  if ([amount isEqualToNumber: [NSDecimalNumber notANumber]])
    {
      [self showInputError: @"Enter a valid transaction amount."];
      return;
    }
  amount = [self amount: amount
              forShiwake: shiwake
                  summary: [summaryField stringValue]];

  [editingTransaction setObject: day forKey: @"day"];
  [editingTransaction setObject: shiwake forKey: @"shiwake"];
  [editingTransaction setObject: [summaryField stringValue] forKey: @"summary"];
  [editingTransaction setObject: amount forKey: @"value"];
  [self saveTransactions];

  editingTransaction = nil;
  [self updateActionButtonTitle];
  [self refreshViews];
  [transactionTable deselectAll: self];
  [self clearEntryFields];
}

- (NSString *) currentDayString
{
  NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
  [dateFormatter setDateFormat: @"yyyy-MM-dd"];
  NSString *day = [dateFormatter stringFromDate: [NSDate date]];
  [dateFormatter release];
  return day;
}

- (NSString *) firstDayOfCurrentMonth
{
  NSString *today = [self currentDayString];
  if ([today length] != 10)
    return today;
  return [[today substringToIndex: 8] stringByAppendingString: @"01"];
}

- (BOOL) isValidDayString: (NSString *)string
{
  if ([string length] != 10)
    return NO;
  NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
  [dateFormatter setDateFormat: @"yyyy-MM-dd"];
  [dateFormatter setLenient: NO];
  NSDate *date = [dateFormatter dateFromString: string];
  BOOL valid = date != nil &&
    [[dateFormatter stringFromDate: date] isEqualToString: string];
  [dateFormatter release];
  return valid;
}

- (void) clearEntryFields
{
  [amountField setStringValue: @""];
  [dayField setStringValue: [self currentDayString]];
  [self setSelectedShiwakeName: @"Unfind amount"];
  [summaryField setStringValue: @""];
}

- (NSMutableDictionary *) transactionAtVisibleRow: (NSInteger)row
{
  if (row < 0)
    return nil;

  NSInteger visibleRow = 0;
  NSEnumerator *enumerator = [transactions objectEnumerator];
  NSMutableDictionary *transaction;
  while ((transaction = [enumerator nextObject]) != nil)
    if ([[transaction objectForKey: @"account"] isEqual: selectedAccount])
      {
        if (visibleRow == row)
          return transaction;
        visibleRow++;
      }
  return nil;
}

- (void) tableViewSelectionDidChange: (NSNotification *)notification
{
  if ([notification object] == accountList)
    {
      [self outlineViewSelectionDidChange: notification];
      return;
    }

  if ([notification object] != transactionTable)
    return;
  if (accountRenamingMode || accountMovingMode)
    return;

  NSInteger row = [transactionTable selectedRow];
  NSMutableDictionary *transaction = [self transactionAtVisibleRow: row];
  if (transaction == nil)
    {
      editingTransaction = nil;
      [self updateActionButtonTitle];
      return;
    }

  editingTransaction = transaction;
  [amountField setStringValue:
    [[transaction objectForKey: @"value"] stringValue]];
  [dayField setStringValue: [transaction objectForKey: @"day"]];
  [self setSelectedShiwakeName: [transaction objectForKey: @"shiwake"]];
  [summaryField setStringValue: [transaction objectForKey: @"summary"]];
  [self updateActionButtonTitle];
}

- (void) outlineViewSelectionDidChange: (NSNotification *)notification
{
  if ([notification object] == transactionTable)
    {
      [self tableViewSelectionDidChange: notification];
      return;
    }

  if ([notification object] != accountList)
    return;

  NSInteger row = [accountList selectedRow];
  if (row < 0)
    return;

  NSString *account = [accounts objectAtIndex: row];

  editingTransaction = nil;
  [selectedAccount release];
  selectedAccount = [account copy];
  if (accountRenamingMode)
    {
      [self setSelectedShiwakeName: account];
      [amountField setStringValue: @""];
      [summaryField setStringValue: @""];
      [self refreshBalanceFields];
      [transactionTable reloadData];
      return;
    }

  if (accountMovingMode)
    {
      NSString *destination = [self selectedShiwakeName];
      if (![accounts containsObject: destination] ||
          [destination isEqualToString: selectedAccount])
        {
          NSEnumerator *enumerator = [accounts objectEnumerator];
          destination = nil;
          NSString *candidate;
          while ((candidate = [enumerator nextObject]) != nil)
            if (![candidate isEqualToString: selectedAccount])
              {
                destination = candidate;
                break;
              }
        }
      if (destination != nil)
        [self setSelectedShiwakeName: destination];
      [amountField setStringValue: @""];
      [summaryField setStringValue: @"move"];
      [self refreshBalanceFields];
      [transactionTable reloadData];
      return;
    }

  NSDecimalNumber *total = [accountTotals objectForKey: selectedAccount];
  if (total == nil)
    total = [NSDecimalNumber zero];
  if ([accountTargets objectForKey: selectedAccount] == nil)
    [accountTargets setObject: total forKey: selectedAccount];
  NSDecimalNumber *target = [accountTargets objectForKey: selectedAccount];
  [accountGaps setObject: [target decimalNumberBySubtracting: total]
                  forKey: selectedAccount];
  [amountField setStringValue: @""];
  [dayField setStringValue: [self currentDayString]];
  [self setSelectedShiwakeName: @"Unfind amount"];
  [summaryField setStringValue: @""];
  [transactionTable deselectAll: self];
  [self refreshBalanceFields];
  [transactionTable reloadData];
}

- (void) outlineView: (NSOutlineView *)outlineView
     willDisplayCell: (id)cell
      forTableColumn: (NSTableColumn *)column
                item: (id)item
{
  if (outlineView != transactionTable ||
      ![[column identifier] isEqual: @"shiwake"])
    return;

  NSString *shiwake = [item objectForKey: @"shiwake"];
  CGFloat fontSize = [[cell font] pointSize];
  if (fontSize <= 0)
    fontSize = [NSFont systemFontSize];
  if ([self isIncomeShiwake: shiwake])
    [cell setFont: [NSFont boldSystemFontOfSize: fontSize]];
  else
    [cell setFont: [NSFont systemFontOfSize: fontSize]];
}

- (NSInteger) outlineView: (NSOutlineView *)outlineView
    numberOfChildrenOfItem: (id)item
{
  if (outlineView == transactionTable)
    return item == nil ? [[self visibleTransactions] count] : 0;
  return item == nil ? [accounts count] : 0;
}

- (id) outlineView: (NSOutlineView *)outlineView
              child: (NSInteger)index
             ofItem: (id)item
{
  if (outlineView == transactionTable)
    return [[self visibleTransactions] objectAtIndex: index];
  return [accounts objectAtIndex: index];
}

- (BOOL) outlineView: (NSOutlineView *)outlineView
   isItemExpandable: (id)item
{
  if (outlineView == transactionTable)
    return NO;
  return NO;
}

- (id) outlineView: (NSOutlineView *)outlineView
 objectValueForTableColumn: (NSTableColumn *)column
            byItem: (id)item
{
  if (outlineView == transactionTable)
    {
      NSDictionary *transaction = item;
      NSString *identifier = [column identifier];
      if ([identifier isEqual: @"value"] || [identifier isEqual: @"balance"])
        return [numberFormatter stringFromNumber:
                 [transaction objectForKey: identifier]];
      return [transaction objectForKey: identifier];
    }

  if ([[column identifier] isEqual: @"accountID"])
    return [accountIDs objectForKey: item];
  if ([[column identifier] isEqual: @"account"])
    return item;
  if ([[column identifier] isEqual: @"balance"])
    return [numberFormatter stringFromNumber: [accountTotals objectForKey: item]];
  if ([[column identifier] isEqual: @"gap"])
    return [numberFormatter stringFromNumber: [accountGaps objectForKey: item]];
  return nil;
}

- (NSInteger) numberOfRowsInTableView: (NSTableView *)tableView
{
  if (tableView == accountList)
    return [accounts count];
  if (tableView == shiwakeReportTable)
    return [shiwakeReportRows count];
  return 0;
}

- (id) tableView: (NSTableView *)tableView
 objectValueForTableColumn: (NSTableColumn *)column
             row: (NSInteger)row
{
  if (tableView == accountList)
    {
      NSString *account = [accounts objectAtIndex: row];
      NSString *identifier = [column identifier];
      if ([identifier isEqual: @"accountID"])
        return [accountIDs objectForKey: account];
      if ([identifier isEqual: @"account"])
        return account;
      if ([identifier isEqual: @"balance"])
        return [numberFormatter stringFromNumber:
                 [accountTotals objectForKey: account]];
      if ([identifier isEqual: @"gap"])
        return [numberFormatter stringFromNumber:
                 [accountGaps objectForKey: account]];
      return nil;
    }

  if (tableView == shiwakeReportTable)
    {
      NSDictionary *rowData = [shiwakeReportRows objectAtIndex: row];
      if ([[column identifier] isEqual: @"shiwake"])
        return [rowData objectForKey: @"shiwake"];
      if ([[column identifier] isEqual: @"total"])
        return [numberFormatter stringFromNumber:
                 [rowData objectForKey: @"total"]];
      return nil;
    }

  return nil;
}

- (void) addReportLabel: (NSString *)title
                  frame: (NSRect)frame
              toContent: (NSView *)contentView
{
  NSTextField *label = [[NSTextField alloc] initWithFrame: frame];
  [label setStringValue: title];
  [label setEditable: NO];
  [label setSelectable: NO];
  [label setBordered: NO];
  [label setDrawsBackground: NO];
  [contentView addSubview: label];
  [label release];
}

- (void) configureShiwakeReportWindow
{
  NSUInteger style = NSTitledWindowMask | NSClosableWindowMask |
    NSMiniaturizableWindowMask;
  shiwakeReportWindow = [[NSWindow alloc]
                          initWithContentRect: NSMakeRect(0, 0, 780, 520)
                                    styleMask: style
                                      backing: NSBackingStoreBuffered
                                        defer: NO];
  [shiwakeReportWindow setReleasedWhenClosed: NO];
  [shiwakeReportWindow setTitle: @"Shiwake totals"];
  NSView *contentView = [shiwakeReportWindow contentView];

  [self addReportLabel: @"Shiwake:" frame: NSMakeRect(20, 478, 65, 20)
             toContent: contentView];
  reportShiwakeFilter = [[NSPopUpButton alloc]
                          initWithFrame: NSMakeRect(85, 474, 210, 26)
                              pullsDown: NO];
  [contentView addSubview: reportShiwakeFilter];
  [reportShiwakeFilter release];

  [self addReportLabel: @"From:" frame: NSMakeRect(315, 478, 45, 20)
             toContent: contentView];
  reportStartDateField = [[NSTextField alloc]
                           initWithFrame: NSMakeRect(360, 474, 110, 24)];
  [reportStartDateField setStringValue: [self firstDayOfCurrentMonth]];
  [contentView addSubview: reportStartDateField];
  [reportStartDateField release];

  [self addReportLabel: @"To:" frame: NSMakeRect(485, 478, 30, 20)
             toContent: contentView];
  reportEndDateField = [[NSTextField alloc]
                         initWithFrame: NSMakeRect(515, 474, 110, 24)];
  [reportEndDateField setStringValue: [self currentDayString]];
  [contentView addSubview: reportEndDateField];
  [reportEndDateField release];

  NSButton *calculateButton = [[NSButton alloc]
                                initWithFrame: NSMakeRect(640, 472, 100, 28)];
  [calculateButton setTitle: @"Calculate"];
  [calculateButton setTarget: self];
  [calculateButton setAction: @selector(refreshShiwakeReport:)];
  [contentView addSubview: calculateButton];
  [calculateButton release];

  shiwakeReportTotalField = [[NSTextField alloc]
                              initWithFrame: NSMakeRect(20, 434, 740, 24)];
  [shiwakeReportTotalField setEditable: NO];
  [shiwakeReportTotalField setSelectable: YES];
  [shiwakeReportTotalField setBordered: NO];
  [shiwakeReportTotalField setDrawsBackground: NO];
  [contentView addSubview: shiwakeReportTotalField];
  [shiwakeReportTotalField release];

  NSScrollView *scrollView = [[NSScrollView alloc]
                               initWithFrame: NSMakeRect(20, 20, 740, 395)];
  [scrollView setHasVerticalScroller: YES];
  [scrollView setHasHorizontalScroller: YES];
  [scrollView setBorderType: NSBezelBorder];
  shiwakeReportTable = [[NSTableView alloc]
                         initWithFrame: NSMakeRect(0, 0, 740, 395)];
  NSArray *identifiers = [NSArray arrayWithObjects: @"shiwake", @"total", nil];
  NSArray *titles = [NSArray arrayWithObjects: @"Shiwake", @"Total", nil];
  NSArray *widths = [NSArray arrayWithObjects:
                      [NSNumber numberWithInt: 500],
                      [NSNumber numberWithInt: 220], nil];
  NSUInteger index;
  for (index = 0; index < [identifiers count]; index++)
    {
      NSTableColumn *column = [[NSTableColumn alloc]
                                initWithIdentifier: [identifiers objectAtIndex: index]];
      [[column headerCell] setStringValue: [titles objectAtIndex: index]];
      [column setWidth: [[widths objectAtIndex: index] doubleValue]];
      [shiwakeReportTable addTableColumn: column];
      [column release];
    }
  [shiwakeReportTable setDataSource: self];
  [shiwakeReportTable setDelegate: self];
  [scrollView setDocumentView: shiwakeReportTable];
  [contentView addSubview: scrollView];
  [shiwakeReportTable release];
  [scrollView release];

  shiwakeReportRows = [[NSArray alloc] init];
}

- (void) refreshShiwakeReportFilters
{
  NSString *selectedShiwake = [reportShiwakeFilter titleOfSelectedItem];

  [reportShiwakeFilter removeAllItems];
  [reportShiwakeFilter addItemWithTitle: @"All"];
  NSMutableArray *shiwakeNames = [NSMutableArray arrayWithArray:
                                   [self defaultShiwakeNames]];
  NSMutableArray *customShiwakeNames = [NSMutableArray array];
  NSEnumerator *enumerator = [transactions objectEnumerator];
  NSDictionary *transaction;
  while ((transaction = [enumerator nextObject]) != nil)
    {
      NSString *name = [transaction objectForKey: @"shiwake"];
      if ([name length] > 0 && ![shiwakeNames containsObject: name] &&
          ![customShiwakeNames containsObject: name])
        [customShiwakeNames addObject: name];
    }
  [customShiwakeNames sortUsingSelector:
    @selector(localizedCaseInsensitiveCompare:)];
  [shiwakeNames addObjectsFromArray: customShiwakeNames];
  enumerator = [shiwakeNames objectEnumerator];
  NSString *name;
  while ((name = [enumerator nextObject]) != nil)
    [reportShiwakeFilter addItemWithTitle: name];
  if (selectedShiwake != nil &&
      [reportShiwakeFilter itemWithTitle: selectedShiwake] != nil)
    [reportShiwakeFilter selectItemWithTitle: selectedShiwake];
  else
    [reportShiwakeFilter selectItemWithTitle: @"All"];
}

- (IBAction) showShiwakeReport: (id)sender
{
  if (shiwakeReportWindow == nil)
    [self configureShiwakeReportWindow];
  [self refreshShiwakeReportFilters];
  [self refreshShiwakeReport: sender];
  [shiwakeReportWindow makeKeyAndOrderFront: self];
}

- (IBAction) refreshShiwakeReport: (id)sender
{
  [self refreshShiwakeReportFilters];
  NSString *startDate = [[reportStartDateField stringValue]
                          stringByTrimmingCharactersInSet:
                            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  NSString *endDate = [[reportEndDateField stringValue]
                        stringByTrimmingCharactersInSet:
                          [NSCharacterSet whitespaceAndNewlineCharacterSet]];
  if (![self isValidDayString: startDate] ||
      ![self isValidDayString: endDate] ||
      [startDate compare: endDate] == NSOrderedDescending)
    {
      [self showInputError: @"Enter a valid date range using YYYY-MM-DD."];
      return;
    }

  NSString *shiwakeFilter = [reportShiwakeFilter titleOfSelectedItem];
  NSMutableDictionary *totals = [NSMutableDictionary dictionary];
  NSArray *knownShiwakeNames = [self defaultShiwakeNames];
  if ([shiwakeFilter isEqualToString: @"All"])
    {
      NSEnumerator *knownEnumerator = [knownShiwakeNames objectEnumerator];
      NSString *knownName;
      while ((knownName = [knownEnumerator nextObject]) != nil)
        [totals setObject: [NSDecimalNumber zero] forKey: knownName];
      knownEnumerator = [transactions objectEnumerator];
      NSDictionary *knownTransaction;
      while ((knownTransaction = [knownEnumerator nextObject]) != nil)
        {
          knownName = [knownTransaction objectForKey: @"shiwake"];
          if ([knownName length] > 0 && [totals objectForKey: knownName] == nil)
            [totals setObject: [NSDecimalNumber zero] forKey: knownName];
        }
    }
  else
    [totals setObject: [NSDecimalNumber zero] forKey: shiwakeFilter];
  NSDecimalNumber *grandTotal = [NSDecimalNumber zero];
  NSEnumerator *enumerator = [transactions objectEnumerator];
  NSDictionary *transaction;
  while ((transaction = [enumerator nextObject]) != nil)
    {
      NSString *day = [transaction objectForKey: @"day"];
      NSString *shiwake = [transaction objectForKey: @"shiwake"];
      if ([day compare: startDate] == NSOrderedAscending ||
          [day compare: endDate] == NSOrderedDescending)
        continue;
      if (![shiwakeFilter isEqualToString: @"All"] &&
          ![shiwake isEqualToString: shiwakeFilter])
        continue;

      NSDecimalNumber *value = [transaction objectForKey: @"value"];
      NSDecimalNumber *total = [totals objectForKey: shiwake];
      if (total == nil)
        total = [NSDecimalNumber zero];
      [totals setObject: [total decimalNumberByAdding: value] forKey: shiwake];
      grandTotal = [grandTotal decimalNumberByAdding: value];
    }

  NSArray *names = [[totals allKeys]
                     sortedArrayUsingSelector:
                       @selector(localizedCaseInsensitiveCompare:)];
  NSMutableArray *rows = [NSMutableArray array];
  enumerator = [names objectEnumerator];
  NSString *name;
  while ((name = [enumerator nextObject]) != nil)
    [rows addObject: [NSDictionary dictionaryWithObjectsAndKeys:
                       name, @"shiwake",
                       [totals objectForKey: name], @"total", nil]];
  [shiwakeReportRows release];
  shiwakeReportRows = [rows copy];
  [shiwakeReportTotalField setStringValue:
    [NSString stringWithFormat: @"Overall total: %@",
      [numberFormatter stringFromNumber: grandTotal]]];
  [shiwakeReportTable reloadData];
}

- (void) applicationDidFinishLaunching: (NSNotification *)aNotif
{
  NSMenu *mainMenu = [NSApp mainMenu];
  if (mainMenu != nil)
    {
      NSMenu *reportsMenu = [[NSMenu alloc] initWithTitle: @"Reports"];
      NSMenuItem *reportItem = [[NSMenuItem alloc]
                                 initWithTitle: @"Shiwake totals..."
                                         action: @selector(showShiwakeReport:)
                                  keyEquivalent: @""];
      [reportItem setTarget: self];
      [reportsMenu addItem: reportItem];
      [reportItem release];

      NSMenuItem *reportsMenuItem = [[NSMenuItem alloc]
                                      initWithTitle: @"Reports"
                                              action: NULL
                                       keyEquivalent: @""];
      [reportsMenuItem setSubmenu: reportsMenu];
      [mainMenu addItem: reportsMenuItem];
      [reportsMenuItem release];
      [reportsMenu release];
    }
}

- (BOOL) applicationShouldTerminate: (id)sender
{
  return YES;
}

- (void) applicationWillTerminate: (NSNotification *)aNotif
{
}

- (BOOL) application: (NSApplication *)application
	    openFile: (NSString *)fileName
{
  return NO;
}

- (void) showPrefPanel: (id)sender
{
}

@end
