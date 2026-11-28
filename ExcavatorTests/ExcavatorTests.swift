//
//  ExcavatorTests.swift
//  ExcavatorTests
//
//  Created by Tamas Nemeth on 2026. 11. 27..
//


import Foundation
import Testing
@testable import Excavator

struct ExcavatorTests {

    @Test func basicFilesystemScan() throws {
        let manager = FileManager.default

        let root = manager.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? manager.removeItem(at: root)
        }

        let nested = root.appendingPathComponent("nested")

        try manager.createDirectory(
            at: nested,
            withIntermediateDirectories: true
        )

        try Data(repeating: 0, count: 4096)
            .write(to: root.appendingPathComponent("first.bin"))

        try Data(repeating: 0, count: 1024)
            .write(to: nested.appendingPathComponent("second.bin"))

        let result = try FolderScanner.scan(root)

        #expect(result.files == 2)
        #expect(result.directories == 1)
        #expect(result.logicalBytes == 5120)
        #expect(result.skippedSymlinks == 0)
        #expect(result.errors == 0)
    }

    @Test func symbolicLinkLoopIsSkipped() throws {
        let manager = FileManager.default

        let root = manager.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? manager.removeItem(at: root)
        }

        try manager.createDirectory(
            at: root,
            withIntermediateDirectories: true
        )

        try manager.createSymbolicLink(
            at: root.appendingPathComponent("loop"),
            withDestinationURL: root
        )

        let result = try FolderScanner.scan(root)

        #expect(result.files == 0)
        #expect(result.directories == 0)
        #expect(result.logicalBytes == 0)
        #expect(result.skippedSymlinks == 1)
        #expect(result.errors == 0)
    }

    @Test func emptyDirectoryScan() throws {
        let manager = FileManager.default

        let root = manager.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? manager.removeItem(at: root)
        }

        try manager.createDirectory(
            at: root,
            withIntermediateDirectories: true
        )

        let result = try FolderScanner.scan(root)

        #expect(result.files == 0)
        #expect(result.directories == 0)
        #expect(result.logicalBytes == 0)
        #expect(result.errors == 0)
    }
}
