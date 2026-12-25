//
//  DownloadManifestStore.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 23/11/26.
//

import Foundation

final class DownloadManifestStore {

    private let bucketName = "dev-fmiapps"

    var localManifestURL: URL {
        let applicationSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]

        let directory = applicationSupport.appendingPathComponent(
            "JuniorAnimatedAtlas",
            isDirectory: true
        )

        return directory.appendingPathComponent("DownloadManifest.json")
    }

    func createManifest(from databaseURL: URL) throws -> DownloadManifest {
        let data = try Data(contentsOf: databaseURL)

        let decoder = JSONDecoder()
        let catalog = try decoder.decode(DatabaseCatalog.self, from: data)

        guard let parentCourse = catalog.jsonData.courseList.first(
            where: { $0.courseVideoID == "0" }
        ) else {
            throw ManifestError.missingParentCourse
        }

        let courses = catalog.jsonData.courseList.flatMap(\.coursesList)

        let manifestCourses = courses.map { course in
            let videoKey = normalizeS3Path(course.courseVideo)
            let quizKey = normalizeS3Path(course.quiz)

            let safeID = course.courseID.replacingOccurrences(
                of: "[^A-Za-z0-9_-]",
                with: "_",
                options: .regularExpression
            )

            return DownloadManifestCourse(
                courseVideoID: course.courseVideoID,
                courseTitle: course.courseTitle,
                courseImage: course.courseImage,
                courseDescription: course.courseDescription,
                courseVideo: course.courseVideo,
                quiz: course.quiz,
                courseID: course.courseID,
                videoObjectKey: videoKey,
                quizObjectKey: quizKey,
                localVideoFileName: "\(safeID)_\(URL(fileURLWithPath: videoKey).lastPathComponent)",
                localQuizFileName: "\(safeID)_\(URL(fileURLWithPath: quizKey).lastPathComponent)"
            )
        }

        let manifest = DownloadManifest(
            buyAllProductID: parentCourse.courseID,
            courses: manifestCourses
        )

        try save(manifest)

        return manifest
    }

    func load() throws -> DownloadManifest {
        let data = try Data(contentsOf: localManifestURL)
        return try JSONDecoder().decode(DownloadManifest.self, from: data)
    }

    func save(_ manifest: DownloadManifest) throws {
        try FileManager.default.createDirectory(
            at: localManifestURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(manifest)
        try data.write(to: localManifestURL, options: .atomic)
    }

    private func normalizeS3Path(_ path: String) -> String {
        var key = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        // S3 GetObject expects the object key, not the bucket name.
        let bucketPrefix = "\(bucketName)/"

        if key.hasPrefix(bucketPrefix) {
            key.removeFirst(bucketPrefix.count)
        }

        return key
    }
}
