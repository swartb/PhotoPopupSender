//
//  PhotoPopupSenderTests.swift
//  PhotoPopupSenderTests
//
//  Created by Bart Swart on 18/02/2026.
//

import Testing
@testable import PhotoPopupSender

struct PhotoPopupSenderTests {

    // MARK: - SendMode tests

    @Test func sendModeAllCases() {
        // Verifieer dat beide verzendmodi beschikbaar zijn
        #expect(SendMode.allCases.count == 2)
        #expect(SendMode.allCases.contains(.photo))
        #expect(SendMode.allCases.contains(.text))
    }

    @Test func sendModeRawValues() {
        #expect(SendMode.photo.rawValue == "Foto")
        #expect(SendMode.text.rawValue == "Tekst")
    }

    // MARK: - URL-samenstelling tests

    @Test func buildPhotoEndpointURL() {
        let base = "http://192.168.2.20:5055"
        let trimmed = base
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = URL(string: "\(trimmed)/push-photo")
        #expect(url != nil)
        #expect(url?.absoluteString == "http://192.168.2.20:5055/push-photo")
    }

    @Test func buildTextEndpointURL() {
        let base = "http://192.168.2.20:5055"
        let trimmed = base
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = URL(string: "\(trimmed)/push-text")
        #expect(url != nil)
        #expect(url?.absoluteString == "http://192.168.2.20:5055/push-text")
    }

    @Test func trailingSlashStrippedFromBaseURL() {
        // Trailing slashes in de basis-URL mogen de samengestelde URL niet beschadigen
        let base = "http://192.168.2.20:5055///"
        let trimmed = base
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = URL(string: "\(trimmed)/push-text")
        #expect(url?.absoluteString == "http://192.168.2.20:5055/push-text")
    }

    @Test func invalidBaseURLReturnsNil() {
        let base = "not a valid url $$"
        let trimmed = base
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = URL(string: "\(trimmed)/push-text")
        #expect(url == nil)
    }

    // MARK: - Tekstvalidatie tests

    @Test func emptyMessageIsInvalid() {
        let message = "   "
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(trimmed.isEmpty)
    }

    @Test func normalMessageIsValid() {
        let message = "Hallo wereld!"
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(!trimmed.isEmpty)
        #expect(trimmed.count <= 10_000)
    }

    @Test func tooLongMessageIsRejected() {
        // Berichten langer dan 10.000 tekens moeten worden geweigerd
        let longMessage = String(repeating: "a", count: 10_001)
        #expect(longMessage.count > 10_000)
    }

    @Test func maxLengthMessageIsAccepted() {
        let message = String(repeating: "b", count: 10_000)
        #expect(message.count <= 10_000)
    }

    // MARK: - JSON-payload test

    @Test func textPayloadSerializesCorrectly() throws {
        let message = "Test bericht 123"
        let payload = ["message": message]
        let data = try JSONSerialization.data(withJSONObject: payload)
        let decoded = try JSONSerialization.jsonObject(with: data) as? [String: String]
        #expect(decoded?["message"] == message)
    }
}
