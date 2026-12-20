// Flura-Vorlage: Handout (eine bis zwei Seiten)

#set page(paper: "a4", margin: 2.54cm)
#set text(font: ("Helvetica Neue", "Arial"), size: 11pt, lang: "de")
#set par(spacing: 1.7em)
#show heading: set text(fill: rgb("#0B1F4B"))

#rect(fill: rgb("#E8F6FF"), stroke: none, radius: 6pt, inset: 14pt, width: 100%)[
  #text(size: 18pt, weight: "bold", fill: rgb("#0B1F4B"))[Thema des Handouts]
  #linebreak()
  #text(fill: rgb("#1C8FD6"))[Name · Datum]
]

== Das Wichtigste in Kürze

- Erster Kernpunkt
- Zweiter Kernpunkt
- Dritter Kernpunkt

== Erklärung

Hier steht der Text. Fachbegriffe kann man direkt erklären, zum Beispiel so: *Begriff* (kurze Erklärung).

#rect(stroke: (left: 3pt + rgb("#38B6FF")), inset: (left: 12pt, y: 6pt))[
  *Merksatz:* Hier steht ein Satz, den man sich merken soll.
]

== Quellen

Autor, Vorname (Jahr): Titel. Ort: Verlag.
