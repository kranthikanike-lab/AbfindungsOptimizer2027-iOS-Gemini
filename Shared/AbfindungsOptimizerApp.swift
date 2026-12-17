import SwiftUI
import Charts
import UIKit
import LocalAuthentication

// MARK: - App Config (Guideline 2.1 Safe Free v1.0 Flag)

enum AppConfig {
    /// Compile-time Free v1.0 vs. Pro switch.
    /// Leave `PRO_ENABLED` unset for Free v1.0 App Store builds (dormant Pro UI is excluded from the binary).
    /// Pass `PRO_ENABLED` in Xcode Active Compilation Conditions or GitHub Actions `xcodebuild` for Pro builds.
    #if PRO_ENABLED
    static let enableProModules: Bool = true
    #else
    static let enableProModules: Bool = false
    #endif
    static let appVersion: String = "v27.4.12"
}

// MARK: - App Entry Point (Every Fresh App Launch Disclaimer + Biometric Lock Gate)

@main
struct AbfindungsOptimizerApp: App {
    @StateObject private var engine = TaxEngineHost()
    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var showLaunchDisclaimer: Bool = true
    @AppStorage("biometric_lock_enabled") private var biometricLockEnabled: Bool = false
    @State private var isUnlocked: Bool = false
    @State private var didBootSession: Bool = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                MainTabContainerView()
                    .environmentObject(engine)
                    .environment(\.locale, loc.language.locale)
                    .blur(radius: (biometricLockEnabled && !isUnlocked) ? 14 : 0)
                    .allowsHitTesting(!biometricLockEnabled || isUnlocked)

                if biometricLockEnabled && !isUnlocked {
                    BiometricLockOverlay(isUnlocked: $isUnlocked)
                        .transition(.opacity)
                }
            }
            .onAppear {
                if !didBootSession {
                    didBootSession = true
                    showLaunchDisclaimer = true
                    isUnlocked = !biometricLockEnabled
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background && biometricLockEnabled {
                    isUnlocked = false
                }
            }
            .sheet(isPresented: $showLaunchDisclaimer) {
                FirstLaunchDisclaimerModal(accepted: Binding(
                    get: { !showLaunchDisclaimer },
                    set: { if $0 { showLaunchDisclaimer = false } }
                ))
                .interactiveDismissDisabled(true)
            }
        }
    }
}

// MARK: - Haptics & Adaptive Severance Curve

private func triggerLightHaptic() {
    let gen = UIImpactFeedbackGenerator(style: .light)
    gen.impactOccurred()
}

private func compactK(_ value: Double, showPlus: Bool = false) -> String {
    let absVal = abs(value)
    let sign: String = value < -0.5 ? "−" : (showPlus && value > 0.5 ? "+" : "")
    if absVal < 1_000 {
        return "\(sign)\(Int(absVal.rounded()))"
    }
    let k = absVal / 1_000.0
    if k >= 100.0 {
        return "\(sign)\(Int(k.rounded()))k"
    }
    let rounded1 = (k * 10.0).rounded() / 10.0
    if abs(rounded1 - rounded1.rounded()) < 0.05 {
        return "\(sign)\(Int(rounded1.rounded()))k"
    }
    let dec = dec1(rounded1)
    return "\(sign)\(dec)k"
}

private enum AdaptiveAbfindungCurve {
    // 0...50 -> 10k...200k (5k steps)
    // 50...80 -> 200k...500k (10k steps)
    // 80...100 -> 500k...1M (25k steps)
    static func position(for amount: Double) -> Double {
        let clamped = min(1_000_000, max(10_000, amount))
        if clamped <= 200_000 {
            return ((clamped - 10_000) / 190_000.0) * 50.0
        } else if clamped <= 500_000 {
            return 50.0 + ((clamped - 200_000) / 300_000.0) * 30.0
        } else {
            return 80.0 + ((clamped - 500_000) / 500_000.0) * 20.0
        }
    }

    static func amount(for position: Double) -> Double {
        let p = min(100.0, max(0.0, position))
        if p <= 50.0 {
            let raw = 10_000 + (p / 50.0) * 190_000.0
            return min(200_000, max(10_000, (raw / 5_000.0).rounded() * 5_000.0))
        } else if p <= 80.0 {
            let raw = 200_000 + ((p - 50.0) / 30.0) * 300_000.0
            return min(500_000, max(200_000, (raw / 10_000.0).rounded() * 10_000.0))
        } else {
            let raw = 500_000 + ((p - 80.0) / 20.0) * 500_000.0
            return min(1_000_000, max(500_000, (raw / 25_000.0).rounded() * 25_000.0))
        }
    }
}

private struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Domain Models

enum IPadSidebarPane: String, CaseIterable, Identifiable {
    case eingaben = "Inputs"
    case steuer = "Tax Levers"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .eingaben: return L("Eingaben", "Inputs")
        case .steuer: return L("Steuer-Hebel", "Tax Levers")
        }
    }
}

enum IPadDetailPane: String, CaseIterable, Identifiable {
    case ergebnis = "Results"
    case reichweite = "Runway"
    case jobSwitch = "Job-Switch"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .ergebnis: return L("Ergebnis", "Results")
        case .reichweite: return L("Reichweite", "Runway")
        case .jobSwitch: return L("Gehalts-Switch", "Job-Switch")
        }
    }

    var tabIndexForGuide: Int {
        switch self {
        case .ergebnis: return 2
        case .reichweite: return 3
        case .jobSwitch: return 4
        }
    }

    var infoTopic: StatutoryTopic? {
        switch self {
        case .ergebnis: return nil
        case .reichweite: return .reichweiteOverview
        case .jobSwitch: return .jobSwitchOverview
        }
    }
}

enum PreExitGkvStatus: String, CaseIterable, Identifiable, Codable {
    case pflicht = "Mandatory GKV"
    case freiwillig = "Voluntary GKV"
    case pkv = "Private (PKV)"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pflicht: return L("Pflicht GKV", "Mandatory GKV")
        case .freiwillig: return L("Freiwillig GKV", "Voluntary GKV")
        case .pkv: return L("Privat (PKV)", "Private (PKV)")
        }
    }

    var canPrepayKV: Bool { self == .freiwillig || self == .pkv }
    var canUseSkonto: Bool { self == .pkv }
}

enum PostAlg1GkvMode: String, CaseIterable, Identifiable, Codable {
    case mindestbeitrag = "Minimum (~280 €/mo)"
    case familienversicherung = "Family (0 €/mo)"
    case individuell = "Custom"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mindestbeitrag: return L("Mindest ~280 €", "Min ~280 €")
        case .familienversicherung: return L("Familie 0 €", "Family 0 €")
        case .individuell: return L("Individuell", "Custom")
        }
    }
}

enum TaxLeverKind: String, CaseIterable, Identifiable, Codable, Hashable {
    case bav = "bav"
    case ruerup = "ruerup"
    case drv = "drv"
    case pvIab = "pvIab"
    case kvPrepay = "kvPrepay"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .bav: return "bAV"
        case .ruerup: return "Rürup"
        case .drv: return "DRV"
        case .pvIab: return "PV-IAB"
        case .kvPrepay: return "KV/PV"
        }
    }

    var baseColor: Color {
        switch self {
        case .bav: return .blue
        case .ruerup: return .indigo
        case .drv: return .teal
        case .pvIab: return .green
        case .kvPrepay: return .mint
        }
    }

    var infoTopic: StatutoryTopic {
        switch self {
        case .bav: return .bav63
        case .ruerup: return .ruerup10
        case .drv: return .drvV0210
        case .pvIab: return .pvIab7g
        case .kvPrepay: return .kvPrepayment10
        }
    }
}

enum SolverMode: String, CaseIterable, Identifiable, Codable {
    case manual = "Manual"
    case liquidity = "Liquidity"
    case optimal = "Optimal Net"
    case retirement = "Retirement"
    case custom = "Custom Priority"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .manual: return L("Manuell", "Manual")
        case .liquidity: return L("Liquidität", "Liquidity")
        case .optimal: return L("Optimal-Netto", "Optimal Net")
        case .retirement: return L("Altersvorsorge", "Retirement")
        case .custom: return L("Eigene Priorität", "Custom Priority")
        }
    }

    var icon: String {
        switch self {
        case .manual: return "slider.horizontal.3"
        case .liquidity: return "banknote.fill"
        case .optimal: return "sparkles"
        case .retirement: return "shield.lefthalf.filled"
        case .custom: return "arrow.up.arrow.down.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .manual: return .blue
        case .liquidity: return .green
        case .optimal: return .purple
        case .retirement: return .teal
        case .custom: return .indigo
        }
    }

    var shortHint: String {
        switch self {
        case .manual:
            return L("Volle manuelle Kontrolle über alle 5 Steuer-Hebel.", "Full manual control over all 5 tax levers.")
        case .liquidity:
            return L("Max. Bank-Cash ohne Rentenbindung: KV/PV zuerst (wenn zulässig), Rest mit Rürup-Sweet-Spot.", "Max bank cash, zero pension lock-up: KV/PV first (if eligible), remaining gap via Rürup Sweet-Spot.")
        case .optimal:
            return L("Maximiert bAV, KV/PV (wenn zulässig), Rürup & PV-IAB (§ 7g) für das Rest-zvE.", "Maximizes bAV, KV/PV (if eligible), Rürup & PV-IAB (§ 7g) for remaining base income.")
        case .retirement:
            return L("Maximiert bAV, 30.000 € DRV V0210, KV/PV (wenn zulässig) & Rürup — mit 0 € PV-IAB.", "Maximizes bAV, 30,000 € DRV V0210, KV/PV (if eligible) & Rürup — with 0 € PV-IAB.")
        case .custom:
            return L("Arbeitet Ihre 5 verschiebbaren Steuer-Karten exakt von #1 bis #5 ab.", "Allocates strictly in your movable 5-card order (#1 → #5).")
        }
    }
}

enum ChurchTaxOption: Double, CaseIterable, Identifiable, Codable {
    case none = 0.0
    case byBw = 0.08
    case other = 0.09
    var id: Double { rawValue }

    var shortLabel: String {
        switch self {
        case .none: return "0%"
        case .byBw: return "8% BY/BW"
        case .other: return "9%"
        }
    }
}

enum ChartStrategyFilter: String, CaseIterable, Identifiable {
    case both = "Both"
    case standard = "Standard"
    case sprinter = "Sprinter"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .both: return L("Beide", "Both")
        case .standard: return "Standard"
        case .sprinter: return "Sprinter"
        }
    }
}

struct PDFExportOptions {
    var includeReichweite: Bool = true
    var includeJobSwitch: Bool = true
}

struct SavedScenario: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var savedAt: Date
    var input: SimulationInput
    var sofortNetto2027: Double
    var finanzamtRefundOct2028: Double
    var barNettoAbfindung: Double
    var vorsorgeTotalBrutto: Double
    var standardRunwayMonths: Double
    var sprinterRunwayMonths: Double
    var breakEvenYearStandard: Double?
    var breakEvenYearSprinter: Double?
}

struct SimulationInput: Codable, Equatable {
    // Section A: Basis & Severance
    var altesMonatsgehalt: Double = 7_500
    var fristMonate: Int = 5
    var bruttoAbfindung: Double = 150_000
    var agFiktivGehalt: Double = 0
    var payoutMonth2027: Int = 4
    var neuesGehalt2027: Double = 0
    var newJobStartMonth2027: Int = 0
    var newJobMonthlyGross: Double = 6_500
    var claimAlg1In2027: Bool = true
    var extraWerbungskosten2027: Double = 0

    // Family, Tax & GKV
    var isSplitting: Bool = false
    var partnerGehalt2027: Double = 0
    var kinderZahl: Double = 0.0
    var churchRate: Double = 0.0
    var churchTaxPartialRemission: Bool = false
    var kvZusatzbeitragPct: Double = 2.9
    var preExitGkv: PreExitGkvStatus = .pflicht

    // Sprinter Option
    var turboEnabled: Bool = false
    var turboFaktor: Double = 1.5
    var includeAlg1Loss: Bool = true

    // Section B: Tax Optimization Levers (5 Levers)
    var taxOptimizationEnabled: Bool = false
    var solverMode: SolverMode = .manual
    var leverOrder: [TaxLeverKind] = [.kvPrepay, .bav, .ruerup, .drv, .pvIab]
    var bavServiceYears: Int = 10
    var bavAlreadyUsed2027: Double = 0
    var bavAmount: Double = 0
    var drvV0210Amount: Double = 0
    var ruerupAmount: Double = 0
    var pvIabPurchase: Double = 0
    var kvPrepayYears: Int = 0
    var kvPrepayMonths: Int = 0
    var pkvPrepayDiscountPct: Double = 3.0

    // Section C: Runway
    var monthlyExpenses: Double = 3_500
    var upfrontSpend2027: Double = 0
    var alg1ClaimMonths: Int = 12
    var postAlg1GkvMode: PostAlg1GkvMode = .mindestbeitrag
    var customPostGkvMonthly: Double = 280
    var gkvExtraRentalMonthly: Double = 0
    var gkvExtraCapitalYieldMonthly: Double = 0
    var gkvExtraOtherIncomeMonthly: Double = 0
    var gkvExtraPrivateSalesMonthly: Double = 0
    var realReturnPct: Double = 0.0
    var includeSalarySurplus: Bool = true

    // Section D: Job-Switch / Break-Even (used when newJobStartMonth2027 == 0)
    var switchNewAnnualGross: Double = 65_000
    var switchStartDelayMonths: Int = 3
    var switchAnnualGrowthPct: Double = 2.5

    var alg1SatzPct: Double { kinderZahl > 0 ? 67.0 : 60.0 }
    var hasSyncedNewJob2027: Bool { newJobStartMonth2027 >= 2 && newJobStartMonth2027 <= 12 }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        altesMonatsgehalt = try c.decodeIfPresent(Double.self, forKey: .altesMonatsgehalt) ?? 7_500
        fristMonate = try c.decodeIfPresent(Int.self, forKey: .fristMonate) ?? 5
        bruttoAbfindung = try c.decodeIfPresent(Double.self, forKey: .bruttoAbfindung) ?? 150_000
        agFiktivGehalt = try c.decodeIfPresent(Double.self, forKey: .agFiktivGehalt) ?? 0
        payoutMonth2027 = try c.decodeIfPresent(Int.self, forKey: .payoutMonth2027) ?? 4
        neuesGehalt2027 = try c.decodeIfPresent(Double.self, forKey: .neuesGehalt2027) ?? 0
        newJobStartMonth2027 = try c.decodeIfPresent(Int.self, forKey: .newJobStartMonth2027) ?? 0
        newJobMonthlyGross = try c.decodeIfPresent(Double.self, forKey: .newJobMonthlyGross) ?? 6_500
        claimAlg1In2027 = try c.decodeIfPresent(Bool.self, forKey: .claimAlg1In2027) ?? true
        extraWerbungskosten2027 = try c.decodeIfPresent(Double.self, forKey: .extraWerbungskosten2027) ?? 0

        isSplitting = try c.decodeIfPresent(Bool.self, forKey: .isSplitting) ?? false
        partnerGehalt2027 = try c.decodeIfPresent(Double.self, forKey: .partnerGehalt2027) ?? 0
        kinderZahl = try c.decodeIfPresent(Double.self, forKey: .kinderZahl) ?? 0.0
        churchRate = try c.decodeIfPresent(Double.self, forKey: .churchRate) ?? 0.0
        churchTaxPartialRemission = try c.decodeIfPresent(Bool.self, forKey: .churchTaxPartialRemission) ?? false
        kvZusatzbeitragPct = try c.decodeIfPresent(Double.self, forKey: .kvZusatzbeitragPct) ?? 2.9
        preExitGkv = try c.decodeIfPresent(PreExitGkvStatus.self, forKey: .preExitGkv) ?? .pflicht

        turboEnabled = try c.decodeIfPresent(Bool.self, forKey: .turboEnabled) ?? false
        turboFaktor = try c.decodeIfPresent(Double.self, forKey: .turboFaktor) ?? 1.5
        includeAlg1Loss = try c.decodeIfPresent(Bool.self, forKey: .includeAlg1Loss) ?? true

        taxOptimizationEnabled = try c.decodeIfPresent(Bool.self, forKey: .taxOptimizationEnabled) ?? false
        solverMode = try c.decodeIfPresent(SolverMode.self, forKey: .solverMode) ?? .manual
        leverOrder = try c.decodeIfPresent([TaxLeverKind].self, forKey: .leverOrder) ?? [.kvPrepay, .bav, .ruerup, .drv, .pvIab]
        bavServiceYears = try c.decodeIfPresent(Int.self, forKey: .bavServiceYears) ?? 10
        bavAlreadyUsed2027 = try c.decodeIfPresent(Double.self, forKey: .bavAlreadyUsed2027) ?? 0
        bavAmount = try c.decodeIfPresent(Double.self, forKey: .bavAmount) ?? 0
        drvV0210Amount = try c.decodeIfPresent(Double.self, forKey: .drvV0210Amount) ?? 0
        ruerupAmount = try c.decodeIfPresent(Double.self, forKey: .ruerupAmount) ?? 0
        pvIabPurchase = try c.decodeIfPresent(Double.self, forKey: .pvIabPurchase) ?? 0
        kvPrepayYears = try c.decodeIfPresent(Int.self, forKey: .kvPrepayYears) ?? 0
        kvPrepayMonths = try c.decodeIfPresent(Int.self, forKey: .kvPrepayMonths) ?? (kvPrepayYears * 12)
        pkvPrepayDiscountPct = try c.decodeIfPresent(Double.self, forKey: .pkvPrepayDiscountPct) ?? 3.0

        monthlyExpenses = try c.decodeIfPresent(Double.self, forKey: .monthlyExpenses) ?? 3_500
        upfrontSpend2027 = try c.decodeIfPresent(Double.self, forKey: .upfrontSpend2027) ?? 0
        alg1ClaimMonths = try c.decodeIfPresent(Int.self, forKey: .alg1ClaimMonths) ?? 12
        postAlg1GkvMode = try c.decodeIfPresent(PostAlg1GkvMode.self, forKey: .postAlg1GkvMode) ?? .mindestbeitrag
        customPostGkvMonthly = try c.decodeIfPresent(Double.self, forKey: .customPostGkvMonthly) ?? 280
        gkvExtraRentalMonthly = try c.decodeIfPresent(Double.self, forKey: .gkvExtraRentalMonthly) ?? 0
        gkvExtraCapitalYieldMonthly = try c.decodeIfPresent(Double.self, forKey: .gkvExtraCapitalYieldMonthly) ?? 0
        gkvExtraOtherIncomeMonthly = try c.decodeIfPresent(Double.self, forKey: .gkvExtraOtherIncomeMonthly) ?? 0
        gkvExtraPrivateSalesMonthly = try c.decodeIfPresent(Double.self, forKey: .gkvExtraPrivateSalesMonthly) ?? 0
        realReturnPct = try c.decodeIfPresent(Double.self, forKey: .realReturnPct) ?? 0.0
        includeSalarySurplus = try c.decodeIfPresent(Bool.self, forKey: .includeSalarySurplus) ?? true

        switchNewAnnualGross = try c.decodeIfPresent(Double.self, forKey: .switchNewAnnualGross) ?? 65_000
        switchStartDelayMonths = try c.decodeIfPresent(Int.self, forKey: .switchStartDelayMonths) ?? 3
        switchAnnualGrowthPct = try c.decodeIfPresent(Double.self, forKey: .switchAnnualGrowthPct) ?? 2.5
    }
}

struct WaterfallStep: Identifiable {
    let id = UUID()
    let label: String
    let start: Double
    let end: Double
    let delta: Double
    let runningTotal: Double
    let isTotal: Bool
}

struct RunwayPhaseBar: Identifiable {
    let id = UUID()
    let strategy: String
    let phase: String
    let startMonth: Double
    let endMonth: Double
    let isLast: Bool
    let endDateLabel: String

    var duration: Double { max(0, endMonth - startMonth) }
}

struct DualSeriesPoint: Identifiable {
    let id = UUID()
    let x: Double
    let label: String
    let standardVal: Double
    let sprinterVal: Double

    var sharedPositive: Double {
        (standardVal > 0 && sprinterVal > 0) ? min(standardVal, sprinterVal) : 0
    }
    var sprinterAheadLow: Double { min(standardVal, sprinterVal) }
    var sprinterAheadHigh: Double { sprinterVal > standardVal ? sprinterVal : min(standardVal, sprinterVal) }
    var standardAheadLow: Double { min(standardVal, sprinterVal) }
    var standardAheadHigh: Double { standardVal > sprinterVal ? standardVal : min(standardVal, sprinterVal) }
}

struct LeverTaxSavingBar: Identifiable {
    let id: TaxLeverKind
    let lever: TaxLeverKind
    let spendEur: Double
    /// Tax savings achievable in a normal 12-month nominal salary year (without severance).
    let normalYearTaxSaved: Double
    /// Actual final tax savings achieved in the 2027 severance year (§ 34 Fünftelregelung).
    let totalSeveranceYearSaved: Double
    /// Optional PKV prepayment discount (Skonto).
    let skontoEur: Double

    /// Muted left portion of the bar: normal-year baseline (capped at actual severance-year saving if smaller).
    var mutedBaselineBarEur: Double { min(max(0, normalYearTaxSaved), max(0, totalSeveranceYearSaved)) }
    /// Bright right accent of the bar: extra tax savings unlocked solely by the severance year / § 34 Fünftelregelung.
    var brightSeveranceExtraEur: Double { max(0, totalSeveranceYearSaved - normalYearTaxSaved) }
    /// Signed delta vs. a normal year (negative if e.g. small bAV saves less in a low-tax severance year due to secondary 1/5 effect).
    var extraDeltaVsNormal: Double { totalSeveranceYearSaved - normalYearTaxSaved }

    var effectiveReturnPct: Double {
        guard spendEur > 1 else { return 0 }
        return (totalSeveranceYearSaved + skontoEur) / spendEur * 100.0
    }
}

struct MarginalSeverancePoint: Identifiable {
    let id: Int
    let extraGross: Double
    let label: String
    let netGain: Double
    let extraTax: Double
    let marginalTaxRatePct: Double
}

struct SimulationResult {
    // 2027 Gross, ALG-1 (§ 32b) & Net Salary Breakdown
    var oldJobMonths2027: Int = 0
    var oldJobGross2027: Double = 0
    var newJobMonths2027: Int = 0
    var newJobGross2027: Double = 0
    var alg1Months2027: Int = 0
    var alg1Ersatzleistung2027: Double = 0
    var progressionRatePct2027: Double = 0
    var totalGross2027: Double = 0
    var salarySocialAndTaxPaid2027: Double = 0
    var salaryLohnsteuerRefund2028: Double = 0
    var netSalary2027: Double = 0
    var effectiveAgFiktiv: Double = 0
    var isAgFiktivAutoDefault: Bool = true

    // Core KPIs & Table 1 / 2 / 3 / 4 Fields
    var effectiveAbfindung: Double = 0
    var sprinterBonusGross: Double = 0
    var barBruttoVorSteuer: Double = 0
    var sofortNetto2027: Double = 0
    var upfrontPayrollEst: Double = 0
    var upfrontPayrollChurch: Double = 0
    var upfrontPayrollSoli: Double = 0
    var upfrontPayrollTax: Double = 0
    var upfrontTaxRatePct: Double = 0
    var finanzamtRefundOct2028: Double = 0
    var barNettoAbfindung: Double = 0
    var optimalNettoTotal: Double = 0
    var vorsorgeTotalBrutto: Double = 0
    var finalAbfEst: Double = 0
    var finalAbfChurch: Double = 0
    var finalAbfSoli: Double = 0
    var totalTaxFinal: Double = 0
    var finalTaxRatePct: Double = 0
    var ruhensGkvTotal: Double = 0
    var kontoCashEnd2027: Double = 0
    var endLiquidity2028: Double = 0
    var kinderBenefitNet: Double = 0
    var kinderFreibetragWon: Bool = false
    var churchTaxRemissionSaved: Double = 0
    var werbungskostenSaved: Double = 0
    var marginalNext10kNet: Double = 0
    var marginalNext10kTaxRatePct: Double = 0

    // Effective Levers & Savings (5 Levers)
    var solvedBav: Double = 0
    var solvedDrv: Double = 0
    var solvedRuerup: Double = 0
    var solvedPvPurchase: Double = 0
    var solvedKvYears: Int = 0
    var solvedKvMonths: Int = 0
    var kvSweetSpotMonths: Int = 0
    var kvSweetSpotCashOut: Double = 0
    var leverBars: [LeverTaxSavingBar] = []

    var kvPrepayMonthlyBase: Double = 0
    var kvPrepayGrossBeforeDiscount: Double = 0
    var kvPrepayDiscountEur: Double = 0
    var kvPrepayCashOut2027: Double = 0
    var kvPrepayDeductibleAmount: Double = 0
    var kvPrepayTaxSavings: Double = 0
    var kvPrepayTotalBenefitPct: Double = 0

    var bavSavings: Double = 0
    var bavSavingsPct: Double = 0
    var bavMaxCapSavings: Double = 0
    var bavMaxCapPct: Double = 0

    var drvSavings: Double = 0
    var drvSavingsPct: Double = 0
    var ruerupSavings: Double = 0
    var ruerupSavingsPct: Double = 0
    var iabSavings: Double = 0
    var iabSavingsPct: Double = 0

    var totalLeverSavings: Double {
        bavSavings + ruerupSavings + drvSavings + iabSavings + kvPrepayTaxSavings + kvPrepayDiscountEur
    }

    var ruerupMaxCap: Double = 32_308
    var ruerupCapRemaining: Double = 32_308
    var ruerupSweetSpot: Double = 0
    var iabSweetSpotPurchase: Double = 0
    var partnerSplittingBreakEvenMax: Double = 0
    var splittingAdvantageEur: Double = 0

    // Sprinter Waterfall
    var ruhenszeitMonths: Int = 0
    var sprinterNetGain: Double = 0
    var waterfallSteps: [WaterfallStep] = []

    // Section C: Runway
    var effectivePostGkvMonthly: Double = 280
    var gkvExtraCountableMonthly: Double = 0
    var gkvExtraAddonMonthlyEur: Double = 0
    var standardRunwayMonths: Double = 0
    var sprinterRunwayMonths: Double = 0
    var standardDepletionDate: String = "–"
    var sprinterDepletionDate: String = "–"
    var standardAlg1EndDate: String = "–"
    var sprinterAlg1EndDate: String = "–"
    var standardBridgeSafe: Bool = true
    var sprinterBridgeSafe: Bool = true
    var standardPreRefundLowEur: Double = 0
    var standardPreRefundLowDate: String = "–"
    var sprinterPreRefundLowEur: Double = 0
    var sprinterPreRefundLowDate: String = "–"
    var standardRealReturnImpactEur: Double = 0
    var sprinterRealReturnImpactEur: Double = 0
    var runwayPhaseBars: [RunwayPhaseBar] = []
    var runwayCurve: [DualSeriesPoint] = []
    var faRefundMonthIndex: Double = 23

    // Section D: Job-Switch (Effective Synced vs Manual Values)
    var isSwitchSyncedFromInputs: Bool = false
    var effectiveSwitchNewAnnualGross: Double = 65_000
    var effectiveSwitchMonthlyNetDelta: Double = 0
    var effectiveSwitchPauseStd: Int = 3
    var effectiveSwitchPauseSpr: Int = 3
    var breakEvenYearStandard: Double? = nil
    var breakEvenYearSprinter: Double? = nil
    var breakEvenDateStandard: String? = nil
    var breakEvenDateSprinter: String? = nil
    var switchCurve: [DualSeriesPoint] = []
    var switchDeltaYear5Std: Double = 0
    var switchDeltaYear5Spr: Double = 0
    var switchDeltaYear10Std: Double = 0
    var switchDeltaYear10Spr: Double = 0
}

// MARK: - 2027 Statutory German Tax, § 32b Progressionsvorbehalt, Solver & Runway Engine

final class TaxEngineHost: ObservableObject {
    private static let storageKey = "abfindungspilot_input_v27_3_0"
    private static let scenariosKey = "abfindungspilot_saved_scenarios_v1"
    private var isInternalGuardUpdate = false

    @Published var savedScenarios: [SavedScenario] = []

    @Published var input: SimulationInput {
        didSet {
            guard !isInternalGuardUpdate else { return }
            enforceGuardrails()
            saveInput()
            recalculate()
        }
    }
    @Published private(set) var result = SimulationResult()

    // 2027 Statutory Constants
    private let b1Single: Double = 12_564
    private let b2Single: Double = 18_000
    private let b3Single: Double = 70_600
    private let b4Single: Double = 285_000
    private let solzFreigrenzeSingle: Double = 20_350
    private let anPauschbetrag: Double = 1_430
    private let bbgRvYear: Double = 106_200
    private let bbgKvYear: Double = 76_500
    let bavMaxTotal: Double = 50_976
    let bavRegularCap2027: Double = 8_496     // 8% of BBG-RV 106,200 € (§ 3 Nr. 63 S. 1)
    let bavPerServiceYear2027: Double = 4_248 // 4% of BBG-RV 106,200 € (§ 3 Nr. 63 S. 3, max 10 yrs)

    var effectiveBavMaxCap: Double {
        let years = min(10, max(0, input.bavServiceYears))
        let vervielfaeltigung = Double(years) * bavPerServiceYear2027
        let restRegular = max(0, bavRegularCap2027 - max(0, input.bavAlreadyUsed2027))
        return min(bavMaxTotal, vervielfaeltigung + restRegular)
    }
    private let ruerupMaxSingle: Double = 32_308
    let pvIabMaxPurchase: Double = 400_000
    private let kfbPerChild2027: Double = 10_056
    private let kindergeldPerChild2027: Double = 3_204
    let drvAvgWage2027: Double = 53_452
    let drvRvRate: Double = 0.186

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(SimulationInput.self, from: data) {
            self.input = decoded
        } else {
            self.input = SimulationInput()
        }
        enforceGuardrails()
        loadScenarios()
        recalculate()
    }

    private func loadScenarios() {
        if let data = UserDefaults.standard.data(forKey: Self.scenariosKey),
           let decoded = try? JSONDecoder().decode([SavedScenario].self, from: data) {
            self.savedScenarios = decoded
        }
    }

    private func persistScenarios() {
        if let data = try? JSONEncoder().encode(savedScenarios) {
            UserDefaults.standard.set(data, forKey: Self.scenariosKey)
        }
    }

    func saveCurrentScenario(name: String) {
        triggerLightHaptic()
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = trimmed.isEmpty
            ? L("Szenario \(savedScenarios.count + 1)", "Scenario \(savedScenarios.count + 1)")
            : trimmed
        let snap = SavedScenario(
            id: UUID(),
            name: title,
            savedAt: Date(),
            input: input,
            sofortNetto2027: result.sofortNetto2027,
            finanzamtRefundOct2028: result.finanzamtRefundOct2028,
            barNettoAbfindung: result.barNettoAbfindung,
            vorsorgeTotalBrutto: result.vorsorgeTotalBrutto,
            standardRunwayMonths: result.standardRunwayMonths,
            sprinterRunwayMonths: result.sprinterRunwayMonths,
            breakEvenYearStandard: result.breakEvenYearStandard,
            breakEvenYearSprinter: result.breakEvenYearSprinter
        )
        savedScenarios.insert(snap, at: 0)
        if savedScenarios.count > 12 {
            savedScenarios = Array(savedScenarios.prefix(12))
        }
        persistScenarios()
    }

    func applyScenario(_ scenario: SavedScenario) {
        triggerLightHaptic()
        input = scenario.input
    }

    func deleteScenario(id: UUID) {
        triggerLightHaptic()
        savedScenarios.removeAll { $0.id == id }
        persistScenarios()
    }

    private func saveInput() {
        if let data = try? JSONEncoder().encode(input) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    private func enforceGuardrails() {
        isInternalGuardUpdate = true
        defer { isInternalGuardUpdate = false }

        let missing = TaxLeverKind.allCases.filter { !input.leverOrder.contains($0) }
        if !missing.isEmpty {
            input.leverOrder.append(contentsOf: missing)
        }
        if !input.preExitGkv.canPrepayKV {
            input.kvPrepayYears = 0
            input.kvPrepayMonths = 0
        } else {
            input.kvPrepayMonths = min(36, max(0, input.kvPrepayMonths))
            input.kvPrepayYears = input.kvPrepayMonths / 12
        }
        if !input.preExitGkv.canUseSkonto {
            input.pkvPrepayDiscountPct = 0.0
        } else if input.pkvPrepayDiscountPct == 0.0 {
            input.pkvPrepayDiscountPct = 3.0
        }
        if input.churchRate == 0 {
            input.churchTaxPartialRemission = false
        }
        if !input.hasSyncedNewJob2027 && input.neuesGehalt2027 != 0 {
            input.neuesGehalt2027 = 0
        }
        let maxCap = effectiveBavMaxCap
        if input.bavAmount > maxCap {
            input.bavAmount = maxCap
        }
    }

    func selectSolverMode(_ mode: SolverMode) {
        triggerLightHaptic()
        var next = input
        next.solverMode = mode
        switch mode {
        case .manual, .custom:
            break
        case .liquidity:
            next.leverOrder = [.kvPrepay, .ruerup, .bav, .drv, .pvIab]
        case .optimal:
            next.leverOrder = [.bav, .kvPrepay, .ruerup, .pvIab, .drv]
        case .retirement:
            next.leverOrder = [.bav, .drv, .kvPrepay, .ruerup, .pvIab]
        }
        input = next
    }

    func moveLever(_ lever: TaxLeverKind, direction: Int) {
        guard let idx = input.leverOrder.firstIndex(of: lever) else { return }
        let target = idx + direction
        guard target >= 0 && target < input.leverOrder.count else { return }
        triggerLightHaptic()
        var next = input
        next.leverOrder.swapAt(idx, target)
        if next.solverMode != .manual && next.solverMode != .custom {
            next.solverMode = .custom
        }
        input = next
    }

    func resetAllInputs() {
        triggerLightHaptic()
        input = SimulationInput()
    }

    func setTaxOptimizationEnabled(_ enabled: Bool) {
        triggerLightHaptic()
        var next = input
        next.taxOptimizationEnabled = enabled
        if !enabled {
            next.solverMode = .manual
            next.bavAmount = 0
            next.drvV0210Amount = 0
            next.ruerupAmount = 0
            next.pvIabPurchase = 0
            next.kvPrepayYears = 0
            next.kvPrepayMonths = 0
        }
        input = next
    }

    func updateManualLever(_ mutate: (inout SimulationInput) -> Void) {
        var next = input
        if next.solverMode != .manual {
            next.bavAmount = result.solvedBav
            next.drvV0210Amount = result.solvedDrv
            next.ruerupAmount = result.solvedRuerup
            next.pvIabPurchase = result.solvedPvPurchase
            next.kvPrepayYears = result.solvedKvYears
            next.kvPrepayMonths = result.solvedKvMonths
            next.solverMode = .manual
        }
        mutate(&next)
        next.kvPrepayYears = next.kvPrepayMonths / 12
        input = next
    }

    func applyKvSweetSpot() {
        guard input.preExitGkv.canPrepayKV else { return }
        triggerLightHaptic()
        updateManualLever { next in
            next.taxOptimizationEnabled = true
            next.kvPrepayMonths = min(36, max(0, result.kvSweetSpotMonths))
            next.kvPrepayYears = next.kvPrepayMonths / 12
        }
    }

    func applyRuerupSweetSpot() {
        triggerLightHaptic()
        updateManualLever { next in
            next.taxOptimizationEnabled = true
            next.ruerupAmount = min(result.ruerupMaxCap, (result.ruerupSweetSpot / 500.0).rounded() * 500.0)
        }
    }

    func applyIabSweetSpot() {
        triggerLightHaptic()
        updateManualLever { next in
            next.taxOptimizationEnabled = true
            next.pvIabPurchase = min(pvIabMaxPurchase, (result.iabSweetSpotPurchase / 1_000.0).rounded() * 1_000.0)
        }
    }

    func applyBavExactCap(serviceYears: Int, alreadyUsed2027: Double, applyToSlider: Bool) {
        triggerLightHaptic()
        let yrs = min(30, max(0, serviceYears))
        let used = min(bavRegularCap2027, max(0, alreadyUsed2027))
        let exactCap = min(bavMaxTotal, Double(min(10, yrs)) * bavPerServiceYear2027 + max(0, bavRegularCap2027 - used))
        var next = input
        next.bavServiceYears = yrs
        next.bavAlreadyUsed2027 = used
        if applyToSlider {
            next.taxOptimizationEnabled = true
            next.solverMode = .manual
            next.bavAmount = min(exactCap, result.effectiveAbfindung)
        } else {
            next.bavAmount = min(next.bavAmount, exactCap)
        }
        input = next
    }

    func applyDrvCalculatedAmount(_ amount: Double) {
        triggerLightHaptic()
        let maxAvailable = max(0, result.effectiveAbfindung - result.solvedBav)
        let clamped = min(maxAvailable, max(0, (amount / 500.0).rounded() * 500.0))
        updateManualLever { next in
            next.taxOptimizationEnabled = true
            next.drvV0210Amount = clamped
        }
    }

    // MARK: Core § 32a / § 32b / § 34 / § 31 EStG Math

    private func calcSingleTariff2027(_ zve: Double) -> Double {
        let x = floor(max(0, zve))
        if x <= b1Single { return 0 }
        if x <= b2Single {
            let y = (x - b1Single) / 10_000.0
            return floor((919.8 * y + 1_400.0) * y)
        }
        if x <= b3Single {
            let z = (x - b2Single) / 10_000.0
            let yMax = (b2Single - b1Single) / 10_000.0
            let taxAtB2 = floor((919.8 * yMax + 1_400.0) * yMax)
            return floor((171.1 * z + 2_400.0) * z + taxAtB2)
        }
        if x <= b4Single {
            return floor(0.42 * x - 11_261.23)
        }
        return floor(0.45 * x - 19_811.23)
    }

    private func calcTariff2027(_ zve: Double, isSplitting: Bool) -> Double {
        isSplitting ? 2.0 * calcSingleTariff2027(zve / 2.0) : calcSingleTariff2027(zve)
    }

    private func calcProgressionTariff2027(zve: Double, progressionIncome: Double, isSplitting: Bool) -> Double {
        let cleanZve = max(0, zve)
        let prog = max(0, progressionIncome)
        guard prog > 0 else {
            return calcTariff2027(cleanZve, isSplitting: isSplitting)
        }
        let combined = cleanZve + prog
        guard combined > 0 else { return 0 }
        let taxOnCombined = calcTariff2027(combined, isSplitting: isSplitting)
        let specialRate = taxOnCombined / combined
        return floor(specialRate * cleanZve)
    }

    private func calcSolz2027(_ est: Double, isSplitting: Bool) -> Double {
        let fg = isSplitting ? solzFreigrenzeSingle * 2.0 : solzFreigrenzeSingle
        if est <= fg { return 0 }
        return min((est - fg) * 0.119, est * 0.055)
    }

    private func calcFuenftelESt(
        _ rawBaseZve: Double,
        abfindung: Double,
        progressionIncome: Double = 0,
        isSplitting: Bool
    ) -> Double {
        let abf = max(0, abfindung)
        let prog = max(0, progressionIncome)
        if rawBaseZve >= 0 {
            let baseEst = calcProgressionTariff2027(zve: rawBaseZve, progressionIncome: prog, isSplitting: isSplitting)
            let fifthEst = calcProgressionTariff2027(zve: rawBaseZve + abf / 5.0, progressionIncome: prog, isSplitting: isSplitting)
            return baseEst + max(0, 5.0 * (fifthEst - baseEst))
        } else {
            let combined = rawBaseZve + abf
            if combined <= 0 { return 0 }
            return 5.0 * calcProgressionTariff2027(zve: combined / 5.0, progressionIncome: prog / 5.0, isSplitting: isSplitting)
        }
    }

    private func calcTotalTaxWithKinder(
        rawBaseZve: Double,
        abfindung: Double,
        progressionIncome: Double = 0,
        isSplitting: Bool,
        churchRate: Double,
        churchRemission50: Bool = false,
        kinderZahl: Double
    ) -> (totalTax: Double, estFinal: Double, soli: Double, church: Double, churchRemissionSaved: Double, kinderNetGain: Double, kfbWon: Bool) {
        let estNoKfb = calcFuenftelESt(rawBaseZve, abfindung: abfindung, progressionIncome: progressionIncome, isSplitting: isSplitting)
        let kfbTotal = kinderZahl * kfbPerChild2027
        let kgTotal = kinderZahl * kindergeldPerChild2027

        let estWithKfb = kinderZahl > 0
            ? calcFuenftelESt(rawBaseZve - kfbTotal, abfindung: abfindung, progressionIncome: progressionIncome, isSplitting: isSplitting)
            : estNoKfb

        let estSaving = estNoKfb - estWithKfb
        let kfbWon = kinderZahl > 0 && (estSaving > kgTotal)
        let estEffective = kfbWon ? (estWithKfb + kgTotal) : estNoKfb

        let soli = calcSolz2027(estWithKfb, isSplitting: isSplitting)
        let baseEstWithKfb = kinderZahl > 0
            ? calcProgressionTariff2027(zve: max(0, rawBaseZve - kfbTotal), progressionIncome: progressionIncome, isSplitting: isSplitting)
            : calcProgressionTariff2027(zve: max(0, rawBaseZve), progressionIncome: progressionIncome, isSplitting: isSplitting)

        let abfEstPortion = max(0, estWithKfb - baseEstWithKfb)
        let fullChurch = estWithKfb * churchRate
        let remissionSaved = (churchRate > 0 && churchRemission50 && abfindung > 0) ? (abfEstPortion * churchRate * 0.5) : 0
        let church = max(0, fullChurch - remissionSaved)

        let soliNoKfb = calcSolz2027(estNoKfb, isSplitting: isSplitting)
        let churchNoKfb = estNoKfb * churchRate
        let kinderNetGain = (kfbWon ? (estSaving - kgTotal) : 0) + (soliNoKfb - soli) + (churchNoKfb - fullChurch)

        return (estEffective + soli + church, estEffective, soli, church, remissionSaved, max(0, kinderNetGain), kfbWon)
    }

    private var useSplittingForPayroll: Bool {
        input.isSplitting && input.partnerGehalt2027 <= 0
    }

    private func effectiveAgFiktiv(for inp: SimulationInput, totalGross2027: Double) -> (amount: Double, isAuto: Bool) {
        if inp.agFiktivGehalt > 0 {
            return (inp.agFiktivGehalt, false)
        }
        let autoBase = max(inp.altesMonatsgehalt * 12.0, totalGross2027)
        let rounded = max(30_000, min(200_000, (autoBase / 2_500.0).rounded() * 2_500.0))
        return (rounded, true)
    }

    func autoAgFiktivPreview() -> Double {
        let tl = compute2027Timeline(for: input, sprinter: input.turboEnabled)
        return effectiveAgFiktiv(for: input, totalGross2027: tl.oldGross + tl.newGross).amount
    }

    private func calcUpfrontPayrollComponents(
        agFiktiv: Double,
        taxableAbfindung: Double,
        useSplittingPayroll: Bool,
        churchRate: Double,
        kinderZahl: Double
    ) -> (total: Double, estOnly: Double, church: Double, soli: Double) {
        let abf = max(0, taxableAbfindung)
        if abf <= 0 { return (0, 0, 0, 0) }
        let rvBase = min(agFiktiv, bbgRvYear)
        let kvBase = min(agFiktiv, bbgKvYear)
        let pvRate = pvEmployeeRate(kinderZahl: kinderZahl)
        let anSocial = rvBase * 0.093 + kvBase * (0.073 + input.kvZusatzbeitragPct / 200.0 + pvRate)
        let baseZve = max(0, agFiktiv - min(agFiktiv, anPauschbetrag) - anSocial)

        let baseEst = calcTariff2027(baseZve, isSplitting: useSplittingPayroll)
        let totalEst = calcTariff2027(baseZve + abf, isSplitting: useSplittingPayroll)
        let abfEst = max(0, totalEst - baseEst)

        let kfb = kinderZahl * kfbPerChild2027
        let baseEstKfb = calcTariff2027(max(0, baseZve - kfb), isSplitting: useSplittingPayroll)
        let totalEstKfb = calcTariff2027(max(0, baseZve + abf - kfb), isSplitting: useSplittingPayroll)

        let abfSoli = max(0, calcSolz2027(totalEstKfb, isSplitting: useSplittingPayroll) - calcSolz2027(baseEstKfb, isSplitting: useSplittingPayroll))
        let abfChurch = max(0, totalEstKfb - baseEstKfb) * churchRate
        return (abfEst + abfSoli + abfChurch, abfEst, abfChurch, abfSoli)
    }

    private func calcUpfrontPayrollTax(
        agFiktiv: Double,
        taxableAbfindung: Double,
        useSplittingPayroll: Bool,
        churchRate: Double,
        kinderZahl: Double
    ) -> Double {
        calcUpfrontPayrollComponents(
            agFiktiv: agFiktiv,
            taxableAbfindung: taxableAbfindung,
            useSplittingPayroll: useSplittingPayroll,
            churchRate: churchRate,
            kinderZahl: kinderZahl
        ).total
    }

    private func pvEmployeeRate(kinderZahl: Double) -> Double {
        let kids = Int(ceil(kinderZahl))
        if kids == 0 { return 0.024 }
        if kids == 1 { return 0.018 }
        if kids == 2 { return 0.0155 }
        return 0.013
    }

    private func employeeSocialAndZve(gross: Double, kinderZahl: Double) -> (socialTotal: Double, deductibleSocial: Double, zve: Double) {
        if gross <= 0 { return (0, 0, 0) }
        let rv = min(gross, bbgRvYear) * 0.093
        let alv = min(gross, bbgRvYear) * 0.013
        let kv = min(gross, bbgKvYear) * (0.073 + input.kvZusatzbeitragPct / 200.0)
        let pv = min(gross, bbgKvYear) * pvEmployeeRate(kinderZahl: kinderZahl)
        let deductible = rv + kv + pv
        let zve = max(0, gross - min(gross, anPauschbetrag) - deductible)
        return (rv + alv + kv + pv, deductible, zve)
    }

    private func annualNetSalary(annualGross: Double, isSplitting: Bool, churchRate: Double, kinderZahl: Double) -> Double {
        if annualGross <= 0 { return 0 }
        let s = employeeSocialAndZve(gross: annualGross, kinderZahl: kinderZahl)
        let tax = calcTotalTaxWithKinder(rawBaseZve: s.zve, abfindung: 0, isSplitting: isSplitting, churchRate: churchRate, kinderZahl: kinderZahl).totalTax
        return max(0, annualGross - s.socialTotal - tax)
    }

    private func compute2027SalaryWithholding(
        totalGross2027: Double,
        workedMonths2027: Int,
        hasManualExtraGross: Bool
    ) -> (netPaid2027: Double, totalDeductions2027: Double, overwithheldSalaryTax2028: Double) {
        if totalGross2027 <= 0 { return (0, 0, 0) }
        let s = employeeSocialAndZve(gross: totalGross2027, kinderZahl: input.kinderZahl)
        let actualOwnTax = calcTotalTaxWithKinder(
            rawBaseZve: s.zve,
            abfindung: 0,
            isSplitting: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        ).totalTax

        let activeMonths = min(12, max(0, workedMonths2027))
        let overwithheldTax: Double
        if !hasManualExtraGross && activeMonths >= 1 && activeMonths < 12 {
            let annualizedGross = (totalGross2027 / Double(activeMonths)) * 12.0
            let annEmp = employeeSocialAndZve(gross: annualizedGross, kinderZahl: input.kinderZahl)
            let annTax = calcTotalTaxWithKinder(
                rawBaseZve: annEmp.zve,
                abfindung: 0,
                isSplitting: useSplittingForPayroll,
                churchRate: input.churchRate,
                kinderZahl: input.kinderZahl
            ).totalTax
            let monthlyWithheldTax = annTax * (Double(activeMonths) / 12.0)
            overwithheldTax = max(0, monthlyWithheldTax - actualOwnTax)
        } else {
            overwithheldTax = 0
        }

        let totalDeductions = s.socialTotal + actualOwnTax + overwithheldTax
        let netPaid = max(0, totalGross2027 - totalDeductions)
        return (netPaid, totalDeductions, overwithheldTax)
    }

    private func computeOldJobMonths2027(for inp: SimulationInput, sprinter: Bool) -> Int {
        let preExit = max(0, inp.payoutMonth2027 - 1)
        return sprinter ? preExit : min(12, preExit + inp.fristMonate)
    }

    private func compute2027Timeline(for inp: SimulationInput, sprinter: Bool) -> (
        oldMonths: Int,
        oldGross: Double,
        newMonths: Int,
        newGross: Double,
        alg1Months: Int,
        alg1Ersatz: Double
    ) {
        let oldMonths = computeOldJobMonths2027(for: inp, sprinter: sprinter)
        let oldGross = Double(oldMonths) * inp.altesMonatsgehalt

        let hasNewJob = inp.hasSyncedNewJob2027
        let newMonths: Int
        let newGross: Double
        if hasNewJob {
            newMonths = max(0, 13 - inp.newJobStartMonth2027)
            newGross = Double(newMonths) * inp.newJobMonthlyGross
        } else {
            newMonths = 0
            newGross = max(0, inp.neuesGehalt2027)
        }

        let ruhensDuration = sprinter ? inp.fristMonate : 0
        let sperrDuration = (sprinter && inp.includeAlg1Loss) ? Int((12.0 / 4.333).rounded()) : 0
        let unpaidBlockEnd = oldMonths + ruhensDuration + sperrDuration

        var alg1Months = 0
        if inp.claimAlg1In2027 {
            for month in 1...12 {
                if month <= oldMonths { continue }
                if hasNewJob && month >= inp.newJobStartMonth2027 { continue }
                if month <= unpaidBlockEnd { continue }
                if alg1Months < inp.alg1ClaimMonths {
                    alg1Months += 1
                }
            }
        }

        let alg1Ersatz = Double(alg1Months) * monthlyAlg1Net()
        return (oldMonths, oldGross, newMonths, newGross, alg1Months, alg1Ersatz)
    }

    private func computeRuerupCap(for inp: SimulationInput) -> Double {
        let tl = compute2027Timeline(for: inp, sprinter: inp.turboEnabled)
        let totalGross = tl.oldGross + tl.newGross
        let ownRv = min(totalGross, bbgRvYear) * 0.186
        let partnerRv = inp.isSplitting ? min(inp.partnerGehalt2027, bbgRvYear) * 0.186 : 0
        let limit = inp.isSplitting ? ruerupMaxSingle * 2.0 : ruerupMaxSingle
        return max(0, limit - ownRv - partnerRv)
    }

    private func voluntaryGkvMonthly() -> Double {
        if input.preExitGkv == .pkv { return 900 }
        let monthlyBbgKv = bbgKvYear / 12.0
        let pvTotal = input.kinderZahl > 0 ? 0.036 : 0.042
        return monthlyBbgKv * (0.146 + input.kvZusatzbeitragPct / 100.0 + pvTotal)
    }

    func computeGkvExtraYieldMetrics(
        rentalMonthly: Double,
        capitalYieldMonthly: Double,
        otherIncomeMonthly: Double
    ) -> (countableMonthly: Double, baseContributionMonthly: Double, totalWithYieldMonthly: Double, addonMonthlyEur: Double, cappedAtBbg: Bool) {
        // Voluntary GKV base: § 240 SGB V; no Sparer-Pauschbetrag deduction in GKV; capped at 2027 BBG KV (6,375 €/mo).
        let countable = max(0, rentalMonthly) + max(0, capitalYieldMonthly) + max(0, otherIncomeMonthly)
        let baseMonthly: Double = {
            switch input.postAlg1GkvMode {
            case .familienversicherung: return 0
            case .individuell: return max(0, input.customPostGkvMonthly)
            case .mindestbeitrag:
                let pvRate = (input.kinderZahl > 0) ? 0.036 : 0.042
                let rate = 0.146 + (input.kvZusatzbeitragPct / 100.0) + pvRate
                let minBase2027 = 4_130.0 / 3.0 // ~1,376.67 €/mo Mindestbemessungsgrundlage 2027
                return minBase2027 * rate
            }
        }()
        let pvRate = (input.kinderZahl > 0) ? 0.036 : 0.042
        let fullRate = 0.146 + (input.kvZusatzbeitragPct / 100.0) + pvRate
        let maxBbgMonthly = 6_375.0 // 76,500 € / 12
        let cappedTotal = min(maxBbgMonthly * fullRate, baseMonthly + countable * fullRate)
        let addon = max(0, cappedTotal - baseMonthly)
        let hitCap = (baseMonthly + countable * fullRate) >= (maxBbgMonthly * fullRate - 0.01)
        return (countable, baseMonthly, cappedTotal, addon, hitCap)
    }

    func applyGkvExtraYieldAddon(rentalMonthly: Double, capitalYieldMonthly: Double, otherIncomeMonthly: Double, privateSalesMonthly: Double) {
        triggerLightHaptic()
        let metrics = computeGkvExtraYieldMetrics(
            rentalMonthly: rentalMonthly,
            capitalYieldMonthly: capitalYieldMonthly,
            otherIncomeMonthly: otherIncomeMonthly
        )
        var next = input
        next.gkvExtraRentalMonthly = max(0, rentalMonthly)
        next.gkvExtraCapitalYieldMonthly = max(0, capitalYieldMonthly)
        next.gkvExtraOtherIncomeMonthly = max(0, otherIncomeMonthly)
        next.gkvExtraPrivateSalesMonthly = max(0, privateSalesMonthly)
        if metrics.addonMonthlyEur > 0.5 || next.postAlg1GkvMode == .individuell {
            next.postAlg1GkvMode = .individuell
            next.customPostGkvMonthly = (metrics.totalWithYieldMonthly / 5.0).rounded() * 5.0
        }
        input = next
    }

    private func currentPostAlg1GkvMonthly() -> Double {
        switch input.postAlg1GkvMode {
        case .mindestbeitrag: return 280
        case .familienversicherung: return 0
        case .individuell: return max(0, input.customPostGkvMonthly)
        }
    }

    private func computeKvPrepayment(for inp: SimulationInput, monthsOverride: Int? = nil) -> (
        monthlyBase: Double,
        gross3Yr: Double,
        discountEur: Double,
        cashOut2027: Double,
        deductibleAmount: Double
    ) {
        let monthlyBase: Double = {
            switch inp.preExitGkv {
            case .pkv: return 900
            case .freiwillig: return voluntaryGkvMonthly()
            case .pflicht: return 0
            }
        }()

        let rawMonths = monthsOverride ?? inp.kvPrepayMonths
        guard AppConfig.enableProModules, inp.taxOptimizationEnabled, inp.preExitGkv.canPrepayKV, rawMonths > 0 else {
            return (monthlyBase, 0, 0, 0, 0)
        }

        let months = Double(min(36, max(0, rawMonths)))
        let grossBeforeDiscount = monthlyBase * months
        let discountPct = inp.preExitGkv.canUseSkonto ? min(4.0, max(0.0, inp.pkvPrepayDiscountPct)) : 0.0
        let discountEur = grossBeforeDiscount * (discountPct / 100.0)
        let cashOut = max(0, grossBeforeDiscount - discountEur)

        // § 10 Abs. 1 Nr. 3 EStG Basisabsicherung share: ~80% for PKV, 96% for Voluntary GKV
        let basisRatio = (inp.preExitGkv == .pkv) ? 0.80 : 0.96
        let deductible = cashOut * basisRatio

        return (monthlyBase, grossBeforeDiscount, discountEur, cashOut, deductible)
    }

    private func monthlyAlg1Net() -> Double {
        let cappedAnnual = min(input.altesMonatsgehalt * 12.0, bbgRvYear)
        if cappedAnnual <= 0 { return 0 }
        let svFlat = cappedAnnual * 0.20
        let emp = employeeSocialAndZve(gross: cappedAnnual, kinderZahl: input.kinderZahl)
        let lst = calcTariff2027(emp.zve, isSplitting: useSplittingForPayroll)
        let soli = calcSolz2027(lst, isSplitting: useSplittingForPayroll)
        let leistungsentgeltYear = max(0, cappedAnnual - svFlat - lst - soli)
        return (leistungsentgeltYear / 12.0) * (input.alg1SatzPct / 100.0)
    }

    // MARK: Master Recalculation

    func recalculate() {
        var r = SimulationResult()
        r.effectivePostGkvMonthly = currentPostAlg1GkvMonthly()
        let extraMetrics = computeGkvExtraYieldMetrics(
            rentalMonthly: input.gkvExtraRentalMonthly,
            capitalYieldMonthly: input.gkvExtraCapitalYieldMonthly,
            otherIncomeMonthly: input.gkvExtraOtherIncomeMonthly
        )
        r.gkvExtraCountableMonthly = extraMetrics.countableMonthly
        r.gkvExtraAddonMonthlyEur = extraMetrics.addonMonthlyEur

        let tl = compute2027Timeline(for: input, sprinter: input.turboEnabled)
        let totalGross = tl.oldGross + tl.newGross
        r.oldJobMonths2027 = tl.oldMonths
        r.oldJobGross2027 = tl.oldGross
        r.newJobMonths2027 = tl.newMonths
        r.newJobGross2027 = tl.newGross
        r.alg1Months2027 = tl.alg1Months
        r.alg1Ersatzleistung2027 = tl.alg1Ersatz
        r.totalGross2027 = totalGross
        let sal27 = compute2027SalaryWithholding(
            totalGross2027: totalGross,
            workedMonths2027: tl.oldMonths + tl.newMonths,
            hasManualExtraGross: !input.hasSyncedNewJob2027 && input.neuesGehalt2027 > 0
        )
        r.netSalary2027 = sal27.netPaid2027
        r.salarySocialAndTaxPaid2027 = sal27.totalDeductions2027
        r.salaryLohnsteuerRefund2028 = sal27.overwithheldSalaryTax2028

        let agFiktivInfo = effectiveAgFiktiv(for: input, totalGross2027: totalGross)
        r.effectiveAgFiktiv = agFiktivInfo.amount
        r.isAgFiktivAutoDefault = agFiktivInfo.isAuto

        let sprinterBonus = input.turboEnabled
            ? Double(input.fristMonate) * input.altesMonatsgehalt * input.turboFaktor
            : 0
        let effectiveAbf = input.bruttoAbfindung + sprinterBonus
        r.sprinterBonusGross = sprinterBonus
        r.effectiveAbfindung = effectiveAbf

        let emp = employeeSocialAndZve(gross: totalGross, kinderZahl: input.kinderZahl)
        let extraWk = max(0, input.extraWerbungskosten2027)
        let ownZveAfterWk = emp.zve - extraWk

        let ruhensMonths = input.turboEnabled ? input.fristMonate : 0
        r.ruhenszeitMonths = ruhensMonths
        let billableGkvMonths = (input.preExitGkv == .pflicht) ? max(0, ruhensMonths - 1) : ruhensMonths
        let ruhensGkvTotal = Double(billableGkvMonths) * voluntaryGkvMonthly()
        r.ruhensGkvTotal = ruhensGkvTotal

        let partnerZve: Double = {
            guard input.isSplitting && input.partnerGehalt2027 > 0 else { return 0 }
            return employeeSocialAndZve(gross: input.partnerGehalt2027, kinderZahl: input.kinderZahl).zve
        }()

        let payrollBaseZve = emp.zve + partnerZve
        let rawBaseBeforeLevers = ownZveAfterWk + partnerZve - ruhensGkvTotal

        let ruerupCap = computeRuerupCap(for: input)
        r.ruerupMaxCap = ruerupCap

        let kvEligible = AppConfig.enableProModules && input.taxOptimizationEnabled && input.preExitGkv.canPrepayKV
        let oneMonthKv = computeKvPrepayment(for: input, monthsOverride: 1)
        let kvDeductiblePerMonth = oneMonthKv.deductibleAmount

        if kvEligible && kvDeductiblePerMonth > 10 && rawBaseBeforeLevers > 0 {
            let neededMonths = Int(ceil(rawBaseBeforeLevers / kvDeductiblePerMonth))
            let sweetMonths = min(36, max(1, neededMonths))
            r.kvSweetSpotMonths = sweetMonths
            r.kvSweetSpotCashOut = computeKvPrepayment(for: input, monthsOverride: sweetMonths).cashOut2027
        } else {
            r.kvSweetSpotMonths = 0
            r.kvSweetSpotCashOut = 0
        }

        func bestKvMonths(for targetDeduction: Double, allowFull36Months: Bool) -> Int {
            guard kvEligible && kvDeductiblePerMonth > 10 else { return 0 }
            if allowFull36Months { return 36 }
            guard targetDeduction > 0 else { return 0 }
            let needed = Int(ceil(targetDeduction / kvDeductiblePerMonth))
            return min(36, max(1, needed))
        }

        var effBav = 0.0
        var effDrv = 0.0
        var effRuerup = 0.0
        var effPv = 0.0
        var effKvMonths = 0

        if AppConfig.enableProModules && input.taxOptimizationEnabled {
            switch input.solverMode {
            case .manual:
                effBav = min(input.bavAmount, min(effectiveBavMaxCap, effectiveAbf))
                effDrv = min(input.drvV0210Amount, max(0, effectiveAbf - effBav))
                effRuerup = min(input.ruerupAmount, ruerupCap)
                effPv = min(input.pvIabPurchase, pvIabMaxPurchase)
                effKvMonths = kvEligible ? min(36, max(0, input.kvPrepayMonths)) : 0

            case .liquidity:
                // Max bank cash, zero retirement lock-up: KV/PV first (if eligible), then Rürup only for remaining sweet-spot.
                effBav = 0
                effDrv = 0
                effPv = 0
                var remZve = max(0, rawBaseBeforeLevers)
                if kvEligible && remZve > 0 && kvDeductiblePerMonth > 10 {
                    effKvMonths = min(36, max(0, Int(floor(remZve / kvDeductiblePerMonth))))
                    remZve = max(0, remZve - Double(effKvMonths) * kvDeductiblePerMonth)
                }
                if remZve > 0 {
                    effRuerup = min(ruerupCap, (remZve / 500.0).rounded() * 500.0)
                }

            case .optimal:
                effBav = min(effectiveBavMaxCap, effectiveAbf)
                effDrv = 0
                var remZve = max(0, rawBaseBeforeLevers)
                if kvEligible {
                    effKvMonths = bestKvMonths(for: remZve, allowFull36Months: true)
                    remZve = max(0, remZve - Double(effKvMonths) * kvDeductiblePerMonth)
                }
                effRuerup = ruerupCap
                remZve = max(0, remZve - effRuerup)
                effPv = min(pvIabMaxPurchase, remZve * 2.0)

            case .retirement:
                effBav = min(effectiveBavMaxCap, effectiveAbf)
                effDrv = min(30_000, max(0, effectiveAbf - effBav))
                var remZve = max(0, rawBaseBeforeLevers)
                if kvEligible && remZve > 0 {
                    effKvMonths = bestKvMonths(for: remZve, allowFull36Months: false)
                    remZve = max(0, remZve - Double(effKvMonths) * kvDeductiblePerMonth)
                }
                effRuerup = ruerupCap
                effPv = 0

            case .custom:
                // Strictly follows the user's movable 5-card priority stack (#1 -> #5)
                var remAbf = effectiveAbf
                var remZve = max(0, rawBaseBeforeLevers)
                for lever in input.leverOrder {
                    switch lever {
                    case .bav:
                        let alloc = min(effectiveBavMaxCap, remAbf)
                        effBav = alloc
                        remAbf = max(0, remAbf - alloc)
                    case .drv:
                        let alloc = min(30_000, remAbf)
                        effDrv = alloc
                        remAbf = max(0, remAbf - alloc)
                    case .kvPrepay:
                        if kvEligible && remZve > 0 {
                            effKvMonths = bestKvMonths(for: remZve, allowFull36Months: false)
                            remZve = max(0, remZve - Double(effKvMonths) * kvDeductiblePerMonth)
                        }
                    case .ruerup:
                        if remZve > 0 {
                            let alloc = min(ruerupCap, (remZve / 500.0).rounded() * 500.0)
                            effRuerup = alloc
                            remZve = max(0, remZve - alloc)
                        }
                    case .pvIab:
                        if remZve > 0 {
                            let alloc = min(pvIabMaxPurchase, ((remZve * 2.0) / 1_000.0).rounded() * 1_000.0)
                            effPv = alloc
                            remZve = max(0, remZve - alloc * 0.5)
                        }
                    }
                }
            }
        }

        let kvPrep = computeKvPrepayment(for: input, monthsOverride: effKvMonths)
        r.kvPrepayMonthlyBase = kvPrep.monthlyBase
        r.kvPrepayGrossBeforeDiscount = kvPrep.gross3Yr
        r.kvPrepayDiscountEur = kvPrep.discountEur
        r.kvPrepayCashOut2027 = kvPrep.cashOut2027
        r.kvPrepayDeductibleAmount = kvPrep.deductibleAmount
        r.ruerupSweetSpot = min(ruerupCap, max(0, rawBaseBeforeLevers - kvPrep.deductibleAmount))

        r.solvedBav = effBav
        r.solvedDrv = effDrv
        r.solvedRuerup = effRuerup
        r.solvedPvPurchase = effPv
        r.solvedKvMonths = effKvMonths
        r.solvedKvYears = effKvMonths / 12
        r.vorsorgeTotalBrutto = effBav + effRuerup + effDrv
        r.ruerupCapRemaining = max(0, ruerupCap - effRuerup)
        r.iabSweetSpotPurchase = min(pvIabMaxPurchase, max(0, (rawBaseBeforeLevers - kvPrep.deductibleAmount - effRuerup) * 2.0))

        let barBrutto = max(0, effectiveAbf - effBav - effDrv)
        r.barBruttoVorSteuer = barBrutto
        let taxableAbfForPayroll = max(0, effectiveAbf - effBav - effDrv * 0.5)
        let upfrontComp = calcUpfrontPayrollComponents(
            agFiktiv: r.effectiveAgFiktiv,
            taxableAbfindung: taxableAbfForPayroll,
            useSplittingPayroll: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )
        let upfrontTax = upfrontComp.total
        r.upfrontPayrollEst = upfrontComp.estOnly
        r.upfrontPayrollChurch = upfrontComp.church
        r.upfrontPayrollSoli = upfrontComp.soli
        r.upfrontPayrollTax = upfrontTax
        r.upfrontTaxRatePct = barBrutto > 0 ? (upfrontTax / barBrutto) * 100.0 : 0
        r.sofortNetto2027 = max(0, barBrutto - upfrontTax)

        let taxableAbfFinal = max(0, effectiveAbf - effBav - effDrv * 0.5)
        let rawBaseWithLevers = rawBaseBeforeLevers - effRuerup - (effPv * 0.5) - kvPrep.deductibleAmount

        let baseTaxObj = calcTotalTaxWithKinder(
            rawBaseZve: payrollBaseZve,
            abfindung: 0,
            progressionIncome: 0,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: false,
            kinderZahl: input.kinderZahl
        )
        let taxPaidOnBasePayroll = baseTaxObj.totalTax

        let taxFinalObj = calcTotalTaxWithKinder(
            rawBaseZve: rawBaseWithLevers,
            abfindung: taxableAbfFinal,
            progressionIncome: r.alg1Ersatzleistung2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        )

        let progDenom = max(1, max(0, rawBaseWithLevers) + r.alg1Ersatzleistung2027)
        let progTariff = calcTariff2027(max(0, rawBaseWithLevers) + r.alg1Ersatzleistung2027, isSplitting: input.isSplitting)
        r.progressionRatePct2027 = r.alg1Ersatzleistung2027 > 0 ? (progTariff / progDenom) * 100.0 : 0

        let abfTaxFinal = taxFinalObj.totalTax - taxPaidOnBasePayroll
        let abfSoliFinal = taxFinalObj.soli - baseTaxObj.soli
        let abfChurchFinal = taxFinalObj.church - baseTaxObj.church
        r.finalAbfChurch = abfChurchFinal
        r.finalAbfSoli = abfSoliFinal
        r.finalAbfEst = abfTaxFinal - abfSoliFinal - abfChurchFinal
        r.totalTaxFinal = abfTaxFinal
        r.finalTaxRatePct = barBrutto > 0 ? (abfTaxFinal / barBrutto) * 100.0 : 0
        r.kinderBenefitNet = taxFinalObj.kinderNetGain
        r.kinderFreibetragWon = taxFinalObj.kfbWon
        r.churchTaxRemissionSaved = taxFinalObj.churchRemissionSaved

        // Extra Werbungskosten (> 1,430 €) tax saving
        if extraWk > 0 {
            let taxNoExtraWk = calcTotalTaxWithKinder(
                rawBaseZve: rawBaseWithLevers + extraWk,
                abfindung: taxableAbfFinal,
                progressionIncome: r.alg1Ersatzleistung2027,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            r.werbungskostenSaved = max(0, taxNoExtraWk - taxFinalObj.totalTax)
        }

        // Option 1: Top-level metrics stay strictly Abfindung-only (partial-year salary LSt refund is isolated in Tables 2 & 3, Runway & Switch).
        r.finanzamtRefundOct2028 = (taxPaidOnBasePayroll + upfrontTax) - taxFinalObj.totalTax
        r.barNettoAbfindung = r.sofortNetto2027 + r.finanzamtRefundOct2028
        r.optimalNettoTotal = effectiveAbf - abfTaxFinal

        // Marginal Net Check: next +10,000 € gross severance under all currently active inputs & levers
        let taxPlus10k = calcTotalTaxWithKinder(
            rawBaseZve: rawBaseWithLevers,
            abfindung: taxableAbfFinal + 10_000,
            progressionIncome: r.alg1Ersatzleistung2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax
        let extraTax10k = max(0, taxPlus10k - taxFinalObj.totalTax)
        r.marginalNext10kNet = max(0, 10_000 - extraTax10k)
        r.marginalNext10kTaxRatePct = (extraTax10k / 10_000.0) * 100.0

        r.kontoCashEnd2027 = r.sofortNetto2027 + r.netSalary2027 + r.alg1Ersatzleistung2027 - effRuerup - ruhensGkvTotal - kvPrep.cashOut2027
        r.endLiquidity2028 = r.kontoCashEnd2027 + r.finanzamtRefundOct2028 + r.salaryLohnsteuerRefund2028

        // Marginal Savings per Lever
        let upfrontNoBav = calcUpfrontPayrollTax(
            agFiktiv: r.effectiveAgFiktiv,
            taxableAbfindung: max(0, effectiveAbf - effDrv * 0.5),
            useSplittingPayroll: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )
        let bavSav = max(0, upfrontNoBav - upfrontTax)
        r.bavSavings = bavSav
        r.bavSavingsPct = effBav > 0 ? (bavSav / effBav) * 100.0 : 0

        let maxBavCap = min(effectiveBavMaxCap, effectiveAbf)
        let upfrontAtMaxBav = calcUpfrontPayrollTax(
            agFiktiv: r.effectiveAgFiktiv,
            taxableAbfindung: max(0, effectiveAbf - maxBavCap),
            useSplittingPayroll: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )
        let upfrontAtZeroBav = calcUpfrontPayrollTax(
            agFiktiv: r.effectiveAgFiktiv,
            taxableAbfindung: effectiveAbf,
            useSplittingPayroll: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )
        r.bavMaxCapSavings = max(0, upfrontAtZeroBav - upfrontAtMaxBav)
        r.bavMaxCapPct = maxBavCap > 0 ? (r.bavMaxCapSavings / maxBavCap) * 100.0 : 0

        let taxNoDrv = calcTotalTaxWithKinder(
            rawBaseZve: rawBaseWithLevers,
            abfindung: max(0, effectiveAbf - effBav),
            progressionIncome: r.alg1Ersatzleistung2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax
        r.drvSavings = max(0, taxNoDrv - taxFinalObj.totalTax)
        r.drvSavingsPct = effDrv > 0 ? (r.drvSavings / effDrv) * 100.0 : 0

        let taxNoRuerup = calcTotalTaxWithKinder(
            rawBaseZve: rawBaseWithLevers + effRuerup,
            abfindung: taxableAbfFinal,
            progressionIncome: r.alg1Ersatzleistung2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax
        r.ruerupSavings = max(0, taxNoRuerup - taxFinalObj.totalTax)
        r.ruerupSavingsPct = effRuerup > 0 ? (r.ruerupSavings / effRuerup) * 100.0 : 0

        let taxNoIab = calcTotalTaxWithKinder(
            rawBaseZve: rawBaseWithLevers + effPv * 0.5,
            abfindung: taxableAbfFinal,
            progressionIncome: r.alg1Ersatzleistung2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax
        r.iabSavings = max(0, taxNoIab - taxFinalObj.totalTax)
        r.iabSavingsPct = effPv > 0 ? (r.iabSavings / effPv) * 100.0 : 0

        if kvPrep.deductibleAmount > 0 {
            let taxNoKvPrep = calcTotalTaxWithKinder(
                rawBaseZve: rawBaseWithLevers + kvPrep.deductibleAmount,
                abfindung: taxableAbfFinal,
                progressionIncome: r.alg1Ersatzleistung2027,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            r.kvPrepayTaxSavings = max(0, taxNoKvPrep - taxFinalObj.totalTax)
            let totalBenefit = r.kvPrepayTaxSavings + kvPrep.discountEur
            r.kvPrepayTotalBenefitPct = kvPrep.cashOut2027 > 0 ? (totalBenefit / kvPrep.cashOut2027) * 100.0 : 0
        }

        // Sequential Marginal Attribution in exact card order (#1 -> #5) for Option A Stacked Bar Chart
        r.leverBars = computeSequentialLeverBars(
            agFiktiv: r.effectiveAgFiktiv,
            effectiveAbf: effectiveAbf,
            rawBaseBeforeLevers: rawBaseBeforeLevers,
            progressionIncome: r.alg1Ersatzleistung2027,
            effBav: effBav,
            effDrv: effDrv,
            effRuerup: effRuerup,
            effPv: effPv,
            kvPrep: kvPrep
        )

        let ownSingleRuerupCap = max(0, ruerupMaxSingle - min(totalGross, bbgRvYear) * 0.186)
        let ownSingleRuerup = min(effRuerup, ownSingleRuerupCap)
        let ownBaseWithLeversSingle = ownZveAfterWk - ruhensGkvTotal - ownSingleRuerup - effPv * 0.5 - kvPrep.deductibleAmount
        let ownBaseWithLeversSplit = ownZveAfterWk - ruhensGkvTotal - effRuerup - effPv * 0.5 - kvPrep.deductibleAmount

        r.partnerSplittingBreakEvenMax = findMaxPartnerGrossForSplitting(
            ownPayrollBaseZve: emp.zve,
            ownBaseWithLeversSingle: ownBaseWithLeversSingle,
            ownBaseWithLeversSplit: ownBaseWithLeversSplit,
            abfindung: taxableAbfFinal,
            progressionIncome: r.alg1Ersatzleistung2027
        )
        if input.isSplitting {
            let singleBaseTax = calcTotalTaxWithKinder(
                rawBaseZve: emp.zve,
                abfindung: 0,
                progressionIncome: r.alg1Ersatzleistung2027,
                isSplitting: false,
                churchRate: input.churchRate,
                churchRemission50: false,
                kinderZahl: input.kinderZahl
            ).totalTax
            let singleTotalTax = calcTotalTaxWithKinder(
                rawBaseZve: ownBaseWithLeversSingle,
                abfindung: taxableAbfFinal,
                progressionIncome: r.alg1Ersatzleistung2027,
                isSplitting: false,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let abfTaxSingle = singleTotalTax - singleBaseTax
            r.splittingAdvantageEur = abfTaxSingle - abfTaxFinal
        } else {
            r.splittingAdvantageEur = 0
        }

        computeSprinterWaterfall(into: &r, partnerZve: partnerZve, extraWk: extraWk, effBav: effBav, effDrv: effDrv, effRuerup: effRuerup, effPv: effPv, kvDeductible: kvPrep.deductibleAmount)
        computeReichweite(into: &r, partnerZve: partnerZve, extraWk: extraWk, effBav: effBav, effDrv: effDrv, effRuerup: effRuerup, effPv: effPv, kvPrep: kvPrep)
        computeJobSwitch(into: &r, partnerZve: partnerZve, extraWk: extraWk, effBav: effBav, effDrv: effDrv, effRuerup: effRuerup, effPv: effPv, kvPrep: kvPrep)

        self.result = r
    }

    private func computeSequentialLeverBars(
        agFiktiv: Double,
        effectiveAbf: Double,
        rawBaseBeforeLevers: Double,
        progressionIncome: Double,
        effBav: Double,
        effDrv: Double,
        effRuerup: Double,
        effPv: Double,
        kvPrep: (monthlyBase: Double, gross3Yr: Double, discountEur: Double, cashOut2027: Double, deductibleAmount: Double)
    ) -> [LeverTaxSavingBar] {
        var bars: [LeverTaxSavingBar] = []

        func finalTaxFor(baseZve: Double, taxableAbf: Double) -> Double {
            calcTotalTaxWithKinder(
                rawBaseZve: baseZve,
                abfindung: taxableAbf,
                progressionIncome: progressionIncome,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
        }

        // Normal-year baseline (no severance): nominal 12-month salary + partner salary if Splitting
        let nominalOwnGross = input.altesMonatsgehalt * 12.0
        let nominalOwnEmp = employeeSocialAndZve(gross: nominalOwnGross, kinderZahl: input.kinderZahl)
        let nominalPartnerZve: Double = (input.isSplitting && input.partnerGehalt2027 > 0)
            ? employeeSocialAndZve(gross: input.partnerGehalt2027, kinderZahl: input.kinderZahl).zve
            : 0
        let normalBaseZveStart = max(0, nominalOwnEmp.zve - max(0, input.extraWerbungskosten2027) + nominalPartnerZve)

        // Normal-year statutory caps without severance
        let normalBavCap = max(0, bavRegularCap2027 - max(0, input.bavAlreadyUsed2027)) // 8% BBG-RV (§ 3 Nr. 63 S. 1)
        let nominalOwnRv = min(nominalOwnGross, bbgRvYear) * 0.186
        let nominalPartnerRv = input.isSplitting ? min(input.partnerGehalt2027, bbgRvYear) * 0.186 : 0
        let normalRuerupLimit = input.isSplitting ? ruerupMaxSingle * 2.0 : ruerupMaxSingle
        var normalRuerupCapLeft = max(0, normalRuerupLimit - nominalOwnRv - nominalPartnerRv)

        func normalYearTaxFor(zve: Double) -> Double {
            calcTotalTaxWithKinder(
                rawBaseZve: max(0, zve),
                abfindung: 0,
                progressionIncome: 0,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: false,
                kinderZahl: input.kinderZahl
            ).totalTax
        }

        var curTaxableAbf = effectiveAbf
        var curBaseZve = rawBaseBeforeLevers
        var curFinal = finalTaxFor(baseZve: curBaseZve, taxableAbf: curTaxableAbf)

        var curNormalZve = normalBaseZveStart
        var curNormalTax = normalYearTaxFor(zve: curNormalZve)

        for lever in input.leverOrder {
            switch lever {
            case .bav where effBav > 0:
                // Actual final § 34 tax saving (captures secondary 1/5 reduction honestly)
                let nextAbf = max(0, curTaxableAbf - effBav)
                let nextFinal = finalTaxFor(baseZve: curBaseZve, taxableAbf: nextAbf)
                let sevSaved = max(0, curFinal - nextFinal)

                // Normal-year possible saving (capped at 8% BBG-RV minus already used)
                let normalBavAmt = min(effBav, normalBavCap)
                let nextNormZve = max(0, curNormalZve - normalBavAmt)
                let nextNormTax = normalYearTaxFor(zve: nextNormZve)
                let normSaved = max(0, curNormalTax - nextNormTax)

                bars.append(LeverTaxSavingBar(
                    id: .bav,
                    lever: .bav,
                    spendEur: effBav,
                    normalYearTaxSaved: normSaved,
                    totalSeveranceYearSaved: sevSaved,
                    skontoEur: 0
                ))
                curTaxableAbf = nextAbf
                curFinal = nextFinal
                curNormalZve = nextNormZve
                curNormalTax = nextNormTax

            case .ruerup where effRuerup > 0:
                let nextBase = curBaseZve - effRuerup
                let nextFinal = finalTaxFor(baseZve: nextBase, taxableAbf: curTaxableAbf)
                let sevSaved = max(0, curFinal - nextFinal)

                let normalRuerupAmt = min(effRuerup, normalRuerupCapLeft)
                normalRuerupCapLeft = max(0, normalRuerupCapLeft - normalRuerupAmt)
                let nextNormZve = max(0, curNormalZve - normalRuerupAmt)
                let nextNormTax = normalYearTaxFor(zve: nextNormZve)
                let normSaved = max(0, curNormalTax - nextNormTax)

                bars.append(LeverTaxSavingBar(
                    id: .ruerup,
                    lever: .ruerup,
                    spendEur: effRuerup,
                    normalYearTaxSaved: normSaved,
                    totalSeveranceYearSaved: sevSaved,
                    skontoEur: 0
                ))
                curBaseZve = nextBase
                curFinal = nextFinal
                curNormalZve = nextNormZve
                curNormalTax = nextNormTax

            case .drv where effDrv > 0:
                let nextAbf = max(0, curTaxableAbf - effDrv * 0.5)
                let nextFinal = finalTaxFor(baseZve: curBaseZve, taxableAbf: nextAbf)
                let sevSaved = max(0, curFinal - nextFinal)

                // Without severance, DRV V0210 has no 50% § 3 Nr. 28 exemption — it shares remaining normal Rürup cap
                let normalDrvAmt = min(effDrv, normalRuerupCapLeft)
                normalRuerupCapLeft = max(0, normalRuerupCapLeft - normalDrvAmt)
                let nextNormZve = max(0, curNormalZve - normalDrvAmt)
                let nextNormTax = normalYearTaxFor(zve: nextNormZve)
                let normSaved = max(0, curNormalTax - nextNormTax)

                bars.append(LeverTaxSavingBar(
                    id: .drv,
                    lever: .drv,
                    spendEur: effDrv,
                    normalYearTaxSaved: normSaved,
                    totalSeveranceYearSaved: sevSaved,
                    skontoEur: 0
                ))
                curTaxableAbf = nextAbf
                curFinal = nextFinal
                curNormalZve = nextNormZve
                curNormalTax = nextNormTax

            case .pvIab where effPv > 0:
                let iabDed = effPv * 0.5
                let nextBase = curBaseZve - iabDed
                let nextFinal = finalTaxFor(baseZve: nextBase, taxableAbf: curTaxableAbf)
                let sevSaved = max(0, curFinal - nextFinal)

                let nextNormZve = max(0, curNormalZve - iabDed)
                let nextNormTax = normalYearTaxFor(zve: nextNormZve)
                let normSaved = max(0, curNormalTax - nextNormTax)

                bars.append(LeverTaxSavingBar(
                    id: .pvIab,
                    lever: .pvIab,
                    spendEur: iabDed,
                    normalYearTaxSaved: normSaved,
                    totalSeveranceYearSaved: sevSaved,
                    skontoEur: 0
                ))
                curBaseZve = nextBase
                curFinal = nextFinal
                curNormalZve = nextNormZve
                curNormalTax = nextNormTax

            case .kvPrepay where kvPrep.deductibleAmount > 0:
                let nextBase = curBaseZve - kvPrep.deductibleAmount
                let nextFinal = finalTaxFor(baseZve: nextBase, taxableAbf: curTaxableAbf)
                let sevSaved = max(0, curFinal - nextFinal)

                let nextNormZve = max(0, curNormalZve - kvPrep.deductibleAmount)
                let nextNormTax = normalYearTaxFor(zve: nextNormZve)
                let normSaved = max(0, curNormalTax - nextNormTax)

                bars.append(LeverTaxSavingBar(
                    id: .kvPrepay,
                    lever: .kvPrepay,
                    spendEur: kvPrep.cashOut2027,
                    normalYearTaxSaved: normSaved,
                    totalSeveranceYearSaved: sevSaved,
                    skontoEur: kvPrep.discountEur
                ))
                curBaseZve = nextBase
                curFinal = nextFinal
                curNormalZve = nextNormZve
                curNormalTax = nextNormTax

            default:
                break
            }
        }
        return bars
    }

    private func computeSprinterWaterfall(
        into r: inout SimulationResult,
        partnerZve: Double,
        extraWk: Double,
        effBav: Double,
        effDrv: Double,
        effRuerup: Double,
        effPv: Double,
        kvDeductible: Double
    ) {
        let bonusGross = Double(input.fristMonate) * input.altesMonatsgehalt * input.turboFaktor
        let baseTaxableAbf = max(0, input.bruttoAbfindung - effBav - effDrv * 0.5)
        let fullTaxableAbf = max(0, input.bruttoAbfindung + bonusGross - effBav - effDrv * 0.5)

        let stdTl = compute2027Timeline(for: input, sprinter: false)
        let sprTl = compute2027Timeline(for: input, sprinter: true)

        let stdGross = stdTl.oldGross + stdTl.newGross
        let sprGross = sprTl.oldGross + sprTl.newGross

        let stdEmp = employeeSocialAndZve(gross: stdGross, kinderZahl: input.kinderZahl)
        let sprEmp = employeeSocialAndZve(gross: sprGross, kinderZahl: input.kinderZahl)

        let billableGkvMonths = (input.preExitGkv == .pflicht) ? max(0, input.fristMonate - 1) : input.fristMonate
        let gkvCost = Double(billableGkvMonths) * voluntaryGkvMonthly()

        let stdZveLevers = stdEmp.zve - extraWk + partnerZve - effRuerup - effPv * 0.5 - kvDeductible
        let sprZveLevers = sprEmp.zve - extraWk + partnerZve - gkvCost - effRuerup - effPv * 0.5 - kvDeductible

        let taxStdBase = calcTotalTaxWithKinder(rawBaseZve: stdZveLevers, abfindung: baseTaxableAbf, progressionIncome: stdTl.alg1Ersatz, isSplitting: input.isSplitting, churchRate: input.churchRate, churchRemission50: input.churchTaxPartialRemission, kinderZahl: input.kinderZahl).totalTax
        let taxSprBase = calcTotalTaxWithKinder(rawBaseZve: sprZveLevers, abfindung: baseTaxableAbf, progressionIncome: sprTl.alg1Ersatz, isSplitting: input.isSplitting, churchRate: input.churchRate, churchRemission50: input.churchTaxPartialRemission, kinderZahl: input.kinderZahl).totalTax
        let taxSprFull = calcTotalTaxWithKinder(rawBaseZve: sprZveLevers, abfindung: fullTaxableAbf, progressionIncome: sprTl.alg1Ersatz, isSplitting: input.isSplitting, churchRate: input.churchRate, churchRemission50: input.churchTaxPartialRemission, kinderZahl: input.kinderZahl).totalTax

        let extraTaxOnBonus = max(0, taxSprFull - taxSprBase)
        let nettoPraemie = max(0, bonusGross - extraTaxOnBonus)

        let netSalStd = annualNetSalary(annualGross: stdGross, isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl) + stdTl.alg1Ersatz
        let netSalSpr = annualNetSalary(annualGross: sprGross, isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl) + sprTl.alg1Ersatz
        let lostNetSalary = max(0, netSalStd - netSalSpr)

        let wealthNoTurbo = (stdGross - stdEmp.socialTotal) + stdTl.alg1Ersatz + baseTaxableAbf - taxStdBase
        let wealthSprBase = (sprGross - sprEmp.socialTotal) + sprTl.alg1Ersatz + baseTaxableAbf - taxSprBase
        let fuenftelAdvantage = (wealthSprBase - wealthNoTurbo) + lostNetSalary

        let rvLoss = Double(input.fristMonate) * min(input.altesMonatsgehalt, bbgRvYear / 12.0) * 0.186
        let alg1Loss = input.includeAlg1Loss ? min(Double(input.fristMonate), 12.0 / 4.333) * monthlyAlg1Net() : 0

        var rawItems: [(String, Double)] = [
            (L("+ Netto-Prämie", "+ Net Bonus"), nettoPraemie),
            (L("+ Fünftel (§ 34)", "+ 1/5 Rule (§ 34)"), fuenftelAdvantage),
            (L("− Netto-Gehalt", "− Net Salary"), -lostNetSalary),
            (L("− GKV Ruhenszeit", "− Waiting GKV"), -gkvCost),
            (L("− Rentenpunkte", "− Pension Pts"), -rvLoss)
        ]
        if input.includeAlg1Loss && alg1Loss > 0 {
            rawItems.append((L("− ALG-1 Sperrzeit", "− ALG 1 Suspension"), -alg1Loss))
        }

        var cursor = 0.0
        var steps: [WaterfallStep] = []
        for (label, delta) in rawItems {
            let next = cursor + delta
            steps.append(WaterfallStep(label: label, start: min(cursor, next), end: max(cursor, next), delta: delta, runningTotal: next, isTotal: false))
            cursor = next
        }
        r.sprinterNetGain = cursor
        steps.append(WaterfallStep(label: L("= Sprinter-Bilanz", "= Sprinter Balance"), start: min(0, cursor), end: max(0, cursor), delta: cursor, runningTotal: cursor, isTotal: true))
        r.waterfallSteps = steps
    }

    private func findMaxPartnerGrossForSplitting(
        ownPayrollBaseZve: Double,
        ownBaseWithLeversSingle: Double,
        ownBaseWithLeversSplit: Double,
        abfindung: Double,
        progressionIncome: Double
    ) -> Double {
        let singleBaseTax = calcTotalTaxWithKinder(
            rawBaseZve: ownPayrollBaseZve,
            abfindung: 0,
            progressionIncome: progressionIncome,
            isSplitting: false,
            churchRate: input.churchRate,
            churchRemission50: false,
            kinderZahl: input.kinderZahl
        ).totalTax
        let singleTotalTax = calcTotalTaxWithKinder(
            rawBaseZve: ownBaseWithLeversSingle,
            abfindung: abfindung,
            progressionIncome: progressionIncome,
            isSplitting: false,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax
        let abfTaxSingle = singleTotalTax - singleBaseTax

        let splitAtZeroBase = calcTotalTaxWithKinder(
            rawBaseZve: ownPayrollBaseZve,
            abfindung: 0,
            progressionIncome: progressionIncome,
            isSplitting: true,
            churchRate: input.churchRate,
            churchRemission50: false,
            kinderZahl: input.kinderZahl
        ).totalTax
        let splitAtZeroTotal = calcTotalTaxWithKinder(
            rawBaseZve: ownBaseWithLeversSplit,
            abfindung: abfindung,
            progressionIncome: progressionIncome,
            isSplitting: true,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax
        if (splitAtZeroTotal - splitAtZeroBase) >= abfTaxSingle - 1.0 {
            return 0
        }

        var lo = 0.0
        var hi = 250_000.0
        for _ in 0..<22 {
            let mid = (lo + hi) / 2.0
            let pZve = employeeSocialAndZve(gross: mid, kinderZahl: input.kinderZahl).zve
            let splitBaseTax = calcTotalTaxWithKinder(
                rawBaseZve: ownPayrollBaseZve + pZve,
                abfindung: 0,
                progressionIncome: progressionIncome,
                isSplitting: true,
                churchRate: input.churchRate,
                churchRemission50: false,
                kinderZahl: input.kinderZahl
            ).totalTax
            let splitTotalTax = calcTotalTaxWithKinder(
                rawBaseZve: ownBaseWithLeversSplit + pZve,
                abfindung: abfindung,
                progressionIncome: progressionIncome,
                isSplitting: true,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let abfTaxSplit = splitTotalTax - splitBaseTax

            if abfTaxSplit < abfTaxSingle - 1.0 { lo = mid } else { hi = mid }
        }
        return (lo / 500.0).rounded() * 500.0
    }

    func computeMarginalSeverancePoints() -> [MarginalSeverancePoint] {
        let tl = compute2027Timeline(for: input, sprinter: input.turboEnabled)
        let totalGross = tl.oldGross + tl.newGross
        let emp = employeeSocialAndZve(gross: totalGross, kinderZahl: input.kinderZahl)
        let partnerZve: Double = (input.isSplitting && input.partnerGehalt2027 > 0)
            ? employeeSocialAndZve(gross: input.partnerGehalt2027, kinderZahl: input.kinderZahl).zve
            : 0
        let rawBaseWithLevers = (emp.zve - max(0, input.extraWerbungskosten2027))
            + partnerZve
            - result.ruhensGkvTotal
            - result.solvedRuerup
            - (result.solvedPvPurchase * 0.5)
            - result.kvPrepayDeductibleAmount

        let baseTaxableAbf = max(0, result.effectiveAbfindung - result.solvedBav - result.solvedDrv * 0.5)
        let currentTotalTax = calcTotalTaxWithKinder(
            rawBaseZve: rawBaseWithLevers,
            abfindung: baseTaxableAbf,
            progressionIncome: result.alg1Ersatzleistung2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: input.churchTaxPartialRemission,
            kinderZahl: input.kinderZahl
        ).totalTax

        let tiers: [(Int, Double, String)] = [
            (10, 10_000, "+10k"),
            (20, 20_000, "+20k"),
            (50, 50_000, "+50k"),
            (75, 75_000, "+75k"),
            (100, 100_000, "+100k")
        ]

        return tiers.map { (id, extra, lbl) in
            let newTax = calcTotalTaxWithKinder(
                rawBaseZve: rawBaseWithLevers,
                abfindung: baseTaxableAbf + extra,
                progressionIncome: result.alg1Ersatzleistung2027,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let extraTax = max(0, newTax - currentTotalTax)
            let netGain = max(0, extra - extraTax)
            let ratePct = (extraTax / extra) * 100.0
            return MarginalSeverancePoint(
                id: id,
                extraGross: extra,
                label: lbl,
                netGain: netGain,
                extraTax: extraTax,
                marginalTaxRatePct: ratePct
            )
        }
    }

    private func formatMonthOffset(_ monthsFromJan2027: Int) -> String {
        let names = LocalizationManager.shared.monthNames()
        let total = max(0, monthsFromJan2027)
        let year = 2027 + total / 12
        let m = total % 12
        return "\(names[m]) \(year)"
    }

    private func computeReichweite(
        into r: inout SimulationResult,
        partnerZve: Double,
        extraWk: Double,
        effBav: Double,
        effDrv: Double,
        effRuerup: Double,
        effPv: Double,
        kvPrep: (monthlyBase: Double, gross3Yr: Double, discountEur: Double, cashOut2027: Double, deductibleAmount: Double)
    ) {
        let alg1 = monthlyAlg1Net()
        let postGkv = currentPostAlg1GkvMonthly()
        let netSalMonthly = annualNetSalary(
            annualGross: input.altesMonatsgehalt * 12.0,
            isSplitting: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        ) / 12.0
        let monthlyRate = input.realReturnPct / 100.0 / 12.0
        let startOffset = max(0, input.payoutMonth2027 - 1)
        let faOffset = 23 - startOffset
        r.faRefundMonthIndex = Double(max(1, faOffset))

        // Prepaid KV covers up to 36 months of self-paid health insurance (no double-counting)
        let prepaidMonths = kvPrep.cashOut2027 > 0 ? min(36, r.solvedKvMonths) : 0

        func simulateRunway(isSprinter: Bool) -> (months: Double, alg1End: Int, bridgeSafe: Bool, minPreRefundCash: Double, minPreRefundMonth: Int, realReturnImpact: Double, series: [Double], bars: [RunwayPhaseBar]) {
            let label = isSprinter ? "Sprinter" : "Standard"
            let abfGross = input.bruttoAbfindung + (isSprinter ? Double(input.fristMonate) * input.altesMonatsgehalt * input.turboFaktor : 0)
            let tl = compute2027Timeline(for: input, sprinter: isSprinter)
            let gross27 = tl.oldGross + tl.newGross
            let agFiktiv = effectiveAgFiktiv(for: input, totalGross2027: gross27).amount

            let taxPay = calcUpfrontPayrollTax(
                agFiktiv: agFiktiv,
                taxableAbfindung: max(0, abfGross - effBav - effDrv * 0.5),
                useSplittingPayroll: useSplittingForPayroll,
                churchRate: input.churchRate,
                kinderZahl: input.kinderZahl
            )
            let sofort = max(0, abfGross - effBav - effDrv - taxPay)

            let emp27 = employeeSocialAndZve(gross: gross27, kinderZahl: input.kinderZahl)
            let ruhens = isSprinter ? input.fristMonate : 0
            let sperr = (isSprinter && input.includeAlg1Loss) ? Int((12.0 / 4.333).rounded()) : 0
            let billableGkv = (input.preExitGkv == .pflicht) ? max(0, ruhens - 1) : ruhens
            let ruhensGkv = Double(billableGkv) * voluntaryGkvMonthly()
            let payrollBase = emp27.zve + partnerZve
            let baseZve = (emp27.zve - extraWk) + partnerZve - ruhensGkv

            let baseTax = calcTotalTaxWithKinder(rawBaseZve: payrollBase, abfindung: 0, isSplitting: input.isSplitting, churchRate: input.churchRate, churchRemission50: false, kinderZahl: input.kinderZahl).totalTax
            let salOverwithheld = compute2027SalaryWithholding(
                totalGross2027: gross27,
                workedMonths2027: tl.oldMonths + tl.newMonths,
                hasManualExtraGross: !input.hasSyncedNewJob2027 && input.neuesGehalt2027 > 0
            ).overwithheldSalaryTax2028
            let finalTax = calcTotalTaxWithKinder(
                rawBaseZve: baseZve - effRuerup - effPv * 0.5 - kvPrep.deductibleAmount,
                abfindung: max(0, abfGross - effBav - effDrv * 0.5),
                progressionIncome: tl.alg1Ersatz,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let faSettlement = (baseTax + salOverwithheld + taxPay) - finalTax

            var cash = max(0, sofort - effRuerup - kvPrep.cashOut2027 - input.upfrontSpend2027)

            let noticePhase = isSprinter ? 0 : input.fristMonate
            let severanceBridgeMonths = netSalMonthly > 0 ? max(0, Int((cash / netSalMonthly).rounded(.down))) : 0
            let sprinterBridgeMonths: Int = {
                guard isSprinter else { return 0 }
                if sperr > 0 && severanceBridgeMonths < sperr {
                    return min(severanceBridgeMonths, sperr)
                }
                return input.fristMonate
            }()
            let alg1Dur = max(0, input.alg1ClaimMonths - sperr)

            var series: [Double] = [cash]
            var bridgeSafe = true
            var minPreRefundCash = cash
            var minPreRefundMonth = 0
            var depletedMonth: Double = 72
            var realReturnCumulative: Double = 0
            var prepaidConsumed = 0

            for m in 1...72 {
                if m == max(1, faOffset) { cash += faSettlement }

                if !isSprinter {
                    if m <= noticePhase {
                        if input.includeSalarySurplus { cash += max(0, netSalMonthly - input.monthlyExpenses) }
                    } else if m <= noticePhase + alg1Dur {
                        cash -= max(0, input.monthlyExpenses - alg1)
                    } else {
                        let gkvCost = prepaidConsumed < prepaidMonths ? 0 : postGkv
                        if prepaidConsumed < prepaidMonths { prepaidConsumed += 1 }
                        cash -= (input.monthlyExpenses + gkvCost)
                    }
                } else {
                    if m <= sprinterBridgeMonths {
                        var gkvThisMonth = (input.preExitGkv == .pflicht && m == 1) ? 0 : voluntaryGkvMonthly()
                        if gkvThisMonth > 0 && prepaidConsumed < prepaidMonths {
                            gkvThisMonth = 0
                            prepaidConsumed += 1
                        }
                        cash -= max(0, input.monthlyExpenses - netSalMonthly + gkvThisMonth)
                    } else if m <= sprinterBridgeMonths + alg1Dur {
                        cash -= max(0, input.monthlyExpenses - alg1)
                    } else {
                        let gkvCost = prepaidConsumed < prepaidMonths ? 0 : postGkv
                        if prepaidConsumed < prepaidMonths { prepaidConsumed += 1 }
                        cash -= (input.monthlyExpenses + gkvCost)
                    }
                }

                if cash > 0 {
                    let delta = cash * monthlyRate
                    realReturnCumulative += delta
                    cash += delta
                }
                if m < max(1, faOffset) {
                    if cash < minPreRefundCash {
                        minPreRefundCash = cash
                        minPreRefundMonth = m
                    }
                    if cash < 0 { bridgeSafe = false }
                }
                if cash <= 0 && depletedMonth == 72 { depletedMonth = Double(m) }
                series.append(max(0, cash))
            }

            let endLabel = depletedMonth >= 72 ? "> 6 yrs" : formatMonthOffset(startOffset + Int(depletedMonth))
            var rawSegments: [(String, Double, Double)] = []
            var cursor = 0.0

            if !isSprinter {
                if noticePhase > 0 {
                    let end = min(depletedMonth, cursor + Double(noticePhase))
                    rawSegments.append(("Salary/Notice", cursor, end))
                    cursor = end
                }
            } else if sprinterBridgeMonths > 0 {
                let end = min(depletedMonth, cursor + Double(sprinterBridgeMonths))
                rawSegments.append(("Waiting Period", cursor, end))
                cursor = end
            }

            if alg1Dur > 0 && cursor < depletedMonth {
                let end = min(depletedMonth, cursor + Double(alg1Dur))
                rawSegments.append(("ALG 1", cursor, end))
                cursor = end
            }
            if cursor < depletedMonth {
                rawSegments.append(("Privateer", cursor, depletedMonth))
            }

            let bars: [RunwayPhaseBar] = rawSegments.enumerated().map { idx, seg in
                RunwayPhaseBar(
                    strategy: label,
                    phase: seg.0,
                    startMonth: seg.1,
                    endMonth: seg.2,
                    isLast: idx == rawSegments.count - 1,
                    endDateLabel: endLabel
                )
            }

            let initialSpan = isSprinter ? sprinterBridgeMonths : noticePhase
            let alg1End = startOffset + initialSpan + alg1Dur
            return (depletedMonth, alg1End, bridgeSafe, minPreRefundCash, minPreRefundMonth, realReturnCumulative, series, bars)
        }

        let std = simulateRunway(isSprinter: false)
        let spr = simulateRunway(isSprinter: true)

        r.standardRunwayMonths = std.months
        r.sprinterRunwayMonths = spr.months
        r.standardDepletionDate = std.months >= 72 ? L("> 6 Jahre", "> 6 years") : formatMonthOffset(startOffset + Int(std.months))
        r.sprinterDepletionDate = spr.months >= 72 ? L("> 6 Jahre", "> 6 years") : formatMonthOffset(startOffset + Int(spr.months))
        r.standardAlg1EndDate = formatMonthOffset(std.alg1End)
        r.sprinterAlg1EndDate = formatMonthOffset(spr.alg1End)
        r.standardBridgeSafe = std.bridgeSafe
        r.sprinterBridgeSafe = spr.bridgeSafe
        r.standardPreRefundLowEur = std.minPreRefundCash
        r.standardPreRefundLowDate = formatMonthOffset(startOffset + std.minPreRefundMonth)
        r.sprinterPreRefundLowEur = spr.minPreRefundCash
        r.sprinterPreRefundLowDate = formatMonthOffset(startOffset + spr.minPreRefundMonth)
        r.standardRealReturnImpactEur = std.realReturnImpact
        r.sprinterRealReturnImpactEur = spr.realReturnImpact
        r.runwayPhaseBars = std.bars + spr.bars

        let maxPlot = min(72, max(24, Int(max(std.months, spr.months)) + 4))
        var pts: [DualSeriesPoint] = []
        for m in 0...maxPlot {
            pts.append(DualSeriesPoint(
                x: Double(m),
                label: formatMonthOffset(startOffset + m),
                standardVal: std.series[m],
                sprinterVal: spr.series[m]
            ))
        }
        r.runwayCurve = pts
    }

    private func computeJobSwitch(
        into r: inout SimulationResult,
        partnerZve: Double,
        extraWk: Double,
        effBav: Double,
        effDrv: Double,
        effRuerup: Double,
        effPv: Double,
        kvPrep: (monthlyBase: Double, gross3Yr: Double, discountEur: Double, cashOut2027: Double, deductibleAmount: Double)
    ) {
        let oldAnnual = input.altesMonatsgehalt * 12.0
        let startOffset = max(0, input.payoutMonth2027 - 1)

        // 1-Way Sync from Inputs when New Job in 2027 is set
        let synced = input.hasSyncedNewJob2027
        let newAnnual = synced ? (input.newJobMonthlyGross * 12.0) : input.switchNewAnnualGross
        let stdOldMonths = computeOldJobMonths2027(for: input, sprinter: false)
        let sprOldMonths = computeOldJobMonths2027(for: input, sprinter: true)

        let pauseStd = synced
            ? min(48, max(0, (input.newJobStartMonth2027 - 1) - stdOldMonths))
            : min(48, max(0, input.switchStartDelayMonths))
        let pauseSpr = synced
            ? min(48, max(0, (input.newJobStartMonth2027 - 1) - sprOldMonths))
            : min(48, max(0, input.switchStartDelayMonths))

        let oldYr1Net = annualNetSalary(annualGross: oldAnnual, isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl)
        let newYr1Net = annualNetSalary(annualGross: newAnnual, isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl)
        r.isSwitchSyncedFromInputs = synced
        r.effectiveSwitchNewAnnualGross = newAnnual
        r.effectiveSwitchMonthlyNetDelta = (newYr1Net - oldYr1Net) / 12.0
        r.effectiveSwitchPauseStd = pauseStd
        r.effectiveSwitchPauseSpr = pauseSpr

        let growth = input.switchAnnualGrowthPct / 100.0
        let alg1 = monthlyAlg1Net()

        func simulateSwitch(isSprinter: Bool, delayMonths: Int) -> (curve: [Double], breakEvenYear: Double?) {
            let abfGross = input.bruttoAbfindung + (isSprinter ? Double(input.fristMonate) * input.altesMonatsgehalt * input.turboFaktor : 0)
            let tl = compute2027Timeline(for: input, sprinter: isSprinter)
            let gross27 = tl.oldGross + tl.newGross
            let agFiktiv = effectiveAgFiktiv(for: input, totalGross2027: gross27).amount

            let taxPay = calcUpfrontPayrollTax(
                agFiktiv: agFiktiv,
                taxableAbfindung: max(0, abfGross - effBav - effDrv * 0.5),
                useSplittingPayroll: useSplittingForPayroll,
                churchRate: input.churchRate,
                kinderZahl: input.kinderZahl
            )
            let sofort = max(0, abfGross - effBav - effDrv - taxPay)
            let emp27 = employeeSocialAndZve(gross: gross27, kinderZahl: input.kinderZahl)
            let ruhens = isSprinter ? input.fristMonate : 0
            let billableGkv = (input.preExitGkv == .pflicht) ? max(0, ruhens - 1) : ruhens
            let ruhensGkv = Double(billableGkv) * voluntaryGkvMonthly()
            let payrollBase = emp27.zve + partnerZve
            let baseZve = (emp27.zve - extraWk) + partnerZve - ruhensGkv
            let baseTax = calcTotalTaxWithKinder(rawBaseZve: payrollBase, abfindung: 0, isSplitting: input.isSplitting, churchRate: input.churchRate, churchRemission50: false, kinderZahl: input.kinderZahl).totalTax
            let salOverwithheld = compute2027SalaryWithholding(
                totalGross2027: gross27,
                workedMonths2027: tl.oldMonths + tl.newMonths,
                hasManualExtraGross: !input.hasSyncedNewJob2027 && input.neuesGehalt2027 > 0
            ).overwithheldSalaryTax2028
            let finalTax = calcTotalTaxWithKinder(
                rawBaseZve: baseZve - effRuerup - effPv * 0.5 - kvPrep.deductibleAmount,
                abfindung: max(0, abfGross - effBav - effDrv * 0.5),
                progressionIncome: tl.alg1Ersatz,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let faSettlement = (baseTax + salOverwithheld + taxPay) - finalTax

            var delta = sofort - effRuerup - ruhensGkv - kvPrep.cashOut2027
            var curve: [Double] = [delta]
            var breakEven: Double? = nil

            // Month-by-month 180-month (15-year) comparison so pauses > 12 months and
            // ongoing monthly living expenses (`input.monthlyExpenses` from Reichweite) before
            // the new job starts are modeled accurately year over year.
            var yearStartDelta = delta
            var yearlyDeltas: [Double] = [delta]
            let clampedDelay = max(0, delayMonths)
            let faOffset = max(1, 23 - startOffset)

            for m in 1...180 {
                if m == faOffset { delta += faSettlement }
                let yrIdx = (m - 1) / 12
                let yrNumber = yrIdx + 1
                let growthMult = pow(1.0 + growth, Double(yrIdx))
                let oldNetMo = annualNetSalary(annualGross: oldAnnual * growthMult, isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl) / 12.0
                let newNetMo = annualNetSalary(annualGross: newAnnual * growthMult, isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl) / 12.0

                let isPausedBeforeNewJob = m <= clampedDelay
                let switchMoIncome: Double = {
                    if !isPausedBeforeNewJob {
                        return newNetMo
                    }
                    // During pause before new job starts: Standard receives ALG 1 (up to claim months),
                    // Sprinter has no ALG 1 during gap, and both incur monthly living expenses from Reichweite.
                    let alg1Mo = (!isSprinter && m <= input.alg1ClaimMonths) ? alg1 : 0.0
                    return alg1Mo - input.monthlyExpenses
                }()

                let monthDiff = switchMoIncome - oldNetMo
                delta += monthDiff

                if m % 12 == 0 {
                    let prevYrDelta = yearStartDelta
                    if breakEven == nil && prevYrDelta >= 0 && delta < 0 {
                        let span = prevYrDelta - delta
                        let frac = span > 0 ? min(1.0, max(0.0, prevYrDelta / span)) : 0.0
                        breakEven = Double(yrNumber - 1) + frac
                    }
                    yearlyDeltas.append(delta)
                    yearStartDelta = delta
                }
            }
            curve = yearlyDeltas
            return (curve, breakEven)
        }

        let std = simulateSwitch(isSprinter: false, delayMonths: pauseStd)
        let spr = simulateSwitch(isSprinter: true, delayMonths: pauseSpr)

        r.breakEvenYearStandard = std.breakEvenYear
        r.breakEvenYearSprinter = spr.breakEvenYear
        r.breakEvenDateStandard = std.breakEvenYear.map { formatMonthOffset(startOffset + Int(($0 * 12.0).rounded())) }
        r.breakEvenDateSprinter = spr.breakEvenYear.map { formatMonthOffset(startOffset + Int(($0 * 12.0).rounded())) }
        r.switchDeltaYear5Std = std.curve[5]
        r.switchDeltaYear5Spr = spr.curve[5]
        r.switchDeltaYear10Std = std.curve[10]
        r.switchDeltaYear10Spr = spr.curve[10]

        var pts: [DualSeriesPoint] = []
        for y in 0...15 {
            pts.append(DualSeriesPoint(
                x: Double(y),
                label: "Year \(y) (\(2027 + y))",
                standardVal: std.curve[y],
                sprinterVal: spr.curve[y]
            ))
        }
        r.switchCurve = pts
    }
}

// MARK: - Root Adaptive Navigation Container (iPhone Large-Title 5-Tab + iPad Live Split-Screen)

struct MainTabContainerView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @ObservedObject private var loc = LocalizationManager.shared
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage("abfindungs_theme") private var themeMode: String = "dark"
    @State private var selectedTab: Int = 0
    @State private var selectedInfoTopic: StatutoryTopic?
    @State private var showSettingsSheet: Bool = false
    @State private var pdfOptions = PDFExportOptions()
    @State private var pdfShareItem: IdentifiableURL?

    // iPad Split-Screen State
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var iPadSidebarPane: IPadSidebarPane = .eingaben
    @State private var iPadDetailPane: IPadDetailPane = .ergebnis

    private var resolvedColorScheme: ColorScheme? {
        switch themeMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    private var activeGuideTabIndex: Int {
        horizontalSizeClass == .regular ? iPadDetailPane.tabIndexForGuide : selectedTab
    }

    var body: some View {
        let _ = loc.language
        Group {
            if horizontalSizeClass == .regular {
                iPadWorkspaceView
            } else {
                iPhoneTabView
            }
        }
        .id(loc.language)
        .onChange(of: loc.language) { _, _ in
            engine.recalculate()
        }
        .preferredColorScheme(resolvedColorScheme)
        .sheet(item: $selectedInfoTopic) { topic in
            StatutoryInfoSheetView(topic: topic)
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsAndPDFSheetView(
                selectedTab: activeGuideTabIndex,
                themeMode: $themeMode,
                pdfOptions: $pdfOptions,
                onOpenRecht2027: {
                    showSettingsSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        selectedInfoTopic = .law2027
                    }
                },
                onResetAll: {
                    engine.resetAllInputs()
                    showSettingsSheet = false
                },
                onExportPDF: { opts in
                    pdfOptions = opts
                    showSettingsSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        exportVisualPDF(options: opts)
                    }
                }
            )
        }
        .sheet(item: $pdfShareItem) { item in
            ShareSheet(items: [item.url])
        }
    }

    // MARK: iPadOS Live Split-Screen Workspace

    private var iPadWorkspaceView: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            VStack(spacing: 0) {
                Picker("Sidebar", selection: $iPadSidebarPane) {
                    ForEach(IPadSidebarPane.allCases) { pane in
                        Text(pane.displayName).tag(pane)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                if iPadSidebarPane == .eingaben {
                    InputsTabView(selectedInfoTopic: $selectedInfoTopic, showStickyBar: false)
                } else {
                    #if PRO_ENABLED
                    TaxOptimizationTabView(selectedInfoTopic: $selectedInfoTopic, showStickyBar: false)
                    #else
                    ProGuideTabView(kind: .tax, selectedInfoTopic: $selectedInfoTopic)
                    #endif
                }
            }
            .navigationTitle(L("AbfindungsPilot", "SeverancePilot"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        selectedInfoTopic = .law2027
                    } label: {
                        Label(L("Recht 2027", "Tax Law 2027"), systemImage: "scale.3d")
                            .font(.caption.weight(.semibold))
                    }
                }
                if iPadSidebarPane == .steuer {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            selectedInfoTopic = .solverModes
                        } label: {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.blue)
                        }
                        .accessibilityLabel("Tax Levers & Solver Info")
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 390, ideal: 425, max: 465)
        } detail: {
            Group {
                switch iPadDetailPane {
                case .ergebnis:
                    ResultsTabView(
                        selectedInfoTopic: $selectedInfoTopic,
                        onOpenPDFOptions: { showSettingsSheet = true }
                    )
                case .reichweite:
                    #if PRO_ENABLED
                    ReichweiteTabView(selectedInfoTopic: $selectedInfoTopic)
                    #else
                    ProGuideTabView(kind: .runway, selectedInfoTopic: $selectedInfoTopic)
                    #endif
                case .jobSwitch:
                    #if PRO_ENABLED
                    JobSwitchTabView(selectedInfoTopic: $selectedInfoTopic)
                    #else
                    ProGuideTabView(kind: .jobSwitch, selectedInfoTopic: $selectedInfoTopic)
                    #endif
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Picker("View", selection: $iPadDetailPane) {
                            ForEach(IPadDetailPane.allCases) { pane in
                                Text(pane.displayName).tag(pane)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 340)

                        if let topic = iPadDetailPane.infoTopic {
                            Button {
                                selectedInfoTopic = topic
                            } label: {
                                Image(systemName: "info.circle")
                                    .font(.subheadline)
                                    .foregroundStyle(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        themeMode = (themeMode == "dark") ? "light" : "dark"
                    } label: {
                        Image(systemName: themeMode == "dark" ? "sun.max.fill" : "moon.fill")
                            .foregroundStyle(themeMode == "dark" ? .yellow : .indigo)
                    }
                    Button {
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
    }

    // MARK: iPhone 5-Tab Layout (Native Large Left-Aligned Titles)

    private var iPhoneTabView: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                InputsTabView(selectedInfoTopic: $selectedInfoTopic)
                    .navigationTitle(L("AbfindungsPilot", "SeverancePilot"))
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar { sharedToolbar(infoTopic: nil) }
            }
            .tabItem { Label(L("Eingaben", "Inputs"), systemImage: "slider.horizontal.3") }
            .tag(0)

            NavigationStack {
                Group {
                    #if PRO_ENABLED
                    TaxOptimizationTabView(selectedInfoTopic: $selectedInfoTopic)
                    #else
                    ProGuideTabView(kind: .tax, selectedInfoTopic: $selectedInfoTopic)
                    #endif
                }
                .navigationTitle(L("Steuer-Hebel", "Tax Levers"))
                .navigationBarTitleDisplayMode(.large)
                .toolbar { sharedToolbar(infoTopic: .solverModes) }
            }
            .tabItem { Label(L("Steuer", "Tax"), systemImage: "wand.and.stars") }
            .tag(1)

            NavigationStack {
                ResultsTabView(
                    selectedInfoTopic: $selectedInfoTopic,
                    onOpenPDFOptions: { showSettingsSheet = true }
                )
                .navigationTitle(L("Ergebnis 2027", "Results 2027"))
                .navigationBarTitleDisplayMode(.large)
                .toolbar { sharedToolbar(infoTopic: nil) }
            }
            .tabItem { Label(L("Ergebnis", "Results"), systemImage: "chart.pie.fill") }
            .tag(2)

            NavigationStack {
                Group {
                    #if PRO_ENABLED
                    ReichweiteTabView(selectedInfoTopic: $selectedInfoTopic)
                    #else
                    ProGuideTabView(kind: .runway, selectedInfoTopic: $selectedInfoTopic)
                    #endif
                }
                .navigationTitle(L("Reichweite", "Runway"))
                .navigationBarTitleDisplayMode(.large)
                .toolbar { sharedToolbar(infoTopic: .reichweiteOverview) }
            }
            .tabItem { Label(L("Reichweite", "Runway"), systemImage: "hourglass") }
            .tag(3)

            NavigationStack {
                Group {
                    #if PRO_ENABLED
                    JobSwitchTabView(selectedInfoTopic: $selectedInfoTopic)
                    #else
                    ProGuideTabView(kind: .jobSwitch, selectedInfoTopic: $selectedInfoTopic)
                    #endif
                }
                .navigationTitle(L("Gehalts-Switch", "Job-Switch"))
                .navigationBarTitleDisplayMode(.large)
                .toolbar { sharedToolbar(infoTopic: .jobSwitchOverview) }
            }
            .tabItem { Label(L("Switch", "Switch"), systemImage: "arrow.left.arrow.right") }
            .tag(4)
        }
    }

    @ToolbarContentBuilder
    private func sharedToolbar(infoTopic: StatutoryTopic?) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                selectedInfoTopic = .law2027
            } label: {
                Label(L("Recht 2027", "Law 2027"), systemImage: "scale.3d")
                    .font(.caption.weight(.semibold))
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if let infoTopic {
                Button {
                    selectedInfoTopic = infoTopic
                } label: {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.blue)
                }
                .accessibilityLabel("Tab Overview")
            }
            Button {
                themeMode = (themeMode == "dark") ? "light" : "dark"
            } label: {
                Image(systemName: themeMode == "dark" ? "sun.max.fill" : "moon.fill")
                    .foregroundStyle(themeMode == "dark" ? .yellow : .indigo)
            }
            Button {
                showSettingsSheet = true
            } label: {
                Image(systemName: "gearshape")
            }
        }
    }

    @MainActor
    private func exportVisualPDF(options: PDFExportOptions) {
        triggerLightHaptic()
        if let url = VisualPDFReportGenerator.generate(
            input: engine.input,
            result: engine.result,
            options: options
        ) {
            self.pdfShareItem = IdentifiableURL(url: url)
        }
    }
}

// MARK: - Settings, Reset & Visual Multi-Page PDF Sheet

struct SettingsAndPDFSheetView: View {
    let selectedTab: Int
    @Binding var themeMode: String
    @Binding var pdfOptions: PDFExportOptions
    let onOpenRecht2027: () -> Void
    let onResetAll: () -> Void
    let onExportPDF: (PDFExportOptions) -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var engine: TaxEngineHost
    @ObservedObject private var loc = LocalizationManager.shared
    @AppStorage("biometric_lock_enabled") private var biometricLockEnabled: Bool = false
    @State private var draftOptions: PDFExportOptions
    @State private var showResetConfirm: Bool = false
    @State private var showScenarioSheet: Bool = false
    @State private var showNegotiationSheet: Bool = false

    init(
        selectedTab: Int,
        themeMode: Binding<String>,
        pdfOptions: Binding<PDFExportOptions>,
        onOpenRecht2027: @escaping () -> Void,
        onResetAll: @escaping () -> Void,
        onExportPDF: @escaping (PDFExportOptions) -> Void
    ) {
        self.selectedTab = selectedTab
        self._themeMode = themeMode
        self._pdfOptions = pdfOptions
        self.onOpenRecht2027 = onOpenRecht2027
        self.onResetAll = onResetAll
        self.onExportPDF = onExportPDF
        self._draftOptions = State(initialValue: pdfOptions.wrappedValue)
    }

    private var activeTabGuide: (title: String, summary: String) {
        switch selectedTab {
        case 0:
            return (L("Eingaben & § 32b-Zeitstrahl", "Inputs & § 32b Timeline"), L("Erfassen Sie Abfindung (bis 1 Mio. € oder antippen für exakten Betrag), Gehalt, Austritt, Frist und Zusatz-Werbungskosten (> 1.430 €). ALG-1-Monate fließen automatisch in § 32b ein.", "Set severance gross (up to 1M € or tap to enter exact amount), salary, exit date, notice period, and additional exit expenses above 1,430 €. Gap months with ALG 1 feed into § 32b progression automatically."))
        case 1:
            if AppConfig.enableProModules {
                return (L("Steuer-Hebel (5 Hebel)", "Tax Levers (5 Levers)"), L("Steuern Sie bAV (mit Exakt-Cap-Rechner), Rürup, DRV V0210 (mit Defizit-Rechner), PV-IAB und KV/PV-Vorauszahlung manuell oder per Auto-Solver.", "Configure bAV (with Exact Cap Calculator), Rürup, DRV V0210 (with Deficit Calculator), PV-IAB, and up to 3 years of Health/Care Insurance prepayments manually or via Auto-Solver."))
            } else {
                return (L("5-Hebel Steuer-Guide (2027)", "5-Lever Tax Guide (2027)"), L("Kompakter Referenz-Guide zu bAV (§ 3 Nr. 63), Rürup (§ 10), DRV V0210, PV-IAB (§ 7g) und KV/PV-Vorauszahlung mit gesetzlichen 2027er Grenzen.", "Compact reference guide covering bAV (§ 3 Nr. 63), Rürup (§ 10), DRV V0210, PV-IAB (§ 7g), and KV/PV prepayment with 2027 statutory limits."))
            }
        case 2:
            if AppConfig.enableProModules {
                return (L("Ergebnis 2027 / 2028", "Results 2027 / 2028"), L("Trennt Netto-Auszahlung (Sofort 2027 + ca. Dez. 2028 FA) vom gebundenen Altersvorsorge-Kapital und zeigt die reale Abfindungs-Ersparnis gegenüber einem Normaljahr.", "Separates liquid Net Payout (2027 Immediate + ~Dec 2028 Refund) from locked retirement capital and shows true severance savings vs. a normal year."))
            } else {
                return (L("Ergebnis 2027 / 2028", "Results 2027 / 2028"), L("Zeigt Sofort-Netto 2027, FA-Erstattung ca. Dez. 2028 (§ 34), Steuerlast, Grenzsteuer (+10.000 €), Sprinter-Brücke und die Detail-Tabellen 1–3.", "Shows 2027 Immediate Net, ~Dec 2028 FA Refund (§ 34), final tax, +10,000 € marginal tax check, Sprinter bridge, and Detailed Tables 1–3."))
            }
        case 3:
            if AppConfig.enableProModules {
                return (L("Reichweite / Cash-Burn", "Runway / Cash-Burn"), L("Simuliert Ihre Reichweite ohne Job inkl. Puffer-Logik, ALG 1, GKV nach ALG 1 (0 € in vorausbezahlten Monaten), Real-Rendite nach Steuern und Dez.-2028-Brücke.", "Simulates survival runway without a job including buffer logic, ALG 1, post-ALG 1 insurance (automatically 0 € during prepaid months), after-tax real return, and the ~Dec 2028 bridge."))
            } else {
                return (L("Reichweiten- & Cash-Burn-Guide", "Runway & Cash-Burn Guide"), L("Erklärt die Phasen nach Austritt: Ruhenszeit (§ 158 SGB III), ALG-1-Anspruch, freiwillige GKV nach ALG 1 und die Dez.-2028-Erstattung.", "Explains post-exit phases: waiting period (§ 158 SGB III), ALG 1 entitlement, voluntary GKV after ALG 1, and the ~Dec 2028 refund."))
            }
        default:
            if AppConfig.enableProModules {
                return (L("Gehalts-Switch & Break-Even", "Job-Switch & Break-Even"), L("Synchronisiert Neu-Job 2027 und Pause automatisch aus Eingaben (oder frei einstellbar ohne Neu-Job 2027) für den mehrjährigen Break-Even-Vergleich.", "Auto-syncs your 2027 new job salary and start gap from Inputs (or unlocks manual entry when no 2027 job is set) to compute exact multi-year break-even."))
            } else {
                return (L("Gehalts-Switch & Break-Even Guide", "Job-Switch & Break-Even Guide"), L("Erläutert den langfristigen Vergleich zwischen altem Gehalt und Abfindung + Neustart sowie den Effekt des Startmonats (§ 32b).", "Explains the long-term comparison between staying in your old job vs. severance + new start, plus start-month timing (§ 32b)."))
            }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section(L("Sprache / Language", "Language / Sprache")) {
                    Picker(L("Sprache", "Language"), selection: $loc.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.label).tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(L("Aktive Ansicht · Kurz-Guide", "Active View · Quick Guide")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(activeTabGuide.title)
                            .font(.subheadline.weight(.semibold))
                        Text(activeTabGuide.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section(L("Visueller A4 PDF-Report (Charts & Tabellen)", "Visual A4 PDF Report (Charts & Tables)")) {
                    if AppConfig.enableProModules {
                        Text(L("Seiten 1–4 (Eingaben, Steuer-Hebel, Ergebnis-Charts & Tabellen 1–4) sind immer enthalten:",
                               "Pages 1–4 (Inputs, Tax Levers, Results Charts & Full Tables 1–4) are always included:"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Toggle(isOn: $draftOptions.includeReichweite) {
                            Text(L("Seite 5: Reichweite (Zeitstrahl & Kurve)", "Page 5: Runway (Timeline & Cash Curve)"))
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.88)
                        }
                        Toggle(isOn: $draftOptions.includeJobSwitch) {
                            Text(L("Seite 6: Gehalts-Switch (Break-Even)", "Page 6: Job-Switch (Break-Even Curve)"))
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.88)
                        }
                    } else {
                        Text(L("Enthält Eingaben, Ergebnis-Charts (inkl. Sprinter-Brücke) & Detail-Tabellen 1–3.",
                               "Includes Inputs, Results Charts (incl. Sprinter Bridge) & Detailed Tables 1–3."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        onExportPDF(draftOptions)
                    } label: {
                        Label(L("A4 PDF-Report erstellen & teilen", "Generate & Share PDF Report"), systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                    }
                }

                Section(L("Szenarien & Biometrie (Lokal)", "Scenarios & Biometrics (Local)")) {
                    Button {
                        showScenarioSheet = true
                    } label: {
                        HStack {
                            Label(L("Szenarien speichern & vergleichen", "Save & Compare Scenarios"), systemImage: "square.stack.3d.up")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(engine.savedScenarios.count)")
                                .font(.caption.bold().monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        showNegotiationSheet = true
                    } label: {
                        HStack {
                            Label(L("Verhandlungs-Check (+10k bis +100k €)", "Negotiation Check (+10k to +100k €)"), systemImage: "chart.bar.xaxis")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("§ 34")
                                .font(.caption.bold().monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    Toggle(isOn: $biometricLockEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L("Face ID / Touch ID App-Sperre", "Face ID / Touch ID App Lock"))
                                .font(.subheadline.weight(.medium))
                            Text(L("Schützt Gehalts- & Abfindungsdaten lokal auf dem Gerät", "Protects salary & severance data locally on device"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(.blue)
                }

                Section(L("Darstellung & Recht 2027", "Appearance & 2027 Law")) {
                    Picker(L("Design", "Theme"), selection: $themeMode) {
                        Text(L("Dunkel", "Dark")).tag("dark")
                        Text(L("Hell", "Light")).tag("light")
                        Text(L("System", "System")).tag("system")
                    }
                    .pickerStyle(.segmented)

                    Button {
                        onOpenRecht2027()
                    } label: {
                        Label(L("Rechengrößen & Steuerrecht 2027", "View 2027 Tax Parameters & Law"), systemImage: "scale.3d")
                    }
                }

                Section(L("Daten zurücksetzen", "Reset Data")) {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label(L("Alle Eingaben zurücksetzen", "Reset All Inputs to Default"), systemImage: "arrow.counterclockwise")
                    }
                }

                Section {
                    Text(L("Unverbindliche Schätzung & Modellrechnung (2027). Keine Steuer-, Rechts- oder Abfindungsberatung. Keine Haftung.", "Non-binding estimate & simulation (2027). Not tax, legal, or severance advice. No legal liability."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(L("Rechtlicher Hinweis (§ 2 StBerG)", "Legal Notice (§ 2 StBerG)"))
                } footer: {
                    HStack {
                        Spacer()
                        Text("\(AppConfig.appVersion) (\(AppConfig.enableProModules ? "Pro" : "Basic"))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.top, 4)
                }
            }
            .navigationTitle(L("Einstellungen & Report", "Settings & Report"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
            .sheet(isPresented: $showScenarioSheet) {
                ScenarioSaveAndCompareSheet()
                    .environmentObject(engine)
            }
            .sheet(isPresented: $showNegotiationSheet) {
                NegotiationCheckSheet()
                    .environmentObject(engine)
            }
            .confirmationDialog(L("Alle Eingaben zurücksetzen?", "Reset all inputs?"), isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button(L("Zurücksetzen", "Reset"), role: .destructive) {
                    onResetAll()
                }
                Button(L("Abbrechen", "Cancel"), role: .cancel) {}
            } message: {
                Text(AppConfig.enableProModules
                     ? L("Alle Werte in Eingaben, Steuer-Hebel, Reichweite und Switch werden auf Standardwerte zurückgesetzt.", "All values across Inputs, Tax Levers, Runway, and Job-Switch will be restored to defaults.")
                     : L("Alle Werte in Eingaben werden auf die Standardwerte zurückgesetzt.", "All values in Inputs will be restored to defaults."))
            }
        }
    }
}

// MARK: - Sticky Bottom KPI Bar

struct StickyKPIBar: View {
    @EnvironmentObject var engine: TaxEngineHost

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 6) {
                kpiCol(title: L("Sofort 2027", "2027 Net"), value: eur(engine.result.sofortNetto2027), color: .orange)
                Divider().frame(height: 26)
                kpiCol(title: L("FA ca. Dez. 2028", "~Dec 2028 FA"), value: eur(engine.result.finanzamtRefundOct2028, showPlus: true), color: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                Divider().frame(height: 26)
                kpiCol(title: L("Netto-Auszahlung", "Net Payout"), value: eur(engine.result.barNettoAbfindung), color: .blue)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial)
        }
    }

    private func kpiCol(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.callout.bold())
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.2), value: value)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Reusable Compact Slider Row

struct CompactSliderRow: View {
    let title: String
    var subtitle: String? = nil
    var topic: StatutoryTopic? = nil
    @Binding var selectedInfoTopic: StatutoryTopic?
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    var valueFormatter: (Double) -> String = { eur($0) }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        if let topic {
                            InfoIconButton(topic: topic, selectedTopic: $selectedInfoTopic)
                        }
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 6)
                Text(valueFormatter(value))
                    .font(.subheadline.bold())
                    .monospacedDigit()
                    .lineLimit(1)
            }
            Slider(value: $value, in: range, step: step)
                .controlSize(.small)
        }
        .padding(.vertical, 1)
    }
}

// MARK: - Adaptive 1M Severance Slider + Tappable Exact Input

struct AdaptiveAbfindungSliderRow: View {
    @Binding var amount: Double
    @State private var showExactInputAlert = false
    @State private var exactInputText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(L("Abfindung Brutto", "Severance Gross"))
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Spacer(minLength: 6)
                Button {
                    exactInputText = "\(Int(amount.rounded()))"
                    showExactInputAlert = true
                } label: {
                    HStack(spacing: 4) {
                        Text(eur(amount))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                        Image(systemName: "pencil")
                            .font(.caption2.weight(.semibold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.blue.opacity(0.12))
                    .foregroundStyle(.blue)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Enter exact severance gross")
            }

            Slider(
                value: Binding(
                    get: { AdaptiveAbfindungCurve.position(for: amount) },
                    set: { amount = AdaptiveAbfindungCurve.amount(for: $0) }
                ),
                in: 0...100
            )
            .controlSize(.small)

            HStack {
                Text("10k")
                Spacer()
                Text("200k")
                Spacer()
                Text("500k")
                    .padding(.leading, 18)
                Spacer()
                Text("1M €")
            }
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 1)
        .alert(L("Abfindung Brutto (€)", "Severance Gross (€)"), isPresented: $showExactInputAlert) {
            TextField(L("z. B. 342500", "e.g. 342500"), text: $exactInputText)
                .keyboardType(.numberPad)
            Button(L("Übernehmen", "Apply")) {
                let digitsOnly = exactInputText.filter { $0.isNumber }
                if let parsed = Double(digitsOnly) {
                    amount = min(2_000_000, max(0, parsed))
                }
            }
            Button(L("Abbrechen", "Cancel"), role: .cancel) {}
        } message: {
            Text(L("Geben Sie den exakten Brutto-Abfindungsbetrag aus Ihrem Angebot ein.", "Enter the exact gross severance amount from your agreement."))
        }
    }
}

// MARK: - Tab 1: Inputs (3-Card Layout: Basisdaten & Sprinter, Neu-Job & ALG 1, Familie & Steuern)

struct InputsTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?
    var showStickyBar: Bool = true

    private let kinderOptions: [Double] = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0]
    private var monthNames: [String] { LocalizationManager.shared.monthNames() }

    var body: some View {
        Form {
            // Card 1: Core Data & Sprinter
            Section {
                AdaptiveAbfindungSliderRow(amount: $engine.input.bruttoAbfindung)

                CompactSliderRow(
                    title: L("Altes Monatsbrutto", "Old Monthly Gross"),
                    selectedInfoTopic: $selectedInfoTopic,
                    value: $engine.input.altesMonatsgehalt,
                    range: 3_000...20_000,
                    step: 250
                )

                HStack(spacing: 8) {
                    Text(L("Austrittsmonat 2027", "Exit Month 2027"))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Picker("", selection: $engine.input.payoutMonth2027) {
                        ForEach(1...12, id: \.self) { m in
                            Text("\(monthNames[m - 1]) 2027").tag(m)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .lineLimit(1)
                }

                Stepper(value: $engine.input.fristMonate, in: 1...12) {
                    HStack {
                        Text(L("Kündigungsfrist", "Notice Period"))
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Text("\(engine.input.fristMonate) \(L("Mon.", "mo."))")
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                }

                Toggle(isOn: $engine.input.turboEnabled) {
                    HStack(spacing: 5) {
                        Text(L("Sprinter-Option (Sofort-Austritt)", "Sprinter Option (Immediate Exit)"))
                            .font(.subheadline.weight(.medium))
                        Button {
                            selectedInfoTopic = .alg1Rules
                        } label: {
                            Image(systemName: "questionmark.circle")
                                .font(.subheadline)
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Sprinter, Waiting Period & Suspension Info")
                    }
                }
                .tint(.orange)

                if engine.input.turboEnabled {
                    CompactSliderRow(
                        title: L("Sprinter-Faktor", "Sprinter Multiplier"),
                        subtitle: "Bonus: \(eur(engine.result.sprinterBonusGross, showPlus: true))",
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.turboFaktor,
                        range: 0.5...2.0,
                        step: 0.1,
                        valueFormatter: { String(format: "%.1fx", $0) }
                    )

                    Toggle(isOn: $engine.input.includeAlg1Loss) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(L("ALG-1-Sperrzeit abziehen (12 Wo.)", "Deduct ALG 1 Suspension (12 wks)"))
                                .font(.subheadline.weight(.medium))
                            Text(engine.input.includeAlg1Loss
                                 ? L("Sperrzeit aktiv → \(max(0, engine.input.alg1ClaimMonths - 3)) Mon. ALG 1 nach Puffer", "Suspension active → \(max(0, engine.input.alg1ClaimMonths - 3)) mo. ALG 1 after buffer")
                                 : L("Ohne Sperrzeit → \(engine.input.alg1ClaimMonths) Mon. ALG 1 nach Ruhenszeit", "No suspension → \(engine.input.alg1ClaimMonths) mo. ALG 1 after waiting period"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if engine.result.sprinterNetGain < 0 {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .padding(.top, 1)
                            Text(L("Rechnerisch negativ (\(eur(engine.result.sprinterNetGain))): Aktive Steuer-Hebel senken Ihr Basis-zvE bereits stark — der zusätzliche § 34-Vorteil des Sprinters entfällt weitgehend.",
                                   "Mathematically negative (\(eur(engine.result.sprinterNetGain))): Active tax levers already reduce your base taxable income — Sprinter's extra § 34 advantage largely disappears."))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(L("AG-Fiktivgehalt (LSt)", "Employer Ref. Salary (LSt)"))
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        InfoIconButton(topic: .agFiktiv, selectedTopic: $selectedInfoTopic)
                        Spacer()
                        if !engine.result.isAgFiktivAutoDefault {
                            Button("Auto") {
                                engine.input.agFiktivGehalt = 0
                            }
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.borderless)
                        }
                        Text(eur(engine.result.effectiveAgFiktiv))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { engine.result.effectiveAgFiktiv },
                            set: { newVal in
                                let autoVal = engine.autoAgFiktivPreview()
                                engine.input.agFiktivGehalt = abs(newVal - autoVal) < 1 ? 0 : newVal
                            }
                        ),
                        in: 30_000...200_000,
                        step: 2_500
                    )
                    .controlSize(.small)
                }
                .padding(.vertical, 1)
            } header: {
                Text(L("A · Basisdaten & Sprinter", "A · Core Data & Sprinter")).font(.caption.weight(.semibold))
            }

            // Card 2: New Job & ALG 1 in 2027 (§ 32b)
            Section {
                HStack(spacing: 8) {
                    Text(L("Neuer Job in 2027", "New Job in 2027"))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Picker("", selection: $engine.input.newJobStartMonth2027) {
                        Text(L("Kein Neu-Job", "No New Job")).tag(0)
                        ForEach(2...12, id: \.self) { m in
                            Text("\(L("Ab", "From")) \(monthNames[m - 1]) 2027").tag(m)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .lineLimit(1)
                }

                if engine.input.hasSyncedNewJob2027 {
                    CompactSliderRow(
                        title: L("Neues Monatsbrutto", "New Monthly Gross"),
                        subtitle: L("\(engine.result.newJobMonths2027) Mon. in 2027 = \(eur(engine.result.newJobGross2027)) · Synchron mit Switch", "\(engine.result.newJobMonths2027) mo. in 2027 = \(eur(engine.result.newJobGross2027)) · Synced to Switch"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.newJobMonthlyGross,
                        range: 2_000...20_000,
                        step: 250
                    )
                } else {
                    CompactSliderRow(
                        title: L("Neues Monatsbrutto", "New Monthly Gross"),
                        subtitle: L("Deaktiviert — oben erst Startmonat in 2027 wählen", "Deactivated — select a 2027 start month above to enable"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: .constant(0),
                        range: 0...20_000,
                        step: 250
                    )
                    .disabled(true)
                    .opacity(0.48)
                }

                Toggle(isOn: $engine.input.claimAlg1In2027) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L("ALG 1 in 2027 beziehen (§ 32b)", "Claim ALG 1 in 2027 (§ 32b)"))
                            .font(.subheadline.weight(.medium))
                        Text(engine.result.alg1Months2027 > 0
                             ? L("\(engine.result.alg1Months2027) Lückenmonate = \(eur(engine.result.alg1Ersatzleistung2027)) (Progression)", "\(engine.result.alg1Months2027) gap mo. = \(eur(engine.result.alg1Ersatzleistung2027)) (progression)")
                             : L("Keine anspruchsberechtigten Lückenmonate in 2027", "No eligible gap months in 2027"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    let moUnit = L("Mon.", "mo.")
                    let newJobSummary = engine.input.hasSyncedNewJob2027
                        ? "\(eur(engine.result.newJobGross2027)) \(L("Neu-Job", "New Job")) (\(engine.result.newJobMonths2027) \(moUnit))"
                        : "\(eur(engine.result.newJobGross2027)) \(L("Zusatz 2027", "Extra 2027"))"
                    Text("2027: \(eur(engine.result.oldJobGross2027)) \(L("Alt-Job", "Old Job")) (\(engine.result.oldJobMonths2027) \(moUnit)) + \(newJobSummary)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    if engine.result.alg1Months2027 > 0 {
                        Text("ALG 1: \(engine.result.alg1Months2027) \(moUnit) = \(eur(engine.result.alg1Ersatzleistung2027)) · Progression \(pct(engine.result.progressionRatePct2027)) (§ 32b)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.cyan)
                            .monospacedDigit()
                    }
                }
            } header: {
                Text(L("B · Neu-Job & ALG 1 in 2027 (§ 32b)", "B · New Job & ALG 1 in 2027 (§ 32b)")).font(.caption.weight(.semibold))
            }

            // Card 3: Family, Children & Taxes (incl. Extra Work Expenses)
            Section {
                HStack(spacing: 8) {
                    Text(L("Steuertarif", "Tax Filing"))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    InfoIconButton(topic: .tariffSplitting, selectedTopic: $selectedInfoTopic)
                    Spacer(minLength: 6)
                    Picker("", selection: $engine.input.isSplitting) {
                        Text(L("Grundtarif", "Single")).tag(false)
                        Text("Splitting").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 175)
                }

                if engine.input.isSplitting {
                    CompactSliderRow(
                        title: L("Gehalt Partner/in 2027", "Partner 2027 Gross"),
                        subtitle: engine.result.partnerSplittingBreakEvenMax > 0
                            ? L("Abfindungs-Vorteil bis ca. \(eur(engine.result.partnerSplittingBreakEvenMax))", "Severance advantage up to ~\(eur(engine.result.partnerSplittingBreakEvenMax))")
                            : L("Kein Abfindungs-Vorteil durch Splitting", "No severance advantage from joint splitting"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.partnerGehalt2027,
                        range: 0...150_000,
                        step: 2_500
                    )

                    let adv = engine.result.splittingAdvantageEur
                    let bannerColor: Color = adv > 1 ? .green : (adv < -1 ? .red : .secondary)
                    let bannerIcon = adv > 1 ? "checkmark.circle.fill" : (adv < -1 ? "exclamationmark.triangle.fill" : "equal.circle.fill")
                    let bannerText: String = {
                        if adv > 1 {
                            return L("Splitting-Vorteil Abfindung: \(eur(adv, showPlus: true)) vs. Einzelveranlagung", "Severance advantage: \(eur(adv, showPlus: true)) vs. single filing")
                        } else if adv < -1 {
                            return L("Fünftel-Falle (Abfindung): \(eur(adv)) Nachteil — Einzelveranlagung günstiger", "One-fifth trap (severance): \(eur(adv)) disadvantage — single is cheaper")
                        } else {
                            return L("Neutral (0 €): Kein Splitting-Vorteil auf die Abfindung", "Neutral (0 €): No splitting gain on severance")
                        }
                    }()

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: bannerIcon)
                            .font(.caption)
                            .foregroundStyle(bannerColor)
                            .padding(.top, 1)
                        Text(bannerText)
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(bannerColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(bannerColor.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(L("Kinderfreibetrag", "Child Allowances"))
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Text(L("ALG 1: \(Int(engine.input.alg1SatzPct)) % · § 31 Günstigerprüfung", "ALG 1: \(Int(engine.input.alg1SatzPct))% · § 31 Higher-Yield Test"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Picker("", selection: $engine.input.kinderZahl) {
                        ForEach(kinderOptions, id: \.self) { k in
                            Text(k == floor(k) ? "\(Int(k))" : dec1(k)).tag(k)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .lineLimit(1)
                }

                HStack(spacing: 8) {
                    Text(L("Kirchensteuer", "Church Tax"))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Picker("", selection: $engine.input.churchRate) {
                        ForEach(ChurchTaxOption.allCases) { opt in
                            Text(opt.shortLabel).tag(opt.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 190)
                }

                if engine.input.churchRate > 0 {
                    Toggle(isOn: $engine.input.churchTaxPartialRemission) {
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 4) {
                                Text(L("50 % Kirchensteuer-Teilerlass", "50% Church Tax Remission"))
                                    .font(.subheadline.weight(.medium))
                                InfoIconButton(topic: .churchTaxRemission, selectedTopic: $selectedInfoTopic)
                            }
                            Text(engine.input.churchTaxPartialRemission
                                 ? L("Spart \(eur(engine.result.churchTaxRemissionSaved, showPlus: true)) (Antrag bei Kirche erforderlich)", "Saves \(eur(engine.result.churchTaxRemissionSaved, showPlus: true)) (requires diocese application)")
                                 : L("50 % Billigkeitserlass auf Abfindung auf Antrag", "50% equitable remission on severance upon application"))
                                .font(.caption)
                                .foregroundStyle(engine.input.churchTaxPartialRemission ? Color.green : Color.secondary)
                        }
                    }
                    .tint(.green)
                }

                HStack(spacing: 8) {
                    Text(L("GKV vor Austritt", "Pre-Exit Health Ins."))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    InfoIconButton(topic: .preExitGkv, selectedTopic: $selectedInfoTopic)
                    Spacer(minLength: 8)
                    Picker("", selection: $engine.input.preExitGkv) {
                        ForEach(PreExitGkvStatus.allCases) { status in
                            Text(status.displayName).tag(status)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .lineLimit(1)
                }

                if engine.input.preExitGkv != .pkv {
                    Stepper(value: $engine.input.kvZusatzbeitragPct, in: 0.5...6.0, step: 0.1) {
                        HStack {
                            Text(L("KV-Zusatzbeitrag", "GKV Add-on Rate"))
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                            Text(pct(engine.input.kvZusatzbeitragPct))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                    }
                }

                CompactSliderRow(
                    title: L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> 1,430 €)"),
                    subtitle: engine.result.werbungskostenSaved > 0
                        ? L("Anwalt, Coaching, Bewerbung · Ersparnis: \(eur(engine.result.werbungskostenSaved, showPlus: true))", "Lawyer, coaching, search · Tax saved: \(eur(engine.result.werbungskostenSaved, showPlus: true))")
                        : L("Betrag oberhalb der 2027er Pauschale (1.430 €)", "Amount exceeding 2027 flat deduction (1,430 €)"),
                    topic: .werbungskosten2027,
                    selectedInfoTopic: $selectedInfoTopic,
                    value: $engine.input.extraWerbungskosten2027,
                    range: 0...10_000,
                    step: 250
                )
            } header: {
                Text(L("C · Familie, Kinder & Steuern", "C · Family, Children & Taxes")).font(.caption.weight(.semibold))
            }
        }
        .listSectionSpacing(10)
        .safeAreaInset(edge: .bottom) {
            if showStickyBar {
                StickyKPIBar()
            }
        }
    }
}

#if PRO_ENABLED
// MARK: - Tab 2: Tax Levers (Movable 5-Lever Priority Stack + 5-Lever Auto-Solver + Option A Stacked Bar Chart + DRV Calculator)

struct TaxOptimizationTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?
    var showStickyBar: Bool = true

    @State private var showDrvCalculator: Bool = false
    @State private var showBavCapCalculator: Bool = false

    private var drvSliderMax: Double {
        max(60_000, ceil(engine.result.solvedDrv / 5_000.0) * 5_000.0)
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(
                    get: { engine.input.taxOptimizationEnabled },
                    set: { engine.setTaxOptimizationEnabled($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("Steuer-Optimierung aktivieren", "Enable Tax Optimization"))
                            .font(.subheadline.weight(.semibold))
                        Text(engine.input.taxOptimizationEnabled
                             ? L("Hebel aktiv — Deaktivieren setzt alle 5 Hebel auf 0 €", "Levers active — disabling resets all 5 levers to 0 €")
                             : L("Deaktiviert — alle 5 Hebel stehen sicher auf 0 €", "Disabled — all 5 levers are safely at 0 €"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(.green)
            } header: {
                Text(L("B · Steuer-Hebel Steuerung", "B · Tax Lever Controls")).font(.caption.weight(.semibold))
            }

            if engine.input.taxOptimizationEnabled {
                Section {
                    DisclosureGroup(isExpanded: Binding(
                        get: { engine.input.solverMode != .manual },
                        set: { expanded in
                            if !expanded {
                                withAnimation(.snappy) { engine.selectSolverMode(.manual) }
                            } else if engine.input.solverMode == .manual {
                                withAnimation(.snappy) { engine.selectSolverMode(.optimal) }
                            }
                        }
                    )) {
                        VStack(alignment: .leading, spacing: 6) {
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 6),
                                    GridItem(.flexible(), spacing: 6),
                                    GridItem(.flexible(), spacing: 6)
                                ],
                                spacing: 6
                            ) {
                                ForEach(SolverMode.allCases) { mode in
                                    let isSelected = engine.input.solverMode == mode
                                    Button {
                                        withAnimation(.snappy) { engine.selectSolverMode(mode) }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: mode.icon)
                                                .font(.caption2.weight(.semibold))
                                            Text(mode.displayName)
                                                .font(.caption2.weight(.semibold))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.75)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .padding(.horizontal, 5)
                                        .background(isSelected ? mode.tint.opacity(0.20) : Color.secondary.opacity(0.10))
                                        .foregroundStyle(isSelected ? mode.tint : .primary)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(isSelected ? mode.tint : Color.clear, lineWidth: 1.2)
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.top, 4)

                            Text(engine.input.solverMode.shortHint)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(L("Auto-Solver Modus", "Auto-Solver Mode"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                            InfoIconButton(topic: .solverModes, selectedTopic: $selectedInfoTopic)
                            Spacer(minLength: 4)
                            Text(engine.input.solverMode.displayName)
                                .font(.caption2.bold())
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(engine.input.solverMode.tint.opacity(0.16), in: Capsule())
                                .foregroundStyle(engine.input.solverMode.tint)
                        }
                    }
                }

                // Movable 5-Lever Priority Stack (#1 -> #5, drives marginal math & Custom Priority solver)
                ForEach(Array(engine.input.leverOrder.enumerated()), id: \.element) { idx, lever in
                    let rank = idx + 1
                    let isFirst = idx == 0
                    let isLast = idx == engine.input.leverOrder.count - 1
                    Section {
                        leverReorderHeader(lever: lever, rank: rank, isFirst: isFirst, isLast: isLast)
                        leverBody(for: lever, rank: rank)
                    }
                }
            }
        }
        .listSectionSpacing(10)
        .safeAreaInset(edge: .bottom) {
            if showStickyBar {
                StickyKPIBar()
            }
        }
        .sheet(isPresented: $showBavCapCalculator) {
            BavCapCalculatorSheet(
                initialServiceYears: engine.input.bavServiceYears,
                initialAlreadyUsed2027: engine.input.bavAlreadyUsed2027,
                regularCap2027: engine.bavRegularCap2027,
                perYear2027: engine.bavPerServiceYear2027,
                onOpenInfo: {
                    showBavCapCalculator = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        selectedInfoTopic = .bav63
                    }
                },
                onApply: { years, used, applyToSlider in
                    engine.applyBavExactCap(serviceYears: years, alreadyUsed2027: used, applyToSlider: applyToSlider)
                    showBavCapCalculator = false
                }
            )
        }
        .sheet(isPresented: $showDrvCalculator) {
            DrvDeficitCalculatorSheet(
                defaultFutureEp: min(2.0, ((engine.input.altesMonatsgehalt * 12.0 / engine.drvAvgWage2027) * 10.0).rounded() / 10.0),
                avgWage2027: engine.drvAvgWage2027,
                rvRate: engine.drvRvRate,
                onOpenInfo: {
                    showDrvCalculator = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        selectedInfoTopic = .drvV0210
                    }
                },
                onApply: { amount in
                    engine.applyDrvCalculatedAmount(amount)
                    showDrvCalculator = false
                }
            )
        }
    }

    private func leverReorderHeader(lever: TaxLeverKind, rank: Int, isFirst: Bool, isLast: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "line.3.horizontal")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            Text("#\(rank)")
                .font(.caption2.bold().monospacedDigit())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.blue.opacity(0.14), in: Capsule())
                .foregroundStyle(.blue)

            Text(L("Priorität · Reihenfolge", "Priority · Order"))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 6) {
                Button {
                    withAnimation(.snappy) { engine.moveLever(lever, direction: -1) }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.caption.bold())
                        .frame(width: 24, height: 24)
                        .background(Color.secondary.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(isFirst)
                .opacity(isFirst ? 0.3 : 1)

                Button {
                    withAnimation(.snappy) { engine.moveLever(lever, direction: 1) }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                        .frame(width: 24, height: 24)
                        .background(Color.secondary.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(isLast)
                .opacity(isLast ? 0.3 : 1)
            }
        }
    }

    @ViewBuilder
    private func leverBody(for lever: TaxLeverKind, rank: Int) -> some View {
        switch lever {
        case .bav:
            let bavCap = max(1_000, engine.effectiveBavMaxCap)
            CompactSliderRow(
                title: L("\(rank). bAV-Umwandlung (§ 3 Nr. 63)", "\(rank). bAV Conversion (§ 3 Nr. 63)"),
                subtitle: L("Cap \(eur(engine.effectiveBavMaxCap)) (\(min(10, engine.input.bavServiceYears)) J.) → bis zu \(eur(engine.result.bavMaxCapSavings, showPlus: true)) (\(pct(engine.result.bavMaxCapPct)))",
                            "Cap \(eur(engine.effectiveBavMaxCap)) (\(min(10, engine.input.bavServiceYears)) yrs) → up to \(eur(engine.result.bavMaxCapSavings, showPlus: true)) (\(pct(engine.result.bavMaxCapPct)))"),
                topic: .bav63,
                selectedInfoTopic: $selectedInfoTopic,
                value: Binding(
                    get: { min(engine.result.solvedBav, bavCap) },
                    set: { val in engine.updateManualLever { $0.bavAmount = min(val, engine.effectiveBavMaxCap) } }
                ),
                range: 0...bavCap,
                step: 500
            )

            if engine.result.solvedBav > 0 {
                savingsPill(
                    label: L("Sofort-Ersparnis (2027 LSt)", "Immediate Savings (2027 LSt)"),
                    amount: engine.result.bavSavings,
                    percent: engine.result.bavSavingsPct,
                    color: .blue
                )
            }

            Button {
                showBavCapCalculator = true
            } label: {
                HStack {
                    Image(systemName: "function")
                    Text(L("Exakten bAV-Höchstbetrag berechnen (\(eur(engine.effectiveBavMaxCap)))",
                           "Calculate Exact bAV Cap (\(eur(engine.effectiveBavMaxCap)))"))
                        .font(.caption.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)

        case .ruerup:
            CompactSliderRow(
                title: L("\(rank). Rürup / Basisrente (§ 10)", "\(rank). Rürup / Basic Pension (§ 10)"),
                subtitle: L("Restlimit: \(eur(engine.result.ruerupCapRemaining)) von \(eur(engine.result.ruerupMaxCap))",
                            "Remaining cap: \(eur(engine.result.ruerupCapRemaining)) of \(eur(engine.result.ruerupMaxCap))"),
                topic: .ruerup10,
                selectedInfoTopic: $selectedInfoTopic,
                value: Binding(
                    get: { engine.result.solvedRuerup },
                    set: { val in engine.updateManualLever { $0.ruerupAmount = val } }
                ),
                range: 0...max(1_000, engine.result.ruerupMaxCap),
                step: 500
            )

            HStack(spacing: 6) {
                Text(L("⚠️ Kapital dauerhaft gebunden", "⚠️ Capital permanently locked"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.orange)
                Spacer()
                if engine.result.solvedRuerup > 0 {
                    Text("\(eur(engine.result.ruerupSavings, showPlus: true)) (\(pct(engine.result.ruerupSavingsPct)))")
                        .font(.caption.bold())
                        .monospacedDigit()
                        .foregroundStyle(.green)
                }
            }

            Button {
                engine.applyRuerupSweetSpot()
            } label: {
                HStack {
                    Image(systemName: "target")
                    Text(L("Rürup Cash-Plus Sweet-Spot (\(eur(engine.result.ruerupSweetSpot)))",
                           "Rürup Cash-Plus Sweet-Spot (\(eur(engine.result.ruerupSweetSpot)))"))
                        .font(.caption.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)

        case .drv:
            CompactSliderRow(
                title: L("\(rank). DRV Rentennachkauf (V0210)", "\(rank). DRV Pension Buyback (V0210)"),
                subtitle: L("50 % steuerfrei (§ 3 Nr. 28) · 50 % Fünftelregelung", "50% tax-free (§ 3 Nr. 28) · 50% one-fifth rule"),
                topic: .drvV0210,
                selectedInfoTopic: $selectedInfoTopic,
                value: Binding(
                    get: { engine.result.solvedDrv },
                    set: { val in engine.updateManualLever { $0.drvV0210Amount = val } }
                ),
                range: 0...drvSliderMax,
                step: 500
            )

            if engine.result.solvedDrv > 0 {
                savingsPill(
                    label: L("DRV Steuerersparnis", "DRV Tax Savings"),
                    amount: engine.result.drvSavings,
                    percent: engine.result.drvSavingsPct,
                    color: .teal
                )
            }

            Button {
                showDrvCalculator = true
            } label: {
                HStack {
                    Image(systemName: "function")
                    Text(L("Defizit-Rechner (V0210 · Alter 63–67)", "Deficit Calculator (V0210 · Ages 63–67)"))
                        .font(.caption.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)

        case .pvIab:
            CompactSliderRow(
                title: L("\(rank). PV-Investment (50 % IAB § 7g)", "\(rank). PV Investment (50% IAB § 7g)"),
                subtitle: L("2027 Abzug: \(eur(engine.result.solvedPvPurchase * 0.5)) · 0 € Cash in 2027",
                            "2027 deduction: \(eur(engine.result.solvedPvPurchase * 0.5)) · 0 € cash in 2027"),
                topic: .pvIab7g,
                selectedInfoTopic: $selectedInfoTopic,
                value: Binding(
                    get: { engine.result.solvedPvPurchase },
                    set: { val in engine.updateManualLever { $0.pvIabPurchase = val } }
                ),
                range: 0...engine.pvIabMaxPurchase,
                step: 5_000
            )

            if engine.result.solvedPvPurchase > 0 {
                savingsPill(
                    label: L("FA-Ersparnis PV-IAB", "FA Savings PV-IAB"),
                    amount: engine.result.iabSavings,
                    percent: engine.result.iabSavingsPct,
                    color: .green
                )
            }

            Button {
                engine.applyIabSweetSpot()
            } label: {
                HStack {
                    Image(systemName: "target")
                    Text(L("IAB Sweet-Spot anwenden (zvE → 0 €)", "Apply IAB Sweet-Spot (zvE → 0 €)"))
                        .font(.caption.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)

        case .kvPrepay:
            let kvDisabled = !engine.input.preExitGkv.canPrepayKV
            let curMonths = engine.result.solvedKvMonths
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Text(L("\(rank). KV/PV-Vorauszahlung (§ 10)", "\(rank). Health/Care Prepayment (§ 10)"))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    InfoIconButton(topic: .kvPrepayment10, selectedTopic: $selectedInfoTopic)
                    Spacer()
                    if kvDisabled {
                        Text(L("Inaktiv", "Inactive"))
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                    } else {
                        Text("\(curMonths) \(L("Mon.", "mo.")) (\(dec1(Double(curMonths) / 12.0)) \(L("J.", "yrs")))")
                            .font(.subheadline.bold())
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                }

                if kvDisabled {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.orange)
                        Text(L(
                            "Hinweis: Bei Pflicht-GKV nicht möglich (Beitragsabzug über Arbeitgeber / Agentur für Arbeit). Nur nutzbar als Selbstzahler (Freiwillig GKV oder PKV) — bzw. nach Austritt bei Wechsel in die freiwillige Weiterversicherung.",
                            "Note: Not available for mandatory GKV (contributions are deducted via payroll / Employment Agency). Only usable as a self-payer (Voluntary GKV or PKV) — or after exit if switching to voluntary continuation."
                        ))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(8)
                    .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                } else {
                    // Tappable 0 J. · 1 J. · 2 J. · 3 J. stop points right above the month slider
                    HStack {
                        ForEach([0, 12, 24, 36], id: \.self) { stopMonths in
                            let yr = stopMonths / 12
                            let isAtStop = curMonths == stopMonths
                            Button {
                                triggerLightHaptic()
                                engine.updateManualLever {
                                    $0.kvPrepayMonths = stopMonths
                                    $0.kvPrepayYears = yr
                                }
                            } label: {
                                Text(L("\(yr) J.", yr == 1 ? "1 Yr" : "\(yr) Yrs"))
                                    .font(.caption2.weight(isAtStop ? .bold : .medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2.5)
                                    .background(isAtStop ? Color.mint.opacity(0.22) : Color.secondary.opacity(0.10), in: Capsule())
                                    .foregroundStyle(isAtStop ? .mint : .secondary)
                            }
                            .buttonStyle(.borderless)
                            if stopMonths != 36 { Spacer() }
                        }
                    }

                    Slider(
                        value: Binding(
                            get: { Double(curMonths) },
                            set: { val in
                                let m = Int(val.rounded())
                                engine.updateManualLever {
                                    $0.kvPrepayMonths = m
                                    $0.kvPrepayYears = m / 12
                                }
                            }
                        ),
                        in: 0...36,
                        step: 1
                    )
                    .controlSize(.small)

                    let statusNote: String = engine.input.preExitGkv.canUseSkonto
                        ? L("PKV (\(eur(engine.result.kvPrepayMonthlyBase))/Mo): ca. 80 % Basisanteil absetzbar + bis 4 % Skonto.",
                            "PKV (\(eur(engine.result.kvPrepayMonthlyBase))/mo): ~80% base deductible + up to 4% prepayment discount.")
                        : L("Freiwillig GKV (\(eur(engine.result.kvPrepayMonthlyBase))/Mo): 96 % absetzbar · 0 % Skonto (gesetzlich unzulässig).",
                            "Voluntary GKV (\(eur(engine.result.kvPrepayMonthlyBase))/mo): 96% deductible · 0% discount allowed by law.")
                    Text(statusNote)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 1)
            .opacity(kvDisabled ? 0.78 : 1.0)

            if !kvDisabled && curMonths > 0 {
                if engine.input.preExitGkv.canUseSkonto {
                    CompactSliderRow(
                        title: L("PKV-Skonto (Vorauszahlungs-Rabatt)", "PKV Prepayment Discount (Skonto)"),
                        subtitle: L("Rabatt gespart: \(eur(engine.result.kvPrepayDiscountEur, showPlus: true))",
                                    "Discount saved: \(eur(engine.result.kvPrepayDiscountEur, showPlus: true))"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.pkvPrepayDiscountPct,
                        range: 0.0...4.0,
                        step: 0.5,
                        valueFormatter: { pct($0) }
                    )
                }

                HStack {
                    Text(L("2027 Cash-Abfluss (nach Skonto)", "2027 Cash Outflow (Net of Discount)"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(eur(engine.result.kvPrepayCashOut2027))
                        .font(.caption.bold())
                        .monospacedDigit()
                }

                HStack {
                    Text(L("Absetzbarer Basisanteil (§ 10)", "Deductible Base Share (§ 10)"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(eur(engine.result.kvPrepayDeductibleAmount))
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                }

                savingsPill(
                    label: engine.result.kvPrepayDiscountEur > 0
                        ? L("Steuerersparnis + PKV-Skonto", "Tax Savings + PKV Discount")
                        : L("FA-Steuerersparnis (ca. Dez. 2028)", "FA Tax Savings (2028)"),
                    amount: engine.result.kvPrepayTaxSavings + engine.result.kvPrepayDiscountEur,
                    percent: engine.result.kvPrepayTotalBenefitPct,
                    color: .mint
                )
            }

            if !kvDisabled {
                Button {
                    engine.applyKvSweetSpot()
                } label: {
                    HStack {
                        Image(systemName: "target")
                        Text(L("KV/PV Sweet-Spot (\(engine.result.kvSweetSpotMonths) Mon. · \(eur(engine.result.kvSweetSpotCashOut)))",
                               "KV/PV Sweet-Spot (\(engine.result.kvSweetSpotMonths) mo. · \(eur(engine.result.kvSweetSpotCashOut)))"))
                            .font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private func savingsPill(label: String, amount: Double, percent: Double, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(color)
            Spacer()
            Text("\(eur(amount, showPlus: true)) (\(pct(percent)))")
                .font(.caption.bold())
                .monospacedDigit()
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(color.opacity(0.14))
                .foregroundStyle(color)
                .clipShape(Capsule())
        }
    }
}

// MARK: - Interactive DRV V0210 Deficit Calculator Sheet

struct DrvDeficitCalculatorSheet: View {
    let avgWage2027: Double
    let rvRate: Double
    let onOpenInfo: () -> Void
    let onApply: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var currentAge: Int = 48
    @State private var currentEp: Double = 25.0
    @State private var futureEpPerYear: Double
    @State private var targetRetirementAge: Int = 63

    init(
        defaultFutureEp: Double,
        avgWage2027: Double,
        rvRate: Double,
        onOpenInfo: @escaping () -> Void,
        onApply: @escaping (Double) -> Void
    ) {
        self.avgWage2027 = avgWage2027
        self.rvRate = rvRate
        self.onOpenInfo = onOpenInfo
        self.onApply = onApply
        self._futureEpPerYear = State(initialValue: max(0.0, min(2.0, defaultFutureEp)))
    }

    private var costPerEp2027: Double { avgWage2027 * rvRate }
    private var monthsEarly: Int { max(0, (67 - targetRetirementAge) * 12) }
    private var penaltyPct: Double { Double(monthsEarly) * 0.3 }
    private var zugangsfaktor: Double { 1.0 - (penaltyPct / 100.0) }
    private var yearsUntilTarget: Int { max(0, targetRetirementAge - currentAge) }
    private var projectedEp: Double { currentEp + Double(yearsUntilTarget) * futureEpPerYear }

    private var missingEp: Double {
        guard monthsEarly > 0, zugangsfaktor > 0 else { return 0 }
        return (projectedEp * (penaltyPct / 100.0)) / zugangsfaktor
    }

    private var maxBuybackEur: Double {
        ((missingEp * costPerEp2027) / 500.0).rounded() * 500.0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $currentAge, in: 35...62) {
                        HStack {
                            Text(L("Aktuelles Alter", "Current Age"))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(currentAge) \(L("J.", "yrs"))")
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                    }

                    CompactSliderRow(
                        title: L("Aktuelle Entgeltpunkte (EP)", "Current Pension Points (EP)"),
                        subtitle: L("Aus Ihrer aktuellen DRV-Rentenauskunft", "From your latest DRV pension statement"),
                        selectedInfoTopic: .constant(nil),
                        value: $currentEp,
                        range: 0...80,
                        step: 0.5,
                        valueFormatter: { "\(dec1($0)) EP" }
                    )

                    CompactSliderRow(
                        title: L("Künftige EP pro Jahr", "Future EP per Year"),
                        subtitle: L("0,0 EP als Privatier · max. ~1,99 EP an der BBG", "0.0 EP as privateer · max ~1.99 EP at cap"),
                        selectedInfoTopic: .constant(nil),
                        value: $futureEpPerYear,
                        range: 0.0...2.0,
                        step: 0.1,
                        valueFormatter: { "\(dec1($0)) EP/yr" }
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L("Gewünschtes Rentenalter", "Target Retirement Age"))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(L("Abschlag", "Penalty")): \(pct(penaltyPct))")
                                .font(.caption.bold())
                                .monospacedDigit()
                                .foregroundStyle(monthsEarly > 0 ? Color.orange : Color.secondary)
                        }
                        Picker("Target Retirement Age", selection: $targetRetirementAge) {
                            ForEach(63...67, id: \.self) { age in
                                Text("\(age)").tag(age)
                            }
                        }
                        .pickerStyle(.segmented)
                        if targetRetirementAge == 67 {
                            Text(L("Mit der Regelaltersgrenze 67 fällt kein Abschlag an (0 € Ausgleich).", "At statutory retirement age 67 there is no early-retirement penalty (0 € buyback)."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                } header: {
                    Text(L("Ihre DRV-Rentendaten (§ 187a SGB VI)", "Your DRV Pension Data (§ 187a SGB VI)")).font(.caption.weight(.semibold))
                }

                Section {
                    resultRow(L("Prognostizierte EP mit Alter \(targetRetirementAge)", "Projected EP at age \(targetRetirementAge)"), "\(dec2(projectedEp)) EP")
                    resultRow(L("Rentenabschlag (\(monthsEarly) Mon. × 0,3 %)", "Early-retirement penalty (\(monthsEarly) mo. × 0.3%)"), pct(penaltyPct), valueColor: monthsEarly > 0 ? .orange : .secondary)
                    resultRow(L("Fehlende EP (inkl. Zugangsfaktor \(dec2(zugangsfaktor)))", "Missing EP (incl. access factor \(dec2(zugangsfaktor)))"), "\(dec2(missingEp)) EP", valueColor: .teal, bold: true)
                    resultRow(L("2027 Preis pro EP (18,6 % × \(eur(avgWage2027)))", "2027 price per EP (18.6% × \(eur(avgWage2027)))"), eur(costPerEp2027))
                    Divider()
                    resultRow(L("Max. V0210-Ausgleich (2027)", "Max V0210 Buyback (2027)"), eur(maxBuybackEur), valueColor: .teal, bold: true)
                } header: {
                    Text(L("V0210-Schätzung (2027er Werte)", "V0210 Buyback Estimate (2027 Rates)")).font(.caption.weight(.semibold))
                }

                Section {
                    Button {
                        onApply(maxBuybackEur)
                    } label: {
                        Label(L("Betrag (\(eur(maxBuybackEur))) in DRV-Hebel übernehmen", "Apply Amount (\(eur(maxBuybackEur))) to DRV Lever"), systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(maxBuybackEur <= 0)

                    Button {
                        onOpenInfo()
                    } label: {
                        Label(L("Formular V0210 Regeln & Ablauf lesen", "Read Form V0210 Rules & Eligibility"), systemImage: "questionmark.circle")
                            .font(.caption.weight(.medium))
                    }
                } footer: {
                    Text(L("Erfordert mind. 35 Versicherungsjahre bis zum Rentenbeginn. Verbindlich ist ausschließlich die schriftliche Auskunft der DRV (V0210).", "Requires at least 35 insurance years by retirement. Only the official written DRV calculation notice (V0210) is binding."))
                        .font(.caption2)
                }
            }
            .navigationTitle(L("DRV Defizit-Rechner", "DRV Deficit Calculator"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Schließen", "Close")) { dismiss() }
                }
            }
        }
    }

    private func resultRow(_ left: String, _ right: String, valueColor: Color = .primary, bold: Bool = false) -> some View {
        HStack {
            Text(left)
                .font(bold ? .caption.weight(.semibold) : .caption)
                .foregroundStyle(bold ? .primary : .secondary)
            Spacer()
            Text(right)
                .font(bold ? .subheadline.bold() : .caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(valueColor)
        }
    }
}

#endif

// MARK: - Tab 3: Results (Combined Collapsible Tax Levers + Two-Tone Reality Chart, Collapsed Tables + Expand All)

struct ResultsTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selectedInfoTopic: StatutoryTopic?
    let onOpenPDFOptions: () -> Void

    @State private var showTaxLevers = false
    @State private var showTable1 = false
    @State private var showTable2 = false
    @State private var showTable3 = false
    @State private var showTable4 = false
    @State private var showBarLiquidityInfo = false

    private var isWide: Bool { horizontalSizeClass == .regular }

    private var kpiColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: isWide ? 10 : 8), count: isWide ? 4 : 2)
    }

    private var tableColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: isWide ? 2 : 1)
    }

    private var allTablesExpanded: Bool {
        let base = showTable1 && showTable2 && showTable3
        return engine.result.vorsorgeTotalBrutto > 0 ? (base && showTable4) : base
    }

    private var activeLevers: [(title: String, amount: Double, pctVal: Double, color: Color)] {
        var list: [(String, Double, Double, Color)] = []
        if engine.result.bavSavings > 0.5 {
            list.append((L("bAV (2027 LSt)", "bAV (2027 Payroll)"), engine.result.bavSavings, engine.result.bavSavingsPct, .blue))
        }
        if engine.result.ruerupSavings > 0.5 {
            list.append((L("Rürup (§ 10)", "Rürup (§ 10)"), engine.result.ruerupSavings, engine.result.ruerupSavingsPct, .indigo))
        }
        if engine.result.drvSavings > 0.5 {
            list.append((L("DRV V0210", "DRV V0210"), engine.result.drvSavings, engine.result.drvSavingsPct, .teal))
        }
        if engine.result.iabSavings > 0.5 {
            list.append((L("PV-IAB (§ 7g)", "PV-IAB (§ 7g)"), engine.result.iabSavings, engine.result.iabSavingsPct, .green))
        }
        let kvTotal = engine.result.kvPrepayTaxSavings + engine.result.kvPrepayDiscountEur
        if kvTotal > 0.5 {
            list.append((L("KV/PV Vorausz. (§ 10 + Skonto)", "Health Prepay (§ 10 + Disc.)"), kvTotal, engine.result.kvPrepayTotalBenefitPct, .mint))
        }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isWide ? 12 : 10) {
                LazyVGrid(columns: kpiColumns, spacing: isWide ? 10 : 8) {
                    kpiCard(L("Sofort-Netto 2027", "2027 Immediate Net"), value: eur(engine.result.sofortNetto2027), subtitle: L("nach Lohnsteuerabzug", "after payroll tax"), color: .orange)
                    kpiCard(L("FA-Erstattung ca. Dez. 2028", "~Dec 2028 FA Refund"), value: eur(engine.result.finanzamtRefundOct2028, showPlus: true), subtitle: "§ 34 & § 32b EStG", color: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                    kpiCard(L("Netto-Auszahlung", "Net Payout"), value: eur(engine.result.barNettoAbfindung), subtitle: L("Sofort 2027 + ca. Dez. 28 FA", "2027 Net + ~Dec 28 FA"), color: .blue)
                    kpiCard(
                        L("Steuerlast § 34", "Final Tax § 34"),
                        value: engine.result.totalTaxFinal >= 0 ? eur(engine.result.totalTaxFinal) : eur(-engine.result.totalTaxFinal, showPlus: true),
                        subtitle: "\(pct(engine.result.finalTaxRatePct)) · \(L("inkl. Soli/KiSt", "incl. Soli/Church"))",
                        color: .purple
                    )
                }

                if isWide {
                    HStack(alignment: .top, spacing: 10) {
                        SideBySideResultDonutsCard(
                            sofortNetto: engine.result.sofortNetto2027,
                            upfrontTax: engine.result.upfrontPayrollTax,
                            barNetto: engine.result.barNettoAbfindung,
                            finalTax: max(0, engine.result.totalTaxFinal)
                        )
                        GrossToNetBarChartCard(
                            brutto: engine.result.barBruttoVorSteuer,
                            sofort27: engine.result.sofortNetto2027,
                            faOkt28: max(0, engine.result.finanzamtRefundOct2028),
                            barNetto: engine.result.barNettoAbfindung,
                            selectedInfoTopic: $selectedInfoTopic
                        )
                    }
                } else {
                    SideBySideResultDonutsCard(
                        sofortNetto: engine.result.sofortNetto2027,
                        upfrontTax: engine.result.upfrontPayrollTax,
                        barNetto: engine.result.barNettoAbfindung,
                        finalTax: max(0, engine.result.totalTaxFinal)
                    )

                    GrossToNetBarChartCard(
                        brutto: engine.result.barBruttoVorSteuer,
                        sofort27: engine.result.sofortNetto2027,
                        faOkt28: max(0, engine.result.finanzamtRefundOct2028),
                        barNetto: engine.result.barNettoAbfindung,
                        selectedInfoTopic: $selectedInfoTopic
                    )
                }

                if engine.input.turboEnabled {
                    CollapsibleSprinterWaterfallCard(
                        steps: engine.result.waterfallSteps,
                        netGain: engine.result.sprinterNetGain,
                        selectedInfoTopic: $selectedInfoTopic
                    )
                }

                // Combined Collapsible Tax Lever Savings + Two-Tone Reality Bar Chart (positioned below Bar Chart & Sprinter card)
                if engine.input.taxOptimizationEnabled && (!activeLevers.isEmpty || (AppConfig.enableProModules && !engine.result.leverBars.isEmpty)) {
                    let activeCount = !activeLevers.isEmpty ? activeLevers.count : engine.result.leverBars.count
                    DisclosureGroup(isExpanded: $showTaxLevers) {
                        VStack(spacing: 10) {
                            if !activeLevers.isEmpty {
                                Divider().padding(.top, 4)
                                VStack(spacing: 6) {
                                    ForEach(activeLevers, id: \.title) { lever in
                                        HStack {
                                            Circle().fill(lever.color).frame(width: 7, height: 7)
                                            Text(lever.title)
                                                .font(.caption.weight(.medium))
                                            Spacer()
                                            Text("\(eur(lever.amount, showPlus: true)) (\(pct(lever.pctVal)))")
                                                .font(.caption.bold())
                                                .monospacedDigit()
                                                .foregroundStyle(lever.color)
                                        }
                                    }
                                }
                            }

                            #if PRO_ENABLED
                            if !engine.result.leverBars.isEmpty {
                                Divider()
                                TwoToneLeverRealityBarChartCard(bars: engine.result.leverBars, embeddedInDisclosure: true)
                            }
                            #endif
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(L("Steuer-Hebel Ersparnis (\(activeCount) aktiv)", "Tax Lever Savings (\(activeCount) active)"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Spacer()
                            Text(eur(engine.result.totalLeverSavings, showPlus: true))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(10)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                HStack {
                    Text(L("DETAIL-ABRECHNUNG", "DETAILED BREAKDOWN"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            let next = !allTablesExpanded
                            showTable1 = next
                            showTable2 = next
                            showTable3 = next
                            showTable4 = next
                        }
                    } label: {
                        Label(
                            allTablesExpanded ? L("Alle schließen", "Collapse All") : L("Alle öffnen", "Expand All"),
                            systemImage: allTablesExpanded ? "rectangle.compress.vertical" : "rectangle.expand.vertical"
                        )
                        .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.blue)
                }
                .padding(.horizontal, 4)
                .padding(.top, 2)

                LazyVGrid(columns: tableColumns, spacing: 10) {
                    tableCard(
                        title: L("1. Sofort-Abrechnung AG (2027)", "1. Employer Payroll (2027)"),
                        badge: eur(engine.result.sofortNetto2027),
                        badgeColor: .orange,
                        isExpanded: $showTable1
                    ) {
                        tableRow(L("Basis-Abfindung Brutto", "Base Severance Gross"), eur(engine.input.bruttoAbfindung))
                        if engine.input.turboEnabled {
                            tableRow(L("+ Sprinter-Prämie Brutto", "+ Sprinter Bonus Gross"), eur(engine.result.sprinterBonusGross, showPlus: true), valueColor: .green)
                            tableRow(L("= Effektive Abfindung Brutto", "= Effective Severance Gross"), eur(engine.result.effectiveAbfindung), bold: true)
                        }
                        if engine.result.solvedBav > 0 {
                            tableRow(L("− bAV-Umwandlung (§ 3 Nr. 63)", "− bAV Conversion (§ 3 Nr. 63)"), eur(-engine.result.solvedBav), valueColor: .blue)
                        }
                        if engine.result.solvedDrv > 0 {
                            tableRow(L("− DRV-Direktzahlung (V0210)", "− DRV Direct Payment (V0210)"), eur(-engine.result.solvedDrv), valueColor: .teal)
                        }
                        tableRow(L("= Brutto-Auszahlung vor Steuern", "= Gross Payout Before Tax"), eur(engine.result.barBruttoVorSteuer), bold: true)
                        tableRow(
                            L("− Lohnsteuer-Einbehalt (AG)", "− Payroll Income Tax (Employer)"),
                            eur(-engine.result.upfrontPayrollEst),
                            valueColor: .red
                        )
                        if engine.input.churchRate > 0 || engine.result.upfrontPayrollChurch > 0.5 {
                            tableRow(
                                L("− Kirchensteuer (AG · \(Int(round(engine.input.churchRate * 100))) %)", "− Church Tax (Employer · \(Int(round(engine.input.churchRate * 100)))%)"),
                                eur(-engine.result.upfrontPayrollChurch),
                                valueColor: .red
                            )
                        }
                        if engine.result.upfrontPayrollSoli > 0.5 {
                            tableRow(L("− Solidaritätszuschlag (AG)", "− Solidarity Surcharge (Soli)"), eur(-engine.result.upfrontPayrollSoli), valueColor: .red)
                        }
                        tableRow(L("= Abzug AG gesamt (\(pct(engine.result.upfrontTaxRatePct)))", "= Total Payroll Tax (\(pct(engine.result.upfrontTaxRatePct)))"), eur(-engine.result.upfrontPayrollTax), valueColor: .red)
                        Divider()
                        tableRow(L("= Sofort-Netto 2027", "= 2027 Immediate Net"), eur(engine.result.sofortNetto2027), valueColor: .orange, bold: true)
                    }

                    tableCard(
                        title: L("2. Endabrechnung Finanzamt (2028)", "2. Final Tax Assessment (2028)"),
                        badge: eur(engine.result.barNettoAbfindung),
                        badgeColor: .blue,
                        isExpanded: $showTable2
                    ) {
                        // Block 1: Abfindung (allein)
                        tableRow(L("Brutto-Auszahlung (Abfindung)", "Gross Payout (Severance)"), eur(engine.result.barBruttoVorSteuer))
                        if engine.result.werbungskostenSaved > 0 {
                            tableRow(L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> 1,430 €)"), eur(-engine.input.extraWerbungskosten2027), valueColor: .green)
                        }
                        if engine.result.totalTaxFinal >= 0 {
                            tableRow(
                                L("− Einkommensteuer (§ 34)", "− Income Tax (§ 34)"),
                                eur(-engine.result.finalAbfEst),
                                valueColor: .red
                            )
                            if engine.input.churchRate > 0 || abs(engine.result.finalAbfChurch) > 0.5 {
                                tableRow(
                                    L("− Kirchensteuer (§ 34 · \(Int(round(engine.input.churchRate * 100))) %)", "− Church Tax (§ 34 · \(Int(round(engine.input.churchRate * 100)))%)"),
                                    eur(-engine.result.finalAbfChurch),
                                    valueColor: .red
                                )
                            }
                            if abs(engine.result.finalAbfSoli) > 0.5 {
                                tableRow(L("− Solidaritätszuschlag (Soli)", "− Solidarity Surcharge (Soli)"), eur(-engine.result.finalAbfSoli), valueColor: .red)
                            }
                            tableRow(L("= Steuer auf Abfindung (§ 34 · \(pct(engine.result.finalTaxRatePct)))", "= Tax on Severance (§ 34 · \(pct(engine.result.finalTaxRatePct)))"), eur(-engine.result.totalTaxFinal), valueColor: .red)
                        } else {
                            tableRow(L("+ Steuergutschrift (inkl. LSt-Erstattung)", "+ Tax Credit (incl. Payroll Refund)"), eur(-engine.result.totalTaxFinal, showPlus: true), valueColor: .green)
                        }
                        if engine.result.churchTaxRemissionSaved > 0 {
                            tableRow(L("Inkl. 50 % KiSt-Teilerlass", "Incl. 50% Church Tax Remission"), eur(engine.result.churchTaxRemissionSaved, showPlus: true), valueColor: .green)
                        }
                        if engine.input.kinderZahl > 0 {
                            let kidMode = engine.result.kinderFreibetragWon
                                ? L("Freibetrag greift", "Allowance wins")
                                : L("KiG + Soli/KiSt", "KiG + Soli/KiSt")
                            tableRow(
                                L("Kinder-Vorteil (\(kidMode))", "Child Benefit (\(kidMode))"),
                                eur(engine.result.kinderBenefitNet, showPlus: true),
                                valueColor: .green
                            )
                        }
                        tableRow(L("= Netto Abfindung (allein)", "= Net Severance (alone)"), eur(engine.result.barNettoAbfindung), valueColor: .blue, bold: true)
                        tableRow(L("Davon FA-Erstattung Abfindung (§ 34)", "Thereof Severance FA Refund (§ 34)"), eur(engine.result.finanzamtRefundOct2028, showPlus: true), valueColor: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)

                        Divider()

                        // Block 2: Job & ALG 1 in 2027 (separat)
                        HStack {
                            Text(L("GEHALT & ALG 1 IN 2027", "2027 SALARY & ALG 1"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.top, 1)

                        tableRow(L("2027 Gehalt Brutto (Alt + Neu)", "2027 Salary Gross (Old + New)"), eur(engine.result.totalGross2027))
                        if engine.result.salarySocialAndTaxPaid2027 > 0 {
                            tableRow(L("− LSt & Sozialabgaben (Gehalt 2027)", "− Payroll Tax & Social (2027 Salary)"), eur(-engine.result.salarySocialAndTaxPaid2027), valueColor: .red)
                        }
                        tableRow(L("= Netto-Gehalt 2027 (ausgezahlt)", "= Net Salary 2027 (paid out)"), eur(engine.result.netSalary2027), valueColor: .green, bold: true)
                        if engine.result.salaryLohnsteuerRefund2028 > 0.5 {
                            tableRow(L("+ LSt-Erstattung Teiljahr (ca. Dez. 28)", "+ Partial-Year LSt Refund (~Dec 28)"), eur(engine.result.salaryLohnsteuerRefund2028, showPlus: true), valueColor: .green)
                        }
                        if engine.result.alg1Months2027 > 0 {
                            tableRow(L("+ ALG 1 2027 (§ 32b · \(pct(engine.result.progressionRatePct2027)))", "+ ALG 1 2027 (§ 32b · \(pct(engine.result.progressionRatePct2027)))"), eur(engine.result.alg1Ersatzleistung2027, showPlus: true), valueColor: .cyan)
                        }
                        if engine.result.solvedBav + engine.result.solvedDrv > 0 {
                            tableRow(L("Hinweis: Gebunden in bAV / DRV", "Note: Locked in bAV / DRV"), eur(engine.result.solvedBav + engine.result.solvedDrv), valueColor: .secondary)
                        }
                    }

                    tableCard(
                        title: L("3. Harter Liquiditäts-Zeitstrahl", "3. Hard Cash-Flow Timeline"),
                        badge: eur(engine.result.endLiquidity2028),
                        badgeColor: .purple,
                        isExpanded: $showTable3
                    ) {
                        tableRow(L("Zufluss: Sofort-Netto 2027", "Cash-In: 2027 Immediate Net"), eur(engine.result.sofortNetto2027), bold: true)
                        tableRow(L("+ Zufluss: Nettogehalt 2027", "+ Cash-In: 2027 Net Salary"), eur(engine.result.netSalary2027, showPlus: true), valueColor: .green)
                        if engine.result.alg1Ersatzleistung2027 > 0 {
                            tableRow(L("+ Zufluss: ALG 1 in 2027 (\(engine.result.alg1Months2027) Mon.)", "+ Cash-In: ALG 1 in 2027 (\(engine.result.alg1Months2027)m)"), eur(engine.result.alg1Ersatzleistung2027, showPlus: true), valueColor: .cyan)
                        }
                        if engine.result.solvedRuerup > 0 {
                            tableRow(L("− Abfluss: Rürup-Beitrag", "− Cash-Out: Rürup Contribution"), eur(-engine.result.solvedRuerup), valueColor: .indigo)
                        }
                        if engine.result.kvPrepayCashOut2027 > 0 {
                            tableRow(L("− Abfluss: KV/PV-Vorauszahlung (\(engine.result.solvedKvMonths) Mon.)", "− Cash-Out: KV Prepayment (\(engine.result.solvedKvMonths) mo.)"), eur(-engine.result.kvPrepayCashOut2027), valueColor: .mint)
                        }
                        if engine.result.solvedPvPurchase > 0 {
                            tableRow(L("Hinweis: PV-IAB (3-J.-Frist · 0 € Cash 2027)", "Note: PV-IAB (3-yr deadline · 0 € cash 2027)"), "0 €", valueColor: .secondary)
                        }
                        if engine.result.ruhensGkvTotal > 0 {
                            tableRow(L("− Abfluss: Freiwillige GKV (Ruhenszeit)", "− Cash-Out: Voluntary GKV (Waiting Period)"), eur(-engine.result.ruhensGkvTotal), valueColor: .red)
                        }
                        Divider()
                        tableRow(L("= KONTOSTAND am 31.12.2027", "= BANK CASH on Dec 31, 2027"), eur(engine.result.kontoCashEnd2027), bold: true)
                        tableRow(L("+ Zufluss: FA-Erstattung Abfindung (ca. Dez. 28)", "+ Cash-In: Severance FA Refund (~Dec 28)"), eur(engine.result.finanzamtRefundOct2028, showPlus: true), valueColor: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                        if engine.result.salaryLohnsteuerRefund2028 > 0.5 {
                            tableRow(L("+ Zufluss: LSt-Erstattung Teiljahr (ca. Dez. 28)", "+ Cash-In: Partial-Year LSt Refund (~Dec 28)"), eur(engine.result.salaryLohnsteuerRefund2028, showPlus: true), valueColor: .green)
                        }
                        Divider()
                        tableRow(L("= 2027 Cash-Bilanz", "= 2027 Cash Result"), eur(engine.result.endLiquidity2028), valueColor: .purple, bold: true)

                        Button {
                            triggerLightHaptic()
                            showBarLiquidityInfo = true
                        } label: {
                            HStack(spacing: 4) {
                                Text("⚠️")
                                    .font(.caption)
                                Text(AppConfig.enableProModules
                                     ? L("Ohne monatliche Lebenshaltungskosten · siehe Reichweite-Graph",
                                         "Excludes monthly living expenses · see Runway chart")
                                     : L("Ohne monatliche Lebenshaltungskosten (Hinweis antippen)",
                                         "Excludes monthly living expenses (tap for note)"))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.red)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }

                    if engine.result.vorsorgeTotalBrutto > 0 {
                        tableCard(
                            title: L("4. Altersvorsorge-Kapital (Zukunft)", "4. Retirement Capital (Future)"),
                            topic: .vorsorgeKapital,
                            badge: eur(engine.result.vorsorgeTotalBrutto),
                            badgeColor: .teal,
                            isExpanded: $showTable4
                        ) {
                            if engine.result.solvedBav > 0 {
                                tableRow(L("bAV-Umwandlung (§ 3 Nr. 63)", "bAV Conversion (§ 3 Nr. 63)"), eur(engine.result.solvedBav), valueColor: .blue)
                            }
                            if engine.result.solvedRuerup > 0 {
                                tableRow(L("Rürup / Basisrente (§ 10)", "Rürup / Basic Pension (§ 10)"), eur(engine.result.solvedRuerup), valueColor: .indigo)
                            }
                            if engine.result.solvedDrv > 0 {
                                tableRow(L("DRV Rentennachkauf (V0210)", "DRV Pension Buyback (V0210)"), eur(engine.result.solvedDrv), valueColor: .teal)
                            }
                            Divider()
                            tableRow(L("= Vorsorge-Kapital Brutto gesamt", "= Total Retirement Gross"), eur(engine.result.vorsorgeTotalBrutto), valueColor: .teal, bold: true)
                            tableRow(L("Hinweis: Gesamtvermögen (2027 Cash-Bilanz + Rente)", "Note: Total Wealth (2027 Cash Result + Pension)"), eur(engine.result.endLiquidity2028 + engine.result.vorsorgeTotalBrutto), valueColor: .secondary)
                        }
                    }
                }

                Button(action: onOpenPDFOptions) {
                    Label(L("Visueller A4 PDF-Report (Charts & Tabellen)", "Visual A4 PDF Report (Charts & Full Tables)"), systemImage: "doc.richtext")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: isWide ? 380 : .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, isWide ? 16 : 8)
            .padding(.vertical, isWide ? 14 : 10)
        }
        .sheet(isPresented: $showBarLiquidityInfo) {
            BarLiquidity2028WarningSheet()
        }
        .background(Color(.systemGroupedBackground))
    }

    private func tableCard<Content: View>(
        title: String,
        topic: StatutoryTopic? = nil,
        badge: String,
        badgeColor: Color,
        isExpanded: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        DisclosureGroup(isExpanded: isExpanded) {
            VStack(spacing: 5) {
                Divider().padding(.top, 3)
                content()
            }
            .padding(.top, 1)
        } label: {
            HStack(spacing: 5) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if let topic {
                    InfoIconButton(topic: topic, selectedTopic: $selectedInfoTopic)
                }
                Spacer(minLength: 4)
                Text(badge)
                    .font(.caption.bold())
                    .monospacedDigit()
                    .foregroundStyle(badgeColor)
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func tableRow(_ left: String, _ right: String, valueColor: Color = .primary, bold: Bool = false) -> some View {
        HStack(spacing: 6) {
            Text(left)
                .font(bold ? .footnote.weight(.semibold) : .footnote)
                .foregroundStyle(bold ? .primary : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 4)
            Text(right)
                .font(bold ? .footnote.bold() : .footnote.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
    }

    private func kpiCard(_ title: String, value: String, subtitle: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.headline.bold())
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.2), value: value)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Interactive Gross-to-Net Bar Chart (Results)

private struct GrossToNetBarItem: Identifiable {
    let id = UUID()
    let label: String
    let fullLabel: String
    let value: Double
    let color: Color
    var isDelta: Bool = false
}

struct GrossToNetBarChartCard: View {
    let brutto: Double
    let sofort27: Double
    let faOkt28: Double
    let barNetto: Double
    @Binding var selectedInfoTopic: StatutoryTopic?

    @State private var selectedStage: String?

    private var items: [GrossToNetBarItem] {
        [
            GrossToNetBarItem(
                label: L("Brutto", "Gross"),
                fullLabel: L("Brutto-Abfindung", "Gross Severance"),
                value: brutto,
                color: .gray.opacity(0.75)
            ),
            GrossToNetBarItem(
                label: L("Netto 27", "2027 Net"),
                fullLabel: L("Netto-Abfindung 2027 (Sofort)", "2027 Immediate Net Severance"),
                value: sofort27,
                color: .orange
            ),
            GrossToNetBarItem(
                label: L("FA Dez 28", "~Dec 28 FA"),
                fullLabel: L("FA-Erstattung ca. Dez. 2028", "~Dec 2028 Tax Refund"),
                value: faOkt28,
                color: .green,
                isDelta: true
            ),
            GrossToNetBarItem(
                label: L("Netto 28", "2028 Net"),
                fullLabel: L("Netto-Abfindung gesamt (2028)", "Total Net Severance (2028)"),
                value: barNetto,
                color: .blue
            )
        ]
    }

    private var activeItem: GrossToNetBarItem? {
        guard let selectedStage else { return nil }
        return items.first { $0.label == selectedStage }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text(L("Abfindung: Brutto → Netto", "Severance: Gross → Net"))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                InfoIconButton(topic: .liquidityTimeline, selectedTopic: $selectedInfoTopic)
                Spacer()
            }

            if let item = activeItem {
                HStack(spacing: 8) {
                    Circle().fill(item.color).frame(width: 7, height: 7)
                    Text(item.fullLabel)
                        .font(.caption2.bold())
                        .lineLimit(1)
                    Spacer()
                    Text(eur(item.value))
                        .font(.caption2.bold())
                        .monospacedDigit()
                        .foregroundStyle(item.color == .gray.opacity(0.75) ? .primary : item.color)
                    if brutto > 0 {
                        Text("(\(pct((item.value / brutto) * 100)))")
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            Chart(items) { item in
                BarMark(
                    x: .value("Stage", item.label),
                    y: .value("€", item.value)
                )
                .foregroundStyle(item.color)
                .opacity(selectedStage == nil || selectedStage == item.label ? 1.0 : 0.40)
                .cornerRadius(4)
                .annotation(position: .top, spacing: 3) {
                    Text(compactK(item.value, showPlus: item.isDelta))
                        .font(.system(size: 10, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(item.color == .gray.opacity(0.75) ? .secondary : item.color)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .chartXSelection(value: $selectedStage)
            .padding(.top, 8)
            .frame(height: 175)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Collapsible & Interactive Sprinter Waterfall Card (Results)

struct CollapsibleSprinterWaterfallCard: View {
    let steps: [WaterfallStep]
    let netGain: Double
    @Binding var selectedInfoTopic: StatutoryTopic?

    @State private var isExpanded: Bool = false
    @State private var selectedStepLabel: String?

    private var activeStep: WaterfallStep? {
        guard let selectedStepLabel else { return nil }
        return steps.first { $0.label == selectedStepLabel }
    }

    private var waterfallDomain: ClosedRange<Double> {
        let minVal = steps.map(\.start).min() ?? 0
        let maxVal = steps.map(\.end).max() ?? 10_000
        let span = max(10_000, maxVal - minVal)
        let pad = span * 0.16
        return (min(0, minVal) - pad)...(max(0, maxVal) + pad)
    }

    private func barColor(for step: WaterfallStep) -> Color {
        if step.isTotal {
            return step.delta >= 0 ? .blue : .red
        }
        return step.delta >= 0 ? .green : .orange
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Text(isExpanded ? L("Sprinter Netto-Brücke", "Sprinter Net Bridge") : L("Sprinter Netto-Vorteil", "Sprinter Net Advantage"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .buttonStyle(.plain)

                InfoIconButton(topic: .sprinterWaterfall, selectedTopic: $selectedInfoTopic)

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Spacer(minLength: 4)
                        Text(eur(netGain, showPlus: true))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                            .foregroundStyle(netGain >= 0 ? .green : .red)
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            if netGain < 0 {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .padding(.top, 1)
                    Text(L("Rechnerisch negativ: Aktive Steuer-Hebel senken Ihr Basis-zvE bereits stark — der zusätzliche § 34-Vorteil des Sprinters entfällt weitgehend.",
                           "Mathematically negative: Active tax levers already reduce your base taxable income — Sprinter's extra § 34 advantage largely disappears."))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 5)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            if isExpanded {
                Divider()

                if let step = activeStep {
                    HStack(spacing: 6) {
                        Text(step.label)
                            .font(.caption2.bold())
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(eur(step.delta, showPlus: true))
                            .font(.caption2.bold())
                            .monospacedDigit()
                            .foregroundStyle(barColor(for: step))
                        if !step.isTotal {
                            Text("· \(L("Stand", "Bal.")) \(eur(step.runningTotal, showPlus: true))")
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Chart {
                    RuleMark(x: .value("Zero", 0))
                        .foregroundStyle(Color.secondary.opacity(0.45))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))

                    if steps.count > 1 {
                        ForEach(0..<(steps.count - 1), id: \.self) { idx in
                            let connX = steps[idx].runningTotal
                            LineMark(
                                x: .value("Conn", connX),
                                y: .value("Item", steps[idx].label),
                                series: .value("Connector", idx)
                            )
                            .foregroundStyle(Color.secondary.opacity(0.42))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 2]))

                            LineMark(
                                x: .value("Conn", connX),
                                y: .value("Item", steps[idx + 1].label),
                                series: .value("Connector", idx)
                            )
                            .foregroundStyle(Color.secondary.opacity(0.42))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 2]))
                        }
                    }

                    ForEach(steps) { step in
                        BarMark(
                            xStart: .value("Start", step.start),
                            xEnd: .value("End", step.end),
                            y: .value("Item", step.label)
                        )
                        .foregroundStyle(barColor(for: step))
                        .opacity(selectedStepLabel == nil || selectedStepLabel == step.label ? 1.0 : 0.40)
                        .cornerRadius(4)
                        .annotation(position: step.delta >= 0 ? .trailing : .leading, spacing: 4) {
                            Text(compactK(step.delta, showPlus: true))
                                .font(.system(size: 9.5, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(barColor(for: step))
                                .fixedSize()
                        }
                    }
                }
                .chartXScale(domain: waterfallDomain)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4))
                }
                .chartYSelection(value: $selectedStepLabel)
                .frame(height: 225)
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Side-by-Side Interactive Donut Charts (Results)

private struct DonutSliceItem: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let color: Color
}

struct SideBySideResultDonutsCard: View {
    let sofortNetto: Double
    let upfrontTax: Double
    let barNetto: Double
    let finalTax: Double

    @State private var selectedAngle1: Double?
    @State private var selectedAngle2: Double?

    private var slices1: [DonutSliceItem] {
        [
            DonutSliceItem(label: L("Sofort 2027", "2027 Net"), value: max(0, sofortNetto), color: .green),
            DonutSliceItem(label: L("Lohnsteuer", "Payroll Tax"), value: max(0, upfrontTax), color: .red)
        ]
    }

    private var slices2: [DonutSliceItem] {
        [
            DonutSliceItem(label: L("Netto-Auszahlung", "Net Payout"), value: max(0, barNetto), color: .green),
            DonutSliceItem(label: L("Steuer § 34", "Final Tax"), value: max(0, finalTax), color: .red)
        ]
    }

    private func selectedSlice(in slices: [DonutSliceItem], angle: Double?) -> DonutSliceItem? {
        guard let angle else { return nil }
        var cumulative = 0.0
        for item in slices {
            cumulative += item.value
            if angle <= cumulative { return item }
        }
        return slices.last
    }

    var body: some View {
        HStack(spacing: 8) {
            donutCard(
                title: L("1. AG-Abrechnung", "1. Employer Payroll"),
                total: max(0, sofortNetto + upfrontTax),
                slices: slices1,
                selectedAngle: $selectedAngle1
            )
            donutCard(
                title: L("2. FA-Endabrechnung", "2. Final Assessment"),
                total: max(0, barNetto + finalTax),
                slices: slices2,
                selectedAngle: $selectedAngle2
            )
        }
    }

    private func donutCard(
        title: String,
        total: Double,
        slices: [DonutSliceItem],
        selectedAngle: Binding<Double?>
    ) -> some View {
        let active = selectedSlice(in: slices, angle: selectedAngle.wrappedValue)
        let netSlice = slices.first?.value ?? 0
        let netRatioPct = total > 0 ? (netSlice / total) * 100.0 : 0.0

        return VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            ZStack {
                Chart(slices) { item in
                    SectorMark(
                        angle: .value("Amount", item.value),
                        innerRadius: .ratio(0.62),
                        angularInset: 1.5
                    )
                    .foregroundStyle(item.color)
                    .opacity(active == nil || active?.label == item.label ? 1.0 : 0.45)
                }
                .chartAngleSelection(value: selectedAngle)
                .frame(height: 122)

                if let active {
                    VStack(spacing: 1) {
                        Text(active.label)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(eur(active.value))
                            .font(.caption2.bold())
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .contentTransition(.numericText())
                        if total > 0 {
                            Text(pct((active.value / total) * 100))
                                .font(.system(size: 8.5, weight: .semibold))
                                .foregroundStyle(active.color)
                                .contentTransition(.numericText())
                        }
                    }
                    .frame(maxWidth: 74)
                } else {
                    VStack(spacing: 1) {
                        Text(pct(netRatioPct))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                            .foregroundStyle(.green)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .contentTransition(.numericText())
                            .animation(.snappy(duration: 0.2), value: netRatioPct)
                        Text(L("Netto", "Net"))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: 74)
                }
            }

            VStack(spacing: 3) {
                ForEach(slices) { item in
                    let isHighlighted = active?.label == item.label
                    HStack(spacing: 4) {
                        Circle()
                            .fill(item.color)
                            .frame(width: 6, height: 6)
                        Text(item.label)
                            .font(.system(size: 10, weight: isHighlighted ? .bold : .regular))
                            .foregroundStyle(isHighlighted ? .primary : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 2)
                        Text(eur(item.value))
                            .font(.system(size: 10, weight: .semibold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#if PRO_ENABLED
// MARK: - Tab 4: Runway (iPad Option B Split, Real-Return Impact & Larger Timeline Icons)

struct ReichweiteTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selectedInfoTopic: StatutoryTopic?

    @State private var showParams: Bool = true
    @State private var showGkvExtraYieldSheet: Bool = false
    @State private var selectedPhaseX: Double?

    private var isWide: Bool { horizontalSizeClass == .regular }

    private var paramColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: isWide ? 2 : 1)
    }

    private var phaseMaxX: Double {
        let m = max(engine.result.standardRunwayMonths, engine.result.sprinterRunwayMonths, engine.result.faRefundMonthIndex)
        return max(18, m * 1.28)
    }

    private var winnerPill: (text: String, color: Color) {
        let diff = Int((engine.result.sprinterRunwayMonths - engine.result.standardRunwayMonths).rounded())
        let unit = L("Mon.", "mo.")
        if diff > 0 { return ("Sprinter +\(diff) \(unit)", .green) }
        if diff < 0 { return ("Standard +\(abs(diff)) \(unit)", .orange) }
        return (L("Gleichstand", "Tie"), .secondary)
    }

    private func localizedPhaseName(_ raw: String) -> String {
        switch raw {
        case "Salary/Notice": return L("Gehalt / Frist", "Salary / Notice")
        case "Waiting Period": return L("Ruhenszeit", "Waiting Period")
        case "ALG 1": return "ALG 1"
        case "Privateer": return L("Privatier", "Privateer")
        default: return raw
        }
    }

    private var activePhaseBars: (std: RunwayPhaseBar?, spr: RunwayPhaseBar?) {
        guard let x = selectedPhaseX else { return (nil, nil) }
        let std = engine.result.runwayPhaseBars.first { $0.strategy == "Standard" && x >= $0.startMonth && x <= $0.endMonth }
        let spr = engine.result.runwayPhaseBars.first { $0.strategy == "Sprinter" && x >= $0.startMonth && x <= $0.endMonth }
        return (std, spr)
    }

    private var compactParamSummary: String {
        let moUnit = L("Mon.", "mo.")
        return "\(eur(engine.input.monthlyExpenses))/\(L("Mo", "mo")) · \(engine.input.alg1ClaimMonths) \(moUnit) ALG 1 · GKV \(eur(engine.result.effectivePostGkvMonthly))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isWide ? 12 : 10) {
                DisclosureGroup(isExpanded: $showParams) {
                    LazyVGrid(columns: paramColumns, spacing: 12) {
                        CompactSliderRow(
                            title: L("Monatliche Netto-Ausgaben", "Monthly Net Expenses"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.monthlyExpenses,
                            range: 1_500...8_000,
                            step: 100
                        )

                        CompactSliderRow(
                            title: L("Einmal-Abfluss 2027 (Tag 0)", "One-Time Outflow 2027 (Day-0)"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.upfrontSpend2027,
                            range: 0...80_000,
                            step: 1_000
                        )

                        Stepper(value: $engine.input.alg1ClaimMonths, in: 6...24, step: 3) {
                            HStack {
                                Text(L("ALG-1-Anspruch (\(Int(engine.input.alg1SatzPct)) %)", "ALG 1 Entitlement (\(Int(engine.input.alg1SatzPct))%)"))
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                Spacer()
                                Text("\(engine.input.alg1ClaimMonths) \(L("Mon.", "mo."))")
                                    .font(.subheadline.bold())
                                    .monospacedDigit()
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(L("GKV nach ALG 1", "Health Ins. After ALG 1"))
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                    .layoutPriority(1)
                                InfoIconButton(topic: .postAlg1Gkv, selectedTopic: $selectedInfoTopic)
                                Spacer(minLength: 4)
                                Menu {
                                    ForEach(PostAlg1GkvMode.allCases) { m in
                                        Button {
                                            engine.input.postAlg1GkvMode = m
                                        } label: {
                                            if engine.input.postAlg1GkvMode == m {
                                                Label(m.displayName, systemImage: "checkmark")
                                            } else {
                                                Text(m.displayName)
                                            }
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(engine.input.postAlg1GkvMode.displayName)
                                            .font(.subheadline)
                                            .lineLimit(1)
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption2)
                                    }
                                    .foregroundStyle(.blue)
                                    .fixedSize(horizontal: true, vertical: false)
                                }
                            }
                            Text(engine.result.kvPrepayCashOut2027 > 0
                                 ? L("Nach ALG 1: \(eur(engine.result.effectivePostGkvMonthly))/Mo (0 € für \(engine.result.solvedKvMonths) vorausbez. Mon.)",
                                     "Post-ALG 1: \(eur(engine.result.effectivePostGkvMonthly))/mo (0 € for \(engine.result.solvedKvMonths) prepaid mo.)")
                                 : L("Nach ALG 1: \(eur(engine.result.effectivePostGkvMonthly))/Mo",
                                     "Post-ALG 1 rate: \(eur(engine.result.effectivePostGkvMonthly))/mo"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }

                        if engine.input.postAlg1GkvMode == .individuell {
                            CompactSliderRow(
                                title: L("Eigene GKV/PV nach ALG 1", "Custom Post-ALG 1 Health Ins."),
                                selectedInfoTopic: $selectedInfoTopic,
                                value: $engine.input.customPostGkvMonthly,
                                range: 0...1_400,
                                step: 20,
                                valueFormatter: { "\(eur($0))/\(L("Mo", "mo"))" }
                            )
                        }

                        Button {
                            showGkvExtraYieldSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "building.columns")
                                Text(engine.result.gkvExtraAddonMonthlyEur > 0.5
                                       ? L("Zusatz-Erträge GKV (+\(eur(engine.result.gkvExtraAddonMonthlyEur))/Mo)", "Extra Yield GKV Add-On (+\(eur(engine.result.gkvExtraAddonMonthlyEur))/mo)")
                                       : L("Zusätzliche Erträge für GKV berechnen (Miete / Zinsen)", "Calculate Extra Yield for GKV (Rent / Dividends)"))
                                    .font(.caption.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderless)

                        CompactSliderRow(
                            title: L("Real-Rendite p.a. (nach Steuer)", "Real Return p.a. (After Tax)"),
                            subtitle: L("Netto-Rendite nach Abgeltungsteuer − Inflation", "Net return after capital gains tax − inflation"),
                            topic: .realReturnInflation,
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.realReturnPct,
                            range: -3.0...6.0,
                            step: 0.5,
                            valueFormatter: { pct($0) }
                        )

                        Toggle(L("Gehalts-Überschuss in Frist sparen", "Save Salary Surplus in Notice Period"), isOn: $engine.input.includeSalarySurplus)
                            .font(.subheadline.weight(.medium))
                    }
                    .padding(.top, 6)
                } label: {
                    HStack(spacing: 6) {
                        Text(L("Parameter", "Parameters"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 4)
                        Text(compactParamSummary)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Option B on iPad: Left stacked KPIs (~35%) + Right full-height MILESTONES (~65%)
                if isWide {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(spacing: 8) {
                            runwayKpi(L("Standard (Frist)", "Standard (Notice)"), months: engine.result.standardRunwayMonths, date: engine.result.standardDepletionDate, color: .orange)
                            runwayKpi(L("Sprinter (Sofort)", "Sprinter (Immediate)"), months: engine.result.sprinterRunwayMonths, date: engine.result.sprinterDepletionDate, color: .green)
                        }
                        .frame(minWidth: 195, maxWidth: 235)

                        milestonesCard
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: 8) {
                        runwayKpi(L("Standard (Frist)", "Standard (Notice)"), months: engine.result.standardRunwayMonths, date: engine.result.standardDepletionDate, color: .orange)
                        runwayKpi(L("Sprinter (Sofort)", "Sprinter (Immediate)"), months: engine.result.sprinterRunwayMonths, date: engine.result.sprinterDepletionDate, color: .green)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 5) {
                        Text(L("Lebensphasen-Zeitstrahl", "Life-Phase Timeline"))
                            .font(.subheadline.weight(.semibold))
                        Button {
                            selectedInfoTopic = .reichweiteLogic
                        } label: {
                            Image(systemName: "questionmark.circle")
                                .font(.subheadline)
                                .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Runway Buffer & Phase Logic")
                        Spacer()
                        Text(winnerPill.text)
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(winnerPill.color.opacity(0.15))
                            .foregroundStyle(winnerPill.color)
                            .clipShape(Capsule())
                    }

                    if selectedPhaseX != nil, (activePhaseBars.std != nil || activePhaseBars.spr != nil) {
                        HStack(spacing: 8) {
                            if let s = activePhaseBars.std {
                                Text("Std: \(localizedPhaseName(s.phase)) (\(Int(s.duration)) \(L("Mon.", "mo.")))")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.orange)
                            }
                            Spacer(minLength: 4)
                            if let p = activePhaseBars.spr {
                                Text("Spr: \(localizedPhaseName(p.phase)) (\(Int(p.duration)) \(L("Mon.", "mo.")))")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.green)
                            }
                        }
                        .monospacedDigit()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    Chart {
                        ForEach(engine.result.runwayPhaseBars) { bar in
                            BarMark(
                                xStart: .value("Start", bar.startMonth),
                                xEnd: .value("End", bar.endMonth),
                                y: .value("Strategy", bar.strategy)
                            )
                            .foregroundStyle(by: .value("Phase", bar.phase))
                            .cornerRadius(4)
                            .annotation(position: .overlay) {
                                if bar.duration >= max(4, phaseMaxX * 0.075) {
                                    Text("\(Int(bar.duration))M")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                        .fixedSize()
                                }
                            }
                            .annotation(position: .trailing, spacing: 5) {
                                if bar.isLast {
                                    HStack(spacing: 4) {
                                        Text(bar.strategy == "Sprinter" ? "🏃" : "🐢")
                                            .font(.system(size: 23))
                                            .scaleEffect(x: -1, y: 1)
                                        Text(bar.endDateLabel)
                                            .font(.system(size: 13.5, weight: .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(bar.strategy == "Sprinter" ? .green : .orange)
                                    }
                                    .fixedSize()
                                }
                            }
                        }

                        RuleMark(x: .value("~Dec 28 FA", engine.result.faRefundMonthIndex))
                            .foregroundStyle(Color.purple.opacity(0.8))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                            .annotation(position: .top, alignment: .center, spacing: 4) {
                                Text(L("ca. Dez 28 FA", "~Dec 28 FA"))
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(.purple)
                                    .fixedSize()
                            }

                        if let sx = selectedPhaseX {
                            RuleMark(x: .value("Selected", sx))
                                .foregroundStyle(Color.primary.opacity(0.35))
                                .lineStyle(StrokeStyle(lineWidth: 1))
                        }
                    }
                    .chartXScale(domain: 0...phaseMaxX)
                    .chartXSelection(value: $selectedPhaseX)
                    .chartForegroundStyleScale([
                        "Salary/Notice": Color.blue,
                        "Waiting Period": Color.orange,
                        "ALG 1": Color.cyan,
                        "Privateer": Color.green
                    ])
                    .chartLegend(.hidden)
                    .id(LocalizationManager.shared.language)
                    .padding(.top, 14)
                    .frame(height: 152)

                    HStack(spacing: 10) {
                        HStack(spacing: 4) { Circle().fill(Color.blue).frame(width: 7, height: 7); Text(L("Gehalt / Frist", "Salary / Notice")) }
                        HStack(spacing: 4) { Circle().fill(Color.orange).frame(width: 7, height: 7); Text(L("Ruhenszeit", "Waiting Period")) }
                        HStack(spacing: 4) { Circle().fill(Color.cyan).frame(width: 7, height: 7); Text("ALG 1") }
                        HStack(spacing: 4) { Circle().fill(Color.green).frame(width: 7, height: 7); Text(L("Privatier", "Privateer")) }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                .padding(10)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                ReichweiteAreaChartCard(
                    points: engine.result.runwayCurve,
                    faMarkerX: engine.result.faRefundMonthIndex,
                    stdDepleteX: engine.result.standardRunwayMonths < 72 ? engine.result.standardRunwayMonths : nil,
                    sprDepleteX: engine.result.sprinterRunwayMonths < 72 ? engine.result.sprinterRunwayMonths : nil
                )

                if !isWide {
                    milestonesCard
                }
            }
            .padding(.horizontal, isWide ? 16 : 8)
            .padding(.vertical, isWide ? 14 : 10)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $showGkvExtraYieldSheet) {
            GkvExtraYieldAddonSheet(
                initialRental: engine.input.gkvExtraRentalMonthly,
                initialCapitalYield: engine.input.gkvExtraCapitalYieldMonthly,
                initialOtherIncome: engine.input.gkvExtraOtherIncomeMonthly,
                initialPrivateSales: engine.input.gkvExtraPrivateSalesMonthly,
                calculateMetrics: { r, c, o in
                    engine.computeGkvExtraYieldMetrics(rentalMonthly: r, capitalYieldMonthly: c, otherIncomeMonthly: o)
                },
                onApply: { r, c, o, s in
                    engine.applyGkvExtraYieldAddon(rentalMonthly: r, capitalYieldMonthly: c, otherIncomeMonthly: o, privateSalesMonthly: s)
                    showGkvExtraYieldSheet = false
                }
            )
        }
    }

    private var milestonesCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(L("MEILENSTEINE", "MILESTONES"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Standard")
                    .font(.caption2.bold())
                    .foregroundStyle(.orange)
                    .frame(width: 96, alignment: .trailing)
                Text("Sprinter")
                    .font(.caption2.bold())
                    .foregroundStyle(.green)
                    .frame(width: 96, alignment: .trailing)
            }
            Divider()
            milestoneGridRow(L("ALG 1 endet", "ALG 1 ends"), std: engine.result.standardAlg1EndDate, spr: engine.result.sprinterAlg1EndDate)
            milestoneGridRow(L("Geld aufgebraucht", "Cash depleted"), std: engine.result.standardDepletionDate, spr: engine.result.sprinterDepletionDate)
            milestoneGridRow(
                L("Dez.-2028-Brücke", "~Dec 2028 Bridge"),
                std: engine.result.standardBridgeSafe ? L("Sicher", "Safe") : L("Lücke", "Shortfall"),
                spr: engine.result.sprinterBridgeSafe ? L("Sicher", "Safe") : L("Lücke", "Shortfall"),
                stdColor: engine.result.standardBridgeSafe ? .orange : .red,
                sprColor: engine.result.sprinterBridgeSafe ? .green : .red
            )
            milestoneGridRow(
                L("Tiefstand vor Dez. 28", "Low Before Dec 28"),
                std: eur(engine.result.standardPreRefundLowEur),
                spr: eur(engine.result.sprinterPreRefundLowEur),
                stdColor: engine.result.standardPreRefundLowEur >= 0 ? .orange : .red,
                sprColor: engine.result.sprinterPreRefundLowEur >= 0 ? .green : .red
            )
            if abs(engine.input.realReturnPct) > 0.01 {
                milestoneGridRow(
                    L("Real-Rendite / Infl.", "Real Return / Infl."),
                    std: eur(engine.result.standardRealReturnImpactEur, showPlus: true),
                    spr: eur(engine.result.sprinterRealReturnImpactEur, showPlus: true),
                    stdColor: engine.result.standardRealReturnImpactEur >= 0 ? .green : .red,
                    sprColor: engine.result.sprinterRealReturnImpactEur >= 0 ? .green : .red
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func runwayKpi(_ title: String, months: Double, date: String, color: Color) -> some View {
        let moUnit = L("Mon.", "mo.")
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Text(months >= 72 ? "> 72 \(moUnit)" : "\(Int(months)) \(moUnit)")
                .font(.title3.bold())
                .monospacedDigit()
                .foregroundStyle(color)
            Text("\(L("bis", "until")) \(date)").font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func milestoneGridRow(_ label: String, std: String, spr: String, stdColor: Color = .orange, sprColor: Color = .green) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 4)
            Text(std)
                .font(.footnote.bold().monospacedDigit())
                .foregroundStyle(stdColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 96, alignment: .trailing)
            Text(spr)
                .font(.footnote.bold().monospacedDigit())
                .foregroundStyle(sprColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 96, alignment: .trailing)
        }
    }
}

// MARK: - Tab 5: Job-Switch (1-Way Synced From Inputs + iPad Option B Split)

struct JobSwitchTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selectedInfoTopic: StatutoryTopic?

    @State private var showParams: Bool = true

    private var isWide: Bool { horizontalSizeClass == .regular }

    private var paramColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: isWide ? 2 : 1)
    }

    private var compactSwitchSummary: String {
        let yrUnit = L("J.", "yr")
        let moUnit = L("Mon.", "mo.")
        return "\(eur(engine.result.effectiveSwitchNewAnnualGross))/\(yrUnit) · \(engine.result.effectiveSwitchPauseStd)/\(engine.result.effectiveSwitchPauseSpr) \(moUnit) · +\(pct(engine.input.switchAnnualGrowthPct))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isWide ? 12 : 10) {
                DisclosureGroup(isExpanded: $showParams) {
                    VStack(alignment: .leading, spacing: 10) {
                        if engine.result.isSwitchSyncedFromInputs {
                            HStack {
                                Label(L("Synchron aus Eingaben", "Synced from Inputs"), systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.blue.opacity(0.14))
                                    .foregroundStyle(.blue)
                                    .clipShape(Capsule())
                                Spacer()
                            }
                        }

                        LazyVGrid(columns: paramColumns, spacing: 12) {
                            if engine.result.isSwitchSyncedFromInputs {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(L("Neues Jahresbrutto", "New Annual Gross"))
                                            .font(.subheadline.weight(.medium))
                                        Spacer()
                                        Text(eur(engine.result.effectiveSwitchNewAnnualGross))
                                            .font(.subheadline.bold())
                                            .monospacedDigit()
                                            .foregroundStyle(.blue)
                                    }
                                    Text(L("\(eur(engine.input.newJobMonthlyGross))/Mo × 12 · Alt: \(eur(engine.input.altesMonatsgehalt * 12))/J. · Netto-Diff.: \(eur(engine.result.effectiveSwitchMonthlyNetDelta, showPlus: true))/Mo",
                                           "\(eur(engine.input.newJobMonthlyGross))/mo × 12 · Old: \(eur(engine.input.altesMonatsgehalt * 12))/yr · Net diff: \(eur(engine.result.effectiveSwitchMonthlyNetDelta, showPlus: true))/mo"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 2)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(L("Pause vor Neustart", "Pause Before Restart"))
                                            .font(.subheadline.weight(.medium))
                                        Spacer()
                                        Text("Std: \(engine.result.effectiveSwitchPauseStd) \(L("Mon.", "mo.")) · Spr: \(engine.result.effectiveSwitchPauseSpr) \(L("Mon.", "mo."))")
                                            .font(.subheadline.bold())
                                            .monospacedDigit()
                                            .foregroundStyle(.blue)
                                    }
                                    Text(L("Berechnet aus Austritt & Neu-Job-Startmonat 2027 · inkl. \(eur(engine.input.monthlyExpenses))/Mo Ausgaben in Pause",
                                           "Calculated from 2027 exit & 2027 start month · incl. \(eur(engine.input.monthlyExpenses))/mo expenses during pause"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 2)
                            } else {
                                CompactSliderRow(
                                    title: L("Neues Jahresbrutto", "New Annual Gross"),
                                    subtitle: L("Alt: \(eur(engine.input.altesMonatsgehalt * 12))/J. · Netto-Diff.: \(eur(engine.result.effectiveSwitchMonthlyNetDelta, showPlus: true))/Mo",
                                                "Old: \(eur(engine.input.altesMonatsgehalt * 12))/yr · Net diff: \(eur(engine.result.effectiveSwitchMonthlyNetDelta, showPlus: true))/mo"),
                                    selectedInfoTopic: $selectedInfoTopic,
                                    value: $engine.input.switchNewAnnualGross,
                                    range: 25_000...240_000,
                                    step: 2_500
                                )

                                VStack(alignment: .leading, spacing: 3) {
                                    Stepper(value: $engine.input.switchStartDelayMonths, in: 0...48) {
                                        HStack {
                                            Text(L("Pause vor Neustart", "Pause Before Restart"))
                                                .font(.subheadline.weight(.medium))
                                            Spacer()
                                            Text("\(engine.input.switchStartDelayMonths) \(L("Mon.", "mo."))")
                                                .font(.subheadline.bold())
                                                .monospacedDigit()
                                        }
                                    }
                                    if engine.input.switchStartDelayMonths > 0 {
                                        Text(L("Laufende Ausgaben (\(eur(engine.input.monthlyExpenses))/Mo aus Reichweite) bis Neustart abgezogen",
                                               "Ongoing expenses (\(eur(engine.input.monthlyExpenses))/mo from Runway) deducted until restart"))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }

                            CompactSliderRow(
                                title: L("Gehaltswachstum p.a. (symmetrisch)", "Annual Salary Growth (Symmetric)"),
                                selectedInfoTopic: $selectedInfoTopic,
                                value: $engine.input.switchAnnualGrowthPct,
                                range: 0.0...6.0,
                                step: 0.5,
                                valueFormatter: { pct($0) }
                            )
                        }
                    }
                    .padding(.top, 6)
                } label: {
                    HStack(spacing: 6) {
                        Text(L("Parameter", "Parameters"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        if engine.result.isSwitchSyncedFromInputs {
                            Text(L("Synchron", "Synced"))
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.14), in: Capsule())
                                .foregroundStyle(.blue)
                        }
                        Spacer(minLength: 4)
                        Text(compactSwitchSummary)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Option B on iPad: Left stacked Break-Even cards (~35%) + Right full-height Comparison (~65%)
                if isWide {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(spacing: 8) {
                            beCard(
                                L("Standard Break-Even", "Standard Break-Even"),
                                year: engine.result.breakEvenYearStandard,
                                dateLabel: engine.result.breakEvenDateStandard,
                                color: .orange
                            )
                            beCard(
                                L("Sprinter Break-Even", "Sprinter Break-Even"),
                                year: engine.result.breakEvenYearSprinter,
                                dateLabel: engine.result.breakEvenDateSprinter,
                                color: .green
                            )
                        }
                        .frame(minWidth: 195, maxWidth: 235)

                        comparisonCard
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: 8) {
                        beCard(
                            L("Standard Break-Even", "Standard Break-Even"),
                            year: engine.result.breakEvenYearStandard,
                            dateLabel: engine.result.breakEvenDateStandard,
                            color: .orange
                        )
                        beCard(
                            L("Sprinter Break-Even", "Sprinter Break-Even"),
                            year: engine.result.breakEvenYearSprinter,
                            dateLabel: engine.result.breakEvenDateSprinter,
                            color: .green
                        )
                    }
                }

                SwitchAreaChartCard(
                    points: engine.result.switchCurve,
                    faMarkerYear: engine.result.faRefundMonthIndex / 12.0,
                    stdCrossX: engine.result.breakEvenYearStandard,
                    sprCrossX: engine.result.breakEvenYearSprinter
                )

                if !isWide {
                    comparisonCard
                }
            }
            .padding(.horizontal, isWide ? 16 : 8)
            .padding(.vertical, isWide ? 14 : 10)
        }
        .background(Color(.systemGroupedBackground))
    }

    private var comparisonCard: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(L("VERGLEICH NACH JAHREN", "MULTI-YEAR COMPARISON"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Standard")
                    .font(.caption2.bold())
                    .foregroundStyle(.orange)
                    .frame(width: 96, alignment: .trailing)
                Text("Sprinter")
                    .font(.caption2.bold())
                    .foregroundStyle(.green)
                    .frame(width: 96, alignment: .trailing)
            }
            Divider()
            switchGridRow(L("Nach 5 Jahren", "After 5 Years"), std: engine.result.switchDeltaYear5Std, spr: engine.result.switchDeltaYear5Spr)
            switchGridRow(L("Nach 10 Jahren", "After 10 Years"), std: engine.result.switchDeltaYear10Std, spr: engine.result.switchDeltaYear10Spr)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func beCard(_ title: String, year: Double?, dateLabel: String?, color: Color) -> some View {
        let yrUnit = L("J.", "yrs")
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Text(year.map { "\(dec1($0)) \(yrUnit)" } ?? "> 15 \(yrUnit)")
                .font(.title3.bold())
                .monospacedDigit()
                .foregroundStyle(color)
            Text(dateLabel.map { "\(L("0 € erreicht:", "0 € reached:")) \($0)" } ?? L("Dauerhaft im Plus", "Permanently ahead"))
                .font(.caption2.weight(dateLabel == nil ? .regular : .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func switchGridRow(_ label: String, std: Double, spr: Double) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Spacer(minLength: 4)
            Text(eur(std, showPlus: true))
                .font(.footnote.bold().monospacedDigit())
                .foregroundStyle(std >= 0 ? .orange : .red)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 96, alignment: .trailing)
            Text(eur(spr, showPlus: true))
                .font(.footnote.bold().monospacedDigit())
                .foregroundStyle(spr >= 0 ? .green : .red)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 96, alignment: .trailing)
        }
    }
}

// MARK: - Tailored Runway Area Chart

struct ReichweiteAreaChartCard: View {
    let points: [DualSeriesPoint]
    let faMarkerX: Double
    let stdDepleteX: Double?
    let sprDepleteX: Double?

    @State private var filter: ChartStrategyFilter = .both
    @State private var selectedX: Double?
    @State private var showTrajectoryInfo: Bool = false

    private var activePoint: DualSeriesPoint? {
        guard let selectedX else { return nil }
        return points.min(by: { abs($0.x - selectedX) < abs($1.x - selectedX) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text(L("Konto-Verlauf (€)", "Cash Trajectory (€)"))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Button {
                    triggerLightHaptic()
                    showTrajectoryInfo = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("Info zum Liquiditätsverlauf", "Cash Balance Trajectory Info"))
                Spacer(minLength: 4)
                Picker("", selection: $filter) {
                    ForEach(ChartStrategyFilter.allCases) { f in
                        Text(f.displayName).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 195)
            }

            if let pt = activePoint {
                HStack(spacing: 8) {
                    Text(pt.label).font(.caption2.bold())
                    Spacer()
                    if filter != .sprinter {
                        Text("Std: \(eur(pt.standardVal))").font(.caption2.bold()).foregroundStyle(.orange)
                    }
                    if filter != .standard {
                        Text("Spr: \(eur(pt.sprinterVal))").font(.caption2.bold()).foregroundStyle(.green)
                    }
                }
                .monospacedDigit()
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            Chart {
                if filter == .both {
                    ForEach(points) { pt in
                        AreaMark(
                            x: .value("Month", pt.x),
                            yStart: .value("Base", 0),
                            yEnd: .value("Shared", pt.sharedPositive)
                        )
                        .foregroundStyle(by: .value("Zone", "Shared"))
                    }
                    ForEach(points) { pt in
                        AreaMark(
                            x: .value("Month", pt.x),
                            yStart: .value("SprLow", pt.sprinterAheadLow),
                            yEnd: .value("SprHigh", pt.sprinterAheadHigh)
                        )
                        .foregroundStyle(by: .value("Zone", "Sprinter ahead"))
                    }
                    ForEach(points) { pt in
                        AreaMark(
                            x: .value("Month", pt.x),
                            yStart: .value("StdLow", pt.standardAheadLow),
                            yEnd: .value("StdHigh", pt.standardAheadHigh)
                        )
                        .foregroundStyle(by: .value("Zone", "Standard ahead"))
                    }
                } else if filter == .standard {
                    ForEach(points) { pt in
                        AreaMark(x: .value("Month", pt.x), y: .value("Standard", pt.standardVal))
                            .foregroundStyle(by: .value("Zone", "Standard ahead"))
                    }
                } else {
                    ForEach(points) { pt in
                        AreaMark(x: .value("Month", pt.x), y: .value("Sprinter", pt.sprinterVal))
                            .foregroundStyle(by: .value("Zone", "Sprinter ahead"))
                    }
                }

                if filter != .sprinter {
                    ForEach(points) { pt in
                        LineMark(
                            x: .value("Month", pt.x),
                            y: .value("Standard", pt.standardVal),
                            series: .value("Line", "Standard")
                        )
                        .foregroundStyle(Color.orange)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                }
                if filter != .standard {
                    ForEach(points) { pt in
                        LineMark(
                            x: .value("Month", pt.x),
                            y: .value("Sprinter", pt.sprinterVal),
                            series: .value("Line", "Sprinter")
                        )
                        .foregroundStyle(Color.green)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                }

                RuleMark(x: .value("~Dec 28 FA", faMarkerX))
                    .foregroundStyle(Color.purple.opacity(0.8))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .annotation(position: .top, alignment: .center, spacing: 4) {
                        Text(L("ca. Dez 28 FA", "~Dec 28 FA"))
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.purple)
                            .fixedSize()
                    }

                if let pt = activePoint {
                    RuleMark(x: .value("Selected", pt.x))
                        .foregroundStyle(Color.primary.opacity(0.35))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                }

                if filter != .sprinter, let stdX = stdDepleteX {
                    PointMark(x: .value("Month", stdX), y: .value("Zero", 0))
                        .foregroundStyle(Color.orange)
                        .symbolSize(50)
                }
                if filter != .standard, let sprX = sprDepleteX {
                    PointMark(x: .value("Month", sprX), y: .value("Zero", 0))
                        .foregroundStyle(Color.green)
                        .symbolSize(50)
                }
            }
            .chartForegroundStyleScale([
                "Shared": LinearGradient(
                    colors: [Color.blue.opacity(0.35), Color.blue.opacity(0.04)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                "Sprinter ahead": LinearGradient(
                    colors: [Color.green.opacity(0.38), Color.green.opacity(0.10)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                "Standard ahead": LinearGradient(
                    colors: [Color.orange.opacity(0.38), Color.orange.opacity(0.10)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            ])
            .chartLegend(.hidden)
            .chartXSelection(value: $selectedX)
            .padding(.top, 14)
            .frame(height: 235)

            HStack(spacing: 10) {
                legendDot(L("Basis", "Shared"), color: .blue)
                legendDot(L("Sprinter +", "Sprinter ahead"), color: .green)
                legendDot(L("Standard +", "Standard ahead"), color: .orange)
                legendDot(L("ca. Dez 28 FA", "~Dec 28 FA"), color: .purple)
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .sheet(isPresented: $showTrajectoryInfo) {
            CashTrajectoryInfoSheet()
        }
    }

    private func legendDot(_ text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text)
        }
    }
}

// MARK: - Tailored Job-Switch Area Chart

struct SwitchAreaChartCard: View {
    let points: [DualSeriesPoint]
    let faMarkerYear: Double
    let stdCrossX: Double?
    let sprCrossX: Double?

    @State private var filter: ChartStrategyFilter = .both
    @State private var selectedX: Double?

    private var maxPlotYear: Double {
        let relevantCross: Double? = {
            switch filter {
            case .standard: return stdCrossX
            case .sprinter: return sprCrossX
            case .both:
                if let s = stdCrossX, let p = sprCrossX { return max(s, p) }
                return stdCrossX ?? sprCrossX
            }
        }()
        guard let cross = relevantCross else { return 15.0 }
        return Double(min(15, max(4, Int(ceil(cross)) + 1)))
    }

    private var visiblePoints: [DualSeriesPoint] {
        points.filter { $0.x <= maxPlotYear }
    }

    private var activePoint: DualSeriesPoint? {
        guard let selectedX else { return nil }
        return visiblePoints.min(by: { abs($0.x - selectedX) < abs($1.x - selectedX) })
    }

    private func positiveTop(_ pt: DualSeriesPoint) -> Double {
        switch filter {
        case .both: return max(0, max(pt.standardVal, pt.sprinterVal))
        case .standard: return max(0, pt.standardVal)
        case .sprinter: return max(0, pt.sprinterVal)
        }
    }

    private func negativeBottom(_ pt: DualSeriesPoint) -> Double {
        switch filter {
        case .both: return min(0, min(pt.standardVal, pt.sprinterVal))
        case .standard: return min(0, pt.standardVal)
        case .sprinter: return min(0, pt.sprinterVal)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L("Kumulierter Vermögens-Vorsprung (€)", "Cumulative Wealth Advantage (€)"))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Picker("", selection: $filter) {
                    ForEach(ChartStrategyFilter.allCases) { f in
                        Text(f.displayName).tag(f)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 195)
            }

            if let pt = activePoint {
                HStack(spacing: 8) {
                    Text(pt.label).font(.caption2.bold())
                    Spacer()
                    if filter != .sprinter {
                        Text("Std: \(eur(pt.standardVal, showPlus: true))").font(.caption2.bold()).foregroundStyle(.orange)
                    }
                    if filter != .standard {
                        Text("Spr: \(eur(pt.sprinterVal, showPlus: true))").font(.caption2.bold()).foregroundStyle(.green)
                    }
                }
                .monospacedDigit()
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            Chart {
                ForEach(visiblePoints) { pt in
                    AreaMark(
                        x: .value("Year", pt.x),
                        yStart: .value("Zero", 0),
                        yEnd: .value("Ahead", positiveTop(pt))
                    )
                    .foregroundStyle(by: .value("Zone", "Ahead"))
                }
                ForEach(visiblePoints) { pt in
                    AreaMark(
                        x: .value("Year", pt.x),
                        yStart: .value("Behind", negativeBottom(pt)),
                        yEnd: .value("Zero", 0)
                    )
                    .foregroundStyle(by: .value("Zone", "Behind"))
                }

                if filter != .sprinter {
                    ForEach(visiblePoints) { pt in
                        LineMark(
                            x: .value("Year", pt.x),
                            y: .value("Standard", pt.standardVal),
                            series: .value("Line", "Standard")
                        )
                        .foregroundStyle(Color.orange)
                        .lineStyle(StrokeStyle(lineWidth: 2.2))
                    }
                }
                if filter != .standard {
                    ForEach(visiblePoints) { pt in
                        LineMark(
                            x: .value("Year", pt.x),
                            y: .value("Sprinter", pt.sprinterVal),
                            series: .value("Line", "Sprinter")
                        )
                        .foregroundStyle(Color.green)
                        .lineStyle(StrokeStyle(lineWidth: 2.2))
                    }
                }

                RuleMark(y: .value("Break-Even", 0))
                    .foregroundStyle(Color.red.opacity(0.75))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

                if faMarkerYear <= maxPlotYear {
                    RuleMark(x: .value("~Dec 28 FA", faMarkerYear))
                        .foregroundStyle(Color.purple.opacity(0.8))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .annotation(position: .top, alignment: .center, spacing: 4) {
                            Text(L("ca. Dez 28 FA", "~Dec 28 FA"))
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.purple)
                                .fixedSize()
                        }
                }

                if let pt = activePoint {
                    RuleMark(x: .value("Selected", pt.x))
                        .foregroundStyle(Color.primary.opacity(0.35))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                }

                if filter != .sprinter, let stdX = stdCrossX, stdX <= maxPlotYear {
                    PointMark(x: .value("Year", stdX), y: .value("Zero", 0))
                        .foregroundStyle(Color.orange)
                        .symbolSize(55)
                        .annotation(position: .top, spacing: 4) {
                            Text("Std: \(dec1(stdX)) \(L("J.", "y"))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.orange)
                                .fixedSize()
                        }
                }
                if filter != .standard, let sprX = sprCrossX, sprX <= maxPlotYear {
                    PointMark(x: .value("Year", sprX), y: .value("Zero", 0))
                        .foregroundStyle(Color.green)
                        .symbolSize(55)
                        .annotation(position: .bottom, spacing: 4) {
                            Text("Spr: \(dec1(sprX)) \(L("J.", "y"))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.green)
                                .fixedSize()
                        }
                }
            }
            .chartXScale(domain: 0...maxPlotYear)
            .chartForegroundStyleScale([
                "Ahead": LinearGradient(
                    colors: [Color.teal.opacity(0.32), Color.teal.opacity(0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                "Behind": LinearGradient(
                    colors: [Color.red.opacity(0.08), Color.red.opacity(0.32)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            ])
            .chartLegend(.hidden)
            .chartXSelection(value: $selectedX)
            .padding(.top, 14)
            .frame(height: 225)

            HStack(spacing: 12) {
                legendDot(L("Vorsprung", "Ahead"), color: .teal)
                legendDot(L("Rückstand", "Behind"), color: .red)
                legendDot("Standard", color: .orange)
                legendDot("Sprinter", color: .green)
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func legendDot(_ text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text)
        }
    }
}

#endif

// MARK: - Full Visual Multi-Page A4 PDF Report Generator (ImageRenderer + Swift Charts)

@MainActor
private enum VisualPDFReportGenerator {
    static let pageWidth: CGFloat = 595
    static let pageHeight: CGFloat = 842

    static func generate(input: SimulationInput, result: SimulationResult, options: PDFExportOptions) -> URL? {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = LocalizationManager.shared.language.locale
        dateFormatter.dateStyle = .medium
        let dateString = dateFormatter.string(from: Date())

        let includePro = AppConfig.enableProModules
        let incRunway = includePro && options.includeReichweite
        let incSwitch = includePro && options.includeJobSwitch
        let basePages = includePro ? 4 : 3
        let totalPages = basePages + (incRunway ? 1 : 0) + (incSwitch ? 1 : 0)

        var pages: [AnyView] = []
        var pageNum = 0

        pageNum += 1
        pages.append(AnyView(
            PDFPageShell(title: L("\(pageNum). Eingaben & 2027-Zeitstrahl", "\(pageNum). Inputs & 2027 Timeline"), page: pageNum, total: totalPages, date: dateString) {
                PDFInputsPageContent(input: input, result: result)
            }
        ))
        #if PRO_ENABLED
        if includePro {
            pageNum += 1
            pages.append(AnyView(
                PDFPageShell(title: L("\(pageNum). Steuer-Optimierung (5 Hebel)", "\(pageNum). Tax Optimization (5 Levers)"), page: pageNum, total: totalPages, date: dateString) {
                    PDFTaxPageContent(input: input, result: result)
                }
            ))
        }
        #endif
        pageNum += 1
        pages.append(AnyView(
            PDFPageShell(title: L("\(pageNum). Ergebnis 2027 / 2028 · Diagramme", "\(pageNum). Results 2027 / 2028 · Charts"), page: pageNum, total: totalPages, date: dateString) {
                PDFResultsChartsPageContent(input: input, result: result)
            }
        ))
        pageNum += 1
        pages.append(AnyView(
            PDFPageShell(title: L("\(pageNum). Ergebnis 2027 / 2028 · Detail-Tabellen", "\(pageNum). Results 2027 / 2028 · Detailed Tables"), page: pageNum, total: totalPages, date: dateString) {
                PDFResultsTablesPageContent(input: input, result: result)
            }
        ))
        #if PRO_ENABLED
        if incRunway {
            pageNum += 1
            pages.append(AnyView(
                PDFPageShell(title: L("\(pageNum). Reichweite & Cash-Burn", "\(pageNum). Runway & Cash-Burn"), page: pageNum, total: totalPages, date: dateString) {
                    PDFReichweitePageContent(input: input, result: result)
                }
            ))
        }
        if incSwitch {
            pageNum += 1
            pages.append(AnyView(
                PDFPageShell(title: L("\(pageNum). Gehalts-Switch & Break-Even", "\(pageNum). Job-Switch & Break-Even"), page: pageNum, total: totalPages, date: dateString) {
                    PDFJobSwitchPageContent(input: input, result: result)
                }
            ))
        }
        #endif

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SeverancePilot_2027_FullReport.pdf")
        var mediaBox = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        guard let consumer = CGDataConsumer(url: url as CFURL),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            return nil
        }

        for pageView in pages {
            let renderer = ImageRenderer(
                content: pageView
                    .frame(width: pageWidth, height: pageHeight)
                    .environment(\.colorScheme, .light)
            )
            renderer.scale = 2.0
            renderer.render { size, renderInContext in
                var box = CGRect(origin: .zero, size: size)
                ctx.beginPage(mediaBox: &box)
                renderInContext(ctx)
                ctx.endPage()
            }
        }
        ctx.closePDF()
        return url
    }
}

private struct PDFPageShell<Content: View>: View {
    let title: String
    let page: Int
    let total: Int
    let date: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("AbfindungsPilot 2027 · Gesamtanalyse", "SeverancePilot 2027 · Complete Analysis"))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.blue)
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(L("Datum: \(date)", "Date: \(date)"))
                        .font(.system(size: 9))
                        .foregroundStyle(.gray)
                    Text(L("Seite \(page) / \(total)", "Page \(page) / \(total)"))
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.gray)
                }
            }
            Divider()

            content()

            Spacer(minLength: 4)

            Divider()
            Text(L("Hinweis (§ 2 StBerG): Unverbindliche Schätzung & Modellrechnung (2027). Keine Steuer-, Rechts- oder Abfindungsberatung. Keine rechtliche Haftung.", "Disclaimer (§ 2 StBerG): Non-binding estimate & simulation (2027). Not tax, legal, or severance advice. No legal liability."))
                .font(.system(size: 8))
                .foregroundStyle(.gray)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 24)
        .background(Color.white)
    }
}

private struct PDFSectionBox<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(.blue)
            content()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.965))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(white: 0.88), lineWidth: 0.7))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private func pdfRow(_ left: String, _ right: String, color: Color = .black, bold: Bool = false) -> some View {
    HStack {
        Text(left)
            .font(.system(size: 9.5, weight: bold ? .semibold : .regular))
            .foregroundStyle(bold ? .black : Color(white: 0.3))
        Spacer()
        Text(right)
            .font(.system(size: 9.5, weight: bold ? .bold : .medium))
            .monospacedDigit()
            .foregroundStyle(color)
    }
}

private func pdfKpiBox(_ title: String, value: String, sub: String, color: Color) -> some View {
    VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.system(size: 8.5, weight: .medium)).foregroundStyle(.gray)
        Text(value).font(.system(size: 13, weight: .bold)).monospacedDigit().foregroundStyle(color)
        Text(sub).font(.system(size: 8)).foregroundStyle(.gray)
    }
    .padding(8)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(white: 0.965))
    .overlay(RoundedRectangle(cornerRadius: 8).stroke(color.opacity(0.35), lineWidth: 0.8))
    .clipShape(RoundedRectangle(cornerRadius: 8))
}

private struct PDFInputsPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    var body: some View {
        VStack(spacing: 10) {
            PDFSectionBox(title: L("Basisdaten & Abfindung", "Core Data & Severance")) {
                pdfRow(L("Basis-Abfindung Brutto", "Base Severance Gross"), eur(input.bruttoAbfindung), bold: true)
                pdfRow(L("Altes Monatsbrutto", "Old Monthly Gross"), eur(input.altesMonatsgehalt))
                pdfRow(L("Austrittsmonat 2027 · Kündigungsfrist", "Exit Month 2027 · Notice Period"), L("Monat \(input.payoutMonth2027)/2027 · \(input.fristMonate) Mon.", "Month \(input.payoutMonth2027)/2027 · \(input.fristMonate) mo."))
                pdfRow(L("AG-Fiktivgehalt (LSt)", "Employer Ref. Salary"), "\(eur(result.effectiveAgFiktiv)) (\(result.isAgFiktivAutoDefault ? L("Auto", "Auto") : L("Manuell", "Manual")))")
                pdfRow(L("Sprinter-Option", "Sprinter Option"), input.turboEnabled ? L("Aktiv (\(String(format: "%.1fx", input.turboFaktor)) · Bonus \(eur(result.sprinterBonusGross, showPlus: true)))", "Active (\(String(format: "%.1fx", input.turboFaktor)) · Bonus \(eur(result.sprinterBonusGross, showPlus: true)))") : L("Aus", "Off"), color: input.turboEnabled ? .orange : .gray)
                if input.turboEnabled {
                    pdfRow(L("ALG-1-Sperrzeit (12 Wo.)", "ALG 1 Suspension (12 wks)"), input.includeAlg1Loss ? L("Abgezogen", "Deducted") : L("Ausgenommen", "Excluded"))
                }
            }

            PDFSectionBox(title: L("Einkommen 2027, Neu-Job & ALG 1 (§ 32b)", "2027 Income, New Job & ALG 1 (§ 32b Progression)")) {
                pdfRow(L("Alter Arbeitgeber in 2027", "Old Employer in 2027"), L("\(result.oldJobMonths2027) Mon. = \(eur(result.oldJobGross2027))", "\(result.oldJobMonths2027) mo. = \(eur(result.oldJobGross2027))"))
                let newJobText = input.hasSyncedNewJob2027
                    ? L("Ab Monat \(input.newJobStartMonth2027)/2027 (\(result.newJobMonths2027) Mon. = \(eur(result.newJobGross2027)))", "From month \(input.newJobStartMonth2027)/2027 (\(result.newJobMonths2027) mo. = \(eur(result.newJobGross2027)))")
                    : L("Kein Startmonat 2027 (Zusatz 2027: \(eur(result.newJobGross2027)))", "No 2027 start month (Extra 2027: \(eur(result.newJobGross2027)))")
                pdfRow(L("Neuer Job in 2027", "New Job in 2027"), newJobText)
                pdfRow(L("ALG 1 in 2027 (§ 32b)", "ALG 1 in 2027 (§ 32b)"), result.alg1Months2027 > 0 ? L("\(result.alg1Months2027) Mon. = \(eur(result.alg1Ersatzleistung2027)) · Progression \(pct(result.progressionRatePct2027))", "\(result.alg1Months2027) mo. = \(eur(result.alg1Ersatzleistung2027)) · Progression \(pct(result.progressionRatePct2027))") : "0 €", color: result.alg1Months2027 > 0 ? .cyan : .gray)
                if input.extraWerbungskosten2027 > 0 {
                    pdfRow(L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> 1,430 €)"), L("\(eur(input.extraWerbungskosten2027)) (Spart \(eur(result.werbungskostenSaved, showPlus: true)))", "\(eur(input.extraWerbungskosten2027)) (Saves \(eur(result.werbungskostenSaved, showPlus: true)))"), color: .green)
                }
                Divider()
                pdfRow(L("Gesamtes Gehaltsbrutto 2027", "Total 2027 Salary Gross"), eur(result.totalGross2027), bold: true)
                pdfRow(L("Geschätztes Nettogehalt 2027", "Estimated 2027 Net Salary"), eur(result.netSalary2027), color: .green, bold: true)
            }

            PDFSectionBox(title: L("Familie, Steuer & Krankenversicherung", "Family, Tax Filing & Health Insurance")) {
                pdfRow(L("Steuertarif", "Tax Filing Status"), input.isSplitting ? L("Ehegattensplitting (§ 32a Abs. 5)", "Joint Splitting (§ 32a Abs. 5)") : L("Grundtarif", "Single Filing"))
                if input.isSplitting {
                    pdfRow(L("Gehalt Partner/in 2027", "Partner 2027 Gross"), eur(input.partnerGehalt2027))
                    pdfRow(L("Splitting-Effekt auf Abfindung", "Splitting Impact on Severance"), eur(result.splittingAdvantageEur, showPlus: true), color: result.splittingAdvantageEur >= 0 ? .green : .red, bold: true)
                }
                pdfRow(L("Kinderfreibetrag · ALG-1-Satz", "Child Allowances · ALG 1 Rate"), "\(dec1(input.kinderZahl)) · \(Int(input.alg1SatzPct))%")
                pdfRow(L("Kirchensteuer", "Church Tax"), input.churchRate > 0 ? "\(pct(input.churchRate * 100))\(input.churchTaxPartialRemission ? L(" (50 % Erlass: \(eur(result.churchTaxRemissionSaved, showPlus: true)))", " (50% Remission: \(eur(result.churchTaxRemissionSaved, showPlus: true)))") : "")" : "0%")
                pdfRow(L("GKV vor Austritt · Zusatzbeitrag", "Pre-Exit Health Ins. · Add-on Rate"), "\(input.preExitGkv.displayName) · \(pct(input.kvZusatzbeitragPct))")
            }
        }
    }
}

#if PRO_ENABLED
private struct PDFTaxPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    var body: some View {
        VStack(spacing: 10) {
            PDFSectionBox(title: L("Steuer-Optimierung & Sweet-Spots", "Tax Optimization Status & Sweet-Spots")) {
                pdfRow(L("Optimierung aktiv", "Optimization Active"), input.taxOptimizationEnabled ? L("Ja (Modus: \(input.solverMode.displayName))", "Yes (Mode: \(input.solverMode.displayName))") : L("Deaktiviert (alle Hebel 0 €)", "Disabled (all levers 0 €)"), color: input.taxOptimizationEnabled ? .green : .gray, bold: true)
                pdfRow(L("Rürup-Höchstbetrag (§ 10 Abs. 3)", "Rürup Maximum Cap (§ 10 Abs. 3)"), L("\(eur(result.ruerupMaxCap)) (Rest: \(eur(result.ruerupCapRemaining)))", "\(eur(result.ruerupMaxCap)) (Remaining: \(eur(result.ruerupCapRemaining)))"))
                pdfRow(L("Rürup Cash-Plus Sweet-Spot", "Rürup Cash-Plus Sweet-Spot"), eur(result.ruerupSweetSpot))
                pdfRow(L("PV-IAB Sweet-Spot (zvE → 0 €)", "PV-IAB Sweet-Spot (zvE → 0 €)"), L("\(eur(result.iabSweetSpotPurchase)) Kaufpreis", "\(eur(result.iabSweetSpotPurchase)) purchase"))
                Divider()
                pdfRow(L("Gesamter Steuer- & Skonto-Vorteil", "Total Tax & Discount Benefit From Levers"), eur(result.totalLeverSavings, showPlus: true), color: .green, bold: true)
            }

            PDFSectionBox(title: L("Übersicht aller 5 Steuer-Hebel", "Breakdown of All 5 Tax Levers")) {
                pdfRow(L("1. bAV-Umwandlung (§ 3 Nr. 63)", "1. bAV Conversion (§ 3 Nr. 63)"), L("\(eur(result.solvedBav))  →  Sofort-Ersparnis \(eur(result.bavSavings, showPlus: true)) (\(pct(result.bavSavingsPct)))", "\(eur(result.solvedBav))  →  Immediate Savings \(eur(result.bavSavings, showPlus: true)) (\(pct(result.bavSavingsPct)))"), color: result.solvedBav > 0 ? .blue : .gray)
                pdfRow(L("2. Rürup / Basisrente (§ 10)", "2. Rürup / Basic Pension (§ 10)"), L("\(eur(result.solvedRuerup))  →  Ersparnis \(eur(result.ruerupSavings, showPlus: true)) (\(pct(result.ruerupSavingsPct)))", "\(eur(result.solvedRuerup))  →  Savings \(eur(result.ruerupSavings, showPlus: true)) (\(pct(result.ruerupSavingsPct)))"), color: result.solvedRuerup > 0 ? .indigo : .gray)
                pdfRow(L("3. DRV Rentennachkauf (V0210)", "3. DRV Pension Buyback (V0210)"), L("\(eur(result.solvedDrv))  →  Ersparnis \(eur(result.drvSavings, showPlus: true)) (\(pct(result.drvSavingsPct)))", "\(eur(result.solvedDrv))  →  Savings \(eur(result.drvSavings, showPlus: true)) (\(pct(result.drvSavingsPct)))"), color: result.solvedDrv > 0 ? .teal : .gray)
                pdfRow(L("4. PV-Investment (50 % IAB § 7g)", "4. PV Investment (50% IAB § 7g)"), L("\(eur(result.solvedPvPurchase))  →  Ersparnis \(eur(result.iabSavings, showPlus: true)) (\(pct(result.iabSavingsPct)))", "\(eur(result.solvedPvPurchase))  →  Savings \(eur(result.iabSavings, showPlus: true)) (\(pct(result.iabSavingsPct)))"), color: result.solvedPvPurchase > 0 ? .green : .gray)
                let kvBenefit = result.kvPrepayTaxSavings + result.kvPrepayDiscountEur
                pdfRow(L("5. KV/PV-Vorauszahlung (\(result.solvedKvMonths) Mon. · § 10)", "5. Health/Care Prepayment (\(result.solvedKvMonths) mo. · § 10)"), L("\(eur(result.kvPrepayCashOut2027))  →  Vorteil \(eur(kvBenefit, showPlus: true)) (\(pct(result.kvPrepayTotalBenefitPct)))", "\(eur(result.kvPrepayCashOut2027))  →  Benefit \(eur(kvBenefit, showPlus: true)) (\(pct(result.kvPrepayTotalBenefitPct)))"), color: result.solvedKvMonths > 0 ? .mint : .gray)
            }

            if !result.leverBars.isEmpty {
                PDFSectionBox(title: L("Steuerersparnis-Realität: Normaljahr (blass) vs. Abfindungs-Extra / § 34 (kräftig)", "Tax Savings Reality: Normal Year (muted) vs. Severance Extra / § 34 (bright)")) {
                    Chart {
                        ForEach(result.leverBars) { bar in
                            if bar.mutedBaselineBarEur > 0 {
                                BarMark(
                                    x: .value("EUR", bar.mutedBaselineBarEur),
                                    y: .value("Lever", bar.lever.shortLabel)
                                )
                                .foregroundStyle(bar.lever.baseColor.opacity(0.38))
                            }
                            if bar.brightSeveranceExtraEur > 0 {
                                BarMark(
                                    x: .value("EUR", bar.brightSeveranceExtraEur),
                                    y: .value("Lever", bar.lever.shortLabel)
                                )
                                .foregroundStyle(bar.lever.baseColor)
                            }
                        }
                    }
                    .frame(height: CGFloat(max(85, result.leverBars.count * 32)))
                }
            }

            if result.vorsorgeTotalBrutto > 0 {
                PDFSectionBox(title: L("Gebundenes Altersvorsorge-Kapital", "Locked Retirement Capital")) {
                    pdfRow(L("Altersvorsorge-Kapital gesamt (bAV + Rürup + DRV)", "Total Locked Retirement Capital (bAV + Rürup + DRV)"), eur(result.vorsorgeTotalBrutto), color: .teal, bold: true)
                    pdfRow(L("Gesamtvermögen (2027 Cash-Bilanz + Altersvorsorge)", "Total Wealth (2027 Cash Result + Retirement)"), eur(result.endLiquidity2028 + result.vorsorgeTotalBrutto), bold: true)
                }
            }
        }
    }
}

#endif

private struct PDFResultsChartsPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    private var barItems: [GrossToNetBarItem] {
        [
            GrossToNetBarItem(label: L("Brutto", "Gross"), fullLabel: L("Brutto-Abfindung", "Gross Severance"), value: result.barBruttoVorSteuer, color: .gray),
            GrossToNetBarItem(label: L("Netto 27", "2027 Net"), fullLabel: L("Netto-Abfindung 2027 (Sofort)", "2027 Immediate Net Severance"), value: result.sofortNetto2027, color: .orange),
            GrossToNetBarItem(label: L("FA Dez 28", "~Dec 28 FA"), fullLabel: L("FA-Erstattung ca. Dez. 2028", "~Dec 2028 Tax Refund"), value: max(0, result.finanzamtRefundOct2028), color: .green),
            GrossToNetBarItem(label: L("Netto 28", "2028 Net"), fullLabel: L("Netto-Abfindung gesamt (2028)", "Total Net Severance (2028)"), value: result.barNettoAbfindung, color: .blue)
        ]
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                pdfKpiBox(L("Sofort-Netto 2027", "2027 Immediate Net"), value: eur(result.sofortNetto2027), sub: L("nach Lohnsteuer", "after payroll tax"), color: .orange)
                pdfKpiBox(L("FA ca. Dez. 2028", "~Dec 2028 FA Refund"), value: eur(result.finanzamtRefundOct2028, showPlus: true), sub: "§ 34 & § 32b EStG", color: result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                pdfKpiBox(L("Netto-Auszahlung", "Net Payout"), value: eur(result.barNettoAbfindung), sub: L("Sofort 27 + ca. Dez 28 FA", "2027 Net + ~Dec 28 FA"), color: .blue)
                pdfKpiBox(
                    L("Steuerlast § 34", "Final Tax § 34"),
                    value: result.totalTaxFinal >= 0 ? eur(result.totalTaxFinal) : eur(-result.totalTaxFinal, showPlus: true),
                    sub: "\(pct(result.finalTaxRatePct)) · \(L("inkl. Soli/KiSt", "incl. Soli/Church"))",
                    color: .purple
                )
            }

            HStack(spacing: 8) {
                pdfDonutBox(
                    title: L("1. Sofort-Abrechnung AG (2027)", "1. Employer Payroll (2027)"),
                    netLabel: L("Sofort 27", "2027 Net"),
                    netVal: max(0, result.sofortNetto2027),
                    taxLabel: L("Lohnsteuer", "Payroll Tax"),
                    taxVal: max(0, result.upfrontPayrollTax)
                )
                pdfDonutBox(
                    title: L("2. Endabrechnung FA (2028)", "2. Final Assessment (2028)"),
                    netLabel: L("Netto-Auszahlung", "Net Payout"),
                    netVal: max(0, result.barNettoAbfindung),
                    taxLabel: L("Steuer § 34", "Final Tax"),
                    taxVal: max(0, result.totalTaxFinal)
                )
            }

            PDFSectionBox(title: L("Abfindung: Brutto → Netto", "Severance: Gross → Net")) {
                Chart(barItems) { item in
                    BarMark(
                        x: .value("Stage", item.label),
                        y: .value("€", item.value)
                    )
                    .foregroundStyle(item.color)
                    .cornerRadius(4)
                    .annotation(position: .top) {
                        Text(eur(item.value))
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.black)
                    }
                }
                .frame(height: 155)
            }

            if input.turboEnabled && !result.waterfallSteps.isEmpty {
                PDFSectionBox(title: L("Sprinter Netto-Brücke (Wasserfall · Saldo \(eur(result.sprinterNetGain, showPlus: true)))", "Sprinter Net Bridge (Waterfall · Balance \(eur(result.sprinterNetGain, showPlus: true)))")) {
                    Chart {
                        RuleMark(x: .value("Zero", 0))
                            .foregroundStyle(Color.gray.opacity(0.45))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))

                        if result.waterfallSteps.count > 1 {
                            ForEach(0..<(result.waterfallSteps.count - 1), id: \.self) { idx in
                                let connX = result.waterfallSteps[idx].runningTotal
                                LineMark(
                                    x: .value("Conn", connX),
                                    y: .value("Item", result.waterfallSteps[idx].label),
                                    series: .value("Connector", idx)
                                )
                                .foregroundStyle(Color.gray.opacity(0.45))
                                .lineStyle(StrokeStyle(lineWidth: 0.9, dash: [2, 2]))

                                LineMark(
                                    x: .value("Conn", connX),
                                    y: .value("Item", result.waterfallSteps[idx + 1].label),
                                    series: .value("Connector", idx)
                                )
                                .foregroundStyle(Color.gray.opacity(0.45))
                                .lineStyle(StrokeStyle(lineWidth: 0.9, dash: [2, 2]))
                            }
                        }

                        ForEach(result.waterfallSteps) { step in
                            let c: Color = step.isTotal ? (step.delta >= 0 ? .blue : .red) : (step.delta >= 0 ? .green : .orange)
                            BarMark(
                                xStart: .value("Start", step.start),
                                xEnd: .value("End", step.end),
                                y: .value("Item", step.label)
                            )
                            .foregroundStyle(c)
                            .cornerRadius(3)
                            .annotation(position: step.delta >= 0 ? .trailing : .leading, spacing: 3) {
                                Text(compactK(step.delta, showPlus: true))
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(c)
                                    .fixedSize()
                            }
                        }
                    }
                    .frame(height: 165)
                }
            }
        }
    }

    private func pdfDonutBox(title: String, netLabel: String, netVal: Double, taxLabel: String, taxVal: Double) -> some View {
        let slices = [
            DonutSliceItem(label: netLabel, value: netVal, color: .green),
            DonutSliceItem(label: taxLabel, value: taxVal, color: .red)
        ]
        return PDFSectionBox(title: title) {
            HStack(spacing: 10) {
                Chart(slices) { item in
                    SectorMark(angle: .value("Amount", item.value), innerRadius: .ratio(0.6), angularInset: 1.5)
                        .foregroundStyle(item.color)
                }
                .frame(width: 95, height: 95)

                VStack(alignment: .leading, spacing: 5) {
                    pdfRow(netLabel, eur(netVal), color: .green, bold: true)
                    pdfRow(taxLabel, eur(taxVal), color: .red, bold: true)
                    Divider()
                    pdfRow(L("Brutto-Auszahlung", "Gross Payout"), eur(netVal + taxVal), bold: true)
                }
            }
        }
    }
}

private struct PDFResultsTablesPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    var body: some View {
        VStack(spacing: 8) {
            PDFSectionBox(title: L("1. Sofort-Abrechnung AG (2027)", "1. Employer Payroll Settlement (2027)")) {
                pdfRow(L("Basis-Abfindung Brutto", "Base Severance Gross"), eur(input.bruttoAbfindung))
                if input.turboEnabled {
                    pdfRow(L("+ Sprinter-Prämie Brutto", "+ Sprinter Bonus Gross"), eur(result.sprinterBonusGross, showPlus: true), color: .green)
                    pdfRow(L("= Effektive Abfindung Brutto", "= Effective Severance Gross"), eur(result.effectiveAbfindung), bold: true)
                }
                if result.solvedBav > 0 {
                    pdfRow(L("− bAV-Umwandlung (§ 3 Nr. 63)", "− bAV Conversion (§ 3 Nr. 63)"), eur(-result.solvedBav), color: .blue)
                }
                if result.solvedDrv > 0 {
                    pdfRow(L("− DRV-Direktzahlung (V0210)", "− DRV Direct Payment (V0210)"), eur(-result.solvedDrv), color: .teal)
                }
                pdfRow(L("= Brutto-Auszahlung vor Steuern", "= Gross Payout Before Tax"), eur(result.barBruttoVorSteuer), bold: true)
                pdfRow(L("− Lohnsteuer-Einbehalt (AG)", "− Payroll Income Tax (Employer)"), eur(-result.upfrontPayrollEst), color: .red)
                if input.churchRate > 0 || result.upfrontPayrollChurch > 0.5 {
                    pdfRow(L("− Kirchensteuer (AG · \(Int(round(input.churchRate * 100))) %)", "− Church Tax (Employer · \(Int(round(input.churchRate * 100)))%)"), eur(-result.upfrontPayrollChurch), color: .red)
                }
                if result.upfrontPayrollSoli > 0.5 {
                    pdfRow(L("− Solidaritätszuschlag (AG)", "− Solidarity Surcharge (Soli)"), eur(-result.upfrontPayrollSoli), color: .red)
                }
                pdfRow(L("= Abzug AG gesamt (\(pct(result.upfrontTaxRatePct)))", "= Total Payroll Tax (\(pct(result.upfrontTaxRatePct)))"), eur(-result.upfrontPayrollTax), color: .red)
                Divider()
                pdfRow(L("= Sofort-Netto 2027", "= 2027 Immediate Net"), eur(result.sofortNetto2027), color: .orange, bold: true)
            }

            PDFSectionBox(title: L("2. Endabrechnung Finanzamt (2028, inkl. § 34 & § 32b)", "2. Final Tax Assessment (2028, incl. § 34 & § 32b)")) {
                pdfRow(L("Brutto-Auszahlung (Abfindung)", "Gross Payout (Severance)"), eur(result.barBruttoVorSteuer))
                if result.werbungskostenSaved > 0 {
                    pdfRow(L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> 1,430 €)"), eur(-input.extraWerbungskosten2027), color: .green)
                }
                if result.totalTaxFinal >= 0 {
                    pdfRow(L("− Einkommensteuer (§ 34)", "− Income Tax (§ 34)"), eur(-result.finalAbfEst), color: .red)
                    if input.churchRate > 0 || abs(result.finalAbfChurch) > 0.5 {
                        pdfRow(L("− Kirchensteuer (§ 34 · \(Int(round(input.churchRate * 100))) %)", "− Church Tax (§ 34 · \(Int(round(input.churchRate * 100)))%)"), eur(-result.finalAbfChurch), color: .red)
                    }
                    if abs(result.finalAbfSoli) > 0.5 {
                        pdfRow(L("− Solidaritätszuschlag (Soli)", "− Solidarity Surcharge (Soli)"), eur(-result.finalAbfSoli), color: .red)
                    }
                    pdfRow(L("= Steuer auf Abfindung (§ 34 · \(pct(result.finalTaxRatePct)))", "= Tax on Severance (§ 34 · \(pct(result.finalTaxRatePct)))"), eur(-result.totalTaxFinal), color: .red)
                } else {
                    pdfRow(L("+ Steuergutschrift (inkl. LSt-Erstattung)", "+ Tax Credit (incl. Payroll Refund)"), eur(-result.totalTaxFinal, showPlus: true), color: .green)
                }
                if result.churchTaxRemissionSaved > 0 {
                    pdfRow(L("Inkl. 50 % KiSt-Teilerlass", "Incl. 50% Church Tax Remission"), eur(result.churchTaxRemissionSaved, showPlus: true), color: .green)
                }
                if input.kinderZahl > 0 {
                    pdfRow(L("Kinder-Vorteil (§ 31)", "Child Benefit (§ 31)"), eur(result.kinderBenefitNet, showPlus: true), color: .green)
                }
                pdfRow(L("= Netto Abfindung (allein)", "= Net Severance (alone)"), eur(result.barNettoAbfindung), color: .blue, bold: true)
                pdfRow(L("Davon FA-Erstattung Abfindung (§ 34)", "Thereof Severance FA Refund (§ 34)"), eur(result.finanzamtRefundOct2028, showPlus: true), color: result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                Divider()
                Text(L("GEHALT & ALG 1 IN 2027", "2027 SALARY & ALG 1"))
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.gray)
                pdfRow(L("2027 Gehalt Brutto (Alt + Neu)", "2027 Salary Gross (Old + New)"), eur(result.totalGross2027))
                pdfRow(L("= Netto-Gehalt 2027 (ausgezahlt)", "= Net Salary 2027 (paid out)"), eur(result.netSalary2027), color: .green, bold: true)
                if result.salaryLohnsteuerRefund2028 > 0.5 {
                    pdfRow(L("+ LSt-Erstattung Teiljahr (ca. Dez. 28)", "+ Partial-Year LSt Refund (~Dec 28)"), eur(result.salaryLohnsteuerRefund2028, showPlus: true), color: .green)
                }
                if result.alg1Months2027 > 0 {
                    pdfRow(L("+ ALG 1 2027 (§ 32b · \(pct(result.progressionRatePct2027)))", "+ ALG 1 2027 (§ 32b · \(pct(result.progressionRatePct2027)))"), eur(result.alg1Ersatzleistung2027, showPlus: true), color: .cyan)
                }
            }

            PDFSectionBox(title: L("3. Harter Liquiditäts-Zeitstrahl (2027 → Ende 2028)", "3. Hard Cash-Flow Timeline (2027 → End 2028)")) {
                pdfRow(L("Zufluss: Sofort-Netto 2027", "Cash-In: 2027 Immediate Net"), eur(result.sofortNetto2027), bold: true)
                pdfRow(L("+ Zufluss: Nettogehalt 2027", "+ Cash-In: 2027 Net Salary"), eur(result.netSalary2027, showPlus: true), color: .green)
                if result.alg1Ersatzleistung2027 > 0 {
                    pdfRow(L("+ Zufluss: ALG 1 in 2027 (\(result.alg1Months2027) Mon.)", "+ Cash-In: ALG 1 in 2027 (\(result.alg1Months2027)m)"), eur(result.alg1Ersatzleistung2027, showPlus: true), color: .cyan)
                }
                if result.solvedRuerup > 0 {
                    pdfRow(L("− Abfluss: Rürup-Beitrag", "− Cash-Out: Rürup Contribution"), eur(-result.solvedRuerup), color: .indigo)
                }
                if result.kvPrepayCashOut2027 > 0 {
                    pdfRow(L("− Abfluss: KV-Vorauszahlung (\(result.solvedKvMonths) Mon.)", "− Cash-Out: KV Prepayment (\(result.solvedKvMonths) mo.)"), eur(-result.kvPrepayCashOut2027), color: .mint)
                }
                if result.ruhensGkvTotal > 0 {
                    pdfRow(L("− Abfluss: Freiwillige GKV (Ruhenszeit)", "− Cash-Out: Voluntary GKV (Waiting Period)"), eur(-result.ruhensGkvTotal), color: .red)
                }
                Divider()
                pdfRow(L("= KONTOSTAND am 31.12.2027", "= BANK CASH on Dec 31, 2027"), eur(result.kontoCashEnd2027), bold: true)
                pdfRow(L("+ Zufluss: FA-Erstattung Abfindung (ca. Dez. 28)", "+ Cash-In: Severance FA Refund (~Dec 28)"), eur(result.finanzamtRefundOct2028, showPlus: true), color: result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                if result.salaryLohnsteuerRefund2028 > 0.5 {
                    pdfRow(L("+ Zufluss: LSt-Erstattung Teiljahr (ca. Dez. 28)", "+ Cash-In: Partial-Year LSt Refund (~Dec 28)"), eur(result.salaryLohnsteuerRefund2028, showPlus: true), color: .green)
                }
                Divider()
                pdfRow(L("= 2027 Cash-Bilanz", "= 2027 Cash Result"), eur(result.endLiquidity2028), color: .purple, bold: true)
            }

            if result.vorsorgeTotalBrutto > 0 {
                PDFSectionBox(title: L("4. Altersvorsorge-Kapital (Zukunft · Brutto)", "4. Retirement Capital (Future · Gross Invested)")) {
                    if result.solvedBav > 0 { pdfRow(L("bAV-Umwandlung (§ 3 Nr. 63)", "bAV Conversion (§ 3 Nr. 63)"), eur(result.solvedBav), color: .blue) }
                    if result.solvedRuerup > 0 { pdfRow(L("Rürup / Basisrente (§ 10)", "Rürup / Basic Pension (§ 10)"), eur(result.solvedRuerup), color: .indigo) }
                    if result.solvedDrv > 0 { pdfRow(L("DRV Rentennachkauf (V0210)", "DRV Pension Buyback (V0210)"), eur(result.solvedDrv), color: .teal) }
                    Divider()
                    pdfRow(L("= Vorsorge-Kapital Brutto gesamt", "= Total Retirement Gross"), eur(result.vorsorgeTotalBrutto), color: .teal, bold: true)
                    pdfRow(L("Gesamtvermögen (2027 Cash-Bilanz + Rente)", "Total Wealth (2027 Cash Result + Retirement)"), eur(result.endLiquidity2028 + result.vorsorgeTotalBrutto), bold: true)
                }
            }
        }
    }
}

#if PRO_ENABLED
private struct PDFReichweitePageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    private var phaseMaxX: Double {
        let m = max(result.standardRunwayMonths, result.sprinterRunwayMonths, result.faRefundMonthIndex)
        return max(18, m * 1.28)
    }

    var body: some View {
        VStack(spacing: 9) {
            PDFSectionBox(title: L("Parameter & Meilensteine", "Parameters & Milestones")) {
                pdfRow(L("Monatsausgaben · Tag-0-Abfluss", "Monthly Net Expenses · Day-0 Outflow"), L("\(eur(input.monthlyExpenses))/Mo · \(eur(input.upfrontSpend2027))", "\(eur(input.monthlyExpenses))/mo · \(eur(input.upfrontSpend2027))"))
                pdfRow(L("ALG-1-Anspruch · GKV nach ALG 1", "ALG 1 Entitlement · Post-ALG 1 Health Ins."), L("\(input.alg1ClaimMonths) Mon. (\(Int(input.alg1SatzPct)) %) · \(eur(result.effectivePostGkvMonthly))/Mo", "\(input.alg1ClaimMonths) mo. (\(Int(input.alg1SatzPct))%) · \(eur(result.effectivePostGkvMonthly))/mo"))
                pdfRow(L("Real-Rendite p.a. (nach Steuer)", "Real Return p.a. (After Tax)"), pct(input.realReturnPct))
                Divider()
                pdfRow(L("Standard (Frist) vs. Sprinter (Sofort)", "Standard (Notice) vs. Sprinter (Immediate)"), L("Std: \(result.standardRunwayMonths >= 72 ? "> 72 Mon." : "\(Int(result.standardRunwayMonths)) Mon.") (\(result.standardDepletionDate))  ·  Spr: \(result.sprinterRunwayMonths >= 72 ? "> 72 Mon." : "\(Int(result.sprinterRunwayMonths)) Mon.") (\(result.sprinterDepletionDate))", "Std: \(result.standardRunwayMonths >= 72 ? "> 72 mo." : "\(Int(result.standardRunwayMonths)) mo.") (\(result.standardDepletionDate))  ·  Spr: \(result.sprinterRunwayMonths >= 72 ? "> 72 mo." : "\(Int(result.sprinterRunwayMonths)) mo.") (\(result.sprinterDepletionDate))"), bold: true)
                pdfRow(L("ALG 1 endet", "ALG 1 ends"), "Std: \(result.standardAlg1EndDate)  ·  Spr: \(result.sprinterAlg1EndDate)")
                pdfRow(L("Dez.-2028-Brücke", "~Dec 2028 Bridge"), L("Std: \(result.standardBridgeSafe ? "Sicher" : "Lücke")  ·  Spr: \(result.sprinterBridgeSafe ? "Sicher" : "Lücke")", "Std: \(result.standardBridgeSafe ? "Safe" : "Shortfall")  ·  Spr: \(result.sprinterBridgeSafe ? "Safe" : "Shortfall")"))
                if abs(input.realReturnPct) > 0.01 {
                    pdfRow(L("Real-Rendite / Inflationseffekt", "Real Return / Inflation Impact"), "Std: \(eur(result.standardRealReturnImpactEur, showPlus: true))  ·  Spr: \(eur(result.sprinterRealReturnImpactEur, showPlus: true))", color: result.standardRealReturnImpactEur >= 0 ? .green : .red, bold: true)
                }
            }

            PDFSectionBox(title: L("Lebensphasen-Zeitstrahl", "Life-Phase Timeline")) {
                Chart {
                    ForEach(result.runwayPhaseBars) { bar in
                        BarMark(
                            xStart: .value("Start", bar.startMonth),
                            xEnd: .value("End", bar.endMonth),
                            y: .value("Strategy", bar.strategy)
                        )
                        .foregroundStyle(by: .value("Phase", bar.phase))
                        .cornerRadius(3)
                        .annotation(position: .trailing, spacing: 4) {
                            if bar.isLast {
                                Text(bar.endDateLabel)
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(bar.strategy == "Sprinter" ? .green : .orange)
                            }
                        }
                    }
                    RuleMark(x: .value("~Dec 28 FA", result.faRefundMonthIndex))
                        .foregroundStyle(Color.purple.opacity(0.8))
                        .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                }
                .chartXScale(domain: 0...phaseMaxX)
                .chartForegroundStyleScale([
                    "Salary/Notice": Color.blue,
                    "Waiting Period": Color.orange,
                    "ALG 1": Color.cyan,
                    "Privateer": Color.green
                ])
                .chartLegend(.hidden)
                .frame(height: 125)

                HStack(spacing: 12) {
                    HStack(spacing: 4) { Circle().fill(Color.blue).frame(width: 6, height: 6); Text(L("Gehalt / Frist", "Salary / Notice")) }
                    HStack(spacing: 4) { Circle().fill(Color.orange).frame(width: 6, height: 6); Text(L("Ruhenszeit", "Waiting Period")) }
                    HStack(spacing: 4) { Circle().fill(Color.cyan).frame(width: 6, height: 6); Text("ALG 1") }
                    HStack(spacing: 4) { Circle().fill(Color.green).frame(width: 6, height: 6); Text(L("Privatier", "Privateer")) }
                }
                .font(.system(size: 8.5))
                .foregroundStyle(.gray)
            }

            PDFSectionBox(title: L("Konto-Liquiditätsverlauf (€) · Standard (Orange) vs. Sprinter (Grün)", "Cash Balance Trajectory (€) · Standard (Orange) vs. Sprinter (Green)")) {
                Chart {
                    ForEach(result.runwayCurve) { pt in
                        LineMark(x: .value("Month", pt.x), y: .value("Standard", pt.standardVal), series: .value("L", "Std"))
                            .foregroundStyle(Color.orange)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                        LineMark(x: .value("Month", pt.x), y: .value("Sprinter", pt.sprinterVal), series: .value("L", "Spr"))
                            .foregroundStyle(Color.green)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    RuleMark(x: .value("~Dec 28 FA", result.faRefundMonthIndex))
                        .foregroundStyle(Color.purple.opacity(0.8))
                        .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                }
                .frame(height: 225)
            }
        }
    }
}

private struct PDFJobSwitchPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    private var maxPlotYear: Double {
        if let s = result.breakEvenYearStandard, let p = result.breakEvenYearSprinter {
            return Double(min(15, max(4, Int(ceil(max(s, p))) + 1)))
        }
        if let c = result.breakEvenYearStandard ?? result.breakEvenYearSprinter {
            return Double(min(15, max(4, Int(ceil(c)) + 1)))
        }
        return 15.0
    }

    private var visiblePoints: [DualSeriesPoint] {
        result.switchCurve.filter { $0.x <= maxPlotYear }
    }

    var body: some View {
        VStack(spacing: 10) {
            PDFSectionBox(title: L("Parameter & Break-Even-Vergleich", "Parameters & Break-Even Comparison")) {
                pdfRow(L("Altes vs. Neues Jahresbrutto", "Old vs. New Annual Gross"), "\(eur(input.altesMonatsgehalt * 12))  →  \(eur(result.effectiveSwitchNewAnnualGross))\(result.isSwitchSyncedFromInputs ? L(" (Synchron)", " (Synced)") : "")")
                pdfRow(L("Pause vor Neustart · Wachstum p.a.", "Pause Before Restart · Annual Growth"), L("Std: \(result.effectiveSwitchPauseStd) Mon. / Spr: \(result.effectiveSwitchPauseSpr) Mon. · \(pct(input.switchAnnualGrowthPct))", "Std: \(result.effectiveSwitchPauseStd) mo. / Spr: \(result.effectiveSwitchPauseSpr) mo. · \(pct(input.switchAnnualGrowthPct))"))
                Divider()
                let stdBe = result.breakEvenYearStandard.map { L("\(dec1($0)) J. (\(result.breakEvenDateStandard ?? ""))", "\(dec1($0)) yrs (\(result.breakEvenDateStandard ?? ""))") } ?? L("> 15 J. (dauerhaft im Plus)", "> 15 yrs (permanently ahead)")
                let sprBe = result.breakEvenYearSprinter.map { L("\(dec1($0)) J. (\(result.breakEvenDateSprinter ?? ""))", "\(dec1($0)) yrs (\(result.breakEvenDateSprinter ?? ""))") } ?? L("> 15 J. (dauerhaft im Plus)", "> 15 yrs (permanently ahead)")
                pdfRow(L("Standard Break-Even", "Standard Break-Even"), stdBe, color: .orange, bold: true)
                pdfRow(L("Sprinter Break-Even", "Sprinter Break-Even"), sprBe, color: .green, bold: true)
                pdfRow(L("Vermögens-Vorsprung nach 5 J.", "Wealth Advantage After 5 Years"), "Std: \(eur(result.switchDeltaYear5Std, showPlus: true))  ·  Spr: \(eur(result.switchDeltaYear5Spr, showPlus: true))")
                pdfRow(L("Vermögens-Vorsprung nach 10 J.", "Wealth Advantage After 10 Years"), "Std: \(eur(result.switchDeltaYear10Std, showPlus: true))  ·  Spr: \(eur(result.switchDeltaYear10Spr, showPlus: true))")
            }

            PDFSectionBox(title: L("Kumulierter Vermögens-Vorsprung (€) · Standard (Orange) vs. Sprinter (Grün)", "Cumulative Wealth Advantage (€) · Standard (Orange) vs. Sprinter (Green)")) {
                Chart {
                    ForEach(visiblePoints) { pt in
                        LineMark(x: .value("Year", pt.x), y: .value("Standard", pt.standardVal), series: .value("L", "Std"))
                            .foregroundStyle(Color.orange)
                            .lineStyle(StrokeStyle(lineWidth: 2.2))
                        LineMark(x: .value("Year", pt.x), y: .value("Sprinter", pt.sprinterVal), series: .value("L", "Spr"))
                            .foregroundStyle(Color.green)
                            .lineStyle(StrokeStyle(lineWidth: 2.2))
                    }
                    RuleMark(y: .value("Break-Even", 0))
                        .foregroundStyle(Color.red.opacity(0.75))
                        .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                    let faYr = result.faRefundMonthIndex / 12.0
                    if faYr <= maxPlotYear {
                        RuleMark(x: .value("~Dec 28 FA", faYr))
                            .foregroundStyle(Color.purple.opacity(0.8))
                            .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                            .annotation(position: .top, alignment: .center, spacing: 3) {
                                Text(L("ca. Dez 28 FA", "~Dec 28 FA"))
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundStyle(.purple)
                                    .fixedSize()
                            }
                    }
                }
                .chartXScale(domain: 0...maxPlotYear)
                .frame(height: 310)
            }
        }
    }
}

#endif

// MARK: - Native UIKit Share Sheet (iPadOS Popover-Safe)

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let popover = vc.popoverPresentationController {
            popover.permittedArrowDirections = []
            popover.sourceRect = CGRect(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY, width: 0, height: 0)
        }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}


#if PRO_ENABLED
// MARK: - Two-Tone Reality Bar Chart (Normal Year Baseline vs. Severance-Only Extra / § 34)

struct TwoToneLeverRealityBarChartCard: View {
    let bars: [LeverTaxSavingBar]
    var embeddedInDisclosure: Bool = false

    var body: some View {
        let inner = VStack(alignment: .leading, spacing: 8) {
            Text(L("Steuerersparnis: Normaljahr vs. Abfindungs-Extra", "Tax Savings: Normal Year vs. Severance Extra"))
                .font(.subheadline.weight(.semibold))

            Text(L("Vergleicht den tatsächlichen § 34-Effekt mit dem, was ohne Abfindung bei Ihrem regulären Jahresgehalt möglich wäre.",
                   "Compares actual § 34 savings against what would be possible in a normal salary year without severance."))
                .font(.caption2)
                .foregroundStyle(.secondary)

            HStack(spacing: 14) {
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.blue.opacity(0.38)).frame(width: 10, height: 8)
                    Text(L("Normaljahr", "Normal Year"))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.blue).frame(width: 10, height: 8)
                    Text(L("Abfindungs-Extra (§ 34)", "Severance Extra (§ 34)"))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .font(.caption2)

            Chart {
                ForEach(bars) { bar in
                    if bar.mutedBaselineBarEur > 0 {
                        BarMark(
                            x: .value("EUR", bar.mutedBaselineBarEur),
                            y: .value("Hebel", bar.lever.shortLabel),
                            height: .fixed(23)
                        )
                        .foregroundStyle(bar.lever.baseColor.opacity(0.38))
                    }
                    if bar.brightSeveranceExtraEur > 0 {
                        BarMark(
                            x: .value("EUR", bar.brightSeveranceExtraEur),
                            y: .value("Hebel", bar.lever.shortLabel),
                            height: .fixed(23)
                        )
                        .foregroundStyle(bar.lever.baseColor)
                    }
                    PointMark(
                        x: .value("Start", 0),
                        y: .value("Hebel", bar.lever.shortLabel)
                    )
                    .opacity(0)
                    .annotation(position: .trailing, alignment: .leading, spacing: 6) {
                        Text(bar.lever.shortLabel)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.7), radius: 2, x: 0, y: 1)
                            .fixedSize()
                    }
                }
            }
            .chartYAxis(.hidden)
            .frame(height: CGFloat(max(82, bars.count * 32)))
            .chartXAxis {
                AxisMarks(position: .bottom) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }

            Divider()

            ForEach(bars) { bar in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Circle().fill(bar.lever.baseColor).frame(width: 7, height: 7)
                        Text(bar.lever.shortLabel)
                            .font(.caption.weight(.semibold))
                        if bar.skontoEur > 0.5 {
                            Text("+\(eur(bar.skontoEur)) Skonto")
                                .font(.caption2)
                                .foregroundStyle(.mint)
                        }
                        Spacer()
                        Text("\(eur(bar.totalSeveranceYearSaved, showPlus: true)) (\(pct(bar.effectiveReturnPct)))")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                    HStack(spacing: 6) {
                        Text(L("Normaljahr: \(eur(bar.normalYearTaxSaved))", "Normal yr: \(eur(bar.normalYearTaxSaved))"))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text("·").font(.caption2).foregroundStyle(.secondary)
                        if bar.extraDeltaVsNormal >= -0.5 {
                            Text(L("Abfindungs-Extra: \(eur(bar.brightSeveranceExtraEur, showPlus: true))",
                                   "Severance extra: \(eur(bar.brightSeveranceExtraEur, showPlus: true))"))
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(bar.lever.baseColor)
                        } else {
                            Text(L("\(eur(bar.extraDeltaVsNormal)) vs. Normaljahr (1/5-Effekt)",
                                   "\(eur(bar.extraDeltaVsNormal)) vs. normal yr (1/5 effect)"))
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.leading, 13)
                }
            }
        }

        if embeddedInDisclosure {
            inner
        } else {
            inner
                .padding(10)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - Interactive bAV Exact Cap Calculator Sheet (§ 3 Nr. 63 S. 1 + S. 3 EStG)

struct BavCapCalculatorSheet: View {
    let regularCap2027: Double
    let perYear2027: Double
    let onOpenInfo: () -> Void
    let onApply: (_ serviceYears: Int, _ alreadyUsed2027: Double, _ applyToSlider: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var serviceYears: Int
    @State private var alreadyUsed2027: Double

    init(
        initialServiceYears: Int,
        initialAlreadyUsed2027: Double,
        regularCap2027: Double,
        perYear2027: Double,
        onOpenInfo: @escaping () -> Void,
        onApply: @escaping (_ serviceYears: Int, _ alreadyUsed2027: Double, _ applyToSlider: Bool) -> Void
    ) {
        self.regularCap2027 = regularCap2027
        self.perYear2027 = perYear2027
        self.onOpenInfo = onOpenInfo
        self.onApply = onApply
        self._serviceYears = State(initialValue: min(30, max(1, initialServiceYears)))
        self._alreadyUsed2027 = State(initialValue: min(regularCap2027, max(0, initialAlreadyUsed2027)))
    }

    private var countedYears: Int { min(10, max(0, serviceYears)) }
    private var vervielfaeltigungEur: Double { Double(countedYears) * perYear2027 }
    private var restRegular2027: Double { max(0, regularCap2027 - alreadyUsed2027) }
    private var exactMaxCap: Double { vervielfaeltigungEur + restRegular2027 }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $serviceYears, in: 1...30) {
                        HStack {
                            Text(L("Betriebszugehörigkeit", "Years of Service"))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(serviceYears) \(L("J.", "yrs"))")
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                    }

                    Text(L("Gesetzlich anrechenbar nach § 3 Nr. 63 S. 3 EStG: maximal 10 Dienstjahre (aktuell \(countedYears) J. berücksichtigt).",
                           "Statutorily countable under § 3 Nr. 63 S. 3 EStG: max 10 years of service (currently \(countedYears) yrs counted)."))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    CompactSliderRow(
                        title: L("Bereits genutzte bAV 2027", "Already Used bAV in 2027"),
                        subtitle: L("Laufende AG-/AN-Beiträge 2027 nach § 3 Nr. 63 S. 1 (max. \(eur(regularCap2027)))",
                                    "Ongoing 2027 employer/employee contributions under § 3 Nr. 63 S. 1 (max \(eur(regularCap2027)))"),
                        selectedInfoTopic: .constant(nil),
                        value: $alreadyUsed2027,
                        range: 0...regularCap2027,
                        step: 250
                    )
                } header: {
                    Text(L("Ihre bAV-Daten (§ 3 Nr. 63 EStG · BBG-RV 106.200 €)", "Your bAV Data (§ 3 Nr. 63 EStG · BBG-RV 106,200 €)"))
                        .font(.caption.weight(.semibold))
                }

                Section {
                    capRow(L("Vervielfältigungsregel (\(countedYears) J. × \(eur(perYear2027)))", "Multiplier Rule (\(countedYears) yrs × \(eur(perYear2027)))"), eur(vervielfaeltigungEur), valueColor: .blue)
                    capRow(L("Restrahmen 2027 (\(eur(regularCap2027)) − \(eur(alreadyUsed2027)))", "Remaining 2027 Cap (\(eur(regularCap2027)) − \(eur(alreadyUsed2027)))"), eur(restRegular2027))
                    Divider()
                    capRow(L("Exakter bAV-Höchstbetrag 2027", "Exact bAV Maximum Cap 2027"), eur(exactMaxCap), valueColor: .blue, bold: true)
                } header: {
                    Text(L("Berechnung Höchstbetrag (2027)", "Maximum Cap Breakdown (2027)")).font(.caption.weight(.semibold))
                }

                Section {
                    Button {
                        onApply(serviceYears, alreadyUsed2027, true)
                    } label: {
                        Label(L("Höchstbetrag (\(eur(exactMaxCap))) in bAV-Hebel übernehmen",
                                "Apply Cap (\(eur(exactMaxCap))) to bAV Lever"), systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(exactMaxCap <= 0)

                    Button {
                        onApply(serviceYears, alreadyUsed2027, false)
                    } label: {
                        Label(L("Nur Limit aktualisieren (Slider unverändert)",
                                "Update Cap Only (Keep Slider Value)"), systemImage: "slider.horizontal.3")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }

                    Button {
                        onOpenInfo()
                    } label: {
                        Label(L("Regeln zu § 3 Nr. 63 EStG lesen", "Read § 3 Nr. 63 EStG Rules"), systemImage: "questionmark.circle")
                            .font(.caption.weight(.medium))
                    }
                } footer: {
                    Text(L("Wichtig: bAV unterliegt im Ruhestand der nachgelagerten Besteuerung (§ 22 Nr. 5 EStG) sowie vollen GKV-/PV-Beiträgen oberhalb des Freibetrags.",
                           "Note: bAV is subject to deferred taxation in retirement (§ 22 Nr. 5 EStG) plus full statutory GKV/PV contributions above the allowance."))
                        .font(.caption2)
                }
            }
            .navigationTitle(L("bAV-Höchstbetrag Rechner", "bAV Cap Calculator"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Schließen", "Close")) { dismiss() }
                }
            }
        }
    }

    private func capRow(_ left: String, _ right: String, valueColor: Color = .primary, bold: Bool = false) -> some View {
        HStack {
            Text(left)
                .font(bold ? .caption.weight(.semibold) : .caption)
                .foregroundStyle(bold ? .primary : .secondary)
            Spacer()
            Text(right)
                .font(bold ? .subheadline.bold() : .caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(valueColor)
        }
    }
}

#endif

// MARK: - First-Launch Legal Disclaimer Modal (No Tax Advice, No Severance Recommendation, No Liability)

struct FirstLaunchDisclaimerModal: View {
    @Binding var accepted: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "scale.3d")
                            .font(.largeTitle)
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L("AbfindungsPilot 2027", "SeverancePilot 2027"))
                                .font(.title3.bold())
                            Text(L("Wichtiger rechtlicher Hinweis (§ 2 StBerG)", "Important Legal Notice (§ 2 StBerG)"))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider()

                    disclaimerPoint(
                        icon: "chart.bar.doc.horizontal",
                        title: L("Nur unverbindliche Schätzung", "Non-Binding Estimate Only"),
                        text: L("Alle Berechnungen sind rein mathematische Schätzungen und Modellrechnungen auf Basis der voraussichtlichen deutschen Steuer- und Sozialversicherungsgrößen für 2027.",
                                "All figures are purely mathematical estimates and simulations based on projected 2027 German tax and social security parameters.")
                    )

                    disclaimerPoint(
                        icon: "exclamationmark.shield",
                        title: L("Keine Steuer-, Rechts- oder Abfindungsberatung", "No Tax, Legal, or Severance Advice"),
                        text: L("Diese App stellt ausdrücklich keine Steuerberatung (§ 2 StBerG), keine Rechtsberatung und keine Empfehlung dar, ein Abfindungsangebot anzunehmen, abzulehnen oder bestimmte Kapitalmaßnahmen durchzuführen.",
                                "This app explicitly does not constitute tax advice (§ 2 StBerG), legal advice, or any recommendation to accept or reject a severance offer or execute any financial measure.")
                    )

                    disclaimerPoint(
                        icon: "hand.raised",
                        title: L("Haftungsausschluss", "No Legal Liability"),
                        text: L("Für die Richtigkeit, Vollständigkeit oder Aktualität der Ergebnisse sowie für individuelle Entscheidungen auf Basis dieser App wird keinerlei rechtliche Haftung übernommen. Konsultieren Sie vor Unterschrift stets einen Steuerberater oder Fachanwalt für Arbeitsrecht.",
                                "No legal liability or warranty is assumed for the accuracy, completeness, or timeliness of results, nor for any personal decisions made based on this app. Always consult a certified tax advisor (Steuerberater) or employment lawyer before signing.")
                    )

                    Button {
                        accepted = true
                    } label: {
                        Text(L("Verstanden & akzeptiert", "Understood & Accepted"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 8)
                }
                .padding(22)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large, .medium])
    }

    private func disclaimerPoint(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.blue)
                .frame(width: 22)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}


#if PRO_ENABLED
// MARK: - GKV Extra-Yield Add-On Modal (Runway · § 240 SGB V, § 10 SGB V, § 32b EStG, § 2 StBerG)

struct GkvExtraYieldAddonSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var rentalMonthly: Double
    @State private var capitalYieldMonthly: Double
    @State private var otherIncomeMonthly: Double
    @State private var privateSalesMonthly: Double

    let calculateMetrics: (Double, Double, Double) -> (countableMonthly: Double, baseContributionMonthly: Double, totalWithYieldMonthly: Double, addonMonthlyEur: Double, cappedAtBbg: Bool)
    let onApply: (Double, Double, Double, Double) -> Void

    init(
        initialRental: Double,
        initialCapitalYield: Double,
        initialOtherIncome: Double,
        initialPrivateSales: Double,
        calculateMetrics: @escaping (Double, Double, Double) -> (countableMonthly: Double, baseContributionMonthly: Double, totalWithYieldMonthly: Double, addonMonthlyEur: Double, cappedAtBbg: Bool),
        onApply: @escaping (Double, Double, Double, Double) -> Void
    ) {
        self._rentalMonthly = State(initialValue: max(0, initialRental))
        self._capitalYieldMonthly = State(initialValue: max(0, initialCapitalYield))
        self._otherIncomeMonthly = State(initialValue: max(0, initialOtherIncome))
        self._privateSalesMonthly = State(initialValue: max(0, initialPrivateSales))
        self.calculateMetrics = calculateMetrics
        self.onApply = onApply
    }

    private var metrics: (countableMonthly: Double, baseContributionMonthly: Double, totalWithYieldMonthly: Double, addonMonthlyEur: Double, cappedAtBbg: Bool) {
        calculateMetrics(rentalMonthly, capitalYieldMonthly, otherIncomeMonthly)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    CompactSliderRow(
                        title: L("Miet- / Pachterträge (monatlich)", "Rental Yield (Monthly)"),
                        subtitle: L("Laufende Überschüsse aus Vermietung & Verpachtung", "Ongoing net rental / lease income"),
                        selectedInfoTopic: .constant(nil),
                        value: $rentalMonthly,
                        range: 0...6_000,
                        step: 100
                    )

                    CompactSliderRow(
                        title: L("Dividenden / Zinsen (monatlich)", "Dividends / Interest (Monthly)"),
                        subtitle: L("Ohne Abzug des Sparer-Pauschbetrags in der GKV", "Without applying the tax Sparer-Pauschbetrag in GKV"),
                        selectedInfoTopic: .constant(nil),
                        value: $capitalYieldMonthly,
                        range: 0...6_000,
                        step: 100
                    )

                    CompactSliderRow(
                        title: L("Sonstige laufende Einkünfte / Mo.", "Other Countable Income / Mo."),
                        subtitle: L("Z. B. laufende Nebeneinkünfte nach ALG 1", "E.g. other ongoing countable receipts after ALG 1"),
                        selectedInfoTopic: .constant(nil),
                        value: $otherIncomeMonthly,
                        range: 0...6_000,
                        step: 100
                    )

                    CompactSliderRow(
                        title: L("Cash-Entnahmen / private ETF-Verkäufe", "Cash Drawdown / Private ETF Sales"),
                        subtitle: L("Nur zur Orientierung — private Kursgewinne/Bar-Cash erhöhen den Mindestbeitrag i. d. R. nicht",
                                    "For reference only — private capital gains / cash usually stay at minimum base"),
                        selectedInfoTopic: .constant(nil),
                        value: $privateSalesMonthly,
                        range: 0...8_000,
                        step: 250
                    )
                } header: {
                    Text(L("Zusätzliche Einkünfte nach ALG 1", "Extra Post-ALG-1 Income")).font(.caption.weight(.semibold))
                }

                Section {
                    row(L("Anrechenbare Zusatz-Erträge / Mo.", "Countable Extra Yield / Mo."), eur(metrics.countableMonthly))
                    row(L("Bisherige GKV/PV-Basis / Mo.", "Current GKV/PV Base / Mo."), eur(metrics.baseContributionMonthly))
                    row(L("Geschätzter Zusatz-Beitrag / Mo.", "Estimated Extra GKV Add-On / Mo."), eur(metrics.addonMonthlyEur, showPlus: true), color: .orange, bold: true)
                    row(L("Gesamt GKV/PV nach ALG 1 / Mo.", "Total Post-ALG-1 GKV/PV / Mo."), eur(metrics.totalWithYieldMonthly), color: .blue, bold: true)
                    if metrics.cappedAtBbg {
                        Text(L("Hinweis: GKV/PV-Beiträge sind auf die BBG KV/PV (6.375 €/Mo) gedeckelt.", "Note: GKV/PV contributions are capped at the KV/PV BBG (6,375 €/mo)."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text(L("Auswirkung auf GKV/PV (2027)", "GKV/PV Impact (2027)")).font(.caption.weight(.semibold))
                }

                Section {
                    Button {
                        onApply(rentalMonthly, capitalYieldMonthly, otherIncomeMonthly, privateSalesMonthly)
                    } label: {
                        Label(L("In Reichweite (Individuell) übernehmen", "Apply to Runway (Custom)"), systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                }

                Section {
                    Text(L(
                        "Hinweis (§ 240 SGB V, § 10 SGB V, § 32b EStG, § 2 StBerG): Dieses Add-on ist nur relevant, wenn nach ALG 1 freiwillige GKV mit anrechenbaren laufenden Erträgen (z. B. Miete, Zinsen/Dividenden ohne Sparer-Pauschbetrag) besteht, während reiner Kapitalverzehr oder private Wertpapierverkäufe typischerweise beim Mindestbeitrag bleiben (§ 10 SGB V prüft die Familienversicherung). Unverbindliche Schätzung — keine Steuer-, Rechts- oder Anlageberatung und keine rechtliche Haftung.",
                        "Note (§ 240 SGB V, § 10 SGB V, § 32b EStG, § 2 StBerG): Only needed if voluntary GKV after ALG 1 involves countable ongoing yield (e.g. rent, interest/dividenden without Sparer-Pauschbetrag), whereas cash drawdown or private stock/ETF sales typically remain at minimum base (§ 10 SGB V governs family coverage). Non-binding estimate — no tax, legal, or financial advice and no legal liability."
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                } header: {
                    Text(L("Rechtlicher Hinweis (SGB V · EStG · StBerG)", "Statutory Note (SGB V · EStG · StBerG)")).font(.caption.weight(.semibold))
                }
            }
            .navigationTitle(L("GKV Zusatz-Erträge", "GKV Extra-Yield Add-On"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Schließen", "Close")) { dismiss() }
                }
            }
        }
    }

    private func row(_ left: String, _ right: String, color: Color = .primary, bold: Bool = false) -> some View {
        HStack {
            Text(left)
                .font(bold ? .caption.weight(.semibold) : .caption)
                .foregroundStyle(bold ? .primary : .secondary)
            Spacer()
            Text(right)
                .font(bold ? .subheadline.bold() : .caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }
}

#endif

// MARK: - Local Scenario Save & Side-by-Side Compare Sheet

struct ScenarioSaveAndCompareSheet: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.dismiss) private var dismiss
    @State private var scenarioName: String = ""
    @State private var compareIdA: UUID?
    @State private var compareIdB: UUID?

    private var scenarioA: SavedScenario? {
        engine.savedScenarios.first { $0.id == compareIdA } ?? engine.savedScenarios.first
    }

    private var scenarioB: SavedScenario? {
        if let idB = compareIdB {
            return engine.savedScenarios.first { $0.id == idB }
        }
        return engine.savedScenarios.dropFirst().first
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 8) {
                        TextField(L("z. B. Angebot A oder Verhandlung B", "e.g. Offer A or Negotiation B"), text: $scenarioName)
                        Button {
                            engine.saveCurrentScenario(name: scenarioName)
                            scenarioName = ""
                            if compareIdA == nil {
                                compareIdA = engine.savedScenarios.first?.id
                            } else if compareIdB == nil && engine.savedScenarios.count > 1 {
                                compareIdB = engine.savedScenarios.first?.id
                            }
                        } label: {
                            Label(L("Speichern", "Save"), systemImage: "bookmark.fill")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                } header: {
                    Text(L("Aktuelles Szenario lokal sichern", "Save Current Scenario Locally")).font(.caption.weight(.semibold))
                }

                if engine.savedScenarios.count >= 2 {
                    Section {
                        Picker(L("Szenario A", "Scenario A"), selection: Binding(
                            get: { scenarioA?.id },
                            set: { compareIdA = $0 }
                        )) {
                            ForEach(engine.savedScenarios) { sc in
                                Text(sc.name).tag(Optional(sc.id))
                            }
                        }

                        Picker(L("Szenario B", "Scenario B"), selection: Binding(
                            get: { scenarioB?.id },
                            set: { compareIdB = $0 }
                        )) {
                            ForEach(engine.savedScenarios) { sc in
                                Text(sc.name).tag(Optional(sc.id))
                            }
                        }

                        if let a = scenarioA, let b = scenarioB {
                            compareRow(L("Netto-Auszahlung", "Net Payout"), aVal: eur(a.barNettoAbfindung), bVal: eur(b.barNettoAbfindung), delta: b.barNettoAbfindung - a.barNettoAbfindung)
                            compareRow(L("Sofort-Netto 2027", "2027 Immediate Net"), aVal: eur(a.sofortNetto2027), bVal: eur(b.sofortNetto2027), delta: b.sofortNetto2027 - a.sofortNetto2027)
                            compareRow(L("FA ca. Dez. 2028", "~Dec 2028 FA"), aVal: eur(a.finanzamtRefundOct2028, showPlus: true), bVal: eur(b.finanzamtRefundOct2028, showPlus: true), delta: b.finanzamtRefundOct2028 - a.finanzamtRefundOct2028)
                            if AppConfig.enableProModules {
                                compareRow(L("Reichweite Sprinter", "Sprinter Runway"), aVal: "\(Int(a.sprinterRunwayMonths)) \(L("Mon.", "mo."))", bVal: "\(Int(b.sprinterRunwayMonths)) \(L("Mon.", "mo."))", delta: b.sprinterRunwayMonths - a.sprinterRunwayMonths, isMonths: true)
                            }
                        }
                    } header: {
                        Text(L("Direktvergleich (A vs. B)", "Side-by-Side Comparison (A vs. B)")).font(.caption.weight(.semibold))
                    }
                }

                Section {
                    if engine.savedScenarios.isEmpty {
                        Text(L("Noch keine lokal gespeicherten Szenarien.", "No locally saved scenarios yet."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(engine.savedScenarios) { sc in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(sc.name)
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(eur(sc.barNettoAbfindung))
                                        .font(.subheadline.bold().monospacedDigit())
                                        .foregroundStyle(.blue)
                                }
                                HStack(spacing: 8) {
                                    Text("\(L("Sofort", "2027")): \(eur(sc.sofortNetto2027))")
                                    Text("·")
                                    Text("FA: \(eur(sc.finanzamtRefundOct2028, showPlus: true))")
                                    if AppConfig.enableProModules {
                                        Text("·")
                                        Text("Spr: \(Int(sc.sprinterRunwayMonths))m")
                                    }
                                }
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)

                                HStack(spacing: 12) {
                                    Button(L("In App laden", "Load into App")) {
                                        engine.applyScenario(sc)
                                        dismiss()
                                    }
                                    .font(.caption.weight(.semibold))

                                    Spacer()

                                    Button(role: .destructive) {
                                        engine.deleteScenario(id: sc.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                    }
                                }
                                .padding(.top, 2)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                } header: {
                    Text(L("Gespeicherte Szenarien", "Saved Scenarios")).font(.caption.weight(.semibold))
                }
            }
            .navigationTitle(L("Szenarien & Vergleich", "Scenarios & Compare"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
    }

    private func compareRow(_ title: String, aVal: String, bVal: String, delta: Double, isMonths: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.caption.weight(.medium))
                Spacer()
                let deltaText = isMonths
                    ? "\(delta >= 0 ? "+" : "")\(Int(delta.rounded())) \(L("Mon.", "mo."))"
                    : eur(delta, showPlus: true)
                Text("Δ \(deltaText)")
                    .font(.caption2.bold().monospacedDigit())
                    .foregroundStyle(delta >= 0 ? .green : .orange)
            }
            HStack {
                Text("A: \(aVal)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                Spacer()
                Text("B: \(bVal)").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 1)
    }
}

// MARK: - Negotiation Check Sheet (+10k to +100k € Severance Bar Chart)

struct NegotiationCheckSheet: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTierLabel: String?

    private var points: [MarginalSeverancePoint] {
        engine.computeMarginalSeverancePoints()
    }

    private var activePoint: MarginalSeverancePoint? {
        guard let selectedTierLabel else { return nil }
        return points.first { $0.label == selectedTierLabel }
    }

    private func tierColor(ratePct: Double) -> Color {
        if ratePct <= 45.0 { return .green }
        if ratePct < 52.0 { return .blue }
        return .orange
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Base Context Header
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(L("Aktuelle Ausgangsbasis", "Current Baseline"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(engine.input.turboEnabled ? "Sprinter" : "Standard")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background((engine.input.turboEnabled ? Color.green : Color.orange).opacity(0.15), in: Capsule())
                                .foregroundStyle(engine.input.turboEnabled ? .green : .orange)
                        }
                        HStack {
                            Text(L("Effektive Abfindung Brutto", "Effective Severance Gross"))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text(eur(engine.result.effectiveAbfindung))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                        HStack {
                            Text(L("Aktuelle Netto-Auszahlung (2028)", "Current Net Payout (2028)"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(eur(engine.result.barNettoAbfindung))
                                .font(.caption.bold())
                                .monospacedDigit()
                                .foregroundStyle(.blue)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    // Bar Chart Card
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("Netto-Zuwachs bei Nachverhandlung (€)", "Net Gain From Counter-Offer (€)"))
                            .font(.subheadline.weight(.semibold))

                        Text(L("Zeigt, wie viel Netto von +10k bis +100k € zusätzlicher Brutto-Abfindung nach § 34 EStG (inkl. Soli & KiSt) bei Ihnen ankommt.",
                               "Shows how much net cash remains from +10k to +100k € extra gross severance under § 34 EStG (incl. Soli & church tax)."))
                            .font(.caption2)
                            .foregroundStyle(.secondary)

                        if let pt = activePoint {
                            HStack(spacing: 6) {
                                Circle().fill(tierColor(ratePct: pt.marginalTaxRatePct)).frame(width: 7, height: 7)
                                Text("Brutto +\(eur(pt.extraGross))")
                                    .font(.caption2.bold())
                                Spacer()
                                Text("Netto \(eur(pt.netGain, showPlus: true))")
                                    .font(.caption2.bold())
                                    .foregroundStyle(tierColor(ratePct: pt.marginalTaxRatePct))
                                Text("(\(L("Grenzsteuer", "Marginal")) \(pct(pt.marginalTaxRatePct)))")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .monospacedDigit()
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.secondary.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        Chart(points) { pt in
                            BarMark(
                                x: .value("Tier", pt.label),
                                y: .value("Netto", pt.netGain)
                            )
                            .foregroundStyle(tierColor(ratePct: pt.marginalTaxRatePct))
                            .opacity(selectedTierLabel == nil || selectedTierLabel == pt.label ? 1.0 : 0.40)
                            .cornerRadius(5)
                            .annotation(position: .top, spacing: 3) {
                                Text(compactK(pt.netGain, showPlus: true))
                                    .font(.system(size: 10, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(tierColor(ratePct: pt.marginalTaxRatePct))
                                    .fixedSize()
                            }
                        }
                        .chartXSelection(value: $selectedTierLabel)
                        .padding(.top, 10)
                        .frame(height: 195)

                        HStack(spacing: 12) {
                            HStack(spacing: 4) { Circle().fill(Color.green).frame(width: 7, height: 7); Text("≤ 45 %") }
                            HStack(spacing: 4) { Circle().fill(Color.blue).frame(width: 7, height: 7); Text("45–52 %") }
                            HStack(spacing: 4) { Circle().fill(Color.orange).frame(width: 7, height: 7); Text("> 52 % (1/5-Zone)") }
                            Spacer()
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    // Detailed Table Card
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L("BRUTTO-PLUS", "EXTRA GROSS"))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(L("NETTO-PLUS", "NET GAIN"))
                                .frame(width: 92, alignment: .trailing)
                            Text(L("STEUER", "TAX"))
                                .frame(width: 82, alignment: .trailing)
                            Text("Ø %")
                                .frame(width: 52, alignment: .trailing)
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)

                        Divider()

                        ForEach(points) { pt in
                            let c = tierColor(ratePct: pt.marginalTaxRatePct)
                            HStack {
                                Text("+\(eur(pt.extraGross))")
                                    .font(.footnote.weight(.semibold))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(eur(pt.netGain, showPlus: true))
                                    .font(.footnote.bold())
                                    .foregroundStyle(c)
                                    .frame(width: 92, alignment: .trailing)
                                Text(eur(-pt.extraTax))
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                                    .frame(width: 82, alignment: .trailing)
                                Text(pct(pt.marginalTaxRatePct))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(c)
                                    .frame(width: 52, alignment: .trailing)
                            }
                            .monospacedDigit()
                            .padding(.vertical, 2)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text(L("Hinweis (§ 34 EStG): Solange die Fünftelregelung greift, wirkt jeder zusätzliche Euro im Tarif fünffach — die Grenzsteuer auf eine Aufstockung kann daher zeitweise über dem Spitzensteuersatz liegen, bevor sie darüber wieder auf ~42 % / 45 % sinkt.",
                           "Note (§ 34 EStG): While the one-fifth rule is active, each extra euro carries 5× the marginal tariff jump — so marginal tax on a top-up can temporarily exceed 45% before dropping back toward ~42% / 45% above the progression zone."))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                }
                .padding(12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(L("Verhandlungs-Check", "Negotiation Check"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
    }
}

// MARK: - Optional Face ID / Touch ID App Lock Overlay

struct BiometricLockOverlay: View {
    @Binding var isUnlocked: Bool
    @State private var authError: String?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "faceid")
                .font(.system(size: 48))
                .foregroundStyle(.blue)

            Text(L("AbfindungsPilot gesperrt", "SeverancePilot Locked"))
                .font(.title3.bold())

            Text(L("Authentifizierung erforderlich, um Gehalts- und Abfindungsdaten anzuzeigen.",
                   "Authentication required to view salary and severance data."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            if let authError {
                Text(authError)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }

            Button {
                authenticate()
            } label: {
                Label(L("Mit Face ID / Touch ID entsperren", "Unlock with Face ID / Touch ID"), systemImage: "lock.open.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .onAppear {
            authenticate()
        }
    }

    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        let reason = L("Freischalten der Abfindungs-Berechnung", "Unlock severance calculation")
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, err in
                DispatchQueue.main.async {
                    if success {
                        isUnlocked = true
                        authError = nil
                    } else {
                        authError = err?.localizedDescription ?? L("Authentifizierung fehlgeschlagen", "Authentication failed")
                    }
                }
            }
        } else {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, err in
                DispatchQueue.main.async {
                    if success {
                        isUnlocked = true
                        authError = nil
                    } else {
                        authError = err?.localizedDescription ?? L("Biometrie nicht verfügbar", "Biometrics unavailable")
                    }
                }
            }
        }
    }
}

// MARK: - Guideline 2.1 Safe Full-Color Bilingual Guide Tabs (Free v1.0)

enum ProGuideKind {
    case tax, runway, jobSwitch
}

struct ProGuideTabView: View {
    let kind: ProGuideKind
    @Binding var selectedInfoTopic: StatutoryTopic?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                switch kind {
                case .tax:
                    guideHeader(
                        icon: "percent",
                        color: .blue,
                        title: L("5-Hebel Steuer-Guide (2027)", "5-Lever Tax Guide (2027)"),
                        subtitle: L("Wie Sie die Fünftelregelung (§ 34 EStG) gezielt verstärken", "How to amplify the One-Fifth Rule (§ 34 EStG)")
                    )
                    guideCard(
                        title: L("1. bAV (§ 3 Nr. 63 EStG)", "1. Company Pension bAV (§ 3 Nr. 63)"),
                        body: L("Bis zu 50.976 € (2027) steuerfrei aus der Abfindung umwandeln. Spart sofort 2027er Lohnsteuer.",
                                "Convert up to 50,976 € (2027) tax-free from severance. Saves 2027 payroll tax immediately."),
                        topic: .bav63
                    )
                    guideCard(
                        title: L("2. Rürup / Basisrente (§ 10 Abs. 3 EStG)", "2. Rürup Pension (§ 10 Abs. 3 EStG)"),
                        body: L("Bis zu 32.308 € (Einzel) / 64.616 € (Splitting) abzgl. RV. Im Sweet-Spot sind >100 % Erstattung möglich — Kapital dauerhaft gebunden.",
                                "Up to 32,308 € (Single) / 64,616 € (Splitting) minus statutory RV. In the sweet-spot >100% refund is possible — capital locked until retirement."),
                        topic: .ruerup10
                    )
                    guideCard(
                        title: L("3. DRV V0210 (§ 187a SGB VI)", "3. DRV V0210 Buyback (§ 187a SGB VI)"),
                        body: L("Bei Arbeitgeber-Direktzahlung sind 50 % steuerfrei (§ 3 Nr. 28 EStG), ohne das Rürup-Limit zu kürzen.",
                                "Direct employer payment is 50% tax-free (§ 3 Nr. 28 EStG) without reducing your Rürup cap."),
                        topic: .drvV0210
                    )
                    guideCard(
                        title: L("4. PV-IAB (§ 7g EStG)", "4. Commercial Solar PV-IAB (§ 7g EStG)"),
                        body: L("50 % Investitionsabzugsbetrag (max. 200.000 € bei 400.000 € Kaufpreis) mit 3-Jahres-Investitionsfrist.",
                                "50% investment deduction (max 200,000 € on 400,000 € purchase) with a 3-year investment window."),
                        topic: .pvIab7g
                    )
                    guideCard(
                        title: L("5. KV/PV-Vorauszahlung (§ 10 Abs. 1 Nr. 3 S. 5)", "5. Health/Care Prepayment (§ 10 EStG)"),
                        body: L("Als Selbstzahler (Freiwillig GKV: 96 % absetzbar; PKV: 80 % + Skonto) bis 3 Jahre vor dem 22.12.2027 vorauszahlen. Nicht möglich bei Pflicht-GKV.",
                                "Self-payers (Voluntary GKV: 96% deductible; PKV: 80% + discount) can prepay up to 3 years before Dec 22, 2027. Not available for mandatory GKV."),
                        topic: .kvPrepayment10
                    )

                case .runway:
                    guideHeader(
                        icon: "hourglass",
                        color: .teal,
                        title: L("Reichweiten- & Cash-Burn-Guide", "Runway & Cash-Burn Guide"),
                        subtitle: L("Wie lange trägt Ihre Abfindung über Frist, ALG 1 & Privatier-Phase?", "How long does your severance last across notice, ALG 1 & privateer phase?")
                    )
                    guideCard(
                        title: L("Phase 1 · Gehalt & Ruhenszeit (§ 158 SGB III)", "Phase 1 · Salary & Waiting Period (§ 158 SGB III)"),
                        body: L("Pflicht-GKV bietet 1 Monat beitragsfreien Übergang (§ 19 Abs. 2 SGB V); Freiwillig GKV/PKV zahlen ab Monat 1.",
                                "Mandatory GKV grants 1 free transition month (§ 19 Abs. 2 SGB V); Voluntary GKV/PKV pay from month 1."),
                        topic: .alg1Rules
                    )
                    guideCard(
                        title: L("Phase 2 · ALG 1 & Dez.-2028-Erstattung", "Phase 2 · ALG 1 & ~Dec 2028 Refund Peak"),
                        body: L("ALG 1 deckt 60 % / 67 % des pauschalierten Nettos. Im ca. Dez. 2028 fließt die Fünftel-Erstattung direkt aufs Konto.",
                                "ALG 1 covers 60%/67% of standardized net. In ~Dec 2028, the one-fifth rule refund boosts your bank cash."),
                        topic: .reichweiteOverview
                    )
                    guideCard(
                        title: L("Phase 3 · Privatier, GKV & Real-Rendite", "Phase 3 · Privateer, GKV & Real Return"),
                        body: L("Nach ALG 1 greift die freiwillige GKV (~280 €/Mo Mindestbeitrag, falls keine Familienversicherung) plus Real-Rendite p.a. nach Steuern.",
                                "After ALG 1, voluntary GKV applies (~280 €/mo minimum if no family insurance) plus after-tax real return p.a."),
                        topic: .realReturnInflation
                    )

                case .jobSwitch:
                    guideHeader(
                        icon: "arrow.left.arrow.right",
                        color: .indigo,
                        title: L("Gehalts-Switch & Break-Even Guide", "Job-Switch & Break-Even Guide"),
                        subtitle: L("Ab welchem Jahr holt der alte Job Ihre Abfindung wieder auf?", "When does staying in your old job catch up to your severance?")
                    )
                    guideCard(
                        title: L("15-Jahres-Vermögensvergleich", "15-Year Wealth Comparison"),
                        body: L("Vergleicht das kumulierte Netto im alten Job gegen Abfindung + Pause + neuen Job bei symmetrischem Gehaltswachstum p.a.",
                                "Compares cumulative net wealth in your old job against severance + pause + new job with symmetric annual salary growth."),
                        topic: .jobSwitchOverview
                    )
                    guideCard(
                        title: L("§ 32b Progressionsvorbehalt & Startmonat", "§ 32b Progression & Start Timing"),
                        body: L("Ein späterer Jobstart in 2027 oder ab Jan. 2028 senkt das 2027er Basis-zvE und erhöht die Fünftel-Erstattung.",
                                "Starting a new job later in 2027 or in Jan 2028 lowers your 2027 base taxable income and boosts your one-fifth refund."),
                        topic: .law2027
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func guideHeader(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2.bold())
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func guideCard(title: String, body: String, topic: StatutoryTopic) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    selectedInfoTopic = topic
                } label: {
                    Label(L("Details", "Details"), systemImage: "questionmark.circle")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
            Text(body)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}


// MARK: - Bar-Liquidity End 2028 Warning Detail Sheet

struct BarLiquidity2028WarningSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Text("⚠️")
                            .font(.title)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L("2027 Cash-Bilanz", "2027 Cash Result"))
                                .font(.headline)
                            Text(L("Ohne monatliche Lebenshaltungskosten", "Excludes Ongoing Monthly Living Expenses"))
                                .font(.subheadline)
                                .foregroundStyle(.red)
                        }
                    }

                    Divider()

                    Text(AppConfig.enableProModules
                         ? L(
                            "Dieser Wert zeigt die verfügbare Liquidität inklusive der erwarteten Finanzamt-Erstattung (ca. Dezember 2028 — Schätzwert, je nach Abgabe und Bearbeitungszeit des Finanzamts auch früher in 2028 oder erst in 2029 möglich), zieht aber laufende monatliche Lebenshaltungskosten (aus dem Reichweite-Tab) nicht ab.",
                            "This figure shows available liquidity including the expected tax refund (~December 2028 — estimate only; depending on filing date and tax office processing times, it may arrive earlier in 2028 or slip into 2029), but does not deduct ongoing monthly living expenses (configured in the Runway tab)."
                         )
                         : L(
                            "Dieser Wert zeigt die rechnerische 2027 Cash-Bilanz inklusive der erwarteten Finanzamt-Erstattung (ca. Dezember 2028 — Schätzwert, je nach Abgabe und Bearbeitungszeit des Finanzamts auch früher in 2028 oder erst in 2029 möglich), zieht aber laufende monatliche Lebenshaltungskosten nicht ab.",
                            "This figure shows the mathematical 2027 cash balance including the expected tax refund (~December 2028 — estimate only; depending on filing date and tax office processing times, it may arrive earlier in 2028 or slip into 2029), without deducting ongoing monthly living expenses."
                         ))
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)

                    if AppConfig.enableProModules {
                        Text(L(
                            "Für Ihr tatsächliches Cash-in-Hand im Zeitverlauf inklusive Lebenshaltungskosten, ALG 1, GKV und Real-Rendite wechseln Sie bitte in den Tab „Reichweite“ und nutzen Sie den interaktiven Verlaufsgrafen mit dem Ticker (Antippen/Ziehen).",
                            "To see your actual cash in hand over time including living costs, ALG 1, health insurance, and real return, open the Runway tab and scrub the interactive trajectory chart with the ticker."
                        ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(L(
                            "Hinweis (§ 2 StBerG): Rein mathematische Modellrechnung ohne Berücksichtigung individueller monatlicher Fixkosten, Miete oder privater Ausgaben.",
                            "Note (§ 2 StBerG): Purely mathematical simulation excluding personal monthly living expenses, rent, or fixed costs."
                        ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(20)
            }
            .navigationTitle(L("Hinweis zur Liquidität", "Liquidity Note"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}


#if PRO_ENABLED
// MARK: - Cash Balance Trajectory Info Sheet (Runway)

struct CashTrajectoryInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.blue.gradient, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L("Konto-Liquiditätsverlauf (€)", "Cash Balance Trajectory (€)"))
                                .font(.headline)
                            Text(L("Warum die Kurve in 2027 gleichmäßig verläuft", "Why the 2027 curve slopes smoothly"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        infoBullet(
                            color: .blue,
                            text: L(
                                "Rürup-Beiträge und KV/PV-Vorauszahlungen sind vollständig berücksichtigt, werden aber bereits zu Beginn (Monat 0 · Auszahlungstag) vom Startkapital abgezogen — nicht erst im Dezember 2027. Deshalb verläuft die Kurve in 2027 gleichmäßig ohne Stufenabfall zum Jahresende.",
                                "Rürup contributions and KV/PV prepayments are fully included, but deducted upfront at Month 0 (payout day) from your starting cash rather than in December 2027. That is why the 2027 trajectory slopes smoothly without a year-end step-down."
                            )
                        )
                        infoBullet(
                            color: .mint,
                            text: L(
                                "Keine Doppelzählung bei KV/PV: Vorausbezahlte KV/PV-Monate (Steuer-Hebel #5) werden während der Reichweite automatisch mit 0 € angesetzt.",
                                "No double-counting on KV/PV: Prepaid health/care insurance months (Tax Lever #5) are automatically counted at 0 € during the runway."
                            )
                        )
                        infoBullet(
                            color: .purple,
                            text: L(
                                "ca. Dez. 28 FA-Sprung (Schätzwert): Die erwartete Finanzamt-Erstattung aus § 34 (Fünftelregelung) und Steuer-Hebeln wird an der gestrichelten lila Linie (ca. Dez 28 FA) eingebucht. Der genaue Zeitpunkt hängt vom Finanzamt ab und kann früher in 2028 oder erst in 2029 liegen.",
                                "~Dec 28 FA Jump (Estimate): The expected tax refund from § 34 (One-Fifth Rule) and tax levers is added at the dashed purple marker (~Dec 28 FA). Actual timing depends on your tax office and may arrive earlier in 2028 or slip into 2029."
                            )
                        )
                    }
                }
                .padding(20)
            }
            .navigationTitle(L("Hinweis zum Verlauf", "Trajectory Note"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func infoBullet(color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .padding(.top, 6)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
#endif

