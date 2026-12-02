// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//go:build tamago && s390x

package runtime

import "internal/cpu"

// defined in asm_s390x.s
func cputicks() int64

// checkS390xCPU is the tamago counterpart of the function of the same name in
// os_linux_s390x.go, which reads the vector facility from the auxiliary
// vector. Here the facility is detected (STFLE) and synthesized into
// internal/cpu.HWCap by internal/cpu.osInit, so the check can only run after
// schedinit has initialized internal/cpu.
func checkS390xCPU() {
	// Go's minimum machine level is z13, which has the vector facility.
	if !cpu.S390X.HasVX {
		print("runtime: this CPU has no vector facility (or it is not enabled in CR0), so this program cannot be run\n")
		exit(1)
	}
}
