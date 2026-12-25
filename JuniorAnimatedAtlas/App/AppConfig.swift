//
//  AppConfig.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 19/11/26.
//



import Foundation

enum AppConfig {

    // Cognito Identity Pool
    static let identityPoolID = "ap-south-1:5fa7f07e-8536-4793-b629-a6f48b7c1c82"

    // Cognito Identity Pool region
    static let identityPoolRegion = "ap-south-1"

    // S3 bucket details
    static let bucketName = "dev-fmiapps"
    
    
    // Region where the S3 bucket exists
    static let s3Region = "ap-south-1"

      
    // Database
//    static let databaseObjectKey = "prod/jaa-eng/jaa-eng-ios.json" //dev
    static let databaseObjectKey = "prod/jaa-eng/jaa-eng-ios.json" // prod
    static let databaseFileName = "database.json"
}
