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

import Foundation
import NearbyCoreAdapter

/// Metadata only. No endpoint, verification material, or payload data.
public struct NearbyDiagnostic {
  public let operation: String
  public let stage: String
  public let outcome: String
  public let durationMs: Int?
  public let errorCode: Int?
  public let serviceCount: Int?
  public let medium: Int?

  public var fields: [String: Any] {
    var result: [String: Any] = ["operation": operation, "stage": stage, "outcome": outcome]
    result["durationMs"] = durationMs
    result["errorCode"] = errorCode
    result["serviceCount"] = serviceCount
    result["medium"] = medium
    return result
  }

  init?(_ fields: [String: Any]) {
    guard let operation = fields["operation"] as? String,
          let stage = fields["stage"] as? String,
          let outcome = fields["outcome"] as? String else { return nil }
    self.operation = operation
    self.stage = stage
    self.outcome = outcome
    durationMs = fields["durationMs"] as? Int
    errorCode = fields["errorCode"] as? Int
    serviceCount = fields["serviceCount"] as? Int
    medium = fields["medium"] as? Int
  }
}

public enum NearbyDiagnostics {
  /// The optional, process-wide subscriber receives bounded, best-effort events
  /// on the main queue. Replacing it discards pending events from its predecessor.
  public static func setHandler(_ handler: ((NearbyDiagnostic) -> Void)?) {
    guard let handler else {
      GNCSetDiagnosticListener(nil)
      return
    }
    GNCSetDiagnosticListener { fields in
      if let event = NearbyDiagnostic(fields) { handler(event) }
    }
  }
}
