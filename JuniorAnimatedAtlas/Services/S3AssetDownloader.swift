//
//  S3AssetDownloader.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 23/11/26.
//


import Foundation
import AWSClientRuntime
import AWSSDKIdentity
import AWSS3
import Smithy

final class S3AssetDownloader {

    func download(
        objectKey: String,
        destinationURL: URL,
        cancellationToken: DownloadCancellationToken,
        onProgress: ((Int64, Int64?) -> Void)? = nil
    ) async throws -> URL {

        let credentialResolver = try CognitoAWSCredentialIdentityResolver(
            identityPoolId: AppConfig.identityPoolID,
            identityPoolRegion: AppConfig.identityPoolRegion
        )

        let configuration = try await S3Client.S3ClientConfig(
            awsCredentialIdentityResolver: credentialResolver,
            region: AppConfig.s3Region
        )

        let client = S3Client(config: configuration)

        let input = GetObjectInput(
            bucket: AppConfig.bucketName,
            key: objectKey
        )

        let output = try await client.getObject(input: input)

        guard let body = output.body else {
            throw AssetDownloadError.emptyResponse
        }
        
        try Task.checkCancellation()

        if cancellationToken.isCancelled {
            throw CancellationError()
        }

//        let totalBytes = output.contentLength
        let totalBytes = output.contentLength.map(Int64.init)

        try FileManager.default.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let temporaryURL = destinationURL.appendingPathExtension("download")

        // Remove any incomplete file left by an earlier attempt.
        try? FileManager.default.removeItem(at: temporaryURL)

        do {
            switch body {

            case .data:
                guard let data = try await body.readData(),
                      !data.isEmpty else {
                    throw AssetDownloadError.emptyResponse
                }

                try Task.checkCancellation()

                if cancellationToken.isCancelled {
                    throw CancellationError()
                }

                try data.write(to: temporaryURL, options: .atomic)
                onProgress?(Int64(data.count), totalBytes)

            case .stream(let stream as ReadableStream):

                guard FileManager.default.createFile(
                    atPath: temporaryURL.path,
                    contents: nil
                ) else {
                    throw AssetDownloadError.fileCreationFailed
                }

                let fileHandle = try FileHandle(forWritingTo: temporaryURL)

                defer {
                    try? fileHandle.close()
                }

                var downloadedBytes: Int64 = 0

                while let chunk = try await stream.readAsync(
                    upToCount: 1024 * 1024
                ) {
                    try Task.checkCancellation()

                    if cancellationToken.isCancelled {
                        throw CancellationError()
                    }

                    try fileHandle.write(contentsOf: chunk)
                    downloadedBytes += Int64(chunk.count)
                    onProgress?(downloadedBytes, totalBytes)
                }

                guard downloadedBytes > 0 else {
                    throw AssetDownloadError.emptyResponse
                }

            default:
                throw AssetDownloadError.unknownResponse
            }

            try Task.checkCancellation()

            if cancellationToken.isCancelled {
                throw CancellationError()
            }

            // Publish the completed file only after the download succeeds.
            
            try FileManager.default.moveItem(
                at: temporaryURL,
                to: destinationURL
            )

            return destinationURL

        } catch {
            try? FileManager.default.removeItem(at: temporaryURL)
            throw error
        }
    }
}

enum AssetDownloadError: LocalizedError {
    case emptyResponse
    case fileCreationFailed
    case unknownResponse

    var errorDescription: String? {
        switch self {
        case .emptyResponse:
            return "No file data was received from S3."

        case .fileCreationFailed:
            return "Could not create the local download file."

        case .unknownResponse:
            return "S3 returned an unsupported response format."
        }
    }
}
