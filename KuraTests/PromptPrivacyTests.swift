//
//  PromptPrivacyTests.swift
//  KuraTests
//
//  The privacy screen says Kura never sends your name to OpenAI. These tests read the requests to check.
//

import Foundation
import SwiftData
import Testing
@testable import Kura

@Suite(.serialized)
struct PromptPrivacyTests {
    private let container: ModelContainer
    private let profile: UserProfile

    init() throws {
        container = try ModelContainer(
            for: UserProfile.self, ChatMessage.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        profile = UserProfile(name: "Zebulon Testname", age: 31, height: 170, weight: 65)
        OpenAIRecorder.bodies = []
        URLProtocol.registerClass(OpenAIRecorder.self)
    }

    @Test func coachLeavesOutTheName() async throws {
        let service = AIChatbotService(apiKey: "test")
        let prompt = service.generateSystemPrompt(
            userProfile: profile, fastingSessions: [], foodEntries: [], dietPlans: []
        )
        _ = try? await service.sendMessage(userMessage: "Hi", conversationHistory: [], systemPrompt: prompt)

        let body = try #require(OpenAIRecorder.bodies.first)
        #expect(body.contains("Age: 31"))
        #expect(!body.contains("Zebulon"))
    }

    @Test func mealIdeasLeaveOutTheName() async throws {
        await MealRecommendationService(apiKey: "test").generateRecommendation(
            userProfile: profile, recentFoodEntries: [], healthData: nil, waterIntakes: []
        )

        let body = try #require(OpenAIRecorder.bodies.first)
        #expect(body.contains("Age: 31"))
        #expect(!body.contains("Zebulon"))
    }

    // Older versions put the name in the copy of the prompt that "View My Data" saves in the chat.
    @Test func coachDoesNotSendSavedCopiesOfThePrompt() async throws {
        let history = [
            ChatMessage(role: .assistant, content: "Here's everything I know about you:\n\n- Name: Zebulon Testname"),
            ChatMessage(role: .user, content: "How much water should I drink?")
        ]
        _ = try? await AIChatbotService(apiKey: "test").sendMessage(
            userMessage: "Hi", conversationHistory: history, systemPrompt: ""
        )

        let body = try #require(OpenAIRecorder.bodies.first)
        #expect(body.contains("How much water"))
        #expect(!body.contains("Zebulon"))
    }
}

/// Answers requests to OpenAI itself, so nothing leaves the Mac, and keeps their bodies.
private final class OpenAIRecorder: URLProtocol {
    nonisolated(unsafe) static var bodies: [String] = []

    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == "api.openai.com"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        if let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var data = Data()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
                data.append(buffer, count: count)
            }
            Self.bodies.append(String(decoding: data, as: UTF8.self))
        }
        client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
    }

    override func stopLoading() {}
}
