import SwiftUI
import TFCore

/// Controls for on-device dictation. The keyboard never loads either engine.
struct VoiceHome: View {
    let host: SessionHost
    let models: SpeechModels
    let dictionary: DictionaryStore
    @State private var draft = ""
    @State private var starting = false
    @State private var error = false
    private var locked: Bool { host.modelInUse || starting }
    private var phase: String {
        switch host.status.engine {
        case .unloaded, .loading, .warming: "Подготовка модели"
        case .readyNeuralEngine: "Готово · Neural Engine"
        case .readyCPU: "Готово · CPU"
        case .failed, .noModel: "Модель недоступна"
        }
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Распознавание") {
                    Picker("Модель", selection: Binding(get: { host.usesTiny }, set: {
                        host.selectEngine(tiny: $0, folder: models.multilingual.usableFolder)
                    })) {
                        Text("TinyASR · RU").tag(true)
                        Text("Parakeet v3").tag(false).disabled(models.multilingual.usableFolder == nil)
                    }.pickerStyle(.segmented).disabled(locked)
                    Text(phase).foregroundStyle(.secondary)
                    if host.status.engine == .failed {
                        Button("Повторить загрузку") { host.prepareEngine() }
                    }
                    switch models.multilingual.phase {
                    case .missing, .failed:
                        Button("Загрузить Parakeet v3 по Wi-Fi · около 484 МБ") {
                            models.chooseLanguage(models.multilingual)
                        }.disabled(locked)
                    case .downloading(let done, let total):
                        ProgressView(value: Double(done), total: Double(max(1, total)))
                        Button("Отменить загрузку") { models.multilingual.cancel() }
                    case .ready: Text("Обе модели доступны офлайн").font(.footnote)
                    }
                    NavigationLink("Словарь") { DictionaryView(dictionary: dictionary, language: host.language) }
                    Toggle("Написание IT-терминов", isOn: Binding(get: { host.techTerms }, set: { host.techTerms = $0 })).disabled(locked)
                }
                Section {
                    Toggle("Выключать микрофон после фразы", isOn: Binding(get: { host.quickStop }, set: {
                        host.quickStop = $0
                        if $0 { host.endSession() }
                    })).disabled(locked)
                    if host.status.session != .off {
                        Button("Завершить сеанс", role: .destructive) { host.endSession() }
                    } else {
                        Button("Включить микрофон для клавиатуры") {
                            starting = true
                            Task {
                                let ok = await host.startIdleSession()
                                error = !ok
                                starting = false
                            }
                        }.disabled(locked || !host.hasModel)
                    }
                    if error { Text("Проверьте доступ к микрофону и выбранную модель.") }
                } footer: {
                    Text("После включения откройте нужное приложение. В режиме ожидания микрофон активен до 30 секунд после фразы. Аудио и история фраз не сохраняются. Для вставки текст временно записывается в общую папку клавиатуры.")
                }
                Section("Проверка клавиатуры") {
                    Text("Настройки → Основные → Клавиатура → Клавиатуры. Добавьте VoiceType и разрешите полный доступ. Переключитесь через глобус и нажмите микрофон.")
                    TextField("Попробуйте продиктовать фразу", text: $draft, axis: .vertical)
                    Button("Очистить поле") { draft = "" }
                }
            }.navigationTitle("VoiceType")
        }
    }
}
