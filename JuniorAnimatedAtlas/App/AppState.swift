//
//  AppState.swift
//  JuniorAnimatedAtlas
//
//  Created by Harita Dave on 19/11/26.
//


import Foundation
import Combine
import AWSClientRuntime
import SmithyHTTPAPI
internal import ClientRuntime
import Smithy

/// Identifies the type of course asset handled by download operations.
enum DownloadAsset: Equatable {
    case video
    case html
}

/// Represents the progress of one active asset download.
struct DownloadProgressItem: Identifiable, Equatable {
    let id: UUID
    let title: String
    var progress: Double?
}

/// Thread-safe cancellation flag for an individual download.
final class DownloadCancellationToken {
    private let lock = NSLock()
    private var cancelled = false

    var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    func cancel() {
        lock.lock()
        defer { lock.unlock() }
        cancelled = true
    }
}

/// Central observable state for database setup, course purchases, asset downloads,
/// manifest updates, and status messages displayed by the app's views.
/// All state mutations are isolated to the main actor.
@MainActor
final class AppState: ObservableObject {

    // MARK: - Published App State

    @Published var isLoading = true
    @Published var databaseURL: URL?
    @Published var downloadManifest: DownloadManifest?
    @Published var errorMessage: String?

    @Published private(set) var downloadingItems: Set<String> = []
    @Published private(set) var isBuyingAll = false
    @Published private(set) var statusMessages: [String: String] = [:]
    
    @Published private(set) var rootCourse: CourseGroup?
    
    // MARK: - Global Download Progress

    /// All currently active downloads, maintained in their start order.
    @Published private(set) var activeDownloads: [DownloadProgressItem] = []
    private var downloadCancellationTokens: [UUID: DownloadCancellationToken] = [:]
    
    // MARK: - Dependencies

    /// Ensures the app database is available locally.
    private let databaseManager = DatabaseManager()
    /// Reads and persists the local download manifest.
    private let manifestStore = DownloadManifestStore()
    /// Retrieves course assets from the configured S3 bucket.
    private let assetDownloader = S3AssetDownloader()
    /// Handles App Store product loading, purchases, and transaction entitlements.
    let storeKitManager = StoreKitManager()
    
    /// Auto-dismiss tasks keyed by course ID or operation key.
    private var statusMessageTasks: [String: Task<Void, Never>] = [:]
    
    // MARK: - Computed State

    /// Returns true if at least one course has been purchased.
    /// Used to control the visibility of the Buy All button.
    var hasAnyCoursePurchased: Bool {
        downloadManifest?.courses.contains {
            $0.isPurchased
        } ?? false
    }
    
    /// True when every course's HTML file is marked downloaded and exists locally.
    var areAllHTMLContentsDownloaded: Bool {
        guard let courses = downloadManifest?.courses,
              !courses.isEmpty else {
            return false
        }

        return courses.allSatisfy { isHTMLDownloaded($0) }
    }
    

    // MARK: - Initial Data

    /// Loads the database, then loads the existing manifest or creates one.
    /// Updates the loading and error state for the UI.
    func loadAppData() async {
        isLoading = true
        errorMessage = nil

        do {
            let localDatabaseURL =
                try await databaseManager.ensureDatabaseAvailable()

            databaseURL = localDatabaseURL
            
            // Load root course information for the Info screen.
            let databaseData = try Data(contentsOf: localDatabaseURL)

            let catalog = try JSONDecoder().decode(
                DatabaseCatalog.self,
                from: databaseData
            )

            rootCourse = catalog.jsonData.courseList.first {
                $0.courseVideoID == "0"
            }

            let manifestURL = manifestStore.localManifestURL

            if FileManager.default.fileExists(atPath: manifestURL.path) {
                downloadManifest = try manifestStore.load()
            } else {
                downloadManifest = try manifestStore.createManifest(
                    from: localDatabaseURL
                )
            }
            
            // Load App Store products and check existing purchase entitlements.
            if let manifest = downloadManifest {
                do {
                    try await storeKitManager.loadProducts(
                        productIDs: manifest.allProductIDs
                    )
                } catch {
                    // StoreKit product loading should not prevent the app from opening.
                    print("StoreKit product loading failed: \(error.localizedDescription)")
                }

                // Reads existing purchases without showing an Apple sign-in prompt.
                await storeKitManager.refreshPurchasedProducts()
                
                // Update local course purchase flags from verified entitlements.
                try syncPurchaseStatusWithStoreKit()
                
                // Download missing HTML files for previously purchased courses.
                await restorePurchasedHTMLContent()
            }

            isLoading = false

        } catch let error as AWSServiceError {
            print("AWS Error Code: \(error.errorCode ?? "None")")
            print("Message: \(error.message ?? "None")")
            
            if let httpError = error as? HTTPError {
                print("HTTP Status Code: \(httpError.httpResponse.statusCode)")
                if let data = try? await httpError.httpResponse.body.readData(),
                   let bodyString = String(data: data, encoding: .utf8) {
                    print("Raw Response Body: \(bodyString)")
                }
            }
        } catch {
            print("Other Error: \(error)")
        }
    }

    // MARK: - Purchase Status

    /// Returns the latest purchase flag stored for this course in the manifest.
    /// The manifest is synchronised with verified StoreKit entitlements during app launch
    /// and immediately after successful purchase operations.
    func isPurchased(_ course: DownloadManifestCourse) -> Bool {
        downloadManifest?.courses.first {
            $0.courseID == course.courseID
        }?.isPurchased ?? false
    }
    
    
    private func purchaseErrorMessage(_ error: Error) -> String {

        let nsError = error as NSError

        return """
        Purchase failed.

        \(nsError.localizedDescription)

        Error Domain: \(nsError.domain)
        Error Code: \(nsError.code)
        """
    }
    
    
    /// Synchronises the manifest's purchase flags with verified StoreKit entitlements.
    ///
    /// A Buy All purchase unlocks every course. Otherwise, each course is unlocked
    /// only when its individual product ID is present in StoreKit's entitlements.
    private func syncPurchaseStatusWithStoreKit() throws {
        guard var manifest = downloadManifest else { return }

        let hasPurchasedBuyAll: Bool

        if let buyAllProductID = manifest.buyAllProductID {
            hasPurchasedBuyAll = storeKitManager.isPurchased(buyAllProductID)
        } else {
            hasPurchasedBuyAll = false
        }

        for index in manifest.courses.indices {
            let courseProductID = manifest.courses[index].courseID

            manifest.courses[index].isPurchased =
                hasPurchasedBuyAll ||
                storeKitManager.isPurchased(courseProductID)
        }

        // Save all purchase-status changes together.
        try manifestStore.save(manifest)
        downloadManifest = manifest
    }


    // MARK: - Download Status
    
    /// Requests cancellation of the selected download only.
    func cancelDownload(id: UUID) {
        downloadCancellationTokens[id]?.cancel()
    }

    /// Checks both the manifest flag and the existence of the local video file.
    func isVideoDownloaded(_ course: DownloadManifestCourse) -> Bool {
        let current = currentCourse(course)

        return current?.isVideoDownloaded == true &&
            FileManager.default.fileExists(
                atPath: localURL(for: course, asset: .video).path
            )
    }

    /// Checks both the manifest flag and the existence of the local HTML quiz file.
    func isHTMLDownloaded(_ course: DownloadManifestCourse) -> Bool {
        let current = currentCourse(course)

        return current?.isQuizDownloaded == true &&
            FileManager.default.fileExists(
                atPath: localURL(for: course, asset: .html).path
            )
    }

    /// Checks whether the requested asset for a course is currently downloading.
    func isDownloading(
        _ courseID: String,
        asset: DownloadAsset
    ) -> Bool {
        downloadingItems.contains(itemKey(courseID, asset))
    }

    /// Returns the current temporary status message for the supplied key.
    func statusMessage(for courseID: String) -> String? {
        statusMessages[courseID]
    }
    
    // MARK: - Temporary Status Messages

    /// Shows a message and clears it after the requested duration.
    /// A previous timer for the same key is cancelled before starting a new one.
    private func showStatusMessage(
        _ message: String,
        for key: String,
        duration: UInt64 = 3_000_000_000
    ) {
        // Cancel any previous timer for this message.
        statusMessageTasks[key]?.cancel()

        statusMessages[key] = message

        statusMessageTasks[key] = Task { [weak self] in
            try? await Task.sleep(nanoseconds: duration)

            guard !Task.isCancelled else { return }

            self?.statusMessages[key] = nil
            self?.statusMessageTasks[key] = nil
        }
    }

    
    // MARK: - Restore Purchased Content

    /// Downloads missing HTML quiz files for all courses owned by the user.
    ///
    /// Purchase ownership is determined by verified StoreKit entitlements.
    /// Existing HTML files are not downloaded again.
    /// A download failure does not affect the user's purchase entitlement.
    func restorePurchasedHTMLContent() async {

        guard let courses = downloadManifest?.courses else { return }

        for course in courses {

            // Only restore content for courses the user owns.
            guard isPurchased(course) else { continue }

            // Skip courses whose HTML file is already available locally.
            guard !isHTMLDownloaded(course) else { continue }

            let courseID = course.courseID
            let key = itemKey(courseID, .html)

            // Avoid starting a duplicate download.
            guard !downloadingItems.contains(key) else { continue }

            downloadingItems.insert(key)

            defer {
                downloadingItems.remove(key)
            }

            do {
                // Download the missing HTML quiz.
                try await downloadAsset(course, asset: .html)

                // Mark the HTML as downloaded only after success.
                try updateCourse(courseID) {
                    $0.isQuizDownloaded = true
                }

            } catch is CancellationError {
                // Cancellation is intentional. Leave HTML unmarked.
            } catch {
                // Keep the purchase entitlement, but leave HTML unmarked.
                print(
                    "HTML restoration failed for \(course.courseTitle): \(error.localizedDescription)"
                )
            }
        }
    }

    
    // MARK: - Buy One Course

    /// Purchases an individual course through StoreKit and downloads its HTML quiz.
    ///
    /// The course is marked as purchased only after StoreKit confirms the transaction.
    /// HTML content is downloaded after successful purchase or when an entitlement
    /// already exists from an earlier purchase.
    func buyContent(_ course: DownloadManifestCourse) async {

        let courseID = course.courseID
        let key = itemKey(courseID, .html)

        guard !downloadingItems.contains(key) else { return }

        // Avoid initiating another purchase for an already-owned course.
        if isPurchased(course) {
            await downloadPurchasedHTML(for: course)
            return
        }

        downloadingItems.insert(key)
        statusMessages[courseID] = nil

        defer {
            downloadingItems.remove(key)
        }

        do {
            // Initiate the individual course purchase.
            let outcome = try await storeKitManager.purchase(
                productID: courseID
            )

            switch outcome {

            case .success:
                // Refresh verified entitlements and synchronise the manifest.
                await storeKitManager.refreshPurchasedProducts()
                try syncPurchaseStatusWithStoreKit()

                // Download the HTML quiz after purchase confirmation.
                try await downloadAsset(course, asset: .html)

                try updateCourse(courseID) {
                    $0.isQuizDownloaded = true
                }

                showStatusMessage(
                    AppConfig.purchaseSuccessMessage,//"Course purchased successfully.",
                    for: courseID
                )

            case .cancelled:
                showStatusMessage(
                    "Purchase was cancelled or the Apple sign-in was dismissed. No purchase was completed. If this was unexpected, please check your Apple Account and try again.",
                    for: courseID,
                    duration: 15_000_000_000
                )

            case .pending:
                showStatusMessage(
                    "Purchase is pending approval.",
                    for: courseID
                )

            case .unknown:
                showStatusMessage(
                    "The App Store returned an unexpected purchase result. Please try again.",
                    for: courseID,
                    duration: 15_000_000_000
                )
            }

        } catch is CancellationError {
            // Do not show an error when the user cancels the HTML download.
        } catch {
            print("❌ Individual purchase failed:", courseID)

            showStatusMessage(
                purchaseErrorMessage(error),
                for: courseID,
                duration: 20_000_000_000
            )
        }
    }

    /// Downloads the HTML quiz for a course that is already purchased.
    ///
    /// This is separate from the StoreKit purchase flow so previously purchased
    /// courses can download missing content without purchasing again.
    private func downloadPurchasedHTML(
        for course: DownloadManifestCourse
    ) async {

        let courseID = course.courseID
        let key = itemKey(courseID, .html)

        guard !downloadingItems.contains(key) else { return }

        downloadingItems.insert(key)
        statusMessages[courseID] = nil

        defer {
            downloadingItems.remove(key)
        }

        do {
            if !isHTMLDownloaded(course) {
                try await downloadAsset(course, asset: .html)

                try updateCourse(courseID) {
                    $0.isQuizDownloaded = true
                }
            }

            showStatusMessage(
                "Course content is available.",
                for: courseID
            )

        } catch is CancellationError {
            // Cancellation is intentional. Do not show an error.
        } catch {
            showStatusMessage(
                error.localizedDescription,
                for: courseID
            )
        }
    }


    // MARK: - Buy All Courses

    /// Purchases the single Buy All product through StoreKit.
    ///
    /// After StoreKit confirms ownership, all course purchase flags are synchronised
    /// from verified entitlements. Missing HTML quiz files are then downloaded.
    /// A failed HTML download does not affect the Buy All purchase entitlement.
    func buyAllContent() async {
        guard !isBuyingAll else { return }
        guard let manifest = downloadManifest else { return }

        guard let buyAllProductID = manifest.buyAllProductID,
              !buyAllProductID.isEmpty else {
            showStatusMessage(
                "The Buy All product is not configured.",
                for: "BUY_ALL"
            )
            return
        }

        isBuyingAll = true
        defer { isBuyingAll = false }

        do {
            // Refresh entitlements and synchronise the manifest before deciding
            // whether a new purchase is needed. This also catches purchases made
            // on another device since the app was last opened.
            await storeKitManager.refreshPurchasedProducts()
            try syncPurchaseStatusWithStoreKit()

            // If Buy All is already owned, restore any missing HTML without repurchasing.
            if storeKitManager.isPurchased(buyAllProductID) {
                await restorePurchasedHTMLContent()
                showBuyAllDownloadResult()
                return
            }

            // Buy All is offered only before any individual course has been purchased.
            if hasAnyCoursePurchased {
                showStatusMessage(
                    "You already own one or more courses. Buy All is unavailable.",
                    for: "BUY_ALL"
                )
                return
            }

            // Purchase the single Buy All product (not six individual products).
            let outcome = try await storeKitManager.purchase(
                productID: buyAllProductID
            )

            switch outcome {
            case .success:
                // Refresh verified ownership and update all six course flags.
                await storeKitManager.refreshPurchasedProducts()

                guard storeKitManager.isPurchased(buyAllProductID) else {
                    showStatusMessage(
                        "Purchase completed, but ownership could not be confirmed. Please try Restore Purchases.",
                        for: "BUY_ALL"
                    )
                    return
                }

                try syncPurchaseStatusWithStoreKit()

                // Download missing HTML for all newly unlocked courses.
                await restorePurchasedHTMLContent()
                showBuyAllDownloadResult()

            case .cancelled:
                showStatusMessage(
                    "Purchase cancelled.",
                    for: "BUY_ALL"
                )

            case .pending:
                showStatusMessage(
                    "Purchase is pending approval.",
                    for: "BUY_ALL"
                )

            case .unknown:
                showStatusMessage(
                    "Purchase could not be completed. Please try again.",
                    for: "BUY_ALL"
                )
            }

        } catch {
            print("❌ Buy All purchase failed")

            showStatusMessage(
                purchaseErrorMessage(error),
                for: "BUY_ALL",
                duration: 20_000_000_000
            )
        }
    }

    /// Displays a summary after attempting to download HTML for all owned courses.
    /// Purchase ownership remains unchanged if one or more downloads fail.
    private func showBuyAllDownloadResult() {
        guard let courses = downloadManifest?.courses else { return }

        let failedCourses = courses
            .filter { isPurchased($0) && !isHTMLDownloaded($0) }
            .map(\.courseTitle)

        if failedCourses.isEmpty {
            showStatusMessage(
                "All courses are now available.",
                for: "BUY_ALL"
            )
        } else {
            showStatusMessage(
                "All courses are purchased. Could not download: \(failedCourses.joined(separator: ", ")). Please retry.",
                for: "BUY_ALL"
            )
        }
    }

    // MARK: - Download HTML Quiz

    /// Ensures the purchased course's HTML quiz is available locally.
    ///
    /// Returns true when the HTML file is available, allowing the view
    /// to navigate to the test screen. A failed download can be retried.
    func downloadHTML(_ course: DownloadManifestCourse) async -> Bool {

        let courseID = course.courseID
        let key = itemKey(courseID, .html)

        // Only purchased courses can access the quiz.
        guard isPurchased(course) else {
            showStatusMessage(
                "Please purchase this content first.",
                for: courseID
            )
            return false
        }

        // Prevent duplicate downloads.
        guard !downloadingItems.contains(key) else {
            return false
        }

        // Already downloaded: no network request is needed.
        if isHTMLDownloaded(course) {
            return true
        }

        downloadingItems.insert(key)
        statusMessages[courseID] = nil

        defer {
            downloadingItems.remove(key)
        }

        do {
            try await downloadAsset(course, asset: .html)

            try updateCourse(courseID) {
                $0.isQuizDownloaded = true
            }

            showStatusMessage(
                "Quiz downloaded successfully.",
                for: courseID
            )

            return true

        } catch is CancellationError {
            return false
        } catch {
            showStatusMessage(
                error.localizedDescription,
                for: courseID
            )

            return false
        }
    }


    // MARK: - Download Video

    /// Downloads a course video when the course is marked purchased.
    /// Updates the manifest flag after the file has downloaded successfully.
    func downloadVideo(_ course: DownloadManifestCourse) async {
        guard isPurchased(course) else {
//            statusMessages[course.courseID] = "Please buy this content first."
            showStatusMessage(
                "Please buy this content first.",
                for: course.courseID
            )
            return
        }

        let key = itemKey(course.courseID, .video)

        guard !downloadingItems.contains(key) else { return }

        downloadingItems.insert(key)
        statusMessages[course.courseID] = nil

        defer {
            downloadingItems.remove(key)
        }

        do {
            try await downloadAsset(course, asset: .video)

            try updateCourse(course.courseID) {
                $0.isVideoDownloaded = true
            }

//            statusMessages[course.courseID] = "Video downloaded successfully."
            showStatusMessage(
                "Video downloaded successfully.",
                for: course.courseID
            )

        } catch is CancellationError {
            // Cancellation is intentional. Do not show an error.
        } catch {
            showStatusMessage(
                error.localizedDescription,
                for: course.courseID
            )
        }
    }

    // MARK: - Generic Asset Download

    /// Resolves the S3 object key and local destination, then downloads the asset.
    /// Each download maintains its own independent progress entry.
    private func downloadAsset(
        _ course: DownloadManifestCourse,
        asset: DownloadAsset
    ) async throws {

        let objectKey: String
        let assetName: String

        switch asset {
        case .html:
            objectKey = "prod/" + course.quizObjectKey
//            objectKey = course.quizObjectKey
            assetName = "Quiz"

        case .video:
            objectKey = "prod/" + course.videoObjectKey
//            objectKey = course.videoObjectKey
            assetName = "Video"
        }

        let destination = localURL(for: course, asset: asset)

        // Skip files that are already downloaded.
        if FileManager.default.fileExists(atPath: destination.path) {
            return
        }

        let downloadID = UUID()
        
        let cancellationToken = DownloadCancellationToken()
        downloadCancellationTokens[downloadID] = cancellationToken

        // Add a separate progress entry for this download.
        activeDownloads.append(
            DownloadProgressItem(
                id: downloadID,
                title: "\(course.courseTitle) - \(assetName)",
                progress: nil
            )
        )

        defer {
            downloadCancellationTokens.removeValue(forKey: downloadID)

            activeDownloads.removeAll {
                $0.id == downloadID
            }
        }
        
        _ = try await assetDownloader.download(
            objectKey: objectKey,
            destinationURL: destination,
            cancellationToken: cancellationToken,
            onProgress: { [weak self] receivedBytes, totalBytes in
                Task { @MainActor [weak self] in
                    guard let self,
                          let index = self.activeDownloads.firstIndex(
                            where: { $0.id == downloadID }
                          ) else {
                        return
                    }

                    if let totalBytes, totalBytes > 0 {
                        self.activeDownloads[index].progress = min(
                            Double(receivedBytes) / Double(totalBytes),
                            1.0
                        )
                    } else {
                        self.activeDownloads[index].progress = nil
                    }
                }
            }
        )
    }

    // MARK: - Local File URLs

    /// Returns the expected local file URL for a course video.
    func localVideoURL(for course: DownloadManifestCourse) -> URL {
        localURL(for: course, asset: .video)
    }

    /// Returns the expected local file URL for a course HTML quiz.
    func localHTMLURL(for course: DownloadManifestCourse) -> URL {
        localURL(for: course, asset: .html)
    }

    /// Builds the app's Downloads directory URL and appends the filename
    /// specified by the manifest for the selected asset type.
    private func localURL(
        for course: DownloadManifestCourse,
        asset: DownloadAsset
    ) -> URL {

        let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0]

        let downloadsDirectory = supportDirectory
            .appendingPathComponent(
                "JuniorAnimatedAtlas",
                isDirectory: true
            )
            .appendingPathComponent(
                "Downloads",
                isDirectory: true
            )

        let fileName: String

        switch asset {
        case .video:
            fileName = course.localVideoFileName
        case .html:
            fileName = course.localQuizFileName
        }

        return downloadsDirectory.appendingPathComponent(fileName)
    }

    // MARK: - Manifest Updates

    // MARK: - Manifest Lookup and Updates

    /// Finds the latest manifest entry for a course by its course/product ID.
    private func currentCourse(
        _ course: DownloadManifestCourse
    ) -> DownloadManifestCourse? {
        downloadManifest?.courses.first {
            $0.courseID == course.courseID
        }
    }

    /// Applies an update to one course, saves the manifest, and publishes
    /// the new value so observing views refresh.
    private func updateCourse(
        _ courseID: String,
        update: (inout DownloadManifestCourse) -> Void
    ) throws {

        guard var manifest = downloadManifest,
              let index = manifest.courses.firstIndex(
                where: { $0.courseID == courseID }
              ) else {
            throw DownloadManifestError.courseNotFound
        }

        update(&manifest.courses[index])

        try manifestStore.save(manifest)
        downloadManifest = manifest
    }

    // MARK: - Download Tracking Key

    /// Creates the unique tracking key used to distinguish a course's video and HTML.
    private func itemKey(
        _ courseID: String,
        _ asset: DownloadAsset
    ) -> String {
        "\(courseID)|\(asset == .video ? "video" : "html")"
    }
}

/// Error raised when a requested course cannot be found in the manifest.
private enum DownloadManifestError: LocalizedError {
    case courseNotFound

    var errorDescription: String? {
        "Course not found in DownloadManifest.json."
    }
}
