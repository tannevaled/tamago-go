// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

package main

import (
	"os"
	"path/filepath"
	"runtime"
	"testing"
)

// TestTamagoS390xVendorFile guards the file that "go mod vendor" (a vendor
// sync) silently drops: without it "go build std" for GOOS=tamago GOARCH=s390x
// fails with undefined archInit/initS390Xbase in golang.org/x/sys/cpu.
// To re-apply it after a sync, restore it from this fork's history:
//
//	git checkout tamago-s390x -- src/vendor/golang.org/x/sys/cpu/cpu_tamago_s390x.go
func TestTamagoS390xVendorFile(t *testing.T) {
	if runtime.GOOS == "tamago" {
		t.Skip("the guest cannot stat the host source tree")
	}
	p := filepath.Join("..", "..", "vendor", "golang.org", "x", "sys", "cpu", "cpu_tamago_s390x.go")
	if _, err := os.Stat(p); err != nil {
		t.Fatalf("%v: restore it, see the comment of this test", err)
	}
}
