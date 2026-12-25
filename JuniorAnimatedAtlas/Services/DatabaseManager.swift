//
//  DatabaseManager.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 19/11/26.
//

import Foundation

enum DatabaseError: Error {
    case invalidJSON
}

final class DatabaseManager {

    private let downloader = S3JSONDownloader()

    private var databaseURL: URL {

        let applicationSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]

        let directory = applicationSupport
            .appendingPathComponent(
                "JuniorAnimatedAtlas",
                isDirectory: true
            )

        return directory.appendingPathComponent(
            AppConfig.databaseFileName
        )
    }

    func ensureDatabaseAvailable() async throws -> URL {

        // 1. Check whether database already exists
        if FileManager.default.fileExists(
            atPath: databaseURL.path
        ) {
            return databaseURL
        }

        // 2. Download from S3
        let data = try await downloader.downloadDatabase()

        // 3. Validate JSON syntax
        do {
            _ = try JSONSerialization.jsonObject(
                with: data,
                options: [.fragmentsAllowed]
            )
        } catch {
            throw DatabaseError.invalidJSON
        }

        // 4. Create local directory
        try FileManager.default.createDirectory(
            at: databaseURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        // 5. Save database atomically
        try data.write(
            to: databaseURL,
            options: .atomic
        )

        return databaseURL
    }
}
