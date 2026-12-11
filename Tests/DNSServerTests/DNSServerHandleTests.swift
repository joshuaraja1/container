//===----------------------------------------------------------------------===//
// Copyright © 2026 Apple Inc. and the container project authors.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//   https://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//===----------------------------------------------------------------------===//

import ContainerizationExtras
import Testing

@testable import DNSServer

struct DNSServerHandleTests {
    @Test func preservesExplicitErrorsAndNoData() async throws {
        let ip = try IPv4Address("10.0.0.2")
        let table = try HostTableResolver(hosts4: ["app.test.": ip])
        let server = DNSServer(handler: StandardQueryValidator(handler: table))

        let unsupported = Message(
            id: 1, type: .query,
            questions: [Question(name: "app.test.", type: .mailExchange)])
        let unsupportedResponse = try await server.response(for: unsupported)
        #expect(unsupportedResponse.returnCode == .notImplemented)
        #expect(unsupportedResponse.answers.isEmpty)

        let malformed = Message(id: 2, type: .query, questions: [])
        let malformedResponse = try await server.response(for: malformed)
        #expect(malformedResponse.returnCode == .formatError)

        let noData = Message(
            id: 3, type: .query,
            questions: [Question(name: "app.test.", type: .host6)])
        let noDataResponse = try await server.response(for: noData)
        #expect(noDataResponse.returnCode == .noError)
        #expect(noDataResponse.answers.isEmpty)
    }

    @Test func returnsNxDomainOnlyWhenHandlerHasNoAnswer() async throws {
        let ip = try IPv4Address("10.0.0.2")
        let table = try HostTableResolver(hosts4: ["app.test.": ip])
        let server = DNSServer(handler: StandardQueryValidator(handler: table))
        let unknown = Message(
            id: 4, type: .query,
            questions: [Question(name: "missing.test.", type: .host)])

        let response = try await server.response(for: unknown)
        #expect(response.returnCode == .nonExistentDomain)
        #expect(response.answers.isEmpty)
        #expect(response.questions.count == 1)
    }
}
