; ball.asm: a ball crossing the screen while a tune plays, two ways, for the ZX Spectrum 128
; (Retro Computer TV, "The ZX Spectrum 128: How Did They Do It?").
;   sjasmplus ball.asm          -> ball-beep.tap: the tune on the beeper. The processor makes every
;                                  cycle of each note itself, so the ball stops while a note sounds.
;   sjasmplus -DAY=1 ball.asm   -> ball-ay.tap: the same tune on the AY sound chip, with a bass and a
;                                  second voice. The processor only sets the chip's registers when a
;                                  note changes, so the ball never stops.
; Loads from 128 BASIC (the menu's Tape Loader) and never returns: reset the machine to stop it.
; Timing is identical in both: each note lasts 15 frames (0.3 s) and is followed by 10 frames (0.2 s)
; of rest; the seven-note phrase plays three times between a 1 s lead-in and a 2 s tail.
; No ROM routine is used: an IM 2 handler of our own, our own beeper loop and our own drawing.
; Code, stack and table in bank 2 (8000-BFFF), which the ULA never contends on a 128.

        DEVICE ZXSPECTRUM128
        org 0x8000

Y0      equ 88                  ; the ball's top pixel line
LEAD    equ 50                  ; frames of motion before the tune
TAIL    equ 100                 ; frames after it

start:  di
        ld sp,0x8F00
        ld hl,0x9000            ; IM 2 table: 257 bytes of 91h, so any vector byte gives 9191h
        ld de,0x9001
        ld bc,256
        ld (hl),0x91
        ldir
        ld a,0xFB               ; 9191h: EI : RET (the handler does nothing but end the HALT)
        ld (0x9191),a
        ld a,0xC9
        ld (0x9192),a
        ld a,0x90
        ld i,a
        im 2
        ld hl,0x4000            ; pixels clear
        ld de,0x4001
        ld bc,6143
        ld (hl),0
        ldir
        ld hl,0x5800            ; bright yellow ink on black paper
        ld de,0x5801
        ld bc,767
        ld (hl),0x46
        ldir
        xor a
        out (0xFE),a            ; black border, speaker low
        call aysilence
        xor a
        ld (x),a
        ld a,2
        ld (dx),a
        call draw
        ei
        ld b,LEAD
.lead:  push bc
        call frame
        pop bc
        djnz .lead
    IFDEF AY
        ld a,7                  ; tone on A, B and C, no noise
        ld e,0x38
        call ayw
        ld a,2                  ; B: C3, held under the tune
        ld e,low 847
        call ayw
        ld a,3
        ld e,high 847
        call ayw
        ld a,4                  ; C: G3, held
        ld e,low 565
        call ayw
        ld a,5
        ld e,high 565
        call ayw
        ld a,9
        ld e,10
        call ayw
        ld a,10
        ld e,8
        call ayw
    ENDIF
        ld c,3
.rep:   push bc
        ld hl,tune
.note:  ld a,(hl)
        cp 0xFF
        jr z,.done
        push hl
        call play
        pop hl
        inc hl
        jr .note
.done:  pop bc
        dec c
        jr nz,.rep
        call aysilence
        ld b,TAIL
.tail:  push bc
        call frame
        pop bc
        djnz .tail
.hang:  call frame
        jr .hang

; play: A = note index into notes (6 bytes each: AY period, beeper delay count, beeper half cycles)
play:   ld l,a
        ld h,0
        add hl,hl
        ld d,h
        ld e,l
        add hl,hl
        add hl,de               ; index * 6
        ld de,notes
        add hl,de
        push hl
        pop ix
    IFDEF AY
        ld a,0                  ; A: the note's period
        ld e,(ix+0)
        call ayw
        ld a,1
        ld e,(ix+1)
        call ayw
        ld a,8
        ld e,13
        call ayw
        ld b,15                 ; the note sounds for 15 frames while the ball moves
.on:    push bc
        call frame
        pop bc
        djnz .on
        ld a,8
        ld e,0
        call ayw
    ELSE
        ld e,(ix+2)
        ld d,(ix+3)
        ld l,(ix+4)
        ld h,(ix+5)
        call beep               ; 0.3 s with interrupts off: no frame passes, the ball waits
        halt                    ; back in step with the frame
    ENDIF
        ld b,10                 ; rest
.off:   push bc
        call frame
        pop bc
        djnz .off
        ret

; beep: DE = delay count, HL = half cycles. About 26 * DE + 68 T-states a half cycle.
beep:   di
        ld c,0
.bl:    ld a,c
        xor 0x10
        ld c,a
        out (0xFE),a
        push de
.dl:    dec de
        ld a,d
        or e
        jr nz,.dl
        pop de
        dec hl
        ld a,h
        or l
        jr nz,.bl
        xor a
        out (0xFE),a
        ei
        ret

; ayw: register A gets E
ayw:    ld bc,0xFFFD
        out (c),a
        ld b,0xBF
        out (c),e
        ret

aysilence:
        ld a,8
        ld e,0
        call ayw
        ld a,9
        ld e,0
        call ayw
        ld a,10
        ld e,0
        call ayw
        ld a,7
        ld e,0x3F
        jp ayw

; frame: wait for the frame, rub the ball out, move it 2 pixels (turning at the edges), draw it again
frame:  halt
        call draw
        ld a,(x)
        ld b,a
        ld a,(dx)
        add a,b
        ld (x),a
        or a
        jr nz,.n0
        ld a,2
        ld (dx),a
        jr .dr
.n0:    cp 240
        jr c,.dr
        ld a,-2
        ld (dx),a
.dr:    jp draw

; draw: XOR the 16 x 16 ball at (x, Y0); drawing it twice in one place rubs it out
draw:   ld a,(x)
        ld c,a
        ld ix,ball
        ld e,Y0
        ld d,16
.row:   push de
        ld a,e                  ; screen address of line E, column x / 8
        and 0xC0
        rrca
        rrca
        rrca
        ld h,a
        ld a,e
        and 7
        or h
        or 0x40
        ld h,a
        ld a,e
        and 0x38
        rlca
        rlca
        ld l,a
        ld a,c
        rrca
        rrca
        rrca
        and 0x1F
        or l
        ld l,a
        ld d,(ix+0)
        ld e,(ix+1)
        ld b,0
        ld a,c
        and 7
        jr z,.put
.sh:    srl d
        rr e
        rr b
        dec a
        jr nz,.sh
.put:   ld a,(hl)
        xor d
        ld (hl),a
        inc l
        ld a,(hl)
        xor e
        ld (hl),a
        inc l
        ld a,(hl)
        xor b
        ld (hl),a
        inc ix
        inc ix
        pop de
        inc e
        dec d
        jr nz,.row
        ret

x:      db 0
dx:     db 2

ball:   db 0x07,0xE0, 0x1F,0xF8, 0x3F,0xFC, 0x7F,0xFE, 0x7F,0xFE, 0xFF,0xFF, 0xFF,0xFF, 0xFF,0xFF
        db 0xFF,0xFF, 0xFF,0xFF, 0xFF,0xFF, 0x7F,0xFE, 0x7F,0xFE, 0x3F,0xFC, 0x1F,0xF8, 0x07,0xE0

; AY period = 1773400 / (16 f); beeper delay = (3546900 / (2 f) - 68) / 26; half cycles = 2 f * 0.3
notes:  dw 212, 128, 314       ; 0: C5, 523.25 Hz
        dw 168, 101, 396       ; 1: E5, 659.26 Hz
        dw 141, 84, 470        ; 2: G5, 783.99 Hz
        dw 106, 63, 628        ; 3: C6, 1046.50 Hz

tune:   db 0, 1, 2, 3, 2, 1, 0, 0xFF

code_end:

; 10 CLEAR 32767: LOAD ""CODE: RANDOMIZE USR 32768
basic:
    db 0,10
    dw .end - .line
.line:
    db $FD, '32767', $0E, 0,0, $FF,$7F, 0, ':', $EF, '""', $AF, ':', $F9, $C0, '32768', $0E, 0,0, $00,$80, 0, $0D
.end:
basic_end:
    IFDEF AY
        EMPTYTAP "ball-ay.tap"
        SAVETAP "ball-ay.tap", BASIC, "ball ay", basic, basic_end-basic, 10
        SAVETAP "ball-ay.tap", CODE, "ball ay", start, code_end-start, start
    ELSE
        EMPTYTAP "ball-beep.tap"
        SAVETAP "ball-beep.tap", BASIC, "ball beep", basic, basic_end-basic, 10
        SAVETAP "ball-beep.tap", CODE, "ball beep", start, code_end-start, start
    ENDIF
