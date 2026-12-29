// swift-tools-version:6.0
import PackageDescription

/// Which of LabGL's backends draws, and what it is built from.
enum Backend
{
  /// Whether the build is for Android, which a mac or a linux machine compiles for from afar. The manifest only sees
  /// the machine it runs on, so swift-usd's own switch says it.
  static let isAndroid = Context.environment["SWIFTUSD_ANDROID_SUPPORT_ENABLED"] == "1"

  #if os(macOS)
    static let isVulkan = isAndroid
  #else
    static let isVulkan = true
  #endif

  #if os(Windows)
    private static let isWindows = true
  #else
    private static let isWindows = false
  #endif

  static let sources: [String] = isVulkan ? vulkanSources : metalSources

  private static let metalSources: [String] = [
    "LabGL/src/core",
    "LabGL/src/backend/metal",
    "LabGL/src/capture/labgl_capture.cpp",
    "LabGL/src/capture/labgl_image_metal.mm",
    "LabGL/src/labgl_sysinfo.cpp",
  ]

  private static let vulkanSources: [String] = [
    "LabGL/src/core",
    "LabGL/src/backend/vulkan",
    "LabGL/src/capture/labgl_capture.cpp",
    "LabGL/src/capture/labgl_image_vulkan.cpp",
    "LabGL/src/labgl_sysinfo.cpp",
    "LabGL/vendor/VMA/vk_mem_alloc.cpp",
    // rgfw makes the windows, except on android, which it doesn't know
    isAndroid ? "Sources/LabGLAndroid" : "LabGL/support/rgfw_impl_vulkan.cpp",
  ]

  static let excluded: [String] = isVulkan
    ? [
      "LabGL/build",
    ]
    : [
      "LabGL/build",
      "LabGL/src/backend/metal/labgl_window_metal_rgfw.mm",
      // only the rgfw windows of the gl and vulkan backends ask it for pixel sizes
      "LabGL/src/core/labgl_window_pixels.cpp",
    ]

  static let dependencies: [Target.Dependency] = isVulkan ? [.target(name: "glslang")] : []

  static let settings: [CXXSetting] = isVulkan
    ? [
      .headerSearchPath("Sources/CXX17"),
      .headerSearchPath("LabGL/src/backend/vulkan"),
      .headerSearchPath("LabGL/vendor/VMA"),
      .headerSearchPath("LabGL/vendor/RGFW"),
      .headerSearchPath("Khronos/glslang"),
      .headerSearchPath("Khronos/vulkan/include"),
      .define("RGFW_CUSTOM_BACKEND", .when(platforms: [.android])),
      .define("NOMINMAX", .when(platforms: [.windows])),
    ]
    : [
      .headerSearchPath("LabGL/src/backend/metal"),
    ]

  static let linked: [LinkerSetting] = isVulkan
    ? [
      .linkedLibrary("m", .when(platforms: [.linux, .android])),
      .linkedLibrary("vulkan", .when(platforms: [.linux, .android])),
      .linkedLibrary("vulkan-1", .when(platforms: [.windows])),
      .linkedLibrary("X11", .when(platforms: [.linux])),
      .linkedLibrary("Xrandr", .when(platforms: [.linux])),
      .linkedLibrary("android", .when(platforms: [.android])),
      .linkedLibrary("gdi32", .when(platforms: [.windows])),
      .linkedLibrary("user32", .when(platforms: [.windows])),
      .linkedLibrary("shell32", .when(platforms: [.windows])),
    ]
    : [
      .linkedFramework("Metal"),
      .linkedFramework("QuartzCore"),
      .linkedFramework("Cocoa", .when(platforms: [.macOS])),
    ]

  /// The vulkan backend turns its glsl into spir-v as it runs, which takes khronos' compiler.
  static var targets: [Target]
  {
    guard isVulkan else { return [] }

    return [
      .target(
        name: "glslang",
        path: "Khronos/glslang",
        exclude: [
          "LICENSE.txt",
          isWindows ? "glslang/OSDependent/Unix" : "glslang/OSDependent/Windows",
        ],
        sources: [
          "SPIRV",
          "glslang",
        ],
        publicHeadersPath: "include",
        cxxSettings: [
          .headerSearchPath("."),
          .define("ENABLE_SPIRV"),
          .define("GLSLANG_OSINCLUDE_WIN32", .when(platforms: [.windows])),
          .define("GLSLANG_OSINCLUDE_UNIX", .when(platforms: [.linux, .android])),
        ]
      ),
    ]
  }

  /// c++20 reads a header with a module map as a module, and nothing builds those for c++ away from apple's platforms
  static var standard: CXXLanguageStandard
  {
    isVulkan ? .gnucxx17 : .gnucxx20
  }
}

let package = Package(
  name: "SwiftLabGL",
  platforms: [
    .macOS(.v15),
    .visionOS(.v1),
    .iOS(.v17),
    .tvOS(.v17)
  ],
  products: [
    .library(name: "LabGL", targets: ["LabGL"]),
    .library(name: "LabFX", targets: ["LabFX"]),
    .library(name: "LabFXShaders", targets: ["LabFXShaders"]),
    .library(name: "LabFXParser", targets: ["LabFXParser"]),
    .library(name: "LabText", targets: ["LabText"]),
    .executable(name: "LabGLExample", targets: ["LabGLExample"]),
  ],
  dependencies: [
    .package(url: "https://github.com/the-swift-collective/imgui.git", from: "1.92.1"),
    .package(url: "https://github.com/furbytm/Nanocolor.git", from: "1.0.0"),
  ],
  targets: [
    .executableTarget(
      name: "LabGLExample",
      dependencies: ["LabGL"],
      swiftSettings: [
        .interoperabilityMode(.Cxx)
      ]
    ),

    .target(
      name: "LabGL",
      dependencies: [
        .product(name: "ImGui", package: "imgui"),
        .product(name: "Nanocolor", package: "Nanocolor"),
      ] + Backend.dependencies,
      path: ".",
      exclude: Backend.excluded,
      sources: Backend.sources,
      resources: [
        .process("LabGL/fonts")
      ],
      publicHeadersPath: "include",
      cxxSettings: [
        .define("BUILDING_LABGL"),
        .headerSearchPath("LabGL/src/core"),
        .headerSearchPath("LabGL/src/capture"),
        .headerSearchPath("LabGL/src"),
        .headerSearchPath("LabGL/vendor"),
        .headerSearchPath("LabGL/support"),
        .headerSearchPath("LabGL/include"),
        .headerSearchPath("."),
      ] + Backend.settings,
      linkerSettings: Backend.linked
    ),

    .target(
      name: "LabFX",
      dependencies: [
        .target(name: "LabGL"),
        .target(name: "LabFXParser"),
        .target(name: "LabFXShaders"),
      ],
      path: ".",
      exclude: [
        "LabGL/build"
      ],
      sources: [
        "LabGL/src/labfx/labfx_runtime.cpp",
        "LabGL/support/labgl_paths.cpp",
      ],
      publicHeadersPath: "include/labfx",
      cxxSettings: [
        .headerSearchPath("LabGL/vendor"),
        .headerSearchPath("LabGL/support"),
        .headerSearchPath("LabGL/src/labfx"),
        .headerSearchPath("LabGL/include"),
        .headerSearchPath("."),
      ]
    ),

    .target(
      name: "LabFXShaders",
      dependencies: [
        .target(name: "LabFXParser"),
      ],
      path: "LabGL/src/labfx/shaders",
      sources: [
        "labfx_shaders_tonemap.cpp",
        "labfx_shaders_tony_mc_mapface.cpp",
        "labfx_shaders_post.cpp",
        "labfx_shaders_sky.cpp",
        "labfx_shaders_sky_data.cpp",
        "labfx_shaders_ibl.cpp",
      ],
      publicHeadersPath: ".",
      cxxSettings: [
        // the shader headers include "labfx/labfx_types.h"
        .headerSearchPath("../../../include"),
      ]
    ),
    
    .target(
      name: "LabFXParser",
      dependencies: [
        .target(name: "LabText"),
      ],
      path: "LabFXParser",
      cxxSettings: [
        // the parser source includes "labfx/labfx_parser.h"
        .headerSearchPath("../LabGL/include"),
        // and "labfx_diagnostics.h", which sits beside the sources upstream
        .headerSearchPath("../LabGL/src/labfx"),
      ]
    ),

    .target(
      name: "LabText",
      path: "LabText",
      cxxSettings: [
        .define("LABTEXT_ODR")
      ]
    ),
  ] + Backend.targets,
  cxxLanguageStandard: Backend.standard
)
