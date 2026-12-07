//
//  RemoteDataSourceTest.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Foundation
import Testing
@testable import CurrencyRateApp

@Suite("Remote Data Source Parity")
struct RemoteDataSourceTests {

    private let testConfig = APIConfig(
        baseURL: URL(string: "https://openexchangerates.org/api/")!,
        appID: "test-app-id"
    )

    @Test("Decodes currencies.json map and sends app_id query item")
    func decodesCurrencyListPayload() async throws {
        let json = Data(#"{"USD": "United States Dollar", "EUR": "Euro"}"#.utf8)
        let transport = FakeHTTPTransport(result: .success((json, makeHTTPResponse(statusCode: 200))))
        let remote = URLSessionCurrencyRateRemoteDataSource(config: testConfig, transport: transport)

        let result = try await remote.getCurrencyList()

        #expect(result == ["USD": "United States Dollar", "EUR": "Euro"])
        let lastURL = try #require(await transport.lastRequest?.url)
        #expect(lastURL.path.hasSuffix("/currencies.json"))
        #expect(lastURL.query()?.contains("app_id=test-app-id") == true)
    }

    @Test("Decodes latest.json nested rates map with base=USD query item")
    func decodesCurrencyRatesPayload() async throws {
        let json = Data(#"{"base": "USD", "rates": {"USD": 1.0, "SGD": 1.26438}}"#.utf8)
        let transport = FakeHTTPTransport(result: .success((json, makeHTTPResponse(statusCode: 200))))
        let remote = URLSessionCurrencyRateRemoteDataSource(config: testConfig, transport: transport)

        let result = try await remote.getCurrencyRateList()

        #expect(result["USD"] == 1.0)
        #expect(result["SGD"] == 1.26438)
        let lastURL = try #require(await transport.lastRequest?.url)
        #expect(lastURL.path.hasSuffix("/latest.json"))
        #expect(lastURL.query()?.contains("base=USD") == true)
    }

    @Test("Throws NetworkError.httpStatus for non-2xx HTTP responses")
    func throwsOnNon2xxStatusCode() async {
        let transport = FakeHTTPTransport(result: .success((Data(), makeHTTPResponse(statusCode: 401))))
        let remote = URLSessionCurrencyRateRemoteDataSource(config: testConfig, transport: transport)

        await #expect(throws: NetworkError.httpStatus(401)) {
            try await remote.getCurrencyList()
        }
    }

    @Test("Throws NetworkError.decodingFailed for malformed JSON payload")
    func throwsOnMalformedJSON() async {
        let badJSON = Data("{ invalid json".utf8)
        let transport = FakeHTTPTransport(result: .success((badJSON, makeHTTPResponse(statusCode: 200))))
        let remote = URLSessionCurrencyRateRemoteDataSource(config: testConfig, transport: transport)

        await #expect(throws: NetworkError.decodingFailed) {
            try await remote.getCurrencyRateList()
        }
    }

    @Test("Propagates URLError.cancelled and CancellationError without wrapping")
    func propagatesCancellationErrors() async {
        let urlCancelledTransport = FakeHTTPTransport(result: .failure(URLError(.cancelled)))
        let remoteA = URLSessionCurrencyRateRemoteDataSource(config: testConfig, transport: urlCancelledTransport)

        await #expect(throws: URLError(.cancelled)) {
            try await remoteA.getCurrencyList()
        }

        let taskCancelledTransport = FakeHTTPTransport(result: .failure(CancellationError()))
        let remoteB = URLSessionCurrencyRateRemoteDataSource(config: testConfig, transport: taskCancelledTransport)

        await #expect(throws: CancellationError.self) {
            try await remoteB.getCurrencyRateList()
        }
    }

    // MARK: - Helpers

    private func makeHTTPResponse(statusCode: Int) -> HTTPURLResponse {
        HTTPURLResponse(
            url: URL(string: "https://openexchangerates.org/api/")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
    }
}

private actor FakeHTTPTransport: HTTPTransport {
    let result: Result<(Data, URLResponse), Error>
    private(set) var lastRequest: URLRequest?

    init(result: Result<(Data, URLResponse), Error>) {
        self.result = result
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        lastRequest = request
        return try result.get()
    }
}
