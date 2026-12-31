import Foundation
import Testing
import TFCore
@testable import ThumbFree

@MainActor @Suite(.serialized) final class VoiceTests {
    @Test func spelling() {
        #expect(Terms.apply("Запусти кодекс и проверь тесты.") == "Запусти Codex и проверь тесты.")
        #expect(Terms.apply("Гражданский кодекс") == "Гражданский кодекс")
        #expect(Terms.apply("Не обнови версию 3.7") == "Не обнови версию 3.7")
        #expect(Terms.apply("С Кейклоком и Джирой") == "С Keycloak и Jira")
    }

    @Test func engine() async throws {
        let engine = TinyEngine()
        try await engine.prepare()
        let silence = try await engine.recognize(Array(repeating: 0, count: 16000))
        #expect(silence.isEmpty)
    }

    @Test func privateTake() async throws {
        let fixture = try SessionHostTests()
        let host = fixture.host { try fixture.jfk() }
        host.configureVoiceType()
        host.quickStop = true
        var output = ""
        host.deliverInApp = { output = $0 }
        let id = try await fixture.tapTake(host) { host.recordedMs >= 2000 }
        try await waitUntil { host.status.take == .idle }
        #expect(!output.isEmpty)
        #expect(!host.status.micOn)
        #expect(host.status.session == .off)
        #expect(!FileManager.default.fileExists(atPath: fixture.history.folder(for: id).path))
        #expect(try fixture.shared.outbox().isEmpty)
    }

    @Test func switchModels() {
        let t = Transcriber(.tiny(TinyEngine()))
        #expect(t.language == "ru")
        t.replace(with: .parakeet(nil))
        #expect(!t.hasModel)
        t.replace(with: .tiny(TinyEngine()))
        #expect(t.hasModel)
    }
}
