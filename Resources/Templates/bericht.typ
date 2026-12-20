// Flura-Vorlage: Bericht mit Inhaltsverzeichnis, nummerierten Kapiteln und Tabelle

#set page(paper: "a4", margin: 2.54cm, numbering: "1")
#set text(font: ("Helvetica Neue", "Arial"), size: 11pt, lang: "de")
#set par(spacing: 1.7em)
#set heading(numbering: "1.1")
#show heading: set text(fill: rgb("#0B1F4B"))

#align(center)[
  #text(size: 22pt, weight: "bold", fill: rgb("#0B1F4B"))[Titel des Berichts]
  #v(0.2cm)
  #text(size: 13pt, fill: rgb("#1C8FD6"))[Untertitel · #datetime.today().display("[day].[month].[year]")]
]

#v(0.8cm)

#outline(title: "Inhalt")

= Einleitung

Worum geht es in diesem Bericht? Hier steht der erste Absatz.

= Ergebnisse

== Überblick

- Erster Punkt
- Zweiter Punkt

== Zahlen

#figure(
  table(
    columns: 3,
    align: left,
    [*Bereich*], [*Vorher*], [*Nachher*],
    [Beispiel A], [10], [12],
    [Beispiel B], [7], [9],
  ),
  caption: [Beispieltabelle (eigene Darstellung)],
)

= Fazit

Was bleibt am Ende? Hier steht die Zusammenfassung.
