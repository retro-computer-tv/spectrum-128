; paging.asm: two programs for the ZX Spectrum 128 (Retro Computer TV, "The ZX Spectrum 128: How Did They Do It?").
; banks (USR 45056): eight RAM banks seen one at a time through one 16K window at C000.
; screens (USR 45059): two screens; bit 3 of port 7FFD; one picture redrawn on the screen being
;   shown (red border) against drawn on the hidden screen and flipped at the frame start
;   (green border).
; Each tape loads from 128 BASIC (the menu's Tape Loader): CLEAR 40959: LOAD "" CODE: RANDOMIZE USR 45056
;   (or 45059). Never returns: reset the machine to stop it.
; Build: sjasmplus paging.asm  (writes paging-banks.tap and paging-screens.tap)
; Code, stack and variables stay at B000-BFFF in bank 2; nothing written through the window
; reaches them (bank 2 at C000 is 8000-BFFF, and banks writes only C000-C7FF and D800-D8FF).

        DEVICE ZXSPECTRUM48
BANKM   equ 0x5B5C          ; the 128 ROM's copy of the last value written to 7FFD
ROM48   equ 0x10            ; 7FFD bit 4: ROM 1 (48 BASIC) at 0000-3FFF
SHADOW  equ 0x08            ; 7FFD bit 3: show bank 7 instead of bank 5
FONT    equ 0x3D00          ; ROM 1 character set, space first

        org 0xB000
        jp expA
        jp expB

; page: A = bank (0-7) plus SHADOW if wanted. ROM 1 stays in. BANKM kept in step with the
; port so the ROM's interrupt code never restores an old value.
page:   or ROM48
        di
        ld (BANKM),a
        push bc
        ld bc,0x7FFD
        out (c),a
        pop bc
        ei
        ret

; wait: B frames
wait:   ei
.w:     halt
        djnz .w
        ret

; prt: HL = text (0 ends), D = row 0-23, E = column; (base) = 40h for the screen, C0h for
; the window. ROM 1's font, 8 bytes a character.
prt:    ld a,(hl)
        or a
        ret z
        push hl
        push de
        sub 32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,FONT
        add hl,bc
        ld a,d
        and 0x18
        ld b,a
        ld a,(base)
        or b
        ld b,a
        ld a,d
        and 7
        rrca
        rrca
        rrca
        or e
        ld c,a
        ld a,8
.l:     push af
        ld a,(hl)
        ld (bc),a
        inc hl
        inc b
        pop af
        dec a
        jr nz,.l
        pop de
        pop hl
        inc hl
        inc e
        jr prt

; picture: bank (n) is at C000. Clears C000-C7FF (the window's top third of pixels), writes
; "BANK n" and a large digit n made of attribute cells into D800-D8FF.
picture:
        ld hl,0xC000
        ld de,0xC001
        ld bc,0x07FF
        ld (hl),0
        ldir
        ld a,(n)
        ld c,a
        rlca
        rlca
        rlca
        ld b,7              ; ink white on dark banks, black on light ones
        ld a,c
        cp 4
        jr c,.dark
        ld b,0
.dark:  ld a,c
        rlca
        rlca
        rlca
        or b
        or 0x40
        ld (bgattr),a       ; paper = bank colour
        ld a,b
        rlca
        rlca
        rlca
        or c
        or 0x40
        ld (fgattr),a       ; paper = contrast colour
        ld hl,0xD800
        ld de,0xD801
        ld bc,255
        ld a,(bgattr)
        ld (hl),a
        ldir
        ld a,0xC0
        ld (base),a
        ld a,(n)
        add a,'0'
        ld (lbank+5),a
        ld hl,lbank
        ld de,0x0001
        call prt
        ld a,(n)            ; glyph of the digit
        add a,'0'-32
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,FONT
        add hl,bc
        ld de,0xD800+12     ; attribute row 0, column 12
        ld c,8
.row:   ld a,(hl)
        push hl
        ld h,d
        ld l,e
        ld b,8
.bit:   rla
        jr nc,.off
        push af
        ld a,(fgattr)
        ld (hl),a
        pop af
.off:   inc hl
        djnz .bit
        pop hl
        inc hl
        ex de,hl
        ld bc,32
        add hl,bc
        ex de,hl
        ld c,8
        ld a,(rows)
        dec a
        ld (rows),a
        jr nz,.row
        ld a,8
        ld (rows),a
        ld a,0x40
        ld (base),a
        ret

; status: row 11 of the screen says which bank is at C000
status: ld a,(n)
        add a,'0'
        ld (lstat+5),a
        ld hl,lstat
        ld de,0x0B00
        jp prt

expA:   ld sp,0xBFF0
        xor a
        out (0xFE),a
        ld hl,0x4000        ; clear the whole visible screen (bank 5), white on black
        ld de,0x4001
        ld bc,0x17FF
        ld (hl),0
        ldir
        ld hl,0x5800
        ld de,0x5801
        ld bc,0x02FF
        ld (hl),0x07
        ldir
        ld a,0x40
        ld (base),a
        ld hl,ltitle
        ld de,0x0900
        call prt
        ld hl,lbelow
        ld de,0x0D00
        call prt
        xor a               ; fill: each bank gets its picture, written at C000
.fill:  ld (n),a
        call page
        call status
        call picture
        ld b,25
        call wait
        ld a,(n)
        inc a
        cp 8
        jr nz,.fill
.show:  xor a               ; show: copy what C000 holds to the bottom third of the screen
.next:  ld (n),a
        call page
        ld a,(n)
        out (0xFE),a
        call status
        ld hl,0xC000
        ld de,0x5000
        ld bc,0x0800
        ldir
        ld hl,0xD800
        ld de,0x5A00
        ld bc,0x0100
        ldir
        ld b,50
        call wait
        ld a,(n)
        inc a
        cp 8
        jr nz,.next
        jr .show

; draw: H = 40h (screen, bank 5) or C0h (window, bank 7 paged in). Vertical bars 16 pixels
; wide, moved 8 pixels a call; about 6.5 frames to fill 6,144 bytes.
draw:   ld a,(phase)
        inc a
        ld (phase),a
        ld e,a
        ld l,0
        ld bc,6144
.p:     ld a,l
        and 31
        add a,e
        and 2
        jr z,.z
        ld a,0xFF
.z:     ld (hl),a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.p
        ret

expB:   ld sp,0xBFF0
        ld a,7              ; bank 7 at C000, bank 5 shown
        call page
        ld hl,0x5800        ; same colours on both screens
        ld de,0x5801
        ld bc,0x02FF
        ld (hl),0x4F
        ldir
        ld hl,0xD800
        ld de,0xD801
        ld bc,0x02FF
        ld (hl),0x4F
        ldir
.loop:  ld a,2              ; red border: redraw the screen being shown
        out (0xFE),a
        ld b,40
.s:     push bc
        ld h,0x40
        call draw
        pop bc
        djnz .s
        ld a,4              ; green border: draw the hidden screen, flip at the frame start
        out (0xFE),a
        ld b,40
.d:     push bc
        ld a,(shown)
        or a
        ld h,0xC0           ; showing bank 5: draw bank 7 through the window
        jr z,.h
        ld h,0x40           ; showing bank 7: draw bank 5
.h:     call draw
        ei
        halt                ; the frame interrupt: the beam is at the top
        ld a,(shown)
        xor SHADOW
        ld (shown),a
        or 7
        call page
        pop bc
        djnz .d
        ld a,7              ; back to bank 5 shown
        call page
        xor a
        ld (shown),a
        jr .loop

n:      db 0
rows:   db 8
base:   db 0x40
bgattr: db 0
fgattr: db 0
phase:  db 0
shown:  db 0
lbank:  db "BANK 0",0
lstat:  db "BANK 0 IS AT C000-FFFF",0
ltitle: db "ONE 16K WINDOW, EIGHT 16K BANKS",0
lbelow: db "BELOW: WHAT C000 HOLDS NOW",0
code_end:

; 10 CLEAR 40959: LOAD ""CODE: RANDOMIZE USR 45056 (banks) or 45059 (screens)
basic_banks:
    db 0,10
    dw .end - .line
.line:
    db $FD, '40959', $0E, 0,0, $FF,$9F, 0, ':', $EF, '""', $AF, ':', $F9, $C0, '45056', $0E, 0,0, $00,$B0, 0, $0D
.end:
basic_banks_end:
basic_screens:
    db 0,10
    dw .end - .line
.line:
    db $FD, '40959', $0E, 0,0, $FF,$9F, 0, ':', $EF, '""', $AF, ':', $F9, $C0, '45059', $0E, 0,0, $03,$B0, 0, $0D
.end:
basic_screens_end:
    EMPTYTAP "paging-banks.tap"
    SAVETAP "paging-banks.tap", BASIC, "banks", basic_banks, basic_banks_end-basic_banks, 10
    SAVETAP "paging-banks.tap", CODE, "banks", 0xB000, code_end-0xB000, 0xB000
    EMPTYTAP "paging-screens.tap"
    SAVETAP "paging-screens.tap", BASIC, "screens", basic_screens, basic_screens_end-basic_screens, 10
    SAVETAP "paging-screens.tap", CODE, "screens", 0xB000, code_end-0xB000, 0xB000
