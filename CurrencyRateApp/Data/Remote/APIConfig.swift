//
//  ApiConfig.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//
// Reads values injected from `Config/Secrets/xcconfig` via `Info.plist`

import Foundation

struct APIConfig: Sendable, Equatable {
    let baseURL: URL
    let appID: String
    
    init(baseURL: URL, appID: String) {
        self.baseURL = baseURL
        self.appID = appID
    }
    
    static func fromBundle(_ bundle: Bundle = .main) throws -> APIConfig {
        guard let rawBaseURL = bundle.object(forInfoDictionaryKey: AppConstants.CURRENCY_API_BASE_URL_KEY) as? String,
              !rawBaseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let baseURL = URL(string: rawBaseURL)
        else {
            throw APIConfigError.missingOrInvalidValue(key: AppConstants.CURRENCY_API_BASE_URL_KEY)
        }
        
        guard let appID = bundle.object(forInfoDictionaryKey: AppConstants.CURRENCY_APP_ID_KEY) as? String,
              !appID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            throw APIConfigError.missingOrInvalidValue(key: AppConstants.CURRENCY_APP_ID_KEY)
        }
        
        return APIConfig(baseURL: baseURL, appID: appID)
    }
}
