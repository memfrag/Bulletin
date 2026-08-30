//
//  Copyright © 2026 Martin Johannesson. All rights reserved.
//

import SwiftUI

/// Applies tags to an article.
///
/// Tags are user-applied and article-level. Nothing here applies one
/// automatically — streams are live queries and never mutate what they match,
/// so a tag means someone decided it.
struct TagEditor: View {

    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    let article: Article

    @State private var newTagName: String = ""

    private var applied: Set<UUID> {
        Set(library.tags(on: article).map(\.id))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tags", comment: "Tag editor title")
                .font(.headline)

            HStack {
                TextField(
                    text: $newTagName,
                    prompt: Text("New tag", comment: "Tag name placeholder")
                ) {
                    Text("New tag", comment: "Tag name field label")
                }
                .textFieldStyle(.roundedBorder)
                .labelsHidden()
                .onSubmit(addTag)

                Button(action: addTag) {
                    Image(systemName: "plus")
                }
                .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            let all = library.allTags
            if all.isEmpty {
                Text("No tags yet.", comment: "Tag editor empty state")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(all) { tag in
                            Toggle(isOn: binding(for: tag)) {
                                Text(tag.name)
                            }
                            #if os(macOS)
                            .toggleStyle(.checkbox)
                            #else
                            .toggleStyle(.checkmarkRow)
                            #endif
                        }
                    }
                }
                .frame(maxHeight: 160)
            }
        }
        .padding(14)
        #if os(macOS)
        .frame(width: 260)
        #endif
    }

    private func binding(for tag: Tag) -> Binding<Bool> {
        Binding(
            get: { applied.contains(tag.id) },
            set: { _ in library.toggleTag(tag, on: article) }
        )
    }

    private func addTag() {
        library.addTag(named: newTagName, to: article)
        newTagName = ""
    }
}

#if os(iOS)

// MARK: - Checkmark Row

/// A selectable row: the name, and a checkmark when it is on.
///
/// The shape iOS uses everywhere for picking several things out of a list, and
/// the nearest honest equivalent to the Mac's checkbox. A switch per tag would
/// turn a list of twenty tags into a wall of sliders.
private struct CheckmarkRowToggleStyle: ToggleStyle {

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack {
                configuration.label
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Image(systemName: "checkmark")
                    .foregroundStyle(Color.accentColor)
                    .opacity(configuration.isOn ? 1 : 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

extension ToggleStyle where Self == CheckmarkRowToggleStyle {
    fileprivate static var checkmarkRow: CheckmarkRowToggleStyle { CheckmarkRowToggleStyle() }
}

#endif
