import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case en
    case zh

    var id: String { rawValue }

    var speechLocaleIdentifier: String {
        switch self {
        case .en: return "en-US"
        case .zh: return "zh-CN"
        }
    }

    var shortCode: String {
        switch self {
        case .en: return "EN"
        case .zh: return "中"
        }
    }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .zh: return "简体中文"
        }
    }

    var toggled: AppLanguage {
        self == .en ? .zh : .en
    }
}

struct LocalizedText: Codable, Hashable {
    let en: String
    let zh: String

    func value(_ lang: AppLanguage) -> String {
        switch lang {
        case .en: return en
        case .zh: return zh
        }
    }
}

func L(_ en: String, _ zh: String, lang: AppLanguage) -> String {
    lang == .en ? en : zh
}
