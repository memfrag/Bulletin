//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import Foundation
import SwiftSoup

/// Removes the page's own title block from extracted content.
///
/// Every reader draws its own header — the title, the byline, the date — and
/// the page being extracted almost always opens with the same three things.
/// Left alone, the article is read under its title twice, with two dates.
///
/// Only the very start of the content is touched, and only elements that are
/// unmistakably the page's masthead: a heading that repeats the title, a
/// `<time>`, or a short line that is nothing but a date. Anything after real
/// prose has begun is the article's own, whatever it says.
enum LeadingTitleBlock {

    /// How much text may precede an element before it stops counting as part of
    /// the opening block.
    private static let leadingTextAllowance = 200

    /// The longest a line can be and still be read as a date rather than prose.
    private static let dateLineLimit = 60

    static func strip(from root: Element, title: String?) {

        // Work on a snapshot: removing elements while walking the live tree
        // invalidates the traversal.
        let candidates = leadingElements(of: root)

        for element in candidates {
            guard isLeading(element, in: root) else { break }

            if let title, isDuplicateHeading(element, of: title) {
                try? element.remove()
                continue
            }

            if isDateLine(element) {
                try? element.remove()
            }
        }
    }

    // MARK: - Candidates

    /// Elements worth examining, in document order.
    ///
    /// Headings and dates are sometimes direct children of the article and
    /// sometimes buried a few wrappers deep, so this cannot just walk the
    /// root's children.
    private static func leadingElements(of root: Element) -> [Element] {
        let selector = "h1, h2, h3, time, p, div, span, header"
        return (try? root.select(selector).array()) ?? []
    }

    /// Whether nothing substantial has been said before this element.
    ///
    /// Measured by the text of everything preceding it in document order. Once
    /// a couple of sentences have gone by, the article has started and nothing
    /// after that point is a masthead.
    private static func isLeading(_ element: Element, in root: Element) -> Bool {
        var seen = 0
        var node: Element? = element

        while let current = node, current !== root {
            for sibling in previousSiblings(of: current) {
                seen += ((try? sibling.text()) ?? "").count
                if seen > leadingTextAllowance { return false }
            }
            node = current.parent()
        }
        return true
    }

    private static func previousSiblings(of element: Element) -> [Element] {
        guard let parent = element.parent() else { return [] }
        let siblings = parent.children().array()
        guard let index = siblings.firstIndex(where: { $0 === element }) else { return [] }
        return Array(siblings[..<index])
    }

    // MARK: - Tests for each kind of masthead

    private static func isDuplicateHeading(_ element: Element, of title: String) -> Bool {
        guard ["h1", "h2", "h3"].contains(element.tagName()) else { return false }
        let heading = normalized((try? element.text()) ?? "")
        let title = normalized(title)

        if heading == title { return true }

        // A page's <title> tag usually carries a site name that the heading on
        // the page does not: "Stateless Actors — massicotte.org". Requiring a
        // decent length keeps a generic heading like "Notes" from matching a
        // title that merely begins with it.
        return heading.count >= 12 && title.hasPrefix(heading)
    }

    /// Whether this element is a date and nothing else.
    ///
    /// A `<time>` says so itself. Otherwise the line has to be short and to
    /// look like a date — a year alone is not enough, because an article may
    /// legitimately open with a short sentence mentioning one.
    private static func isDateLine(_ element: Element) -> Bool {
        if element.tagName() == "time" { return true }

        // A wrapper counts only if a date is all it holds.
        let text = ((try? element.text()) ?? "").trimmed
        guard !text.isEmpty, text.count <= dateLineLimit else { return false }
        return looksLikeADate(text)
    }

    private static let monthNames = [
        "january", "february", "march", "april", "may", "june", "july",
        "august", "september", "october", "november", "december",
        "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec"
    ]

    private static func looksLikeADate(_ text: String) -> Bool {
        let lowercased = text.lowercased()

        // A four-digit year is necessary but nowhere near sufficient.
        guard lowercased.range(of: #"\b(19|20)\d{2}\b"#, options: .regularExpression) != nil else {
            return false
        }

        if monthNames.contains(where: { lowercased.contains($0) }) { return true }

        // 2026-06-12, 12/06/2026, 12.06.2026
        return lowercased.range(
            of: #"\b\d{1,4}[-/.]\d{1,2}[-/.]\d{1,4}\b"#,
            options: .regularExpression
        ) != nil
    }

    // MARK: - Comparison

    /// Case- and whitespace-insensitive, so that a title wrapped across lines
    /// in the markup still matches the feed's single-line version.
    private static func normalized(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
