//
//  AppConfig.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 19/11/26.
//



import Foundation

enum AppConfig {

    static let btnReachUs = "Llegar a nosotras" // Reach US
    static let btnPrivacyPolicy = "política de privacidad" //"Privacy Policy"
    static let downloadingMessage = "Descargar" //
    static let btnTakeTest = "Transcripción" // Take a test
    static let btnPreviewVideo = "Vista previa del video" // "Preview Video"
    static let btnPlayVideo = "Reproducir video" // "Play video"
    static let btnDownloadVideo = "Descargar vídeo" // "Download video"
    static let btnBuyAll = "Comprar todo" //"Buy All"
    static let btnBuy = "Comprar" //"Buy Content"
    static let purchaseSuccessMessage = "Course purchased successfully."
    static let appName = "Junior Anatomía"
    
    // Cognito Identity Pool
    static let identityPoolID = "ap-south-1:5fa7f07e-8536-4793-b629-a6f48b7c1c82"

    // Cognito Identity Pool region
    static let identityPoolRegion = "ap-south-1"

    // S3 bucket details
    static let bucketName = "dev-fmiapps"
    
    
    // Region where the S3 bucket exists
    static let s3Region = "ap-south-1"

      
    // Database
  static let databaseObjectKey = "prod/jaa-spanish/jaa-spanish.json" //dev
//   static let databaseObjectKey = "prod/jaa-spanish/jaa-spanish-1.json"
//    static let databaseObjectKey = "prod/jaa-eng/jaa-eng-ios.json" // prod
    static let databaseFileName = "database.json"
}
