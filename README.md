# Restaurant Management System

A console-based Restaurant Management System written in **x86 Assembly (MASM)** with the **Irvine32** library. It features menu management, order processing, billing with tax, sales tracking, and file-based data saving.

This is a term project for **Computer Organization and Assembly Language (COAL)**, Department of Computer Science, University of Gujrat.

---

## Features

- **Menu Management:** add, view, and delete menu items (code, name, and price) using arrays.
- **Order Management:** take a customer order by entering item codes and quantities.
- **Billing System:** automatically calculates the subtotal, adds 16% tax, and prints a receipt.
- **Sales Tracking:** shows the total sales of the day and the highest-selling menu item.
- **File Handling:** saves the menu and sales records to a file when you exit and loads them again when the program starts.
- **Modular Programming:** every operation is a separate user-defined procedure.

---

## Program Menu

```
===== RESTAURANT MANAGEMENT SYSTEM =====
1. Show menu
2. Add menu item
3. Delete menu item
4. Take order and print bill
5. Show today's sales
6. Save and exit
Choose option:
```

### Sample receipt

```
------------ RECEIPT ------------
Burger x 2 = 600
Cola x 1 = 100
Subtotal: Rs 700
Tax (16%): Rs 112
Total: Rs 812
Thank you for dining with us!
```

---

## Assembly Concepts Used

| Topic | Where it is used |
|---|---|
| Basic elements of assembly language | Whole program |
| Data definition (`BYTE`, `DWORD`) | Menu arrays, messages, and variables |
| Registers and data movement (`MOV`) | Everywhere |
| Input and output | `ReadInt`, `ReadString`, `WriteString`, `WriteDec`, `Crlf` |
| Arithmetic (`ADD`, `INC`, `MUL`, `DIV`) | Billing, tax calculation, and sales totals |
| Conditional jumps and flags | `CMP` with `JE`, `JNE`, `JG`, `JLE` |
| Arrays | `itemCode`, `itemPrice`, `itemSold`, `itemName`, `itemQty` |
| Loops (`LOOP`) | Menu display, item search, billing, and best-seller search |
| Procedures | One procedure for each system operation |
| Stack (`PUSH`, `POP`) | Saving and restoring registers in helper procedures |
| Conditional control flow | Main menu and input checks |
| File handling | Create, open, read, write, and close |

---

## How It Works

- The menu has **10 slots**. Each slot stores a code, a price, a sold count, and a name of up to 19 characters.
- A code of `0` means the slot is empty. Deleting an item simply marks its slot as empty.
- While taking an order, quantities are added to an `itemQty` array. When the bill is printed, only the ordered items are shown, the sales record is updated, and the order is cleared.
- Tax is calculated as `subtotal * 16 / 100`.

### Data file

- When you choose **Save and exit**, the program creates a file named `restaurant.dat`.
- It is saved in the **current working folder**, which is usually the folder containing your `.asm` file.
- It is a binary file, so it looks like unreadable symbols in Notepad. This is normal.
- The next time you run the program, it loads this file automatically. If the file does not exist, it starts with an empty menu.
- To start fresh, delete `restaurant.dat`.

---

## Requirements

- Windows
- MASM (Microsoft Macro Assembler)
- Irvine32 library (set up with Visual Studio, or from the command line)

---

## Build and Run

### Visual Studio

1. Set up your project with the Irvine32 library.
2. Add `restaurant_management_system.asm` to the project.
3. Build and run (**Ctrl + F5**).

### Command line

```
ML /c /coff restaurant_management_system.asm
LINK /SUBSYSTEM:CONSOLE restaurant_management_system.obj Irvine32.lib kernel32.lib user32.lib
restaurant_management_system.exe
```

Run these commands from the folder that contains the Irvine32 library files, or add the library path to your link command.

---

## Project Structure

```
restaurant_management_system.asm   Main source code
restaurant.dat                     Saved data (created after the first save)
README.md                          Project description
```

---

## Limits

- Maximum of 10 menu items.
- Item names can be up to 19 characters long.
- Item codes must be greater than 0 and cannot be repeated.
- Prices and quantities are whole numbers.