import SwiftUI

struct PortListView: View {
    @EnvironmentObject private var viewModel: PortViewModel

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if viewModel.mergedRows.isEmpty {
                        emptyState
                    } else {
                        if !viewModel.favoriteRows.isEmpty {
                            sectionTitle("즐겨찾기")
                            ForEach(viewModel.favoriteRows) { row in
                                PortRowView(row: row)
                            }
                        }

                        if !viewModel.regularRows.isEmpty {
                            sectionTitle("전체 포트")
                            ForEach(viewModel.regularRows) { row in
                                PortRowView(row: row)
                            }
                        }
                    }
                }
                .padding(14)
            }
            .frame(width: 380)
            .frame(minHeight: 180, maxHeight: 520)

            Divider()

            footer
        }
        .frame(width: 380)
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "network")
                    .font(.title3)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading, spacing: 2) {
                    Text("WhatPort")
                        .font(.headline)
                    Text("\(viewModel.activePorts.count)개 활성 포트")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    viewModel.refresh()
                } label: {
                    Label("새로고침", systemImage: viewModel.isRefreshing ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("새로고침")
                .disabled(viewModel.isRefreshing)
            }

            HStack {
                Label("비활성 포트 포함", systemImage: "archivebox")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Toggle("", isOn: $viewModel.showInactivePorts)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
        }
        .padding(14)
    }

    private var footer: some View {
        HStack {
            if let lastError = viewModel.lastError, !lastError.isEmpty {
                Text(lastError)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(1)
            } else {
                Text(refreshStatusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("종료") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
        }
        .padding(14)
    }

    private var refreshStatusText: String {
        guard let lastRefreshedAt = viewModel.lastRefreshedAt else {
            return "새로고침 버튼을 눌러 포트 목록을 갱신"
        }

        return "마지막 갱신 \(lastRefreshedAt.formatted(date: .omitted, time: .standard))"
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "network.slash")
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            Text("실행 중인 localhost 서비스가 없습니다")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .padding(.top, 4)
    }
}
