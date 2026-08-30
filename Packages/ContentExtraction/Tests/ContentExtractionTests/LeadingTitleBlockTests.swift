//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import Testing
import SwiftSoup
@testable import ContentExtraction

/// The shapes here are not invented: each is the opening of a page that a real
/// subscription served, taken from the extraction cache.
@Suite("Leading title block")
struct LeadingTitleBlockTests {

    private func strip(_ html: String, title: String?) throws -> String {
        let document = try SwiftSoup.parseBodyFragment(html)
        let body = try #require(document.body())
        LeadingTitleBlock.strip(from: body, title: title)
        return try body.text()
    }

    private let prose = "<p>As I've said in the past, I really like technical discussion that happens across blog posts, because different people bring a variety of style and perspective to it.</p>"

    @Test("A heading repeating the title goes, with its date")
    func headingAndDate() throws {
        let text = try strip("""
        <h1>Stateless Actors</h1>
        <div><p>May 29, 2026</p></div>
        \(prose)
        """, title: "Stateless Actors")

        #expect(!text.contains("Stateless Actors"))
        #expect(!text.contains("May 29, 2026"))
        #expect(text.contains("As I've said"))
    }

    @Test("A time element goes even when the heading is an h2")
    func headingAndTimeElement() throws {
        let text = try strip("""
        <h2 class="post-title">Swipe actions outside of List in SwiftUI</h2>
        <time datetime="2026-06-16" class="post-date">16 Jun 2026</time>
        \(prose)
        """, title: "Swipe actions outside of List in SwiftUI")

        #expect(!text.contains("Swipe actions outside"))
        #expect(!text.contains("16 Jun 2026"))
    }

    @Test("A title buried in wrapper divs is still found")
    func nestedHeading() throws {
        let text = try strip("""
        <div class="mx-auto"><div class="mt-4"><div class="text-center">
        <h1 class="font-bold">Using Claude with Apple Foundation Models</h1>
        <div class="text-sm"><span><time datetime="2026-06-12">June 12, 2026</time><span>•</span><span>8 min read</span></span></div>
        </div>\(prose)</div></div>
        """, title: "Using Claude with Apple Foundation Models")

        #expect(!text.contains("Using Claude"))
        #expect(!text.contains("June 12, 2026"))
        #expect(text.contains("As I've said"))
    }

    @Test("A lone date is removed even with no heading to match")
    func dateWithoutHeading() throws {
        let text = try strip("""
        <header><nav></nav></header>
        <main><article><time datetime="2026-06-23">23 Jun 2026</time>\(prose)</article></main>
        """, title: "Taking control of toolbar items in SwiftUI")

        #expect(!text.contains("23 Jun 2026"))
        #expect(text.contains("As I've said"))
    }

    @Test("Content that never repeated the title is left alone")
    func noMasthead() throws {
        let text = try strip(prose, title: "Some Other Title")
        #expect(text.contains("As I've said"))
    }

    @Test("A site name on the title tag still matches the page's heading")
    func titleWithSiteSuffix() throws {
        let text = try strip("<h1>An Even Closer Look at Protocols</h1>\(prose)",
                             title: "An Even Closer Look at Protocols — massicotte.org")
        #expect(!text.contains("An Even Closer Look"))
    }

    @Test("A heading that only prefixes the title is kept when it is short")
    func shortHeadingIsNotATitle() throws {
        let text = try strip("<h2>Notes</h2>\(prose)", title: "Notes on Swift Concurrency")
        #expect(text.contains("Notes"))
    }

    @Test("A heading further down the article survives")
    func headingAfterProseSurvives() throws {
        let text = try strip("""
        \(prose)\(prose)
        <h2>Stateless Actors</h2>
        \(prose)
        """, title: "Stateless Actors")

        #expect(text.contains("Stateless Actors"))
    }

    @Test("A short opening sentence that mentions a year is not a date line")
    func proseMentioningAYearSurvives() throws {
        let text = try strip("<p>It was 1984, and nothing worked.</p>\(prose)",
                             title: "A History")
        #expect(text.contains("It was 1984"))
    }

    @Test("Extraction with no title at all does not crash")
    func missingTitle() throws {
        let text = try strip("<h1>Whatever</h1>\(prose)", title: nil)
        #expect(text.contains("Whatever"))
    }
}
