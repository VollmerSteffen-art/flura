// flura-rechnung.typ
// Invoice layout + e-invoice (ZUGFeRD / Factur-X, syntax UN/CEFACT CII, profile EN 16931).
// Used by the "Rechnung" template:  #import "flura-rechnung.typ": rechnung
//
// The template only holds data. This file
//   1. computes all amounts with exact decimals (never floats),
//   2. draws the invoice,
//   3. builds the e-invoice XML and attaches it to the PDF as factur-x.xml,
//   4. exposes the XML as metadata <flura-erechnung> so the app can save it separately.
// The app compiles invoices as PDF/A-3b and afterwards adds the Factur-X entries to the XMP
// metadata (Typst cannot write custom XMP), see Sources/Flura/FacturX.swift.

#let navy = rgb("#0B1F4B")
#let himmel = rgb("#38B6FF")
#let leise = rgb("#4A5876")
#let linie = rgb("#D6E6F5")

// ---------- small helpers ----------

/// Number, "85.5" or "85,50"  ->  exact decimal.
#let dez(x) = {
  if type(x) == decimal { x }
  else if type(x) == int { decimal(x) }
  else if type(x) == float { decimal(str(x)) }
  else {
    let s = str(x).trim().replace(" ", "").replace(",", ".")
    assert(s.match(regex("^-?[0-9]+(\\.[0-9]+)?$")) != none,
      message: "Preis und Menge bitte als Zahl schreiben, z. B. \"12,90\" (gefunden: \"" + str(x) + "\")")
    decimal(s)
  }
}

/// Commercial rounding to cents (half away from zero).
#let runden(x) = calc.round(x, digits: 2)

/// 1234.5  ->  "1.234,50"
#let geld(x) = {
  let x = runden(x)
  let neg = x < decimal("0")
  let s = str(calc.abs(x))
  let teile = s.split(".")
  let ganz = teile.at(0)
  let rest = if teile.len() > 1 { teile.at(1) } else { "" }
  rest = (rest + "00").slice(0, 2)
  let gruppen = ()
  while ganz.len() > 3 {
    gruppen.insert(0, ganz.slice(ganz.len() - 3))
    ganz = ganz.slice(0, ganz.len() - 3)
  }
  gruppen.insert(0, ganz)
  (if neg { "-" } else { "" }) + gruppen.join(".") + "," + rest
}

/// Decimal for XML: "1234.50"
#let xbetrag(x) = {
  let x = runden(x)
  let s = str(x)
  if not s.contains(".") { s + ".00" }
  else {
    let t = s.split(".")
    t.at(0) + "." + (t.at(1) + "00").slice(0, 2)
  }
}

/// Quantity for XML: no trailing zeros.
#let xmenge(x) = {
  let s = str(x)
  if s.contains(".") { s = s.trim("0", at: end).trim(".", at: end) }
  s
}

/// "TT.MM.JJJJ" or datetime  ->  datetime
#let zu-datum(x) = {
  if x == none { return none }
  if type(x) == datetime { return x }
  let t = str(x).trim().split(".")
  assert(t.len() == 3, message: "Datum bitte als TT.MM.JJJJ schreiben, z. B. \"20.12.2026\" (gefunden: " + str(x) + ")")
  datetime(day: int(t.at(0)), month: int(t.at(1)), year: int(t.at(2)))
}
#let tag(d) = d.display("[day].[month].[year]")
#let xdatum(d) = "<udt:DateTimeString format=\"102\">" + d.display("[year][month][day]") + "</udt:DateTimeString>"

/// Escape text for XML.
#let x(s) = str(s).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")

/// German unit names -> UN/ECE Recommendation 20 codes.
#let einheiten = (
  "stück": "H87", "stk": "H87", "stunde": "HUR", "stunden": "HUR", "std": "HUR", "std.": "HUR", "h": "HUR",
  "tag": "DAY", "tage": "DAY", "monat": "MON", "monate": "MON", "jahr": "ANN",
  "pauschale": "LS", "pauschal": "LS", "km": "KMT", "m": "MTR", "m²": "MTK", "qm": "MTK",
  "m³": "MTQ", "kg": "KGM", "l": "LTR", "liter": "LTR",
)
#let einheit-code(e) = einheiten.at(lower(str(e).trim()), default: "C62")

#let leer(s) = s == none or str(s).trim() == ""
#let feld(d, k) = { let v = d.at(k, default: none); if leer(v) { none } else { str(v) } }

// ---------- e-invoice XML (CII) ----------

#let erechnung-xml(r) = {
  let a = r.absender
  let k = r.kunde
  let b = r.bank
  let profil-id = if r.xrechnung {
    "urn:cen.eu:en16931:2017#compliant#urn:xeinkauf.de:kosit:xrechnung_3.0"
  } else { "urn:cen.eu:en16931:2017" }

  let zeilen = r.positionen.enumerate().map(((i, p)) => (
    "<ram:IncludedSupplyChainTradeLineItem>"
    + "<ram:AssociatedDocumentLineDocument><ram:LineID>" + str(i + 1) + "</ram:LineID></ram:AssociatedDocumentLineDocument>"
    + "<ram:SpecifiedTradeProduct><ram:Name>" + x(p.text) + "</ram:Name></ram:SpecifiedTradeProduct>"
    + "<ram:SpecifiedLineTradeAgreement><ram:NetPriceProductTradePrice><ram:ChargeAmount>" + str(p.preis) + "</ram:ChargeAmount></ram:NetPriceProductTradePrice></ram:SpecifiedLineTradeAgreement>"
    + "<ram:SpecifiedLineTradeDelivery><ram:BilledQuantity unitCode=\"" + p.code + "\">" + xmenge(p.menge) + "</ram:BilledQuantity></ram:SpecifiedLineTradeDelivery>"
    + "<ram:SpecifiedLineTradeSettlement><ram:ApplicableTradeTax><ram:TypeCode>VAT</ram:TypeCode><ram:CategoryCode>" + p.kategorie + "</ram:CategoryCode>"
    + "<ram:RateApplicablePercent>" + str(p.satz) + "</ram:RateApplicablePercent></ram:ApplicableTradeTax>"
    + "<ram:SpecifiedTradeSettlementLineMonetarySummation><ram:LineTotalAmount>" + xbetrag(p.summe) + "</ram:LineTotalAmount></ram:SpecifiedTradeSettlementLineMonetarySummation>"
    + "</ram:SpecifiedLineTradeSettlement></ram:IncludedSupplyChainTradeLineItem>"
  )).join()

  let steuer-reg = (
    (if feld(a, "ustid") != none { "<ram:SpecifiedTaxRegistration><ram:ID schemeID=\"VA\">" + x(a.ustid) + "</ram:ID></ram:SpecifiedTaxRegistration>" } else { "" })
    + (if feld(a, "steuernummer") != none { "<ram:SpecifiedTaxRegistration><ram:ID schemeID=\"FC\">" + x(a.steuernummer) + "</ram:ID></ram:SpecifiedTaxRegistration>" } else { "" })
  )
  let verkaeufer = (
    "<ram:SellerTradeParty>"
    // BR-CO-26: without a VAT id the seller needs an identifier (BT-29). Default: the tax number.
    + (if feld(a, "kennung") != none { "<ram:ID>" + x(a.kennung) + "</ram:ID>" }
       else if feld(a, "ustid") == none and feld(a, "steuernummer") != none { "<ram:ID>" + x(a.steuernummer) + "</ram:ID>" } else { "" })
    + "<ram:Name>" + x(r.verkaeufer-name) + "</ram:Name>"
    + "<ram:DefinedTradeContact><ram:PersonName>" + x(a.name) + "</ram:PersonName>"
    + (if feld(a, "telefon") != none { "<ram:TelephoneUniversalCommunication><ram:CompleteNumber>" + x(a.telefon) + "</ram:CompleteNumber></ram:TelephoneUniversalCommunication>" } else { "" })
    + (if feld(a, "email") != none { "<ram:EmailURIUniversalCommunication><ram:URIID>" + x(a.email) + "</ram:URIID></ram:EmailURIUniversalCommunication>" } else { "" })
    + "</ram:DefinedTradeContact>"
    + "<ram:PostalTradeAddress><ram:PostcodeCode>" + x(a.plz) + "</ram:PostcodeCode><ram:LineOne>" + x(a.strasse) + "</ram:LineOne>"
    + "<ram:CityName>" + x(a.ort) + "</ram:CityName><ram:CountryID>DE</ram:CountryID></ram:PostalTradeAddress>"
    + (if feld(a, "email") != none { "<ram:URIUniversalCommunication><ram:URIID schemeID=\"EM\">" + x(a.email) + "</ram:URIID></ram:URIUniversalCommunication>" } else { "" })
    + steuer-reg + "</ram:SellerTradeParty>"
  )
  let kaeufer = (
    "<ram:BuyerTradeParty>"
    + (if feld(k, "kundennummer") != none { "<ram:ID>" + x(k.kundennummer) + "</ram:ID>" } else { "" })
    + "<ram:Name>" + x(k.name) + "</ram:Name>"
    + "<ram:PostalTradeAddress><ram:PostcodeCode>" + x(k.plz) + "</ram:PostcodeCode><ram:LineOne>" + x(k.strasse) + "</ram:LineOne>"
    + (if feld(k, "zusatz") != none { "<ram:LineTwo>" + x(k.zusatz) + "</ram:LineTwo>" } else { "" })
    + "<ram:CityName>" + x(k.ort) + "</ram:CityName><ram:CountryID>DE</ram:CountryID></ram:PostalTradeAddress>"
    + (if feld(k, "email") != none { "<ram:URIUniversalCommunication><ram:URIID schemeID=\"EM\">" + x(k.email) + "</ram:URIID></ram:URIUniversalCommunication>" } else { "" })
    + "</ram:BuyerTradeParty>"
  )
  let referenz = if r.xrechnung { k.at("leitweg-id") } else { feld(k, "kundennummer") }
  let lieferung = if r.leistungsdatum != none {
    "<ram:ActualDeliverySupplyChainEvent><ram:OccurrenceDateTime>" + xdatum(r.leistungsdatum) + "</ram:OccurrenceDateTime></ram:ActualDeliverySupplyChainEvent>"
  } else {
    "<ram:ShipToTradeParty><ram:Name>" + x(k.name) + "</ram:Name></ram:ShipToTradeParty>"
  }
  let zahlung = if feld(b, "iban") != none {(
    "<ram:SpecifiedTradeSettlementPaymentMeans><ram:TypeCode>58</ram:TypeCode>"
    + "<ram:PayeePartyCreditorFinancialAccount><ram:IBANID>" + x(b.iban.replace(" ", "")) + "</ram:IBANID>"
    + "<ram:AccountName>" + x(if feld(b, "inhaber") != none { b.inhaber } else { r.verkaeufer-name }) + "</ram:AccountName></ram:PayeePartyCreditorFinancialAccount>"
    + (if feld(b, "bic") != none { "<ram:PayeeSpecifiedCreditorFinancialInstitution><ram:BICID>" + x(b.bic.replace(" ", "")) + "</ram:BICID></ram:PayeeSpecifiedCreditorFinancialInstitution>" } else { "" })
    + "</ram:SpecifiedTradeSettlementPaymentMeans>"
  )} else { "" }
  let steuern = r.gruppen.map(g => (
    "<ram:ApplicableTradeTax><ram:CalculatedAmount>" + xbetrag(g.steuer) + "</ram:CalculatedAmount><ram:TypeCode>VAT</ram:TypeCode>"
    + (if g.kategorie == "E" { "<ram:ExemptionReason>" + x(r.befreiung) + "</ram:ExemptionReason>" } else { "" })
    + "<ram:BasisAmount>" + xbetrag(g.netto) + "</ram:BasisAmount><ram:CategoryCode>" + g.kategorie + "</ram:CategoryCode>"
    + "<ram:RateApplicablePercent>" + str(g.satz) + "</ram:RateApplicablePercent></ram:ApplicableTradeTax>"
  )).join()
  let bedingung = (
    "<ram:SpecifiedTradePaymentTerms><ram:Description>Zahlbar ohne Abzug bis " + tag(r.faellig) + "</ram:Description>"
    + "<ram:DueDateDateTime>" + xdatum(r.faellig) + "</ram:DueDateDateTime></ram:SpecifiedTradePaymentTerms>"
  )
  let summen = (
    "<ram:SpecifiedTradeSettlementHeaderMonetarySummation><ram:LineTotalAmount>" + xbetrag(r.netto) + "</ram:LineTotalAmount>"
    + "<ram:TaxBasisTotalAmount>" + xbetrag(r.netto) + "</ram:TaxBasisTotalAmount><ram:TaxTotalAmount currencyID=\"EUR\">" + xbetrag(r.steuer) + "</ram:TaxTotalAmount>"
    + "<ram:GrandTotalAmount>" + xbetrag(r.brutto) + "</ram:GrandTotalAmount><ram:DuePayableAmount>" + xbetrag(r.brutto) + "</ram:DuePayableAmount>"
    + "</ram:SpecifiedTradeSettlementHeaderMonetarySummation>"
  )
  let notiz = if not leer(r.betreff) { "<ram:IncludedNote><ram:Content>" + x(r.betreff) + "</ram:Content></ram:IncludedNote>" } else { "" }

  ("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
  + "<rsm:CrossIndustryInvoice xmlns:rsm=\"urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100\" xmlns:ram=\"urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100\" xmlns:qdt=\"urn:un:unece:uncefact:data:standard:QualifiedDataType:100\" xmlns:udt=\"urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100\">"
  + "<rsm:ExchangedDocumentContext>"
  // XRechnung 3.0 requires the business process (PEPPOL-EN16931-R001).
  + (if r.xrechnung { "<ram:BusinessProcessSpecifiedDocumentContextParameter><ram:ID>urn:fdc:peppol.eu:2017:poacc:billing:01:1.0</ram:ID></ram:BusinessProcessSpecifiedDocumentContextParameter>" } else { "" })
  + "<ram:GuidelineSpecifiedDocumentContextParameter><ram:ID>" + profil-id + "</ram:ID></ram:GuidelineSpecifiedDocumentContextParameter></rsm:ExchangedDocumentContext>"
  + "<rsm:ExchangedDocument><ram:ID>" + x(r.nummer) + "</ram:ID><ram:TypeCode>380</ram:TypeCode>"
  + "<ram:IssueDateTime>" + xdatum(r.datum) + "</ram:IssueDateTime>" + notiz + "</rsm:ExchangedDocument>"
  + "<rsm:SupplyChainTradeTransaction>" + zeilen
  + "<ram:ApplicableHeaderTradeAgreement>" + (if referenz != none { "<ram:BuyerReference>" + x(referenz) + "</ram:BuyerReference>" } else { "" })
  + verkaeufer + kaeufer + "</ram:ApplicableHeaderTradeAgreement>"
  + "<ram:ApplicableHeaderTradeDelivery>" + lieferung + "</ram:ApplicableHeaderTradeDelivery>"
  + "<ram:ApplicableHeaderTradeSettlement><ram:PaymentReference>" + x(r.nummer) + "</ram:PaymentReference><ram:InvoiceCurrencyCode>EUR</ram:InvoiceCurrencyCode>"
  + zahlung + steuern + bedingung + summen + "</ram:ApplicableHeaderTradeSettlement>"
  + "</rsm:SupplyChainTradeTransaction></rsm:CrossIndustryInvoice>\n")
}

// ---------- the invoice ----------

#let rechnung(
  absender: (:),
  bank: (:),
  kunde: (:),
  nummer: "",
  datum: none,
  leistungsdatum: none,
  zahlungsziel-tage: 14,
  betreff: none,
  ust: 19,
  kleinunternehmer: false,
  kleinunternehmer-text: "Kleinunternehmer gemäß § 19 UStG",
  logo: none,
  positionen: (),
  body,
) = {
  // --- check the input, with messages a non-programmer understands ---
  let pruefen = (
    ("absender.name", absender.at("name", default: none)), ("absender.strasse", absender.at("strasse", default: none)),
    ("absender.plz", absender.at("plz", default: none)), ("absender.ort", absender.at("ort", default: none)),
    ("kunde.name", kunde.at("name", default: none)), ("kunde.strasse", kunde.at("strasse", default: none)),
    ("kunde.plz", kunde.at("plz", default: none)), ("kunde.ort", kunde.at("ort", default: none)), ("nummer", nummer),
  )
  for (feldname, wert) in pruefen {
    assert(not leer(wert), message: "Bitte „" + feldname + "“ ausfüllen, das braucht jede Rechnung.")
  }
  assert(positionen.len() > 0, message: "Die Rechnung braucht mindestens eine Position.")
  assert(feld(absender, "steuernummer") != none or feld(absender, "ustid") != none,
    message: "Bitte „absender.steuernummer“ oder „absender.ustid“ ausfüllen, das braucht jede Rechnung.")

  let ausgestellt = if datum == none { datetime.today() } else { zu-datum(datum) }
  let geleistet = zu-datum(leistungsdatum)
  let faellig = ausgestellt + duration(days: int(zahlungsziel-tage))
  let leitweg = feld(kunde, "leitweg-id")

  // --- positions and sums (exact decimals, every line rounded to cents) ---
  let pos = positionen.map(p => {
    assert("text" in p and "preis" in p, message: "Jede Position braucht mindestens text und preis.")
    let menge = dez(p.at("menge", default: 1))
    let preis = dez(p.preis)
    let satz = if kleinunternehmer { 0 } else { p.at("ust", default: ust) }
    assert(kleinunternehmer or satz in (19, 7), message: "Umsatzsteuer bitte 19 oder 7. Ohne Umsatzsteuer: kleinunternehmer: true setzen.")
    let einheit = p.at("einheit", default: "Stück")
    (
      text: str(p.text), menge: menge, preis: preis, einheit: einheit, code: einheit-code(einheit),
      satz: satz, kategorie: if kleinunternehmer { "E" } else { "S" }, summe: runden(menge * preis),
    )
  })
  let saetze = pos.map(p => p.satz).dedup()
  let gruppen = saetze.map(s => {
    let netto = pos.filter(p => p.satz == s).map(p => p.summe).sum()
    let steuer = runden(netto * dez(s) / decimal("100"))
    (satz: s, kategorie: if kleinunternehmer { "E" } else { "S" }, netto: netto, steuer: steuer)
  })
  let netto = gruppen.map(g => g.netto).sum()
  let steuer = gruppen.map(g => g.steuer).sum()
  let brutto = netto + steuer
  let verkaeufer-name = if feld(absender, "firma") != none { absender.firma } else { absender.name }

  let daten = (
    absender: absender, bank: bank, kunde: kunde, nummer: str(nummer), datum: ausgestellt, leistungsdatum: geleistet,
    faellig: faellig, betreff: betreff, positionen: pos, gruppen: gruppen, netto: netto, steuer: steuer, brutto: brutto,
    befreiung: kleinunternehmer-text, verkaeufer-name: verkaeufer-name, xrechnung: leitweg != none,
  )
  let xml = erechnung-xml(daten)
  pdf.attach("/factur-x.xml", bytes(xml), relationship: "alternative", mime-type: "text/xml",
    description: "Factur-X/ZUGFeRD-Rechnung")
  [#metadata((xml: xml, profil: if leitweg != none { "XRECHNUNG" } else { "EN 16931" }, nummer: str(nummer))) <flura-erechnung>]

  // --- page ---
  // The app reads the profile from these keywords (XMP) and adds the Factur-X metadata.
  set document(title: "Rechnung " + str(nummer), author: verkaeufer-name,
    keywords: ("Rechnung", "ZUGFeRD", "Factur-X-Profil " + (if leitweg != none { "XRECHNUNG" } else { "EN 16931" })))
  set page(paper: "a4", margin: (top: 2.54cm, bottom: 3.2cm, x: 2.54cm),
    footer: {
      set text(size: 7.5pt, fill: leise)
      line(length: 100%, stroke: 0.5pt + linie)
      v(2pt)
      grid(columns: (1fr, 1fr, 1fr), gutter: 10pt,
        [*#verkaeufer-name* \ #absender.strasse \ #absender.plz #absender.ort],
        [#if feld(absender, "telefon") != none [Telefon #absender.telefon \ ]
         #if feld(absender, "email") != none [#absender.email \ ]
         #if feld(absender, "steuernummer") != none [Steuernummer #absender.steuernummer \ ]
         #if feld(absender, "ustid") != none [USt-IdNr. #absender.ustid]],
        [#if feld(bank, "iban") != none [IBAN #bank.iban \ ]
         #if feld(bank, "bic") != none [BIC #bank.bic \ ]
         #if feld(bank, "name") != none [#bank.name]],
      )
    })
  set text(font: ("Helvetica Neue", "Arial"), size: 10.5pt, lang: "de")
  set par(spacing: 1.2em)

  // header: logo right, sender line, address
  grid(columns: (1fr, auto),
    align(bottom, text(size: 8pt, fill: leise)[#verkaeufer-name · #absender.strasse · #absender.plz #absender.ort]),
    if logo != none { image(logo, height: 1.8cm) } else { text(size: 20pt, weight: "bold", fill: navy, verkaeufer-name) },
  )
  v(4pt)
  grid(columns: (1fr, auto), gutter: 20pt,
    [#kunde.name \
     #if feld(kunde, "zusatz") != none [#kunde.zusatz \ ]
     #kunde.strasse \
     #kunde.plz #kunde.ort],
    text(size: 9.5pt, table(columns: 2, stroke: none, inset: (x: 0pt, y: 2.5pt), column-gutter: 14pt,
      [Rechnungsnummer], [*#nummer*],
      [Rechnungsdatum], tag(ausgestellt),
      ..(if geleistet != none { ([Leistungsdatum], tag(geleistet)) } else { () }),
      ..(if feld(kunde, "kundennummer") != none { ([Kundennummer], kunde.kundennummer) } else { () }),
      ..(if leitweg != none { ([Leitweg-ID], leitweg) } else { () }),
    )),
  )
  v(1.2cm)
  text(size: 17pt, weight: "bold", fill: navy)[Rechnung #nummer]
  if not leer(betreff) { v(-4pt); text(fill: leise, betreff) }
  v(6pt)

  body

  v(6pt)
  // positions table
  let rechts = (x, y) => if x >= 2 { right } else { left }
  table(
    columns: (auto, 1fr, auto, auto, auto),
    align: rechts,
    stroke: (x, y) => if y == 0 { (bottom: 1pt + navy) } else { (bottom: 0.5pt + linie) },
    inset: (x: 5pt, y: 6pt),
    table.header([*Pos.*], [*Leistung*], [*Menge*], [*Einzelpreis*], [*Gesamt*]),
    ..pos.enumerate().map(((i, p)) => (
      str(i + 1), p.text, [#xmenge(p.menge).replace(".", ",") #p.einheit], [#geld(p.preis) €], [#geld(p.summe) €],
    )).flatten(),
  )
  v(4pt)
  align(right, table(
    columns: (auto, auto), stroke: none, align: (left, right), inset: (x: 5pt, y: 4pt), column-gutter: 24pt,
    [Summe netto], [#geld(netto) €],
    ..(if kleinunternehmer { () } else {
      gruppen.map(g => ([Umsatzsteuer #g.satz % auf #geld(g.netto) €], [#geld(g.steuer) €])).flatten()
    }),
    table.hline(stroke: 1pt + navy),
    text(weight: "bold", fill: navy)[Rechnungsbetrag], text(weight: "bold", fill: navy)[#geld(brutto) €],
  ))
  v(10pt)
  if kleinunternehmer { [#kleinunternehmer-text] ; parbreak() }
  [Bitte überweisen Sie den Rechnungsbetrag bis zum *#tag(faellig)*#if feld(bank, "iban") != none [ auf das Konto IBAN #bank.iban] unter Angabe der Rechnungsnummer #nummer.]
}
