//
//  CurrencyRateRemoteDataSource.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

protocol CurrencyRateRemoteDataSource: Sendable {
    func getCurrencyList() async throws -> [String: String]
    func getCurrencyRateList() async throws -> [String: Double]
}

struct URLSessionCurrencyRateRemoteDataSource: CurrencyRateRemoteDataSource {
    
    private static let defaultBaseCurrency = "USD"
    
    private let config: APIConfig
    private let transport: any HTTPTransport
    
    init(
        config: APIConfig,
        transport: any HTTPTransport
         = URLSessionHTTPTransport()
    ) {
        self.config = config
        self.transport = transport
    }
    
    // GET currencies.json?app_id={appID} -> [String: String]
    func getCurrencyList() async throws -> [String: String] {
        let request = try makeRequest(path: "currencies.json",
                                      queryItems: [
                                        URLQueryItem(name: "app_id", value: config.appID)
                                      ]
        )
        
        return try await fetchAndDecode([String: String].self, for: request)
    }
    
    func getCurrencyRateList() async throws -> [String: Double]  {
        let request = try makeRequest(path: "latest.json", queryItems: [
            URLQueryItem(name: "app_id", value: config.appID),
            URLQueryItem(name: "base", value: Self.defaultBaseCurrency)
        ])
        
        let dto = try await fetchAndDecode(CurrencyRateResponseDTO.self, for: request)
        return dto.rates
    }
    
    private func makeRequest(path: String, queryItems: [URLQueryItem]) throws -> URLRequest {
        let endpointURL = config.baseURL.appendingPathComponent(path)
        guard var components = URLComponents(url: endpointURL, resolvingAgainstBaseURL: false) else {
            throw NetworkError.invalidURL
        }
        components.queryItems = queryItems
        
        guard let finalURL = components.url else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: finalURL)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        return request
    }
    
    private func fetchAndDecode<T: Decodable>(
        _ type: T.Type,
        for request: URLRequest
    ) async throws -> T {
        let (data, response) = try await transport.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw NetworkError.httpStatus(httpResponse.statusCode)
        }
        
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw NetworkError.decodingFailed
        }
    }
}
