; ============================================================
;  RESTAURANT MANAGEMENT SYSTEM  
;  How the menu is stored (3 parallel arrays + 1 name array):
;     itemCode[i]  = code of item i   (0 means "empty slot")
;     itemPrice[i] = price of item i
;     itemSold[i]  = total quantity sold of item i
;     itemName     = name of item i (NAMELEN bytes per item)
; ============================================================
INCLUDE Irvine32.inc

MAXITEMS   EQU 10                 ; maximum menu items
NAMELEN    EQU 20                 ; bytes reserved for each name
TAX_PCT    EQU 16                 ; tax percentage

.data
; ---------- this block is saved to / loaded from the file ----------
itemCode    DWORD MAXITEMS DUP(0)
itemPrice   DWORD MAXITEMS DUP(0)
itemSold    DWORD MAXITEMS DUP(0)
itemName    BYTE  MAXITEMS * NAMELEN DUP(0)
dailySales  DWORD 0
dataEnd     BYTE  0
dataSize    = dataEnd - itemCode          ; number of bytes to save/load

; ---------- other variables (not saved) ----------
itemQty     DWORD MAXITEMS DUP(0)         ; quantity ordered in the current order
dataFile    BYTE  "restaurant.dat", 0
fHandle     DWORD 0
code        DWORD 0
ordered     DWORD 0                       ; how many order lines were entered
total       DWORD 0
tax         DWORD 0
bestIdx     DWORD -1
bestSold    DWORD 0

; ---------- messages ----------
sep         BYTE "   ", 0
timesSign   BYTE " x ", 0
eqSign      BYTE " = ", 0

mMenu       BYTE 0Dh, 0Ah, "===== RESTAURANT MANAGEMENT SYSTEM =====", 0Dh, 0Ah
            BYTE "1. Show menu", 0Dh, 0Ah
            BYTE "2. Add menu item", 0Dh, 0Ah
            BYTE "3. Delete menu item", 0Dh, 0Ah
            BYTE "4. Take order and print bill", 0Dh, 0Ah
            BYTE "5. Show today's sales", 0Dh, 0Ah
            BYTE "6. Save and exit", 0Dh, 0Ah
            BYTE "Choose option: ", 0
mBad        BYTE "Invalid option.", 0
mHdr        BYTE "Code   Name   Price", 0
mFull       BYTE "Menu is full.", 0
mAskCode    BYTE "Item code (above 0): ", 0
mBadCode    BYTE "Invalid or duplicate code.", 0
mAskName    BYTE "Item name: ", 0
mAskPrice   BYTE "Item price: ", 0
mAdded      BYTE "Item added.", 0
mAskDel     BYTE "Code of item to delete: ", 0
mDeleted    BYTE "Item deleted.", 0
mNoItem     BYTE "No item with that code.", 0
mOrdCode    BYTE "Item code (0 to finish): ", 0
mAskQty     BYTE "Quantity: ", 0
mBadQty     BYTE "Quantity must be more than 0.", 0
mNoOrder    BYTE "No items ordered.", 0
mBillHdr    BYTE "------------ RECEIPT ------------", 0
mSub        BYTE "Subtotal: Rs ", 0
mTax        BYTE "Tax (16%): Rs ", 0
mTotal      BYTE "Total: Rs ", 0
mThanks     BYTE "Thank you for dining with us!", 0
mSales      BYTE "Total sales today: Rs ", 0
mBest       BYTE "Highest-selling item: ", 0
mSold       BYTE " (sold ", 0
mUnits      BYTE " units)", 0
mNoSales    BYTE "No sales recorded yet.", 0
mSaved      BYTE "Data saved to file.", 0
mLoaded     BYTE "Saved data loaded.", 0
mNoFile     BYTE "No saved data found, starting fresh.", 0

.code

; ============================================================
; MAIN: load data, then repeat the menu until the user exits
; ============================================================
main PROC
    call LoadData

again:
    mov edx, OFFSET mMenu
    call WriteString
    call ReadInt

    cmp eax, 1
    jne try2
    call ShowMenu
    jmp again
try2:
    cmp eax, 2
    jne try3
    call AddItem
    jmp again
try3:
    cmp eax, 3
    jne try4
    call DeleteItem
    jmp again
try4:
    cmp eax, 4
    jne try5
    call TakeOrder
    call PrintBill
    jmp again
try5:
    cmp eax, 5
    jne try6
    call ShowSales
    jmp again
try6:
    cmp eax, 6
    je quit
    mov edx, OFFSET mBad
    call PrintLine
    jmp again

quit:
    call SaveData
    exit
main ENDP

; ============================================================
; HELPER PROCEDURES
; ============================================================

; Prints the string at EDX and then goes to a new line
PrintLine PROC
    call WriteString
    call Crlf
    ret
PrintLine ENDP

; Input : ESI = item index
; Output: EDX = address of that item's name  (itemName + index * NAMELEN)
GetName PROC
    push eax                          ; save registers we change
    push ebx
    mov eax, esi
    mov ebx, NAMELEN
    mul ebx                           ; EAX = index * NAMELEN
    mov edx, OFFSET itemName
    add edx, eax
    pop ebx                           ; restore registers
    pop eax
    ret
GetName ENDP

; Input : EAX = item code
; Output: EAX = index of the item, or -1 if not found
FindItem PROC
    push ecx
    push edx
    push esi
    mov code, eax
    mov eax, -1                       ; assume "not found"
    cmp code, 0
    jle findDone                      ; code 0 is never a real item

    mov edx, code
    mov esi, 0
    mov ecx, MAXITEMS
findLoop:
    cmp itemCode[esi*4], edx
    je found
    inc esi
    loop findLoop
    jmp findDone
found:
    mov eax, esi
findDone:
    pop esi
    pop edx
    pop ecx
    ret
FindItem ENDP

; ============================================================
; MENU MANAGEMENT
; ============================================================
ShowMenu PROC
    mov edx, OFFSET mHdr
    call PrintLine
    mov esi, 0
    mov ecx, MAXITEMS
showLoop:
    cmp itemCode[esi*4], 0
    je skipShow                       ; skip empty slots
    mov eax, itemCode[esi*4]
    call WriteDec
    mov edx, OFFSET sep
    call WriteString
    call GetName
    call WriteString
    mov edx, OFFSET sep
    call WriteString
    mov eax, itemPrice[esi*4]
    call WriteDec
    call Crlf
skipShow:
    inc esi
    loop showLoop
    ret
ShowMenu ENDP

AddItem PROC
    mov edx, OFFSET mAskCode
    call WriteString
    call ReadInt
    cmp eax, 0
    jle badCode
    call FindItem                     ; is this code already used?
    cmp eax, -1
    jne badCode

    mov esi, 0                        ; look for an empty slot
    mov ecx, MAXITEMS
freeLoop:
    cmp itemCode[esi*4], 0
    je gotSlot
    inc esi
    loop freeLoop
    mov edx, OFFSET mFull
    call PrintLine
    ret

gotSlot:
    mov eax, code                     ; FindItem left the new code in "code"
    mov itemCode[esi*4], eax

    mov edx, OFFSET mAskName
    call WriteString
    call GetName                      ; EDX = where this item's name is stored
    mov ecx, NAMELEN - 1
    call ReadString

    mov edx, OFFSET mAskPrice
    call WriteString
    call ReadInt
    mov itemPrice[esi*4], eax
    mov itemSold[esi*4], 0

    mov edx, OFFSET mAdded
    call PrintLine
    ret

badCode:
    mov edx, OFFSET mBadCode
    call PrintLine
    ret
AddItem ENDP

; Deleting = marking the slot empty (code 0)
DeleteItem PROC
    mov edx, OFFSET mAskDel
    call WriteString
    call ReadInt
    call FindItem
    cmp eax, -1
    jne delOk
    mov edx, OFFSET mNoItem
    call PrintLine
    ret
delOk:
    mov itemCode[eax*4], 0
    mov edx, OFFSET mDeleted
    call PrintLine
    ret
DeleteItem ENDP

; ============================================================
; ORDER MANAGEMENT
; ============================================================
TakeOrder PROC
    mov ordered, 0
orderLoop:
    mov edx, OFFSET mOrdCode
    call WriteString
    call ReadInt
    cmp eax, 0
    je orderDone                      ; 0 = finish the order

    call FindItem
    cmp eax, -1
    jne gotItem
    mov edx, OFFSET mNoItem
    call PrintLine
    jmp orderLoop

gotItem:
    mov esi, eax                      ; ESI = index of the chosen item
    mov edx, OFFSET mAskQty
    call WriteString
    call ReadInt
    cmp eax, 0
    jg qtyOk
    mov edx, OFFSET mBadQty
    call PrintLine
    jmp orderLoop

qtyOk:
    add itemQty[esi*4], eax           ; add to this item's order quantity
    inc ordered
    jmp orderLoop
orderDone:
    ret
TakeOrder ENDP

; ============================================================
; BILLING
; ============================================================
PrintBill PROC
    cmp ordered, 0
    jne haveOrder
    mov edx, OFFSET mNoOrder
    call PrintLine
    ret

haveOrder:
    mov total, 0
    mov edx, OFFSET mBillHdr
    call PrintLine

    mov esi, 0
    mov ecx, MAXITEMS
billLoop:
    cmp itemQty[esi*4], 0
    je skipBill                       ; item was not ordered

    call GetName                      ; print:  name x qty = amount
    call WriteString
    mov edx, OFFSET timesSign
    call WriteString
    mov eax, itemQty[esi*4]
    call WriteDec
    mov edx, OFFSET eqSign
    call WriteString

    mov eax, itemQty[esi*4]
    mul itemPrice[esi*4]              ; EAX = quantity * price
    add total, eax
    call WriteDec
    call Crlf

    mov eax, itemQty[esi*4]           ; update sales record, clear the order
    add itemSold[esi*4], eax
    mov itemQty[esi*4], 0
skipBill:
    inc esi
    loop billLoop

    mov eax, total                    ; tax = total * TAX_PCT / 100
    mov ebx, TAX_PCT
    mul ebx
    mov ebx, 100
    mov edx, 0
    div ebx
    mov tax, eax

    mov edx, OFFSET mSub
    call WriteString
    mov eax, total
    call WriteDec
    call Crlf

    mov edx, OFFSET mTax
    call WriteString
    mov eax, tax
    call WriteDec
    call Crlf

    mov eax, tax
    add total, eax                    ; total = subtotal + tax
    mov edx, OFFSET mTotal
    call WriteString
    mov eax, total
    call WriteDec
    call Crlf

    mov edx, OFFSET mThanks
    call PrintLine

    mov eax, total
    add dailySales, eax
    ret
PrintBill ENDP

; ============================================================
; SALES TRACKING
; ============================================================
ShowSales PROC
    mov edx, OFFSET mSales
    call WriteString
    mov eax, dailySales
    call WriteDec
    call Crlf

    mov bestSold, 0                   ; find the item with the largest itemSold
    mov bestIdx, -1
    mov esi, 0
    mov ecx, MAXITEMS
bestLoop:
    cmp itemCode[esi*4], 0
    je nextBest
    mov eax, itemSold[esi*4]
    cmp eax, bestSold
    jle nextBest
    mov bestSold, eax
    mov bestIdx, esi
nextBest:
    inc esi
    loop bestLoop

    cmp bestIdx, -1
    jne showBest
    mov edx, OFFSET mNoSales
    call PrintLine
    ret

showBest:
    mov edx, OFFSET mBest
    call WriteString
    mov esi, bestIdx
    call GetName
    call WriteString
    mov edx, OFFSET mSold
    call WriteString
    mov eax, bestSold
    call WriteDec
    mov edx, OFFSET mUnits
    call PrintLine
    ret
ShowSales ENDP

; ============================================================
; FILE HANDLING
; ============================================================
SaveData PROC
    mov edx, OFFSET dataFile
    call CreateOutputFile             ; EAX = file handle
    mov fHandle, eax
    mov edx, OFFSET itemCode          ; start of the saved block
    mov ecx, dataSize                 ; size of the saved block
    call WriteToFile
    mov eax, fHandle
    call CloseFile
    mov edx, OFFSET mSaved
    call PrintLine
    ret
SaveData ENDP

LoadData PROC
    mov edx, OFFSET dataFile
    call OpenInputFile                ; EAX = file handle (or -1 if no file)
    cmp eax, 0FFFFFFFFh
    je noFile
    mov fHandle, eax
    mov edx, OFFSET itemCode
    mov ecx, dataSize
    call ReadFromFile
    mov eax, fHandle
    call CloseFile
    mov edx, OFFSET mLoaded
    call PrintLine
    ret
noFile:
    mov edx, OFFSET mNoFile
    call PrintLine
    ret
LoadData ENDP

END main
