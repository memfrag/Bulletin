//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import SwiftUI

extension View {
    func engineeringModeSheet() -> some View {
        self.modifier(EngineeringModeSheetViewModifier())
    }
}

struct EngineeringModeSheetViewModifier: ViewModifier {
    
    @State private var isPresented: Bool = false
    
    @Environment(EngineeringMode.self) private var engineeringMode

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                NavigationStack {
                    EngineeringModeForm()
                        .navigationTitle("Engineering Mode")
                        #if os(iOS)
                        .navigationBarTitleDisplayMode(.inline)
                        #endif
                        .toolbar {
                            #if os(macOS)
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    isPresented = false
                                } label: {
                                    Image(systemName: "xmark")
                                }
                            }
                            #else
                            ToolbarItem(placement: .topBarTrailing) {
                                Button {
                                    isPresented = false
                                } label: {
                                    Image(systemName: "xmark")
                                }
                            }
                            #endif
                        }
                }
                .environment(engineeringMode)
            }
            // The boilerplate opened this with a shake on iOS, via an
            // `onShake` modifier that exists in no package here — the iOS path
            // had simply never been compiled. Detecting a shake means owning
            // the first responder, which would take focus away from every text
            // field in the app, and this sheet is currently presented by
            // nothing on either platform. So there is no iOS trigger until
            // something needs one.
    }
}
