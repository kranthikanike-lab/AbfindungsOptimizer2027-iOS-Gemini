import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case de = "de"
    case en = "en"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .de: return "Deutsch"
        case .en: return "English"
        }
    }

    var locale: Locale {
        switch self {
        case .de: return Locale(identifier: "de_DE")
        case .en: return Locale(identifier: "en_US")
        }
    }
}

final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()
    private static let key = "app_language"

    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.key)
        }
    }

    init() {
        // German is always the primary default on first launch.
        if let saved = UserDefaults.standard.string(forKey: Self.key),
           let lang = AppLanguage(rawValue: saved) {
            self.language = lang
        } else {
            self.language = .de
            UserDefaults.standard.set(AppLanguage.de.rawValue, forKey: Self.key)
        }
    }

    var isGerman: Bool { language == .de }

    func t(_ de: String, _ en: String) -> String {
        language == .de ? de : en
    }

    func monthNames() -> [String] {
        language == .de
            ? ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]
            : ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    }
}

func L(_ de: String, _ en: String) -> String {
    LocalizationManager.shared.t(de, en)
}

func eur(_ value: Double, showPlus: Bool = false) -> String {
    let nf = NumberFormatter()
    nf.numberStyle = .decimal
    nf.locale = LocalizationManager.shared.language.locale
    nf.maximumFractionDigits = 0
    let absStr = nf.string(from: NSNumber(value: abs(value).rounded())) ?? "0"
    if value < -0.5 { return "-\(absStr) €" }
    if showPlus && value > 0.5 { return "+\(absStr) €" }
    return "\(absStr) €"
}

func pct(_ value: Double) -> String {
    let nf = NumberFormatter()
    nf.numberStyle = .decimal
    nf.locale = LocalizationManager.shared.language.locale
    nf.minimumFractionDigits = 1
    nf.maximumFractionDigits = 1
    let str = nf.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
    return LocalizationManager.shared.isGerman ? "\(str) %" : "\(str)%"
}

func dec1(_ value: Double) -> String {
    let nf = NumberFormatter()
    nf.numberStyle = .decimal
    nf.locale = LocalizationManager.shared.language.locale
    nf.minimumFractionDigits = 1
    nf.maximumFractionDigits = 1
    return nf.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
}

func dec2(_ value: Double) -> String {
    let nf = NumberFormatter()
    nf.numberStyle = .decimal
    nf.locale = LocalizationManager.shared.language.locale
    nf.minimumFractionDigits = 2
    nf.maximumFractionDigits = 2
    return nf.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
}
