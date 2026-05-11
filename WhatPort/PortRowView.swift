import SwiftUI

struct PortRowView: View {
    @EnvironmentObject private var viewModel: PortViewModel
    let row: PortRowData

    @State private var isEditing = false
    @State private var customName = ""
    @State private var memo = ""

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                viewModel.toggleFavorite(for: row)
            } label: {
                Image(systemName: row.isFavorite ? "star.fill" : "star")
                    .foregroundStyle(row.isFavorite ? .yellow : .secondary)
            }
            .buttonStyle(.plain)
            .help(row.isFavorite ? "즐겨찾기 해제" : "즐겨찾기 추가")

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(":\(row.port)")
                        .font(.system(.headline, design: .monospaced))
                        .foregroundStyle(row.isActive ? .primary : .secondary)

                    Text(row.displayName)
                        .font(.headline)
                        .lineLimit(1)

                    Spacer(minLength: 8)

                    statusBadge
                }

                Text(row.processLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if !row.addressLabel.isEmpty {
                    Text(row.addressLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if !row.pathLabel.isEmpty {
                    Text(row.pathLabel)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                if !row.memo.isEmpty {
                    Text(row.memo)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(10)
        .background(Color(NSColor.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .onTapGesture {
            guard row.isActive else {
                return
            }

            viewModel.openInBrowser(row: row)
        }
        .help(row.isActive ? "브라우저에서 열기" : "저장된 포트")
        .contextMenu {
            Button("브라우저에서 열기") {
                viewModel.openInBrowser(row: row)
            }
            .disabled(!row.isActive)

            Button("localhost로 열기") {
                viewModel.openInBrowser(port: row.port, host: "localhost")
            }
            .disabled(!row.isActive)

            Button("127.0.0.1로 열기") {
                viewModel.openInBrowser(port: row.port, host: "127.0.0.1")
            }
            .disabled(!row.isActive)

            Button("이름·메모 편집") {
                beginEditing()
            }

            if row.isFavorite {
                Button("즐겨찾기 해제") {
                    viewModel.removeFavorite(port: row.port)
                }
            } else {
                Button("즐겨찾기 추가") {
                    viewModel.toggleFavorite(for: row)
                }
            }
        }
        .sheet(isPresented: $isEditing) {
            editSheet
        }
    }

    private var statusBadge: some View {
        Text(row.isActive ? "Live" : "Saved")
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundStyle(row.isActive ? .green : .secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background((row.isActive ? Color.green : Color.gray).opacity(0.12), in: Capsule())
    }

    private var editSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("포트 \(row.port) 편집")
                .font(.headline)

            TextField("이름", text: $customName)
                .textFieldStyle(.roundedBorder)

            TextField("메모", text: $memo, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(3...5)

            HStack {
                Spacer()
                Button("취소") {
                    isEditing = false
                }
                Button("저장") {
                    viewModel.saveFavorite(port: row.port, customName: customName, memo: memo)
                    isEditing = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 340)
    }

    private func beginEditing() {
        customName = row.favorite?.customName ?? row.portInfo?.serviceName ?? ""
        memo = row.favorite?.memo ?? ""
        isEditing = true
    }
}
