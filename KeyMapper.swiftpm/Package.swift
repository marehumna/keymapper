// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "KeyMapper",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "KeyMapper",
            targets: ["KeyMapper"],
            bundleIdentifier: "com.marehumna.keymapper",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .gamepad),
            accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [
                .pad
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeLeft,
                .landscapeRight,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            capabilities: []
        )
    ],
    targets: [
        .executableTarget(
            name: "KeyMapper",
            path: "Sources"
        )
    ]
)
