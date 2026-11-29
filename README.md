# KEIRI-Input

KEIRI-Input is a GNUstep desktop bookkeeping app for recording income and
expenses by account and category (*shiwake*). It is designed to make it easy to
track balances across cash, bank, point, and investment accounts.

## Features

- Add and edit dated transactions with an account, category, amount, and note.
- Move money between accounts: enter `move` in Summary, click Update, choose
  the source account on the left and destination in Shiwake, then enter an
  amount and click Add. Enter `set` in Day to leave move mode. Each transfer
  creates matching outgoing and incoming transactions.
- View transaction history and running balances for each account.
- Set or correct an account balance and view its difference from the target.
- Summarize category totals over a selected date range.
- Rename accounts; transaction and account-name data are saved locally.

## Requirements

- Linux with the GNUstep Base and GUI runtime libraries.
- To build from source, GNUstep Make and the GNUstep development tools.

Gorm is not needed to run the app: its interface file is included in the app
bundle. The app does require GNUstep runtime libraries on the computer where it
runs, and this Linux build does not run directly on macOS or Windows.

## Build and run

From the project directory:

```sh
make
openapp ./KEIRI-Input.app
```

The built app bundle is `KEIRI-Input.app`.

## Data location

Transactions and renamed account names are stored in:

```text
~/GNUstep/Library/ApplicationSupport/KEIRI-Input/
```

Back up this directory to preserve your bookkeeping data.
