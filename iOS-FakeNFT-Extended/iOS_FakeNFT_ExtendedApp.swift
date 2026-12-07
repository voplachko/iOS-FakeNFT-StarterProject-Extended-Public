import SwiftUI

@main
@MainActor
struct iOS_FakeNFT_ExtendedApp: App {
    @State private var servicesAssembly: ServicesAssembly
    @State private var userStore: UserStore
    @State private var networkMonitor = NetworkMonitor()
    @State private var isSplashVisible = !Self.skipsSplash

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

                NetworkStatusBanner()

                if isSplashVisible {
                    SplashView(isReady: isInitialLoadFinished) {
                        isSplashVisible = false
                    }
                    .zIndex(1)
                }
            }
            .environment(servicesAssembly)
            .environment(userStore)
            .environment(networkMonitor)
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            .task { await networkMonitor.run() }
            .onChange(of: networkMonitor.reconnectCount) {
                guard userStore.loadState == .failed else { return }
                Task { await userStore.load() }
            }
        }
    }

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
