//
//  ContentView.swift
//  Excavator
//
//  Created by Tamas Nemeth on 2026. 11. 27..
//


import SwiftUI
import Foundation
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var showFolderPicker = false
    @State private var isScanning = false
    @State private var summary: ScanSummary?
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            header

            Divider()

            if isScanning {
                HStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.small)

                    Text("Excavating...")
                        .foregroundStyle(.secondary)
                }
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
            } else if let summary {
                resultsView(summary)
            } else if let errorMessage {
                ContentUnavailableView(
                    "Scan failed",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
            } else {
                ContentUnavailableView(
                    "Nothing excavated yet",
                    systemImage: "internaldrive",
                    description: Text(
                        "Select a folder to analyse its contents."
                    )
                )
            }
        }
        .padding(24)
        .frame(minWidth: 520, minHeight: 420)
        .fileImporter(
            isPresented: $showFolderPicker,
            allowedContentTypes: [.folder]
        ) { result in
            switch result {
            case .success(let url):
                startScan(url)

            case .failure(let error):
                summary = nil
                errorMessage = error.localizedDescription
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Excavator")
                    .font(.largeTitle.bold())

                Text("Filesystem analyser · M1.1")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                showFolderPicker = true
            } label: {
                Label("Select Folder…", systemImage: "folder")
            }
            .disabled(isScanning)
        }
    }

    private func resultsView(
        _ result: ScanSummary
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(result.root.lastPathComponent)
                    .font(.title2.bold())

                Text(result.root.path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Logical size")
                    .foregroundStyle(.secondary)

                Text(
                    ByteCountFormatter.string(
                        fromByteCount: result.logicalBytes,
                        countStyle: .file
                    )
                )
                .font(.system(
                    size: 36,
                    weight: .semibold,
                    design: .rounded
                ))

                Text("\(result.logicalBytes) bytes")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Divider()

            LabeledContent("Files") {
                Text(result.files, format: .number)
            }

            LabeledContent("Directories") {
                Text(result.directories, format: .number)
            }

            LabeledContent("Symbolic links skipped") {
                Text(result.skippedSymlinks, format: .number)
            }

            LabeledContent("Other entries skipped") {
                Text(result.skippedOtherEntries, format: .number)
            }

            LabeledContent("Scan errors") {
                Text(result.errors, format: .number)
                    .foregroundStyle(
                        result.errors == 0 ? Color.primary : Color.orange
                    )
            }

            LabeledContent("Elapsed") {
                Text(
                    String(
                        format: "%.3f s",
                        result.elapsedSeconds
                    )
                )
            }

            LabeledContent("Scanning speed") {
                Text(
                    String(
                        format: "%.0f items/s",
                        result.itemsPerSecond
                    )
                )
            }

            Spacer(minLength: 0)

            Label(
                result.errors == 0
                    ? "Scan complete"
                    : "Scan complete with errors",
                systemImage: result.errors == 0
                    ? "checkmark.circle.fill"
                    : "exclamationmark.triangle.fill"
            )
            .foregroundStyle(
                result.errors == 0 ? Color.green : Color.orange
            )
        }
        .monospacedDigit()
    }

    private func startScan(_ root: URL) {
        guard !isScanning else { return }

        isScanning = true
        summary = nil
        errorMessage = nil

        Task {
            defer {
                isScanning = false
            }

            do {
                summary = try await Task.detached(
                    priority: .userInitiated
                ) {
                    try FolderScanner.scan(root)
                }.value
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

#Preview {
    ContentView()
}
