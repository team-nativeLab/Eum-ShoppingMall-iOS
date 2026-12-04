import ProjectDescription

let project = Project(
    name: "EumShoppingMall",
    organizationName: "team-nativeLab",
    settings: .settings(base: ["SWIFT_VERSION": "5.9"]),
    targets: [
        .target(
            name: "EumShoppingMall",
            destinations: .iOS,
            product: .app,
            bundleId: "com.teamnativelab.eumshoppingmall",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(with: [
                "UILaunchScreen": [:],
                "UIAppFonts": ["NotoSansKR-Variable.ttf"],
                "EUM_API_BASE_URL": "$(EUM_API_BASE_URL)",
                "TOSS_CLIENT_KEY": "$(TOSS_CLIENT_KEY)",
                "CFBundleDisplayName": "안전맛집",
                "CFBundleName": "안전맛집",
                "UIApplicationSceneManifest": [
                    "UIApplicationSupportsMultipleScenes": false,
                    "UISceneConfigurations": [
                        "UIWindowSceneSessionRoleApplication": [[
                            "UISceneConfigurationName": "Default Configuration",
                            "UISceneDelegateClassName": "$(PRODUCT_MODULE_NAME).SceneDelegate"
                        ]]
                    ]
                ]
            ]),
            resources: ["Projects/App/Resources/**"],
            buildableFolders: ["Projects/App/Sources"],
            settings: .settings(base: [
                "CODE_SIGNING_ALLOWED": "NO",
                "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                "EUM_API_BASE_URL": "https://eum.https.gsmsv.site",
                // Toss Payments client key (test_ck_… / live_ck_…). It must pair with the server's secret key.
                "TOSS_CLIENT_KEY": ""
            ])
        ),
        .target(
            name: "EumShoppingMallTests",
            destinations: .iOS,
            product: .unitTests,
            bundleId: "com.teamnativelab.eumshoppingmall.tests",
            deploymentTargets: .iOS("17.0"),
            buildableFolders: ["Projects/App/Tests"],
            dependencies: [.target(name: "EumShoppingMall")]
        ),
        .target(
            name: "EumShoppingMallUITests",
            destinations: .iOS,
            product: .uiTests,
            bundleId: "com.teamnativelab.eumshoppingmall.uitests",
            deploymentTargets: .iOS("17.0"),
            buildableFolders: ["Projects/App/UITests"],
            dependencies: [.target(name: "EumShoppingMall")]
        )
    ]
)
