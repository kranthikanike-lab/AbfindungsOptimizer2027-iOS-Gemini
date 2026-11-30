import SwiftUI

// MARK: - Statutory Info Topics & Sheet

enum StatutoryTopic: String, Identifiable {
    case recht2027
    case tarifSplitting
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
    case .recht2027:
        return StatutoryInfoContent(
            title: "Gesetzliche Parameter 2027",
            subtitle: "EStG §§ 32a, 32b, 34, 10, 7g · SGB III & SGB V",
            sections: [
                ("Einkommensteuer 2027 (§ 32a EStG)",
                 "Grundfreibetrag 12.564 € (Splitting: 25.128 €), Spitzensteuersatz 42 % ab 70.600 € und 45 % ab 285.000 € (Einzelveranlagung)."),
                ("Fünftelregelung (§ 34 EStG) & § 32b EStG",
                 "Tarifermäßigung für außerordentliche Einkünfte (Abfindung) bei Zusammenballung in einem Kalenderjahr. Lohnersatzleistungen wie ALG 1 in 2027 fließen über den besonderen Steuersatz (§ 32b Abs. 2 EStG) in die Progression ein."),
                ("Zusammenballung & 10-%-Grenze",
                 "Wird eine Abfindung über zwei Kalenderjahre verteilt, geht § 34 EStG regelmäßig verloren — Ausnahme: geringfügige Teilleistung (≤ 10 % der Hauptleistung). Eine 100-%-Verschiebung in den Januar des Folgejahres erhält dagegen die volle Fünftelregelung."),
                ("Hinweis (§ 2 StBerG)",
                 "Unverbindliche Modellrechnung auf Basis der Rechengrößen 2027. Keine Steuer- oder Rechtsberatung.")
            ]
        )
    case .tarifSplitting:
        return StatutoryInfoContent(
            title: "Grundtarif vs. Ehegattensplitting",
            subtitle: "§ 32a Abs. 5 EStG · Partnergehalt & § 34",
            sections: [
                ("Wirkung auf die Abfindung",
                 "Beim Splittingtarif wird das gemeinsame zvE halbiert und der Tarif verdoppelt. Je nach Partnergehalt und Fünftelregelung kann der Abfindungsvorteil gegenüber dem Grundtarif höher oder geringer ausfallen.")
            ]
        )
    case .preExitGkv:
        return StatutoryInfoContent(
            title: "GKV / PKV vor Austritt & Ruhenszeit",
            subtitle: "SGB V · Nachlauf & freiwillige Beiträge",
            sections: [
                ("Pflicht-GKV vs. Freiwillig / PKV",
                 "Bei Pflichtversicherten greift im ersten Monat nach Beschäftigungsende häufig der gesetzliche Nachlauf (§ 19 Abs. 2 SGB V), bevor ggf. freiwillige Beiträge anfallen.")
            ]
        )
    case .agFiktiv:
        return StatutoryInfoContent(
            title: "AG-Fiktivgehalt (Lohnsteuer-Einbehalt 2027)",
            subtitle: "Vorläufiger Lohnsteuerabzug beim Arbeitgeber",
            sections: [
                ("Auto-Default vs. Manuell",
                 "Ohne eigenen Eingabewert wird ein sinnvoller Richtwert aus dem Gehalt 2027 abgeleitet. Der endgültige Ausgleich erfolgt über die Einkommensteuerveranlagung 2028.")
            ]
        )
    case .sprinterLegal:
        return StatutoryInfoContent(
            title: "Sprinter-Option (Vorzeitiger Austritt)",
            subtitle: "Sprinter-Prämie & frühere Beendigung",
            sections: [
                ("Funktionsweise",
                 "Bei vorzeitigem Ausscheiden vor Ablauf der Kündigungsfrist wird eine zusätzliche Prämie (Faktor × Monatsbrutto × Fristmonate) angesetzt; gleichzeitig entfallen reguläre Gehaltsmonate und es können Ruhens- bzw. Sperrzeiten greifen.")
            ]
        )
    case .sprinterWaterfall:
        return StatutoryInfoContent(
            title: "Sprinter Netto-Brücke (Wasserfall)",
            subtitle: "Netto-Prämie, Fünftel-Hebel & Gegenkosten",
            sections: [
                ("Wie wird die Bilanz berechnet?",
                 "Der Wasserfall stellt den echten Netto-Vorteil des vorzeitigen Austritts dem regulären Ablauf der Kündigungsfrist gegenüber: + Netto-Prämie und + Fünftel-Hebel abzüglich entgangenem Netto-Gehalt, freiwilliger GKV in der Ruhenszeit, fehlenden RV-Punkten und optionaler ALG-1-Sperrzeit.")
            ]
        )
    case .alg1Rules:
        return StatutoryInfoContent(
            title: "Sprinter: Ruhenszeit, Sperrzeit & Abfindungs-Anteil",
            subtitle: "§§ 143a, 159 SGB III · Alter, Betriebszugehörigkeit & 9M ALG 1",
            sections: [
                ("1. Ruhenszeit (§ 143a SGB III)",
                 "Greift bei vorzeitigem Austritt (Sprinter) mit Abfindung, wenn das Arbeitsverhältnis ohne Abfindung erst nach Ablauf der regulären Kündigungsfrist (fristMonate, z. B. 5 Monate) geendet hätte. Während der Ruhenszeit ruht der ALG-1-Anspruch (0 € ALG 1). Bei freiwilliger GKV/PKV fallen laufende Beiträge an (bei Pflicht-GKV greift i. d. R. der 1-Monats-Nachlauf nach § 19 Abs. 2 SGB V)."),
                ("2. Sperrzeit (§ 159 SGB III) & Zusammenspiel mit der Ruhenszeit",
                 "Bei freiwilligem Ausscheiden oder Aufhebungsvertrag ohne wichtigen Grund kann eine Sperrzeit von regelmäßig 12 Wochen (ca. 3 Monaten) eintreten.\n• Gleichzeitiger Ablauf: Die Sperrzeit läuft ab Austritt parallel innerhalb der Ruhenszeit ab und wird nicht einfach oben auf die Frist addiert.\n• Anspruchskürzung (z. B. 12M → 9M): Die gesamte ALG-1-Bezugsdauer verkürzt sich jedoch entsprechend."),
                ("3. Abfindungs-Anteil nach Alter & Jahren im Job",
                 "Je nach Lebensalter und Dauer der Betriebszugehörigkeit wird im Modell nur ein bestimmter Prozentsatz der Abfindung für die Überbrückung angesetzt:\n• < 5 Jahre im Job: < 50 J. ~50 % · 50–54 J. ~60 % · 55+ J. ~70 %\n• 5–14 Jahre im Job: < 50 J. ~65 % · 50–54 J. ~75 % · 55+ J. ~85 %\n• 15+ Jahre im Job: < 50 J. ~80 % · 50–54 J. ~90 % · 55+ J. 100 %"),
                ("Hinweis (§ 2 StBerG)",
                 "Unverbindliche Orientierungstabelle und Modellrechnung (keine Rechts- oder Steuerberatung). Maßgeblich im Einzelfall sind Vereinbarung/Sozialplan sowie der Bescheid der Agentur für Arbeit.")
            ]
        )
    case .reichweiteOverview:
        return StatutoryInfoContent(
            title: "Reichweite (Überleben ohne Job)",
            subtitle: "Standard (Frist) vs. Sprinter (Sofort-Austritt)",
            sections: [
                ("Worum geht es hier?",
                 "Zeigt, wie viele Monate Ihr liquides Netto-Kapital aus Abfindung, Gehalt und Steuererstattung Ihre monatlichen Lebenshaltungskosten deckt."),
                ("Startkapital & Day-0 Abfluss",
                 "Basis ist das Sofort-Netto 2027 abzüglich Rürup-Einzahlung und Ihrem Einmal-Abfluss 2027 (Day-0). Auf Day-0-Ausgaben wird kein Zins gerechnet."),
                ("Die 3 Lebensphasen im Zeitstrahl",
                 "• Frist / Ruhenszeit: Bei Standard läuft Ihr Gehalt weiter (optional inkl. gespartem Überschuss). Bei Sprinter überbrückt das Kapital die Ruhens-/Sperrzeit inkl. GKV.\n• ALG-1-Phase: Monatliche Entnahme = Ausgaben − ALG 1 Netto.\n• Privatier-Phase: Volle Ausgaben + GKV nach ALG 1 bis zur Erschöpfung."),
                ("FA-Erstattung Okt. 2028 & Real-Zins",
                 "Im Oktober 2028 fließt die Steuererstattung zu (Meilenstein „Okt. 2028 Brücke“). Der Real-Zins p.a. (nach Steuer) verzinst oder entwertet monatlich das laufende Restguthaben.")
            ]
        )
    case .reichweiteLogic:
        return StatutoryInfoContent(
            title: "Reichweite: Abfindungs-Puffer & Mindestzeit-Logik",
            subtitle: "Cash-Burn-Phasen, 3-Monats-Minimum & 9M ALG 1",
            sections: [
                ("1. Day-0 Einmalabfluss",
                 "Einmalabflüsse (Day-0, z. B. Kredit/Puffer oder Rürup) werden sofort zu Beginn abgezogen."),
                ("2. Sprinter-/Sperrphase & Vergleich mit Kündigungsfrist",
                 "Der verbleibende Netto-Puffer überbrückt die anfängliche Sprinter-/Sperrphase anhand Ihres monatlichen Netto-Vergleichsgehalts.\n• < 3 Monate Puffer: Minimum aus Puffer und 3-Monats-Sperrzeit.\n• > Kündigungsfrist: Der volle Überschuss bleibt im Konto-Cash und verlängert die spätere Reichweite."),
                ("3. ALG-1-Phase & Privatier-Phase",
                 "Nach der Startphase folgen die verbleibenden ALG-1-Monate (z. B. 9M nach Sperrzeit) und danach die reine Privatier-Phase (Ausgaben + GKV nach ALG 1) inkl. FA-Erstattung Okt. 2028 und Real-Zins."),
                ("Hinweis (§ 2 StBerG)",
                 "Unverbindliche Modellrechnung auf Basis der Rechengrößen 2027. Keine Steuer- oder Rechtsberatung.")
            ]
        )
    case .jobSwitchOverview:
        return StatutoryInfoContent(
            title: "Job-Switch & Break-Even",
            subtitle: "Vermögensvergleich bei Gehaltswechsel",
            sections: [
                ("Worum geht es hier?",
                 "Beantwortet die Frage: „Wie lange bin ich finanziell im Plus, wenn ich die Abfindung mitnehme und in einen Job mit anderem Gehalt wechsle?“"),
                ("Abfindungs-Vorsprung & Jahr 2",
                 "Sie starten mit dem Netto-Puffer der Abfindung (abzgl. Rürup & Ruhens-GKV). In Jahr 2 kommt die Finanzamt-Erstattung (Okt. 2028) hinzu."),
                ("Break-Even-Punkt (0 € Schwelle)",
                 "Solange die Kurve über 0 € bleibt, überwiegt der Abfindungs-Vorsprung. Der Break-Even (Jahre + Monat/Jahr) zeigt, ab wann das höhere alte Gehalt den Vorsprung aufgeholt hat.")
            ]
        )
    case .solverModes:
        return StatutoryInfoContent(
            title: "Optimierungs-Modi",
            subtitle: "Manuell, Liquidität, Optimal-Netto & Altersvorsorge",
            sections: [
                ("Modi im Überblick",
                 "Wählt eine Zielgewichtung für bAV (§ 3 Nr. 63), Rürup (§ 10), DRV V0210 und PV-IAB (§ 7g) oder erlaubt die freie manuelle Einstellung.")
            ]
        )
    case .bav63:
        return StatutoryInfoContent(
            title: "Betriebliche Altersversorgung (§ 3 Nr. 63 EStG)",
            subtitle: "Steuerbegünstigte Vervielfältigungsregelung",
            sections: [
                ("Wirkung",
                 "Reduziert das steuerpflichtige Abfindungsbrutto im Rahmen der gesetzlichen Höchstgrenze (2027: max. 50.976 € bei 10 Dienstjahren) und senkt sofort den Lohnsteuerabzug.")
            ]
        )
    case .ruerup10:
        return StatutoryInfoContent(
            title: "Rürup / Basisrente (§ 10 Abs. 3 EStG)",
            subtitle: "Sonderausgabenabzug & Kapitalbindung",
            sections: [
                ("Wirkung & Bindung",
                 "Senkt das zu versteuernde Einkommen bis zum Höchstbetrag (abzüglich RV-Beiträge). Das eingezahlte Kapital ist lebenslang als Rente gebunden.")
            ]
        )
    case .drvV0210:
        return StatutoryInfoContent(
            title: "DRV-Ausgleichszahlung (V0210)",
            subtitle: "§ 187a SGB VI · Rentenabschläge ab Alter 50 ausgleichen",
            sections: [
                ("Steuerliche Wirkung",
                 "Direktzahlung durch den Arbeitgeber ist zu 50 % steuerfrei (§ 3 Nr. 28 EStG); die anderen 50 % unterliegen der Fünftelregelung."),
                ("Formular V0210 & Reform-Hinweis",
                 "Erfordert mindestens 35 Versicherungsjahre bis zum Rentenstart. Verbindlich ist ausschließlich die schriftliche Auskunft der Deutschen Rentenversicherung (Antrag V0210).")
            ]
        )
    case .pvIab7g:
        return StatutoryInfoContent(
            title: "Investitionsabzugsbetrag (§ 7g EStG)",
            subtitle: "50 % Abzug auf geplante Anschaffungen (z. B. PV)",
            sections: [
                ("Wirkung",
                 "Mindert das zu versteuernde Einkommen 2027 um bis zu 50 % der geplanten Anschaffungskosten ohne sofortigen Cash-Abfluss im Jahr 2027 (3-Jahres-Investitionsfrist beachten).")
            ]
        )
    case .postAlg1Gkv:
        return StatutoryInfoContent(
            title: "Krankenversicherung nach ALG 1",
            subtitle: "Mindestbeitrag, Familienversicherung oder individuell",
            sections: [
                ("Monatliche Kosten",
                 "Nach Ende des ALG-1-Bezugs fallen laufende Kranken- und Pflegeversicherungsbeiträge an, sofern keine Familienversicherung greift.")
            ]
        )
    case .realReturnInflation:
        return StatutoryInfoContent(
            title: "Real-Zins p.a. (nach Steuer)",
            subtitle: "Netto-Rendite nach Abgeltungsteuer minus Inflation",
            sections: [
                ("Was bedeutet der Wert?",
                 "Der Real-Zins ist Ihre jährliche Rendite nach Abgeltungsteuer (26,375 % inkl. Soli) abzüglich der Inflation. Er wirkt monatlich nur auf Ihr verbleibendes Restguthaben (nach Day-0-Abfluss). Da Ihre Monatsausgaben in heutiger Kaufkraft konstant gehalten werden, bildet dieser einzelne Wert Zins, Steuer und Inflation ohne Doppelzählung ab."),
                ("Praxis-Beispiele (Deutschland)",
                 "• Tagesgeld / Geldmarkt (3,0 % Brutto): ~2,2 % nach Steuer − 2,0 % Inflation ≈ +0,2 % Real-Zins\n• Aktien-ETF (6,5 % Brutto, 30 % Teilfreistellung): ~5,3 % nach Steuer − 2,0 % Inflation ≈ +3,3 % Real-Zins\n• Girokonto (0,0 % Zins): 0,0 % − 2,0 % Inflation = −2,0 % Real-Zins"),
                ("Wirkung auf die Reichweite",
                 "Positive Werte (+) verlängern Ihre Reichweite; negative Werte (−) verkürzen sie. Der kumulierte reale Euro-Effekt erscheint direkt unter MEILENSTEINE.")
            ]
        )
    case .liquidityTimeline:
        return StatutoryInfoContent(
            title: "Liquiditäts-Zeitstrahl 2027 / 2028",
            subtitle: "Sofort-Netto 2027, Einkommen 2027 & FA-Erstattung 2028",
            sections: [
                ("Zeitlicher Ablauf",
                 "Trennt den unmittelbaren Netto-Zufluss 2027 von der Einkommensteuerveranlagung (Erstattung/Nachzahlung) im Folgejahr.")
            ]
        )
    case .vorsorgeKapital:
        return StatutoryInfoContent(
            title: "Vorsorge-Kapital (Zukunft)",
            subtitle: "Gebundenes Brutto-Kapital in bAV, Rürup & DRV",
            sections: [
                ("Trennung von Bar-Liquidität",
                 "Umwandlungen in bAV, Rürup oder DRV erhöhen Ihr Altersvorsorge-Vermögen brutto für netto, stehen aber nicht als freies Konto-Cash für die kurzfristige Reichweite zur Verfügung.")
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
        .accessibilityLabel("Weitere Informationen")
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
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
