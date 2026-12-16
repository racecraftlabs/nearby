// Copyright 2026 The Nearby Authors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     https://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

#import "internal/platform/implementation/apple/Log/GNCConnectionDiagnostics.h"

#import <os/lock.h>
#import <stdatomic.h>

static os_unfair_lock lock = OS_UNFAIR_LOCK_INIT;
static _Atomic(uint64_t) generation;
static _Atomic(unsigned int) pending;
static uint64_t serial;
static void (^listener)(NSDictionary<NSString *, id> *);

uint64_t GNCDiagnosticGeneration(void) { return atomic_load(&generation); }

void GNCObserveDiagnostics(void (^handler)(NSDictionary<NSString *, id> *)) {
  void (^next)(NSDictionary *) = [handler copy];
  __attribute__((objc_precise_lifetime)) void (^previous)(NSDictionary *);
  os_unfair_lock_lock(&lock);
  previous = listener;
  listener = next;
  atomic_store(&generation, next ? ++serial : 0);
  os_unfair_lock_unlock(&lock);
  (void)previous;
}

void GNCRecordDiagnostic(uint64_t token, NSString *operation, NSString *stage, NSString *outcome,
                         NSDictionary<NSString *, NSNumber *> *counts) {
  if (!token || token != GNCDiagnosticGeneration()) return;
  // Never block a radio callback or let a stalled consumer grow the queue.
  if (atomic_fetch_add(&pending, 1) >= 64) {
    atomic_fetch_sub(&pending, 1);
    return;
  }
  dispatch_async(dispatch_get_main_queue(), ^{
    atomic_fetch_sub(&pending, 1);
    os_unfair_lock_lock(&lock);
    void (^callback)(NSDictionary *) = listener;
    if (token != GNCDiagnosticGeneration()) callback = nil;
    os_unfair_lock_unlock(&lock);
    if (!callback) return;
    NSMutableDictionary *event = [@{@"operation":operation, @"stage":stage, @"outcome":outcome} mutableCopy];
    if (counts) [event addEntriesFromDictionary:counts];
    callback(event);
  });
}
