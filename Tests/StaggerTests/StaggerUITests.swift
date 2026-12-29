import Stagger
import SwiftUI

// Compile client examples against the public API, including default arguments and custom transitions.
struct TestColor: Identifiable {
    let id = UUID()
    let color: Color
}

struct SampleContentView: View {
    @State private var isVisible = false

    let items = (0..<5).map { _ in
        TestColor(color: Color(
            red: Double.random(in: 0...1),
            green: Double.random(in: 0...1),
            blue: Double.random(in: 0...1)
        ))
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Stagger Animation")
                .font(.title)
                .stagger(
                    transition: .move(edge: .top).combined(with: .opacity),
                    priority: 10
                )

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 20) {
                ForEach(items) { item in
                    RoundedRectangle(cornerRadius: 12)
                        .fill(item.color)
                        .frame(height: 100)
                        .stagger()
                }
            }

            Button("Toggle") {
                isVisible.toggle()
            }
            .padding()
        }
        .padding()
        .staggerContainer()
    }
}

private struct ConfiguredStacks: View {
    var body: some View {
        stack(.default)
        stack(.priorityOnly)
        stack(.priorityThenPosition(.rightToLeft))
        stack(.positionOnly(.bottomToTop))
    }

    private func stack(_ strategy: StaggerConfiguration.CalculationStrategy) -> some View {
        VStack {
            Text("First").stagger(priority: 10)
            Text("Second").stagger(transition: .move(edge: .leading))
        }
        .staggerContainer(configuration: .init(baseDelay: 0.2, animationCurve: .easeIn, calculationStrategy: strategy))
    }
}
