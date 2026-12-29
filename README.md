<h1 align="center">Stagger</h1>

<p align="center">
  <strong>Staggered animations for SwiftUI.</strong><br>
  Set the delay between views and choose which ones appear first.
</p>

<p align="center">
  <a href="https://swiftpackageindex.com/ivan-magda/swiftui-stagger-animation"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fivan-magda%2Fswiftui-stagger-animation%2Fbadge%3Ftype%3Dswift-versions" alt="Swift versions"></a>
  <a href="https://swiftpackageindex.com/ivan-magda/swiftui-stagger-animation"><img src="https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fivan-magda%2Fswiftui-stagger-animation%2Fbadge%3Ftype%3Dplatforms" alt="Platforms"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-black.svg" alt="MIT"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset=".github/demos/hero-dark.png">
    <source media="(prefers-reduced-motion: reduce)" srcset=".github/demos/hero-light.png">
    <source media="(prefers-color-scheme: dark)" type="image/avif" srcset=".github/demos/hero-dark.avif">
    <source type="image/avif" srcset=".github/demos/hero-light.avif">
    <img src=".github/demos/hero-light.png" width="480" alt="Icons appear diagonally from the top left of a SwiftUI grid to the bottom right.">
  </picture>
</p>

## Installation

Requires Swift 6.0+ and iOS 17+, macOS 14+, or tvOS 17+.

In Xcode, choose **File → Add Package Dependencies**, paste the URL below, and add **Stagger** to your target.

```text
https://github.com/ivan-magda/swiftui-stagger-animation.git
```

<details>
<summary>Using Package.swift</summary>

Use the repository name for the package and `Stagger` for the library product.

```swift
dependencies: [
    .package(url: "https://github.com/ivan-magda/swiftui-stagger-animation.git", from: "1.1.0")
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "Stagger", package: "swiftui-stagger-animation")
        ]
    )
]
```

</details>

## Usage

Add `.stagger()` to each view you want to animate and `.staggerContainer()` to their common parent.

```swift
import SwiftUI
import Stagger

struct Favorites: View {
    var body: some View {
        HStack {
            Image(systemName: "heart.fill").stagger()
            Image(systemName: "flame.fill").stagger()
            Image(systemName: "sun.max.fill").stagger()
        }
        .staggerContainer()
    }
}
```

The heart starts fading in right away. The flame follows 0.1 seconds later, then the sun at 0.2 seconds. With Reduce Motion enabled, all three appear at once.

### Animate a grid

To get the diagonal sweep above, combine scale and opacity on each icon. Set the timing and direction on the grid.

```swift
import SwiftUI
import Stagger

struct IconGrid: View {
    let symbols: [String]
    private let columns = Array(repeating: GridItem(.fixed(42), spacing: 10), count: 7)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(symbols, id: \.self) { symbol in
                Image(systemName: symbol)
                    .frame(width: 42, height: 42)
                    .stagger(transition: .scale(0.42).combined(with: .opacity))
            }
        }
        .staggerContainer(configuration: .init(
            baseDelay: 0.055,
            animationCurve: .spring(response: 0.44, dampingFraction: 0.71),
            calculationStrategy: .diagonal()
        ))
    }
}
```

`baseDelay` sets the interval between starts, in seconds. Each view can use its own SwiftUI `Transition`. For the animation curve, choose `.default`, `.easeIn`, `.easeOut`, `.easeInOut`, `.spring(response:dampingFraction:)`, or `.custom(Animation)`.

### Choose the order

By default, views with higher priority appear first. Ties go from left to right. Use `.stagger(priority: 1)` to put a view ahead of siblings with the default priority of zero.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset=".github/demos/order-dark.png">
    <source media="(prefers-reduced-motion: reduce)" srcset=".github/demos/order-light.png">
    <source media="(prefers-color-scheme: dark)" type="image/avif" srcset=".github/demos/order-dark.avif">
    <source type="image/avif" srcset=".github/demos/order-light.avif">
    <img src=".github/demos/order-light.png" width="744" alt="Three grids fill at the same speed, row by row, diagonally, and outward from the center.">
  </picture>
</p>

| Calculation strategy | Order |
| --- | --- |
| `.priorityThenPosition(.leftToRight)` | Higher priority first, then position (default) |
| `.priorityOnly` | Higher priority first |
| `.positionOnly(.topToBottom)` | Position along one axis |
| `.readingPattern()` | Left to right within each row, starting at the top |
| `.diagonal()` | Top left to bottom right |
| `.radial(from: point)` | Nearest to a point in global coordinates first |
| `.bySize()` | Largest area first |
| `.custom` | Your own comparison function |

For position-based ordering, choose `.leftToRight`, `.rightToLeft`, `.topToBottom`, or `.bottomToTop`.

`.readingPattern`, `.diagonal`, `.radial`, and `.bySize` check priority first. Pass `respectPriority: false` to ignore it.

### Custom order

Use `.custom` to compare two `StaggerViewMetadata` values. This example starts with the views farthest from a tap and works inward. Use global coordinates for the tap location.

```swift
import SwiftUI
import Stagger

func ripple(toward point: CGPoint) -> StaggerConfiguration {
    .init(calculationStrategy: .custom { lhs, rhs in
        lhs.distance(to: point) > rhs.distance(to: point)
    })
}
```

## Documentation

Each child reports its global frame and priority through a SwiftUI preference. The container sorts new views and sends their delays back through the environment. When you insert a view, the others don’t replay their transitions.

See the [API reference](https://swiftpackageindex.com/ivan-magda/swiftui-stagger-animation/main/documentation/stagger) for configuration options and [Preview.swift](Sources/Stagger/Preview.swift) for an example that adds items to a grid.

## Credits

Based on the Swift Talk episode [Staggered Animations Revisited](https://talk.objc.io/episodes/S01E443-staggered-animations-revisited) by objc.io.

## Contributing

For larger changes, open an issue first. Run `swift build`, `swift test`, and `swiftlint --strict` before submitting a pull request.

## License

[MIT](LICENSE)
