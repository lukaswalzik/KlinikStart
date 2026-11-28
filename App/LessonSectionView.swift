import SwiftUI
import UIKit

struct LessonSectionView: View {
    let section: Lesson.Section
    let bundledSections: [Lesson.Section]

    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(section.title)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)

            if compact {
                if let image = section.presentation(from: bundledSections)?.first(where: { $0.kind == .image }) {
                    visualBlock(image)
                }
                let lead = section.body.components(separatedBy: "\n\n").first ?? section.body
                paragraphs(lead)
                if lead != section.body || section.presentation(from: bundledSections)?.contains(where: { $0.kind != .paragraph && $0.kind != .image }) == true {
                    DisclosureGroup("Abschnitt vertiefen") { fullSection }
                }
            } else {
                fullSection
            }
        }
        .studyPanel()
    }

    @ViewBuilder
    private var fullSection: some View {
        if let blocks = section.presentation(from: bundledSections) {
            ForEach(blocks.indices, id: \.self) { index in visualBlock(blocks[index]) }
        } else {
            paragraphs(section.body)
        }
    }

    @ViewBuilder
    private func visualBlock(_ block: Lesson.Block) -> some View {
        switch block.kind {
        case .paragraph:
            paragraphs(block.text ?? "")
        case .heading:
            Text(block.text ?? "")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 3)
        case .table:
            if let table = block.table {
                LessonTableView(table: table)
            }
        case .note:
            VStack(alignment: .leading, spacing: 7) {
                Label(block.title ?? "", systemImage: "info.circle")
                    .font(.subheadline.bold())
                    .foregroundStyle(StudyColor.accent)
                paragraphs(block.text ?? "")
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(StudyColor.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        case .disclosure:
            DisclosureGroup {
                paragraphs(block.text ?? "")
                    .padding(.top, 10)
            } label: {
                Text(block.title ?? "")
                    .font(.subheadline.bold())
            }
            .padding(13)
            .background(StudyColor.background, in: RoundedRectangle(cornerRadius: 12))
        case .image:
            if let illustration = block.image {
                VStack(alignment: .leading, spacing: 7) {
                    if let image = UIImage(data: illustration.data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .accessibilityLabel(Text(illustration.alt))
                    } else {
                        paragraphs(illustration.alt)
                    }
                    if let caption = illustration.caption {
                        Text(caption).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func paragraphs(_ text: String) -> some View {
        let parts = text.components(separatedBy: "\n\n").filter { !$0.isEmpty }
        return VStack(alignment: .leading, spacing: 9) {
            ForEach(parts.indices, id: \.self) { index in
                Text(parts[index])
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct LessonTableView: View {
    let table: Lesson.Table
    @Environment(\.dynamicTypeSize) private var dynamicType

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Group {
                if dynamicType.isAccessibilitySize || table.columns.count > 3 {
                    stackedRows
                } else {
                    grid
                }
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(StudyColor.background, in: RoundedRectangle(cornerRadius: 12))

            if let caption = table.caption {
                Text(caption).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var grid: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 0) {
            GridRow {
                ForEach(table.columns.indices, id: \.self) { column in
                    Text(table.columns[column])
                        .font(.caption.bold())
                        .foregroundStyle(StudyColor.accent)
                }
            }
            .padding(.vertical, 10)

            ForEach(table.rows.indices, id: \.self) { index in
                let row = table.rows[index]
                Divider().gridCellUnsizedAxes(.horizontal)
                GridRow {
                    ForEach(row.indices, id: \.self) { column in
                        cell(row[column], isRowTitle: column == 0)
                            .accessibilityLabel(Text(column == 0 ? row[column] : "\(table.columns[column]) \(row[column])"))
                    }
                }
                .padding(.vertical, 9)
            }
        }
    }

    private var stackedRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(table.rows.indices, id: \.self) { index in
                let row = table.rows[index]
                if index > 0 { Divider() }
                VStack(alignment: .leading, spacing: 6) {
                    cell(row[0], isRowTitle: true)
                    ForEach(row.indices.dropFirst(), id: \.self) { column in
                        Text("\(table.columns[column]) · \(row[column])")
                            .font(.subheadline)
                            .monospacedDigit()
                    }
                }
                .padding(.vertical, 9)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func cell(_ value: String, isRowTitle: Bool) -> some View {
        Text(value)
            .font(isRowTitle ? .subheadline.weight(.semibold) : .subheadline)
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
    }
}
