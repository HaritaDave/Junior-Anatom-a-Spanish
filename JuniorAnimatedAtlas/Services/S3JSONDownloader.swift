//
//  S3JSONDownloader.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 19/11/26.
//

import Foundation
import AWSClientRuntime
import AWSSDKIdentity
import AWSS3
import Smithy

enum S3DownloadError: Error {
    case emptyResponse
}

final class S3JSONDownloader {

    func downloadDatabase() async throws -> Data {

        let credentialResolver =
            try CognitoAWSCredentialIdentityResolver(
                identityPoolId: AppConfig.identityPoolID,
                identityPoolRegion: AppConfig.identityPoolRegion
            )

        let configuration = try await S3Client.S3ClientConfig(
            awsCredentialIdentityResolver: credentialResolver,
            region: AppConfig.s3Region
        )

        let s3Client = S3Client(config: configuration)

        let input = GetObjectInput(
            bucket: AppConfig.bucketName,
            key: AppConfig.databaseObjectKey
        )

        let output = try await s3Client.getObject(input: input)

        guard let body = output.body,
              let data = try await body.readData() else {
            throw S3DownloadError.emptyResponse
        }

        return data
    }
}
