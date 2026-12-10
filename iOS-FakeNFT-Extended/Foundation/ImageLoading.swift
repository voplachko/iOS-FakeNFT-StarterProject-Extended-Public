import Kingfisher
import SwiftUI
import UIKit

enum ImageLoading {
    enum TargetSize {
        static let smallAvatar: CGFloat = 28
        static let avatar: CGFloat = 70
        static let currencyIcon: CGFloat = 36
        static let thumbnail: CGFloat = 44
        static let favorite: CGFloat = 80
        static let nftRow: CGFloat = 108
        static let nftGrid: CGFloat = 120
        static let nftGridLarge: CGFloat = 180
        static let cover: CGFloat = 430
        static let preview: CGFloat = 280

        static func nftGrid(for dynamicTypeSize: DynamicTypeSize) -> CGFloat {
            dynamicTypeSize.isAccessibilitySize ? nftGridLarge : nftGrid
        }
    }

    @MainActor
    static var displayScale: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first?.traitCollection.displayScale ?? Constants.fallbackScale
    }

    @MainActor
    static func options(maxPointSize: CGFloat) -> KingfisherOptionsInfo {
        [
            .processor(processor(maxPointSize: maxPointSize)),
            .scaleFactor(displayScale),
            .cacheOriginalImage
        ]
    }

    static func configureCache() {
        let cache = ImageCache.default
        cache.memoryStorage.config.totalCostLimit = Constants.memoryLimit
        cache.memoryStorage.config.expiration = .seconds(Constants.memoryExpiration)
        cache.diskStorage.config.sizeLimit = Constants.diskLimit
        cache.diskStorage.config.expiration = .days(Constants.diskExpirationDays)
    }

    fileprivate static func processor(maxPointSize: CGFloat) -> ImageProcessor {
        DownsamplingImageProcessor(size: CGSize(width: maxPointSize, height: maxPointSize))
    }
}

// MARK: - KFImage

extension KFImage {
    @MainActor
    func downsampled(to maxPointSize: CGFloat) -> KFImage {
        setProcessor(ImageLoading.processor(maxPointSize: maxPointSize))
            .scaleFactor(ImageLoading.displayScale)
            .cacheOriginalImage()
    }
}

// MARK: - Prefetching

extension View {
    func prefetchImages(
        _ urls: [URL],
        maxPointSize: CGFloat
    ) -> some View {
        modifier(PrefetchImagesModifier(urls: urls, maxPointSize: maxPointSize))
    }
}

private struct PrefetchImagesModifier: ViewModifier {
    let urls: [URL]
    let maxPointSize: CGFloat

    func body(content: Content) -> some View {
        content.task(id: urls) {
            guard !urls.isEmpty else { return }
            let prefetcher = ImagePrefetcher(
                urls: urls,
                options: ImageLoading.options(maxPointSize: maxPointSize)
            )
            prefetcher.maxConcurrentDownloads = Constants.maxConcurrentDownloads
            prefetcher.start()
            await withTaskCancellationHandler {
                while !Task.isCancelled {
                    try? await Task.sleep(for: Constants.keepAliveInterval)
                }
            } onCancel: {
                prefetcher.stop()
            }
        }
    }
}

private enum Constants {
    static let fallbackScale: CGFloat = 3
    static let memoryLimit = 100 * 1024 * 1024
    static let memoryExpiration: TimeInterval = 300
    static let diskLimit: UInt = 300 * 1024 * 1024
    static let diskExpirationDays = 7
    static let maxConcurrentDownloads = 4
    static let keepAliveInterval: Duration = .seconds(60)
}
