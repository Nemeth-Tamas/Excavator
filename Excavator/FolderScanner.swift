//
//  FolderScanner.swift
//  Excavator
//
//  Created by Tamas Nemeth on 2026. 11. 27..
//

import Foundation

nonisolated struct ScanSummary: Sendable {
    let root: URL
    
    var files: Int = 0
    var directories: Int = 0
    var logicalBytes: Int64 = 0
    var skippedSymlinks: Int = 0
    var skippedOtherEntries: Int = 0
    var errors: Int = 0
    var elapsedSeconds: Double = 0
    
    var itemsPerSecond: Double {
        let items = files + directories
            + skippedSymlinks + skippedOtherEntries
        
        return Double(items) / max(elapsedSeconds, 0x000001)
    }
}

nonisolated enum FolderScanner {
    static func scan(_ root: URL) throws -> ScanSummary {
        let start = ProcessInfo.processInfo.systemUptime
        
        let hasAccess = root.startAccessingSecurityScopedResource()
        
        defer {
            if hasAccess {
                root.stopAccessingSecurityScopedResource()
            }
        }
        
        let manager = FileManager()
        
        let keys: Set<URLResourceKey> = [
            .isDirectoryKey,
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .fileSizeKey
        ]
        
        let rootValues = try root.resourceValues(forKeys: keys)
        
        guard rootValues.isDirectory == true,
              rootValues.isSymbolicLink != true else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        
        var summary = ScanSummary(root: root)
        var pendingDirectories: [URL] = [root]
        
        while let directory = pendingDirectories.popLast() {
            let entries: [URL]
            
            do {
                entries = try manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys), options: [])
            } catch {
                if directory == root {
                    throw error
                }
                
                summary.errors += 1
                continue
            }
            
            for entry in entries {
                do {
                    let values = try entry.resourceValues(forKeys: keys)
                    
                    if values.isSymbolicLink == true {
                        summary.skippedSymlinks += 1
                        continue
                    }
                    
                    if values.isDirectory == true {
                        summary.directories += 1
                        pendingDirectories.append(entry)
                        continue
                    }
                    
                    if values.isRegularFile == true {
                        guard let size = values.fileSize else {
                            summary.errors += 1
                            continue
                        }
                        
                        summary.files += 1
                        summary.logicalBytes += Int64(size)
                    } else {
                        summary.skippedOtherEntries += 1
                    }
                } catch {
                    summary.errors += 1
                }
            }
        }
        
        summary.elapsedSeconds = ProcessInfo.processInfo.systemUptime - start
        
        return summary
    }
}
