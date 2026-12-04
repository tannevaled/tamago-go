// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

package main

import (
	"os"
	"path/filepath"
	"runtime"
	"strings"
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

// TestTamagoS390xRelayEndianness guards the big-endian argument hand-off of
// os/signal.Relay (func(syscall.Signal), 8 bytes) to runtime.sigRelay
// (func(uint32), loads the 4 bytes at the same address): without the shift
// sigRelay reads the high half of the int, always 0, and signal.Notify never
// fires. It is a source-level guard; the on-target proof is the qemu boot
// test of the s390x board stub.
func TestTamagoS390xRelayEndianness(t *testing.T) {
	if runtime.GOOS == "tamago" {
		t.Skip("the guest cannot read the host source tree")
	}
	body := asmBody(t, filepath.Join("..", "..", "os", "signal", "signal_tamago_s390x.s"), "TEXT ·Relay(SB)")
	load := strings.Index(body, "MOVD\tsig+0(FP), R1")
	shift := strings.Index(body, "SLD\t$32, R1")
	store := strings.Index(body, "MOVD\tR1, sig+0(FP)")
	br := strings.Index(body, "BR\truntime·sigRelay(SB)")
	if load < 0 || !(load < shift && shift < store && store < br) {
		t.Fatalf("Relay must load the int, SLD $32, store it back, then BR to sigRelay (big-endian low word at +4):\n%s", body)
	}

	// The shift is only right while sigRelay reads 4 bytes at sig+0(FP).
	rb := asmBody(t, filepath.Join("..", "..", "runtime", "sys_tamago_s390x.s"), "TEXT runtime·sigRelay(SB)")
	if !strings.Contains(rb, "MOVWZ\tsig+0(FP), R1") {
		t.Fatalf("sigRelay must load its argument with the 4-byte MOVWZ sig+0(FP), R1:\n%s", rb)
	}
}

// asmBody returns the instructions of the TEXT block that starts with
// header, up to the next TEXT, without comment lines.
func asmBody(t *testing.T, file, header string) string {
	t.Helper()
	b, err := os.ReadFile(file)
	if err != nil {
		t.Fatal(err)
	}
	var out []string
	in := false
	for _, l := range strings.Split(string(b), "\n") {
		switch {
		case strings.HasPrefix(l, "TEXT "):
			in = strings.HasPrefix(l, header)
		case in && !strings.HasPrefix(strings.TrimSpace(l), "//"):
			out = append(out, l)
		}
	}
	if len(out) == 0 {
		t.Fatalf("no %q in %s", header, file)
	}
	return strings.Join(out, "\n")
}
