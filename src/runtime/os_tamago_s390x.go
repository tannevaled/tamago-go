// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//go:build tamago && s390x

package runtime

import (
	"internal/cpu"
	"unsafe"
)

// src/runtime/goos/linux_user_s390x.s lives in another package, so it cannot
// take g_m from go_asm.h and stores g.m through the literal offset 48. These
// compile-time assertions fail the build if g.m ever moves.
const (
	_ = uint(unsafe.Offsetof(g{}.m) - 48)
	_ = uint(48 - unsafe.Offsetof(g{}.m))
)

// defined in asm_s390x.s
func cputicks() int64

// checkS390xCPU is the tamago counterpart of the function of the same name in
// os_linux_s390x.go, which reads the vector facility from the auxiliary
// vector. Here the facility is detected (STFLE) and synthesized into
// internal/cpu.HWCap by internal/cpu.osInit, so the check can only run after
// schedinit has initialized internal/cpu. exit needs goos.Exit, which the board
// must have installed from Hwinit0 on (without it exit would spin).
func checkS390xCPU() {
	// Go's minimum machine level is z13, which has the vector facility.
	// Only STFLE facility 129 is checked here; whether the board enabled
	// the vector registers in CR0 is not.
	if !cpu.S390X.HasVX {
		print("runtime: STFLE reports no vector facility (facility 129), so this program cannot be run\n")
		exit(1)
	}
}
