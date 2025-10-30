.ORIG x3000
; -------------------
;  MAIN
; -------------------
MAIN
    ; test no. 1
    ; JSR TEST_1_LOAD
    ; JSR FAST_MULTIPLY ; -7 * -3 = 21
    
    ; test no. 2
    JSR TEST_2_LOAD
    JSR FAST_MULTIPLY ; -784 * 41 = -32144
HALT


; ----- JSR: TEST_1 -----
TEST_1_LOAD
    ; set inputs
    LD R0, INPUT_1_A
    LD R1, INPUT_1_B
RET
INPUT_1_A .FILL #-7
INPUT_1_B .FILL #-3
; ----- JSR: TEST_1 -----


; ----- END TEST_2 -----
TEST_2_LOAD
    ; set inputs
    LD R0, INPUT_2_A
    LD R1, INPUT_2_B
RET
INPUT_2_A .FILL #-784
INPUT_2_B .FILL #41
; ----- END TEST_2 -----


; -------------------
;  JSR: FAST_MULTIPLY
;  uses R0 (input a), R1 (input b), R2 (output c), R4 (temp)
;  can multiply up to c = +-32767, negative numbers work
;  ----
;  take a * b = c
;  fast multiply will do the following:
;  if a is odd: 
;    a--
;    c += b
;  else a is even:
;    a /= 2 (shift right)
;    b *= 2 (shift left)
;  ----
;  additionally, shift right is hard to implement
;  so instead use the odd/even check mask to "virtualize" a shifting left
;  a is virtually odd:
;    a-- turns into a -= mask
;  a is virtually even:
;    a /= 2 turns into mask += mask
;  ----
;  calculation savings (ADD, ST, LD, NOT counted as 1 each) given a from a * b = c:
;  simple multiply: 2a + 1      784 * 40 would be 15681 calcs
;  fast multply (ave): 10Log<2>(a) + 7      784 * 40 would be ~107 calcs (146x fewer calcs)
; -------------------
FAST_MULTIPLY
    AND R2, R2, #0 ; reset output c
    AND R5, R5, #0 ; reset mask
    
    ; by default it works with negative numbers if only b is negative, a cannot be neg
    ; check if both a is negative
    ADD R0, R0, #0 ; activate R0 (a)
    BRzp FM_START ; a zero/pos goto start
    
    ; here would be a good place to check for a||b is 0
    
    FM_A_NEG ; a is negative
        ; flip signs on both a and b regardless of what b is
        NOT R0, R0
        NOT R1, R1
        ADD R0, R0, #1
        ADD R1, R1, #1
    
    ; start main loop
    FM_START
        ; first need to check if a - mask (starts 1) is zp -> continue
        LD R4, FM_CMASK ; load checkmask
        NOT R4, R4; negate checkmask
        ADD R4, R4, #1; 2s complement, start this should be -1, 2nd loop this will be -10
        ST R4, FM_NCMASK ; save to ncmask for later use
        ADD R4, R0, R4 ; a - mask, this is an important stop metric, zp -> continue, n -> stop
        BRn FM_STOP ; negative means stop
        
        ; otherwise continue
        
        ; check if this digit is odd
        LD R4, FM_CMASK ; reload original checkmask
        AND R4, R4, R0 ; and bitmask with a ; R4 is 1 for odd 0 for even
        BRz FM_EVEN ; jump to even if 0
        
        FM_ODD ; continue on to odd, label for clarity
            ; odd is the only time that the output c accumulates any inputs, and only from b
            LD R4, FM_NCMASK ; load neg mask
            
            ADD R2, R2, R1 ; c += b
            ADD R0, R0, R4 ; decrement a by mask amount (requires -mask)
            
            BR FM_START ; restart loop
        
        FM_EVEN
            ; even will only virtually halve a and double b (this is where the savings come from)
            LD R4, FM_CMASK ; load mask
            
            ADD R4, R4, R4 ; shift left cmask
            ADD R1, R1, R1 ; shift left b
            
            ST R4, FM_CMASK ; save mask
            BR FM_START ; restart loop
        
        ; calc under overflow? here is a good place to do so, redirect both ends of _odd _even
        ; to point here, then end of here to point to _start
        
        ; end of FM_START
    
    FM_STOP ; a - mask is neg -> stop
RET

; mem filling
FM_CMASK .FILL b1 ; bitmask starts at 00...0001
FM_NCMASK .BLKW #1 ; negative bitmask

; -------- END FAST_MULTIPLY --------





.END