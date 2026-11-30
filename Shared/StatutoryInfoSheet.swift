import SwiftUI

// MARK: - Statutory Info Topics & Sheet

enum StatutoryTopic: String, Identifiable {
    case recht2027
    case tarifSplitting
    case preExitGkv
    case extraWerbungskosten
    case kirchensteuerTeilerlass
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
    case kvPrepay10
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
                 "Grundfreibetrag 12.564 € (Splitting: 25.128 €), Spitzensteuersatz 42 % ab 70.600 € und 45 % ab 285.000 € (Einzelveranlagung). Arbeitnehmer-Pauschbetrag: 1.430 €."),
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
    case .extraWerbungskosten:
        return StatutoryInfoContent(
            title: "Zusätzl. Werbungskosten (über 1.430 €)",
            subtitle: "§ 9 / § 9a EStG · Ausstiegskosten & Bewerbung",
            sections: [
                ("Warum erst ab > 1.430 €?",
                 "Der Arbeitnehmer-Pauschbetrag 2027 (1.430 €) wird vom Finanzamt automatisch berücksichtigt und ist im Rechner bereits vollständig abgezogen. Erst Ausgaben darüber hinaus senken Ihre Steuerlast zusätzlich."),
                ("Typische absetzbare Kosten",
                 "Arbeitsrechtsanwalt / Gerichtskosten zum Aufhebungsvertrag, Steuerberatung (Anlage N), Karriere-Coaching / Outplacement, Bewerbungskosten, Pendlerpauschale oder Homeoffice-Pauschale."),
                ("Verstärkte Wirkung im Abfindungsjahr",
                 "Jeder Euro oberhalb von 1.430 € senkt Ihr zu versteuerndes Einkommen 2027 und verstärkt über die Fünftelregelung (§ 34 EStG) die Steuererstattung im Endbescheid 2028.")
            ]
        )
    case .kirchensteuerTeilerlass:
        return StatutoryInfoContent(
            title: "Kirchensteuer-Teilerlass (50 %)",
            subtitle: "Billigkeitserlass bei Abfindungen (§ 34 EStG)",
            sections: [
                ("50-%-Regel (kein Rechtsanspruch)",
                 "Nahezu alle evangelischen Landeskirchen und die meisten katholischen (Erz-)Bistümer gewähren auf Antrag aus Billigkeitsgründen einen Teilerlass von regelmäßig 50 % der Kirchensteuer, die auf die Abfindung entfällt. Es besteht jedoch kein gesetzlicher Rechtsanspruch — die Entscheidung liegt im Ermessen der jeweiligen Kirche."),
                ("Voraussetzungen",
                 "• Aktive Kirchenmitgliedschaft zum Zeitpunkt der Antragstellung (bei vorherigem Kirchenaustritt wird der Erlass regelmäßig abgelehnt).\n• Bestandskräftiger Einkommensteuerbescheid 2027 sowie vollständige Zahlung der festgesetzten Kirchensteuer."),
                ("Antragstellung (nicht beim Finanzamt)",
                 "Der Arbeitgeber behält 2027 zunächst 100 % Kirchensteuer ein. Der formlose Antrag wird nachträglich direkt bei der zuständigen Landeskirche, Diözese bzw. dem Kirchensteueramt gestellt (Kopie von Steuerbescheid + Abfindungsvereinbarung beilegen)."),
                ("Sonderausgaben & Bayern-Hinweis",
                 "Eine Erstattung mindert im Zuflussjahr (2028/2029) den Sonderausgabenabzug für Kirchensteuer (§ 10 Abs. 1 Nr. 4 EStG). Auch in Bayern (ohne gesetzliche Kappung) prüfen die Kirchensteuerämter den 50-%-Teilerlass als Billigkeitsmaßnahme.")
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
                 "Greift bei vorzeitigem Austritt (Sprinter) mit Abfindung, wenn das Arbeitsverhältnis ohne Abfindung erst nach Ablauf der regulären Kündigungsfrist geendet hätte. Während der Ruhenszeit ruht der ALG-1-Anspruch (0 € ALG 1). Bei freiwilliger GKV/PKV fallen laufende Beiträge an (bei Pflicht-GKV greift i. d. R. der 1-Monats-Nachlauf nach § 19 Abs. 2 SGB V)."),
                ("2. Sperrzeit (§ 159 SGB III) & Zusammenspiel",
                 "Bei freiwilligem Ausscheiden ohne wichtigen Grund kann eine Sperrzeit von regelmäßig 12 Wochen (ca. 3 Monaten) eintreten.\n• Gleichzeitiger Ablauf: Läuft ab Austritt parallel innerhalb der Ruhenszeit ab.\n• Anspruchskürzung (z. B. 12M → 9M): Die gesamte ALG-1-Bezugsdauer verkürzt sich entsprechend."),
                ("3. Abfindungs-Anteil nach Alter & Jahren im Job",
                 "Je nach Lebensalter und Dauer der Betriebszugehörigkeit wird im Modell ein bestimmter Anteil angesetzt:\n• < 5 Jahre: < 50 J. ~50 % · 50–54 J. ~60 % · 55+ J. ~70 %\n• 5–14 Jahre: < 50 J. ~65 % · 50–54 J. ~75 % · 55+ J. ~85 %\n• 15+ Jahre: < 50 J. ~80 % · 50–54 J. ~90 % · 55+ J. 100 %"),
                ("Hinweis (§ 2 StBerG)",
                 "Unverbindliche Orientierungstabelle und Modellrechnung (keine Rechts- oder Steuerberatung).")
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
                 "Basis ist das Sofort-Netto 2027 abzüglich Rürup-Einzahlung, ggf. KV/PV-Vorauszahlung und Ihrem Einmal-Abfluss 2027 (Day-0). Vorausbezahlte KV-Monate werden in der Laufzeit automatisch auf 0 € gesetzt (keine Doppelzählung)."),
                ("Die 3 Lebensphasen im Zeitstrahl",
                 "• Frist / Ruhenszeit: Bei Standard läuft Ihr Gehalt weiter. Bei Sprinter überbrückt das Kapital die Ruhens-/Sperrzeit inkl. GKV.\n• ALG-1-Phase: Monatliche Entnahme = Ausgaben − ALG 1 Netto.\n• Privatier-Phase: Volle Ausgaben + GKV nach ALG 1 bis zur Erschöpfung."),
                ("FA-Erstattung Okt. 2028 & Real-Zins",
                 "Im Oktober 2028 fließt die Steuererstattung zu. Der Real-Zins p.a. (nach Steuer) verzinst oder entwertet monatlich das laufende Restguthaben.")
            ]
        )
    case .reichweiteLogic:
        return StatutoryInfoContent(
            title: "Reichweite: Abfindungs-Puffer & Mindestzeit-Logik",
            subtitle: "Cash-Burn-Phasen, 3-Monats-Minimum & 9M ALG 1",
            sections: [
                ("1. Day-0 Einmalabfluss",
                 "Einmalabflüsse (Day-0, Rürup und ggf. KV/PV-Vorauszahlung) werden sofort zu Beginn abgezogen."),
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
                ("Automatischer Abgleich mit Eingaben",
                 "Ist unter Eingaben ein „Neuer Job 2027“ gewählt, werden Neues Jahresbrutto (× 12) und die Pause bis Neustart automatisch übernommen. Bei „Kein Neu-Job“ können Sie hier frei beliebige Angebote ab 2028 testen."),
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
                 "Wählt eine Zielgewichtung für bAV (§ 3 Nr. 63), Rürup (§ 10), DRV V0210 und PV-IAB (§ 7g) oder erlaubt die freie manuelle Einstellung. Die KV/PV-Vorauszahlung (Hebel 5) bleibt stets separat steuerbar.")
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
    case .kvPrepay10:
        return StatutoryInfoContent(
            title: "KV/PV-Vorauszahlung (bis 3 Jahre)",
            subtitle: "§ 10 Abs. 1 Nr. 3 Satz 5 EStG · GKV Pflicht, Freiwillig & PKV",
            sections: [
                ("Wer darf vorauszahlen?",
                 "• GKV Pflichtversichert: Während des laufenden Arbeitsverhältnisses nicht möglich (Abzug über Lohnabrechnung). Erst nach Austritt bei Wechsel in die freiwillige GKV (Selbstzahler / Privatier) nutzbar.\n• GKV Freiwillig (Selbstzahler): Bis zum 3-Fachen des Jahresbeitrags möglich (vorher schriftlich mit der Kasse klären). Absetzbar: 96 % (mit Krankengeld) + 100 % PV. Gesetzlich 0 % Skonto.\n• Privat (PKV): Bis zum 3-Fachen des Jahresbeitrags möglich. Absetzbar: ca. 80 % Basisabsicherung + 100 % Pflegepflichtversicherung. Viele PKV-Gesellschaften gewähren 0,5 % – 4 % Vorauszahlungs-Skonto (häufig ~3 %)."),
                ("Zahlungsfrist & Zusatzeffekt",
                 "Zahlungseingang muss vor dem 22.12.2027 liegen (10-Tage-Regel § 11 EStG; Kassen/PKV verlangen oft Frist bis 15.12.). In den vorausbezahlten Jahren (2028–2030) wird zudem der jährliche Topf für sonstige Vorsorgeaufwendungen (1.900 € / 2.800 €, z. B. BU, Haftpflicht) wieder frei."),
                ("Was passiert bei einem neuen Job später?",
                 "• Landung in GKV Pflicht (unter JAEG): Selbstzahler-Status endet (bei PKV greift Sonderkündigungsrecht). Nicht verbrauchte Monate werden erstattet (PKV-Skonto anteilig korrigiert). Die Erstattung zählt im Rückzahlungsjahr als steuerpflichtiger Erstattungsüberhang (§ 10 Abs. 4b S. 3 EStG) — Sie zahlen dann aber nur Ihren normalen Steuersatz statt des hohen 2027-Abfindungshebels.\n• Landung in GKV Freiwillig / PKV (über JAEG): Selbstzahler bleiben! Der neue Arbeitgeber zahlt Ihnen den steuerfreien 50-%-AG-Zuschuss monatlich direkt aufs Konto. Steuerlich entsteht ein Erstattungsüberhang zum normalen Tarif — die Steuersatz-Arbitrage gegen 2027 (plus ggf. 3 % PKV-Skonto) bleibt Ihr Vorteil."),
                ("Kein Altersvorsorge-Lockup",
                 "Im Gegensatz zu Rürup oder bAV binden Sie kein Kapital bis zur Rente — Sie ziehen laufende Krankenversicherungs-Ausgaben der nächsten 1–3 Jahre vor. In Reichweite werden die vorausbezahlten Monate automatisch auf 0 € gesetzt.")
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
