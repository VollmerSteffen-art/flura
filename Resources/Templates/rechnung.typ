// Flura-Vorlage: Rechnung mit E-Rechnung (ZUGFeRD)
// Alle Namen, Adressen und Nummern sind Beispiele: einfach überschreiben.
// Flura rechnet die Summen selbst aus und steckt die E-Rechnung (XML) mit ins PDF.
// Text in Anführungszeichen "..." ändern, die Zeichen drumherum stehen lassen.

#import "flura-rechnung.typ": rechnung

#show: rechnung.with(
  // Von wem kommt die Rechnung?
  absender: (
    name: "Max Mustermann",
    firma: "Mustermann Werkstatt",     // leer lassen "", wenn es keinen Firmennamen gibt
    strasse: "Musterstraße 1",
    plz: "12345",
    ort: "Musterstadt",
    telefon: "0123 456789",
    email: "info@example.org",
    steuernummer: "123/456/78901",     // Steuernummer oder USt-IdNr. (oder beides)
    ustid: "",
  ),
  bank: (
    iban: "DE02 1203 0000 0000 2020 51",
    bic: "BYLADEM1001",
    name: "Beispielbank",
    inhaber: "Max Mustermann",
  ),
  // An wen geht die Rechnung?
  kunde: (
    name: "Beispiel GmbH",
    zusatz: "z. Hd. Frau Erika Beispiel",
    strasse: "Beispielweg 2",
    plz: "54321",
    ort: "Beispielstadt",
    email: "",
    kundennummer: "K-1001",
    leitweg-id: "",                   // nur bei Behörden: dann wird es eine XRechnung
  ),
  nummer: "2026-001",
  datum: "20.12.2026",                // leer lassen (none), dann gilt das heutige Datum
  leistungsdatum: "15.12.2026",
  zahlungsziel-tage: 14,
  betreff: "Reparatur Gartentor",
  ust: 19,                            // 19 oder 7, gilt für alle Positionen ohne eigene Angabe
  kleinunternehmer: false,            // true: keine Umsatzsteuer, Hinweis auf § 19 UStG
  logo: none,                         // eigenes Logo: oben „Bild einfügen“, dann z. B. logo: "/Users/name/logo.png"
  positionen: (
    (text: "Arbeitszeit vor Ort", menge: 3, einheit: "Stunden", preis: "55,00"),
    (text: "Scharnier, verzinkt", menge: 2, einheit: "Stück", preis: "12,90"),
    (text: "Anfahrt", menge: 1, einheit: "Pauschale", preis: "25,00"),
  ),
)

Sehr geehrte Frau Beispiel,

vielen Dank für Ihren Auftrag. Für die folgenden Leistungen stelle ich Ihnen in Rechnung:
