// Copyright 2026 The Go Authors. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

//go:build tamago

package signal_test

import (
	"os"
	"os/signal"
	"syscall"
	"testing"
	"time"
)

// TestRelay checks that Relay (assembly, per architecture) delivers to a
// Notify channel, for a signal in the first and in a later sigPending word.
// On big-endian s390x a wrong argument hand-off made Relay read 0.
func TestRelay(t *testing.T) {
	for _, sig := range []syscall.Signal{syscall.SIGTERM, 33, 255} {
		c := make(chan os.Signal, 1)
		signal.Notify(c, sig)
		signal.Relay(sig)

		select {
		case got := <-c:
			if got != sig {
				t.Errorf("Relay(%d): got %v", int(sig), got)
			}
		case <-time.After(5 * time.Second):
			t.Errorf("Relay(%d): no delivery", int(sig))
		}
		signal.Stop(c)
	}
}
