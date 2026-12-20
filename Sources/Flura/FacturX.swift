// FacturX.swift
// Turns Typst's PDF/A-3b invoice into a ZUGFeRD / Factur-X invoice.
//
// Typst already writes everything except one thing: the Factur-X entries in the XMP metadata
// (fx:DocumentType, fx:ConformanceLevel ...), which ZUGFeRD requires and Typst cannot write.
// We add them with an *incremental update*: the original bytes stay untouched, and at the end
// of the file we append a new metadata stream, a new catalog pointing to it and a small
// cross-reference section. PDF/A allows incremental updates.
//
// Works with the classic cross-reference table that Typst 0.15 writes. If Typst ever changes
// its output, `addFacturXMetadata` throws instead of producing a broken file.

import Foundation

enum FacturXError: LocalizedError {
    case unexpectedPDF(String)

    var errorDescription: String? {
        switch self {
        case .unexpectedPDF(let detail):
            return "Die E-Rechnung konnte nicht fertiggestellt werden (\(detail)). Bitte Fehler auf GitHub melden."
        }
    }
}

enum FacturX {
    /// File name of the XML inside the PDF, fixed by ZUGFeRD 2.1+ / Factur-X 1.0.
    static let attachmentName = "factur-x.xml"
    /// Keyword the invoice library writes into the document keywords, followed by the profile.
    static let profileKeyword = "Factur-X-Profil "

    /// True if this source uses Flura's invoice library.
    static func isInvoice(_ source: String) -> Bool {
        source.contains("flura-rechnung.typ")
    }

    /// Adds the Factur-X XMP entries. Returns the PDF unchanged if it has no factur-x.xml attachment.
    static func addFacturXMetadata(to pdf: Data) throws -> Data {
        // PDF syntax is ASCII; Latin-1 maps every byte 1:1 to a character, so offsets stay byte offsets.
        guard let text = String(data: pdf, encoding: .isoLatin1) else { throw FacturXError.unexpectedPDF("kein PDF") }
        guard text.contains("(\(attachmentName))") else { return pdf }

        // 1. Trailer of the last section: Size, Root, Info, ID and where the old xref starts.
        guard let startxref = lastMatch(#"startxref\s+(\d+)"#, in: text).flatMap({ Int($0[1]) }),
              let trailer = lastMatch(#"trailer\s*<<(.*?)>>\s*startxref"#, in: text)?[1],
              let size = firstMatch(#"/Size\s+(\d+)"#, in: trailer).flatMap({ Int($0[1]) }),
              let root = firstMatch(#"/Root\s+(\d+)\s+0\s+R"#, in: trailer).flatMap({ Int($0[1]) })
        else { throw FacturXError.unexpectedPDF("Trailer nicht gefunden") }
        let info = firstMatch(#"/Info\s+(\d+\s+0\s+R)"#, in: trailer)?[1]
        let id = firstMatch(#"/ID\s*(\[[^\]]*\])"#, in: trailer)?[1]

        // 2. Catalog and its metadata stream.
        guard let catalog = lastMatch("(?s)\\n\(root) 0 obj\\s*(<<.*>>)\\s*endobj", in: text, lazy: true)?[1],
              let metaNumber = firstMatch(#"/Metadata\s+(\d+)\s+0\s+R"#, in: catalog).flatMap({ Int($0[1]) }),
              let metaObject = lastMatch("(?s)\\n\(metaNumber) 0 obj\\s*<<(.*?)>>\\s*stream\\r?\\n", in: text)
        else { throw FacturXError.unexpectedPDF("Metadaten nicht gefunden") }
        guard !metaObject[1].contains("/Filter") else { throw FacturXError.unexpectedPDF("Metadaten komprimiert") }
        guard let length = firstMatch(#"/Length\s+(\d+)"#, in: metaObject[1]).flatMap({ Int($0[1]) }),
              let streamStart = metaObject.endOffset
        else { throw FacturXError.unexpectedPDF("Länge der Metadaten fehlt") }
        let xmpBytes = pdf.subdata(in: streamStart..<(streamStart + length))
        guard let xmp = String(data: xmpBytes, encoding: .utf8) else { throw FacturXError.unexpectedPDF("XMP nicht lesbar") }
        if xmp.contains("urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#") { return pdf } // already done

        let level = xmp.contains(profileKeyword + "XRECHNUNG") ? "XRECHNUNG" : "EN 16931"
        let newXMP = try extendedXMP(xmp, conformanceLevel: level)

        // 3. Append: new metadata object, new catalog, xref, trailer.
        var out = pdf
        if out.last != 0x0A { out.append(0x0A) }
        let newMeta = size
        let metaOffset = out.count
        let xmpData = Data(newXMP.utf8)
        out.append(Data("\(newMeta) 0 obj\n<</Length \(xmpData.count)/Type/Metadata/Subtype/XML>>\nstream\n".utf8))
        out.append(xmpData)
        out.append(Data("\nendstream\nendobj\n".utf8))

        let newCatalog = catalog.replacingOccurrences(of: "/Metadata \(metaNumber) 0 R", with: "/Metadata \(newMeta) 0 R")
        guard newCatalog != catalog else { throw FacturXError.unexpectedPDF("Katalog unverändert") }
        let catalogOffset = out.count
        out.append(Data("\(root) 0 obj\n\(newCatalog)\nendobj\n".utf8))

        let xrefOffset = out.count
        var xref = "xref\n\(root) 1\n\(entry(catalogOffset))\(newMeta) 1\n\(entry(metaOffset))"
        xref += "trailer\n<</Size \(newMeta + 1)/Root \(root) 0 R"
        if let info { xref += "/Info \(info)" }
        if let id { xref += "/ID\(id)" }
        xref += "/Prev \(startxref)>>\nstartxref\n\(xrefOffset)\n%%EOF\n"
        out.append(Data(xref.utf8))
        return out
    }

    /// One 20-byte cross-reference entry.
    private static func entry(_ offset: Int) -> String {
        String(format: "%010d 00000 n \n", offset)
    }

    /// Adds the PDF/A extension schema for the fx: namespace and the fx: values.
    static func extendedXMP(_ xmp: String, conformanceLevel: String) throws -> String {
        let schema = """
        <rdf:li rdf:parseType="Resource"><pdfaSchema:schema>Factur-X PDFA Extension Schema</pdfaSchema:schema>\
        <pdfaSchema:namespaceURI>urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#</pdfaSchema:namespaceURI>\
        <pdfaSchema:prefix>fx</pdfaSchema:prefix><pdfaSchema:property><rdf:Seq>\
        \(property("DocumentFileName", "The name of the embedded XML document"))\
        \(property("DocumentType", "The type of the hybrid document in capital letters, e.g. INVOICE or ORDER"))\
        \(property("Version", "The actual version of the standard applying to the embedded XML document"))\
        \(property("ConformanceLevel", "The conformance level of the embedded XML document"))\
        </rdf:Seq></pdfaSchema:property></rdf:li>
        """
        let values = """
        <rdf:Description rdf:about="" xmlns:fx="urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#">\
        <fx:DocumentType>INVOICE</fx:DocumentType><fx:DocumentFileName>\(attachmentName)</fx:DocumentFileName>\
        <fx:Version>1.0</fx:Version><fx:ConformanceLevel>\(conformanceLevel)</fx:ConformanceLevel></rdf:Description>
        """
        var result = xmp
        if let bag = result.range(of: "<pdfaExtension:schemas><rdf:Bag>") {
            result.insert(contentsOf: schema, at: bag.upperBound)
        } else {
            let description = """
            <rdf:Description rdf:about="" xmlns:pdfaExtension="http://www.aiim.org/pdfa/ns/extension/" \
            xmlns:pdfaSchema="http://www.aiim.org/pdfa/ns/schema#" xmlns:pdfaProperty="http://www.aiim.org/pdfa/ns/property#">\
            <pdfaExtension:schemas><rdf:Bag>\(schema)</rdf:Bag></pdfaExtension:schemas></rdf:Description>
            """
            guard let end = result.range(of: "</rdf:RDF>") else { throw FacturXError.unexpectedPDF("XMP ohne RDF") }
            result.insert(contentsOf: description, at: end.lowerBound)
        }
        guard let end = result.range(of: "</rdf:RDF>") else { throw FacturXError.unexpectedPDF("XMP ohne RDF") }
        result.insert(contentsOf: values, at: end.lowerBound)
        return result
    }

    private static func property(_ name: String, _ description: String) -> String {
        "<rdf:li rdf:parseType=\"Resource\"><pdfaProperty:name>\(name)</pdfaProperty:name>"
            + "<pdfaProperty:valueType>Text</pdfaProperty:valueType><pdfaProperty:category>external</pdfaProperty:category>"
            + "<pdfaProperty:description>\(description)</pdfaProperty:description></rdf:li>"
    }

    // MARK: - tiny regex helpers

    private struct Match {
        let groups: [String]
        let endOffset: Int?
        subscript(i: Int) -> String { groups[i] }
    }

    private static func matches(_ pattern: String, in text: String) -> [Match] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map { m in
            let groups = (0..<m.numberOfRanges).map { i -> String in
                let r = m.range(at: i)
                return r.location == NSNotFound ? "" : ns.substring(with: r)
            }
            // Latin-1 text: one UTF-16 unit per byte, so NSRange offsets are byte offsets.
            return Match(groups: groups, endOffset: m.range.location + m.range.length)
        }
    }

    private static func firstMatch(_ pattern: String, in text: String) -> Match? { matches(pattern, in: text).first }

    /// Last match. With `lazy`, `.*` in the pattern is made non-greedy so one object is matched, not several.
    private static func lastMatch(_ pattern: String, in text: String, lazy: Bool = false) -> Match? {
        matches(lazy ? pattern.replacingOccurrences(of: ".*>>", with: ".*?>>") : pattern, in: text).last
    }
}
