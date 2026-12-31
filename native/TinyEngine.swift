import Foundation
import CTinyASR

/// Owns one TinyASR model. Only TinyEngine uses its pointer.
private final class Model {
    let handle: OpaquePointer
    init(_ url: URL, _ vad: URL) throws {
        var error = [CChar](repeating: 0, count: 512)
        guard tinyasr_version() == 10,
              let ptr = tinyasr_load_file(url.path, vad.path, &error, 512)
        else { throw TinyEngine.Failure.load }
        handle = ptr
    }
    deinit { tinyasr_free(handle) }
}

/// Serial adapter for mono 16 kHz Float32 blocks from ThumbFree.
actor TinyEngine {
    enum Failure: Error { case load, session, invalidAudio }
    private struct Word: Decodable { let text: String }
    private var model: Model?
    func prepare() throws {
        if model == nil {
            guard let url = Bundle.main.url(forResource: "en-ru-uk", withExtension: "tzf"),
                  let vad = Bundle.main.url(forResource: "silero_vad", withExtension: "onnx") else { throw Failure.load }
            model = try Model(url, vad)
        }
    }

    func recognize(_ pcm: [Float], hints: String = "") throws -> String {
        try Task.checkCancellation()
        guard !pcm.isEmpty else { return "" }
        guard pcm.allSatisfy({ $0.isFinite }) else { throw Failure.invalidAudio }
        try prepare()
        var error = [CChar](repeating: 0, count: 512)
        guard let model, let file = tinyasr_file_new(model.handle, "ru", 4, &error, 512)
        else { throw Failure.session }
        defer { tinyasr_file_free(file) }
        if !hints.isEmpty { tinyasr_file_set_context(file, hints, nil, nil, 1.5) }
        var words = [String]()
        func drain() throws {
            while let json = tinyasr_file_next(file) {
                try Task.checkCancellation()
                let result = try JSONDecoder().decode([Word].self, from: Data(String(cString: json).utf8))
                words += result.map(\.text)
            }
        }
        try pcm.withUnsafeBufferPointer { buf in
            guard let p = buf.baseAddress else { return }
            for i in stride(from: 0, to: buf.count, by: 3200) {
                try Task.checkCancellation()
                tinyasr_file_push(file, p.advanced(by: i), min(3200, buf.count-i))
                try drain()
            }
        }
        tinyasr_file_finish(file)
        try drain()
        return words.joined(separator: " ")
    }
}
