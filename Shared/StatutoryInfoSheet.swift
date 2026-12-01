import SwiftUI

// MARK: - Statutory Info Topics & Sheet

enum StatutoryTopic: String, Identifiable {
    case law2027
    case tariffSplitting
    case werbungskosten2027
    case churchTaxRemission
    case preExitGkv
    case agFiktiv
    case sprinterLegal
    case sprinterWaterfall
    case alg1Rules
    case reichweiteOverview
    case reichweiteLogic
    case jobSwitchOverview
    case solverModes
    case bav63
    case ruerup10
    case drvV0210
    case pvIab7g
    case kvPrepayment10
    case postAlg1Gkv
    case realReturnInflation
    case liquidityTimeline
    case vorsorgeKapital

    var id: String { rawValue }
}

private struct StatutoryInfoContent {
    let title: String
    let subtitle: String
    let sections: [(heading: String, body: String)]
}

private func infoContent(for topic: StatutoryTopic) -> StatutoryInfoContent {
    switch topic {
    case .law2027:
        return StatutoryInfoContent(
            title: "2027 Statutory Tax Parameters",
            subtitle: "EStG §§ 32a, 32b, 34, 10, 7g · SGB III & SGB V",
            sections: [
                ("2027 Income Tax Schedule (§ 32a EStG)",
                 "Basic tax-free allowance: 12,564 € (Splitting: 25,128 €). Top marginal rate: 42% from 70,600 € and 45% from 285,000 € (single filing)."),
                ("One-Fifth Rule (§ 34 EStG) & § 32b EStG",
                 "Tax relief for extraordinary severance income paid in a lump sum within one calendar year. Unemployment benefits (ALG 1) received in 2027 enter the progressive tax rate calculation via § 32b Abs. 2 EStG."),
                ("Lump-Sum Concentration & 10% Rule",
                 "Splitting a severance payout across two calendar years generally forfeits § 34 EStG relief unless the smaller installment is minor (≤ 10% of the main payment). Shifting 100% into January of the following year preserves full § 34 relief."),
                ("Legal Disclaimer (§ 2 StBerG)",
                 "Non-binding mathematical simulation based on 2027 German statutory parameters. Does not constitute tax or legal advice.")
            ]
        )
    case .tariffSplitting:
        return StatutoryInfoContent(
            title: "Single Tariff vs. Joint Splitting",
            subtitle: "§ 32a Abs. 5 EStG · Partner Income & § 34",
            sections: [
                ("Impact on Severance Tax",
                 "Under joint filing (Ehegattensplitting), combined taxable income is halved, taxed on the single schedule, and doubled. Depending on your partner's 2027 income, joint filing can increase or reduce § 34 severance tax savings compared to single filing.")
            ]
        )
    case .werbungskosten2027:
        return StatutoryInfoContent(
            title: "Additional Work-Related Expenses (> 1,430 €)",
            subtitle: "§ 9a EStG · Employee Flat Deduction & Exit Costs",
            sections: [
                ("1,430 € Flat Deduction Already Included",
                 "The engine already deducts the 2027 employee flat allowance (Arbeitnehmer-Pauschbetrag of 1,430 €) automatically. Only expenses above 1,430 € generate additional tax relief."),
                ("Eligible Exit & Job-Search Expenses",
                 "Enter only the amount exceeding 1,430 € — such as employment lawyer fees for the severance agreement, tax advisory costs, outplacement/career coaching, or job application expenses. Lowering base income also amplifies § 34 one-fifth rule savings.")
            ]
        )
    case .churchTaxRemission:
        return StatutoryInfoContent(
            title: "50% Church Tax Partial Remission",
            subtitle: "Kirchensteuer-Teilerlass on Severance (§ 34 EStG)",
            sections: [
                ("What Is Remitted (50% Rule)",
                 "Almost all Protestant regional churches (Landeskirchen) and most Catholic dioceses grant a discretionary 50% remission (Teilerlass) of the church tax attributable to extraordinary severance income."),
                ("Discretionary — No Automatic Legal Entitlement",
                 "The partial remission is an equitable relief decision by the church authority, not an automatic statutory right. Some dioceses grant higher reductions from age 55 or in cases of special hardship."),
                ("Eligibility Requirements",
                 "• Active church membership at the time of application (leaving the church beforehand normally disqualifies the request).\n• Finalized 2027 income tax assessment (bestandskräftiger Steuerbescheid) and full prior payment of the assessed church tax."),
                ("How & Where to Apply (Not at the Finanzamt)",
                 "Submit an informal written application (or online form) retroactively to your competent Landeskirche, diocese, or Kirchensteueramt (listed in the legal remedies notice of your tax assessment), enclosing copies of your tax assessment and severance agreement."),
                ("Special Expense Deduction (§ 10 Abs. 1 Nr. 4 EStG) & Bavaria",
                 "Any church tax refunded reduces your deductible church tax special expenses in the year of receipt (Erstattungsüberhang), slightly reducing the multi-year net benefit below a pure 50%. In Bavaria, where no statutory church-tax cap exists, Bavarian church tax offices also review 50% severance remissions on application.")
            ]
        )
    case .preExitGkv:
        return StatutoryInfoContent(
            title: "Health Insurance Before Exit & Waiting Period",
            subtitle: "SGB V · 1-Month Post-Employment Coverage & Voluntary Rates",
            sections: [
                ("Mandatory GKV vs. Voluntary GKV / Private PKV",
                 "For employees in mandatory statutory health insurance (Pflicht-GKV), § 19 Abs. 2 SGB V generally provides up to 1 month of free post-employment coverage before voluntary contributions apply during a Sprinter waiting period.")
            ]
        )
    case .agFiktiv:
        return StatutoryInfoContent(
            title: "Employer Reference Salary (Payroll Withholding)",
            subtitle: "Provisional 2027 Wage Tax Deduction",
            sections: [
                ("Auto-Default vs. Manual Override",
                 "If left on Auto, the engine derives a realistic reference salary from your 2027 annual gross income. Any over- or under-withheld wage tax is reconciled in your final 2028 income tax assessment.")
            ]
        )
    case .sprinterLegal:
        return StatutoryInfoContent(
            title: "Sprinter Option (Early Exit)",
            subtitle: "Sprinter Bonus & Earlier Termination Date",
            sections: [
                ("How It Works",
                 "Exiting before the end of your contractual notice period generates an additional severance bonus (Factor × Monthly Gross × Notice Months) while foregoing regular notice-period salary and potentially triggering ALG 1 waiting/suspension periods.")
            ]
        )
    case .sprinterWaterfall:
        return StatutoryInfoContent(
            title: "Sprinter Net Bridge (Waterfall)",
            subtitle: "Net Bonus, One-Fifth Leverage & Opportunity Costs",
            sections: [
                ("Net Balance Breakdown",
                 "Compares immediate Sprinter exit against serving the full notice period: + Net Sprinter Bonus and + One-Fifth Rule leverage, minus foregone net salary, voluntary GKV during the waiting period, lost statutory pension points, and optional ALG 1 suspension.")
            ]
        )
    case .alg1Rules:
        return StatutoryInfoContent(
            title: "Sprinter: Waiting Period, Suspension & Severance Share",
            subtitle: "§§ 143a, 159 SGB III · Age, Tenure & 9M ALG 1",
            sections: [
                ("1. Waiting Period (Ruhenszeit, § 143a SGB III)",
                 "Applies when exiting early with severance before the regular notice period would have ended. During Ruhenszeit, ALG 1 is paused (0 €) to prevent double compensation alongside the fictional notice period."),
                ("2. Suspension Period (Sperrzeit, § 159 SGB III)",
                 "Voluntary resignation or a termination agreement without important cause can trigger a 12-week (~3-month) suspension.\n• Concurrent timing: Sperrzeit runs concurrently from exit within a longer Ruhenszeit rather than stacking on top.\n• Entitlement reduction (e.g. 12M → 9M): Total ALG 1 benefit duration is reduced by the suspension period."),
                ("3. Disclaimer (§ 2 StBerG)",
                 "Non-binding simulation. Binding terms depend on your termination agreement and the official Federal Employment Agency (Agentur für Arbeit) notice.")
            ]
        )
    case .reichweiteOverview:
        return StatutoryInfoContent(
            title: "Runway (Survival Without a Job)",
            subtitle: "Standard (Notice Period) vs. Sprinter (Immediate Exit)",
            sections: [
                ("What This Tab Models",
                 "Calculates how many months your liquid net capital from severance, salary, and tax refunds covers your living expenses — comparing Standard vs. Sprinter."),
                ("Starting Cash & Day-0 Outflow",
                 "Starts from 2027 Immediate Net minus Rürup, health-insurance prepayments, and any Day-0 one-time expense. Money spent on Day 0 earns no interest."),
                ("The 3 Timeline Phases",
                 "• Notice / Waiting Phase: Standard continues regular salary (optionally saving surplus); Sprinter bridges the waiting period.\n• ALG 1 Phase: Monthly cash burn = Expenses − Net ALG 1.\n• Privateer Phase: Full Expenses + Post-ALG 1 Health Insurance until depleted."),
                ("Oct 2028 Tax Refund & Real Return",
                 "Your income tax refund arrives in October 2028 (checked by the Oct 2028 Bridge milestone). Real Return p.a. (after tax) compounds or erodes the remaining monthly cash balance.")
            ]
        )
    case .reichweiteLogic:
        return StatutoryInfoContent(
            title: "Runway: Severance Buffer & Minimum Bridge Logic",
            subtitle: "Cash-Burn Phases, 3-Month Minimum & ALG 1",
            sections: [
                ("1. Day-0 One-Time Outflows",
                 "Day-0 lump-sum outflows (debt payoff, Rürup, multi-year health insurance prepayment) are deducted upfront."),
                ("2. Sprinter / Waiting Phase",
                 "Remaining liquid buffer bridges the initial Sprinter/waiting phase against your monthly net comparison salary. Any surplus beyond the notice period stays in cash and extends later phases."),
                ("3. ALG 1 & Privateer Phases",
                 "After the initial phase, remaining ALG 1 months run at (Expenses − Net ALG 1), followed by (Expenses + Post-ALG 1 Health Insurance) — automatically set to 0 € during any prepaid health insurance months.")
            ]
        )
    case .jobSwitchOverview:
        return StatutoryInfoContent(
            title: "Job-Switch & Break-Even",
            subtitle: "Cumulative Wealth Comparison on Salary Change",
            sections: [
                ("What This Tab Answers",
                 "\"How long do I remain financially ahead if I take the severance package and switch to a job with a different salary?\""),
                ("1-Way Sync From Inputs",
                 "If you selected a New Job in 2027 on the Inputs tab, New Annual Gross (Monthly × 12) and Pause Before Restart sync automatically. Select No New Job in 2027 to enter post-2027 job offers freely here."),
                ("Break-Even Point (0 € Threshold)",
                 "As long as the curve stays above 0 €, your severance head start outweighs a lower new salary. Break-Even shows the exact year and month when cumulative earnings equalize.")
            ]
        )
    case .solverModes:
        return StatutoryInfoContent(
            title: "Optimization Modes",
            subtitle: "Manual, Liquidity, Optimal Net & Retirement",
            sections: [
                ("Mode Overview",
                 "Selects preset allocations across bAV (§ 3 Nr. 63), Rürup (§ 10), DRV V0210, and PV-IAB (§ 7g), or allows full manual control.")
            ]
        )
    case .bav63:
        return StatutoryInfoContent(
            title: "Occupational Pension Conversion (§ 3 Nr. 63 EStG)",
            subtitle: "Tax-Free Severance Multiplier Rule",
            sections: [
                ("Tax Impact",
                 "Reduces taxable severance gross up to the statutory cap (2027 max: 50,976 € with 10+ years of service), immediately lowering employer payroll withholding.")
            ]
        )
    case .ruerup10:
        return StatutoryInfoContent(
            title: "Rürup / Basic Pension (§ 10 Abs. 3 EStG)",
            subtitle: "Special Expense Deduction & Lifelong Lock-Up",
            sections: [
                ("Tax Relief & Capital Lock-Up",
                 "Reduces taxable base income up to the statutory cap (minus statutory pension contributions). Contributed capital is permanently locked into a lifelong annuity.")
            ]
        )
    case .drvV0210:
        return StatutoryInfoContent(
            title: "Statutory Pension Buyback (DRV Form V0210)",
            subtitle: "§ 187a SGB VI · Offset Early-Retirement Penalties From Age 50",
            sections: [
                ("Tax Treatment",
                 "Direct employer payment into DRV is 50% tax-free (§ 3 Nr. 28 EStG); the remaining 50% is taxed under the § 34 one-fifth rule."),
                ("Form V0210 & Eligibility",
                 "Requires at least 35 insurance years by retirement. Only the official written DRV calculation notice (V0210) is binding.")
            ]
        )
    case .pvIab7g:
        return StatutoryInfoContent(
            title: "Investment Deduction Amount (§ 7g EStG)",
            subtitle: "50% Deduction on Planned Business/Solar Assets",
            sections: [
                ("Tax Impact",
                 "Reduces 2027 taxable base income by up to 50% of planned acquisition costs with 0 € cash outflow in 2027 (observe the 3-year investment deadline).")
            ]
        )
    case .kvPrepayment10:
        return StatutoryInfoContent(
            title: "Health & Care Insurance Prepayment (§ 10 Abs. 1 Nr. 3 S. 5 EStG)",
            subtitle: "Up to 3 Years Advance Payment · Mandatory vs. Voluntary vs. PKV",
            sections: [
                ("1. Eligibility by Insurance Status",
                 "• Mandatory Statutory (Pflicht-GKV): Not possible while employed in mandatory GKV (deducted strictly via employer payroll). Becomes usable after exit once insured as a voluntary self-payer (Selbstzahler).\n• Voluntary Statutory (Freiwillig GKV): Possible as a self-payer for up to 3 years in advance if approved by your Krankenkasse. 96% of health insurance (with sick-pay) + 100% nursing care insurance are deductible. 0% prepayment discount (statutory funds cannot grant discounts).\n• Private Health Insurance (PKV): Possible at most PKV insurers for 1–3 years. ~80% base coverage + 100% care insurance are deductible. Many PKV insurers grant a prepayment discount (Skonto) of ~0.5%–4% (typically ~3%)."),
                ("2. Payment Deadline & Secondary Bonus",
                 "Payment must clear before December 22, 2027 (otherwise the § 11 EStG 10-day rule shifts the deduction to 2028; insurers often set Dec 15 cutoffs). In prepaid years (2028–2030), 0 € ongoing KV frees up your annual 1,900 € / 2,800 € bucket for other insurances (disability, liability)."),
                ("3. What Happens If You Start a New Job Later (2028–2030)?",
                 "• New Job in Mandatory GKV (salary below JAEG): Your self-payer status ends (PKV has a statutory special termination right upon mandatory GKV entry). The insurer refunds unused prepaid months (PKV reverses the discount on cancelled years). The refund is reported electronically and taxed as a reimbursement surplus (Erstattungsüberhang, § 10 Abs. 4b EStG) at your regular tax rate in the refund year — you still keep the rate arbitrage between your high 2027 § 34 severance year and a regular year.\n• New Job in Voluntary GKV or PKV (salary above JAEG): Stay a self-payer (Selbstzahler) rather than switching to employer-remitted payment. Your new employer pays its tax-free 50% employer subsidy directly to your bank account each month, replenishing your cash while the subsidy is reconciled as Erstattungsüberhang.")
            ]
        )
    case .postAlg1Gkv:
        return StatutoryInfoContent(
            title: "Health Insurance After ALG 1",
            subtitle: "Minimum Rate, Family Coverage or Custom",
            sections: [
                ("Monthly Cost",
                 "Once ALG 1 ends, ongoing health and care insurance contributions apply unless covered under family insurance (Familienversicherung).")
            ]
        )
    case .realReturnInflation:
        return StatutoryInfoContent(
            title: "Real Return p.a. (After Tax)",
            subtitle: "Net Return After Capital Gains Tax Minus Inflation",
            sections: [
                ("How It Works",
                 "Real Return equals your annual return after German capital gains tax (26.375% Abgeltungsteuer incl. Soli) minus inflation. It compounds monthly only on your remaining liquid cash balance after Day-0 outflows. Because monthly expenses stay constant in today's purchasing power, this single rate models interest, tax, and inflation without double-counting."),
                ("Practical German Benchmarks",
                 "• High-Yield Savings / Money Market (3.0% gross): ~2.2% after tax − 2.0% inflation ≈ +0.2% Real Return\n• Global Equity ETF (6.5% gross, 30% partial exemption): ~5.3% after tax − 2.0% inflation ≈ +3.3% Real Return\n• Checking Account (0.0% interest): 0.0% − 2.0% inflation = −2.0% Real Return")
            ]
        )
    case .liquidityTimeline:
        return StatutoryInfoContent(
            title: "2027 / 2028 Cash Liquidity Timeline",
            subtitle: "2027 Immediate Net, 2027 Salary & Oct 2028 Tax Refund",
            sections: [
                ("Cash Timing",
                 "Separates immediate 2027 net cash inflow from your final income tax settlement in 2028.")
            ]
        )
    case .vorsorgeKapital:
        return StatutoryInfoContent(
            title: "Retirement Capital (Future)",
            subtitle: "Locked Gross Capital in bAV, Rürup & DRV",
            sections: [
                ("Separated From Liquid Cash",
                 "Allocations to bAV, Rürup, or DRV build long-term retirement assets gross-for-net but are not available as liquid cash for near-term runway.")
            ]
        )
    }
}

struct InfoIconButton: View {
    let topic: StatutoryTopic
    @Binding var selectedTopic: StatutoryTopic?

    var body: some View {
        Button {
            selectedTopic = topic
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.caption)
                .foregroundStyle(.blue)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("More Information")
    }
}

struct StatutoryInfoSheetView: View {
    let topic: StatutoryTopic
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let content = infoContent(for: topic)
        NavigationStack {
            List {
                Section {
                    Text(content.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(content.sections.enumerated()), id: \.offset) { _, sec in
                    Section(sec.heading) {
                        Text(sec.body)
                            .font(.footnote)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .navigationTitle(content.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
