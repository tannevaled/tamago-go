// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

#include "textflag.h"

// func Relay(sig syscall.Signal)
//
// syscall.Signal is an int (8 bytes) while runtime·sigRelay takes a uint32
// at the same argument address. s390x is big-endian, so the 4 bytes at
// sig+0(FP) are the HIGH half of the int: shift the low half up (in the
// callee-owned argument slot) so that sigRelay's 32-bit load sees it.
//
// Relay therefore overwrites its own argument slot (legal under ABI0, where
// the callee owns its arguments): a caller or handler must not reuse the
// value it stored there after the call.
TEXT ·Relay(SB),NOSPLIT|NOFRAME,$0-8
	MOVD	sig+0(FP), R1
	SLD	$32, R1
	MOVD	R1, sig+0(FP)
	BR	runtime·sigRelay(SB)
