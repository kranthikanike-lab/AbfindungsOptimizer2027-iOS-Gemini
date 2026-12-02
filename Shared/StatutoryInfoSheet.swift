import SwiftUI

enum StatutoryTopic: String, Identifiable {
    case law2027
    case tariffSplitting
    case werbungskosten2027
    case churchTaxRemission
    case preExitGkv
    case agFiktiv
    case sprinterLegal
    case alg1Rules
    case solverModes
    case bav63
    case drvV0210
    case ruerup10
    case pvIab7g
    case kvPrepayment10
    case liquidityTimeline
    case postAlg1Gkv
    case realReturnInflation
    case jobSwitchRules

    var id: String { rawValue }

    var title: String {
        switch self {
        case .law2027:
            return L("Recht & Rechengrößen 2027", "Statutory Parameters 2027")
        case .tariffSplitting:
            return L("Splittingtarif & Fünftel-Falle", "Joint Splitting & Fifth-Rule Trap")
        case .werbungskosten2027:
            return L("Werbungskosten (> 1.430 €)", "Extra Work Expenses (> €1,430)")
        case .churchTaxRemission:
            return L("50 % Kirchensteuer-Teilerlass", "50% Church Tax Partial Remission")
        case .preExitGkv:
            return L("GKV vor Austritt (§ 19 Abs. 2 SGB V)", "Pre-Exit Health Insurance (§ 19 SGB V)")
        case .agFiktiv:
            return L("AG-Fiktivgehalt (Lohnsteuerabzug 2027)", "Employer Projected Salary (2027 Payroll)")
        case .sprinterLegal:
            return L("Sprinterklausel, Ruhens- & Sperrzeit", "Sprinter Clause, Suspension & Penalty")
        case .alg1Rules:
            return L("ALG 1, Sperrzeit & § 32b Progression", "Unemployment Benefit & § 32b Progression")
        case .solverModes:
            return L("5-Hebel Auto-Solver & Priorität", "5-Lever Auto-Solver & Priority")
        case .bav63:
            return L("bAV (§ 3 Nr. 63 EStG)", "Company Pension bAV (§ 3 No. 63 EStG)")
        case .drvV0210:
            return L("DRV V0210 (§ 187a SGB VI / § 3 Nr. 28)", "DRV V0210 Buy-Back (§ 187a SGB VI)")
        case .ruerup10:
            return L("Rürup / Basisrente (§ 10 Abs. 3 EStG)", "Rürup Pension (§ 10 Para. 3 EStG)")
        case .pvIab7g:
            return L("PV-IAB (§ 7g EStG)", "Commercial Solar IAB (§ 7g EStG)")
        case .kvPrepayment10:
            return L("KV/PV-Vorauszahlung (§ 10 Abs. 1 Nr. 3 S. 5)", "Health/Care Insurance Prepayment (§ 10)")
        case .liquidityTimeline:
            return L("Cash-Burn & Liquiditätsverlauf", "Cash-Burn & Liquidity Timeline")
        case .postAlg1Gkv:
            return L("GKV nach ALG 1 (Privatier-Phase)", "Health Insurance After ALG 1")
        case .realReturnInflation:
            return L("Real-Rendite / Inflation p.a. (nach Steuer)", "Real Return / Inflation p.a. (After Tax)")
        case .jobSwitchRules:
            return L("Gehalts-Switch & Break-Even", "Job-Switch & Break-Even Horizon")
        }
    }

    var badge: String {
        switch self {
        case .law2027: return "EStG / SGB 2027"
        case .tariffSplitting: return "§ 32a / § 34 EStG"
        case .werbungskosten2027: return "§ 9a EStG"
        case .churchTaxRemission: return "KiSt-Erlass"
        case .preExitGkv: return "§ 19 Abs. 2 SGB V"
        case .agFiktiv: return "§ 39b EStG"
        case .sprinterLegal: return "§ 158 / § 159 SGB III"
        case .alg1Rules: return "SGB III / § 32b EStG"
        case .solverModes: return "Auto-Solver"
        case .bav63: return "§ 3 Nr. 63 EStG"
        case .drvV0210: return "§ 187a SGB VI"
        case .ruerup10: return "§ 10 Abs. 3 EStG"
        case .pvIab7g: return "§ 7g EStG"
        case .kvPrepayment10: return "§ 10 Abs. 1 Nr. 3 S. 5"
        case .liquidityTimeline: return "Cash-Flow"
        case .postAlg1Gkv: return "§ 240 SGB V"
        case .realReturnInflation: return "Realzins"
        case .jobSwitchRules: return "Break-Even"
        }
    }

    var paragraphs: [String] {
        switch self {
        case .law2027:
            return [
                L("Grundfreibetrag 2027: 12.564 € (Einzel) / 25.128 € (Splitting). Tarifzonen: 18.000 € / 70.600 € (42 %) / 285.000 € (45 %). Soli-Freigrenze: 19.450 € ESt (Einzel) / 38.900 € (Splitting).",
                  "2027 Basic Allowance: €12,564 (Single) / €25,128 (Joint). Brackets: €18,000 / €70,600 (42%) / €285,000 (45%). Solidarity Surcharge threshold: €19,450 ESt (Single) / €38,900 (Joint)."),
                L("Rechengrößen 2027: BBG RV/ALV 106.200 €/J. (8.850 €/Mo), BBG KV/PV 76.500 €/J. (6.375 €/Mo), Arbeitnehmer-Pauschbetrag 1.430 €, Kinderfreibetrag inkl. BEA 10.056 € vs. Kindergeld 3.204 €/J.",
                  "2027 Social Security Caps: Pension/Unemployment €106,200/yr (€8,850/mo), Health/Care €76,500/yr (€6,375/mo), Employee flat deduction €1,430, Child allowance €10,056 vs. Kindergeld €3,204/yr."),
                L("Wachstumschancengesetz: Seit 2025 darf der Arbeitgeber die Fünftelregelung (§ 34 EStG) nicht mehr im Lohnsteuerabzug anwenden. Die Steuerersparnis gibt es erst über die Einkommensteuererklärung (hier simuliert als Finanzamt-Erstattung im Okt. 2028).",
                  "Since 2025, employers cannot apply the Fifth Rule (§ 34 EStG) during payroll withholding. The tax reduction is claimed exclusively via your annual tax return (modeled as the Oct 2028 Finanzamt refund)."),
                L("Hinweis nach § 2 StBerG: Alle Berechnungen sind eine unverbindliche Modellrechnung und ersetzen keine individuelle Steuer- oder Rechtsberatung.",
                  "§ 2 StBerG Notice: All calculations are non-binding simulations and do not constitute tax or legal advice.")
            ]
        case .tariffSplitting:
            return [
                L("Bei Zusammenveranlagung (§ 32a Abs. 5 EStG) werden die Einkünfte beider Ehepartner addiert. Ein hohes Partnergehalt im Abfindungsjahr hebt das Basis-zvE an und kann den Effekt der Fünftelregelung schmälern („Fünftel-Falle“).",
                  "Under joint filing (§ 32a Para. 5 EStG), both spouses' incomes are combined. High partner income in the severance year raises the base taxable income and can erode the Fifth Rule benefit ('Fifth-Rule Trap')."),
                L("Die App berechnet per exakter Binärsuche die Break-Even-Grenze des Partner-Bruttos, ab der die Einzelveranlagung steuerlich günstiger für die Abfindung sein kann.",
                  "The app uses binary search to find the exact partner gross income threshold where separate filing may become more favorable for the severance tax.")
            ]
        case .werbungskosten2027:
            return [
                L("Im Standardfall berücksichtigt das Finanzamt automatisch den Arbeitnehmer-Pauschbetrag von 1.430 € (2027). Nur darüber hinausgehende Werbungskosten (z. B. Arbeitsrechtsanwalt für den Aufhebungsvertrag, Pendlerpauschale, Fortbildung) mindern das zvE zusätzlich.",
                  "By default, the tax office applies the €1,430 employee flat deduction (2027). Only work expenses exceeding €1,430 (e.g., employment lawyer fees for the severance agreement, commuting, training) further reduce taxable income."),
                L("Tragen Sie hier ausschließlich den Betrag oberhalb von 1.430 € ein (0 € bis 10.000 €).",
                  "Enter only the amount above €1,430 here (€0 to €10,000).")
            ]
        case .churchTaxRemission:
            return [
                L("Viele evangelische Landeskirchen und katholische Diözesen gewähren auf formlosen Antrag einen 50 %-Teilerlass der auf die Abfindung entfallenden Kirchensteuer.",
                  "Many German Protestant regional churches and Catholic dioceses grant a 50% partial remission of church tax attributable to severance upon written application."),
                L("Wichtig: Der Antrag ist erst nach Bestandskraft des Einkommensteuerbescheids direkt bei der zuständigen Kirchensteuerstelle / Diözese zu stellen (in Bayern z. B. beim Kirchensteueramt). Ein Erlass mindert im Folgejahr ggf. den Sonderausgabenabzug der gezahlten Kirchensteuer.",
                  "Important: The application must be filed with your church tax office/diocese after the final income tax assessment is issued. Any remitted amount may reduce your church tax deduction in the following year.")
            ]
        case .preExitGkv:
            return [
                L("Pflichtversichert (§ 19 Abs. 2 SGB V): Bei Austritt besteht ein nachgehender Leistungsanspruch von bis zu 1 Monat beitragsfrei, sofern kein neuer Job/ALG 1 direkt anschließt. Eine 3-Jahres-KV-Vorauszahlung ist im Pflichtstatus nicht möglich.",
                  "Mandatory GKV (§ 19 Para. 2 SGB V): Grants up to 1 free transition month after exit if no new job or ALG 1 starts immediately. A 3-year insurance prepayment is not legally possible while compulsorily insured."),
                L("Freiwillig GKV / PKV: Kein 1-Monats-Puffer nach § 19 Abs. 2 SGB V; während einer Ruhenszeit fallen volle Selbstzahler-Beiträge an. Dafür ist als Selbstzahler die Vorauszahlung nach § 10 Abs. 1 Nr. 3 S. 5 EStG nutzbar.",
                  "Voluntary GKV / PKV: No 1-month free transition window; full self-payer premiums apply during a suspension period. However, self-payers can use the § 10 insurance prepayment lever.")
            ]
        case .agFiktiv:
            return [
                L("Für den vorläufigen Lohnsteuerabzug 2027 auf die Abfindung (sonstiger Bezug nach § 39b Abs. 3 EStG) schätzt der Arbeitgeber Ihren voraussichtlichen Jahresarbeitslohn.",
                  "For preliminary 2027 payroll withholding on severance (§ 39b Para. 3 EStG), your employer estimates your annual salary."),
                L("Bei Eingabe 0 € nutzt die App automatisch das hochgerechnete Jahresgehalt als Smart-Default. Die endgültige Jahressteuer beim Finanzamt (Okt. 2028) hängt davon nicht ab — nur die Aufteilung zwischen Sofort-Netto 2027 und Erstattung 2028 verschiebt sich.",
                  "When set to €0, the app auto-fills annualized salary as a smart default. Final annual tax (Oct 2028) is unaffected — only the split between 2027 upfront cash and the 2028 refund changes.")
            ]
        case .sprinterLegal:
            return [
                L("Bei vorzeitigem Austritt (Sprinterklausel) erhalten Sie eine erhöhte Abfindung (z. B. 1,5× Monatsgehalt pro eingespartem Kündigungsmonat), verzichten aber auf laufendes Gehalt.",
                  "With an early-exit Sprinter clause, you receive an increased severance (e.g. 1.5x monthly salary per skipped notice month) while forfeiting ongoing salary."),
                L("§ 158 SGB III (Ruhenszeit): Wird die ordentliche Kündigungsfrist verkürzt und eine Abfindung gezahlt, ruht der ALG-1-Anspruch (typisch bis zu 60 % der Abfindung / max. eingesparte Frist). Während der Ruhenszeit ruht die Zahlung, die Anspruchsdauer bleibt aber erhalten.",
                  "§ 158 SGB III (Suspension): Shortening the notice period with severance suspends ALG 1 payments (typically up to the saved notice period) without reducing total entitlement months."),
                L("§ 159 SGB III (Sperrzeit): Ein Aufhebungsvertrag ohne wichtigen Grund löst i. d. R. 12 Wochen Sperrzeit aus — diese kürzt die gesamte ALG-1-Anspruchsdauer um mindestens 25 % (z. B. von 12 auf 9 Monate) und läuft parallel zur Ruhenszeit.",
                  "§ 159 SGB III (Penalty): A mutual termination agreement without compelling cause typically triggers a 12-week penalty, cutting total ALG 1 duration by at least 25% (e.g., 12 to 9 months), running concurrently with suspension.")
            ]
        case .alg1Rules:
            return [
                L("ALG 1 beträgt 60 % (ohne Kind) bzw. 67 % (mit Kind) des pauschalierten Nettoentgelts, gedeckelt an der BBG-ALV (8.850 €/Mo in 2027).",
                  "ALG 1 pays 60% (no child) or 67% (with child) of standardized net pay, capped at the €8,850/mo 2027 ALV ceiling."),
                L("§ 32b EStG (Progressionsvorbehalt): ALG 1 ist selbst steuerfrei, erhöht aber den persönlichen Steuersatz auf Ihr übriges 2027er Einkommen und die Abfindung.",
                  "§ 32b EStG (Progression Clause): ALG 1 is tax-free itself, but raises the marginal tax rate applied to your other 2027 income and severance.")
            ]
        case .solverModes:
            return [
                L("Liquiditäts-Fokus: Maximiert verfügbares Bank-Cash ohne Altersvorsorge-Bindung (bAV/DRV/IAB = 0 €). Nutzt zuerst KV/PV-Vorauszahlung (sofern zulässig) und füllt nur eine verbleibende Basis-zvE-Lücke mit Rürup im >100 %-Sweet-Spot.",
                  "Liquidity Focus: Maximizes bank cash without pension lock-up (bAV/DRV/IAB = €0). Uses KV/PV prepayment first (if eligible) and only fills any remaining base zvE gap with Rürup in the >100% sweet-spot."),
                L("Optimal-Netto (Balanced): Kombiniert bAV, DRV V0210, KV/PV-Vorauszahlung (wenn zulässig) und Rürup ohne gewerbliches PV-IAB-Risiko.",
                  "Balanced Optimal-Net: Combines bAV, DRV V0210, KV/PV prepayment (if eligible), and Rürup without commercial solar IAB risk."),
                L("Voll-Optimierung (inkl. PV-IAB): Schöpft zusätzlich bis zu 3 Jahre KV/PV und den § 7g PV-IAB aus, um auch hohe Abfindungen steuerlich abzuschirmen.",
                  "Full Optimization (incl. PV-IAB): Also leverages up to 3 years of KV/PV prepayment and § 7g PV-IAB to shield large severance packages."),
                L("Eigene Priorität: Der Solver arbeitet Ihre 5 verschiebbaren Steuer-Karten exakt von #1 bis #5 ab. Dieselbe Reihenfolge bestimmt auch die marginale Aufteilung im Balkendiagramm.",
                  "Custom Priority: The solver allocates strictly in your movable 5-card order (#1 to #5). The exact same order drives marginal attribution in the bar chart.")
            ]
        case .bav63:
            return [
                L("Nach § 3 Nr. 63 Satz 1 + Satz 3 EStG können bis zu 8.496 € (laufend) plus 4.248 € × Dienstjahre (max. 10 Jahre = 42.480 €), zusammen bis zu 50.976 € (2027), steuerfrei aus der Abfindung in eine Direktversicherung/Pensionsfonds umgewandelt werden.",
                  "Under § 3 No. 63 EStG, up to €8,496 plus €4,248 × years of service (max 10 years = €42,480), totaling €50,976 (2027), can be converted tax-free from severance into a company pension."),
                L("Wichtig: bAV senkt unmittelbar die 2027er Lohnsteuer (Sofort-Ersparnis) — es ist keine Finanzamt-Erstattung in 2028.",
                  "Important: bAV reduces 2027 payroll tax immediately (upfront saving) rather than generating an Oct 2028 tax refund.")
            ]
        case .drvV0210:
            return [
                L("Über das Formular V0210 (§ 187a SGB VI) können Arbeitnehmer ab 50 Jahren Rentenabschläge ausgleichen. Zahlt der Arbeitgeber direkt aus der Abfindung ein, sind 50 % steuerfrei (§ 3 Nr. 28 EStG) — ohne Anrechnung auf das Rürup-Limit!",
                  "Using form V0210 (§ 187a SGB VI), employees aged 50+ can buy back early-retirement pension reductions. When paid directly by the employer from severance, 50% is tax-free (§ 3 No. 28 EStG) without consuming your Rürup cap."),
                L("Die verbleibenden 50 % unterliegen der Fünftelregelung und können zusätzlich als Altersvorsorgeaufwendung wirken.",
                  "The remaining 50% falls under the Fifth Rule and can additionally qualify for pension tax relief.")
            ]
        case .ruerup10:
            return [
                L("Höchstbetrag 2027: 32.308 € (Einzel) / 64.616 € (Splitting) abzüglich der bereits gezahlten gesetzlichen Rentenbeiträge (18,6 % AN+AG).",
                  "2027 Statutory Cap: €32,308 (Single) / €64,616 (Joint) minus statutory pension contributions already paid (18.6% combined)."),
                L("Cash-Plus Sweet-Spot: Solange Ihr Basis-zvE > 0 € liegt, kann jeder Euro Rürup durch den Fünftel-Hebel mehr als 100 % Steuererstattung im Okt. 2028 auslösen. Achtung: Kapital ist dauerhaft bis zur Rente gebunden (nicht vererbbar außerhalb Hinterbliebenenschutz).",
                  "Cash-Plus Sweet-Spot: While base zvE > €0, the Fifth-Rule multiplier can trigger >100% tax refund in Oct 2028. Caution: Capital is permanently locked until retirement.")
            ]
        case .pvIab7g:
            return [
                L("Mit einem Investitionsabzugsbetrag (§ 7g EStG) für eine gewerbliche Photovoltaik-Anlage können 50 % der geplanten Anschaffungskosten (max. 200.000 € Abzug bei 400.000 € Kaufpreis) im Abfindungsjahr steuermindernd abgesetzt werden.",
                  "Under § 7g EStG, 50% of planned commercial solar PV acquisition costs (max €200,000 deduction on €400,000 purchase) can be deducted in the severance year."),
                L("Voraussetzung: Tatsächliche Investition innerhalb von 3 Jahren und Gewinnerzielungsabsicht (unternehmerisches Risiko, Finanzierung, Rückabwicklung mit Zinsen bei Nicht-Investition).",
                  "Requirement: Actual investment within 3 years with profit intent (entrepreneurial risk; retroactive reversal with interest if not completed).")
            ]
        case .kvPrepayment10:
            return [
                L("Nach § 10 Abs. 1 Nr. 3 Satz 5 EStG können Selbstzahler (Freiwillig GKV oder PKV) Basis-Kranken- und Pflegeversicherungsbeiträge bis zu 3 Jahre im Voraus bezahlen und im Zahlungsjahr 2027 voll absetzen.",
                  "Under § 10 Para. 1 No. 3 Sent. 5 EStG, self-payers (Voluntary GKV or PKV) can prepay up to 3 years of basic health/care insurance premiums and deduct them in 2027."),
                L("Pflicht-GKV: Nicht möglich (Beitragsabzug über Arbeitgeber / Agentur für Arbeit). Freiwillig GKV: 96 % Basisanteil absetzbar, 0 % Skonto (gesetzlich unzulässig). PKV: ca. 80 % Basisanteil absetzbar, 0 %–4 % Skonto (Default 3,0 %).",
                  "Mandatory GKV: Not possible (deducted via payroll/Employment Agency). Voluntary GKV: 96% deductible, 0% discount (legally barred). PKV: ~80% deductible, 0%–4% prepayment discount (default 3.0%)."),
                L("Stichtag & Erstattungsüberhang: Zahlung muss vor dem 22.12.2027 abfließen (§ 11 EStG 10-Tage-Regel; Versicherer verlangen meist 15.12.). Die Vorauszahlung reduziert das 2027er Cash, erhöht die Okt.-2028-Erstattung und stellt die vorausbezahlten Monate in der Reichweite auf 0 € (keine Doppelzählung). Bei späterem Jobwechsel/Erstattung entsteht ggf. ein Erstattungsüberhang im Rückzahlungsjahr.",
                  "Deadline & Refund Excess: Payment must clear before Dec 22, 2027 (§ 11 EStG 10-day rule; insurers usually require Dec 15). It reduces 2027 cash, boosts the Oct 2028 refund, and zeroes out prepaid months in Runway (no double-counting). Later insurer refunds may create taxable Erstattungsüberhang in the refund year.")
            ]
        case .liquidityTimeline:
            return [
                L("Simuliert Ihren monatlichen Kontostand ab Auszahlung 2027 über Gehaltsphase, Ruhenszeit, ALG-1-Bezug und Privatier-Phase — inklusive des Finanzamt-Erstattungs-Peaks im Oktober 2028.",
                  "Simulates your monthly bank balance from 2027 payout across salary, suspension, ALG 1, and self-funded phases — including the Oct 2028 Finanzamt refund spike."),
                L("Vorausbezahlte KV/PV-Monate (Option 5) werden automatisch mit 0 €/Mo verbucht, da der Cash-Abfluss bereits in 2027 berücksichtigt wurde.",
                  "Prepaid KV/PV months (Option 5) are automatically booked at €0/mo since the cash outflow is already deducted in 2027.")
            ]
        case .postAlg1Gkv:
            return [
                L("Nach Ablauf von ALG 1 zahlen Privatiers ohne Familienversicherung mindestens den GKV-Mindestbeitrag (~280 €/Mo in 2027) oder den einkommensabhängigen Beitrag bis zum Höchstsatz (~1.320 €/Mo).",
                  "After ALG 1 ends, self-funded individuals without family insurance pay at least the GKV minimum (~€280/mo in 2027) or income-based premiums up to the cap (~€1,320/mo).")
            ]
        case .realReturnInflation:
            return [
                L("Positiver Wert (+ %): Netto-Realrendite nach Steuern und Inflation (z. B. ETF/Tagesgeld nach Abgeltungsteuer). Negativer Wert (− %): Kaufkraftverlust auf unverzinstem Girokonto.",
                  "Positive value (+%): Net real return after tax and inflation. Negative value (-%): Purchasing power erosion on uninvested checking cash.")
            ]
        case .jobSwitchRules:
            return [
                L("Vergleicht den kumulierten Netto-Vermögensverlauf: Im alten Job bleiben vs. Abfindung annehmen + Pause + Wechsel in einen neuen (ggf. geringer bezahlten) Job über 15 Jahre.",
                  "Compares cumulative net wealth over 15 years: staying in your old job vs. taking the severance + gap + switching to a new (potentially lower-paying) job."),
                L("Ist in Eingaben ein Neu-Job 2027 gewählt, werden Jahresbrutto (× 12) und Pause automatisch synchronisiert (1-Way Sync).",
                  "When a 2027 New Job is set in Inputs, annual gross (× 12) and pause months sync automatically (1-way sync).")
            ]
        }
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
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(topic.title)
    }
}

struct StatutoryInfoSheetView: View {
    let topic: StatutoryTopic
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(topic.badge)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.14), in: Capsule())
                        .foregroundStyle(.blue)

                    ForEach(Array(topic.paragraphs.enumerated()), id: \.offset) { _, p in
                        Text(p)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding()
            }
            .navigationTitle(topic.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
