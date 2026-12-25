//
//  CatalogModels.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 23/11/26.
//


import Foundation

struct DatabaseCatalog: Decodable {
    let jsonData: DatabasePayload

    enum CodingKeys: String, CodingKey {
        case jsonData = "json-data"
    }
}

struct DatabasePayload: Decodable {
    let courseList: [CourseGroup]
}

struct CourseGroup: Decodable {
    let title: String
    let courseID: String
    let courseVideoID: String
    let description: String
    let displayImage: String
    let coursesList: [CourseRecord]
}

struct CourseRecord: Decodable {
    let courseVideoID: String
    let courseTitle: String
    let courseImage: String
    let courseDescription: String
    let courseVideo: String
    let quiz: String
    let courseID: String

    enum CodingKeys: String, CodingKey {
        case courseVideoID
        case courseTitle
        case courseImage
        case courseDescription
        case courseVideo
//        case quiz = "transcript"
        case quiz
        case courseID
    }
}


enum ManifestError: LocalizedError {
    case missingParentCourse

    var errorDescription: String? {
        switch self {
        case .missingParentCourse:
            return "The database does not contain a parent course."
        }
    }
}
