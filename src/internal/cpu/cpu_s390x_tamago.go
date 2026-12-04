// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//go:build s390x && tamago

package cpu

// facility 129: vector facility.
const vector facility = 129

// osInit synthesizes the hardware capabilities that Linux reports through the
// auxiliary vector (AT_HWCAP), which bare metal does not have.
//
// HWCAP_VX is set when STFLE reports the vector facility. The facility being
// installed does not make it usable: it must also be enabled in control
// register 0 (bit 46), which is up to the CPUInit of the linked application
// and must happen before any Go code runs.
func osInit(facilities facilityList) {
	if facilities.Has(vector) {
		HWCap |= hwcap_VX
	}
}
