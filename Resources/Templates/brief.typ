// Flura-Vorlage: Brief (DIN A4)
// Alle Namen und Adressen sind Beispiele – einfach überschreiben.

#set page(paper: "a4", margin: 2.54cm)
#set text(font: ("Helvetica Neue", "Arial"), size: 11pt, lang: "de")
#set par(spacing: 1.7em)

// Absender
#text(size: 9pt, fill: rgb("#4A5876"))[Max Mustermann · Musterstraße 1 · 12345 Musterstadt]

#v(0.6cm)

// Empfänger
Beispiel GmbH \
Frau Erika Beispiel \
Beispielweg 2 \
54321 Beispielstadt

#v(1.2cm)

#align(right)[Musterstadt, #datetime.today().display("[day].[month].[year]")]

#v(0.6cm)

*Betreff: Hier steht der Betreff*

#v(0.4cm)

Sehr geehrte Frau Beispiel,

hier beginnt der Text des Briefes. Eine leere Zeile beginnt einen neuen Absatz.

Hier steht der zweite Absatz.

Mit freundlichen Grüßen

#v(1.2cm)

Max Mustermann
