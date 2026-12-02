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

@Observable
final class LocalizationManager {
    static let shared = LocalizationManager()
    private static let key = "app_language"

    var language: AppLanguage {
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

    func eur(_ value: Double, signed: Bool = false) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = 0
        nf.minimumFractionDigits = 0
        nf.locale = language.locale
        let absFormatted = nf.string(from: NSNumber(value: abs(value).rounded())) ?? "\(Int(abs(value).rounded()))"
        if value < -0.5 {
            return "-\(absFormatted) €"
        } else if signed && value > 0.5 {
            return "+\(absFormatted) €"
        } else {
            return "\(absFormatted) €"
        }
    }

    func pct(_ value: Double, decimals: Int = 1, signed: Bool = false) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = decimals
        nf.minimumFractionDigits = decimals
        nf.locale = language.locale
        let formatted = nf.string(from: NSNumber(value: abs(value))) ?? String(format: "%.\(decimals)f", abs(value))
        let space = language == .de ? " " : ""
        if value < -0.001 {
            return "-\(formatted)\(space)%"
        } else if signed && value > 0.001 {
            return "+\(formatted)\(space)%"
        } else {
            return "\(formatted)\(space)%"
        }
    }

    func num(_ value: Double, decimals: Int = 1) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = decimals
        nf.minimumFractionDigits = decimals
        nf.locale = language.locale
        return nf.string(from: NSNumber(value: value)) ?? String(format: "%.\(decimals)f", value)
    }

    func monthShort(_ month: Int) -> String {
        let deMonths = ["", "Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"]
        let enMonths = ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        guard (1...12).contains(month) else { return "" }
        return language == .de ? deMonths[month] : enMonths[month]
    }
}

func L(_ de: String, _ en: String) -> String {
    LocalizationManager.shared.t(de, en)
}

func eur(_ value: Double, signed: Bool = false) -> String {
    LocalizationManager.shared.eur(value, signed: signed)
}

func pct(_ value: Double, decimals: Int = 1, signed: Bool = false) -> String {
    LocalizationManager.shared.pct(value, decimals: decimals, signed: signed)
}
