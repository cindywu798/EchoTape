import SwiftUI

enum TapeMood: String, Codable, CaseIterable, Identifiable {
    case radiant
    case calm
    case reflective
    case energized
    case tender
    case stormy

    var id: String { rawValue }

    var title: LocalizedText {
        switch self {
        case .radiant:
            return LocalizedText(en: "Radiant", zh: "晴朗")
        case .calm:
            return LocalizedText(en: "Calm", zh: "平静")
        case .reflective:
            return LocalizedText(en: "Reflective", zh: "沉思")
        case .energized:
            return LocalizedText(en: "Energized", zh: "燃动")
        case .tender:
            return LocalizedText(en: "Tender", zh: "柔软")
        case .stormy:
            return LocalizedText(en: "Stormy", zh: "阴雨")
        }
    }

    var subtitle: LocalizedText {
        switch self {
        case .radiant:
            return LocalizedText(en: "Warm gratitude & sunlight", zh: "明亮、轻盈与感恩")
        case .calm:
            return LocalizedText(en: "Grounded & unhurried", zh: "松弛、安稳与留白")
        case .reflective:
            return LocalizedText(en: "Quiet inner clarity", zh: "安静内观与深呼吸")
        case .energized:
            return LocalizedText(en: "Creative spark & momentum", zh: "灵感迸发与行动力")
        case .tender:
            return LocalizedText(en: "Soft feelings & care", zh: "细腻、温柔与共情")
        case .stormy:
            return LocalizedText(en: "Heavy clouds passing through", zh: "释怀情绪、允许阴天")
        }
    }

    var sfSymbol: String {
        switch self {
        case .radiant: return "sun.max.fill"
        case .calm: return "leaf.fill"
        case .reflective: return "moon.stars.fill"
        case .energized: return "flame.fill"
        case .tender: return "heart.fill"
        case .stormy: return "cloud.rain.fill"
        }
    }

    var hexValue: UInt {
        switch self {
        case .radiant: return 0xE07A2F
        case .calm: return 0x4D9078
        case .reflective: return 0x7E6BC4
        case .energized: return 0xD95D5D
        case .tender: return 0xC87A88
        case .stormy: return 0x5A7B9E
        }
    }

    var accentColor: Color {
        Color(hex: hexValue)
    }

    var softBackground: Color {
        Color(hex: hexValue, alpha: 0.18)
    }

    var spineLabel: String {
        switch self {
        case .radiant: return "GOLD • 60"
        case .calm: return "SAGE • 60"
        case .reflective: return "NOIR • 90"
        case .energized: return "CHROME • 60"
        case .tender: return "ROSE • 60"
        case .stormy: return "MIST • 90"
        }
    }

    var defaultSentiment: Double {
        switch self {
        case .radiant: return 0.78
        case .calm: return 0.35
        case .reflective: return 0.08
        case .energized: return 0.65
        case .tender: return 0.22
        case .stormy: return -0.58
        }
    }
}

enum FilmFrameStyle: String, Codable, CaseIterable, Identifiable {
    case kodakWarm
    case midnightCassette
    case minimalCream

    var id: String { rawValue }

    var title: LocalizedText {
        switch self {
        case .kodakWarm:
            return LocalizedText(en: "Kodak Warm 35mm", zh: "柯达暖色 35mm")
        case .midnightCassette:
            return LocalizedText(en: "Midnight Cassette", zh: "午夜磁带")
        case .minimalCream:
            return LocalizedText(en: "Minimal Cream", zh: "极简羊皮纸")
        }
    }

    var filmStockCode: String {
        switch self {
        case .kodakWarm: return "ECHO 400 • 35MM"
        case .midnightCassette: return "CrO2 HIGH BIAS • 90"
        case .minimalCream: return "ARCHIVAL • STUDIO"
        }
    }

    var iconName: String {
        switch self {
        case .kodakWarm: return "camera.filters"
        case .midnightCassette: return "recordingtape"
        case .minimalCream: return "doc.richtext"
        }
    }
}
