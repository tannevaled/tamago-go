// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//go:build tamago && s390x

#include "go_asm.h"
#include "textflag.h"

#define SYS_exit		1
#define SYS_write		4
#define SYS_mmap		90
#define SYS_clone		120
#define SYS_exit_group		248
#define SYS_clock_gettime	260
#define SYS_getrandom		349

#define CLOCK_REALTIME 0

TEXT ·CPUInit(SB),NOSPLIT|NOFRAME,$0
	XOR	R0, R0

	// s390x only has old_mmap: the arguments are passed in a block of
	// memory, which is placed on the initial stack.
	SUB	$48, R15
	MOVD	·RamStart(SB), R5
	MOVD	R5, 0(R15)
	MOVD	·RamSize(SB), R5
	MOVD	R5, 8(R15)
	MOVD	$0x3, R5	// PROT_READ | PROT_WRITE
	MOVD	R5, 16(R15)
	MOVD	$0x100022, R5	// MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED_NOREPLACE
	MOVD	R5, 24(R15)
	MOVD	$-1, R5
	MOVD	R5, 32(R15)
	MOVD	R0, 40(R15)
	MOVD	R15, R2
	MOVD	$SYS_mmap, R1
	SYSCALL

	// Without MAP_FIXED the address is only a hint: fail loudly unless
	// the kernel returned exactly RamStart. This also covers errors, as
	// -4095..-1 (-errno) never equals a valid RamStart.
	MOVD	·RamStart(SB), R5
	CMP	R2, R5
	BEQ	mapped
	MOVD	R0, 0(R0)	// crash: the stack would be unmapped

mapped:
	// set stack pointer
	MOVD	·RamStart(SB), R15
	MOVD	·RamSize(SB), R5
	MOVD	·RamStackOffset(SB), R6
	ADD	R5, R15
	SUB	R6, R15

	BR	runtime·rt0_s390x_tamago(SB)

// func sys_clock_gettime() int64
TEXT ·sys_clock_gettime(SB),NOSPLIT,$40-8
	MOVD	$CLOCK_REALTIME, R2
	MOVD	$16(R15), R3
	MOVD	$SYS_clock_gettime, R1
	SYSCALL
	MOVD	16(R15), R5	// sec
	MOVD	24(R15), R6	// nsec
	MOVD	$1000000000, R7
	MULLD	R7, R5
	ADD	R6, R5
	MOVD	R5, ns+0(FP)
	RET

// func sys_exit_group(code int32)
TEXT ·sys_exit_group(SB),$0-4
	MOVW	code+0(FP), R2
	MOVD	$SYS_exit_group, R1
	SYSCALL
	RET

// func sys_write(c *byte)
TEXT ·sys_write(SB),NOSPLIT,$0-8
	MOVD	$1, R2		// fd
	MOVD	c+0(FP), R3	// p
	MOVD	$1, R4		// n
	MOVD	$SYS_write, R1
	SYSCALL
	RET

// func sys_getrandom(b []byte, n int)
TEXT ·sys_getrandom(SB),$0-32
	MOVD	b+0(FP), R2
	MOVD	n+24(FP), R3
	MOVD	$0, R4
	MOVD	$SYS_getrandom, R1
	SYSCALL
	RET

// func clone(flags int32, stk, mp, gp, fn unsafe.Pointer) int32
// adapted from runtime/sys_linux_s390x.s
TEXT ·clone(SB),NOSPLIT|NOFRAME,$0
	MOVW	flags+0(FP), R3
	MOVD	stk+8(FP), R2

	// Copy mp, gp, fn off parent stack for use by child.
	MOVD	mp+16(FP), R7
	MOVD	gp+24(FP), R8
	MOVD	fn+32(FP), R9

	MOVD	R7, -8(R2)
	MOVD	R8, -16(R2)
	MOVD	R9, -24(R2)
	MOVD	$1234, R7
	MOVD	R7, -32(R2)

	MOVD	$SYS_clone, R1
	SYSCALL

	// In parent, return.
	CMPBEQ	R2, $0, child
	MOVW	R2, ret+40(FP)
	RET

child:
	// In child, on new stack.
	XOR	R0, R0
	MOVD	-32(R15), R7
	// Not CMPBEQ R7, $1234: the immediate of the compare-and-branch
	// instructions is 8 bits signed, and the assembler silently encoded
	// 1234 as 0xd2 (-46), so every child thread crashed here.
	CMP	R7, $1234
	BEQ	good
	MOVD	R0, 0(R0)	// crash

good:
	MOVD	-24(R15), R9	// fn
	MOVD	-16(R15), R8	// g
	MOVD	-8(R15), R7	// m

	CMPBEQ	R7, $0, nog
	CMPBEQ	R8, $0, nog

	// In child, set up new stack
	// 48 is offsetof(g.m); go_asm.h here belongs to package goos, so the
	// literal cannot be named. runtime/os_tamago_s390x.go asserts it at
	// compile time.
	MOVD	R7, 48(R8)	// g_m(R8)
	MOVD	R8, g

nog:
	// Call fn
	BL	R9

	// It shouldn't return.  If it does, exit this thread.
	MOVD	$111, R2
	MOVD	$SYS_exit, R1
	SYSCALL
	BR	-3(PC)	// keep exiting
