//
//  StravaService.swift
//  Kura
//

import Foundation

class StravaService: ObservableObject {
    static let shared = StravaService()
    
    @Published var isConnected = false
    @Published var athleteName: String?
    
    private let clientID = "YOUR_STRAVA_CLIENT_ID" // Replace with actual client ID
    private let clientSecret = "YOUR_STRAVA_CLIENT_SECRET" // Replace with actual secret
    private let redirectURI = "kura://strava/callback"
    
    private var accessToken: String? {
        get { UserDefaults.standard.string(forKey: "strava_access_token") }
        set { UserDefaults.standard.set(newValue, forKey: "strava_access_token") }
    }
    
    private var refreshToken: String? {
        get { UserDefaults.standard.string(forKey: "strava_refresh_token") }
        set { UserDefaults.standard.set(newValue, forKey: "strava_refresh_token") }
    }
    
    private init() {
        isConnected = accessToken != nil
    }
    
    // MARK: - Authorization
    
    func getAuthorizationURL() -> URL? {
        var components = URLComponents(string: "https://www.strava.com/oauth/authorize")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "activity:read_all,profile:read_all")
        ]
        return components?.url
    }
    
    func handleAuthorizationCallback(code: String) async throws {
        let url = URL(string: "https://www.strava.com/oauth/token")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "client_id": clientID,
            "client_secret": clientSecret,
            "code": code,
            "grant_type": "authorization_code"
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(StravaTokenResponse.self, from: data)
        
        accessToken = response.access_token
        refreshToken = response.refresh_token
        
        await MainActor.run {
            isConnected = true
            athleteName = response.athlete.firstname + " " + response.athlete.lastname
        }
    }
    
    func disconnect() {
        accessToken = nil
        refreshToken = nil
        isConnected = false
        athleteName = nil
    }
    
    // MARK: - Fetch Activities
    
    func fetchRecentActivities(limit: Int = 30) async throws -> [WorkoutData] {
        guard let token = accessToken else {
            throw StravaError.notAuthenticated
        }
        
        var components = URLComponents(string: "https://www.strava.com/api/v3/athlete/activities")
        components?.queryItems = [
            URLQueryItem(name: "per_page", value: String(limit))
        ]
        
        guard let url = components?.url else {
            throw StravaError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let activities = try JSONDecoder().decode([StravaActivity].self, from: data)
        
        return activities.compactMap { activity -> WorkoutData? in
            guard let workoutType = mapStravaType(activity.type) else {
                return nil
            }
            
            return WorkoutData(
                workoutType: workoutType,
                startDate: activity.start_date,
                endDate: activity.start_date.addingTimeInterval(TimeInterval(activity.moving_time)),
                caloriesBurned: activity.calories ?? 0,
                distance: activity.distance,
                averageHeartRate: activity.average_heartrate,
                maxHeartRate: activity.max_heartrate,
                source: .strava,
                stravaId: String(activity.id),
                notes: activity.name
            )
        }
    }
    
    func syncWithStrava() async throws -> [WorkoutData] {
        return try await fetchRecentActivities()
    }
    
    // MARK: - Type Mapping
    
    private func mapStravaType(_ type: String) -> WorkoutType? {
        switch type.lowercased() {
        case "run": return .running
        case "walk": return .walking
        case "ride": return .cycling
        case "swim": return .swimming
        case "hike": return .hiking
        case "yoga": return .yoga
        case "workout", "weighttraining": return .strength
        case "crossfit": return .crossfit
        case "rowing": return .rowing
        default: return .other
        }
    }
}

// MARK: - Data Models

struct StravaTokenResponse: Codable {
    let access_token: String
    let refresh_token: String
    let expires_at: Int
    let athlete: StravaAthlete
}

struct StravaAthlete: Codable {
    let id: Int
    let firstname: String
    let lastname: String
    let profile: String?
}

struct StravaActivity: Codable {
    let id: Int
    let name: String
    let type: String
    let distance: Double
    let moving_time: Int
    let elapsed_time: Int
    let start_date: Date
    let start_date_local: Date
    let average_heartrate: Double?
    let max_heartrate: Double?
    let calories: Double?
    
    enum CodingKeys: String, CodingKey {
        case id, name, type, distance
        case moving_time, elapsed_time
        case start_date, start_date_local
        case average_heartrate, max_heartrate, calories
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        type = try container.decode(String.self, forKey: .type)
        distance = try container.decode(Double.self, forKey: .distance)
        moving_time = try container.decode(Int.self, forKey: .moving_time)
        elapsed_time = try container.decode(Int.self, forKey: .elapsed_time)
        
        let dateString = try container.decode(String.self, forKey: .start_date)
        let localDateString = try container.decode(String.self, forKey: .start_date_local)
        
        let formatter = ISO8601DateFormatter()
        start_date = formatter.date(from: dateString) ?? Date()
        start_date_local = formatter.date(from: localDateString) ?? Date()
        
        average_heartrate = try container.decodeIfPresent(Double.self, forKey: .average_heartrate)
        max_heartrate = try container.decodeIfPresent(Double.self, forKey: .max_heartrate)
        calories = try container.decodeIfPresent(Double.self, forKey: .calories)
    }
}

enum StravaError: LocalizedError {
    case notAuthenticated
    case invalidURL
    case syncFailed
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Please connect to Strava first"
        case .invalidURL:
            return "Invalid Strava API URL"
        case .syncFailed:
            return "Failed to sync with Strava"
        }
    }
}
