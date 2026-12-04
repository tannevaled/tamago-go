// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//go:build s390x && !tamago

package cpu

// osInit is a no-op: the hardware capabilities are read from the auxiliary
// vector by the runtime.
func osInit(facilities facilityList) {}
