import SwiftUI

struct ReferenceView: View {
    let categories: [ReferenceCategory]

    @State private var searchText = ""
    @State private var selectedCategoryID: String? = nil

    private var visibleCategories: [ReferenceCategory] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return categories.compactMap { cat in
            if let selected = selectedCategoryID, selected != cat.id, query.isEmpty {
                return nil
            }
            if query.isEmpty {
                return cat
            }
            let matchingItems = cat.items.filter { item in
                item.name.lowercased().contains(query)
                    || item.value.lowercased().contains(query)
                    || item.note.lowercased().contains(query)
            }
            guard !matchingItems.isEmpty else { return nil }
            return ReferenceCategory(
                id: cat.id,
                title: cat.title,
                icon: cat.icon,
                accent: cat.accent,
                items: matchingItems
            )
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if searchText.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(title: "Alle", isSelected: selectedCategoryID == nil) {
                                selectedCategoryID = nil
                            }
                            ForEach(categories) { cat in
                                filterChip(title: cat.title, isSelected: selectedCategoryID == cat.id) {
                                    selectedCategoryID = cat.id
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                    }
                }

                if visibleCategories.isEmpty {
                    EmptyStateBox(
                        icon: "magnifyingglass",
                        title: "Nichts gefunden",
                        message: "Suche z.B. nach „Kalium“, „QTc“, „Anaphylaxie“, „CRP“ oder „Furosemid“."
                    )
                    .padding(.horizontal, 18)
                } else {
                    VStack(spacing: 16) {
                        ForEach(visibleCategories) { cat in
                            categorySection(cat)
                        }
                    }
                    .padding(.horizontal, 18)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .background(Theme.canvas)
        .navigationTitle("Kitteltasche")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Normwert, Medikament oder Notfall suchen...")
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.light()
            action()
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? Theme.primary : Theme.surface)
                        .overlay(
                            Capsule().strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
    }

    private func categorySection(_ category: ReferenceCategory) -> some View {
        let color = Theme.accent(named: category.accent)
        let tint = Theme.accentTint(named: category.accent)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: category.icon)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(color)
                    .frame(width: 30, height: 30)
                    .background(tint, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Text(category.title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
            }

            VStack(spacing: 0) {
                ForEach(Array(category.items.enumerated()), id: \.element.id) { idx, item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(item.name)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer(minLength: 6)
                            Text(item.value)
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(color)
                                .multilineTextAlignment(.trailing)
                        }
                        Text(item.note)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 10)

                    if idx < category.items.count - 1 {
                        Divider()
                            .overlay(Theme.border.opacity(0.6))
                    }
                }
            }
        }
        .clinicalCard(padding: 16)
    }
}
