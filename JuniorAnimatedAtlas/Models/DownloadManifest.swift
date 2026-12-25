//
//  DownloadManifest.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 23/11/26.
//


import Foundation

struct DownloadManifest: Codable {
    var schemaVersion: Int = 1

    // Parent product ID for Buy All
    var buyAllProductID: String? = nil

    var courses: [DownloadManifestCourse]

    // All seven StoreKit product identifiers
    var allProductIDs: Set<String> {
        var identifiers = Set(courses.map(\.courseID))

        if let buyAllProductID {
            identifiers.insert(buyAllProductID)
        }

        return identifiers
    }
}

struct DownloadManifestCourse: Codable, Identifiable {

    // Source fields from database.json
    let courseVideoID: String
    let courseTitle: String
    let courseImage: String
    let courseDescription: String
    let courseVideo: String
    let quiz: String
    let courseID: String

    // Normalized S3 object keys
    let videoObjectKey: String
    let quizObjectKey: String

    // Local filenames
    // Update these only after a successful download
    let localVideoFileName: String
    let localQuizFileName: String

    // Download and purchase status
    var isVideoDownloaded: Bool = false
    var isQuizDownloaded: Bool = false
    var isPurchased: Bool = false

    var id: String { courseID }
}
