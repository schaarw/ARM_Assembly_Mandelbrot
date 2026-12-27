// 320x240, 1024 bytes/row, 2 bytes per pixel: DE1-SoC
.equ WIDTH, 320
.equ HEIGHT, 240
.equ LOG2_BYTES_PER_ROW, 10
.equ LOG2_BYTES_PER_PIXEL, 1
.equ PIXBUF, 0xc8000000		// Pixel buffer
.equ CHARBUF, 0xc9000000	// Character buffer
.equ MAXITER, 50

.global _start
_start:
	ldr sp, =0x800000	// Initial stack pointer
    ldr r8, =0x332211f0	// Some colour value
	

	vldr s8,  .x_start
	vldr s9,  .x_step
	vldr s10, .y_start
	vldr s11, .y_step
	vldr s12, .number_2
	vldr s13, .limit
	
	// Test
//	ldr r0, .x_test // 160
//	ldr r1, .y_test // 120
//	bl CalculateColor
//	b End	
	
    bl IterateOverComplexArea		
    b End

// r0: colour
IterateOverComplexArea:
	push {r8, r9, r10, lr}	// Save some registers
    
    mov r10, r0
    
    // Two loops to draw each pixel
    ldr r8, =WIDTH-1
    1:	ldr r9, =HEIGHT-1
        2:  mov r0, r8
            mov r1, r9
			bl CalculateColor
            //mov r2, r10
            bl WritePixel		// Draw one pixel
            subs r9, #1
            bcs 2b
        subs r8, #1
        bcs 1b

	pop {r8, r9, r10, lr}
    bx lr


// r0: col (x)
// r1: row (y)
// r2: colour value
WritePixel:
    lsl r1, r1, #LOG2_BYTES_PER_ROW
    lsl r0, r0, #LOG2_BYTES_PER_PIXEL
    add r1, r0
    ldr r0, =PIXBUF
    
    strh r2, [r0,r1]
    bx lr

// r0: col (x)
// r1: row (y)
CalculateColor:
	push {r0,r1}
	
	ldr r3, =MAXITER
	
	// x_step * x + x_start  => cx in s0
	vmov s0, r0
	vcvt.f32.s32 s0, s0
	vmul.f32 s0, s0, s9
	vadd.f32 s0, s0, s8
	
	// y_step * y + y_start  = cy in s1
	vmov s1, r1
	vcvt.f32.s32 s1, s1
	vmul.f32 s1, s1, s11
	vadd.f32 s1, s1, s10
	
	vmov s2, s0 // zx
	vmov s3, s1 // zy

loop1:	
				//	znx = zx*zx - zy*zy + cx  = s4
				//         s4       s5 
	vmul.f32 s4, s2, s2
	vmul.f32 s5, s3, s3
	vsub.f32 s4, s4, s5
	vadd.f32 s4, s4, s0
	
				//	zny = 2*zx*zy + cy  => s5
				//			s5
	vmul.f32 s5, s3, s2
	vmul.f32 s5, s5, s12 // *2
	vadd.f32 s5, s5, s1
	
				// znx*znx + zny*zny
	vmul.f32 s6, s4, s4
	vmul.f32 s7, s5, s5
	vadd.f32 s6, s6, s7
	
	vcmp.f32 s6, s13
	vmrs    APSR_nzcv, fpscr
	bgt limit_reached

    sub r3, r3, #1
	cmp r3, #0
	beq maxiter_reached
	
	vmov s2, s4
	vmov s3, s5	
	b loop1
		

maxiter_reached:
	and r2,r2, #0x00000000 // set r2 to #000000 - color black
	b finish
	
limit_reached:	
    and r2,r2, #0x00000000 // set r2 to #000000 - color black
	sub r2, r2, #1 // set r2 to #FFFFFF - color white

finish:

	pop  {r0,r1}
    bx lr
	
	
End:
   @ Exit syscall
	movw r0, #18
	ldr r2, =ADP_Stopped_ApplicationExit
	ldr r1, [r2, #0]    @ #0x20026
	svc 0x123456  
	

ADP_Stopped_ApplicationExit: 
	.word 0x00020026
	
.x_step:	
	.long 0x3c19999a // 3/320
.x_start:	
	.long 0xc0000000 // -2
.y_step:	
	.long 0x3c088885 // 2/240
.y_start:
	.long 0xbf800000 // -1
.number_2:
	.long 0x40000000 // 2
.limit:
	.long 0x41200000 // 100000
.x_test:
	.word 0x0A0
.y_test:
	.word 0x078
