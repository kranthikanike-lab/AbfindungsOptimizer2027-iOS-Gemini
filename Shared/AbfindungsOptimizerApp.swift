import SwiftUI
import Charts
import UIKit

// MARK: - App Config (Guideline 2.1 Safe Free v1.0 Flag)

enum AppConfig {
    /// Set to `false` for Free v1.0 App Store submission (Tax, Runway, Switch show full-color bilingual Guide tabs).
    /// Flip to `true` to activate all 5 full interactive Pro modules (including movable 5-lever stack, Option A chart, 5-lever Auto-Solver, Runway & Switch simulators).
    static let enableProModules: Bool = True
    static let appVersion: String = "v27.3.0-Pro"
}

// MARK: - Domain Enums

enum PreExitGkvStatus: String, CaseIterable, Identifiable, Codable {
    case pflicht = "Pflicht GKV"
    case freiwillig = "Freiwillig GKV"
    case pkv = "Privat (PKV)"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pflicht: return L("Pflicht GKV", "Mandatory GKV")
        case .freiwillig: return L("Freiwillig GKV", "Voluntary GKV")
        case .pkv: return L("Privat (PKV)", "Private (PKV)")
        }
    }

    var canPrepayKV: Bool {
        self == .freiwillig || self == .pkv
    }

    var canUseSkonto: Bool {
        self == .pkv
    }
}

enum PostAlg1GkvMode: String, CaseIterable, Identifiable, Codable {
    case mindestbeitrag = "Mindestbeitrag"
    case familienversicherung = "Familie"
    case individuell = "Individuell"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mindestbeitrag: return L("Mindest (~280 €)", "Minimum (~€280)")
        case .familienversicherung: return L("Familie (0 €)", "Family (€0)")
        case .individuell: return L("Individuell", "Custom")
        }
    }
}

enum TaxLeverKind: String, CaseIterable, Identifiable, Codable, Hashable {
    case bav = "bav"
    case drv = "drv"
    case kvPrepay = "kvPrepay"
    case ruerup = "ruerup"
    case pvIab = "pvIab"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bav: return L("bAV (§ 3 Nr. 63)", "bAV (§ 3 No. 63)")
        case .drv: return L("DRV V0210 (§ 187a)", "DRV V0210 (§ 187a)")
        case .kvPrepay: return L("KV/PV-Vorauszahlung (§ 10)", "KV/PV Prepayment (§ 10)")
        case .ruerup: return L("Rürup / Basisrente (§ 10)", "Rürup Pension (§ 10)")
        case .pvIab: return L("PV-IAB (§ 7g EStG)", "Solar PV-IAB (§ 7g)")
        }
    }

    var shortLabel: String {
        switch self {
        case .bav: return "bAV"
        case .drv: return "DRV"
        case .kvPrepay: return L("KV/PV", "KV/PV")
        case .ruerup: return "Rürup"
        case .pvIab: return "PV-IAB"
        }
    }

    var infoTopic: StatutoryTopic {
        switch self {
        case .bav: return .bav63
        case .drv: return .drvV0210
        case .kvPrepay: return .kvPrepayment10
        case .ruerup: return .ruerup10
        case .pvIab: return .pvIab7g
        }
    }
}

enum SolverMode: String, CaseIterable, Identifiable, Codable {
    case manual = "manual"
    case liquidity = "liquidity"
    case optimal = "optimal"
    case full = "full"
    case custom = "custom"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .manual: return L("Manuell", "Manual")
        case .liquidity: return L("Liquiditäts-Fokus", "Liquidity Focus")
        case .optimal: return L("Optimal-Netto", "Balanced Net")
        case .full: return L("Voll-Optimierung", "Max Tax Shield")
        case .custom: return L("Eigene Priorität", "Custom Priority")
        }
    }

    var subtitle: String {
        switch self {
        case .manual:
            return L("Regler frei einstellen", "Adjust sliders freely")
        case .liquidity:
            return L("Max. Cash, keine Rentenbindung (KV/PV → Rürup Sweet-Spot)", "Max bank cash, zero lock-up (KV/PV → Rürup sweet-spot)")
        case .optimal:
            return L("bAV → DRV → KV/PV → Rürup (ohne PV-IAB)", "bAV → DRV → KV/PV → Rürup (no PV-IAB)")
        case .full:
            return L("Volle Abschirmung inkl. bis 3 J. KV/PV & PV-IAB", "Full shield incl. up to 3 yrs KV/PV & PV-IAB")
        case .custom:
            return L("Folgt exakt der Reihenfolge Ihrer 5 Karten (#1 → #5)", "Follows your exact 5-card order (#1 → #5)")
        }
    }
}

// MARK: - Simulation Input

struct SimulationInput: Codable, Equatable {
    // Section A: Basis & Severance
    var altesMonatsgehalt: Double = 8_333
    var fristMonate: Int = 5
    var austrittMonat2027: Int = 4 // 1...12
    var bruttoAbfindung: Double = 120_000
    var agFiktivGehalt: Double = 0 // 0 = smart auto-default
    var extraWerbungskosten: Double = 0 // > 1.430 €
    var newJobStartMonth2027: Int = 0 // 0 = none, 2...12 = Feb..Dec 2027
    var newJobMonthlyGross2027: Double = 6_500
    var receiveAlg1In2027: Bool = true
    var kvZusatzbeitragPct: Double = 2.5
    var preExitGkv: PreExitGkvStatus = .pflicht
    var isSplitting: Bool = false
    var partnerGehalt2027: Double = 0
    var kinderZahl: Double = 0.0 // 0.0 ... 3.0 step 0.5
    var churchRate: Double = 0.0 // 0, 8, 9
    var churchTaxRemission50: Bool = false

    // Sprinter Option
    var turboEnabled: Bool = false
    var turboFaktor: Double = 1.5
    var includeAlg1Loss: Bool = true

    // Section B: 5 Tax Optimization Levers
    var taxOptimizationEnabled: Bool = false
    var solverMode: SolverMode = .manual
    var leverOrder: [TaxLeverKind] = [.bav, .drv, .kvPrepay, .ruerup, .pvIab]
    var bavAmount: Double = 0
    var drvV0210Amount: Double = 0
    var ruerupAmount: Double = 0
    var pvIabPurchase: Double = 0
    var kvPrepayYears: Int = 0 // 0, 1, 2, 3
    var kvPrepayMonthlyRate: Double = 950
    var pkvSkontoPct: Double = 3.0 // 0.0 ... 4.0 (active only for PKV)

    // Section C: Runway
    var monthlyExpenses: Double = 3_500
    var alg1ClaimMonths: Int = 12
    var upfrontSpend2027: Double = 0
    var postAlg1GkvMode: PostAlg1GkvMode = .mindestbeitrag
    var customPostGkvMonthly: Double = 280
    var realReturnPct: Double = 2.0

    // Section D: Job-Switch (manual fallback when newJobStartMonth2027 == 0)
    var manualNewJobGrossAnnual: Double = 72_000
    var manualPauseMonths: Int = 6
    var salaryGrowthPct: Double = 2.0
}

// MARK: - Result Models

struct WaterfallItem: Identifiable {
    let id = UUID()
    let label: String
    let delta: Double
    let isPositive: Bool
}

struct LeverTaxSavingBar: Identifiable {
    let id: TaxLeverKind
    let lever: TaxLeverKind
    let spendEur: Double
    let upfront2027Eur: Double
    let refund2028Eur: Double
    let skontoEur: Double

    var totalTaxSaved: Double { upfront2027Eur + refund2028Eur }
    var effectiveReturnPct: Double {
        guard spendEur > 1 else { return 0 }
        return (totalTaxSaved + skontoEur) / spendEur * 100.0
    }
}

struct RunwayPoint: Identifiable {
    let id: Int
    let month: Int
    let standardCash: Double
    let sprinterCash: Double
}

struct RunwayPhase: Identifiable {
    let id = UUID()
    let strategy: String
    let name: String
    let start: Double
    let duration: Double
    let color: Color
}

struct SwitchPoint: Identifiable {
    let id: Int
    let year: Int
    let deltaStandard: Double
    let deltaSprinter: Double
}

struct SimulationResult {
    // Core KPIs
    var effectiveBruttoAbfindung: Double = 0
    var sprinterBonusGross: Double = 0
    var altAgGross2027: Double = 0
    var neuJobGross2027: Double = 0
    var alg1Total2027: Double = 0
    var alg1MonthlyNet: Double = 0

    // Tax & Cash Flow
    var upfrontTax2027: Double = 0
    var sofortNetto2027: Double = 0
    var finalTaxOnAbfindung: Double = 0
    var churchTaxSavedByRemission: Double = 0
    var finanzamtRefundOct2028: Double = 0
    var optimalNettoTotal: Double = 0
    var bankCashEnd2027: Double = 0
    var bankCashEnd2028: Double = 0
    var lockedRetirementCapital: Double = 0

    // Active Levers
    var effBav: Double = 0
    var effDrv: Double = 0
    var effRuerup: Double = 0
    var effPvIab: Double = 0
    var effKvYears: Int = 0
    var kvPrepayGrossCost: Double = 0
    var kvPrepaySkontoEur: Double = 0
    var kvPrepayCashOut2027: Double = 0
    var kvPrepayDeductible: Double = 0

    // Lever Attribution (Option A Stacked Chart)
    var leverBars: [LeverTaxSavingBar] = []

    // Caps & Splitting
    var ruerupCapRemaining: Double = 0
    var baseZveBeforeLevers: Double = 0
    var baseZveAfterLevers: Double = 0
    var splittingAdvantageEur: Double = 0
    var partnerSplittingBreakEvenMax: Double = 0

    // Sprinter & Waterfall
    var ruhenszeitMonths: Int = 0
    var sperrzeitMonths: Double = 0
    var ruhensGkvTotal: Double = 0
    var waterfall: [WaterfallItem] = []

    // Runway
    var effectivePostGkvMonthly: Double = 280
    var standardRunwayMonths: Int = 0
    var sprinterRunwayMonths: Int = 0
    var runwayPoints: [RunwayPoint] = []
    var runwayPhases: [RunwayPhase] = []
    var realReturnCumulativeImpact: Double = 0

    // Job-Switch
    var syncedNewAnnualGross: Double = 72_000
    var syncedPauseStandard: Int = 6
    var syncedPauseSprinter: Int = 6
    var isJobSwitchSynced: Bool = false
    var switchPoints: [SwitchPoint] = []
    var breakEvenYearStandard: Int = -1
    var breakEvenYearSprinter: Int = -1
}

// MARK: - 2027 Statutory Tax Engine & 5-Lever Auto-Solver

@Observable
final class TaxEngineHost {
    private static let storageKey = "abfindungspilot_input_v27_3_0"

    var input: SimulationInput {
        didSet {
            guard !isInternalUpdate else { return }
            enforceGuardrails()
            saveInput()
            recalculate()
        }
    }

    private(set) var result = SimulationResult()
    private var isInternalUpdate = false

    // 2027 Statutory Constants
    static let b1Single: Double = 12_564
    static let b2Single: Double = 18_000
    static let b3Single: Double = 70_600
    static let b4Single: Double = 285_000
    static let soliFreigrenzeSingle: Double = 19_450
    static let anPauschbetrag: Double = 1_430
    static let bbgRvAnnual: Double = 106_200
    static let bbgKvAnnual: Double = 76_500
    static let kfbFull: Double = 10_056
    static let kindergeldFull: Double = 3_204
    static let bavMaxCap: Double = 50_976
    static let ruerupMaxSingle: Double = 32_308

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(SimulationInput.self, from: data) {
            self.input = decoded
        } else {
            self.input = SimulationInput()
        }
        enforceGuardrails()
        recalculate()
    }

    func resetToDefaults() {
        isInternalUpdate = true
        input = SimulationInput()
        isInternalUpdate = false
        saveInput()
        recalculate()
    }

    private func saveInput() {
        if let data = try? JSONEncoder().encode(input) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    private func enforceGuardrails() {
        isInternalUpdate = true
        defer { isInternalUpdate = false }

        // Ensure all 5 levers exist in leverOrder
        let missing = TaxLeverKind.allCases.filter { !input.leverOrder.contains($0) }
        if !missing.isEmpty {
            input.leverOrder.append(contentsOf: missing)
        }

        // Pflicht GKV cannot prepay KV/PV
        if !input.preExitGkv.canPrepayKV {
            input.kvPrepayYears = 0
        }

        // Skonto active only for PKV
        if !input.preExitGkv.canUseSkonto {
            input.pkvSkontoPct = 0.0
        } else if input.pkvSkontoPct == 0.0 {
            input.pkvSkontoPct = 3.0
        }

        // Hard reset levers if Tax Optimization disabled or Pro modules disabled
        if !AppConfig.enableProModules || !input.taxOptimizationEnabled {
            input.bavAmount = 0
            input.drvV0210Amount = 0
            input.ruerupAmount = 0
            input.pvIabPurchase = 0
            input.kvPrepayYears = 0
            input.solverMode = .manual
        }

        // Disable church tax remission if church rate is 0%
        if input.churchRate == 0 {
            input.churchTaxRemission50 = false
        }
    }

    func moveLever(_ lever: TaxLeverKind, direction: Int) {
        guard let idx = input.leverOrder.firstIndex(of: lever) else { return }
        let target = idx + direction
        guard target >= 0 && target < input.leverOrder.count else { return }
        input.leverOrder.swapAt(idx, target)
        if input.solverMode == .custom {
            applySolver(mode: .custom)
        }
    }

    func moveLevers(from source: IndexSet, to destination: Int) {
        input.leverOrder.move(fromOffsets: source, toOffset: destination)
        if input.solverMode == .custom {
            applySolver(mode: .custom)
        }
    }

    // MARK: - 5-Lever Auto-Solver

    func applySolver(mode: SolverMode) {
        guard AppConfig.enableProModules && input.taxOptimizationEnabled else { return }
        isInternalUpdate = true
        input.solverMode = mode

        if mode == .manual {
            isInternalUpdate = false
            saveInput()
            recalculate()
            return
        }

        let ctx = computeBaseContext(for: input)
        let grossAbf = ctx.effectiveBruttoAbfindung
        let ruerupCap = ctx.ruerupCapRemaining
        let kvEligible = input.preExitGkv.canPrepayKV
        let kvDeductiblePerYear = kvDeductibleAnnual(for: input)
        let baseZve = max(0, ctx.rawBaseBeforeLevers)

        var sBav: Double = 0
        var sDrv: Double = 0
        var sKvYears: Int = 0
        var sRuerup: Double = 0
        var sPvPurchase: Double = 0

        func bestKvYears(for targetDeduction: Double, allowFull3Years: Bool) -> Int {
            guard kvEligible && kvDeductiblePerYear > 100 else { return 0 }
            if allowFull3Years { return 3 }
            if targetDeduction <= 0 { return 0 }
            let needed = Int(ceil(targetDeduction / kvDeductiblePerYear))
            return min(3, max(1, needed))
        }

        switch mode {
        case .manual:
            break

        case .liquidity:
            // Max bank cash, zero retirement lock-up: bAV/DRV/IAB = 0.
            // KV/PV first (if eligible) to bring zvE_Basis -> 0 without locking funds until 63/67, then Rürup only for remaining sweet-spot.
            var remZve = baseZve
            if kvEligible && remZve > 0 {
                let floorYears = min(3, Int(floor(remZve / max(1, kvDeductiblePerYear))))
                sKvYears = floorYears > 0 ? floorYears : (remZve >= kvDeductiblePerYear * 0.65 ? 1 : 0)
                remZve = max(0, remZve - Double(sKvYears) * kvDeductiblePerYear)
            }
            if remZve > 0 {
                sRuerup = min(ruerupCap, roundTo500(remZve))
            }

        case .optimal:
            // Balanced: bAV -> DRV -> KV/PV -> Rürup. No PV-IAB.
            sBav = min(Self.bavMaxCap, roundTo500(grossAbf * 0.25))
            sDrv = 0
            var remZve = baseZve
            if kvEligible && remZve > 0 {
                sKvYears = bestKvYears(for: remZve, allowFull3Years: false)
                remZve = max(0, remZve - Double(sKvYears) * kvDeductiblePerYear)
            }
            if remZve > 0 {
                sRuerup = min(ruerupCap, roundTo500(remZve))
            }
            sPvPurchase = 0

        case .full:
            // Maximum Tax Shield: bAV -> DRV -> KV/PV (up to 3 yrs if eligible) -> Rürup (up to cap) -> PV-IAB
            sBav = min(Self.bavMaxCap, roundTo500(grossAbf * 0.35))
            let remAbfAfterBav = max(0, grossAbf - sBav)
            sDrv = min(60_000, roundTo500(remAbfAfterBav * 0.20))
            var remZve = baseZve
            if kvEligible {
                sKvYears = bestKvYears(for: remZve, allowFull3Years: true)
                remZve = max(0, remZve - Double(sKvYears) * kvDeductiblePerYear)
            }
            sRuerup = roundTo500(ruerupCap)
            remZve = max(0, remZve - sRuerup)
            let taxableAbfLeft = max(0, grossAbf - sBav - sDrv * 0.5)
            let desiredIabDeduction = min(200_000, max(0, remZve + taxableAbfLeft * 0.35))
            sPvPurchase = min(400_000, roundTo1000(desiredIabDeduction * 2.0))

        case .custom:
            // Strictly follows user's movable 5-card order (#1 -> #5)
            var remAbf = grossAbf
            var remZve = baseZve
            for lever in input.leverOrder {
                switch lever {
                case .bav:
                    let alloc = min(Self.bavMaxCap, roundTo500(remAbf * 0.30))
                    sBav = alloc
                    remAbf = max(0, remAbf - alloc)
                case .drv:
                    let alloc = min(60_000, roundTo500(remAbf * 0.25))
                    sDrv = alloc
                    remAbf = max(0, remAbf - alloc * 0.5)
                case .kvPrepay:
                    if kvEligible && remZve > 0 {
                        sKvYears = bestKvYears(for: remZve, allowFull3Years: false)
                        remZve = max(0, remZve - Double(sKvYears) * kvDeductiblePerYear)
                    }
                case .ruerup:
                    if remZve > 0 {
                        let alloc = min(ruerupCap, roundTo500(remZve))
                        sRuerup = alloc
                        remZve = max(0, remZve - alloc)
                    }
                case .pvIab:
                    if remZve > 0 {
                        let purchase = min(400_000, roundTo1000(remZve * 2.0))
                        sPvPurchase = purchase
                        remZve = max(0, remZve - purchase * 0.5)
                    }
                }
            }
        }

        input.bavAmount = sBav
        input.drvV0210Amount = sDrv
        input.kvPrepayYears = sKvYears
        input.ruerupAmount = sRuerup
        input.pvIabPurchase = sPvPurchase

        isInternalUpdate = false
        saveInput()
        recalculate()
    }

    // MARK: - Core Tax Tariff (§ 32a EStG 2027)

    private func calcSingleTariff2027(_ zve: Double) -> Double {
        let x = floor(max(0, zve))
        if x <= Self.b1Single { return 0 }
        if x <= Self.b2Single {
            let y = (x - Self.b1Single) / 10_000.0
            return floor((919.8 * y + 1_400.0) * y)
        }
        if x <= Self.b3Single {
            let z = (x - Self.b2Single) / 10_000.0
            let taxAtB2 = floor((919.8 * ((Self.b2Single - Self.b1Single) / 10_000.0) + 1_400.0) * ((Self.b2Single - Self.b1Single) / 10_000.0))
            return floor((171.1 * z + 2_400.0) * z + taxAtB2)
        }
        if x <= Self.b4Single {
            return floor(0.42 * x - 11_261.23)
        }
        return floor(0.45 * x - 19_811.23)
    }

    private func calcIncomeTax(zve: Double, isSplitting: Bool) -> Double {
        if isSplitting {
            return 2.0 * calcSingleTariff2027(zve / 2.0)
        }
        return calcSingleTariff2027(zve)
    }

    private func calcSoli(est: Double, isSplitting: Bool) -> Double {
        let fg = isSplitting ? Self.soliFreigrenzeSingle * 2.0 : Self.soliFreigrenzeSingle
        if est <= fg { return 0 }
        return min((est - fg) * 0.119, est * 0.055)
    }

    private func calcTotalTaxWithKinder(
        rawBaseZve: Double,
        abfindung: Double,
        progressionIncome: Double,
        isSplitting: Bool,
        churchRate: Double,
        kinderZahl: Double
    ) -> (est: Double, soli: Double, church: Double, totalTax: Double, abfChurch: Double) {
        let effBase: Double
        let effAbf: Double
        if rawBaseZve < 0 {
            effBase = 0
            effAbf = max(0, abfindung + rawBaseZve)
        } else {
            effBase = rawBaseZve
            effAbf = max(0, abfindung)
        }

        func estWithProgression(base: Double, extra: Double) -> Double {
            let totalNoAbf = base + progressionIncome
            let estBaseNoProg: Double
            if base > 0 && progressionIncome > 0 {
                let rate = calcIncomeTax(zve: totalNoAbf, isSplitting: isSplitting) / max(1, totalNoAbf)
                estBaseNoProg = floor(base * rate)
            } else {
                estBaseNoProg = calcIncomeTax(zve: base, isSplitting: isSplitting)
            }
            if extra <= 0 { return estBaseNoProg }
            let oneFifth = extra / 5.0
            let withFifthBase = base + oneFifth
            let estWithFifth: Double
            if progressionIncome > 0 {
                let tot = withFifthBase + progressionIncome
                let rate = calcIncomeTax(zve: tot, isSplitting: isSplitting) / max(1, tot)
                estWithFifth = floor(withFifthBase * rate)
            } else {
                estWithFifth = calcIncomeTax(zve: withFifthBase, isSplitting: isSplitting)
            }
            let fifthDiff = max(0, estWithFifth - estBaseNoProg)
            return estBaseNoProg + 5.0 * fifthDiff
        }

        let kfbTotal = kinderZahl * Self.kfbFull
        let kindergeldTotal = kinderZahl * Self.kindergeldFull

        let estWithoutKfb = estWithProgression(base: effBase, extra: effAbf)
        let estWithKfb = estWithProgression(base: max(0, effBase - kfbTotal), extra: effAbf)
        let kfbBenefit = estWithoutKfb - estWithKfb

        let finalEst: Double
        if kinderZahl > 0 && kfbBenefit > kindergeldTotal {
            finalEst = estWithKfb + kindergeldTotal
        } else {
            finalEst = estWithoutKfb
        }

        let estForAnnex = estWithKfb
        let soli = calcSoli(est: estForAnnex, isSplitting: isSplitting)
        let church = estForAnnex * (churchRate / 100.0)

        let estBaseAnnex = estWithProgression(base: max(0, effBase - kfbTotal), extra: 0)
        let abfChurch = max(0, estForAnnex - estBaseAnnex) * (churchRate / 100.0)

        return (finalEst, soli, church, finalEst + soli + church, abfChurch)
    }

    private func employeeSocialAndZve(gross: Double, kinderZahl: Double, extraWk: Double = 0) -> (rvAn: Double, rvCombined: Double, kvPvAn: Double, zve: Double) {
        let g = max(0, gross)
        let rvBase = min(g, Self.bbgRvAnnual)
        let kvBase = min(g, Self.bbgKvAnnual)
        let rvAn = rvBase * 0.093
        let rvCombined = rvBase * 0.186
        let pvAnRate = kinderZahl > 0 ? 0.018 : 0.024
        let kvAnRate = 0.073 + (input.kvZusatzbeitragPct / 200.0)
        let kvPvAn = kvBase * (kvAnRate + pvAnRate)
        let wk = min(g, Self.anPauschbetrag) + max(0, extraWk)
        let zve = max(0, g - wk - rvAn - kvPvAn)
        return (rvAn, rvCombined, kvPvAn, zve)
    }

    private func kvDeductibleAnnual(for inp: SimulationInput) -> Double {
        guard inp.preExitGkv.canPrepayKV else { return 0 }
        let annual = inp.kvPrepayMonthlyRate * 12.0
        switch inp.preExitGkv {
        case .pflicht: return 0
        case .freiwillig: return annual * 0.96
        case .pkv: return annual * 0.80
        }
    }

    private struct BaseContext {
        let effectiveBruttoAbfindung: Double
        let sprinterBonusGross: Double
        let altAgGross2027: Double
        let neuJobGross2027: Double
        let alg1Total2027: Double
        let alg1MonthlyNet: Double
        let ruhenszeitMonths: Int
        let sperrzeitMonths: Double
        let ruhensGkvTotal: Double
        let ownBaseBeforeLevers: Double
        let partnerZve: Double
        let rawBaseBeforeLevers: Double
        let ruerupCapRemaining: Double
    }

    private func computeBaseContext(for inp: SimulationInput) -> BaseContext {
        let sprinterSavedMonths = inp.turboEnabled ? max(0, inp.fristMonate) : 0
        let sprinterBonus = Double(sprinterSavedMonths) * inp.altesMonatsgehalt * inp.turboFaktor
        let effAbf = inp.bruttoAbfindung + sprinterBonus

        let standardExitMonth = min(12, max(1, inp.austrittMonat2027))
        let effectiveExitMonth = inp.turboEnabled ? max(1, standardExitMonth - sprinterSavedMonths) : standardExitMonth
        let altAgGross = Double(effectiveExitMonth) * inp.altesMonatsgehalt

        let ruhensMonths = inp.turboEnabled ? min(sprinterSavedMonths, 6) : 0
        let sperrMonths = (inp.turboEnabled && inp.includeAlg1Loss) ? (12.0 / 4.333) : 0.0

        let freeGkvMonth = (inp.preExitGkv == .pflicht) ? 1 : 0
        let payableRuhensMonths = max(0, ruhensMonths - freeGkvMonth)
        let monthlyMaxGkv = (Self.bbgKvAnnual / 12.0) * (0.146 + inp.kvZusatzbeitragPct / 100.0 + 0.036)
        let ruhensGkv = Double(payableRuhensMonths) * monthlyMaxGkv

        let algBase = min(inp.altesMonatsgehalt, Self.bbgRvAnnual / 12.0)
        let algNetEst = algBase * 0.62
        let algRate = inp.kinderZahl > 0 ? 0.67 : 0.60
        let algMonthly = algNetEst * algRate

        let newJobStart = inp.newJobStartMonth2027
        var neuJobMonths2027 = 0
        if newJobStart >= 2 && newJobStart <= 12 && newJobStart > effectiveExitMonth {
            neuJobMonths2027 = 12 - newJobStart + 1
        }
        let neuJobGross = Double(neuJobMonths2027) * inp.newJobMonthlyGross2027

        var alg1Months2027 = 0.0
        if inp.receiveAlg1In2027 {
            let gapEnd = (neuJobMonths2027 > 0) ? (newJobStart - 1) : 12
            let gapMonths = max(0, gapEnd - effectiveExitMonth)
            let waitMonths = max(Double(ruhensMonths), sperrMonths)
            alg1Months2027 = max(0, Double(gapMonths) - waitMonths)
        }
        let alg1Total2027 = alg1Months2027 * algMonthly

        let totalOwnGross = altAgGross + neuJobGross
        let emp = employeeSocialAndZve(gross: totalOwnGross, kinderZahl: inp.kinderZahl, extraWk: inp.extraWerbungskosten)
        let partner = inp.isSplitting ? employeeSocialAndZve(gross: inp.partnerGehalt2027, kinderZahl: inp.kinderZahl) : (rvAn: 0.0, rvCombined: 0.0, kvPvAn: 0.0, zve: 0.0)

        let ownBase = emp.zve - ruhensGkv
        let rawBase = ownBase + partner.zve

        let ruerupMax = inp.isSplitting ? Self.ruerupMaxSingle * 2.0 : Self.ruerupMaxSingle
        let ruerupRemaining = max(0, ruerupMax - emp.rvCombined - partner.rvCombined)

        return BaseContext(
            effectiveBruttoAbfindung: effAbf,
            sprinterBonusGross: sprinterBonus,
            altAgGross2027: altAgGross,
            neuJobGross2027: neuJobGross,
            alg1Total2027: alg1Total2027,
            alg1MonthlyNet: algMonthly,
            ruhenszeitMonths: ruhensMonths,
            sperrzeitMonths: sperrMonths,
            ruhensGkvTotal: ruhensGkv,
            ownBaseBeforeLevers: ownBase,
            partnerZve: partner.zve,
            rawBaseBeforeLevers: rawBase,
            ruerupCapRemaining: ruerupRemaining
        )
    }

    // MARK: - Full Recalculation

    func recalculate() {
        var r = SimulationResult()
        let ctx = computeBaseContext(for: input)

        r.effectiveBruttoAbfindung = ctx.effectiveBruttoAbfindung
        r.sprinterBonusGross = ctx.sprinterBonusGross
        r.altAgGross2027 = ctx.altAgGross2027
        r.neuJobGross2027 = ctx.neuJobGross2027
        r.alg1Total2027 = ctx.alg1Total2027
        r.alg1MonthlyNet = ctx.alg1MonthlyNet
        r.ruhenszeitMonths = ctx.ruhenszeitMonths
        r.sperrzeitMonths = ctx.sperrzeitMonths
        r.ruhensGkvTotal = ctx.ruhensGkvTotal
        r.ruerupCapRemaining = ctx.ruerupCapRemaining
        r.baseZveBeforeLevers = ctx.rawBaseBeforeLevers

        let activeTax = AppConfig.enableProModules && input.taxOptimizationEnabled
        let effBav = activeTax ? min(input.bavAmount, min(Self.bavMaxCap, ctx.effectiveBruttoAbfindung)) : 0
        let effDrv = activeTax ? min(input.drvV0210Amount, max(0, ctx.effectiveBruttoAbfindung - effBav)) : 0
        let effRuerup = activeTax ? min(input.ruerupAmount, ctx.ruerupCapRemaining) : 0
        let effPv = activeTax ? min(input.pvIabPurchase, 400_000) : 0
        let effKvYears = (activeTax && input.preExitGkv.canPrepayKV) ? max(0, min(3, input.kvPrepayYears)) : 0

        let kvGross = Double(effKvYears) * input.kvPrepayMonthlyRate * 12.0
        let kvSkontoPct = input.preExitGkv.canUseSkonto ? input.pkvSkontoPct : 0.0
        let kvSkontoEur = kvGross * (kvSkontoPct / 100.0)
        let kvCashOut = kvGross - kvSkontoEur
        let kvDeductible = Double(effKvYears) * kvDeductibleAnnual(for: input)

        r.effBav = effBav
        r.effDrv = effDrv
        r.effRuerup = effRuerup
        r.effPvIab = effPv
        r.effKvYears = effKvYears
        r.kvPrepayGrossCost = kvGross
        r.kvPrepaySkontoEur = kvSkontoEur
        r.kvPrepayCashOut2027 = kvCashOut
        r.kvPrepayDeductible = kvDeductible

        let taxableAbfFinal = max(0, ctx.effectiveBruttoAbfindung - effBav - effDrv * 0.5)
        let baseWithLevers = ctx.rawBaseBeforeLevers - effRuerup - (effPv * 0.5) - kvDeductible
        r.baseZveAfterLevers = baseWithLevers

        // Upfront 2027 Employer Payroll Tax (NO Fünftelregelung since 2025)
        let fiktivGross = input.agFiktivGehalt > 0 ? input.agFiktivGehalt : (input.altesMonatsgehalt * 12.0)
        let fiktivZve = employeeSocialAndZve(gross: fiktivGross, kinderZahl: input.kinderZahl).zve
        let upfrontBase = calcIncomeTax(zve: fiktivZve, isSplitting: input.isSplitting)
        let upfrontWithAbf = calcIncomeTax(zve: fiktivZve + taxableAbfFinal, isSplitting: input.isSplitting)
        let upfrontEstDiff = max(0, upfrontWithAbf - upfrontBase)
        let upfrontSoli = calcSoli(est: upfrontWithAbf, isSplitting: input.isSplitting) - calcSoli(est: upfrontBase, isSplitting: input.isSplitting)
        let upfrontChurch = upfrontEstDiff * (input.churchRate / 100.0)
        r.upfrontTax2027 = max(0, upfrontEstDiff + max(0, upfrontSoli) + upfrontChurch)

        let cashGrossFromEmployer = max(0, ctx.effectiveBruttoAbfindung - effBav - effDrv)
        r.sofortNetto2027 = max(0, cashGrossFromEmployer - r.upfrontTax2027)

        // Final 2027 Assessment (Oct 2028 Finanzamt)
        let baseTaxOnly = calcTotalTaxWithKinder(
            rawBaseZve: ctx.rawBaseBeforeLevers,
            abfindung: 0,
            progressionIncome: ctx.alg1Total2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )
        let finalTotal = calcTotalTaxWithKinder(
            rawBaseZve: baseWithLevers,
            abfindung: taxableAbfFinal,
            progressionIncome: ctx.alg1Total2027,
            isSplitting: input.isSplitting,
            churchRate: input.churchRate,
            kinderZahl: input.kinderZahl
        )

        let remissionEur = input.churchTaxRemission50 ? (finalTotal.abfChurch * 0.5) : 0
        r.churchTaxSavedByRemission = remissionEur
        r.finalTaxOnAbfindung = max(0, (finalTotal.totalTax - baseTaxOnly.totalTax) - remissionEur)

        r.finanzamtRefundOct2028 = r.upfrontTax2027 - r.finalTaxOnAbfindung

        r.bankCashEnd2027 = r.sofortNetto2027 - effRuerup - kvCashOut - input.upfrontSpend2027
        r.bankCashEnd2028 = r.bankCashEnd2027 + r.finanzamtRefundOct2028
        r.lockedRetirementCapital = effBav + effDrv + effRuerup
        r.optimalNettoTotal = r.bankCashEnd2028 + r.lockedRetirementCapital + input.upfrontSpend2027 + kvCashOut

        r.leverBars = computeLeverBars(
            ctx: ctx,
            fiktivZve: fiktivZve,
            effBav: effBav,
            effDrv: effDrv,
            effRuerup: effRuerup,
            effPv: effPv,
            kvDeductible: kvDeductible,
            kvCashOut: kvCashOut,
            kvSkontoEur: kvSkontoEur
        )

        r.partnerSplittingBreakEvenMax = findMaxPartnerGrossForSplitting(
            ownBaseBeforeLevers: ctx.ownBaseBeforeLevers,
            ownBaseWithLevers: ctx.ownBaseBeforeLevers - effRuerup - effPv * 0.5 - kvDeductible,
            abfindung: taxableAbfFinal,
            progression: ctx.alg1Total2027
        )
        if input.isSplitting {
            let sBase = calcTotalTaxWithKinder(
                rawBaseZve: ctx.ownBaseBeforeLevers,
                abfindung: 0,
                progressionIncome: ctx.alg1Total2027,
                isSplitting: false,
                churchRate: input.churchRate,
                kinderZahl: input.kinderZahl
            ).totalTax
            let sTot = calcTotalTaxWithKinder(
                rawBaseZve: ctx.ownBaseBeforeLevers - effRuerup - effPv * 0.5 - kvDeductible,
                abfindung: taxableAbfFinal,
                progressionIncome: ctx.alg1Total2027,
                isSplitting: false,
                churchRate: input.churchRate,
                kinderZahl: input.kinderZahl
            ).totalTax
            let abfSingle = max(0, sTot - sBase)
            let abfSplit = max(0, finalTotal.totalTax - baseTaxOnly.totalTax)
            r.splittingAdvantageEur = abfSingle - abfSplit
        } else {
            r.splittingAdvantageEur = 0
        }

        r.waterfall = buildSprinterWaterfall(ctx: ctx)
        simulateRunway(into: &r, ctx: ctx)
        simulateJobSwitch(into: &r, ctx: ctx)

        self.result = r
    }

    private func computeLeverBars(
        ctx: BaseContext,
        fiktivZve: Double,
        effBav: Double,
        effDrv: Double,
        effRuerup: Double,
        effPv: Double,
        kvDeductible: Double,
        kvCashOut: Double,
        kvSkontoEur: Double
    ) -> [LeverTaxSavingBar] {
        var bars: [LeverTaxSavingBar] = []

        func upfrontTaxFor(taxableAbf: Double) -> Double {
            let b = calcIncomeTax(zve: fiktivZve, isSplitting: input.isSplitting)
            let w = calcIncomeTax(zve: fiktivZve + taxableAbf, isSplitting: input.isSplitting)
            let d = max(0, w - b)
            let s = max(0, calcSoli(est: w, isSplitting: input.isSplitting) - calcSoli(est: b, isSplitting: input.isSplitting))
            let c = d * (input.churchRate / 100.0)
            return d + s + c
        }

        func finalTaxFor(baseZve: Double, taxableAbf: Double) -> Double {
            let tot = calcTotalTaxWithKinder(
                rawBaseZve: baseZve,
                abfindung: taxableAbf,
                progressionIncome: ctx.alg1Total2027,
                isSplitting: input.isSplitting,
                churchRate: input.churchRate,
                kinderZahl: input.kinderZahl
            )
            let rem = input.churchTaxRemission50 ? tot.abfChurch * 0.5 : 0
            return max(0, tot.totalTax - rem)
        }

        var curTaxableAbf = ctx.effectiveBruttoAbfindung
        var curBaseZve = ctx.rawBaseBeforeLevers
        var curUpfront = upfrontTaxFor(taxableAbf: curTaxableAbf)
        var curFinal = finalTaxFor(baseZve: curBaseZve, taxableAbf: curTaxableAbf)

        for lever in input.leverOrder {
            switch lever {
            case .bav where effBav > 0:
                let nextAbf = max(0, curTaxableAbf - effBav)
                let nextUpfront = upfrontTaxFor(taxableAbf: nextAbf)
                let nextFinal = finalTaxFor(baseZve: curBaseZve, taxableAbf: nextAbf)
                let totalSaved = max(0, curFinal - nextFinal)
                let upfrontSaved = max(0, curUpfront - nextUpfront)
                let blue = min(totalSaved, upfrontSaved)
                let green = max(0, totalSaved - blue)
                bars.append(LeverTaxSavingBar(id: .bav, lever: .bav, spendEur: effBav, upfront2027Eur: blue, refund2028Eur: green, skontoEur: 0))
                curTaxableAbf = nextAbf
                curUpfront = nextUpfront
                curFinal = nextFinal

            case .drv where effDrv > 0:
                let nextAbf = max(0, curTaxableAbf - effDrv * 0.5)
                let nextUpfront = upfrontTaxFor(taxableAbf: nextAbf)
                let nextFinal = finalTaxFor(baseZve: curBaseZve, taxableAbf: nextAbf)
                let totalSaved = max(0, curFinal - nextFinal)
                let upfrontSaved = max(0, curUpfront - nextUpfront)
                let blue = min(totalSaved, upfrontSaved * 0.5)
                let green = max(0, totalSaved - blue)
                bars.append(LeverTaxSavingBar(id: .drv, lever: .drv, spendEur: effDrv, upfront2027Eur: blue, refund2028Eur: green, skontoEur: 0))
                curTaxableAbf = nextAbf
                curUpfront = nextUpfront
                curFinal = nextFinal

            case .kvPrepay where kvDeductible > 0:
                let nextBase = curBaseZve - kvDeductible
                let nextFinal = finalTaxFor(baseZve: nextBase, taxableAbf: curTaxableAbf)
                let refundSaved = max(0, curFinal - nextFinal)
                bars.append(LeverTaxSavingBar(id: .kvPrepay, lever: .kvPrepay, spendEur: kvCashOut, upfront2027Eur: 0, refund2028Eur: refundSaved, skontoEur: kvSkontoEur))
                curBaseZve = nextBase
                curFinal = nextFinal

            case .ruerup where effRuerup > 0:
                let nextBase = curBaseZve - effRuerup
                let nextFinal = finalTaxFor(baseZve: nextBase, taxableAbf: curTaxableAbf)
                let refundSaved = max(0, curFinal - nextFinal)
                bars.append(LeverTaxSavingBar(id: .ruerup, lever: .ruerup, spendEur: effRuerup, upfront2027Eur: 0, refund2028Eur: refundSaved, skontoEur: 0))
                curBaseZve = nextBase
                curFinal = nextFinal

            case .pvIab where effPv > 0:
                let nextBase = curBaseZve - effPv * 0.5
                let nextFinal = finalTaxFor(baseZve: nextBase, taxableAbf: curTaxableAbf)
                let refundSaved = max(0, curFinal - nextFinal)
                bars.append(LeverTaxSavingBar(id: .pvIab, lever: .pvIab, spendEur: effPv * 0.5, upfront2027Eur: 0, refund2028Eur: refundSaved, skontoEur: 0))
                curBaseZve = nextBase
                curFinal = nextFinal

            default:
                break
            }
        }
        return bars
    }

    private func findMaxPartnerGrossForSplitting(
        ownBaseBeforeLevers: Double,
        ownBaseWithLevers: Double,
        abfindung: Double,
        progression: Double
    ) -> Double {
        let singleBase = calcTotalTaxWithKinder(
            rawBaseZve: ownBaseBeforeLevers, abfindung: 0, progressionIncome: progression,
            isSplitting: false, churchRate: input.churchRate, kinderZahl: input.kinderZahl
        ).totalTax
        let singleTot = calcTotalTaxWithKinder(
            rawBaseZve: ownBaseWithLevers, abfindung: abfindung, progressionIncome: progression,
            isSplitting: false, churchRate: input.churchRate, kinderZahl: input.kinderZahl
        ).totalTax
        let abfSingle = max(0, singleTot - singleBase)

        var lo = 0.0
        var hi = 250_000.0
        for _ in 0..<22 {
            let mid = (lo + hi) / 2.0
            let pZve = employeeSocialAndZve(gross: mid, kinderZahl: input.kinderZahl).zve
            let splitBase = calcTotalTaxWithKinder(
                rawBaseZve: ownBaseBeforeLevers + pZve, abfindung: 0, progressionIncome: progression,
                isSplitting: true, churchRate: input.churchRate, kinderZahl: input.kinderZahl
            ).totalTax
            let splitTot = calcTotalTaxWithKinder(
                rawBaseZve: ownBaseWithLevers + pZve, abfindung: abfindung, progressionIncome: progression,
                isSplitting: true, churchRate: input.churchRate, kinderZahl: input.kinderZahl
            ).totalTax
            let abfSplit = max(0, splitTot - splitBase)
            if abfSplit < abfSingle - 1.0 { lo = mid } else { hi = mid }
        }
        return (lo / 500.0).rounded() * 500.0
    }

    private func buildSprinterWaterfall(ctx: BaseContext) -> [WaterfallItem] {
        guard input.turboEnabled else { return [] }
        let savedMonths = Double(max(0, input.fristMonate))
        let lostNetSalary = savedMonths * input.altesMonatsgehalt * 0.56
        let sprinterNetApprox = ctx.sprinterBonusGross * 0.62
        let algLoss = input.includeAlg1Loss ? (ctx.sperrzeitMonths * ctx.alg1MonthlyNet) : 0
        let netGain = sprinterNetApprox - lostNetSalary - ctx.ruhensGkvTotal - algLoss

        return [
            WaterfallItem(label: L("Sprinter-Bonus (netto)", "Sprinter Bonus (net)"), delta: sprinterNetApprox, isPositive: true),
            WaterfallItem(label: L("Entg. Nettogehalt", "Lost Net Salary"), delta: -lostNetSalary, isPositive: false),
            WaterfallItem(label: L("GKV Ruhenszeit", "Suspension GKV"), delta: -ctx.ruhensGkvTotal, isPositive: false),
            WaterfallItem(label: L("ALG-1 Sperrzeit", "ALG 1 Penalty"), delta: -algLoss, isPositive: false),
            WaterfallItem(label: L("Sprinter Netto-Effekt", "Net Sprinter Effect"), delta: netGain, isPositive: netGain >= 0)
        ]
    }

    private func simulateRunway(into r: inout SimulationResult, ctx: BaseContext) {
        let postGkv: Double
        switch input.postAlg1GkvMode {
        case .mindestbeitrag: postGkv = 280
        case .familienversicherung: postGkv = 0
        case .individuell: postGkv = input.customPostGkvMonthly
        }
        r.effectivePostGkvMonthly = postGkv

        let prepaidMonths = r.effKvYears * 12
        let monthlyRate = pow(1.0 + input.realReturnPct / 100.0, 1.0 / 12.0) - 1.0

        let stdStartCash = max(0, r.bankCashEnd2027)
        let sprinterExtraNet = input.turboEnabled ? (ctx.sprinterBonusGross * 0.62) : 0
        let sprStartCash = max(0, r.bankCashEnd2027 + (input.turboEnabled ? 0 : sprinterExtraNet))

        let payoutMonth = max(1, min(12, input.austrittMonat2027))
        let refundMonthIndex = max(1, (22 - payoutMonth))

        let stdAlgMonths = input.alg1ClaimMonths
        let sprAlgMonths = max(0, input.alg1ClaimMonths - (input.includeAlg1Loss ? 3 : 0))
        let ruhensM = ctx.ruhenszeitMonths

        var stdCash = stdStartCash
        var sprCash = sprStartCash
        var stdNoReturnCash = stdStartCash
        var stdDepleted: Int? = nil
        var sprDepleted: Int? = nil
        var points: [RunwayPoint] = [RunwayPoint(id: 0, month: 0, standardCash: stdCash, sprinterCash: sprCash)]

        for m in 1...60 {
            if m == refundMonthIndex {
                stdCash += max(0, r.finanzamtRefundOct2028)
                sprCash += max(0, r.finanzamtRefundOct2028)
                stdNoReturnCash += max(0, r.finanzamtRefundOct2028)
            }

            let stdInAlg = m <= stdAlgMonths
            let stdGkvThisMonth = stdInAlg ? 0 : (m <= prepaidMonths ? 0 : postGkv)
            let stdIncome = stdInAlg ? ctx.alg1MonthlyNet : 0
            let stdDelta = stdIncome - input.monthlyExpenses - stdGkvThisMonth

            stdCash = stdCash * (1.0 + monthlyRate) + stdDelta
            stdNoReturnCash += stdDelta

            let sprInRuhens = m <= ruhensM
            let sprInAlg = m > ruhensM && m <= (ruhensM + sprAlgMonths)
            let sprGkvThisMonth: Double
            if sprInAlg {
                sprGkvThisMonth = 0
            } else if m <= prepaidMonths {
                sprGkvThisMonth = 0
            } else if sprInRuhens {
                sprGkvThisMonth = (Self.bbgKvAnnual / 12.0) * (0.146 + input.kvZusatzbeitragPct / 100.0 + 0.036)
            } else {
                sprGkvThisMonth = postGkv
            }
            let sprIncome = sprInAlg ? ctx.alg1MonthlyNet : 0
            let sprDelta = sprIncome - input.monthlyExpenses - sprGkvThisMonth
            sprCash = sprCash * (1.0 + monthlyRate) + sprDelta

            if stdCash <= 0 && stdDepleted == nil { stdDepleted = m }
            if sprCash <= 0 && sprDepleted == nil { sprDepleted = m }

            points.append(RunwayPoint(id: m, month: m, standardCash: max(0, stdCash), sprinterCash: max(0, sprCash)))
        }

        r.standardRunwayMonths = stdDepleted ?? 60
        r.sprinterRunwayMonths = sprDepleted ?? 60
        r.runwayPoints = points
        r.realReturnCumulativeImpact = max(0, stdCash) - max(0, stdNoReturnCash)

        let stdName = L("Standard", "Standard")
        let sprName = L("Sprinter", "Sprinter")
        r.runwayPhases = [
            RunwayPhase(strategy: stdName, name: L("ALG 1", "ALG 1"), start: 0, duration: Double(stdAlgMonths), color: .blue),
            RunwayPhase(strategy: stdName, name: L("Privatier", "Self-Funded"), start: Double(stdAlgMonths), duration: Double(max(0, r.standardRunwayMonths - stdAlgMonths)), color: .teal),
            RunwayPhase(strategy: sprName, name: L("Ruhenszeit", "Suspension"), start: 0, duration: Double(ruhensM), color: .orange),
            RunwayPhase(strategy: sprName, name: L("ALG 1", "ALG 1"), start: Double(ruhensM), duration: Double(sprAlgMonths), color: .blue),
            RunwayPhase(strategy: sprName, name: L("Privatier", "Self-Funded"), start: Double(ruhensM + sprAlgMonths), duration: Double(max(0, r.sprinterRunwayMonths - ruhensM - sprAlgMonths)), color: .teal)
        ]
    }

    private func simulateJobSwitch(into r: inout SimulationResult, ctx: BaseContext) {
        let isSynced = input.newJobStartMonth2027 >= 2 && input.newJobStartMonth2027 <= 12
        r.isJobSwitchSynced = isSynced

        let newAnnualGross: Double
        let pauseStd: Int
        let pauseSpr: Int
        if isSynced {
            newAnnualGross = min(240_000, input.newJobMonthlyGross2027 * 12.0)
            let stdExit = max(1, min(12, input.austrittMonat2027))
            let sprExit = max(1, stdExit - (input.turboEnabled ? input.fristMonate : 0))
            pauseStd = max(0, input.newJobStartMonth2027 - stdExit - 1)
            pauseSpr = max(0, input.newJobStartMonth2027 - sprExit - 1)
        } else {
            newAnnualGross = input.manualNewJobGrossAnnual
            pauseStd = input.manualPauseMonths
            pauseSpr = input.manualPauseMonths
        }

        r.syncedNewAnnualGross = newAnnualGross
        r.syncedPauseStandard = pauseStd
        r.syncedPauseSprinter = pauseSpr

        let oldAnnualNet = input.altesMonatsgehalt * 12.0 * 0.56
        let newAnnualNet = newAnnualGross * 0.58
        let growth = 1.0 + input.salaryGrowthPct / 100.0

        var cumOld = 0.0
        var cumStd = r.optimalNettoTotal
        var cumSpr = r.optimalNettoTotal + (input.turboEnabled ? 0 : ctx.sprinterBonusGross * 0.55)
        var pts: [SwitchPoint] = []
        var beStd = -1
        var beSpr = -1

        for y in 0...15 {
            if y > 0 {
                let factor = pow(growth, Double(y - 1))
                cumOld += oldAnnualNet * factor
                let stdWorkFrac = y == 1 ? max(0, 1.0 - Double(pauseStd) / 12.0) : 1.0
                let sprWorkFrac = y == 1 ? max(0, 1.0 - Double(pauseSpr) / 12.0) : 1.0
                cumStd += newAnnualNet * factor * stdWorkFrac
                cumSpr += newAnnualNet * factor * sprWorkFrac
            }
            let dStd = cumStd - cumOld
            let dSpr = cumSpr - cumOld
            if y > 0 && dStd < 0 && beStd == -1 { beStd = y }
            if y > 0 && dSpr < 0 && beSpr == -1 { beSpr = y }
            pts.append(SwitchPoint(id: y, year: y, deltaStandard: dStd, deltaSprinter: dSpr))
        }

        r.switchPoints = pts
        r.breakEvenYearStandard = beStd
        r.breakEvenYearSprinter = beSpr
    }

    private func roundTo500(_ val: Double) -> Double { (val / 500.0).rounded() * 500.0 }
    private func roundTo1000(_ val: Double) -> Double { (val / 1000.0).rounded() * 1000.0 }
}

// MARK: - App Entry Point

@main
struct AbfindungsOptimizerApp: App {
    @State private var engine = TaxEngineHost()
    @State private var loc = LocalizationManager.shared
    @AppStorage("abfindungs_theme") private var themeMode: String = "system"
    @AppStorage("has_accepted_disclaimer_v1") private var hasAcceptedDisclaimer: Bool = false

    private var preferredScheme: ColorScheme? {
        switch themeMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            MainTabContainerView(engine: engine, themeMode: $themeMode)
                .environment(\.locale, loc.language.locale)
                .preferredColorScheme(preferredScheme)
                .sheet(isPresented: Binding(
                    get: { !hasAcceptedDisclaimer },
                    set: { if !$0 { hasAcceptedDisclaimer = true } }
                )) {
                    FirstLaunchDisclaimerModal(accepted: $hasAcceptedDisclaimer)
                        .interactiveDismissDisabled(true)
                }
        }
    }
}

// MARK: - First-Launch § 2 StBerG Disclaimer Modal

struct FirstLaunchDisclaimerModal: View {
    @Binding var accepted: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: "scale.3d")
                        .font(.largeTitle)
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("AbfindungsPilot 2027")
                            .font(.title3.bold())
                        Text(L("Rechtlicher Hinweis (§ 2 StBerG)", "Legal Notice (§ 2 StBerG)"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                Text(L(
                    "Diese App ist eine unverbindliche Modellrechnung auf Basis der voraussichtlichen deutschen Steuer- und Sozialversicherungsgrößen für 2027 (§§ 32a, 32b, 34, 10, 7g EStG, SGB III/V).",
                    "This app provides non-binding financial simulations based on projected 2027 German tax and social security parameters (§§ 32a, 32b, 34, 10, 7g EStG, SGB III/V)."
                ))
                .font(.subheadline)

                Text(L(
                    "Die Ergebnisse stellen ausdrücklich keine Steuer-, Rechts- oder Anlageberatung im Sinne des Steuerberatungsgesetzes (§ 2 StBerG) dar. Vor Abschluss eines Aufhebungsvertrags oder einer Kapitalmaßnahme konsultieren Sie bitte einen Steuerberater oder Fachanwalt für Arbeitsrecht.",
                    "Results explicitly do not constitute tax, legal, or investment advice under German law (§ 2 StBerG). Always consult a certified tax advisor (Steuerberater) or employment lawyer before signing a severance agreement."
                ))
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Spacer()

                Button {
                    accepted = true
                } label: {
                    Text(L("Verstanden & fortfahren", "Understood & Continue"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(24)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Main 5-Tab Container

struct MainTabContainerView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var themeMode: String
    @State private var selectedTab: Int = 0
    @State private var selectedInfoTopic: StatutoryTopic?
    @State private var showSettings: Bool = false
    @State private var pdfShareItem: IdentifiableURL?
    @State private var loc = LocalizationManager.shared

    var body: some View {
        let _ = loc.language
        TabView(selection: $selectedTab) {
            NavigationStack {
                InputsTabView(engine: engine, selectedInfoTopic: $selectedInfoTopic)
                    .toolbar { commonToolbar }
            }
            .tabItem { Label(L("Eingaben", "Inputs"), systemImage: "slider.horizontal.3") }
            .tag(0)

            NavigationStack {
                Group {
                    if AppConfig.enableProModules {
                        TaxTabView(engine: engine, selectedInfoTopic: $selectedInfoTopic)
                    } else {
                        ProGuideTabView(kind: .tax, selectedInfoTopic: $selectedInfoTopic)
                    }
                }
                .toolbar { commonToolbar }
            }
            .tabItem { Label(L("Steuer", "Tax"), systemImage: "percent") }
            .tag(1)

            NavigationStack {
                ResultsTabView(engine: engine, selectedInfoTopic: $selectedInfoTopic, onExportPDF: exportPDF)
                    .toolbar { commonToolbar }
            }
            .tabItem { Label(L("Ergebnis", "Results"), systemImage: "chart.bar.xaxis") }
            .tag(2)

            NavigationStack {
                Group {
                    if AppConfig.enableProModules {
                        RunwayTabView(engine: engine, selectedInfoTopic: $selectedInfoTopic)
                    } else {
                        ProGuideTabView(kind: .runway, selectedInfoTopic: $selectedInfoTopic)
                    }
                }
                .toolbar { commonToolbar }
            }
            .tabItem { Label(L("Reichweite", "Runway"), systemImage: "hourglass") }
            .tag(3)

            NavigationStack {
                Group {
                    if AppConfig.enableProModules {
                        JobSwitchTabView(engine: engine, selectedInfoTopic: $selectedInfoTopic)
                    } else {
                        ProGuideTabView(kind: .jobSwitch, selectedInfoTopic: $selectedInfoTopic)
                    }
                }
                .toolbar { commonToolbar }
            }
            .tabItem { Label(L("Switch", "Switch"), systemImage: "arrow.triangle.swap") }
            .tag(4)
        }
        .safeAreaInset(edge: .bottom) {
            StickyKPIBar(result: engine.result)
                .padding(.bottom, 49)
        }
        .sheet(item: $selectedInfoTopic) { topic in
            StatutoryInfoSheetView(topic: topic)
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView(
                engine: engine,
                themeMode: $themeMode,
                selectedInfoTopic: $selectedInfoTopic,
                onExportPDF: exportPDF
            )
        }
        .sheet(item: $pdfShareItem) { item in
            ShareSheet(items: [item.url])
        }
    }

    @ToolbarContentBuilder
    private var commonToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                selectedInfoTopic = .law2027
            } label: {
                Label(L("Recht 2027", "Law 2027"), systemImage: "book.closed")
                    .font(.caption.weight(.semibold))
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                exportPDF(includeRunway: AppConfig.enableProModules, includeSwitch: AppConfig.enableProModules)
            } label: {
                Image(systemName: "doc.richtext")
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
        }
    }

    @MainActor
    private func exportPDF(includeRunway: Bool = false, includeSwitch: Bool = false) {
        if let url = PDFReportGenerator.generate(
            input: engine.input,
            result: engine.result,
            includeRunway: AppConfig.enableProModules && includeRunway,
            includeSwitch: AppConfig.enableProModules && includeSwitch
        ) {
            pdfShareItem = IdentifiableURL(url: url)
        }
    }
}

// MARK: - Sticky Bottom KPI Bar

struct StickyKPIBar: View {
    let result: SimulationResult

    var body: some View {
        HStack(spacing: 8) {
            kpiCell(title: L("Sofort 2027", "Upfront 2027"), value: eur(result.sofortNetto2027), color: .orange)
            Divider().frame(height: 24)
            kpiCell(title: L("FA Okt. 2028", "Tax Ref. Oct 28"), value: eur(result.finanzamtRefundOct2028, signed: true), color: .green)
            Divider().frame(height: 24)
            kpiCell(title: L("Optimal-Netto", "Total Net"), value: eur(result.optimalNettoTotal), color: .blue)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .padding(.horizontal, 10)
    }

    private func kpiCell(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Tab 1: Inputs (100% Interactive in Free & Pro)

struct InputsTabView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?
    @State private var showExactSeveranceAlert: Bool = false
    @State private var exactSeveranceText: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Card 1: Abfindung & Gehalt
                SectionCard(title: L("A · Abfindung & Gehalt 2027", "A · Severance & 2027 Salary")) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(L("Brutto-Abfindung", "Gross Severance"))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Button {
                                exactSeveranceText = "\(Int(engine.input.bruttoAbfindung))"
                                showExactSeveranceAlert = true
                            } label: {
                                HStack(spacing: 4) {
                                    Text(eur(engine.input.bruttoAbfindung))
                                        .font(.subheadline.bold().monospacedDigit())
                                    Image(systemName: "pencil")
                                        .font(.caption2)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.12), in: Capsule())
                                .foregroundStyle(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                        Slider(
                            value: $engine.input.bruttoAbfindung,
                            in: 10_000...1_000_000,
                            step: engine.input.bruttoAbfindung >= 250_000 ? 5_000 : 1_000
                        )
                    }

                    CompactSliderRow(
                        title: L("Altes Monatsbrutto", "Old Monthly Gross"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.altesMonatsgehalt,
                        range: 2_500...25_000,
                        step: 250,
                        valueFormatter: { eur($0) }
                    )

                    HStack {
                        Text(L("Austrittsmonat 2027", "Exit Month 2027"))
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Picker("", selection: $engine.input.austrittMonat2027) {
                            ForEach(1...12, id: \.self) { m in
                                Text("\(LocalizationManager.shared.monthShort(m)) 2027").tag(m)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    CompactSliderRow(
                        title: L("AG-Fiktivgehalt (0 = Auto)", "Employer Proj. Salary (0 = Auto)"),
                        topic: .agFiktiv,
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.agFiktivGehalt,
                        range: 0...250_000,
                        step: 2_500,
                        valueFormatter: { $0 == 0 ? L("Auto", "Auto") : eur($0) }
                    )

                    CompactSliderRow(
                        title: L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> €1,430)"),
                        topic: .werbungskosten2027,
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.extraWerbungskosten,
                        range: 0...10_000,
                        step: 250,
                        valueFormatter: { eur($0) }
                    )
                }

                // Card 2: Neu-Job 2027 & ALG 1
                SectionCard(title: L("Neu-Job 2027 & ALG 1 (§ 32b)", "New Job 2027 & ALG 1 (§ 32b)")) {
                    HStack {
                        Text(L("Start Neu-Job 2027", "New Job Start 2027"))
                            .font(.subheadline.weight(.medium))
                        InfoIconButton(topic: .alg1Rules, selectedTopic: $selectedInfoTopic)
                        Spacer()
                        Picker("", selection: $engine.input.newJobStartMonth2027) {
                            Text(L("Kein Neu-Job 2027", "No New Job 2027")).tag(0)
                            ForEach(2...12, id: \.self) { m in
                                Text("\(LocalizationManager.shared.monthShort(m)) 2027").tag(m)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    if engine.input.newJobStartMonth2027 >= 2 {
                        CompactSliderRow(
                            title: L("Neues Monatsbrutto", "New Monthly Gross"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.newJobMonthlyGross2027,
                            range: 2_000...20_000,
                            step: 250,
                            valueFormatter: { eur($0) }
                        )
                    }

                    Toggle(L("ALG 1 in 2027 beziehen (§ 32b)", "Receive ALG 1 in 2027 (§ 32b)"), isOn: $engine.input.receiveAlg1In2027)
                        .font(.subheadline)
                }

                // Card 3: Steuern, Familie & GKV
                SectionCard(title: L("Steuerklasse, Familie & GKV", "Tax Filing, Family & Health Ins.")) {
                    HStack {
                        Text(L("GKV vor Austritt", "Pre-Exit Health Ins."))
                            .font(.subheadline.weight(.medium))
                        InfoIconButton(topic: .preExitGkv, selectedTopic: $selectedInfoTopic)
                        Spacer()
                        Picker("", selection: $engine.input.preExitGkv) {
                            ForEach(PreExitGkvStatus.allCases) { st in
                                Text(st.displayName).tag(st)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    CompactSliderRow(
                        title: L("Kinderfreibetrag", "Child Allowance"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.kinderZahl,
                        range: 0...3.0,
                        step: 0.5,
                        valueFormatter: { LocalizationManager.shared.num($0, decimals: 1) }
                    )

                    HStack {
                        Text(L("Kirchensteuer", "Church Tax"))
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Picker("", selection: $engine.input.churchRate) {
                            Text("0 %").tag(0.0)
                            Text("8 % (BY/BW)").tag(8.0)
                            Text("9 %").tag(9.0)
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 210)
                    }

                    if engine.input.churchRate > 0 {
                        HStack {
                            Toggle(L("50 % Kirchensteuer-Teilerlass", "50% Church Tax Remission"), isOn: $engine.input.churchTaxRemission50)
                                .font(.subheadline)
                            InfoIconButton(topic: .churchTaxRemission, selectedTopic: $selectedInfoTopic)
                        }
                    }

                    HStack {
                        Toggle(L("Zusammenveranlagung (Splitting)", "Joint Filing (Splitting)"), isOn: $engine.input.isSplitting)
                            .font(.subheadline)
                        InfoIconButton(topic: .tariffSplitting, selectedTopic: $selectedInfoTopic)
                    }

                    if engine.input.isSplitting {
                        CompactSliderRow(
                            title: L("Gehalt Partner/in 2027", "Partner 2027 Gross"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.partnerGehalt2027,
                            range: 0...200_000,
                            step: 2_000,
                            valueFormatter: { eur($0) }
                        )

                        let adv = engine.result.splittingAdvantageEur
                        let be = engine.result.partnerSplittingBreakEvenMax
                        HStack(spacing: 8) {
                            Image(systemName: adv >= 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(adv >= 0 ? .green : .red)
                            Text(adv >= 0
                                 ? L("Splitting-Vorteil Abfindung: \(eur(adv, signed: true)) (Break-Even ~\(eur(be)))",
                                     "Splitting Benefit on Severance: \(eur(adv, signed: true)) (Break-Even ~\(eur(be)))")
                                 : L("Fünftel-Falle: \(eur(adv, signed: true)) vs. Einzel (Break-Even ~\(eur(be)))",
                                     "Fifth-Rule Trap: \(eur(adv, signed: true)) vs. Single (Break-Even ~\(eur(be)))"))
                                .font(.caption)
                                .foregroundStyle(adv >= 0 ? .green : .red)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background((adv >= 0 ? Color.green : Color.red).opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                    }
                }

                // Card 4: Sprinter Option (Active in Free & Pro)
                SectionCard(title: L("Sprinter-Option (Vorzeitiger Austritt)", "Sprinter Option (Early Exit)")) {
                    HStack {
                        Toggle(L("Sprinterklausel aktivieren", "Enable Sprinter Clause"), isOn: $engine.input.turboEnabled)
                            .font(.subheadline.weight(.medium))
                        InfoIconButton(topic: .sprinterLegal, selectedTopic: $selectedInfoTopic)
                    }

                    if engine.input.turboEnabled {
                        Stepper(
                            L("Eingesparte Frist: \(engine.input.fristMonate) Mon.", "Saved Notice Period: \(engine.input.fristMonate) mo"),
                            value: $engine.input.fristMonate,
                            in: 1...9
                        )
                        .font(.subheadline)

                        CompactSliderRow(
                            title: L("Sprinter-Faktor", "Sprinter Multiplier"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.turboFaktor,
                            range: 0.5...2.5,
                            step: 0.1,
                            valueFormatter: { "\(LocalizationManager.shared.num($0, decimals: 1))×" }
                        )

                        Toggle(L("12 Wo. ALG-1-Sperrzeit berücksichtigen", "Include 12-wk ALG 1 Penalty"), isOn: $engine.input.includeAlg1Loss)
                            .font(.subheadline)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .padding(.bottom, 70)
        }
        .navigationTitle("AbfindungsPilot")
        .navigationBarTitleDisplayMode(.large)
        .alert(L("Brutto-Abfindung eingeben", "Enter Gross Severance"), isPresented: $showExactSeveranceAlert) {
            TextField("120000", text: $exactSeveranceText)
                .keyboardType(.numberPad)
            Button(L("Übernehmen", "Apply")) {
                if let v = Double(exactSeveranceText.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: "")) {
                    engine.input.bruttoAbfindung = min(1_000_000, max(0, v))
                }
            }
            Button(L("Abbrechen", "Cancel"), role: .cancel) {}
        }
    }
}

// MARK: - Tab 2: Tax Optimization (Movable 5-Lever Stack + 5-Lever Auto-Solver + Option A Bar Chart)

struct TaxTabView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SectionCard(title: L("B · 5-Hebel Steuer-Optimierung", "B · 5-Lever Tax Optimization")) {
                    Toggle(L("Steuer-Optimierung aktivieren", "Enable Tax Optimization"), isOn: $engine.input.taxOptimizationEnabled)
                        .font(.subheadline.weight(.semibold))

                    if !engine.input.taxOptimizationEnabled {
                        Text(L("Deaktiviert: Alle 5 Hebel stehen auf 0 € und beeinflussen Ergebnis, Reichweite und Switch nicht.",
                               "Disabled: All 5 levers are reset to €0 and do not affect Results, Runway, or Switch."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if engine.input.taxOptimizationEnabled {
                    SectionCard(title: L("Auto-Solver Modus", "Auto-Solver Mode")) {
                        HStack {
                            Text(engine.input.solverMode.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            InfoIconButton(topic: .solverModes, selectedTopic: $selectedInfoTopic)
                        }

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach([SolverMode.liquidity, .optimal, .full, .custom]) { mode in
                                Button {
                                    engine.applySolver(mode: mode)
                                } label: {
                                    Text(mode.title)
                                        .font(.caption.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            engine.input.solverMode == mode ? Color.blue : Color.secondary.opacity(0.12),
                                            in: RoundedRectangle(cornerRadius: 8)
                                        )
                                        .foregroundStyle(engine.input.solverMode == mode ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if !engine.result.leverBars.isEmpty {
                        OptionALeverBarChartCard(bars: engine.result.leverBars)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L("Priorität #1 → #5 (bestimmt Berechnung & Solver)", "Priority #1 → #5 (drives math & solver)"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 4)

                        ForEach(Array(engine.input.leverOrder.enumerated()), id: \.element) { index, lever in
                            TaxLeverCardView(
                                engine: engine,
                                lever: lever,
                                rank: index + 1,
                                isFirst: index == 0,
                                isLast: index == engine.input.leverOrder.count - 1,
                                selectedInfoTopic: $selectedInfoTopic
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .padding(.bottom, 70)
        }
        .navigationTitle(L("Steuer-Hebel", "Tax Levers"))
        .navigationBarTitleDisplayMode(.large)
    }
}

struct TaxLeverCardView: View {
    @Bindable var engine: TaxEngineHost
    let lever: TaxLeverKind
    let rank: Int
    let isFirst: Bool
    let isLast: Bool
    @Binding var selectedInfoTopic: StatutoryTopic?

    private var isKvDisabled: Bool {
        lever == .kvPrepay && !engine.input.preExitGkv.canPrepayKV
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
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

                Text(lever.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                InfoIconButton(topic: lever.infoTopic, selectedTopic: $selectedInfoTopic)

                Spacer()

                HStack(spacing: 4) {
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

            switch lever {
            case .bav:
                CompactSliderRow(
                    title: L("Umwandlung (max. 50.976 €)", "Conversion (max €50,976)"),
                    selectedInfoTopic: $selectedInfoTopic,
                    value: Binding(
                        get: { engine.input.bavAmount },
                        set: { engine.input.solverMode = .manual; engine.input.bavAmount = $0 }
                    ),
                    range: 0...TaxEngineHost.bavMaxCap,
                    step: 500,
                    valueFormatter: { eur($0) }
                )
                Text(L("Sofort-Ersparnis über 2027er Lohnsteuer (nicht Okt. 2028).", "Immediate 2027 payroll tax saving (not Oct 2028 refund)."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)

            case .drv:
                CompactSliderRow(
                    title: L("DRV-Einzahlung (50 % steuerfrei)", "DRV Payment (50% tax-free)"),
                    selectedInfoTopic: $selectedInfoTopic,
                    value: Binding(
                        get: { engine.input.drvV0210Amount },
                        set: { engine.input.solverMode = .manual; engine.input.drvV0210Amount = $0 }
                    ),
                    range: 0...80_000,
                    step: 1_000,
                    valueFormatter: { eur($0) }
                )

            case .ruerup:
                let cap = max(1_000, engine.result.ruerupCapRemaining)
                CompactSliderRow(
                    title: L("Rürup-Einzahlung (Restlimit \(eur(engine.result.ruerupCapRemaining)))", "Rürup Contribution (Cap \(eur(engine.result.ruerupCapRemaining)))"),
                    selectedInfoTopic: $selectedInfoTopic,
                    value: Binding(
                        get: { min(engine.input.ruerupAmount, cap) },
                        set: { engine.input.solverMode = .manual; engine.input.ruerupAmount = $0 }
                    ),
                    range: 0...cap,
                    step: 500,
                    valueFormatter: { eur($0) }
                )
                Text(L("⚠️ Kapital dauerhaft bis zur Rente gebunden.", "⚠️ Capital permanently locked until retirement."))
                    .font(.caption2)
                    .foregroundStyle(.orange)

            case .pvIab:
                CompactSliderRow(
                    title: L("PV-Kaufpreis (50 % IAB-Abzug)", "PV Purchase Price (50% IAB)"),
                    selectedInfoTopic: $selectedInfoTopic,
                    value: Binding(
                        get: { engine.input.pvIabPurchase },
                        set: { engine.input.solverMode = .manual; engine.input.pvIabPurchase = $0 }
                    ),
                    range: 0...400_000,
                    step: 5_000,
                    valueFormatter: { eur($0) }
                )

            case .kvPrepay:
                if isKvDisabled {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.orange)
                        Text(L(
                            "Bei Pflicht-GKV nicht möglich (Beitragsabzug über Arbeitgeber / Agentur für Arbeit). Nur nutzbar als Selbstzahler (Freiwillig GKV oder PKV) — bzw. nach Austritt bei Wechsel in die freiwillige Weiterversicherung.",
                            "Not available for mandatory GKV (contributions are deducted via payroll / Employment Agency). Only usable as a self-payer (Voluntary GKV or PKV) — or after exit if switching to voluntary continuation."
                        ))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(8)
                    .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                } else {
                    HStack {
                        Text(L("Vorauszahlung (Jahre)", "Prepayment (Years)"))
                            .font(.subheadline)
                        Spacer()
                        Picker("", selection: Binding(
                            get: { engine.input.kvPrepayYears },
                            set: { engine.input.solverMode = .manual; engine.input.kvPrepayYears = $0 }
                        )) {
                            Text("0 J.").tag(0)
                            Text("1 J.").tag(1)
                            Text("2 J.").tag(2)
                            Text("3 J.").tag(3)
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 200)
                    }

                    CompactSliderRow(
                        title: L("Monatsbeitrag KV/PV", "Monthly KV/PV Premium"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.kvPrepayMonthlyRate,
                        range: 250...1_800,
                        step: 25,
                        valueFormatter: { "\(eur($0))/Mo" }
                    )

                    if engine.input.preExitGkv.canUseSkonto {
                        CompactSliderRow(
                            title: L("PKV-Skonto (Vorauszahlungs-Rabatt)", "PKV Prepayment Discount"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.pkvSkontoPct,
                            range: 0.0...4.0,
                            step: 0.5,
                            valueFormatter: { pct($0) }
                        )
                    } else {
                        Text(L("Freiwillig GKV: 96 % absetzbar · Skonto gesetzlich nicht zulässig (0 %).",
                               "Voluntary GKV: 96% deductible · Prepayment discount legally barred (0%)."))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    if engine.input.kvPrepayYears > 0 {
                        HStack {
                            Text(L("2027 Cash-Abfluss: \(eur(engine.result.kvPrepayCashOut2027))", "2027 Cash Outflow: \(eur(engine.result.kvPrepayCashOut2027))"))
                            Spacer()
                            Text(L("Absetzbar: \(eur(engine.result.kvPrepayDeductible))", "Deductible: \(eur(engine.result.kvPrepayDeductible))"))
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.blue)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .opacity(isKvDisabled ? 0.72 : 1.0)
    }
}

// MARK: - Option A Stacked Bar Chart (Upfront 2027 Blue + Refund Oct 2028 Green)

struct OptionALeverBarChartCard: View {
    let bars: [LeverTaxSavingBar]

    var body: some View {
        SectionCard(title: L("Steuerersparnis je Hebel (Option A)", "Tax Savings by Lever (Option A)")) {
            HStack(spacing: 14) {
                legendDot(color: .blue, text: L("2027 Sofort (LSt)", "2027 Upfront"))
                legendDot(color: .green, text: L("Okt. 2028 Erstattung", "Oct 2028 Refund"))
                Spacer()
            }
            .font(.caption2)

            Chart {
                ForEach(bars) { bar in
                    if bar.upfront2027Eur > 0 {
                        BarMark(
                            x: .value("EUR", bar.upfront2027Eur),
                            y: .value("Hebel", bar.lever.shortLabel)
                        )
                        .foregroundStyle(Color.blue)
                    }
                    if bar.refund2028Eur > 0 {
                        BarMark(
                            x: .value("EUR", bar.refund2028Eur),
                            y: .value("Hebel", bar.lever.shortLabel)
                        )
                        .foregroundStyle(Color.green)
                    }
                }
            }
            .frame(height: CGFloat(max(90, bars.count * 38)))
            .chartXAxis {
                AxisMarks(position: .bottom) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }

            Divider()

            ForEach(bars) { bar in
                HStack {
                    Text(bar.lever.shortLabel)
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Text("\(eur(bar.totalTaxSaved)) (\(pct(bar.effectiveReturnPct)))")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                }
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Tab 3: Results (Interactive in Free & Pro)

struct ResultsTabView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?
    let onExportPDF: (Bool, Bool) -> Void

    @State private var expandAll: Bool = false
    @State private var showT1: Bool = false
    @State private var showT2: Bool = false
    @State private var showT3: Bool = false
    @State private var showT4: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    kpiCard(L("Brutto-Abfindung", "Gross Severance"), eur(engine.result.effectiveBruttoAbfindung), .primary)
                    kpiCard(L("Sofort-Netto 2027", "Upfront Net 2027"), eur(engine.result.sofortNetto2027), .orange)
                    kpiCard(L("Finanzamt Okt. 2028", "Tax Refund Oct 2028"), eur(engine.result.finanzamtRefundOct2028, signed: true), .green)
                    kpiCard(L("Optimal-Netto Gesamt", "Total Optimal Net"), eur(engine.result.optimalNettoTotal), .blue)
                }

                SectionCard(title: L("Verteilung Brutto-Abfindung", "Severance Breakdown")) {
                    HStack(spacing: 16) {
                        Chart {
                            SectorMark(angle: .value("Netto", max(0, engine.result.effectiveBruttoAbfindung - engine.result.finalTaxOnAbfindung)), innerRadius: .ratio(0.58))
                                .foregroundStyle(.blue)
                            SectorMark(angle: .value("Steuer", max(0, engine.result.finalTaxOnAbfindung)), innerRadius: .ratio(0.58))
                                .foregroundStyle(.red.opacity(0.8))
                        }
                        .frame(width: 110, height: 110)

                        VStack(alignment: .leading, spacing: 6) {
                            statLine(L("Netto nach Steuer", "Net After Tax"), eur(max(0, engine.result.effectiveBruttoAbfindung - engine.result.finalTaxOnAbfindung)), .blue)
                            statLine(L("Endgültige Steuer", "Final Tax"), eur(engine.result.finalTaxOnAbfindung), .red)
                            if engine.result.churchTaxSavedByRemission > 0 {
                                statLine(L("KiSt-Teilerlass (50 %)", "Church Remission (50%)"), eur(engine.result.churchTaxSavedByRemission, signed: true), .green)
                            }
                        }
                    }
                }

                if AppConfig.enableProModules && !engine.result.leverBars.isEmpty {
                    OptionALeverBarChartCard(bars: engine.result.leverBars)
                }

                if engine.input.turboEnabled && !engine.result.waterfall.isEmpty {
                    SectionCard(title: L("Sprinter Netto-Brücke", "Sprinter Net Bridge")) {
                        Chart(engine.result.waterfall) { item in
                            BarMark(
                                x: .value("EUR", item.delta),
                                y: .value("Posten", item.label)
                            )
                            .foregroundStyle(item.isPositive ? Color.green : Color.red.opacity(0.8))
                        }
                        .frame(height: 170)
                    }
                }

                HStack {
                    Text(L("Detail-Tabellen", "Detailed Tables"))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Button(expandAll ? L("Alle zuklappen", "Collapse All") : L("Alle aufklappen", "Expand All")) {
                        expandAll.toggle()
                        showT1 = expandAll
                        showT2 = expandAll
                        showT3 = expandAll
                        showT4 = expandAll
                    }
                    .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 4)

                DisclosureGroup(L("Tabelle 1 · Lohnsteuerabzug 2027", "Table 1 · 2027 Payroll Withholding"), isExpanded: $showT1) {
                    VStack(spacing: 6) {
                        rowLine(L("Brutto-Abfindung", "Gross Severance"), eur(engine.result.effectiveBruttoAbfindung))
                        rowLine(L("Vorläufige LSt + Soli + KiSt", "Upfront Tax Withheld"), eur(-engine.result.upfrontTax2027))
                        rowLine(L("Sofort-Netto 2027", "Upfront Net 2027"), eur(engine.result.sofortNetto2027), bold: true)
                    }
                    .padding(.top, 6)
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

                DisclosureGroup(L("Tabelle 2 · Steuerbescheid Okt. 2028", "Table 2 · Oct 2028 Assessment"), isExpanded: $showT2) {
                    VStack(spacing: 6) {
                        rowLine(L("Basis-zvE vor Hebeln", "Base zvE Before Levers"), eur(engine.result.baseZveBeforeLevers))
                        rowLine(L("Basis-zvE nach Hebeln", "Base zvE After Levers"), eur(engine.result.baseZveAfterLevers))
                        rowLine(L("Endgültige Abfindungssteuer", "Final Severance Tax"), eur(engine.result.finalTaxOnAbfindung))
                        rowLine(L("Finanzamt-Erstattung Okt. 2028", "Oct 2028 Tax Refund"), eur(engine.result.finanzamtRefundOct2028, signed: true), bold: true)
                    }
                    .padding(.top, 6)
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

                DisclosureGroup(L("Tabelle 3 · Bank-Liquidität 2027–2028", "Table 3 · Bank Cash 2027–2028"), isExpanded: $showT3) {
                    VStack(spacing: 6) {
                        rowLine(L("Sofort-Netto 2027", "Upfront Net 2027"), eur(engine.result.sofortNetto2027))
                        if engine.result.kvPrepayCashOut2027 > 0 {
                            rowLine(L("KV/PV-Vorauszahlung (2027)", "KV/PV Prepayment (2027)"), eur(-engine.result.kvPrepayCashOut2027))
                        }
                        if engine.result.effRuerup > 0 {
                            rowLine(L("Rürup-Einzahlung (2027)", "Rürup Contribution (2027)"), eur(-engine.result.effRuerup))
                        }
                        rowLine(L("Kontostand Ende 2027", "Bank Cash End 2027"), eur(engine.result.bankCashEnd2027), bold: true)
                        rowLine(L("Kontostand Ende 2028", "Bank Cash End 2028"), eur(engine.result.bankCashEnd2028), bold: true)
                    }
                    .padding(.top, 6)
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))

                if AppConfig.enableProModules && engine.result.lockedRetirementCapital > 0 {
                    DisclosureGroup(L("Tabelle 4 · Gebundenes Altersvorsorge-Kapital", "Table 4 · Locked Retirement Capital"), isExpanded: $showT4) {
                        VStack(spacing: 6) {
                            if engine.result.effBav > 0 { rowLine("bAV", eur(engine.result.effBav)) }
                            if engine.result.effDrv > 0 { rowLine("DRV V0210", eur(engine.result.effDrv)) }
                            if engine.result.effRuerup > 0 { rowLine("Rürup", eur(engine.result.effRuerup)) }
                            rowLine(L("Gesamt gebunden (ohne KV/PV)", "Total Locked (excl. KV/PV)"), eur(engine.result.lockedRetirementCapital), bold: true)
                        }
                        .padding(.top, 6)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    onExportPDF(AppConfig.enableProModules, AppConfig.enableProModules)
                } label: {
                    Label(L("A4 PDF-Report erstellen & teilen", "Create & Share A4 PDF Report"), systemImage: "doc.richtext")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .padding(.bottom, 70)
        }
        .navigationTitle(L("Ergebnis", "Results"))
        .navigationBarTitleDisplayMode(.large)
    }

    private func kpiCard(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline.bold().monospacedDigit()).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func statLine(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.subheadline.bold().monospacedDigit()).foregroundStyle(color)
        }
    }

    private func rowLine(_ label: String, _ value: String, bold: Bool = false) -> some View {
        HStack {
            Text(label).font(bold ? .subheadline.weight(.semibold) : .subheadline)
            Spacer()
            Text(value).font((bold ? Font.subheadline.bold() : Font.subheadline).monospacedDigit())
        }
    }
}

// MARK: - Tab 4: Runway (Pro Interactive Module)

struct RunwayTabView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SectionCard(title: L("C · Cash-Burn Parameter", "C · Cash-Burn Parameters")) {
                    CompactSliderRow(
                        title: L("Monatliche Ausgaben", "Monthly Expenses"),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.monthlyExpenses,
                        range: 1_500...10_000,
                        step: 100,
                        valueFormatter: { "\(eur($0))/Mo" }
                    )
                    Stepper(L("ALG-1-Anspruch: \(engine.input.alg1ClaimMonths) Mon.", "ALG 1 Claim: \(engine.input.alg1ClaimMonths) mo"),
                            value: $engine.input.alg1ClaimMonths, in: 6...24)
                        .font(.subheadline)

                    HStack {
                        Text(L("GKV nach ALG 1", "GKV After ALG 1"))
                            .font(.subheadline.weight(.medium))
                        InfoIconButton(topic: .postAlg1Gkv, selectedTopic: $selectedInfoTopic)
                        Spacer()
                        Picker("", selection: $engine.input.postAlg1GkvMode) {
                            ForEach(PostAlg1GkvMode.allCases) { m in
                                Text(m.displayName).tag(m)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    if engine.input.postAlg1GkvMode == .individuell {
                        CompactSliderRow(
                            title: L("Eigene GKV/PV nach ALG 1", "Custom GKV/PV After ALG 1"),
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.customPostGkvMonthly,
                            range: 0...1_400,
                            step: 20,
                            valueFormatter: { "\(eur($0))/Mo" }
                        )
                    }

                    CompactSliderRow(
                        title: L("Real-Rendite / Inflation p.a.", "Real Return / Inflation p.a."),
                        topic: .realReturnInflation,
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.realReturnPct,
                        range: -3.0...6.0,
                        step: 0.5,
                        valueFormatter: { pct($0, signed: true) }
                    )
                }

                SectionCard(title: L("Konto-Liquiditätsverlauf (60 Mon.)", "Liquidity Timeline (60 mo)")) {
                    HStack {
                        Text("🐢 \(L("Standard", "Standard")): \(engine.result.standardRunwayMonths) Mon.")
                            .font(.caption.bold())
                        Spacer()
                        Text("🏃 \(L("Sprinter", "Sprinter")): \(engine.result.sprinterRunwayMonths) Mon.")
                            .font(.caption.bold())
                            .foregroundStyle(.blue)
                        InfoIconButton(topic: .liquidityTimeline, selectedTopic: $selectedInfoTopic)
                    }

                    Chart(engine.result.runwayPoints) { pt in
                        AreaMark(
                            x: .value("Monat", pt.month),
                            y: .value("Standard", pt.standardCash)
                        )
                        .foregroundStyle(Color.teal.opacity(0.25))
                        LineMark(
                            x: .value("Monat", pt.month),
                            y: .value("Standard", pt.standardCash)
                        )
                        .foregroundStyle(Color.teal)
                        LineMark(
                            x: .value("Monat", pt.month),
                            y: .value("Sprinter", pt.sprinterCash)
                        )
                        .foregroundStyle(Color.blue)
                    }
                    .frame(height: 190)

                    HStack {
                        Text(L("Kumul. Real-Zins-Effekt:", "Cumulative Real Return Impact:"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(eur(engine.result.realReturnCumulativeImpact, signed: true))
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(engine.result.realReturnCumulativeImpact >= 0 ? .green : .red)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .padding(.bottom, 70)
        }
        .navigationTitle(L("Reichweite", "Runway"))
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Tab 5: Job-Switch (Pro Interactive Module with 1-Way Sync)

struct JobSwitchTabView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var selectedInfoTopic: StatutoryTopic?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SectionCard(title: L("D · Gehalts-Switch Parameter", "D · Job-Switch Parameters")) {
                    if engine.result.isJobSwitchSynced {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(.blue)
                            Text(L("Synchronisiert aus Eingaben (Neu-Job 2027)", "Synced from Inputs (New Job 2027)"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.blue)
                            Spacer()
                            InfoIconButton(topic: .jobSwitchRules, selectedTopic: $selectedInfoTopic)
                        }
                        .padding(8)
                        .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))

                        HStack {
                            Text(L("Neues Jahresbrutto", "New Annual Gross")).font(.subheadline)
                            Spacer()
                            Text(eur(engine.result.syncedNewAnnualGross)).font(.subheadline.bold().monospacedDigit())
                        }
                        HStack {
                            Text(L("Pause vor Neustart", "Pause Before Restart")).font(.subheadline)
                            Spacer()
                            Text("🐢 \(engine.result.syncedPauseStandard)M · 🏃 \(engine.result.syncedPauseSprinter)M")
                                .font(.subheadline.bold().monospacedDigit())
                        }
                    } else {
                        CompactSliderRow(
                            title: L("Neues Jahresbrutto", "New Annual Gross"),
                            topic: .jobSwitchRules,
                            selectedInfoTopic: $selectedInfoTopic,
                            value: $engine.input.manualNewJobGrossAnnual,
                            range: 24_000...240_000,
                            step: 2_000,
                            valueFormatter: { eur($0) }
                        )
                        Stepper(L("Pause vor Neustart: \(engine.input.manualPauseMonths) Mon.", "Pause Before Restart: \(engine.input.manualPauseMonths) mo"),
                                value: $engine.input.manualPauseMonths, in: 0...24)
                            .font(.subheadline)
                    }

                    CompactSliderRow(
                        title: L("Gehaltswachstum p.a.", "Salary Growth p.a."),
                        selectedInfoTopic: $selectedInfoTopic,
                        value: $engine.input.salaryGrowthPct,
                        range: 0.0...6.0,
                        step: 0.5,
                        valueFormatter: { pct($0) }
                    )
                }

                SectionCard(title: L("15-Jahres Netto-Delta vs. Alter Job", "15-Year Net Delta vs. Old Job")) {
                    Chart(engine.result.switchPoints) { pt in
                        RuleMark(y: .value("Break-Even", 0))
                            .foregroundStyle(.secondary.opacity(0.5))
                            .lineStyle(StrokeStyle(dash: [4, 4]))
                        LineMark(
                            x: .value("Jahr", pt.year),
                            y: .value("Standard", pt.deltaStandard)
                        )
                        .foregroundStyle(.teal)
                        LineMark(
                            x: .value("Jahr", pt.year),
                            y: .value("Sprinter", pt.deltaSprinter)
                        )
                        .foregroundStyle(.blue)
                    }
                    .frame(height: 190)

                    HStack {
                        Text(L("Break-Even Standard:", "Break-Even Standard:"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(engine.result.breakEvenYearStandard > 0
                             ? L("Jahr \(engine.result.breakEvenYearStandard)", "Year \(engine.result.breakEvenYearStandard)")
                             : L("> 15 Jahre (dauerhaft vorn)", "> 15 years (permanently ahead)"))
                            .font(.caption.bold())
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .padding(.bottom, 70)
        }
        .navigationTitle(L("Gehalts-Switch", "Job-Switch"))
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Guideline 2.1 Safe Full-Color Bilingual Educational Guide Tabs (Free v1.0)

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
                        subtitle: L("Wie Sie die Fünftelregelung (§ 34 EStG) gezielt verstärken", "How to amplify the Fifth Rule (§ 34 EStG)")
                    )
                    guideCard(
                        title: L("1. bAV (§ 3 Nr. 63 EStG)", "1. Company Pension bAV (§ 3 No. 63)"),
                        body: L("Bis zu 50.976 € (2027) steuerfrei aus der Abfindung umwandeln. Spart sofort 2027er Lohnsteuer — kein Warten auf Okt. 2028.",
                                "Convert up to €50,976 (2027) tax-free from severance. Saves 2027 payroll tax immediately — no waiting for Oct 2028."),
                        topic: .bav63
                    )
                    guideCard(
                        title: L("2. DRV V0210 (§ 187a SGB VI)", "2. DRV V0210 Buy-Back (§ 187a SGB VI)"),
                        body: L("Bei Arbeitgeber-Direktzahlung sind 50 % steuerfrei (§ 3 Nr. 28 EStG), ohne Ihr Rürup-Limit zu verbrauchen.",
                                "When paid directly by the employer, 50% is tax-free (§ 3 No. 28 EStG) without consuming your Rürup cap."),
                        topic: .drvV0210
                    )
                    guideCard(
                        title: L("3. KV/PV-Vorauszahlung (§ 10 Abs. 1 Nr. 3 S. 5)", "3. Health/Care Prepayment (§ 10 EStG)"),
                        body: L("Als Selbstzahler (Freiwillig GKV: 96 % absetzbar; PKV: 80 % + Skonto) bis zu 3 Jahre vorauszahlen — Zahlung vor 22.12.2027. Nicht möglich bei Pflicht-GKV.",
                                "Self-payers (Voluntary GKV: 96% deductible; PKV: 80% + discount) can prepay up to 3 years before Dec 22, 2027. Not available for mandatory GKV."),
                        topic: .kvPrepayment10
                    )
                    guideCard(
                        title: L("4. Rürup / Basisrente (§ 10 Abs. 3 EStG)", "4. Rürup Pension (§ 10 Para. 3 EStG)"),
                        body: L("Bis zu 32.308 € (Einzel) / 64.616 € (Splitting) abzgl. gesetzlicher RV. Im Basis-zvE-Sweet-Spot sind >100 % Erstattung möglich — Kapital bleibt aber bis zur Rente gebunden.",
                                "Up to €32,308 (Single) / €64,616 (Joint) minus statutory pension. In the base-zvE sweet-spot, >100% refund is possible — capital is locked until retirement."),
                        topic: .ruerup10
                    )
                    guideCard(
                        title: L("5. PV-IAB (§ 7g EStG)", "5. Commercial Solar PV-IAB (§ 7g EStG)"),
                        body: L("50 % Investitionsabzugsbetrag (max. 200.000 € bei 400.000 € Kaufpreis) für gewerbliche Photovoltaik mit 3-Jahres-Investitionsfrist.",
                                "50% investment deduction (max €200,000 on €400,000 purchase) for commercial solar PV with a 3-year acquisition window."),
                        topic: .pvIab7g
                    )

                case .runway:
                    guideHeader(
                        icon: "hourglass",
                        color: .teal,
                        title: L("Reichweiten- & Cash-Burn-Guide", "Runway & Cash-Burn Guide"),
                        subtitle: L("Wie lange trägt Ihre Abfindung über Ruhenszeit, ALG 1 & Auszeit?", "How long does your severance last across suspension, ALG 1 & gap?")
                    )
                    guideCard(
                        title: L("Phase 1 · Gehalt & Ruhenszeit (§ 158 SGB III)", "Phase 1 · Salary & Suspension (§ 158 SGB III)"),
                        body: L("Bei verkürzter Kündigungsfrist (Sprinter) ruht ALG 1. Pflicht-GKV gewährt 1 Monat beitragsfreien Übergang (§ 19 Abs. 2 SGB V); Freiwillig GKV/PKV zahlen ab Monat 1.",
                                "Shortening the notice period (Sprinter) suspends ALG 1. Mandatory GKV grants 1 free transition month (§ 19 SGB V); Voluntary GKV/PKV pay from month 1."),
                        topic: .sprinterLegal
                    )
                    guideCard(
                        title: L("Phase 2 · ALG 1 & Oktober-2028-Peak", "Phase 2 · ALG 1 & Oct 2028 Refund Peak"),
                        body: L("ALG 1 deckt 60 % / 67 % des pauschalierten Nettos (max. 8.850 €/Mo BBG 2027). Im Okt. 2028 fließt die Fünftel-Erstattung vom Finanzamt direkt aufs Konto.",
                                "ALG 1 covers 60%/67% of standardized net (capped at €8,850/mo in 2027). In Oct 2028, the Fifth-Rule tax refund boosts your cash balance."),
                        topic: .liquidityTimeline
                    )
                    guideCard(
                        title: L("Phase 3 · Privatier & GKV nach ALG 1", "Phase 3 · Self-Funded & Post-ALG-1 GKV"),
                        body: L("Nach ALG 1 greift die freiwillige GKV (~280 €/Mo Mindestbeitrag, falls keine Familienversicherung) plus Real-Rendite / Inflation p.a. nach Steuern.",
                                "After ALG 1, voluntary GKV applies (~€280/mo minimum if no family insurance) alongside after-tax real return / inflation p.a."),
                        topic: .postAlg1Gkv
                    )

                case .jobSwitch:
                    guideHeader(
                        icon: "arrow.triangle.swap",
                        color: .indigo,
                        title: L("Gehalts-Switch & Break-Even Guide", "Job-Switch & Break-Even Guide"),
                        subtitle: L("Ab welchem Jahr holt der alte Job Ihre Abfindung wieder auf?", "In which year does staying in your old job catch up to severance?")
                    )
                    guideCard(
                        title: L("15-Jahres-Vermögensvergleich", "15-Year Wealth Trajectory"),
                        body: L("Vergleicht das kumulierte Netto im alten Job gegen Abfindung + Auszeit + neues (ggf. geringeres) Gehalt bei symmetrischem Gehaltswachstum p.a.",
                                "Compares cumulative net wealth in your old job against severance + gap + new (potentially lower) salary with symmetric annual salary growth."),
                        topic: .jobSwitchRules
                    )
                    guideCard(
                        title: L("§ 32b Progressionsvorbehalt & Timing", "§ 32b Progression & Job Timing"),
                        body: L("Ein späterer Jobstart im Jahr 2027 oder erst ab Jan. 2028 senkt Ihr 2027er Basis-zvE und erhöht die Steuerersparnis aus der Fünftelregelung.",
                                "Starting a new job later in 2027 or in Jan 2028 lowers your 2027 base taxable income and increases your Fifth-Rule tax refund."),
                        topic: .alg1Rules
                    )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .padding(.bottom, 70)
        }
        .navigationTitle(tabTitle)
        .navigationBarTitleDisplayMode(.large)
    }

    private var tabTitle: String {
        switch kind {
        case .tax: return L("Steuer-Guide", "Tax Guide")
        case .runway: return L("Reichweite", "Runway Guide")
        case .jobSwitch: return L("Gehalts-Switch", "Switch Guide")
        }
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

// MARK: - Settings Sheet (Live Deutsch | English Switcher, Theme, Reset, PDF, Recht 2027)

struct SettingsSheetView: View {
    @Bindable var engine: TaxEngineHost
    @Binding var themeMode: String
    @Binding var selectedInfoTopic: StatutoryTopic?
    let onExportPDF: (Bool, Bool) -> Void

    @State private var loc = LocalizationManager.shared
    @State private var includeRunwayPDF: Bool = true
    @State private var includeSwitchPDF: Bool = true
    @State private var showResetConfirm: Bool = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Sprache / Language", "Language / Sprache")) {
                    Picker(L("Sprache", "Language"), selection: $loc.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.label).tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(L("Darstellung", "Appearance")) {
                    Picker(L("Theme", "Theme"), selection: $themeMode) {
                        Text(L("System", "System")).tag("system")
                        Text(L("Hell", "Light")).tag("light")
                        Text(L("Dunkel", "Dark")).tag("dark")
                    }
                    .pickerStyle(.segmented)
                }

                Section(L("A4 PDF-Report", "A4 PDF Report")) {
                    if AppConfig.enableProModules {
                        Toggle(L("Seite Reichweite einbeziehen", "Include Runway Page"), isOn: $includeRunwayPDF)
                        Toggle(L("Seite Gehalts-Switch einbeziehen", "Include Job-Switch Page"), isOn: $includeSwitchPDF)
                    }
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            onExportPDF(includeRunwayPDF, includeSwitchPDF)
                        }
                    } label: {
                        Label(L("A4 PDF erstellen & teilen", "Create & Share A4 PDF"), systemImage: "doc.richtext")
                    }
                }

                Section(L("Recht & Hinweise", "Legal & Statutory Info")) {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            selectedInfoTopic = .law2027
                        }
                    } label: {
                        Label(L("Rechengrößen & Recht 2027 (§ 2 StBerG)", "2027 Statutory Parameters (§ 2 StBerG)"), systemImage: "scale.3d")
                    }

                    HStack {
                        Text("Version")
                        Spacer()
                        Text("AbfindungsPilot \(AppConfig.appVersion)")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label(L("Alle Eingaben zurücksetzen", "Reset All Inputs"), systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .navigationTitle(L("Einstellungen", "Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
            .confirmationDialog(
                L("Alle Eingaben auf Standardwerte zurücksetzen?", "Reset all inputs to default values?"),
                isPresented: $showResetConfirm,
                titleVisibility: .visible
            ) {
                Button(L("Zurücksetzen", "Reset"), role: .destructive) {
                    engine.resetToDefaults()
                }
                Button(L("Abbrechen", "Cancel"), role: .cancel) {}
            }
        }
    }
}

// MARK: - Reusable UI Components

struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.primary)
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct CompactSliderRow: View {
    let title: String
    var topic: StatutoryTopic? = nil
    @Binding var selectedInfoTopic: StatutoryTopic?
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let valueFormatter: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .lineLimit(1)
                if let topic {
                    InfoIconButton(topic: topic, selectedTopic: $selectedInfoTopic)
                }
                Spacer()
                Text(valueFormatter(value))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(.blue)
            }
            Slider(value: $value, in: range, step: step)
        }
    }
}

// MARK: - Light-Mode Multi-Page A4 Vector PDF Export (ImageRenderer)

struct PDFReportGenerator {
    static let pageWidth: CGFloat = 595.2   // A4 width at 72 dpi
    static let pageHeight: CGFloat = 841.8  // A4 height at 72 dpi

    @MainActor
    static func generate(
        input: SimulationInput,
        result: SimulationResult,
        includeRunway: Bool,
        includeSwitch: Bool
    ) -> URL? {
        var pages: [AnyView] = []

        pages.append(AnyView(
            PDFPageSummaryView(input: input, result: result)
                .frame(width: pageWidth, height: pageHeight)
                .background(Color.white)
                .environment(\.colorScheme, .light)
        ))

        if AppConfig.enableProModules && !result.leverBars.isEmpty {
            pages.append(AnyView(
                PDFPageLeversView(input: input, result: result)
                    .frame(width: pageWidth, height: pageHeight)
                    .background(Color.white)
                    .environment(\.colorScheme, .light)
            ))
        }

        if AppConfig.enableProModules && (includeRunway || includeSwitch) {
            pages.append(AnyView(
                PDFPageRunwaySwitchView(result: result, includeRunway: includeRunway, includeSwitch: includeSwitch)
                    .frame(width: pageWidth, height: pageHeight)
                    .background(Color.white)
                    .environment(\.colorScheme, .light)
            ))
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("AbfindungsPilot_2027_Report.pdf")

        var box = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        guard let consumer = CGDataConsumer(url: url as CFURL),
              let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else {
            return nil
        }

        for page in pages {
            let renderer = ImageRenderer(content: page)
            renderer.scale = 2.0
            renderer.render { size, renderInContext in
                var mediaBox = CGRect(origin: .zero, size: size)
                ctx.beginPage(mediaBox: &mediaBox)
                renderInContext(ctx)
                ctx.endPage()
            }
        }
        ctx.closePDF()
        return url
    }
}

private struct PDFPageSummaryView: View {
    let input: SimulationInput
    let result: SimulationResult

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("AbfindungsPilot 2027 · \(AppConfig.appVersion)")
                        .font(.title2.bold())
                        .foregroundStyle(.black)
                    Text(L("Abfindungs- & Steuer-Report (EStG / SGB 2027)", "Severance & Tax Simulation Report (2027)"))
                        .font(.caption)
                        .foregroundStyle(.gray)
                }
                Spacer()
                Text(Date.now.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.gray)
            }

            Divider()

            HStack(spacing: 10) {
                pdfKpi(L("Brutto-Abfindung", "Gross Severance"), eur(result.effectiveBruttoAbfindung), .black)
                pdfKpi(L("Sofort-Netto 2027", "Upfront Net 2027"), eur(result.sofortNetto2027), .orange)
                pdfKpi(L("FA Okt. 2028", "Refund Oct 2028"), eur(result.finanzamtRefundOct2028, signed: true), .green)
                pdfKpi(L("Optimal-Netto", "Total Net"), eur(result.optimalNettoTotal), .blue)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L("1. Basisdaten", "1. Core Inputs")).font(.headline).foregroundStyle(.black)
                pdfRow(L("Altes Monatsbrutto", "Old Monthly Gross"), eur(input.altesMonatsgehalt))
                pdfRow(L("Austrittsmonat 2027", "Exit Month 2027"), "\(LocalizationManager.shared.monthShort(input.austrittMonat2027)) 2027")
                pdfRow(L("GKV vor Austritt", "Pre-Exit Health Ins."), input.preExitGkv.displayName)
                pdfRow(L("Veranlagung", "Tax Filing"), input.isSplitting ? L("Splittingtarif", "Joint Splitting") : L("Grundtarif", "Single"))
                if input.extraWerbungskosten > 0 {
                    pdfRow(L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> €1,430)"), eur(input.extraWerbungskosten))
                }
                if input.churchTaxRemission50 && result.churchTaxSavedByRemission > 0 {
                    pdfRow(L("50 % Kirchensteuer-Teilerlass", "50% Church Tax Remission"), eur(result.churchTaxSavedByRemission, signed: true))
                }
            }
            .padding(12)
            .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 6) {
                Text(L("2. Steuer- & Liquiditätsbilanz 2027–2028", "2. Tax & Liquidity Summary 2027–2028"))
                    .font(.headline)
                    .foregroundStyle(.black)
                pdfRow(L("Vorläufige Lohnsteuer 2027", "Upfront Payroll Tax 2027"), eur(-result.upfrontTax2027))
                pdfRow(L("Endgültige Steuer (§ 34 Fünftel)", "Final Tax (§ 34 Fifth Rule)"), eur(-result.finalTaxOnAbfindung))
                pdfRow(L("Finanzamt-Erstattung Okt. 2028", "Oct 2028 Tax Refund"), eur(result.finanzamtRefundOct2028, signed: true))
                pdfRow(L("Bank-Liquidität Ende 2027", "Bank Cash End 2027"), eur(result.bankCashEnd2027))
                pdfRow(L("Bank-Liquidität Ende 2028", "Bank Cash End 2028"), eur(result.bankCashEnd2028))
            }
            .padding(12)
            .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

            if input.turboEnabled && !result.waterfall.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("3. Sprinter-Option Netto-Brücke", "3. Sprinter Net Bridge")).font(.headline).foregroundStyle(.black)
                    ForEach(result.waterfall) { item in
                        pdfRow(item.label, eur(item.delta, signed: true))
                    }
                }
                .padding(12)
                .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            Spacer()

            Text(L(
                "Hinweis gemäß § 2 StBerG: Unverbindliche Modellrechnung auf Basis der Rechengrößen 2027. Keine Steuer- oder Rechtsberatung.",
                "Notice per § 2 StBerG: Non-binding simulation based on projected 2027 parameters. Not tax or legal advice."
            ))
            .font(.caption2)
            .foregroundStyle(.gray)
        }
        .padding(32)
    }

    private func pdfKpi(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(.gray)
            Text(value).font(.subheadline.bold().monospacedDigit()).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
    }

    private func pdfRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.black)
            Spacer()
            Text(value).font(.caption.bold().monospacedDigit()).foregroundStyle(.black)
        }
    }
}

private struct PDFPageLeversView: View {
    let input: SimulationInput
    let result: SimulationResult

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("5-Hebel Steuer-Optimierung (Option A)", "5-Lever Tax Optimization (Option A)"))
                .font(.title3.bold())
                .foregroundStyle(.black)
            Divider()
            OptionALeverBarChartCard(bars: result.leverBars)
            Spacer()
        }
        .padding(32)
    }
}

private struct PDFPageRunwaySwitchView: View {
    let result: SimulationResult
    let includeRunway: Bool
    let includeSwitch: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("Reichweite & Gehalts-Switch", "Runway & Job-Switch"))
                .font(.title3.bold())
                .foregroundStyle(.black)
            Divider()
            if includeRunway {
                Text("\(L("Reichweite Standard", "Standard Runway")): \(result.standardRunwayMonths) Mon. · \(L("Sprinter", "Sprinter")): \(result.sprinterRunwayMonths) Mon.")
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
            }
            if includeSwitch {
                Text("\(L("Break-Even Standard", "Break-Even Standard")): \(result.breakEvenYearStandard > 0 ? "\(result.breakEvenYearStandard) J." : "> 15 J.")")
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
            }
            Spacer()
        }
        .padding(32)
    }
}

// MARK: - Share Sheet Helpers

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
