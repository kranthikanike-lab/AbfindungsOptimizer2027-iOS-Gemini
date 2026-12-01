import SwiftUI
import Charts
import UIKit

// MARK: - App Entry Point

@main
struct AbfindungsOptimizerApp: App {
    @StateObject private var engine = TaxEngineHost()

    var body: some Scene {
        WindowGroup {
            MainTabContainerView()
                .environmentObject(engine)
        }
    }
}

// MARK: - Formatting, Haptics & Adaptive Severance Curve

private func eur(_ value: Double, showPlus: Bool = false) -> String {
    let nf = NumberFormatter()
    nf.numberStyle = .decimal
    nf.locale = Locale(identifier: "en_US")
    nf.maximumFractionDigits = 0
    let absStr = nf.string(from: NSNumber(value: abs(value).rounded())) ?? "0"
    if value < -0.5 { return "-\(absStr) €" }
    if showPlus && value > 0.5 { return "+\(absStr) €" }
    return "\(absStr) €"
}

private func pct(_ value: Double) -> String {
    String(format: "%.1f%%", value)
}

private func dec1(_ value: Double) -> String {
    String(format: "%.1f", value)
}

private func dec2(_ value: Double) -> String {
    String(format: "%.2f", value)
}

private func triggerLightHaptic() {
    let gen = UIImpactFeedbackGenerator(style: .light)
    gen.impactOccurred()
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
}

enum IPadDetailPane: String, CaseIterable, Identifiable {
    case ergebnis = "Results"
    case reichweite = "Runway"
    case jobSwitch = "Job-Switch"
    var id: String { rawValue }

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

    var displayName: String { rawValue }
}

enum PostAlg1GkvMode: String, CaseIterable, Identifiable, Codable {
    case mindestbeitrag = "Minimum (~280 €/mo)"
    case familienversicherung = "Family (0 €/mo)"
    case individuell = "Custom"
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mindestbeitrag: return "Min ~280 €"
        case .familienversicherung: return "Family 0 €"
        case .individuell: return "Custom"
        }
    }
}

enum SolverMode: String, CaseIterable, Identifiable, Codable {
    case manual = "Manual"
    case liquidity = "Liquidity"
    case optimal = "Optimal Net"
    case retirement = "Retirement"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .manual: return "slider.horizontal.3"
        case .liquidity: return "banknote.fill"
        case .optimal: return "sparkles"
        case .retirement: return "shield.lefthalf.filled"
        }
    }

    var tint: Color {
        switch self {
        case .manual: return .blue
        case .liquidity: return .green
        case .optimal: return .purple
        case .retirement: return .teal
        }
    }

    var shortHint: String {
        switch self {
        case .manual:
            return "Full manual control over all 5 tax levers."
        case .liquidity:
            return "Rürup up to Cash-Plus Sweet-Spot; bAV, DRV & PV-IAB stay at 0 €."
        case .optimal:
            return "Maximizes bAV & Rürup + PV-IAB (§ 7g) for remaining base income."
        case .retirement:
            return "Maximizes bAV, Rürup & 30,000 € DRV V0210 — with 0 € PV-IAB."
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
        case .byBw: return "8% BY"
        case .other: return "9%"
        }
    }
}

enum ChartStrategyFilter: String, CaseIterable, Identifiable {
    case both = "Both"
    case standard = "Standard"
    case sprinter = "Sprinter"
    var id: String { rawValue }
}

struct PDFExportOptions {
    var includeReichweite: Bool = true
    var includeJobSwitch: Bool = true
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
    var bavAmount: Double = 0
    var drvV0210Amount: Double = 0
    var ruerupAmount: Double = 0
    var pvIabPurchase: Double = 0
    var kvPrepayYears: Int = 0
    var pkvPrepayDiscountPct: Double = 3.0

    // Section C: Runway
    var monthlyExpenses: Double = 3_500
    var upfrontSpend2027: Double = 0
    var alg1ClaimMonths: Int = 12
    var postAlg1GkvMode: PostAlg1GkvMode = .mindestbeitrag
    var customPostGkvMonthly: Double = 280
    var realReturnPct: Double = 0.0
    var includeSalarySurplus: Bool = true

    // Section D: Job-Switch / Break-Even (used when newJobStartMonth2027 == 0)
    var switchNewAnnualGross: Double = 65_000
    var switchStartDelayMonths: Int = 3
    var switchAnnualGrowthPct: Double = 2.5

    var alg1SatzPct: Double { kinderZahl > 0 ? 67.0 : 60.0 }
    var hasSyncedNewJob2027: Bool { newJobStartMonth2027 >= 2 && newJobStartMonth2027 <= 12 }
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
    var netSalary2027: Double = 0
    var effectiveAgFiktiv: Double = 0
    var isAgFiktivAutoDefault: Bool = true

    // Core KPIs & Table 1 / 2 / 3 / 4 Fields
    var effectiveAbfindung: Double = 0
    var sprinterBonusGross: Double = 0
    var barBruttoVorSteuer: Double = 0
    var sofortNetto2027: Double = 0
    var upfrontPayrollTax: Double = 0
    var upfrontTaxRatePct: Double = 0
    var finanzamtRefundOct2028: Double = 0
    var barNettoAbfindung: Double = 0
    var optimalNettoTotal: Double = 0
    var vorsorgeTotalBrutto: Double = 0
    var totalTaxFinal: Double = 0
    var finalTaxRatePct: Double = 0
    var ruhensGkvTotal: Double = 0
    var kontoCashEnd2027: Double = 0
    var endLiquidity2028: Double = 0
    var kinderBenefitNet: Double = 0
    var kinderFreibetragWon: Bool = false
    var churchTaxRemissionSaved: Double = 0
    var werbungskostenSaved: Double = 0

    // Effective Levers & Savings (5 Levers)
    var solvedBav: Double = 0
    var solvedDrv: Double = 0
    var solvedRuerup: Double = 0
    var solvedPvPurchase: Double = 0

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
    var standardRunwayMonths: Double = 0
    var sprinterRunwayMonths: Double = 0
    var standardDepletionDate: String = "–"
    var sprinterDepletionDate: String = "–"
    var standardAlg1EndDate: String = "–"
    var sprinterAlg1EndDate: String = "–"
    var standardBridgeSafe: Bool = true
    var sprinterBridgeSafe: Bool = true
    var standardRealReturnImpactEur: Double = 0
    var sprinterRealReturnImpactEur: Double = 0
    var runwayPhaseBars: [RunwayPhaseBar] = []
    var runwayCurve: [DualSeriesPoint] = []
    var faRefundMonthIndex: Double = 21

    // Section D: Job-Switch (Effective Synced vs Manual Values)
    var isSwitchSyncedFromInputs: Bool = false
    var effectiveSwitchNewAnnualGross: Double = 65_000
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
    private static let storageKey = "abfindungspilot_input_v27_2_6"

    @Published var input: SimulationInput {
        didSet {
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
    private let solzFreigrenzeSingle: Double = 19_450
    private let anPauschbetrag: Double = 1_430
    private let bbgRvYear: Double = 106_200
    private let bbgKvYear: Double = 76_500
    let bavMaxTotal: Double = 50_976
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
        recalculate()
    }

    private func saveInput() {
        if let data = try? JSONEncoder().encode(input) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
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
            next.solverMode = .manual
        }
        mutate(&next)
        input = next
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

    private func calcUpfrontPayrollTax(
        agFiktiv: Double,
        taxableAbfindung: Double,
        useSplittingPayroll: Bool,
        churchRate: Double,
        kinderZahl: Double
    ) -> Double {
        let abf = max(0, taxableAbfindung)
        if abf <= 0 { return 0 }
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
        return abfEst + abfSoli + abfChurch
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

    private func currentPostAlg1GkvMonthly() -> Double {
        switch input.postAlg1GkvMode {
        case .mindestbeitrag: return 280
        case .familienversicherung: return 0
        case .individuell: return max(0, input.customPostGkvMonthly)
        }
    }

    private func computeKvPrepayment(for inp: SimulationInput) -> (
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
            case .pflicht: return max(280, currentPostAlg1GkvMonthly())
            }
        }()

        guard inp.taxOptimizationEnabled, inp.kvPrepayYears > 0 else {
            return (monthlyBase, 0, 0, 0, 0)
        }

        let years = Double(min(3, max(0, inp.kvPrepayYears)))
        let grossBeforeDiscount = monthlyBase * 12.0 * years
        let discountPct = (inp.preExitGkv == .pkv) ? min(4.0, max(0.0, inp.pkvPrepayDiscountPct)) : 0.0
        let discountEur = grossBeforeDiscount * (discountPct / 100.0)
        let cashOut = max(0, grossBeforeDiscount - discountEur)

        // § 10 Abs. 1 Nr. 3 EStG Basisabsicherung share: ~80% for PKV, 96% for GKV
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

        let tl = compute2027Timeline(for: input, sprinter: input.turboEnabled)
        let totalGross = tl.oldGross + tl.newGross
        r.oldJobMonths2027 = tl.oldMonths
        r.oldJobGross2027 = tl.oldGross
        r.newJobMonths2027 = tl.newMonths
        r.newJobGross2027 = tl.newGross
        r.alg1Months2027 = tl.alg1Months
        r.alg1Ersatzleistung2027 = tl.alg1Ersatz
        r.totalGross2027 = totalGross
        r.netSalary2027 = annualNetSalary(
            annualGross: totalGross,
            isSplitting: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )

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

        let kvPrep = computeKvPrepayment(for: input)
        r.kvPrepayMonthlyBase = kvPrep.monthlyBase
        r.kvPrepayGrossBeforeDiscount = kvPrep.gross3Yr
        r.kvPrepayDiscountEur = kvPrep.discountEur
        r.kvPrepayCashOut2027 = kvPrep.cashOut2027
        r.kvPrepayDeductibleAmount = kvPrep.deductibleAmount

        let ruerupCap = computeRuerupCap(for: input)
        r.ruerupMaxCap = ruerupCap
        r.ruerupSweetSpot = min(ruerupCap, max(0, rawBaseBeforeLevers - kvPrep.deductibleAmount))

        var effBav = 0.0
        var effDrv = 0.0
        var effRuerup = 0.0
        var effPv = 0.0

        if input.taxOptimizationEnabled {
            switch input.solverMode {
            case .manual:
                effBav = min(input.bavAmount, min(bavMaxTotal, effectiveAbf))
                effDrv = min(input.drvV0210Amount, max(0, effectiveAbf - effBav))
                effRuerup = min(input.ruerupAmount, ruerupCap)
                effPv = min(input.pvIabPurchase, pvIabMaxPurchase)
            case .optimal:
                effBav = min(bavMaxTotal, effectiveAbf)
                effDrv = 0
                effRuerup = ruerupCap
                let remBase = max(0, rawBaseBeforeLevers - kvPrep.deductibleAmount - effRuerup)
                effPv = min(pvIabMaxPurchase, remBase * 2.0)
            case .liquidity:
                effBav = 0
                effDrv = 0
                effRuerup = min(ruerupCap, max(0, rawBaseBeforeLevers - kvPrep.deductibleAmount))
                effPv = 0
            case .retirement:
                effBav = min(bavMaxTotal, effectiveAbf)
                effDrv = min(30_000, max(0, effectiveAbf - effBav))
                effRuerup = ruerupCap
                effPv = 0
            }
        }

        r.solvedBav = effBav
        r.solvedDrv = effDrv
        r.solvedRuerup = effRuerup
        r.solvedPvPurchase = effPv
        r.vorsorgeTotalBrutto = effBav + effRuerup + effDrv
        r.ruerupCapRemaining = max(0, ruerupCap - effRuerup)
        r.iabSweetSpotPurchase = min(pvIabMaxPurchase, max(0, (rawBaseBeforeLevers - kvPrep.deductibleAmount - effRuerup) * 2.0))

        let barBrutto = max(0, effectiveAbf - effBav - effDrv)
        r.barBruttoVorSteuer = barBrutto
        let taxableAbfForPayroll = max(0, effectiveAbf - effBav - effDrv * 0.5)
        let upfrontTax = calcUpfrontPayrollTax(
            agFiktiv: r.effectiveAgFiktiv,
            taxableAbfindung: taxableAbfForPayroll,
            useSplittingPayroll: useSplittingForPayroll,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )
        r.upfrontPayrollTax = upfrontTax
        r.upfrontTaxRatePct = barBrutto > 0 ? (upfrontTax / barBrutto) * 100.0 : 0
        r.sofortNetto2027 = max(0, barBrutto - upfrontTax)

        let taxableAbfFinal = max(0, effectiveAbf - effBav - effDrv * 0.5)
        let rawBaseWithLevers = rawBaseBeforeLevers - effRuerup - (effPv * 0.5) - kvPrep.deductibleAmount

        let taxPaidOnBasePayroll = calcTotalTaxWithKinder(
            rawBaseZve: payrollBaseZve,
            abfindung: 0,
            progressionIncome: 0,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            churchRemission50: false,
            kinderZahl: input.kinderZahl
        ).totalTax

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

        r.finanzamtRefundOct2028 = (taxPaidOnBasePayroll + upfrontTax) - taxFinalObj.totalTax
        r.barNettoAbfindung = r.sofortNetto2027 + r.finanzamtRefundOct2028
        r.optimalNettoTotal = effectiveAbf - abfTaxFinal

        r.kontoCashEnd2027 = r.sofortNetto2027 + r.netSalary2027 + r.alg1Ersatzleistung2027 - effRuerup - ruhensGkvTotal - kvPrep.cashOut2027
        r.endLiquidity2028 = r.kontoCashEnd2027 + r.finanzamtRefundOct2028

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

        let maxBavCap = min(bavMaxTotal, effectiveAbf)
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
            ("+ Net Bonus", nettoPraemie),
            ("+ § 34 Leverage", fuenftelAdvantage),
            ("− Net Salary", -lostNetSalary),
            ("− Waiting GKV", -gkvCost),
            ("− Pension Pts", -rvLoss)
        ]
        if input.includeAlg1Loss && alg1Loss > 0 {
            rawItems.append(("− ALG 1 Suspension", -alg1Loss))
        }

        var cursor = 0.0
        var steps: [WaterfallStep] = []
        for (label, delta) in rawItems {
            let next = cursor + delta
            steps.append(WaterfallStep(label: label, start: min(cursor, next), end: max(cursor, next), delta: delta, runningTotal: next, isTotal: false))
            cursor = next
        }
        r.sprinterNetGain = cursor
        steps.append(WaterfallStep(label: "= Sprinter Balance", start: min(0, cursor), end: max(0, cursor), delta: cursor, runningTotal: cursor, isTotal: true))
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

    private func formatMonthOffset(_ monthsFromJan2027: Int) -> String {
        let names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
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
        let faOffset = 21 - startOffset
        r.faRefundMonthIndex = Double(max(1, faOffset))

        // Prepaid KV covers up to 36 months of self-paid health insurance (no double-counting)
        let prepaidMonths = kvPrep.cashOut2027 > 0 ? min(36, input.kvPrepayYears * 12) : 0

        func simulateRunway(isSprinter: Bool) -> (months: Double, alg1End: Int, bridgeSafe: Bool, realReturnImpact: Double, series: [Double], bars: [RunwayPhaseBar]) {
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
            let finalTax = calcTotalTaxWithKinder(
                rawBaseZve: baseZve - effRuerup - effPv * 0.5 - kvPrep.deductibleAmount,
                abfindung: max(0, abfGross - effBav - effDrv * 0.5),
                progressionIncome: tl.alg1Ersatz,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let faSettlement = (baseTax + taxPay) - finalTax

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
                if m < max(1, faOffset) && cash < 0 { bridgeSafe = false }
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
            return (depletedMonth, alg1End, bridgeSafe, realReturnCumulative, series, bars)
        }

        let std = simulateRunway(isSprinter: false)
        let spr = simulateRunway(isSprinter: true)

        r.standardRunwayMonths = std.months
        r.sprinterRunwayMonths = spr.months
        r.standardDepletionDate = std.months >= 72 ? "> 6 years" : formatMonthOffset(startOffset + Int(std.months))
        r.sprinterDepletionDate = spr.months >= 72 ? "> 6 years" : formatMonthOffset(startOffset + Int(spr.months))
        r.standardAlg1EndDate = formatMonthOffset(std.alg1End)
        r.sprinterAlg1EndDate = formatMonthOffset(spr.alg1End)
        r.standardBridgeSafe = std.bridgeSafe
        r.sprinterBridgeSafe = spr.bridgeSafe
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
            ? min(12, max(0, (input.newJobStartMonth2027 - 1) - stdOldMonths))
            : input.switchStartDelayMonths
        let pauseSpr = synced
            ? min(12, max(0, (input.newJobStartMonth2027 - 1) - sprOldMonths))
            : input.switchStartDelayMonths

        r.isSwitchSyncedFromInputs = synced
        r.effectiveSwitchNewAnnualGross = newAnnual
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
            let finalTax = calcTotalTaxWithKinder(
                rawBaseZve: baseZve - effRuerup - effPv * 0.5 - kvPrep.deductibleAmount,
                abfindung: max(0, abfGross - effBav - effDrv * 0.5),
                progressionIncome: tl.alg1Ersatz,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                churchRemission50: input.churchTaxPartialRemission,
                kinderZahl: input.kinderZahl
            ).totalTax
            let faSettlement = (baseTax + taxPay) - finalTax

            var delta = sofort - effRuerup - ruhensGkv - kvPrep.cashOut2027
            var curve: [Double] = [delta]
            var breakEven: Double? = nil

            for yr in 1...15 {
                if yr == 2 { delta += faSettlement }
                let oldNetYr = annualNetSalary(annualGross: oldAnnual * pow(1.0 + growth, Double(yr - 1)), isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl)
                let newNetYr = annualNetSalary(annualGross: newAnnual * pow(1.0 + growth, Double(yr - 1)), isSplitting: useSplittingForPayroll, churchRate: input.churchRate, kinderZahl: input.kinderZahl)

                var yearDiff = newNetYr - oldNetYr
                if yr == 1 && delayMonths > 0 {
                    let gap = Double(min(12, delayMonths))
                    let gapIncome = isSprinter ? 0 : alg1
                    yearDiff = ((12.0 - gap) / 12.0) * newNetYr + (gap * gapIncome) - oldNetYr
                }
                let prev = delta
                delta += yearDiff
                if breakEven == nil && prev >= 0 && delta < 0 {
                    let frac = prev / max(1, prev - delta)
                    breakEven = Double(yr - 1) + frac
                }
                curve.append(delta)
            }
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
        Group {
            if horizontalSizeClass == .regular {
                iPadWorkspaceView
            } else {
                iPhoneTabView
            }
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
                        Text(pane.rawValue).tag(pane)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                if iPadSidebarPane == .eingaben {
                    InputsTabView(selectedInfoTopic: $selectedInfoTopic, showStickyBar: false)
                } else {
                    TaxOptimizationTabView(selectedInfoTopic: $selectedInfoTopic, showStickyBar: false)
                }
            }
            .navigationTitle("SeverancePilot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        selectedInfoTopic = .law2027
                    } label: {
                        Label("Tax Law 2027", systemImage: "scale.3d")
                            .font(.caption.weight(.semibold))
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
                    ReichweiteTabView(selectedInfoTopic: $selectedInfoTopic)
                case .jobSwitch:
                    JobSwitchTabView(selectedInfoTopic: $selectedInfoTopic)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Picker("View", selection: $iPadDetailPane) {
                            ForEach(IPadDetailPane.allCases) { pane in
                                Text(pane.rawValue).tag(pane)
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
                    .navigationTitle("SeverancePilot")
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar { sharedToolbar(infoTopic: nil) }
            }
            .tabItem { Label("Inputs", systemImage: "slider.horizontal.3") }
            .tag(0)

            NavigationStack {
                TaxOptimizationTabView(selectedInfoTopic: $selectedInfoTopic)
                    .navigationTitle("Tax Levers")
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar { sharedToolbar(infoTopic: nil) }
            }
            .tabItem { Label("Tax", systemImage: "wand.and.stars") }
            .tag(1)

            NavigationStack {
                ResultsTabView(
                    selectedInfoTopic: $selectedInfoTopic,
                    onOpenPDFOptions: { showSettingsSheet = true }
                )
                .navigationTitle("Results 2027")
                .navigationBarTitleDisplayMode(.large)
                .toolbar { sharedToolbar(infoTopic: nil) }
            }
            .tabItem { Label("Results", systemImage: "chart.pie.fill") }
            .tag(2)

            NavigationStack {
                ReichweiteTabView(selectedInfoTopic: $selectedInfoTopic)
                    .navigationTitle("Runway")
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar { sharedToolbar(infoTopic: .reichweiteOverview) }
            }
            .tabItem { Label("Runway", systemImage: "hourglass") }
            .tag(3)

            NavigationStack {
                JobSwitchTabView(selectedInfoTopic: $selectedInfoTopic)
                    .navigationTitle("Job-Switch")
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar { sharedToolbar(infoTopic: .jobSwitchOverview) }
            }
            .tabItem { Label("Switch", systemImage: "arrow.left.arrow.right") }
            .tag(4)
        }
    }

    @ToolbarContentBuilder
    private func sharedToolbar(infoTopic: StatutoryTopic?) -> some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                selectedInfoTopic = .law2027
            } label: {
                Label("Law 2027", systemImage: "scale.3d")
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
    @State private var draftOptions: PDFExportOptions
    @State private var showResetConfirm: Bool = false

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
            return ("Inputs & § 32b Timeline", "Set severance gross (up to 1M € or tap to enter exact amount), salary, exit date, notice period, and additional exit expenses above 1,430 €. Gap months with ALG 1 feed into § 32b progression automatically.")
        case 1:
            return ("Tax Levers (5 Levers)", "Configure bAV, Rürup, DRV V0210 (with Deficit Calculator), PV-IAB, and up to 3 years of Health/Care Insurance prepayments manually or via preset modes.")
        case 2:
            return ("Results 2027 / 2028", "Separates liquid Cash Net (2027 Immediate + Oct 2028 Refund) from locked retirement capital. Expand individual breakdown tables or tap Expand All.")
        case 3:
            return ("Runway / Cash-Burn", "Simulates survival runway without a job including buffer logic, ALG 1, post-ALG 1 insurance (automatically 0 € during prepaid months), after-tax real return, and the Oct 2028 bridge.")
        default:
            return ("Job-Switch & Break-Even", "Auto-syncs your 2027 new job salary and start gap from Inputs (or unlocks manual entry when no 2027 job is set) to compute exact multi-year break-even.")
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Active View · Quick Guide") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(activeTabGuide.title)
                            .font(.subheadline.weight(.semibold))
                        Text(activeTabGuide.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section("Visual A4 PDF Report (Charts & Tables)") {
                    Text("Pages 1–4 (Inputs, Tax Levers, Results Charts & Full Tables 1–4) are always included:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Toggle("Page 5: Runway (Timeline & Cash Curve)", isOn: $draftOptions.includeReichweite)
                    Toggle("Page 6: Job-Switch (Break-Even Curve)", isOn: $draftOptions.includeJobSwitch)
                    Button {
                        onExportPDF(draftOptions)
                    } label: {
                        Label("Generate & Share PDF Report", systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                    }
                }

                Section("Appearance & 2027 Law") {
                    Picker("Theme", selection: $themeMode) {
                        Text("Dark").tag("dark")
                        Text("Light").tag("light")
                        Text("System").tag("system")
                    }
                    .pickerStyle(.segmented)

                    Button {
                        onOpenRecht2027()
                    } label: {
                        Label("View 2027 Tax Parameters & Law", systemImage: "scale.3d")
                    }
                }

                Section("Reset Data") {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("Reset All Inputs to Default", systemImage: "arrow.counterclockwise")
                    }
                }

                Section("Legal Notice (§ 2 StBerG)") {
                    Text("Non-binding mathematical simulation based on 2027 statutory parameters. Not tax or legal advice.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings & Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset all inputs?", isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("Reset", role: .destructive) {
                    onResetAll()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("All values across Inputs, Tax Levers, Runway, and Job-Switch will be restored to defaults.")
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
                kpiCol(title: "2027 Net", value: eur(engine.result.sofortNetto2027), color: .orange)
                Divider().frame(height: 26)
                kpiCol(title: "Oct 2028 FA", value: eur(engine.result.finanzamtRefundOct2028, showPlus: true), color: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                Divider().frame(height: 26)
                kpiCol(title: "Cash Net", value: eur(engine.result.barNettoAbfindung), color: .blue)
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
                Text("Severance Gross")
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
        .alert("Severance Gross (€)", isPresented: $showExactInputAlert) {
            TextField("e.g. 342500", text: $exactInputText)
                .keyboardType(.numberPad)
            Button("Apply") {
                let digitsOnly = exactInputText.filter { $0.isNumber }
                if let parsed = Double(digitsOnly) {
                    amount = min(2_000_000, max(0, parsed))
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enter the exact gross severance amount from your agreement.")
        }
    }
}

// MARK: - Tab 1: Inputs (With Exit Expenses > 1,430 € & 50% Church Tax Remission)

struct InputsTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?
    var showStickyBar: Bool = true

    private let kinderOptions: [Double] = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0]
    private let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    var body: some View {
        Form {
            Section {
                AdaptiveAbfindungSliderRow(amount: $engine.input.bruttoAbfindung)

                CompactSliderRow(
                    title: "Old Monthly Gross",
                    selectedInfoTopic: $selectedInfoTopic,
                    value: $engine.input.altesMonatsgehalt,
                    range: 3_000...20_000,
                    step: 250
                )

                HStack(spacing: 8) {
                    Text("Exit Month 2027")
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
                        Text("Notice Period")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Text("\(engine.input.fristMonate) mo.")
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Employer Ref. Salary (LSt)")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        InfoIconButton(topic: .agFiktiv, selectedTopic: $selectedInfoTopic)
                        Spacer()
                        if !engine.result.isAgFiktivAutoDefault {
                            Button("Auto") {
                                engine.input.agFiktivGehalt = 0
                            }
                            .font(.caption.weight(.semibold))
                        }
                        Text(eur(engine.result.effectiveAgFiktiv))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { engine.result.effectiveAgFiktiv },
                            set: { engine.input.agFiktivGehalt = $0 }
                        ),
                        in: 30_000...200_000,
                        step: 2_500
                    )
                    .controlSize(.small)
                }
                .padding(.vertical, 1)

                HStack(spacing: 8) {
                    Text("New Job in 2027")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Picker("", selection: $engine.input.newJobStartMonth2027) {
                        Text("No New Job").tag(0)
                        ForEach(2...12, id: \.self) { m in
                            Text("From \(monthNames[m - 1]) 2027").tag(m)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .lineLimit(1)
                }

                if engine.input.hasSyncedNewJob2027 {
                    CompactSliderRow(
                        title: "New Monthly Gross",
                        subtitle: "\(engine.result.newJobMonths2027) mo. in 2027 = \(eur(engine.result.newJobGross2027)) · Synced to Switch",
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.newJobMonthlyGross,
                        range: 2_000...20_000,
                        step: 250
                    )
                } else {
                    CompactSliderRow(
                        title: "Extra 2027 Salary (New Job)",
                        subtitle: "Additional 2027 gross from a new job",
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.neuesGehalt2027,
                        range: 0...150_000,
                        step: 2_500
                    )
                }

                Toggle(isOn: $engine.input.claimAlg1In2027) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Claim ALG 1 in 2027 (§ 32b)")
                            .font(.subheadline.weight(.medium))
                        Text(engine.result.alg1Months2027 > 0
                             ? "\(engine.result.alg1Months2027) gap mo. = \(eur(engine.result.alg1Ersatzleistung2027)) (progression)"
                             : "No eligible gap months in 2027")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                CompactSliderRow(
                    title: "Extra Work Expenses (> 1,430 €)",
                    subtitle: engine.result.werbungskostenSaved > 0
                        ? "Lawyer, coaching, search · Tax saved: \(eur(engine.result.werbungskostenSaved, showPlus: true))"
                        : "Amount exceeding 2027 flat deduction (1,430 €)",
                    topic: .werbungskosten2027,
                    selectedInfoTopic: $selectedInfoTopic,
                    value: $engine.input.extraWerbungskosten2027,
                    range: 0...10_000,
                    step: 250
                )

                VStack(alignment: .leading, spacing: 2) {
                    let newJobSummary = engine.input.hasSyncedNewJob2027
                        ? "\(eur(engine.result.newJobGross2027)) New Job (\(engine.result.newJobMonths2027)m)"
                        : "\(eur(engine.result.newJobGross2027)) Extra 2027"
                    Text("2027: \(eur(engine.result.oldJobGross2027)) Old Job (\(engine.result.oldJobMonths2027)m) + \(newJobSummary)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    if engine.result.alg1Months2027 > 0 {
                        Text("ALG 1: \(engine.result.alg1Months2027)m = \(eur(engine.result.alg1Ersatzleistung2027)) · Progression \(pct(engine.result.progressionRatePct2027)) (§ 32b)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.cyan)
                            .monospacedDigit()
                    }
                }
            } header: {
                Text("A · Core Data, New Job & ALG 1 (§ 32b)").font(.caption.weight(.semibold))
            }

            Section {
                HStack(spacing: 8) {
                    Text("Tax Filing")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    InfoIconButton(topic: .tariffSplitting, selectedTopic: $selectedInfoTopic)
                    Spacer(minLength: 6)
                    Picker("", selection: $engine.input.isSplitting) {
                        Text("Single").tag(false)
                        Text("Splitting").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 175)
                }

                if engine.input.isSplitting {
                    CompactSliderRow(
                        title: "Partner 2027 Gross",
                        subtitle: engine.result.partnerSplittingBreakEvenMax > 0
                            ? "Severance advantage up to ~\(eur(engine.result.partnerSplittingBreakEvenMax))"
                            : "No severance advantage from joint splitting",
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
                            return "Severance advantage: \(eur(adv, showPlus: true)) vs. single filing"
                        } else if adv < -1 {
                            return "One-fifth trap (severance): \(eur(adv)) disadvantage — single is cheaper"
                        } else {
                            return "Neutral (0 €): No splitting gain on severance"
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
                        Text("Child Allowances")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Text("ALG 1: \(Int(engine.input.alg1SatzPct))% · § 31 Higher-Yield Test")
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
                    Text("Church Tax")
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
                                Text("50% Church Tax Remission")
                                    .font(.subheadline.weight(.medium))
                                InfoIconButton(topic: .churchTaxRemission, selectedTopic: $selectedInfoTopic)
                            }
                            Text(engine.input.churchTaxPartialRemission
                                 ? "Saves \(eur(engine.result.churchTaxRemissionSaved, showPlus: true)) (requires diocese application)"
                                 : "50% equitable remission on severance upon application")
                                .font(.caption)
                                .foregroundStyle(engine.input.churchTaxPartialRemission ? Color.green : Color.secondary)
                        }
                    }
                    .tint(.green)
                }

                HStack(spacing: 8) {
                    Text("Pre-Exit Health Ins.")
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
                            Text("GKV Add-on Rate")
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            Spacer()
                            Text(pct(engine.input.kvZusatzbeitragPct))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                    }
                }
            } header: {
                Text("Family, Children & Taxes").font(.caption.weight(.semibold))
            }

            Section {
                Toggle(isOn: $engine.input.turboEnabled) {
                    HStack(spacing: 5) {
                        Text("Sprinter Option (Immediate Exit)")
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
                        title: "Sprinter Multiplier",
                        subtitle: "Bonus: \(eur(engine.result.sprinterBonusGross, showPlus: true))",
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.turboFaktor,
                        range: 0.5...2.0,
                        step: 0.1,
                        valueFormatter: { String(format: "%.1fx", $0) }
                    )

                    Toggle(isOn: $engine.input.includeAlg1Loss) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Deduct ALG 1 Suspension (12 wks)")
                                .font(.subheadline.weight(.medium))
                            Text(engine.input.includeAlg1Loss
                                 ? "Suspension active → \(max(0, engine.input.alg1ClaimMonths - 3)) mo. ALG 1 after buffer"
                                 : "No suspension → \(engine.input.alg1ClaimMonths) mo. ALG 1 after waiting period")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Early Exit").font(.caption.weight(.semibold))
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

// MARK: - Tab 2: Tax Levers (5 Levers incl. 3-Year Health/Care Insurance Prepayment + DRV Calculator)

struct TaxOptimizationTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?
    var showStickyBar: Bool = true

    @State private var showDrvCalculator: Bool = false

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
                        Text("Enable Tax Optimization")
                            .font(.subheadline.weight(.semibold))
                        Text(engine.input.taxOptimizationEnabled
                             ? "Levers active — disabling resets all 5 levers to 0 €"
                             : "Disabled — all 5 levers are safely at 0 €")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(.green)
            } header: {
                Text("B · Tax Lever Controls").font(.caption.weight(.semibold))
            }

            if engine.input.taxOptimizationEnabled {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(SolverMode.allCases) { mode in
                            let isSelected = engine.input.solverMode == mode
                            Button {
                                triggerLightHaptic()
                                engine.input.solverMode = mode
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: mode.icon)
                                        .font(.caption.weight(.semibold))
                                    Text(mode.rawValue)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .padding(.horizontal, 8)
                                .background(isSelected ? mode.tint.opacity(0.20) : Color.secondary.opacity(0.10))
                                .foregroundStyle(isSelected ? mode.tint : .primary)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? mode.tint : Color.clear, lineWidth: 1.5)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)

                    Text(engine.input.solverMode.shortHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    HStack(spacing: 4) {
                        Text("Optimization Mode").font(.caption.weight(.semibold))
                        InfoIconButton(topic: .solverModes, selectedTopic: $selectedInfoTopic)
                    }
                }

                // Lever 1: bAV
                Section {
                    CompactSliderRow(
                        title: "1. bAV Conversion (§ 3 Nr. 63)",
                        subtitle: "Max \(eur(engine.bavMaxTotal)) → up to \(eur(engine.result.bavMaxCapSavings, showPlus: true)) (\(pct(engine.result.bavMaxCapPct)))",
                        topic: .bav63,
                        selectedInfoTopic: $selectedInfoTopic,
                        value: Binding(
                            get: { engine.result.solvedBav },
                            set: { val in engine.updateManualLever { $0.bavAmount = val } }
                        ),
                        range: 0...engine.bavMaxTotal,
                        step: 1_000
                    )

                    if engine.result.solvedBav > 0 {
                        savingsPill(
                            label: "Immediate Savings (2027 LSt)",
                            amount: engine.result.bavSavings,
                            percent: engine.result.bavSavingsPct,
                            color: .blue
                        )
                    }
                }

                // Lever 2: Rürup
                Section {
                    CompactSliderRow(
                        title: "2. Rürup / Basic Pension (§ 10)",
                        subtitle: "Remaining cap: \(eur(engine.result.ruerupCapRemaining)) of \(eur(engine.result.ruerupMaxCap))",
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
                        Text("⚠️ Capital permanently locked")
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
                            Text("Rürup Cash-Plus Sweet-Spot (\(eur(engine.result.ruerupSweetSpot)))")
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                // Lever 3: DRV V0210
                Section {
                    CompactSliderRow(
                        title: "3. DRV Pension Buyback (V0210)",
                        subtitle: "50% tax-free (§ 3 Nr. 28) · 50% one-fifth rule",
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
                            label: "DRV Tax Savings",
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
                            Text("Deficit Calculator (V0210 · Ages 63–67)")
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                // Lever 4: PV-IAB
                Section {
                    CompactSliderRow(
                        title: "4. PV Investment (50% IAB § 7g)",
                        subtitle: "2027 deduction: \(eur(engine.result.solvedPvPurchase * 0.5)) · 0 € cash in 2027",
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
                            label: "FA Savings PV-IAB",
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
                            Text("Apply IAB Sweet-Spot (zvE → 0 €)")
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                // Lever 5: Health/Care Insurance Prepayment (up to 3 Years, § 10 Abs. 1 Nr. 3 S. 5 EStG)
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Text("5. Health/Care Prepayment (§ 10)")
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                            InfoIconButton(topic: .kvPrepayment10, selectedTopic: $selectedInfoTopic)
                            Spacer()
                            Text("\(engine.input.kvPrepayYears) yr.")
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }

                        Picker("Prepayment Years", selection: $engine.input.kvPrepayYears) {
                            Text("0 Yrs").tag(0)
                            Text("1 Yr").tag(1)
                            Text("2 Yrs").tag(2)
                            Text("3 Yrs").tag(3)
                        }
                        .pickerStyle(.segmented)

                        let statusNote: String = {
                            switch engine.input.preExitGkv {
                            case .pkv:
                                return "PKV (\(eur(engine.result.kvPrepayMonthlyBase))/mo): ~80% base deductible + up to 4% prepayment discount."
                            case .freiwillig:
                                return "Voluntary GKV (\(eur(engine.result.kvPrepayMonthlyBase))/mo): 96% deductible · 0% discount allowed by law."
                            case .pflicht:
                                return "Mandatory GKV: Usable after exit as voluntary self-payer (\(eur(engine.result.kvPrepayMonthlyBase))/mo) · 0% discount."
                            }
                        }()
                        Text(statusNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 1)

                    if engine.input.kvPrepayYears > 0 {
                        if engine.input.preExitGkv == .pkv {
                            CompactSliderRow(
                                title: "PKV Prepayment Discount (Skonto)",
                                subtitle: "Discount saved: \(eur(engine.result.kvPrepayDiscountEur, showPlus: true))",
                                selectedInfoTopic: $selectedInfoTopic,
                                value: $engine.input.pkvPrepayDiscountPct,
                                range: 0.0...4.0,
                                step: 0.5,
                                valueFormatter: { pct($0) }
                            )
                        }

                        HStack {
                            Text("2027 Cash Outflow (Net of Discount)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(eur(engine.result.kvPrepayCashOut2027))
                                .font(.caption.bold())
                                .monospacedDigit()
                        }

                        HStack {
                            Text("Deductible Base Share (§ 10)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(eur(engine.result.kvPrepayDeductibleAmount))
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                        }

                        savingsPill(
                            label: engine.result.kvPrepayDiscountEur > 0 ? "Tax Savings + PKV Discount" : "FA Tax Savings (2028)",
                            amount: engine.result.kvPrepayTaxSavings + engine.result.kvPrepayDiscountEur,
                            percent: engine.result.kvPrepayTotalBenefitPct,
                            color: .mint
                        )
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
                            Text("Current Age")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(currentAge) yrs")
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                    }

                    CompactSliderRow(
                        title: "Current Pension Points (EP)",
                        subtitle: "From your latest DRV pension statement",
                        selectedInfoTopic: .constant(nil),
                        value: $currentEp,
                        range: 0...80,
                        step: 0.5,
                        valueFormatter: { "\(dec1($0)) EP" }
                    )

                    CompactSliderRow(
                        title: "Future EP per Year",
                        subtitle: "0.0 EP as privateer · max ~1.99 EP at cap",
                        selectedInfoTopic: .constant(nil),
                        value: $futureEpPerYear,
                        range: 0.0...2.0,
                        step: 0.1,
                        valueFormatter: { "\(dec1($0)) EP/yr" }
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Target Retirement Age")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("Penalty: \(pct(penaltyPct))")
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
                            Text("At statutory retirement age 67 there is no early-retirement penalty (0 € buyback).")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                } header: {
                    Text("Your DRV Pension Data (§ 187a SGB VI)").font(.caption.weight(.semibold))
                }

                Section {
                    resultRow("Projected EP at age \(targetRetirementAge)", "\(dec2(projectedEp)) EP")
                    resultRow("Early-retirement penalty (\(monthsEarly) mo. × 0.3%)", pct(penaltyPct), valueColor: monthsEarly > 0 ? .orange : .secondary)
                    resultRow("Missing EP (incl. access factor \(dec2(zugangsfaktor)))", "\(dec2(missingEp)) EP", valueColor: .teal, bold: true)
                    resultRow("2027 price per EP (18.6% × \(eur(avgWage2027)))", eur(costPerEp2027))
                    Divider()
                    resultRow("Max V0210 Buyback (2027)", eur(maxBuybackEur), valueColor: .teal, bold: true)
                } header: {
                    Text("V0210 Buyback Estimate (2027 Rates)").font(.caption.weight(.semibold))
                }

                Section {
                    Button {
                        onApply(maxBuybackEur)
                    } label: {
                        Label("Apply Amount (\(eur(maxBuybackEur))) to DRV Lever", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(maxBuybackEur <= 0)

                    Button {
                        onOpenInfo()
                    } label: {
                        Label("Read Form V0210 Rules & Eligibility", systemImage: "questionmark.circle")
                            .font(.caption.weight(.medium))
                    }
                } footer: {
                    Text("Requires at least 35 insurance years by retirement. Only the official written DRV calculation notice (V0210) is binding.")
                        .font(.caption2)
                }
            }
            .navigationTitle("DRV Deficit Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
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

// MARK: - Tab 3: Results (Decluttered: Collapsed Tables + Expand All, Active-Only 5-Lever Summary)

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
            list.append(("bAV (2027 LSt)", engine.result.bavSavings, engine.result.bavSavingsPct, .blue))
        }
        if engine.result.ruerupSavings > 0.5 {
            list.append(("Rürup (§ 10)", engine.result.ruerupSavings, engine.result.ruerupSavingsPct, .indigo))
        }
        if engine.result.drvSavings > 0.5 {
            list.append(("DRV V0210", engine.result.drvSavings, engine.result.drvSavingsPct, .teal))
        }
        if engine.result.iabSavings > 0.5 {
            list.append(("PV-IAB (§ 7g)", engine.result.iabSavings, engine.result.iabSavingsPct, .green))
        }
        let kvTotal = engine.result.kvPrepayTaxSavings + engine.result.kvPrepayDiscountEur
        if kvTotal > 0.5 {
            list.append(("KV Prepay (§ 10 + Disc.)", kvTotal, engine.result.kvPrepayTotalBenefitPct, .mint))
        }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isWide ? 12 : 10) {
                LazyVGrid(columns: kpiColumns, spacing: isWide ? 10 : 8) {
                    kpiCard("2027 Immediate Net", value: eur(engine.result.sofortNetto2027), subtitle: "after payroll tax", color: .orange)
                    kpiCard("Oct 2028 FA Refund", value: eur(engine.result.finanzamtRefundOct2028, showPlus: true), subtitle: "§ 34 & § 32b EStG", color: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                    kpiCard("Cash Net Severance", value: eur(engine.result.barNettoAbfindung), subtitle: "2027 Net + Oct 28 FA", color: .blue)
                    kpiCard("Cash Liquidity End 28", value: eur(engine.result.endLiquidity2028), subtitle: "incl. 2027 net salary", color: .purple)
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
                }

                // Active-only Tax Lever Summary Row
                if engine.input.taxOptimizationEnabled && !activeLevers.isEmpty {
                    DisclosureGroup(isExpanded: $showTaxLevers) {
                        VStack(spacing: 6) {
                            Divider().padding(.top, 4)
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
                    } label: {
                        HStack(spacing: 6) {
                            Text("Tax Lever Savings (\(activeLevers.count) active)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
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

                if !isWide {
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

                HStack {
                    Text("DETAILED BREAKDOWN")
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
                            allTablesExpanded ? "Collapse All" : "Expand All",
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
                        title: "1. Employer Payroll (2027)",
                        badge: eur(engine.result.sofortNetto2027),
                        badgeColor: .orange,
                        isExpanded: $showTable1
                    ) {
                        tableRow("Base Severance Gross", eur(engine.input.bruttoAbfindung))
                        if engine.input.turboEnabled {
                            tableRow("+ Sprinter Bonus Gross", eur(engine.result.sprinterBonusGross, showPlus: true), valueColor: .green)
                            tableRow("= Effective Severance Gross", eur(engine.result.effectiveAbfindung), bold: true)
                        }
                        if engine.result.solvedBav > 0 {
                            tableRow("− bAV Conversion (§ 3 Nr. 63)", eur(-engine.result.solvedBav), valueColor: .blue)
                        }
                        if engine.result.solvedDrv > 0 {
                            tableRow("− DRV Direct Payment (V0210)", eur(-engine.result.solvedDrv), valueColor: .teal)
                        }
                        tableRow("= Cash Gross Before Tax", eur(engine.result.barBruttoVorSteuer), bold: true)
                        tableRow("− Employer Payroll Tax (\(pct(engine.result.upfrontTaxRatePct)))", eur(-engine.result.upfrontPayrollTax), valueColor: .red)
                        Divider()
                        tableRow("= 2027 Immediate Net", eur(engine.result.sofortNetto2027), valueColor: .orange, bold: true)
                    }

                    tableCard(
                        title: "2. Final Tax Assessment (2028)",
                        badge: eur(engine.result.barNettoAbfindung),
                        badgeColor: .blue,
                        isExpanded: $showTable2
                    ) {
                        tableRow("Cash Gross Before Tax", eur(engine.result.barBruttoVorSteuer))
                        tableRow("2027 Salary Gross (Old + New)", eur(engine.result.totalGross2027))
                        if engine.result.alg1Months2027 > 0 {
                            tableRow("ALG 1 2027 (§ 32b · \(pct(engine.result.progressionRatePct2027)))", eur(engine.result.alg1Ersatzleistung2027), valueColor: .cyan)
                        }
                        if engine.result.werbungskostenSaved > 0 {
                            tableRow("Extra Work Expenses (> 1,430 €)", eur(-engine.input.extraWerbungskosten2027), valueColor: .green)
                        }
                        if engine.result.totalTaxFinal >= 0 {
                            tableRow("− Final Severance Tax (§ 34 · \(pct(engine.result.finalTaxRatePct)))", eur(-engine.result.totalTaxFinal), valueColor: .red)
                        } else {
                            tableRow("+ Tax Credit (incl. Payroll Refund)", eur(-engine.result.totalTaxFinal, showPlus: true), valueColor: .green)
                        }
                        if engine.result.churchTaxRemissionSaved > 0 {
                            tableRow("Incl. 50% Church Tax Remission", eur(engine.result.churchTaxRemissionSaved, showPlus: true), valueColor: .green)
                        }
                        if engine.input.kinderZahl > 0 {
                            tableRow(
                                "Child Benefit (\(engine.result.kinderFreibetragWon ? "Allowance wins" : "KiG + Soli/KiSt"))",
                                eur(engine.result.kinderBenefitNet, showPlus: true),
                                valueColor: .green
                            )
                        }
                        Divider()
                        tableRow("= Cash Net Severance", eur(engine.result.barNettoAbfindung), valueColor: .blue, bold: true)
                        tableRow("+ Oct 2028 FA Refund", eur(engine.result.finanzamtRefundOct2028, showPlus: true), valueColor: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red, bold: true)
                        if engine.result.solvedBav + engine.result.solvedDrv > 0 {
                            tableRow("Note: Locked in bAV / DRV", eur(engine.result.solvedBav + engine.result.solvedDrv), valueColor: .secondary)
                        }
                    }

                    tableCard(
                        title: "3. Hard Cash-Flow Timeline",
                        badge: eur(engine.result.endLiquidity2028),
                        badgeColor: .purple,
                        isExpanded: $showTable3
                    ) {
                        tableRow("Cash-In: 2027 Immediate Net", eur(engine.result.sofortNetto2027), bold: true)
                        tableRow("+ Cash-In: 2027 Net Salary", eur(engine.result.netSalary2027, showPlus: true), valueColor: .green)
                        if engine.result.alg1Ersatzleistung2027 > 0 {
                            tableRow("+ Cash-In: ALG 1 in 2027 (\(engine.result.alg1Months2027)m)", eur(engine.result.alg1Ersatzleistung2027, showPlus: true), valueColor: .cyan)
                        }
                        if engine.result.solvedRuerup > 0 {
                            tableRow("− Cash-Out: Rürup Contribution", eur(-engine.result.solvedRuerup), valueColor: .indigo)
                        }
                        if engine.result.kvPrepayCashOut2027 > 0 {
                            tableRow("− Cash-Out: KV Prepayment (\(engine.input.kvPrepayYears) yr.)", eur(-engine.result.kvPrepayCashOut2027), valueColor: .mint)
                        }
                        if engine.result.solvedPvPurchase > 0 {
                            tableRow("Note: PV-IAB (3-yr deadline · 0 € cash 2027)", "0 €", valueColor: .secondary)
                        }
                        if engine.result.ruhensGkvTotal > 0 {
                            tableRow("− Cash-Out: Voluntary GKV (Waiting Period)", eur(-engine.result.ruhensGkvTotal), valueColor: .red)
                        }
                        Divider()
                        tableRow("= BANK CASH on Dec 31, 2027", eur(engine.result.kontoCashEnd2027), bold: true)
                        tableRow("+ Cash-In: Oct 2028 FA Refund", eur(engine.result.finanzamtRefundOct2028, showPlus: true), valueColor: engine.result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                        Divider()
                        tableRow("= CASH LIQUIDITY End 2028", eur(engine.result.endLiquidity2028), valueColor: .purple, bold: true)
                    }

                    if engine.result.vorsorgeTotalBrutto > 0 {
                        tableCard(
                            title: "4. Retirement Capital (Future)",
                            topic: .vorsorgeKapital,
                            badge: eur(engine.result.vorsorgeTotalBrutto),
                            badgeColor: .teal,
                            isExpanded: $showTable4
                        ) {
                            if engine.result.solvedBav > 0 {
                                tableRow("bAV Conversion (§ 3 Nr. 63)", eur(engine.result.solvedBav), valueColor: .blue)
                            }
                            if engine.result.solvedRuerup > 0 {
                                tableRow("Rürup / Basic Pension (§ 10)", eur(engine.result.solvedRuerup), valueColor: .indigo)
                            }
                            if engine.result.solvedDrv > 0 {
                                tableRow("DRV Pension Buyback (V0210)", eur(engine.result.solvedDrv), valueColor: .teal)
                            }
                            Divider()
                            tableRow("= Total Retirement Gross", eur(engine.result.vorsorgeTotalBrutto), valueColor: .teal, bold: true)
                            tableRow("Note: Total Wealth End 28 (Cash + Pension)", eur(engine.result.endLiquidity2028 + engine.result.vorsorgeTotalBrutto), valueColor: .secondary)
                        }
                    }
                }

                Button(action: onOpenPDFOptions) {
                    Label("Visual A4 PDF Report (Charts & Full Tables)", systemImage: "doc.richtext")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: isWide ? 380 : .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, isWide ? 16 : 8)
            .padding(.vertical, isWide ? 14 : 10)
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
            VStack(spacing: 7) {
                Divider().padding(.top, 4)
                content()
            }
            .padding(.top, 2)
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
        HStack {
            Text(left)
                .font(bold ? .caption.weight(.semibold) : .caption)
                .foregroundStyle(bold ? .primary : .secondary)
            Spacer()
            Text(right)
                .font(bold ? .caption.bold() : .caption.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(valueColor)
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
    let value: Double
    let color: Color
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
            GrossToNetBarItem(label: "Cash Gross", value: brutto, color: .gray.opacity(0.75)),
            GrossToNetBarItem(label: "2027 Net", value: sofort27, color: .orange),
            GrossToNetBarItem(label: "Oct 28 FA", value: faOkt28, color: .green),
            GrossToNetBarItem(label: "Cash Net", value: barNetto, color: .blue)
        ]
    }

    private var activeItem: GrossToNetBarItem? {
        guard let selectedStage else { return nil }
        return items.first { $0.label == selectedStage }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text("Severance: Cash Gross → Cash Net")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                InfoIconButton(topic: .liquidityTimeline, selectedTopic: $selectedInfoTopic)
                Spacer()
            }

            if let item = activeItem {
                HStack(spacing: 8) {
                    Circle().fill(item.color).frame(width: 7, height: 7)
                    Text(item.label)
                        .font(.caption2.bold())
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
            } else {
                Text("Tap & drag bars for exact figures")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Chart(items) { item in
                BarMark(
                    x: .value("Stage", item.label),
                    y: .value("€", item.value)
                )
                .foregroundStyle(item.color)
                .opacity(selectedStage == nil || selectedStage == item.label ? 1.0 : 0.40)
                .cornerRadius(4)
            }
            .chartXSelection(value: $selectedStage)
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
                    Text(isExpanded ? "Sprinter Net Bridge (Waterfall)" : "Sprinter Net Advantage")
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
                            Text("· Bal. \(eur(step.runningTotal, showPlus: true))")
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    Text("Tap & drag for step values")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Chart(steps) { step in
                    BarMark(
                        xStart: .value("Start", step.start),
                        xEnd: .value("End", step.end),
                        y: .value("Item", step.label)
                    )
                    .foregroundStyle(barColor(for: step))
                    .opacity(selectedStepLabel == nil || selectedStepLabel == step.label ? 1.0 : 0.40)
                    .cornerRadius(4)
                }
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
            DonutSliceItem(label: "2027 Net", value: max(0, sofortNetto), color: .green),
            DonutSliceItem(label: "Payroll Tax", value: max(0, upfrontTax), color: .red)
        ]
    }

    private var slices2: [DonutSliceItem] {
        [
            DonutSliceItem(label: "Cash Net", value: max(0, barNetto), color: .green),
            DonutSliceItem(label: "Final Tax", value: max(0, finalTax), color: .red)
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
                title: "1. Employer Payroll",
                total: max(0, sofortNetto + upfrontTax),
                slices: slices1,
                selectedAngle: $selectedAngle1
            )
            donutCard(
                title: "2. Final Assessment",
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
        let centerTitle = active?.label ?? "Cash Gross"
        let centerValue = active?.value ?? total
        let centerPct = (active != nil && total > 0) ? " (\(pct((active!.value / total) * 100)))" : ""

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

                VStack(spacing: 1) {
                    Text(centerTitle)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(eur(centerValue))
                        .font(.caption2.bold())
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    if !centerPct.isEmpty {
                        Text(centerPct)
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(active?.color ?? .secondary)
                    }
                }
                .frame(maxWidth: 74)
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

            Text("Tap/drag for values")
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(9)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Tab 4: Runway (iPad Option B Split, Real-Return Impact & Larger Timeline Icons)

struct ReichweiteTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selectedInfoTopic: StatutoryTopic?

    private var isWide: Bool { horizontalSizeClass == .regular }

    private var paramColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: isWide ? 2 : 1)
    }

    private var phaseMaxX: Double {
        let m = max(engine.result.standardRunwayMonths, engine.result.sprinterRunwayMonths, engine.result.faRefundMonthIndex)
        return max(18, m * 1.52)
    }

    private var winnerPill: (text: String, color: Color) {
        let diff = Int((engine.result.sprinterRunwayMonths - engine.result.standardRunwayMonths).rounded())
        if diff > 0 { return ("Sprinter +\(diff) mo.", .green) }
        if diff < 0 { return ("Standard +\(abs(diff)) mo.", .orange) }
        return ("Tie", .secondary)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isWide ? 12 : 10) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("PARAMETERS · SURVIVAL WITHOUT A JOB")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: paramColumns, spacing: 12) {
                        CompactSliderRow(
                            title: "Monthly Net Expenses",
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.monthlyExpenses,
                            range: 1_500...8_000,
                            step: 100
                        )

                        CompactSliderRow(
                            title: "One-Time Outflow 2027 (Day-0)",
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.upfrontSpend2027,
                            range: 0...80_000,
                            step: 1_000
                        )

                        Stepper(value: $engine.input.alg1ClaimMonths, in: 6...24, step: 3) {
                            HStack {
                                Text("ALG 1 Entitlement (\(Int(engine.input.alg1SatzPct))%)")
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                Spacer()
                                Text("\(engine.input.alg1ClaimMonths) mo.")
                                    .font(.subheadline.bold())
                                    .monospacedDigit()
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("Health Ins. After ALG 1")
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
                                 ? "Post-ALG 1: \(eur(engine.result.effectivePostGkvMonthly))/mo (0 € for \(engine.input.kvPrepayYears * 12) prepaid mo.)"
                                 : "Post-ALG 1 rate: \(eur(engine.result.effectivePostGkvMonthly))/mo")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }

                        if engine.input.postAlg1GkvMode == .individuell {
                            CompactSliderRow(
                                title: "Custom Post-ALG 1 Health Ins.",
                                selectedInfoTopic: $selectedInfoTopic,
                                value: $engine.input.customPostGkvMonthly,
                                range: 0...1_400,
                                step: 20,
                                valueFormatter: { "\(eur($0))/mo" }
                            )
                        }

                        CompactSliderRow(
                            title: "Real Return p.a. (After Tax)",
                            subtitle: "Net return after capital gains tax − inflation",
                            topic: .realReturnInflation,
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.realReturnPct,
                            range: -3.0...6.0,
                            step: 0.5,
                            valueFormatter: { pct($0) }
                        )

                        Toggle("Save Salary Surplus in Notice Period", isOn: $engine.input.includeSalarySurplus)
                            .font(.subheadline.weight(.medium))
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Option B on iPad: Left stacked KPIs (~35%) + Right full-height MILESTONES (~65%)
                if isWide {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(spacing: 8) {
                            runwayKpi("Standard (Notice)", months: engine.result.standardRunwayMonths, date: engine.result.standardDepletionDate, color: .orange)
                            runwayKpi("Sprinter (Immediate)", months: engine.result.sprinterRunwayMonths, date: engine.result.sprinterDepletionDate, color: .green)
                        }
                        .frame(minWidth: 195, maxWidth: 235)

                        milestonesCard
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    HStack(spacing: 8) {
                        runwayKpi("Standard (Notice)", months: engine.result.standardRunwayMonths, date: engine.result.standardDepletionDate, color: .orange)
                        runwayKpi("Sprinter (Immediate)", months: engine.result.sprinterRunwayMonths, date: engine.result.sprinterDepletionDate, color: .green)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 5) {
                        Text("Life-Phase Timeline")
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
                                if bar.duration >= max(5, phaseMaxX * 0.12) {
                                    Text("\(Int(bar.duration))M")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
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

                        RuleMark(x: .value("Oct 28 FA", engine.result.faRefundMonthIndex))
                            .foregroundStyle(Color.purple.opacity(0.8))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                            .annotation(position: .top, alignment: .center, spacing: 4) {
                                Text("Oct 28 FA")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(.purple)
                                    .fixedSize()
                            }
                    }
                    .chartXScale(domain: 0...phaseMaxX)
                    .chartForegroundStyleScale([
                        "Salary/Notice": Color.blue,
                        "Waiting Period": Color.orange,
                        "ALG 1": Color.cyan,
                        "Privateer": Color.green
                    ])
                    .padding(.top, 14)
                    .frame(height: 162)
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
    }

    private var milestonesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MILESTONES")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            milestoneRow("ALG 1 ends", std: engine.result.standardAlg1EndDate, spr: engine.result.sprinterAlg1EndDate)
            milestoneRow("Cash depleted", std: engine.result.standardDepletionDate, spr: engine.result.sprinterDepletionDate)
            milestoneRow("Oct 2028 Bridge", std: engine.result.standardBridgeSafe ? "Safe" : "Shortfall", spr: engine.result.sprinterBridgeSafe ? "Safe" : "Shortfall")
            if abs(engine.input.realReturnPct) > 0.01 {
                Divider()
                HStack(spacing: 6) {
                    Text("Real Return / Inflation")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("Std: \(eur(engine.result.standardRealReturnImpactEur, showPlus: true))")
                        .font(.caption.bold())
                        .monospacedDigit()
                        .foregroundStyle(engine.result.standardRealReturnImpactEur >= 0 ? .green : .red)
                        .lineLimit(1)
                    Text("·").foregroundStyle(.secondary)
                    Text("Spr: \(eur(engine.result.sprinterRealReturnImpactEur, showPlus: true))")
                        .font(.caption.bold())
                        .monospacedDigit()
                        .foregroundStyle(engine.result.sprinterRealReturnImpactEur >= 0 ? .green : .red)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func runwayKpi(_ title: String, months: Double, date: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Text(months >= 72 ? "> 72 mo." : "\(Int(months)) mo.")
                .font(.title3.bold())
                .monospacedDigit()
                .foregroundStyle(color)
            Text("until \(date)").font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func milestoneRow(_ label: String, std: String, spr: String) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text("Std: \(std)")
                .font(.caption.bold())
                .foregroundStyle(.orange)
                .lineLimit(1)
            Text("·").foregroundStyle(.secondary)
            Text("Spr: \(spr)")
                .font(.caption.bold())
                .foregroundStyle(.green)
                .lineLimit(1)
        }
    }
}

// MARK: - Tab 5: Job-Switch (1-Way Synced From Inputs + iPad Option B Split)

struct JobSwitchTabView: View {
    @EnvironmentObject var engine: TaxEngineHost
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Binding var selectedInfoTopic: StatutoryTopic?

    private var isWide: Bool { horizontalSizeClass == .regular }

    private var paramColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: isWide ? 2 : 1)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isWide ? 12 : 10) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("PARAMETERS · SALARY SWITCH")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        if engine.result.isSwitchSyncedFromInputs {
                            Label("Synced from Inputs", systemImage: "arrow.triangle.2.circlepath")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.14))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                    }

                    LazyVGrid(columns: paramColumns, spacing: 12) {
                        if engine.result.isSwitchSyncedFromInputs {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text("New Annual Gross")
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Text(eur(engine.result.effectiveSwitchNewAnnualGross))
                                        .font(.subheadline.bold())
                                        .monospacedDigit()
                                        .foregroundStyle(.blue)
                                }
                                Text("\(eur(engine.input.newJobMonthlyGross))/mo × 12 · Old: \(eur(engine.input.altesMonatsgehalt * 12))/yr")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)

                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text("Pause Before Restart")
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Text("Std: \(engine.result.effectiveSwitchPauseStd) mo. · Spr: \(engine.result.effectiveSwitchPauseSpr) mo.")
                                        .font(.subheadline.bold())
                                        .monospacedDigit()
                                        .foregroundStyle(.blue)
                                }
                                Text("Calculated from 2027 exit & new job start month")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        } else {
                            CompactSliderRow(
                                title: "New Annual Gross",
                                subtitle: "Old: \(eur(engine.input.altesMonatsgehalt * 12)) / yr",
                                selectedInfoTopic: $selectedInfoTopic,
                                value: $engine.input.switchNewAnnualGross,
                                range: 25_000...240_000,
                                step: 2_500
                            )

                            Stepper(value: $engine.input.switchStartDelayMonths, in: 0...12) {
                                HStack {
                                    Text("Pause Before Restart")
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Text("\(engine.input.switchStartDelayMonths) mo.")
                                        .font(.subheadline.bold())
                                        .monospacedDigit()
                                }
                            }
                        }

                        CompactSliderRow(
                            title: "Annual Salary Growth (Symmetric)",
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.switchAnnualGrowthPct,
                            range: 0.0...6.0,
                            step: 0.5,
                            valueFormatter: { pct($0) }
                        )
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
                                "Standard Break-Even",
                                year: engine.result.breakEvenYearStandard,
                                dateLabel: engine.result.breakEvenDateStandard,
                                color: .orange
                            )
                            beCard(
                                "Sprinter Break-Even",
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
                            "Standard Break-Even",
                            year: engine.result.breakEvenYearStandard,
                            dateLabel: engine.result.breakEvenDateStandard,
                            color: .orange
                        )
                        beCard(
                            "Sprinter Break-Even",
                            year: engine.result.breakEvenYearSprinter,
                            dateLabel: engine.result.breakEvenDateSprinter,
                            color: .green
                        )
                    }
                }

                SwitchAreaChartCard(
                    points: engine.result.switchCurve,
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
        VStack(alignment: .leading, spacing: 8) {
            Text("MULTI-YEAR COMPARISON")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            switchRow("After 5 Years", std: engine.result.switchDeltaYear5Std, spr: engine.result.switchDeltaYear5Spr)
            switchRow("After 10 Years", std: engine.result.switchDeltaYear10Std, spr: engine.result.switchDeltaYear10Spr)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func beCard(_ title: String, year: Double?, dateLabel: String?, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(.secondary)
            Text(year.map { "\(dec1($0)) yrs" } ?? "> 15 yrs")
                .font(.title3.bold())
                .monospacedDigit()
                .foregroundStyle(color)
            Text(dateLabel.map { "0 € reached: \($0)" } ?? "Permanently ahead")
                .font(.caption2.weight(dateLabel == nil ? .regular : .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func switchRow(_ label: String, std: Double, spr: Double) -> some View {
        HStack(spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer(minLength: 4)
            Text("Std: \(eur(std, showPlus: true))").font(.caption.bold()).monospacedDigit().foregroundStyle(.orange).lineLimit(1)
            Text("·").foregroundStyle(.secondary)
            Text("Spr: \(eur(spr, showPlus: true))").font(.caption.bold()).monospacedDigit().foregroundStyle(.green).lineLimit(1)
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

    private var activePoint: DualSeriesPoint? {
        guard let selectedX else { return nil }
        return points.min(by: { abs($0.x - selectedX) < abs($1.x - selectedX) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Cash Balance Trajectory (€)")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Picker("", selection: $filter) {
                    ForEach(ChartStrategyFilter.allCases) { f in
                        Text(f.rawValue).tag(f)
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
            } else {
                Text("Tap & drag for monthly balances")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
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

                RuleMark(x: .value("Oct 28 FA", faMarkerX))
                    .foregroundStyle(Color.purple.opacity(0.8))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .annotation(position: .top, alignment: .center, spacing: 4) {
                        Text("Oct 28 FA")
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

            HStack(spacing: 12) {
                legendDot("Shared", color: .blue)
                legendDot("Sprinter ahead", color: .green)
                legendDot("Standard ahead", color: .orange)
                legendDot("Oct 28 FA", color: .purple)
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

// MARK: - Tailored Job-Switch Area Chart

struct SwitchAreaChartCard: View {
    let points: [DualSeriesPoint]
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
                Text("Cumulative Wealth Advantage (€)")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Picker("", selection: $filter) {
                    ForEach(ChartStrategyFilter.allCases) { f in
                        Text(f.rawValue).tag(f)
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
            } else {
                Text("Tap & drag for annual values")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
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

                RuleMark(x: .value("Oct 28 FA", 2.0))
                    .foregroundStyle(Color.purple.opacity(0.75))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

                if let pt = activePoint {
                    RuleMark(x: .value("Selected", pt.x))
                        .foregroundStyle(Color.primary.opacity(0.35))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                }

                if filter != .sprinter, let stdX = stdCrossX, stdX <= maxPlotYear {
                    PointMark(x: .value("Year", stdX), y: .value("Zero", 0))
                        .foregroundStyle(Color.orange)
                        .symbolSize(55)
                }
                if filter != .standard, let sprX = sprCrossX, sprX <= maxPlotYear {
                    PointMark(x: .value("Year", sprX), y: .value("Zero", 0))
                        .foregroundStyle(Color.green)
                        .symbolSize(55)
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
            .frame(height: 225)

            HStack(spacing: 12) {
                legendDot("Ahead", color: .teal)
                legendDot("Behind", color: .red)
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

// MARK: - Full Visual Multi-Page A4 PDF Report Generator (ImageRenderer + Swift Charts)

@MainActor
private enum VisualPDFReportGenerator {
    static let pageWidth: CGFloat = 595
    static let pageHeight: CGFloat = 842

    static func generate(input: SimulationInput, result: SimulationResult, options: PDFExportOptions) -> URL? {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US")
        dateFormatter.dateStyle = .medium
        let dateString = dateFormatter.string(from: Date())

        var pages: [AnyView] = []
        let totalPages = 4 + (options.includeReichweite ? 1 : 0) + (options.includeJobSwitch ? 1 : 0)

        pages.append(AnyView(
            PDFPageShell(title: "1. Inputs & 2027 Timeline", page: 1, total: totalPages, date: dateString) {
                PDFInputsPageContent(input: input, result: result)
            }
        ))
        pages.append(AnyView(
            PDFPageShell(title: "2. Tax Optimization (5 Levers)", page: 2, total: totalPages, date: dateString) {
                PDFTaxPageContent(input: input, result: result)
            }
        ))
        pages.append(AnyView(
            PDFPageShell(title: "3. Results 2027 / 2028 · Charts", page: 3, total: totalPages, date: dateString) {
                PDFResultsChartsPageContent(input: input, result: result)
            }
        ))
        pages.append(AnyView(
            PDFPageShell(title: "4. Results 2027 / 2028 · Detailed Tables", page: 4, total: totalPages, date: dateString) {
                PDFResultsTablesPageContent(input: input, result: result)
            }
        ))

        var pageNum = 4
        if options.includeReichweite {
            pageNum += 1
            pages.append(AnyView(
                PDFPageShell(title: "\(pageNum). Runway & Cash-Burn", page: pageNum, total: totalPages, date: dateString) {
                    PDFReichweitePageContent(input: input, result: result)
                }
            ))
        }
        if options.includeJobSwitch {
            pageNum += 1
            pages.append(AnyView(
                PDFPageShell(title: "\(pageNum). Job-Switch & Break-Even", page: pageNum, total: totalPages, date: dateString) {
                    PDFJobSwitchPageContent(input: input, result: result)
                }
            ))
        }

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
                    Text("SeverancePilot 2027 · Complete Analysis")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.blue)
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Date: \(date)")
                        .font(.system(size: 9))
                        .foregroundStyle(.gray)
                    Text("Page \(page) / \(total)")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.gray)
                }
            }
            Divider()

            content()

            Spacer(minLength: 4)

            Divider()
            Text("Disclaimer (§ 2 StBerG): Non-binding mathematical simulation based on 2027 German tax parameters (§ 32b & § 34 EStG). Not tax or legal advice.")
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
            PDFSectionBox(title: "Core Data & Severance") {
                pdfRow("Base Severance Gross", eur(input.bruttoAbfindung), bold: true)
                pdfRow("Old Monthly Gross", eur(input.altesMonatsgehalt))
                pdfRow("Exit Month 2027 · Notice Period", "Month \(input.payoutMonth2027)/2027 · \(input.fristMonate) mo.")
                pdfRow("Employer Reference Salary", "\(eur(result.effectiveAgFiktiv)) (\(result.isAgFiktivAutoDefault ? "Auto" : "Manual"))")
                pdfRow("Sprinter Option", input.turboEnabled ? "Active (\(String(format: "%.1fx", input.turboFaktor)) · Bonus \(eur(result.sprinterBonusGross, showPlus: true)))" : "Off", color: input.turboEnabled ? .orange : .gray)
                if input.turboEnabled {
                    pdfRow("ALG 1 Suspension (12 wks)", input.includeAlg1Loss ? "Deducted" : "Excluded")
                }
            }

            PDFSectionBox(title: "2027 Income, New Job & ALG 1 (§ 32b Progression)") {
                pdfRow("Old Employer in 2027", "\(result.oldJobMonths2027) mo. = \(eur(result.oldJobGross2027))")
                let newJobText = input.hasSyncedNewJob2027
                    ? "From month \(input.newJobStartMonth2027)/2027 (\(result.newJobMonths2027) mo. = \(eur(result.newJobGross2027)))"
                    : "No 2027 start month (Extra 2027: \(eur(result.newJobGross2027)))"
                pdfRow("New Job in 2027", newJobText)
                pdfRow("ALG 1 in 2027 (§ 32b)", result.alg1Months2027 > 0 ? "\(result.alg1Months2027) mo. = \(eur(result.alg1Ersatzleistung2027)) · Progression \(pct(result.progressionRatePct2027))" : "0 €", color: result.alg1Months2027 > 0 ? .cyan : .gray)
                if input.extraWerbungskosten2027 > 0 {
                    pdfRow("Extra Work Expenses (> 1,430 €)", "\(eur(input.extraWerbungskosten2027)) (Saves \(eur(result.werbungskostenSaved, showPlus: true)))", color: .green)
                }
                Divider()
                pdfRow("Total 2027 Salary Gross", eur(result.totalGross2027), bold: true)
                pdfRow("Estimated 2027 Net Salary", eur(result.netSalary2027), color: .green, bold: true)
            }

            PDFSectionBox(title: "Family, Tax Filing & Health Insurance") {
                pdfRow("Tax Filing Status", input.isSplitting ? "Joint Splitting (§ 32a Abs. 5)" : "Single Filing")
                if input.isSplitting {
                    pdfRow("Partner 2027 Gross", eur(input.partnerGehalt2027))
                    pdfRow("Splitting Impact on Severance", eur(result.splittingAdvantageEur, showPlus: true), color: result.splittingAdvantageEur >= 0 ? .green : .red, bold: true)
                }
                pdfRow("Child Allowances · ALG 1 Rate", "\(dec1(input.kinderZahl)) · \(Int(input.alg1SatzPct))%")
                pdfRow("Church Tax", input.churchRate > 0 ? "\(pct(input.churchRate * 100))\(input.churchTaxPartialRemission ? " (50% Remission: \(eur(result.churchTaxRemissionSaved, showPlus: true)))" : "")" : "0%")
                pdfRow("Pre-Exit Health Ins. · Add-on Rate", "\(input.preExitGkv.displayName) · \(pct(input.kvZusatzbeitragPct))")
            }
        }
    }
}

private struct PDFTaxPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    var body: some View {
        VStack(spacing: 10) {
            PDFSectionBox(title: "Tax Optimization Status & Sweet-Spots") {
                pdfRow("Optimization Active", input.taxOptimizationEnabled ? "Yes (Mode: \(input.solverMode.rawValue))" : "Disabled (all levers 0 €)", color: input.taxOptimizationEnabled ? .green : .gray, bold: true)
                pdfRow("Rürup Maximum Cap (§ 10 Abs. 3)", "\(eur(result.ruerupMaxCap)) (Remaining: \(eur(result.ruerupCapRemaining)))")
                pdfRow("Rürup Cash-Plus Sweet-Spot", eur(result.ruerupSweetSpot))
                pdfRow("PV-IAB Sweet-Spot (zvE → 0 €)", "\(eur(result.iabSweetSpotPurchase)) purchase")
                Divider()
                pdfRow("Total Tax & Discount Benefit From Levers", eur(result.totalLeverSavings, showPlus: true), color: .green, bold: true)
            }

            PDFSectionBox(title: "Breakdown of All 5 Tax Levers") {
                pdfRow("1. bAV Conversion (§ 3 Nr. 63)", "\(eur(result.solvedBav))  →  Immediate Savings \(eur(result.bavSavings, showPlus: true)) (\(pct(result.bavSavingsPct)))", color: result.solvedBav > 0 ? .blue : .gray)
                pdfRow("2. Rürup / Basic Pension (§ 10)", "\(eur(result.solvedRuerup))  →  Savings \(eur(result.ruerupSavings, showPlus: true)) (\(pct(result.ruerupSavingsPct)))", color: result.solvedRuerup > 0 ? .indigo : .gray)
                pdfRow("3. DRV Pension Buyback (V0210)", "\(eur(result.solvedDrv))  →  Savings \(eur(result.drvSavings, showPlus: true)) (\(pct(result.drvSavingsPct)))", color: result.solvedDrv > 0 ? .teal : .gray)
                pdfRow("4. PV Investment (50% IAB § 7g)", "\(eur(result.solvedPvPurchase))  →  Savings \(eur(result.iabSavings, showPlus: true)) (\(pct(result.iabSavingsPct)))", color: result.solvedPvPurchase > 0 ? .green : .gray)
                let kvBenefit = result.kvPrepayTaxSavings + result.kvPrepayDiscountEur
                pdfRow("5. Health/Care Prepayment (\(input.kvPrepayYears) yr. · § 10)", "\(eur(result.kvPrepayCashOut2027))  →  Benefit \(eur(kvBenefit, showPlus: true)) (\(pct(result.kvPrepayTotalBenefitPct)))", color: input.kvPrepayYears > 0 ? .mint : .gray)
            }

            if result.vorsorgeTotalBrutto > 0 {
                PDFSectionBox(title: "Locked Retirement Capital") {
                    pdfRow("Total Locked Retirement Capital (bAV + Rürup + DRV)", eur(result.vorsorgeTotalBrutto), color: .teal, bold: true)
                    pdfRow("Total Wealth End 2028 (Cash Liquidity + Retirement)", eur(result.endLiquidity2028 + result.vorsorgeTotalBrutto), bold: true)
                }
            }
        }
    }
}

private struct PDFResultsChartsPageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    private var barItems: [GrossToNetBarItem] {
        [
            GrossToNetBarItem(label: "Cash Gross", value: result.barBruttoVorSteuer, color: .gray),
            GrossToNetBarItem(label: "2027 Net", value: result.sofortNetto2027, color: .orange),
            GrossToNetBarItem(label: "Oct 28 FA", value: max(0, result.finanzamtRefundOct2028), color: .green),
            GrossToNetBarItem(label: "Cash Net", value: result.barNettoAbfindung, color: .blue)
        ]
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                pdfKpiBox("2027 Immediate Net", value: eur(result.sofortNetto2027), sub: "after payroll tax", color: .orange)
                pdfKpiBox("Oct 2028 FA Refund", value: eur(result.finanzamtRefundOct2028, showPlus: true), sub: "§ 34 & § 32b EStG", color: result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                pdfKpiBox("Cash Net Severance", value: eur(result.barNettoAbfindung), sub: "2027 Net + Oct 28 FA", color: .blue)
                pdfKpiBox("Cash Liquidity End 28", value: eur(result.endLiquidity2028), sub: "incl. 2027 net salary", color: .purple)
            }

            HStack(spacing: 8) {
                pdfDonutBox(
                    title: "1. Employer Payroll (2027)",
                    netLabel: "2027 Net",
                    netVal: max(0, result.sofortNetto2027),
                    taxLabel: "Payroll Tax",
                    taxVal: max(0, result.upfrontPayrollTax)
                )
                pdfDonutBox(
                    title: "2. Final Assessment (2028)",
                    netLabel: "Cash Net",
                    netVal: max(0, result.barNettoAbfindung),
                    taxLabel: "Final Tax",
                    taxVal: max(0, result.totalTaxFinal)
                )
            }

            PDFSectionBox(title: "Severance: Cash Gross → Cash Net") {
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
                PDFSectionBox(title: "Sprinter Net Bridge (Waterfall · Balance \(eur(result.sprinterNetGain, showPlus: true)))") {
                    Chart(result.waterfallSteps) { step in
                        BarMark(
                            xStart: .value("Start", step.start),
                            xEnd: .value("End", step.end),
                            y: .value("Item", step.label)
                        )
                        .foregroundStyle(step.isTotal ? (step.delta >= 0 ? Color.blue : Color.red) : (step.delta >= 0 ? Color.green : Color.orange))
                        .cornerRadius(3)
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
                    pdfRow("Cash Gross", eur(netVal + taxVal), bold: true)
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
            PDFSectionBox(title: "1. Employer Payroll Settlement (2027)") {
                pdfRow("Base Severance Gross", eur(input.bruttoAbfindung))
                if input.turboEnabled {
                    pdfRow("+ Sprinter Bonus Gross", eur(result.sprinterBonusGross, showPlus: true), color: .green)
                    pdfRow("= Effective Severance Gross", eur(result.effectiveAbfindung), bold: true)
                }
                if result.solvedBav > 0 {
                    pdfRow("− bAV Conversion (§ 3 Nr. 63)", eur(-result.solvedBav), color: .blue)
                }
                if result.solvedDrv > 0 {
                    pdfRow("− DRV Direct Payment (V0210)", eur(-result.solvedDrv), color: .teal)
                }
                pdfRow("= Cash Gross Before Tax", eur(result.barBruttoVorSteuer), bold: true)
                pdfRow("− Employer Payroll Tax (\(pct(result.upfrontTaxRatePct)))", eur(-result.upfrontPayrollTax), color: .red)
                Divider()
                pdfRow("= 2027 Immediate Net", eur(result.sofortNetto2027), color: .orange, bold: true)
            }

            PDFSectionBox(title: "2. Final Tax Assessment (2028, incl. § 34 & § 32b)") {
                pdfRow("Cash Gross Before Tax", eur(result.barBruttoVorSteuer))
                pdfRow("2027 Salary Gross (Old + New)", eur(result.totalGross2027))
                if result.alg1Months2027 > 0 {
                    pdfRow("ALG 1 2027 (§ 32b · \(pct(result.progressionRatePct2027)))", eur(result.alg1Ersatzleistung2027), color: .cyan)
                }
                if result.werbungskostenSaved > 0 {
                    pdfRow("Extra Work Expenses (> 1,430 €)", eur(-input.extraWerbungskosten2027), color: .green)
                }
                pdfRow("Final Severance Tax (§ 34 · \(pct(result.finalTaxRatePct)))", eur(-result.totalTaxFinal), color: result.totalTaxFinal >= 0 ? .red : .green)
                if result.churchTaxRemissionSaved > 0 {
                    pdfRow("Incl. 50% Church Tax Remission", eur(result.churchTaxRemissionSaved, showPlus: true), color: .green)
                }
                if input.kinderZahl > 0 {
                    pdfRow("Child Benefit (§ 31)", eur(result.kinderBenefitNet, showPlus: true), color: .green)
                }
                Divider()
                pdfRow("= Cash Net Severance", eur(result.barNettoAbfindung), color: .blue, bold: true)
                pdfRow("+ Oct 2028 FA Refund", eur(result.finanzamtRefundOct2028, showPlus: true), color: result.finanzamtRefundOct2028 >= 0 ? .green : .red, bold: true)
            }

            PDFSectionBox(title: "3. Hard Cash-Flow Timeline (2027 → End 2028)") {
                pdfRow("Cash-In: 2027 Immediate Net", eur(result.sofortNetto2027), bold: true)
                pdfRow("+ Cash-In: 2027 Net Salary", eur(result.netSalary2027, showPlus: true), color: .green)
                if result.alg1Ersatzleistung2027 > 0 {
                    pdfRow("+ Cash-In: ALG 1 in 2027 (\(result.alg1Months2027)m)", eur(result.alg1Ersatzleistung2027, showPlus: true), color: .cyan)
                }
                if result.solvedRuerup > 0 {
                    pdfRow("− Cash-Out: Rürup Contribution", eur(-result.solvedRuerup), color: .indigo)
                }
                if result.kvPrepayCashOut2027 > 0 {
                    pdfRow("− Cash-Out: KV Prepayment (\(input.kvPrepayYears) yr.)", eur(-result.kvPrepayCashOut2027), color: .mint)
                }
                if result.ruhensGkvTotal > 0 {
                    pdfRow("− Cash-Out: Voluntary GKV (Waiting Period)", eur(-result.ruhensGkvTotal), color: .red)
                }
                Divider()
                pdfRow("= BANK CASH on Dec 31, 2027", eur(result.kontoCashEnd2027), bold: true)
                pdfRow("+ Cash-In: Oct 2028 FA Refund", eur(result.finanzamtRefundOct2028, showPlus: true), color: result.finanzamtRefundOct2028 >= 0 ? .green : .red)
                Divider()
                pdfRow("= CASH LIQUIDITY End 2028", eur(result.endLiquidity2028), color: .purple, bold: true)
            }

            if result.vorsorgeTotalBrutto > 0 {
                PDFSectionBox(title: "4. Retirement Capital (Future · Gross Invested)") {
                    if result.solvedBav > 0 { pdfRow("bAV Conversion (§ 3 Nr. 63)", eur(result.solvedBav), color: .blue) }
                    if result.solvedRuerup > 0 { pdfRow("Rürup / Basic Pension (§ 10)", eur(result.solvedRuerup), color: .indigo) }
                    if result.solvedDrv > 0 { pdfRow("DRV Pension Buyback (V0210)", eur(result.solvedDrv), color: .teal) }
                    Divider()
                    pdfRow("= Total Retirement Gross", eur(result.vorsorgeTotalBrutto), color: .teal, bold: true)
                    pdfRow("Total Wealth End 28 (Cash + Retirement)", eur(result.endLiquidity2028 + result.vorsorgeTotalBrutto), bold: true)
                }
            }
        }
    }
}

private struct PDFReichweitePageContent: View {
    let input: SimulationInput
    let result: SimulationResult

    private var phaseMaxX: Double {
        let m = max(result.standardRunwayMonths, result.sprinterRunwayMonths, result.faRefundMonthIndex)
        return max(18, m * 1.45)
    }

    var body: some View {
        VStack(spacing: 9) {
            PDFSectionBox(title: "Parameters & Milestones") {
                pdfRow("Monthly Net Expenses · Day-0 Outflow", "\(eur(input.monthlyExpenses))/mo · \(eur(input.upfrontSpend2027))")
                pdfRow("ALG 1 Entitlement · Post-ALG 1 Health Ins.", "\(input.alg1ClaimMonths) mo. (\(Int(input.alg1SatzPct))%) · \(eur(result.effectivePostGkvMonthly))/mo")
                pdfRow("Real Return p.a. (After Tax)", pct(input.realReturnPct))
                Divider()
                pdfRow("Standard (Notice) vs. Sprinter (Immediate)", "Std: \(result.standardRunwayMonths >= 72 ? "> 72 mo." : "\(Int(result.standardRunwayMonths)) mo.") (\(result.standardDepletionDate))  ·  Spr: \(result.sprinterRunwayMonths >= 72 ? "> 72 mo." : "\(Int(result.sprinterRunwayMonths)) mo.") (\(result.sprinterDepletionDate))", bold: true)
                pdfRow("ALG 1 ends", "Std: \(result.standardAlg1EndDate)  ·  Spr: \(result.sprinterAlg1EndDate)")
                pdfRow("Oct 2028 Bridge", "Std: \(result.standardBridgeSafe ? "Safe" : "Shortfall")  ·  Spr: \(result.sprinterBridgeSafe ? "Safe" : "Shortfall")")
                if abs(input.realReturnPct) > 0.01 {
                    pdfRow("Real Return / Inflation Impact", "Std: \(eur(result.standardRealReturnImpactEur, showPlus: true))  ·  Spr: \(eur(result.sprinterRealReturnImpactEur, showPlus: true))", color: result.standardRealReturnImpactEur >= 0 ? .green : .red, bold: true)
                }
            }

            PDFSectionBox(title: "Life-Phase Timeline") {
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
                    RuleMark(x: .value("Oct 28 FA", result.faRefundMonthIndex))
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
                .frame(height: 135)
            }

            PDFSectionBox(title: "Cash Balance Trajectory (€) · Standard (Orange) vs. Sprinter (Green)") {
                Chart {
                    ForEach(result.runwayCurve) { pt in
                        LineMark(x: .value("Month", pt.x), y: .value("Standard", pt.standardVal), series: .value("L", "Std"))
                            .foregroundStyle(Color.orange)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                        LineMark(x: .value("Month", pt.x), y: .value("Sprinter", pt.sprinterVal), series: .value("L", "Spr"))
                            .foregroundStyle(Color.green)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    RuleMark(x: .value("Oct 28 FA", result.faRefundMonthIndex))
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
            PDFSectionBox(title: "Parameters & Break-Even Comparison") {
                pdfRow("Old vs. New Annual Gross", "\(eur(input.altesMonatsgehalt * 12))  →  \(eur(result.effectiveSwitchNewAnnualGross))\(result.isSwitchSyncedFromInputs ? " (Synced)" : "")")
                pdfRow("Pause Before Restart · Annual Growth", "Std: \(result.effectiveSwitchPauseStd) mo. / Spr: \(result.effectiveSwitchPauseSpr) mo. · \(pct(input.switchAnnualGrowthPct))")
                Divider()
                let stdBe = result.breakEvenYearStandard.map { "\(dec1($0)) yrs (\(result.breakEvenDateStandard ?? ""))" } ?? "> 15 yrs (permanently ahead)"
                let sprBe = result.breakEvenYearSprinter.map { "\(dec1($0)) yrs (\(result.breakEvenDateSprinter ?? ""))" } ?? "> 15 yrs (permanently ahead)"
                pdfRow("Standard Break-Even", stdBe, color: .orange, bold: true)
                pdfRow("Sprinter Break-Even", sprBe, color: .green, bold: true)
                pdfRow("Wealth Advantage After 5 Years", "Std: \(eur(result.switchDeltaYear5Std, showPlus: true))  ·  Spr: \(eur(result.switchDeltaYear5Spr, showPlus: true))")
                pdfRow("Wealth Advantage After 10 Years", "Std: \(eur(result.switchDeltaYear10Std, showPlus: true))  ·  Spr: \(eur(result.switchDeltaYear10Spr, showPlus: true))")
            }

            PDFSectionBox(title: "Cumulative Wealth Advantage (€) · Standard (Orange) vs. Sprinter (Green)") {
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
                    RuleMark(x: .value("Oct 28 FA", 2.0))
                        .foregroundStyle(Color.purple.opacity(0.75))
                        .lineStyle(StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                }
                .chartXScale(domain: 0...maxPlotYear)
                .frame(height: 310)
            }
        }
    }
}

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
