// swift-tools-version:5.9
import PackageDescription

let package = Package(
  name: "Mavsdk",
  platforms: [
    .iOS(.v14),
    .macOS("15.0")
  ],
  products: [
    .library(name: "Mavsdk",
             targets: [
              "Mavsdk",
             ]
    ),
    .library(name: "MavsdkServer",
             targets: [
              "MavsdkServer"
             ]
    ),
    .library(name: "mavsdk_server",
             targets: [
              "mavsdk_server"
             ]
    )
  ],
  dependencies: [
    .package(url: "https://github.com/grpc/grpc-swift", from: "1.0.0"),
    .package(url: "https://github.com/ReactiveX/RxSwift.git", from: "6.5.0")
  ],
  targets: [
    .target(name: "Mavsdk",
            dependencies: [
                .target(name: "MavsdkServer"),
                .product(name: "GRPC", package: "grpc-swift"),
                .product(name: "RxSwift", package: "RxSwift"),
                .product(name: "RxBlocking", package: "RxSwift")
            ],
            exclude: [
              "proto",
              "templates",
              "tools"
            ]
    ),
    .target(name: "MavsdkServer",
            dependencies: [
                "mavsdk_server"
            ]
    ),
    .binaryTarget(
      name: "mavsdk_server",
      url: "https://github.com/mavlink/MAVSDK/releases/download/v4.4.0/mavsdk_server.xcframework.zip",
      checksum: "4a4b146c5839cd57cfdb387611548deaea87ada522c3b4974413f552f0a6a20d"
    ),
    .target(name: "V4TelemetryProbe", dependencies: [
      .product(name: "GRPC", package: "grpc-swift"),
      .product(name: "RxSwift", package: "RxSwift")
    ], exclude: ["telemetry_readonly.proto"]),
    .testTarget(name: "V4TelemetryProbeTests", dependencies: [
      "V4TelemetryProbe",
      .product(name: "RxBlocking", package: "RxSwift")
    ]),
    .testTarget(name: "MavsdkTests",
                dependencies: [
                  "Mavsdk",
                  "MavsdkServer",
                  .product(name: "RxTest", package: "RxSwift"),
                  .product(name: "RxBlocking", package: "RxSwift")
                ]
    )
  ]
)
