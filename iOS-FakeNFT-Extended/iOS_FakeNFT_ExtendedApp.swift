import SwiftUI

@main
@MainActor
struct iOS_FakeNFT_ExtendedApp: App {
    @State private var servicesAssembly: ServicesAssembly
    @State private var userStore: UserStore
    @State private var networkMonitor = NetworkMonitor()
    @State private var cartFlight = CartFlightCoordinator()
    @State private var reviewPrompter = ReviewPrompter(isEnabled: !Self.isUITesting)
    @State private var isSplashVisible = !Self.skipsSplash
    @State private var isOnboardingVisible = Self.needsOnboarding
    @State private var isOnboardingExiting = false

    init() {
        ImageLoading.configureCache()
        let assembly = Self.makeServicesAssembly()
        _servicesAssembly = State(initialValue: assembly)
        _userStore = State(initialValue: UserStore(
            profileService: assembly.profileService,
            orderService: assembly.orderService
        ))
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .task {
                        await userStore.load()
                    }

                CartFlightLayer()

                NetworkStatusBanner()

                if isOnboardingVisible {
                    OnboardingView(
                        isStarted: !isSplashVisible,
                        onExitStarted: { isOnboardingExiting = true },
                        onFinished: { isOnboardingVisible = false }
                    )
                    .zIndex(1)
                }

                if isSplashVisible {
                    SplashView(isReady: isInitialLoadFinished) {
                        isSplashVisible = false
                    }
                    .zIndex(2)
                }
            }
            .preferredColorScheme(isOnboardingDark ? .dark : nil)
            .environment(servicesAssembly)
            .environment(userStore)
            .environment(networkMonitor)
            .environment(cartFlight)
            .environment(reviewPrompter)
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            .task { await networkMonitor.run() }
            .onChange(of: networkMonitor.reconnectCount) {
                guard userStore.loadState == .failed else { return }
                Task { await userStore.load() }
            }
        }
    }

    // MARK: - Onboarding

    private var isOnboardingDark: Bool {
        isOnboardingVisible && !isOnboardingExiting && !isSplashVisible
    }

    // MARK: - Setup

    private static func makeServicesAssembly() -> ServicesAssembly {
        #if DEBUG
        if LaunchArguments.isUITesting {
            return .uiTesting()
        }
        #endif
        return ServicesAssembly(
            networkClient: DefaultNetworkClient(),
            nftStorage: NftStorageImpl()
        )
    }

    private static var needsOnboarding: Bool {
        #if DEBUG
        if LaunchArguments.showsOnboarding {
            return true
        }
        if LaunchArguments.isUITesting {
            return false
        }
        #endif
        return !UserDefaults.standard.bool(forKey: OnboardingStorage.completedKey)
    }

    private static var isUITesting: Bool {
        #if DEBUG
        LaunchArguments.isUITesting
        #else
        false
        #endif
    }

    private static var skipsSplash: Bool {
        #if DEBUG
        LaunchArguments.isUITesting
        #else
        false
        #endif
    }

    private var isInitialLoadFinished: Bool {
        userStore.loadState == .loaded || userStore.loadState == .failed
    }
}
