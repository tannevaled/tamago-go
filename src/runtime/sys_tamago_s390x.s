// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//
// System calls and other sys.stuff for s390x, tamago
//

#include "go_asm.h"
#include "go_tls.h"
#include "textflag.h"

TEXT runtime·rt0_s390x_tamago(SB),NOSPLIT|NOFRAME,$0
	// R0 must be zero for Go code, R13 = g, R15 = stack pointer
	XOR	R0, R0

	// create istack out of the bootstack
	MOVD	$runtime·g0(SB), g
	MOVD	R15, R11
	SUB	$(64*1024), R11
	MOVD	R11, (g_stack+stack_lo)(g)
	MOVD	R15, (g_stack+stack_hi)(g)
	ADD	$const_stackGuard, R11
	MOVD	R11, g_stackguard0(g)
	MOVD	R11, g_stackguard1(g)

	// set the per-goroutine and per-mach "registers"
	MOVD	$runtime·m0(SB), R2

	// save m->g0 = g0
	MOVD	g, m_g0(R2)
	// save m0 to g0->m
	MOVD	R2, g_m(g)

	BL	runtime·hwinit0(SB)
	BL	runtime·check(SB)
	BL	runtime·osinit(SB)
	BL	runtime·schedinit(SB)
	// Contract: the board installs goos.Exit in Hwinit0 at the latest, since
	// checkS390xCPU (and any throw) exits; without it exit spins forever.
	// checkS390xCPU needs internal/cpu, initialized by schedinit, so it
	// cannot run earlier. Vector instructions (memclr only: memmove_s390x.s
	// uses none) run before it on a CPU lacking facility 129 only if the
	// allocator clears 32-255 bytes by then; tamago/s390x's vx=off TestBoot subtest, in the board
	// repository, is the guard that the exit still happens.
	BL	runtime·hwinit1(SB)
	BL	runtime·checkS390xCPU(SB)

	// create a new goroutine to start program
	MOVD	$runtime·mainPC(SB), R2		// entry
	SUB	$16, R15
	MOVD	R2, 8(R15)
	MOVD	$0, 0(R15)
	BL	runtime·newproc(SB)
	ADD	$16, R15

	// start this M
	BL	runtime·mstart(SB)

	MOVD	$0, 1(R0)	// crash if reached
	RET

// sigRelay sets the argument signal as pending (see sigqueue_tamago.go).
//
// The function is meant to be invoked, through os/signal.Relay, within
// interrupt/exception handlers and must therefore not allocate, lock or use
// the runtime.
TEXT runtime·sigRelay(SB),NOSPLIT|NOFRAME,$0-4
	MOVWZ	sig+0(FP), R1
	MOVD	$(const_numSig), R2
	CMPUBGE	R1, R2, done

	// sigPending[sig/32] |= 1 << (sig%32)
	SRD	$5, R1, R2
	SLD	$2, R2, R2
	MOVD	$runtime·sigPending(SB), R3
	ADD	R2, R3, R3
	MOVD	$31, R6
	AND	R6, R1
	MOVD	$1, R4
	SLD	R1, R4, R4
	LAO	R4, R5, 0(R3)
done:
	RET
