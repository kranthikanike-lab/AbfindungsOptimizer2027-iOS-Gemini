import SwiftUI

// MARK: - Statutory Info Topics & Sheet (All 22 Build 65 Topics · Bilingual DE/EN)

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
            title: L("Rechengrößen & Steuerrecht 2027", "2027 Statutory Tax Parameters"),
            subtitle: "EStG §§ 32a, 32b, 34, 10, 7g · SGB III & SGB V",
            sections: [
                (L("Einkommensteuertarif 2027 (§ 32a EStG)", "2027 Income Tax Schedule (§ 32a EStG)"),
                 L("Grundfreibetrag: 12.564 € (Splitting: 25.128 €). Spitzensteuersatz: 42 % ab 70.600 € und 45 % ab 285.000 € (Einzelveranlagung).",
                   "Basic tax-free allowance: 12,564 € (Splitting: 25,128 €). Top marginal rate: 42% from 70,600 € and 45% from 285,000 € (single filing).")),
                (L("Fünftelregelung (§ 34 EStG) & § 32b EStG", "One-Fifth Rule (§ 34 EStG) & § 32b EStG"),
                 L("Steuerermäßigung für außerordentliche Einkünfte bei zusammengeballter Auszahlung in einem Kalenderjahr. ALG 1 im Jahr 2027 fließt über § 32b Abs. 2 EStG in den Progressionsvorbehalt ein.",
                   "Tax relief for extraordinary severance income paid in a lump sum within one calendar year. Unemployment benefits (ALG 1) received in 2027 enter the progressive tax rate calculation via § 32b Abs. 2 EStG.")),
                (L("Zusammenballung & 10 %-Grenze", "Lump-Sum Concentration & 10% Rule"),
                 L("Die Aufteilung einer Abfindung auf zwei Kalenderjahre kostet in der Regel die Fünftelregelung (§ 34 EStG), sofern die kleinere Rate mehr als 10 % der Hauptleistung beträgt. Eine vollständige Verschiebung in den Januar des Folgejahres erhält die volle Ermäßigung.",
                   "Splitting a severance payout across two calendar years generally forfeits § 34 EStG relief unless the smaller installment is minor (≤ 10% of the main payment). Shifting 100% into January of the following year preserves full § 34 relief.")),
                (L("Rechtlicher Hinweis (§ 2 StBerG)", "Legal Disclaimer (§ 2 StBerG)"),
                 L("Unverbindliche Modellrechnung auf Basis der voraussichtlichen deutschen Steuer- und Sozialversicherungsgrößen 2027. Keine Steuer- oder Rechtsberatung.",
                   "Non-binding mathematical simulation based on 2027 German statutory parameters. Does not constitute tax or legal advice."))
            ]
        )
    case .tariffSplitting:
        return StatutoryInfoContent(
            title: L("Grundtarif vs. Splittingtarif", "Single Tariff vs. Joint Splitting"),
            subtitle: L("§ 32a Abs. 5 EStG · Partnergehalt & § 34", "§ 32a Abs. 5 EStG · Partner Income & § 34"),
            sections: [
                (L("Auswirkung auf die Abfindungssteuer", "Impact on Severance Tax"),
                 L("Bei Zusammenveranlagung (Ehegattensplitting) wird das gemeinsame zvE halbiert, nach dem Grundtarif besteuert und verdoppelt. Je nach Partnergehalt 2027 kann das Splitting die § 34-Ersparnis erhöhen oder mindern (Fünftel-Falle).",
                   "Under joint filing (Ehegattensplitting), combined taxable income is halved, taxed on the single schedule, and doubled. Depending on your partner's 2027 income, joint filing can increase or reduce § 34 severance tax savings compared to single filing."))
            ]
        )
    case .werbungskosten2027:
        return StatutoryInfoContent(
            title: L("Zusätzliche Werbungskosten (> 1.430 €)", "Additional Work-Related Expenses (> 1,430 €)"),
            subtitle: L("§ 9a EStG · Arbeitnehmer-Pauschbetrag & Austrittskosten", "§ 9a EStG · Employee Flat Deduction & Exit Costs"),
            sections: [
                (L("1.430 € Pauschbetrag bereits berücksichtigt", "1,430 € Flat Deduction Already Included"),
                 L("Die App zieht den Arbeitnehmer-Pauschbetrag 2027 (1.430 €) bereits automatisch ab. Nur Ausgaben oberhalb von 1.430 € erzeugen eine zusätzliche Steuerentlastung.",
                   "The engine already deducts the 2027 employee flat allowance (Arbeitnehmer-Pauschbetrag of 1,430 €) automatically. Only expenses above 1,430 € generate additional tax relief.")),
                (L("Absetzbare Austritts- & Bewerbungskosten", "Eligible Exit & Job-Search Expenses"),
                 L("Tragen Sie hier nur den Betrag oberhalb von 1.430 € ein — z. B. Arbeitsrechtsanwalt für den Aufhebungsvertrag, Steuerberatung, Outplacement/Coaching oder Bewerbungskosten. Ein niedrigeres Basis-zvE verstärkt zudem die Fünftelregelung.",
                   "Enter only the amount exceeding 1,430 € — such as employment lawyer fees for the severance agreement, tax advisory costs, outplacement/career coaching, or job application expenses. Lowering base income also amplifies § 34 one-fifth rule savings."))
            ]
        )
    case .churchTaxRemission:
        return StatutoryInfoContent(
            title: L("50 % Kirchensteuer-Teilerlass", "50% Church Tax Partial Remission"),
            subtitle: L("Kirchensteuer-Teilerlass auf Abfindungen (§ 34 EStG)", "Kirchensteuer-Teilerlass on Severance (§ 34 EStG)"),
            sections: [
                (L("Was wird erlassen? (50 %-Regel)", "What Is Remitted (50% Rule)"),
                 L("Fast alle evangelischen Landeskirchen und die meisten katholischen Diözesen gewähren auf Antrag einen 50 %-Teilerlass der auf die Abfindung entfallenden Kirchensteuer.",
                   "Almost all Protestant regional churches (Landeskirchen) and most Catholic dioceses grant a discretionary 50% remission (Teilerlass) of the church tax attributable to extraordinary severance income.")),
                (L("Billigkeitsentscheidung — kein automatischer Rechtsanspruch", "Discretionary — No Automatic Legal Entitlement"),
                 L("Der Teilerlass ist eine Billigkeitsentscheidung der Kirchenbehörde, kein automatischer gesetzlicher Anspruch. Manche Diözesen gewähren ab 55 Jahren oder in Härtefällen höhere Nachlässe.",
                   "The partial remission is an equitable relief decision by the church authority, not an automatic statutory right. Some dioceses grant higher reductions from age 55 or in cases of special hardship.")),
                (L("Voraussetzungen", "Eligibility Requirements"),
                 L("• Aktive Kirchenmitgliedschaft zum Zeitpunkt des Antrags (ein vorheriger Austritt schließt den Erlass regelmäßig aus).\n• Bestandskräftiger Einkommensteuerbescheid 2027 und vorherige vollständige Zahlung der festgesetzten Kirchensteuer.",
                   "• Active church membership at the time of application (leaving the church beforehand normally disqualifies the request).\n• Finalized 2027 income tax assessment (bestandskräftiger Steuerbescheid) and full prior payment of the assessed church tax.")),
                (L("Antragstellung (nicht beim Finanzamt)", "How & Where to Apply (Not at the Finanzamt)"),
                 L("Formlosen schriftlichen Antrag (oder Online-Formular) nachträglich bei der zuständigen Landeskirche, Diözese oder dem Kirchensteueramt einreichen (inkl. Kopie von Steuerbescheid und Aufhebungsvertrag).",
                   "Submit an informal written application (or online form) retroactively to your competent Landeskirche, diocese, or Kirchensteueramt (listed in the legal remedies notice of your tax assessment), enclosing copies of your tax assessment and severance agreement.")),
                (L("Sonderausgabenabzug (§ 10 Abs. 1 Nr. 4 EStG) & Bayern", "Special Expense Deduction (§ 10 Abs. 1 Nr. 4 EStG) & Bavaria"),
                 L("Eine erstattete Kirchensteuer mindert im Erstattungsjahr den Sonderausgabenabzug (Erstattungsüberhang), sodass der mehrjährige Nettoeffekt leicht unter 50 % liegt. Auch in Bayern (ohne gesetzliche Kappung) prüfen die Kirchensteuerämter den 50 %-Teilerlass auf Antrag.",
                   "Any church tax refunded reduces your deductible church tax special expenses in the year of receipt (Erstattungsüberhang), slightly reducing the multi-year net benefit below a pure 50%. In Bavaria, where no statutory church-tax cap exists, Bavarian church tax offices also review 50% severance remissions on application."))
            ]
        )
    case .preExitGkv:
        return StatutoryInfoContent(
            title: L("GKV vor Austritt & Ruhenszeit", "Health Insurance Before Exit & Waiting Period"),
            subtitle: L("SGB V · Nachgehender Leistungsanspruch & freiwillige Beiträge", "SGB V · 1-Month Post-Employment Coverage & Voluntary Rates"),
            sections: [
                (L("Pflicht-GKV vs. Freiwillig GKV / PKV", "Mandatory GKV vs. Voluntary GKV / Private PKV"),
                 L("Für Pflichtversicherte gewährt § 19 Abs. 2 SGB V in der Regel bis zu 1 Monat beitragsfreien nachgehenden Leistungsanspruch, bevor in einer Sprinter-Ruhenszeit freiwillige Beiträge anfallen.",
                   "For employees in mandatory statutory health insurance (Pflicht-GKV), § 19 Abs. 2 SGB V generally provides up to 1 month of free post-employment coverage before voluntary contributions apply during a Sprinter waiting period."))
            ]
        )
    case .agFiktiv:
        return StatutoryInfoContent(
            title: L("AG-Fiktivgehalt (Lohnsteuerabzug 2027)", "Employer Reference Salary (Payroll Withholding)"),
            subtitle: L("Vorläufiger Lohnsteuer-Einbehalt 2027", "Provisional 2027 Wage Tax Deduction"),
            sections: [
                (L("Auto-Default vs. manuelle Vorgabe", "Auto-Default vs. Manual Override"),
                 L("Bei Auto leitet die App ein realistisches Referenzgehalt aus Ihrem 2027er Jahresbrutto ab. Zu viel oder zu wenig einbehaltene Lohnsteuer wird im Steuerbescheid 2028 vollständig ausgeglichen.",
                   "If left on Auto, the engine derives a realistic reference salary from your 2027 annual gross income. Any over- or under-withheld wage tax is reconciled in your final 2028 income tax assessment."))
            ]
        )
    case .sprinterLegal:
        return StatutoryInfoContent(
            title: L("Sprinter-Option (Vorzeitiger Austritt)", "Sprinter Option (Early Exit)"),
            subtitle: L("Sprinter-Prämie & vorgezogenes Austrittsdatum", "Sprinter Bonus & Earlier Termination Date"),
            sections: [
                (L("Funktionsweise", "How It Works"),
                 L("Ein vorzeitiger Austritt vor Ablauf der Kündigungsfrist erzeugt eine zusätzliche Abfindungsprämie (Faktor × Monatsbrutto × Fristmonate), während laufendes Gehalt entfällt und Ruhens-/Sperrzeiten beim ALG 1 greifen können.",
                   "Exiting before the end of your contractual notice period generates an additional severance bonus (Factor × Monthly Gross × Notice Months) while foregoing regular notice-period salary and potentially triggering ALG 1 waiting/suspension periods."))
            ]
        )
    case .sprinterWaterfall:
        return StatutoryInfoContent(
            title: L("Sprinter Netto-Brücke (Wasserfall)", "Sprinter Net Bridge (Waterfall)"),
            subtitle: L("Netto-Prämie, Fünftel-Hebel & Opportunitätskosten", "Net Bonus, One-Fifth Leverage & Opportunity Costs"),
            sections: [
                (L("Aufschlüsselung der Netto-Bilanz", "Net Balance Breakdown"),
                 L("Vergleicht den sofortigen Sprinter-Austritt mit dem Aussitzen der Kündigungsfrist: + Netto-Sprinterprämie und + Fünftel-Steuervorteil, abzüglich entgangenem Nettogehalt, freiwilliger GKV in der Ruhenszeit, verlorener Rentenpunkte und optionaler ALG-1-Sperrzeit.",
                   "Compares immediate Sprinter exit against serving the full notice period: + Net Sprinter Bonus and + One-Fifth Rule leverage, minus foregone net salary, voluntary GKV during the waiting period, lost statutory pension points, and optional ALG 1 suspension."))
            ]
        )
    case .alg1Rules:
        return StatutoryInfoContent(
            title: L("Sprinter: Ruhenszeit, Sperrzeit & ALG 1", "Sprinter: Waiting Period, Suspension & Severance Share"),
            subtitle: L("§§ 143a, 159 SGB III · Alter, Betriebszugehörigkeit & 9M ALG 1", "§§ 143a, 159 SGB III · Age, Tenure & 9M ALG 1"),
            sections: [
                (L("1. Ruhenszeit (§ 158 / § 143a SGB III)", "1. Waiting Period (Ruhenszeit, § 143a SGB III)"),
                 L("Greift bei vorzeitigem Austritt mit Abfindung vor Ablauf der ordentlichen Kündigungsfrist. Während der Ruhenszeit ruht ALG 1 (0 €), die Gesamtdauer bleibt aber ungekürzt.",
                   "Applies when exiting early with severance before the regular notice period would have ended. During Ruhenszeit, ALG 1 is paused (0 €) to prevent double compensation alongside the fictional notice period.")),
                (L("2. Sperrzeit (§ 159 SGB III)", "2. Suspension Period (Sperrzeit, § 159 SGB III)"),
                 L("Ein Aufhebungsvertrag ohne wichtigen Grund löst i. d. R. 12 Wochen (~3 Monate) Sperrzeit aus.\n• Gleichlauf: Die Sperrzeit läuft ab Austritt parallel zu einer längeren Ruhenszeit.\n• Anspruchsminderung (z. B. 12M → 9M): Die gesamte ALG-1-Anspruchsdauer wird um die Sperrzeit gekürzt.",
                   "Voluntary resignation or a termination agreement without important cause can trigger a 12-week (~3-month) suspension.\n• Concurrent timing: Sperrzeit runs concurrently from exit within a longer Ruhenszeit rather than stacking on top.\n• Entitlement reduction (e.g. 12M → 9M): Total ALG 1 benefit duration is reduced by the suspension period.")),
                (L("3. Hinweis (§ 2 StBerG)", "3. Disclaimer (§ 2 StBerG)"),
                 L("Unverbindliche Modellrechnung. Maßgeblich sind Ihr Aufhebungsvertrag und der Bescheid der Agentur für Arbeit.",
                   "Non-binding simulation. Binding terms depend on your termination agreement and the official Federal Employment Agency (Agentur für Arbeit) notice."))
            ]
        )
    case .reichweiteOverview:
        return StatutoryInfoContent(
            title: L("Reichweite (Überleben ohne Job)", "Runway (Survival Without a Job)"),
            subtitle: L("Standard (Kündigungsfrist) vs. Sprinter (Sofort-Austritt)", "Standard (Notice Period) vs. Sprinter (Immediate Exit)"),
            sections: [
                (L("Was dieser Tab simuliert", "What This Tab Models"),
                 L("Berechnet, wie viele Monate Ihr liquides Netto-Kapital aus Abfindung, Gehalt und Steuererstattung Ihre Lebenshaltungskosten deckt — im Vergleich Standard vs. Sprinter.",
                   "Calculates how many months your liquid net capital from severance, salary, and tax refunds covers your living expenses — comparing Standard vs. Sprinter.")),
                (L("Start-Cash & Tag-0-Abfluss", "Starting Cash & Day-0 Outflow"),
                 L("Startet vom Sofort-Netto 2027 abzüglich Rürup, KV-Vorauszahlung und Einmal-Abfluss an Tag 0. Geld, das an Tag 0 abfließt, wird nicht verzinst.",
                   "Starts from 2027 Immediate Net minus Rürup, health-insurance prepayments, and any Day-0 one-time expense. Money spent on Day 0 earns no interest.")),
                (L("Die 3 Lebensphasen", "The 3 Timeline Phases"),
                 L("• Frist / Ruhenszeit: Standard bezieht reguläres Gehalt (optional inkl. Überschuss); Sprinter überbrückt die Ruhenszeit.\n• ALG-1-Phase: Monatlicher Cash-Burn = Ausgaben − Netto-ALG 1.\n• Privatier-Phase: Volle Ausgaben + GKV nach ALG 1 bis zur Erschöpfung.",
                   "• Notice / Waiting Phase: Standard continues regular salary (optionally saving surplus); Sprinter bridges the waiting period.\n• ALG 1 Phase: Monthly cash burn = Expenses − Net ALG 1.\n• Privateer Phase: Full Expenses + Post-ALG 1 Health Insurance until depleted.")),
                (L("Okt.-2028-Erstattung & Real-Rendite", "Oct 2028 Tax Refund & Real Return"),
                 L("Die Steuererstattung fließt im Oktober 2028 aufs Konto (geprüft über den Meilenstein Okt.-2028-Brücke). Die Real-Rendite p.a. (nach Steuer) verzinst oder entwertet das verbleibende Guthaben monatlich.",
                   "Your income tax refund arrives in October 2028 (checked by the Oct 2028 Bridge milestone). Real Return p.a. (after tax) compounds or erodes the remaining monthly cash balance."))
            ]
        )
    case .reichweiteLogic:
        return StatutoryInfoContent(
            title: L("Reichweite: Puffer- & Phasen-Logik", "Runway: Severance Buffer & Minimum Bridge Logic"),
            subtitle: L("Cash-Burn-Phasen, 3-Monats-Regel & ALG 1", "Cash-Burn Phases, 3-Month Minimum & ALG 1"),
            sections: [
                (L("1. Einmal-Abflüsse an Tag 0", "1. Day-0 One-Time Outflows"),
                 L("Einmalige Abflüsse an Tag 0 (Kreditablösung, Rürup, mehrjährige KV-Vorauszahlung) werden vorab abgezogen.",
                   "Day-0 lump-sum outflows (debt payoff, Rürup, multi-year health insurance prepayment) are deducted upfront.")),
                (L("2. Sprinter- / Ruhensphase", "2. Sprinter / Waiting Phase"),
                 L("Der verbleibende Puffer überbrückt die initiale Sprinter-/Ruhensphase gegenüber dem Vergleichs-Nettogehalt. Überschüsse verlängern die späteren Phasen.",
                   "Remaining liquid buffer bridges the initial Sprinter/waiting phase against your monthly net comparison salary. Any surplus beyond the notice period stays in cash and extends later phases.")),
                (L("3. ALG 1 & Privatier-Phase", "3. ALG 1 & Privateer Phases"),
                 L("Nach der Startphase laufen die ALG-1-Monate mit (Ausgaben − Netto-ALG 1), gefolgt von (Ausgaben + GKV nach ALG 1) — in vorausbezahlten KV-Monaten automatisch auf 0 € gesetzt.",
                   "After the initial phase, remaining ALG 1 months run at (Expenses − Net ALG 1), followed by (Expenses + Post-ALG 1 Health Insurance) — automatically set to 0 € during any prepaid health insurance months."))
            ]
        )
    case .jobSwitchOverview:
        return StatutoryInfoContent(
            title: L("Gehalts-Switch & Break-Even", "Job-Switch & Break-Even"),
            subtitle: L("Kumulierter Vermögensvergleich bei Jobwechsel", "Cumulative Wealth Comparison on Salary Change"),
            sections: [
                (L("Welche Frage dieser Tab beantwortet", "What This Tab Answers"),
                 L("„Wie lange bleibe ich finanziell vorn, wenn ich die Abfindung annehme und in einen Job mit anderem Gehalt wechsle?“",
                   "\"How long do I remain financially ahead if I take the severance package and switch to a job with a different salary?\"")),
                (L("1-Way Sync aus Eingaben", "1-Way Sync From Inputs"),
                 L("Wenn in Eingaben ein Neu-Job 2027 gewählt wurde, werden Neues Jahresbrutto (Monat × 12) und Pause automatisch synchronisiert. Ohne Neu-Job 2027 sind die Regler hier frei einstellbar.",
                   "If you selected a New Job in 2027 on the Inputs tab, New Annual Gross (Monthly × 12) and Pause Before Restart sync automatically. Select No New Job in 2027 to enter post-2027 job offers freely here.")),
                (L("Break-Even-Punkt (0-€-Linie)", "Break-Even Point (0 € Threshold)"),
                 L("Solange die Kurve über 0 € liegt, überwiegt Ihr Abfindungsvorsprung ein niedrigeres neues Gehalt. Break-Even zeigt Jahr und Monat des Gleichstands.",
                   "As long as the curve stays above 0 €, your severance head start outweighs a lower new salary. Break-Even shows the exact year and month when cumulative earnings equalize."))
            ]
        )
    case .solverModes:
        return StatutoryInfoContent(
            title: L("5-Hebel Auto-Solver & Priorität", "5-Lever Auto-Solver & Priority"),
            subtitle: L("Manuell, Liquidität, Optimal-Netto, Altersvorsorge & Eigene Priorität", "Manual, Liquidity, Optimal Net, Retirement & Custom Priority"),
            sections: [
                (L("Modus-Übersicht (inkl. KV/PV-Vorauszahlung)", "Mode Overview (incl. KV/PV Prepayment)"),
                 L("• Liquidität: Maximiert Bank-Cash ohne Rentenbindung (bAV/DRV/IAB = 0 €). Nutzt zuerst KV/PV (sofern zulässig) und füllt nur die verbleibende Basis-zvE-Lücke mit Rürup.\n• Optimal-Netto: Kombiniert bAV, KV/PV (wenn zulässig), Rürup und PV-IAB.\n• Altersvorsorge: Maximiert bAV, 30.000 € DRV V0210, KV/PV (wenn zulässig) und Rürup — mit 0 € PV-IAB.\n• Eigene Priorität: Folgt exakt Ihrer gewählten Karten-Reihenfolge (#1 → #5).",
                   "• Liquidity: Maximizes bank cash without pension lock-up (bAV/DRV/IAB = 0 €). Uses KV/PV first (if eligible) and fills remaining base zvE gap with Rürup.\n• Optimal Net: Combines bAV, KV/PV (if eligible), Rürup, and PV-IAB.\n• Retirement: Maximizes bAV, 30,000 € DRV V0210, KV/PV (if eligible), and Rürup — with 0 € PV-IAB.\n• Custom Priority: Allocates strictly in your 5-card order (#1 → #5)."))
            ]
        )
    case .bav63:
        return StatutoryInfoContent(
            title: L("bAV-Umwandlung (§ 3 Nr. 63 EStG)", "Occupational Pension Conversion (§ 3 Nr. 63 EStG)"),
            subtitle: L("Steuerfreie Vervielfältigungsregel", "Tax-Free Severance Multiplier Rule"),
            sections: [
                (L("Steuerwirkung", "Tax Impact"),
                 L("Senkt das steuerpflichtige Abfindungsbrutto bis zum gesetzlichen Höchstbetrag (2027 max. 50.976 € bei 10+ Dienstjahren) und spart sofort 2027er Lohnsteuer.",
                   "Reduces taxable severance gross up to the statutory cap (2027 max: 50,976 € with 10+ years of service), immediately lowering employer payroll withholding."))
            ]
        )
    case .ruerup10:
        return StatutoryInfoContent(
            title: L("Rürup / Basisrente (§ 10 Abs. 3 EStG)", "Rürup / Basic Pension (§ 10 Abs. 3 EStG)"),
            subtitle: L("Sonderausgabenabzug & lebenslange Bindung", "Special Expense Deduction & Lifelong Lock-Up"),
            sections: [
                (L("Steuerentlastung & Kapitalbindung", "Tax Relief & Capital Lock-Up"),
                 L("Senkt das Basis-zvE bis zum Höchstbetrag (abzgl. gesetzlicher RV). Das eingezahlte Kapital ist dauerhaft bis zur lebenslangen Rente gebunden.",
                   "Reduces taxable base income up to the statutory cap (minus statutory pension contributions). Contributed capital is permanently locked into a lifelong annuity."))
            ]
        )
    case .drvV0210:
        return StatutoryInfoContent(
            title: L("DRV Rentennachkauf (Formular V0210)", "Statutory Pension Buyback (DRV Form V0210)"),
            subtitle: L("§ 187a SGB VI · Rentenabschläge ab 50 Jahren ausgleichen", "§ 187a SGB VI · Offset Early-Retirement Penalties From Age 50"),
            sections: [
                (L("Steuerliche Behandlung", "Tax Treatment"),
                 L("Bei Direktzahlung durch den Arbeitgeber aus der Abfindung sind 50 % steuerfrei (§ 3 Nr. 28 EStG); die übrigen 50 % unterliegen der Fünftelregelung (§ 34 EStG).",
                   "Direct employer payment into DRV is 50% tax-free (§ 3 Nr. 28 EStG); the remaining 50% is taxed under the § 34 one-fifth rule.")),
                (L("Formular V0210 & Voraussetzungen", "Form V0210 & Eligibility"),
                 L("Erfordert mindestens 35 Versicherungsjahre bis zum Rentenbeginn. Verbindlich ist ausschließlich die schriftliche Auskunft der Deutschen Rentenversicherung (V0210).",
                   "Requires at least 35 insurance years by retirement. Only the official written DRV calculation notice (V0210) is binding."))
            ]
        )
    case .pvIab7g:
        return StatutoryInfoContent(
            title: L("Investitionsabzugsbetrag (§ 7g EStG)", "Investment Deduction Amount (§ 7g EStG)"),
            subtitle: L("50 % Abzug auf geplante PV-/Betriebs-Investitionen", "50% Deduction on Planned Business/Solar Assets"),
            sections: [
                (L("Steuerwirkung", "Tax Impact"),
                 L("Senkt das Basis-zvE 2027 um bis zu 50 % der geplanten Anschaffungskosten bei 0 € Cash-Abfluss in 2027 (3-Jahres-Investitionsfrist beachten).",
                   "Reduces 2027 taxable base income by up to 50% of planned acquisition costs with 0 € cash outflow in 2027 (observe the 3-year investment deadline)."))
            ]
        )
    case .kvPrepayment10:
        return StatutoryInfoContent(
            title: L("KV/PV-Vorauszahlung (§ 10 Abs. 1 Nr. 3 S. 5 EStG)", "Health & Care Insurance Prepayment (§ 10 Abs. 1 Nr. 3 S. 5 EStG)"),
            subtitle: L("Bis zu 3 Jahre Vorauszahlung · Pflicht vs. Freiwillig vs. PKV", "Up to 3 Years Advance Payment · Mandatory vs. Voluntary vs. PKV"),
            sections: [
                (L("1. Zulässigkeit nach Versicherungsstatus", "1. Eligibility by Insurance Status"),
                 L("• Pflicht-GKV: Nicht möglich (Beitragsabzug über Arbeitgeber / Agentur für Arbeit). Erst nach Austritt bei Wechsel in die freiwillige Weiterversicherung als Selbstzahler nutzbar — daher in der App bei Pflicht-GKV gesperrt.\n• Freiwillig GKV: Als Selbstzahler bis zu 3 Jahre im Voraus möglich (schriftliche Zustimmung der Kasse). 96 % KV + 100 % PV absetzbar. 0 % Skonto (gesetzlich unzulässig).\n• Privat (PKV): Bei den meisten Versicherern für 1–3 Jahre möglich. ~80 % Basisanteil + 100 % PV absetzbar. Häufig 0,5 %–4 % Skonto (Default 3,0 %).",
                   "• Mandatory Statutory (Pflicht-GKV): Not possible (deducted via employer payroll / Employment Agency). Only usable after exit if switching to voluntary self-payer status — therefore locked in-app while Mandatory GKV is selected.\n• Voluntary Statutory (Freiwillig GKV): Possible as a self-payer for up to 3 years in advance if approved by your Krankenkasse. 96% health + 100% care deductible. 0% prepayment discount (barred by law).\n• Private Health Insurance (PKV): Possible at most PKV insurers for 1–3 years. ~80% base coverage + 100% care deductible. Often 0.5%–4% prepayment discount (default 3.0%).")),
                (L("2. Zahlungsfrist & Zweit-Bonus", "2. Payment Deadline & Secondary Bonus"),
                 L("Zahlung muss vor dem 22.12.2027 abfließen (§ 11 EStG 10-Tage-Regel; Versicherer setzen meist den 15.12.). In den vorausbezahlten Jahren (2028–2030) werden 1.900 € / 2.800 € sonstige Vorsorgeaufwendungen (BU, Haftpflicht) wieder absetzbar.",
                   "Payment must clear before December 22, 2027 (otherwise the § 11 EStG 10-day rule shifts the deduction to 2028; insurers often set Dec 15 cutoffs). In prepaid years (2028–2030), 0 € ongoing KV frees up your annual 1,900 € / 2,800 € bucket for other insurances (disability, liability).")),
                (L("3. Neuer Job in 2028–2030 & Erstattungsüberhang", "3. What Happens If You Start a New Job Later (2028–2030)?"),
                 L("• Neuer Job in Pflicht-GKV (unter JAEG): Selbstzahler-Status endet; der Versicherer erstattet unverbrauchte Monate (PKV storniert ggf. Skonto). Die Rückzahlung wird im Zuflussjahr als Erstattungsüberhang (§ 10 Abs. 4b EStG) regulär versteuert — die Steuersatz-Arbitrage gegenüber dem 2027er § 34-Jahr bleibt meist erhalten.\n• Neuer Job in Freiwillig GKV / PKV (über JAEG): Selbstzahler bleiben; der neue Arbeitgeber zahlt den steuerfreien 50 %-Zuschuss monatlich auf Ihr Konto.",
                   "• New Job in Mandatory GKV (salary below JAEG): Your self-payer status ends. The insurer refunds unused prepaid months (PKV reverses discount on cancelled years). The refund is taxed as Erstattungsüberhang (§ 10 Abs. 4b EStG) at your regular tax rate in the refund year — you still keep the rate arbitrage vs. your 2027 § 34 year.\n• New Job in Voluntary GKV or PKV (salary above JAEG): Stay a self-payer; your new employer pays its tax-free 50% employer subsidy directly to your bank account each month."))
            ]
        )
    case .postAlg1Gkv:
        return StatutoryInfoContent(
            title: L("GKV nach ALG 1", "Health Insurance After ALG 1"),
            subtitle: L("Mindestbeitrag, Familienversicherung oder Individuell", "Minimum Rate, Family Coverage or Custom"),
            sections: [
                (L("Monatliche Kosten", "Monthly Cost"),
                 L("Nach Ablauf von ALG 1 fallen laufende KV/PV-Beiträge an, sofern keine kostenfreie Familienversicherung besteht.",
                   "Once ALG 1 ends, ongoing health and care insurance contributions apply unless covered under family insurance (Familienversicherung)."))
            ]
        )
    case .realReturnInflation:
        return StatutoryInfoContent(
            title: L("Real-Rendite p.a. (nach Steuer)", "Real Return p.a. (After Tax)"),
            subtitle: L("Netto-Rendite nach Abgeltungsteuer abzüglich Inflation", "Net Return After Capital Gains Tax Minus Inflation"),
            sections: [
                (L("Funktionsweise", "How It Works"),
                 L("Die Real-Rendite entspricht Ihrer jährlichen Rendite nach Abgeltungsteuer (26,375 % inkl. Soli) abzüglich Inflation. Sie verzinst monatlich nur den verbleibenden Cash-Bestand nach Tag-0-Abflüssen, da die monatlichen Ausgaben real konstant bleiben.",
                   "Real Return equals your annual return after German capital gains tax (26.375% Abgeltungsteuer incl. Soli) minus inflation. It compounds monthly only on your remaining liquid cash balance after Day-0 outflows.")),
                (L("Praxis-Richtwerte (Deutschland)", "Practical German Benchmarks"),
                 L("• Tagesgeld / Geldmarkt (3,0 % brutto): ~2,2 % nach Steuer − 2,0 % Inflation ≈ +0,2 % Real-Rendite\n• Welt-ETF (6,5 % brutto, 30 % Teilfreistellung): ~5,3 % nach Steuer − 2,0 % Inflation ≈ +3,3 % Real-Rendite\n• Girokonto (0,0 % Zins): 0,0 % − 2,0 % Inflation = −2,0 % Real-Rendite",
                   "• High-Yield Savings / Money Market (3.0% gross): ~2.2% after tax − 2.0% inflation ≈ +0.2% Real Return\n• Global Equity ETF (6.5% gross, 30% partial exemption): ~5.3% after tax − 2.0% inflation ≈ +3.3% Real Return\n• Checking Account (0.0% interest): 0.0% − 2.0% inflation = −2.0% Real Return"))
            ]
        )
    case .liquidityTimeline:
        return StatutoryInfoContent(
            title: L("Liquiditäts-Zeitstrahl 2027 / 2028", "2027 / 2028 Cash Liquidity Timeline"),
            subtitle: L("Sofort-Netto 2027, Gehalt 2027 & FA-Erstattung Okt. 2028", "2027 Immediate Net, 2027 Salary & Oct 2028 Tax Refund"),
            sections: [
                (L("Zeitliche Trennung", "Cash Timing"),
                 L("Trennt den unmittelbaren Netto-Cashflow im Jahr 2027 von der endgültigen Steuererstattung durch das Finanzamt im Oktober 2028.",
                   "Separates immediate 2027 net cash inflow from your final income tax settlement in 2028."))
            ]
        )
    case .vorsorgeKapital:
        return StatutoryInfoContent(
            title: L("Altersvorsorge-Kapital (Zukunft)", "Retirement Capital (Future)"),
            subtitle: L("Gebundenes Brutto-Kapital in bAV, Rürup & DRV", "Locked Gross Capital in bAV, Rürup & DRV"),
            sections: [
                (L("Getrennt von Bar-Liquidität", "Separated From Liquid Cash"),
                 L("Einzahlungen in bAV, Rürup oder DRV bauen langfristiges Altersvorsorge-Vermögen auf, stehen aber nicht als freie Bank-Liquidität für die kurzfristige Reichweite zur Verfügung.",
                   "Allocations to bAV, Rürup, or DRV build long-term retirement assets gross-for-net but are not available as liquid cash for near-term runway."))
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
        .accessibilityLabel(L("Weitere Informationen", "More Information"))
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
                    Button(L("Fertig", "Done")) { dismiss() }
                }
            }
        }
    }
}
