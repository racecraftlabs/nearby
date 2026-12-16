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

#import <XCTest/XCTest.h>

#import "internal/platform/implementation/apple/Log/GNCConnectionDiagnostics.h"

@interface GNCConnectionDiagnosticsTest : XCTestCase
@end

@implementation GNCConnectionDiagnosticsTest

- (void)tearDown {
  GNCObserveDiagnostics(nil);
  [super tearDown];
}

- (void)testReplaceAndDetach {
  XCTestExpectation *done = [self expectationWithDescription:@"Delivered current callback"];
  GNCObserveDiagnostics(^(NSDictionary *event) {
    XCTFail(@"Replaced listener received event");
  });
  uint64_t old = GNCDiagnosticGeneration();
  GNCRecordDiagnostic(old, @"connect", @"request", @"failure", nil);
  GNCObserveDiagnostics(^(NSDictionary *event) {
    XCTAssertTrue(NSThread.isMainThread);
    XCTAssertEqualObjects(event[@"outcome"], @"recovered");
    XCTAssertEqualObjects(event[@"durationMs"], @10);
    GNCObserveDiagnostics(nil);
    [done fulfill];
  });
  GNCRecordDiagnostic(old, @"connect", @"request", @"failure", nil);
  GNCRecordDiagnostic(GNCDiagnosticGeneration(), @"connect", @"ble_service_recovery",
                      @"recovered", @{@"durationMs" : @10});
  [self waitForExpectationsWithTimeout:1 handler:nil];
  XCTAssertEqual(GNCDiagnosticGeneration(), 0);
}

@end
