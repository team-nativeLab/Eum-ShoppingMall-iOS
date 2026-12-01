import UIKit

@MainActor
final class AppCoordinator {
    private let window: UIWindow
    private let homeRepository: HomeRepository

    init(window: UIWindow, homeRepository: HomeRepository? = nil) {
        self.window = window
        if let homeRepository {
            self.homeRepository = homeRepository
        } else if CatalogRepository.usesLocalSamples {
            self.homeRepository = MockHomeRepository()
        } else {
            self.homeRepository = LiveHomeRepository()
        }
    }

    func start() {
        window.rootViewController = SplashViewController()
        // Debug capture of Figma A-01 keeps the splash on screen.
        if DebugLaunchState.matches("A-01") { return }

        let homeViewModel = HomeViewModel(repository: homeRepository)
        Task { [weak self] in
            await homeViewModel.load()
            guard let self else { return }

            UIView.transition(with: self.window, duration: 0.25, options: .transitionCrossDissolve) {
                self.window.rootViewController = HomeViewController(viewModel: homeViewModel)
            }
        }
    }
}
