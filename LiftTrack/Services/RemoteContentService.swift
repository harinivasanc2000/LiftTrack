//
//  RemoteContentService.swift
//  LiftTrack
//
//  Created by Hari Nivasan Chandrasekaran on 21/04/2026.
//

import Foundation
import Combine

struct RemotePayload: Codable {
    var quotes: [Quote]
    var tips: [String]
}

@MainActor
class RemoteContentService: ObservableObject {
    static let shared = RemoteContentService()
    
    @Published var quotes: [Quote] = []
    @Published var tips: [String] = []
    
    private let cacheKey = "cached_remote_content"
    
    // REPLACE THIS URL WITH YOUR RAW GIST URL:
    private let remoteURL = URL(string: "https://gist.githubusercontent.com/harinivasanc2000/764610b669cf8cb99958a3ff9ece1b2d/raw/d7cb3eb4cf171bf941a9731bb581cd9f661c4533/lifttrack-data.json")!
    
    init() {
        loadFromCache()
        Task { await fetchLatestContent() }
    }
    
    func fetchLatestContent() async {
        do {
            let (data, response) = try await URLSession.shared.data(from: remoteURL)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return }
            
            let payload = try JSONDecoder().decode(RemotePayload.self, from: data)
            self.quotes = payload.quotes
            self.tips = payload.tips
            
            UserDefaults.standard.set(data, forKey: cacheKey)
            print("✅ Successfully updated quotes and tips from the cloud!")
        } catch {
            print("⚠️ Network error, relying on cache.")
        }
    }
    
    private func loadFromCache() {
        if let cachedData = UserDefaults.standard.data(forKey: cacheKey),
           let payload = try? JSONDecoder().decode(RemotePayload.self, from: cachedData) {
            self.quotes = payload.quotes
            self.tips = payload.tips
        } else {
            self.tips = ["Welcome to LiftTrack. Connect to the internet for the latest science tips."]
            self.quotes = [Quote(text: "Let's get to work.", author: "LiftTrack", context: "general")]
        }
    }
}
