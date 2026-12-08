import SwiftUI

// MARK: - Statutory Info Topics (All 21 Topics Referenced in AbfindungsOptimizerApp.swift)

enum StatutoryTopic: String, Identifiable, CaseIterable {
    case law2027
    case agFiktiv
    case werbungskosten2027
    case tariffSplitting
    case churchTaxRemission
    case preExitGkv
    case alg1Rules
    case solverModes
    case bav63
    case ruerup10
    case drvV0210
    case pvIab7g
    case kvPrepayment10
    case liquidityTimeline
    case sprinterWaterfall
    case vorsorgeKapital
    case postAlg1Gkv
    case realReturnInflation
    case reichweiteOverview
    case reichweiteLogic
    case jobSwitchOverview

    var id: String { rawValue }
}

// MARK: - Reusable Info Icon Button

struct InfoIconButton: View {
    let topic: StatutoryTopic
    @Binding var selectedTopic: StatutoryTopic?

    var body: some View {
        Button {
            selectedTopic = topic
        } label: {
            Image(systemName: "info.circle")
                .font(.caption)
                .foregroundStyle(.blue)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L("Info anzeigen", "Show Info"))
    }
}

// MARK: - Topic Content Model

private struct StatutoryInfoContent {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let bullets: [String]
}

// MARK: - Statutory Info Sheet View

struct StatutoryInfoSheetView: View {
    let topic: StatutoryTopic
    @Environment(\.dismiss) private var dismiss

    private var content: StatutoryInfoContent {
        switch topic {
        case .law2027:
            return StatutoryInfoContent(
                title: L("Steuerrecht & Rechengrößen 2027", "2027 Tax Law & Parameters"),
                subtitle: L("Grundtarif, BBG, Fünftelregelung (§ 34) & § 32b EStG", "Tax brackets, caps, One-Fifth Rule (§ 34) & § 32b EStG"),
                icon: "scale.3d",
                tint: .blue,
                bullets: [
                    L("Grundfreibetrag 2027: 12.564 € (Einzel) / 25.128 € (Splitting); Spitzensteuersatz 42 % ab 70.600 € zvE, 45 % ab 285.000 € zvE.",
                      "2027 Basic Allowance: 12,564 € (Single) / 25,128 € (Splitting); 42% bracket from 70,600 € taxable income, 45% from 285,000 €."),
                    L("Sozialversicherung 2027: BBG-RV 106.200 €/Jahr, BBG-KV/PV 76.500 €/Jahr, AN-Pauschbetrag 1.430 €, Soli-Freigrenze 19.450 € ESt.",
                      "2027 Social Security: Pension cap (BBG-RV) 106,200 €/yr, Health/Care cap (BBG-KV) 76,500 €/yr, flat work deduction 1,430 €, Soli threshold 19,450 € income tax."),
                    L("Fünftelregelung (§ 34 EStG): Seit 2025 nicht mehr über die Lohnsteuerabrechnung des Arbeitgebers, sondern erst in der Einkommensteuererklärung 2027 (Erstattung geschätzt ca. Dez. 2028 — je nach Abgabe und Finanzamt auch früher in 2028 oder erst in 2029 möglich).",
                      "One-Fifth Rule (§ 34 EStG): No longer applied in employer payroll; claimed via your 2027 income tax return (refund estimated ~Dec 2028 — depending on filing date and tax office processing, it may arrive earlier in 2028 or slip into 2029)."),
                    L("§ 32b EStG Progressionsvorbehalt: Steuerfreies ALG 1 in 2027 erhöht den persönlichen Steuersatz auf das übrige Einkommen und die Abfindung.",
                      "§ 32b EStG Progression Clause: Tax-free ALG 1 in 2027 increases your effective tax rate on remaining income and severance.")
                ]
            )

        case .agFiktiv:
            return StatutoryInfoContent(
                title: L("AG-Fiktivgehalt (Lohnsteuer-Einbehalt)", "Employer Ref. Salary (Payroll Tax)"),
                subtitle: L("Basis für den sofortigen Lohnsteuerabzug 2027", "Basis for immediate 2027 payroll withholding"),
                icon: "building.2",
                tint: .orange,
                bullets: [
                    L("Für die Lohnsteuer auf einen sonstigen Bezug (Abfindung) schätzt der Arbeitgeber Ihren voraussichtlichen Jahresarbeitslohn 2027.",
                      "To withhold payroll tax on a one-off payment (severance), your employer estimates your projected 2027 annual salary."),
                    L("Im Auto-Modus nutzt die App das Maximum aus Ihrem regulären 12-Monats-Gehalt und dem 2027er Gesamtbrutto (auf 2.500 € gerundet).",
                      "In Auto mode, the app uses the higher of your nominal 12-month salary and your actual 2027 gross salary (rounded to 2,500 €)."),
                    L("Wichtig: Ein höherer LSt-Einbehalt mindert nur das Sofort-Netto 2027 — die endgültige Steuerlast bleibt unverändert und fließt als höhere FA-Erstattung zurück.",
                      "Important: Higher payroll withholding only reduces 2027 immediate net — your final tax bill stays identical and comes back as a larger tax refund.")
                ]
            )

        case .werbungskosten2027:
            return StatutoryInfoContent(
                title: L("Extra Werbungskosten (> 1.430 €)", "Extra Work Expenses (> 1,430 €)"),
                subtitle: L("Anwalt, Outplacement, Bewerbung & Steuerberatung", "Lawyer, outplacement, job search & tax advisory"),
                icon: "briefcase",
                tint: .green,
                bullets: [
                    L("Der Arbeitnehmer-Pauschbetrag 2027 (1.430 €) wird automatisch berücksichtigt. Hier tragen Sie nur den darüber liegenden Betrag ein.",
                      "The 2027 flat employee deduction (1,430 €) is already included automatically. Enter only expenses above that threshold here."),
                    L("Typische absetzbare Kosten: Fachanwalt für Arbeitsrecht (Aufhebungsvertrag), Bewerbungskosten, Karriere-Coaching und beruflich veranlasste Fahrtkosten.",
                      "Typical deductible costs: employment lawyer fees (termination agreement), application costs, career coaching, and job-related travel."),
                    L("Jeder Euro senkt Ihr 2027er Basis-zvE und verstärkt zusätzlich den Hebel der Fünftelregelung (§ 34 EStG).",
                      "Every euro lowers your 2027 base taxable income and amplifies the One-Fifth Rule (§ 34 EStG).")
                ]
            )

        case .tariffSplitting:
            return StatutoryInfoContent(
                title: L("Grundtarif vs. Ehegattensplitting", "Single vs. Joint Splitting"),
                subtitle: L("§ 32a Abs. 5 EStG & mögliche Fünftel-Falle", "§ 32a Abs. 5 EStG & potential One-Fifth trap"),
                icon: "person.2",
                tint: .blue,
                bullets: [
                    L("Bei Zusammenveranlagung wird das gemeinsame zvE halbiert, versteuert und verdoppelt. Das ist meist günstiger, wenn ein Partner deutlich weniger verdient.",
                      "Under joint filing, combined taxable income is halved, taxed, and doubled. This is usually cheaper when one spouse earns significantly less."),
                    L("Achtung Fünftel-Falle: Verdient der Partner 2027 sehr gut, kann das hohe Partner-Einkommen das Basis-zvE anheben und den § 34-Vorteil auf die Abfindung abschwächen.",
                      "Watch for the One-Fifth trap: If your spouse has high 2027 income, it can raise the joint base income and shrink the § 34 benefit on severance."),
                    L("Die App zeigt Ihnen live an, bis zu welchem Partner-Brutto das Splitting für die Abfindung vorteilhaft bleibt.",
                      "The app dynamically shows up to which partner gross salary joint splitting remains advantageous for the severance.")
                ]
            )

        case .churchTaxRemission:
            return StatutoryInfoContent(
                title: L("50 % Kirchensteuer-Teilerlass", "50% Church Tax Remission"),
                subtitle: L("Billigkeitserlass auf außerordentliche Einkünfte", "Equitable remission on extraordinary income"),
                icon: "percent",
                tint: .green,
                bullets: [
                    L("Viele evangelische Landeskirchen und katholische Diözesen gewähren auf formlosen Antrag einen 50 %-Teilerlass der Kirchensteuer, die auf die Abfindung entfällt.",
                      "Many Protestant and Catholic dioceses in Germany grant a 50% remission of the church tax attributable to severance upon informal application."),
                    L("Der Erlass erfolgt nicht automatisch durch das Finanzamt, sondern muss nach Erhalt des Steuerbescheids 2027 direkt bei der zuständigen Kirchensteuerstelle beantragt werden.",
                      "Remission is not automatic — you must apply directly to your local church tax office after receiving your 2027 tax assessment.")
                ]
            )

        case .preExitGkv:
            return StatutoryInfoContent(
                title: L("Krankenversicherung vor Austritt", "Pre-Exit Health Insurance"),
                subtitle: L("Pflicht-GKV, Freiwillig GKV & PKV", "Mandatory GKV, Voluntary GKV & PKV"),
                icon: "cross.case",
                tint: .teal,
                bullets: [
                    L("Pflicht-GKV: Gewährt bei unmittelbarem Übergang bis zu 1 Monat nachgehenden Leistungsanspruch (§ 19 Abs. 2 SGB V). Eine KV-Vorauszahlung (§ 10) ist als Pflichtmitglied nicht möglich.",
                      "Mandatory GKV: Grants up to 1 free transition month (§ 19 Abs. 2 SGB V). Health insurance prepayment (§ 10) is not available while mandatorily insured."),
                    L("Freiwillig GKV: Keine beitragsfreie Übergangszeit in der Ruhenszeit; als Selbstzahler sind aber bis zu 3 Jahre KV/PV-Vorauszahlung (96 % absetzbar, 0 % Skonto) möglich.",
                      "Voluntary GKV: No free transition month during a waiting period; as a self-payer, you can prepay up to 3 years (96% deductible, 0% discount)."),
                    L("PKV: Beiträge laufen in der Ruhenszeit weiter; bis zu 3 Jahre Vorauszahlung sind mit ca. 80 % Basisanteil absetzbar und oft mit bis zu 4 % Skonto kombinierbar.",
                      "PKV: Premiums continue during waiting periods; up to 3 years of prepayment are ~80% deductible (base share) and often qualify for up to 4% discount.")
                ]
            )

        case .alg1Rules:
            return StatutoryInfoContent(
                title: L("Sprinter, Ruhenszeit & ALG-1-Sperrzeit", "Sprinter, Waiting Period & ALG 1 Suspension"),
                subtitle: L("§ 158 & § 159 SGB III bei vorzeitigem Austritt", "§ 158 & § 159 SGB III for early exit"),
                icon: "figure.run",
                tint: .orange,
                bullets: [
                    L("Sprinter-Klausel: Bei vorzeitigem Ausscheiden vor Ablauf der Kündigungsfrist erhalten Sie einen Bonus (z. B. 1,0x–2,0x der eingesparten Monatsgehälter) als zusätzliche Abfindung.",
                      "Sprinter Clause: Leaving before your notice period ends pays out a bonus (e.g. 1.0x–2.0x of saved monthly salaries) as additional severance."),
                    L("Ruhenszeit (§ 158 SGB III): Wird die ordentliche Kündigungsfrist nicht eingehalten, ruht der ALG-1-Anspruch entsprechend (GKV muss ggf. selbst gezahlt werden).",
                      "Waiting Period (§ 158 SGB III): Shortening the statutory notice period triggers a waiting period for ALG 1 (health insurance may need to be self-paid)."),
                    L("Sperrzeit (§ 159 SGB III): Ein Aufhebungsvertrag ohne anerkannten wichtigen Grund führt typischerweise zu 12 Wochen Sperrzeit und kürzt die ALG-1-Anspruchsdauer um mindestens ein Viertel (z. B. 12 → 9 Monate).",
                      "Suspension (§ 159 SGB III): A mutual termination agreement without recognized good cause typically causes a 12-week suspension and reduces total ALG 1 duration by at least 25% (e.g. 12 → 9 months).")
                ]
            )

        case .solverModes:
            return StatutoryInfoContent(
                title: L("Auto-Solver & die 5 Steuer-Hebel", "Auto-Solver & All 5 Tax Levers"),
                subtitle: L("Wie der Solver optimiert & was jeder Hebel bewirkt", "How the solver optimizes & what each lever does"),
                icon: "wand.and.stars",
                tint: .purple,
                bullets: [
                    L("Auto-Solver Modi: „Manuell“ gibt volle Einzelkontrolle. „Liquidität“ maximiert Bank-Liquidität ohne Rentenbindung (KV/PV zuerst, Rest per Rürup-Sweet-Spot). „Optimal-Netto“ kombiniert bAV, KV/PV, Rürup & PV-IAB (§ 7g). „Altersvorsorge“ nutzt bAV, 30.000 € DRV V0210, KV/PV & Rürup (0 € PV-IAB). „Eigene Priorität“ arbeitet Ihre 5 Karten exakt von #1 bis #5 ab.",
                      "Auto-Solver Modes: Manual gives full individual control. Liquidity maximizes bank liquidity without pension lock-up (KV/PV first, remaining gap via Rürup sweet-spot). Optimal Net combines bAV, KV/PV, Rürup & PV-IAB (§ 7g). Retirement combines bAV, 30,000 € DRV V0210, KV/PV & Rürup (0 € PV-IAB). Custom Priority allocates strictly in your #1 → #5 card order."),
                    L("1. bAV-Umwandlung (§ 3 Nr. 63 EStG): Bis zu 50.976 € (2027, max. 10 Dienstjahre + Restrahmen) steuerfrei aus der Abfindung umwandeln. Spart sofort 2027er Lohnsteuer; im Ruhestand nachgelagerte Besteuerung (§ 22 Nr. 5 EStG) & ggf. KV/PV.",
                      "1. bAV Conversion (§ 3 Nr. 63 EStG): Convert up to 50,976 € (2027, max 10 service years + remaining cap) tax-free from severance. Saves 2027 payroll tax immediately; deferred taxation (§ 22 Nr. 5 EStG) & potential GKV/PV in retirement."),
                    L("2. KV/PV-Vorauszahlung (§ 10 Abs. 1 Nr. 3 S. 5 EStG): Bis zu 3 Jahresbeiträge vor dem 22.12.2027 absetzbar — nur für Selbstzahler (Freiwillig GKV: 96 % absetzbar; PKV: ca. 80 % Basisanteil + bis 4 % Skonto). Bei Pflicht-GKV nicht möglich.",
                      "2. Health/Care Prepayment (§ 10 Abs. 1 Nr. 3 S. 5 EStG): Prepay up to 3 years before Dec 22, 2027 — self-payers only (Voluntary GKV: 96% deductible; PKV: ~80% base share + up to 4% discount). Not available for mandatory GKV."),
                    L("3. Rürup / Basisrente (§ 10 Abs. 3 EStG): Sonderausgabenabzug bis 32.308 € (Einzel) / 64.616 € (Splitting) abzgl. gesetzlicher RV. Im Cash-Plus Sweet-Spot sehr hohe Steuererstattung, aber Kapital dauerhaft in Rente gebunden.",
                      "3. Rürup / Basic Pension (§ 10 Abs. 3 EStG): Deductible up to 32,308 € (Single) / 64,616 € (Splitting) minus statutory RV. High refund in the Cash-Plus sweet-spot, but capital is permanently locked in a lifetime annuity."),
                    L("4. DRV Rentennachkauf (V0210 · § 187a SGB VI): Gleicht Abschläge bei Rentenbeginn mit 63–67 aus. Bei Direktzahlung durch den Arbeitgeber sind 50 % steuerfrei (§ 3 Nr. 28 EStG), ohne das Rürup-Limit zu kürzen.",
                      "4. DRV Pension Buyback (V0210 · § 187a SGB VI): Offsets early-retirement penalties (ages 63–67). Paid directly by the employer, 50% is tax-free (§ 3 Nr. 28 EStG) without reducing your Rürup cap."),
                    L("5. PV-Investment (50 % IAB · § 7g EStG): Bis zu 50 % Investitionsabzugsbetrag (max. 200.000 € bei 400.000 € Kaufpreis) senkt das 2027er zvE bei 0 € Cash-Abfluss in 2027; 3-Jahres-Investitionsfrist beachten.",
                      "5. PV Investment (50% IAB · § 7g EStG): Up to 50% investment deduction (max 200,000 € on 400,000 € purchase) lowers 2027 taxable income with 0 € cash outflow in 2027; 3-year investment deadline applies.")
                ]
            )

        case .bav63:
            return StatutoryInfoContent(
                title: L("bAV-Umwandlung (§ 3 Nr. 63 EStG)", "bAV Conversion (§ 3 Nr. 63 EStG)"),
                subtitle: L("Vervielfältigungsregel (max. 10 Jahre) + Jahresrahmen", "Multiplier rule (max 10 years) + annual cap"),
                icon: "building.columns",
                tint: .blue,
                bullets: [
                    L("Aus Anlass der Beendigung des Arbeitsverhältnisses können 4 % der BBG-RV (4.248 € in 2027) pro vollem Dienstjahr (max. 10 Jahre = 42.480 €) plus der noch offene reguläre 8 %-Jahresrahmen (max. 8.496 €) steuerfrei umgewandelt werden.",
                      "Upon termination, you can convert 4% of BBG-RV (4,248 € in 2027) per full year of service (max 10 years = 42,480 €) plus any unused regular 8% annual allowance (max 8,496 €) tax-free."),
                    L("Die Umwandlung muss vor Fälligkeit der Abfindung mit dem Arbeitgeber vereinbart werden und spart sofort 2027er Lohnsteuer.",
                      "The conversion must be agreed with your employer before the severance becomes due and reduces 2027 payroll tax immediately."),
                    L("Im Ruhestand unterliegen bAV-Auszahlungen der nachgelagerten Einkommensteuer (§ 22 Nr. 5 EStG) sowie vollen GKV-/PV-Beiträgen oberhalb des Freibetrags.",
                      "In retirement, bAV payouts are subject to deferred income tax (§ 22 Nr. 5 EStG) plus full statutory GKV/PV contributions above the allowance.")
                ]
            )

        case .ruerup10:
            return StatutoryInfoContent(
                title: L("Rürup / Basisrente (§ 10 Abs. 3 EStG)", "Rürup / Basic Pension (§ 10 Abs. 3 EStG)"),
                subtitle: L("Sonderausgabenabzug & Cash-Plus Sweet-Spot", "Special-expense deduction & Cash-Plus sweet-spot"),
                icon: "shield.lefthalf.filled",
                tint: .indigo,
                bullets: [
                    L("Beiträge sind 2027 zu 100 % bis zum Höchstbetrag (32.308 € Einzel / 64.616 € Splitting) abzüglich der bereits gezahlten gesetzlichen RV-Beiträge (AG + AN) absetzbar.",
                      "Contributions in 2027 are 100% deductible up to the annual cap (32,308 € Single / 64,616 € Splitting) minus statutory pension contributions already paid."),
                    L("Im Cash-Plus Sweet-Spot kann die zusätzliche § 34-Steuererstattung einen Großteil — teils sogar über 100 % — des eingezahlten Beitrags refinanzieren.",
                      "In the Cash-Plus sweet-spot, the amplified § 34 tax refund can refinance a large share—sometimes over 100%—of the contribution."),
                    L("Wichtig: Das Kapital ist dauerhaft gebunden, nicht kündbar, nicht beleihbar und wird frühestens ab Alter 62 als lebenslange Rente ausgezahlt.",
                      "Important: Capital is permanently locked, cannot be surrendered or borrowed against, and is paid out as a lifelong annuity from age 62 at the earliest.")
                ]
            )

        case .drvV0210:
            return StatutoryInfoContent(
                title: L("DRV Rentennachkauf (Formular V0210)", "DRV Pension Buyback (Form V0210)"),
                subtitle: L("§ 187a SGB VI & 50 % Steuerfreiheit (§ 3 Nr. 28 EStG)", "§ 187a SGB VI & 50% tax exemption (§ 3 Nr. 28 EStG)"),
                icon: "doc.text",
                tint: .teal,
                bullets: [
                    L("Ab Alter 50 können Rentenabschläge für einen vorzeitigen Rentenbeginn (63–67) durch Sonderzahlungen an die Deutsche Rentenversicherung ausgeglichen werden (Antrag V0210).",
                      "From age 50, early-retirement deductions (ages 63–67) can be offset via special buyback payments to the German statutory pension fund (Form V0210)."),
                    L("Zahlt der Arbeitgeber den Betrag direkt aus der Abfindung an die DRV, sind 50 % steuerfrei (§ 3 Nr. 28 EStG) — ohne das Rürup-Limit zu kürzen.",
                      "When paid directly by the employer from severance to the DRV, 50% is tax-free (§ 3 Nr. 28 EStG) without reducing your Rürup cap."),
                    L("Verbindlich ist ausschließlich die schriftliche Auskunft der DRV auf Ihren Antrag V0210.",
                      "Only the official written DRV calculation notice issued for your Form V0210 application is binding.")
                ]
            )

        case .pvIab7g:
            return StatutoryInfoContent(
                title: L("PV-Investment (50 % IAB · § 7g EStG)", "PV Investment (50% IAB · § 7g EStG)"),
                subtitle: L("Investitionsabzugsbetrag mit 3-Jahres-Frist", "Investment deduction with 3-year window"),
                icon: "sun.max.fill",
                tint: .green,
                bullets: [
                    L("Für geplante gewerbliche PV-Direktinvestments können bis zu 50 % der voraussichtlichen Anschaffungskosten (max. 200.000 € IAB) gewinnmindernd im Jahr 2027 abgezogen werden.",
                      "For planned commercial solar investments, up to 50% of projected acquisition costs (max 200,000 € IAB) can be deducted in 2027."),
                    L("Der IAB verursacht in 2027 zunächst 0 € Liquiditätsabfluss, muss aber innerhalb von 3 Jahren durch tatsächlichen Kauf realisiert werden — sonst erfolgt eine rückwirkende Verzinsung und Rückzahlung.",
                      "The IAB requires 0 € cash outflow in 2027, but the actual purchase must occur within 3 years—otherwise the tax benefit is reversed with statutory interest.")
                ]
            )

        case .kvPrepayment10:
            return StatutoryInfoContent(
                title: L("KV/PV-Vorauszahlung (§ 10 Abs. 1 Nr. 3 S. 5)", "Health/Care Prepayment (§ 10 Abs. 1 Nr. 3 S. 5)"),
                subtitle: L("Bis zu 3 Jahresbeiträge steuerlich vorziehen", "Pull forward up to 3 years of premiums"),
                icon: "heart.text.square",
                tint: .mint,
                bullets: [
                    L("Selbstzahler (Freiwillig GKV oder PKV) können bis zum 22.12.2027 bis zu das Dreifache der jährlichen Basis-KV/PV-Beiträge vorauszahlen und voll in 2027 absetzen.",
                      "Self-payers (Voluntary GKV or PKV) can prepay up to 3x annual base health/care premiums before Dec 22, 2027 and deduct them in 2027."),
                    L("Freiwillig GKV: ca. 96 % absetzbar, 0 % Skonto. PKV: ca. 80 % Basisanteil absetzbar, oft bis zu 4 % Skonto.",
                      "Voluntary GKV: ~96% deductible, 0% discount. PKV: ~80% base share deductible, often up to 4% prepayment discount."),
                    L("Bei Pflicht-GKV ist diese Option nicht möglich, da Beiträge über Arbeitgeber oder Agentur für Arbeit abgeführt werden.",
                      "Not available for mandatory GKV members, as contributions are deducted via payroll or the Employment Agency.")
                ]
            )

        case .liquidityTimeline:
            return StatutoryInfoContent(
                title: L("Abfindung: Brutto-Auszahlung → Netto-Auszahlung", "Severance: Gross Payout → Net Payout"),
                subtitle: L("Zweistufiger Zufluss 2027 & ca. Dez. 2028", "Two-stage inflow in 2027 & ~Dec 2028"),
                icon: "chart.bar.fill",
                tint: .blue,
                bullets: [
                    L("Stufe 1 (2027): Auszahlung des Sofort-Nettos nach Lohnsteuerabzug durch den Arbeitgeber (ohne Fünftelregelung).",
                      "Stage 1 (2027): Immediate net payout after employer payroll tax withholding (without One-Fifth Rule)."),
                    L("Stufe 2 (ca. Dez. 2028 · Schätzwert): Nach Abgabe der Steuererklärung 2027 erstattet das Finanzamt den § 34-Vorteil sowie Effekte aus Steuer-Hebeln. Je nach Finanzamt auch früher in 2028 oder erst in 2029 möglich.",
                      "Stage 2 (~Dec 2028 · Estimate): After filing your 2027 tax return, the tax office refunds the § 34 benefit and tax-lever savings. Depending on processing times, it may arrive earlier in 2028 or slip into 2029.")
                ]
            )

        case .sprinterWaterfall:
            return StatutoryInfoContent(
                title: L("Sprinter Netto-Brücke (Wasserfall)", "Sprinter Net Bridge (Waterfall)"),
                subtitle: L("Echter Netto-Vergleich: Sofort-Austritt vs. Frist", "True net comparison: Immediate exit vs. Notice"),
                icon: "chart.bar.xaxis",
                tint: .orange,
                bullets: [
                    L("Vergleicht den Netto-Sprinter-Bonus plus zusätzlichen § 34-Hebel gegen entgangenes Nettogehalt, freiwillige GKV in der Ruhenszeit, verlorene Rentenpunkte und ggf. ALG-1-Sperrzeit.",
                      "Compares net Sprinter bonus plus extra § 34 leverage against lost net salary, waiting-period GKV, lost pension points, and optional ALG 1 suspension."),
                    L("Ein positiver Saldo bedeutet, dass der vorzeitige Austritt finanziell vorteilhafter ist als das Abwarten der Kündigungsfrist.",
                      "A positive balance means leaving early leaves you financially ahead compared to working through the notice period.")
                ]
            )

        case .vorsorgeKapital:
            return StatutoryInfoContent(
                title: L("Altersvorsorge-Kapital (Zukunft)", "Retirement Capital (Future)"),
                subtitle: L("Gebundenes Brutto-Kapital außerhalb des Girokontos", "Locked gross capital outside your bank account"),
                icon: "lock.shield",
                tint: .teal,
                bullets: [
                    L("Summiert alle steuerbegünstigten Einzahlungen in bAV (§ 3 Nr. 63), Rürup (§ 10) und DRV V0210.",
                      "Sums all tax-advantaged contributions into bAV (§ 3 Nr. 63), Rürup (§ 10), and DRV V0210."),
                    L("Dieses Kapital steht nicht für den monatlichen Cash-Burn zur Verfügung, erhöht aber Ihr langfristiges Gesamtvermögen.",
                      "This capital is not liquid for monthly living expenses, but increases your long-term total wealth.")
                ]
            )

        case .postAlg1Gkv:
            return StatutoryInfoContent(
                title: L("GKV nach ALG 1 (Privatier-Phase)", "Health Insurance After ALG 1 (Privateer)"),
                subtitle: L("Mindestbeitrag, Familienversicherung oder Individuell", "Minimum base, family coverage, or custom"),
                icon: "cross.circle",
                tint: .blue,
                bullets: [
                    L("Mindestbeitrag (~280 €/Mo): Typischer Satz in der freiwilligen GKV ohne laufende Einkünfte.",
                      "Minimum (~280 €/mo): Typical voluntary GKV contribution with no ongoing countable income."),
                    L("Familienversicherung (0 €/Mo): Möglich über einen gesetzlich versicherten Ehepartner (§ 10 SGB V), solange Gesamteinkünfte unter der Einkommensgrenze bleiben.",
                      "Family coverage (0 €/mo): Possible via a GKV-insured spouse (§ 10 SGB V) if monthly countable income stays below the statutory limit."),
                    L("Vorausbezahlte KV/PV-Monate (Steuer-Hebel #5) werden in der Reichweite automatisch mit 0 € angesetzt, um Doppelzählung zu vermeiden.",
                      "Prepaid health/care months (Tax Lever #5) are automatically set to 0 € in Runway to avoid double-counting.")
                ]
            )

        case .realReturnInflation:
            return StatutoryInfoContent(
                title: L("Real-Rendite p.a. (nach Steuer)", "Real Return p.a. (After Tax)"),
                subtitle: L("Netto-Rendite nach Abgeltungsteuer abzgl. Inflation", "Net return after capital gains tax minus inflation"),
                icon: "chart.line.uptrend.xyaxis",
                tint: .green,
                bullets: [
                    L("Positive Werte (z. B. +1,5 % bis +3,0 %) modellieren eine reale Verzinsung Ihres freien Kapitals nach Steuern und Inflation.",
                      "Positive values (e.g. +1.5% to +3.0%) model real after-tax, inflation-adjusted growth on your remaining cash."),
                    L("Negative Werte (z. B. −2,0 %) zeigen den realen Kaufkraftverlust bei unverzinstem Girokonto.",
                      "Negative values (e.g. −2.0%) illustrate real purchasing-power erosion if cash sits uninvested.")
                ]
            )

        case .reichweiteOverview:
            return StatutoryInfoContent(
                title: L("Reichweite & Cash-Burn", "Runway & Cash-Burn"),
                subtitle: L("Wie lange reicht Ihr Kapital ohne neuen Job?", "How long does your liquidity last without a new job?"),
                icon: "hourglass",
                tint: .teal,
                bullets: [
                    L("Simuliert Monat für Monat Ihren realen Kontostand inklusive monatlicher Netto-Ausgaben, Tag-0-Abfluss, ALG 1, GKV nach ALG 1 und der geschätzten FA-Erstattung (ca. Dez. 2028; tatsächlicher Eingang kann früher in 2028 oder erst in 2029 erfolgen).",
                      "Simulates your month-by-month bank balance including monthly net expenses, Day-0 outflow, ALG 1, post-ALG 1 health insurance, and the estimated tax refund (~Dec 2028; actual payout may arrive earlier in 2028 or slip into 2029)."),
                    L("Nutzen Sie den interaktiven Verlaufsgrafen (Antippen/Ziehen), um Ihren exakten Kontostand für jeden einzelnen Monat abzulesen.",
                      "Scrub the interactive trajectory chart (tap & drag) to inspect your exact balance for any month.")
                ]
            )

        case .reichweiteLogic:
            return StatutoryInfoContent(
                title: L("Lebensphasen- & Puffer-Logik", "Life-Phase & Buffer Logic"),
                subtitle: L("Standard (Frist) vs. Sprinter (Sofort-Austritt)", "Standard (Notice) vs. Sprinter (Immediate Exit)"),
                icon: "timeline.selection",
                tint: .blue,
                bullets: [
                    L("Standard: Gehalt in der Kündigungsfrist → ALG 1 → Privatier-Phase (monatliche Ausgaben + GKV).",
                      "Standard: Salary during notice period → ALG 1 → Privateer phase (monthly expenses + health insurance)."),
                    L("Sprinter: Ruhens-/Sperrzeit aus Abfindung überbrückt → verkürztes ALG 1 (bei Sperrzeit) → Privatier-Phase.",
                      "Sprinter: Waiting/suspension period bridged from severance → reduced ALG 1 (if suspended) → Privateer phase."),
                    L("Dez.-2028-Brücke: Prüft, ob Ihr Kontostand vor dem geschätzten Eingang der Finanzamt-Erstattung (ca. Dez. 2028) jederzeit positiv bleibt.",
                      "~Dec 2028 Bridge: Checks whether your bank balance stays positive before the estimated tax refund (~Dec 2028) arrives.")
                ]
            )

        case .jobSwitchOverview:
            return StatutoryInfoContent(
                title: L("Gehalts-Switch & Break-Even", "Job-Switch & Break-Even"),
                subtitle: L("Wann holt der alte Job Ihre Abfindung wieder auf?", "When does staying in your old job catch up?"),
                icon: "arrow.left.arrow.right",
                tint: .indigo,
                bullets: [
                    L("Vergleicht über 15 Jahre Ihr kumuliertes Netto beim Wechsel (Abfindung + Pause inkl. laufender Lebenshaltungskosten + neues Gehalt) gegen das Bleiben im alten Job.",
                      "Compares 15-year cumulative net wealth when switching (severance + pause incl. ongoing living expenses + new salary) against staying in your old job."),
                    L("Die Pause vor Neustart kann bis zu 48 Monate umfassen; während der Pause werden monatliche Ausgaben aus dem Reichweite-Tab (abzgl. ALG 1 im Standard-Fall) berücksichtigt.",
                      "The pause before restart can span up to 48 months; during pause months, ongoing living expenses from the Runway tab (net of ALG 1 for Standard) are deducted."),
                    L("Ist ein Neu-Job in 2027 im Tab „Eingaben“ gesetzt, werden Gehalt und Pause automatisch synchronisiert.",
                      "When a 2027 new job is set in Inputs, salary and pause duration sync automatically.")
                ]
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: content.icon)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(content.tint.gradient, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(content.title)
                                .font(.headline)
                            Text(content.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(content.bullets.enumerated()), id: \.offset) { _, bullet in
                            HStack(alignment: .top, spacing: 8) {
                                Circle()
                                    .fill(content.tint)
                                    .frame(width: 6, height: 6)
                                    .padding(.top, 6)
                                Text(bullet)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    Divider()
                        .padding(.top, 4)

                    Text(L(
                        "Hinweis (§ 2 StBerG): Unverbindliche Information & Modellrechnung (2027). Keine Steuer- oder Rechtsberatung.",
                        "Note (§ 2 StBerG): Non-binding information & simulation (2027). Not tax or legal advice."
                    ))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
                .padding(20)
            }
            .navigationTitle(L("Info & Steuerrecht", "Info & Tax Law"))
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

