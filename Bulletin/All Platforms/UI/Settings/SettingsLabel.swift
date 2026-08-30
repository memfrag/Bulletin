//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import SwiftUI

/// A settings label, punctuated the way the platform expects.
///
/// Mac settings labels end in a colon and iOS ones do not. The colon stays out
/// of the localized string either way: it is punctuation belonging to the
/// layout rather than part of what the label says, and no translator should
/// have to carry it.
func settingsLabel(_ key: String.LocalizationValue, comment: StaticString) -> Text {
    let text = String(localized: key, comment: comment)
    #if os(macOS)
    return Text(verbatim: text + ":")
    #else
    return Text(verbatim: text)
    #endif
}
