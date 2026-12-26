import SwiftUI

/// Stand-ins for SwiftUI API that is newer than macOS 13.
@MainActor
private struct OnChangeOldNew<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void
    @State private var previous: V?

    func body(content: Content) -> some View {
        content
            .onAppear {
                if previous == nil, initial { action(value, value) }
                previous = value
            }
            .onChange(of: value) { newValue in
                let old = previous ?? newValue
                previous = newValue
                action(old, newValue)
            }
    }
}

extension View {
    func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping () -> Void) -> some View {
        modifier(OnChangeOldNew(value: value, initial: initial) { _, _ in action() })
    }

    func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping (V, V) -> Void) -> some View {
        modifier(OnChangeOldNew(value: value, initial: initial, action: action))
    }
}

extension Animation {
    static var smooth: Animation { .smooth() }
    static var snappy: Animation { .snappy() }
    static var bouncy: Animation { .bouncy() }
    static func smooth(duration: Double = 0.5, extraBounce: Double = 0) -> Animation {
        .spring(response: duration, dampingFraction: 1 - extraBounce)
    }
    static func snappy(duration: Double = 0.5, extraBounce: Double = 0) -> Animation {
        .spring(response: duration, dampingFraction: 0.85 - extraBounce)
    }
    static func bouncy(duration: Double = 0.5, extraBounce: Double = 0) -> Animation {
        .spring(response: duration, dampingFraction: 0.7 - extraBounce)
    }
}

private struct GeometryValueKey<T: Equatable>: PreferenceKey {
    static var defaultValue: T? { nil }
    static func reduce(value: inout T?, nextValue: () -> T?) { value = nextValue() ?? value }
}

extension View {
    func onGeometryChange<T: Equatable>(for type: T.Type, of transform: @escaping (GeometryProxy) -> T,
                                        action: @escaping (T) -> Void) -> some View {
        background(GeometryReader { proxy in
            Color.clear.preference(key: GeometryValueKey<T>.self, value: transform(proxy))
        })
        .onPreferenceChange(GeometryValueKey<T>.self) { if let value = $0 { action(value) } }
    }
}

extension MainActor {
    static func assumeIsolated<T>(_ body: @MainActor () throws -> T) rethrows -> T {
        precondition(Thread.isMainThread, "assumeIsolated called off the main thread")
        return try withoutActuallyEscaping(body) { fn in
            try unsafeBitCast(fn, to: (() throws -> T).self)()
        }
    }
}

import Combine

private final class SubscriptionBox { var cancellable: AnyCancellable? }

/// One-shot change notification, replacing `withObservationTracking`. Like it, fires as the value is about to change.
func observeOnce(_ publishers: [AnyPublisher<Void, Never>], onChange: @escaping () -> Void) {
    let box = SubscriptionBox()
    box.cancellable = Publishers.MergeMany(publishers).first().sink { _ in
        onChange()
        box.cancellable = nil
    }
}

extension Publisher where Failure == Never {
    /// Later changes only: `@Published` replays its current value on subscribe.
    var changes: AnyPublisher<Void, Never> { dropFirst().map { _ in () }.eraseToAnyPublisher() }
}

/// macOS 13 stand-in: circular corners rather than Apple's continuous curve.
struct UnevenRoundedRectangle: Shape {
    var topLeadingRadius: CGFloat = 0
    var bottomLeadingRadius: CGFloat = 0
    var bottomTrailingRadius: CGFloat = 0
    var topTrailingRadius: CGFloat = 0
    var style: RoundedCornerStyle = .circular

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + topLeadingRadius, y: r.minY))
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: topTrailingRadius)
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: bottomTrailingRadius)
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.minY), radius: bottomLeadingRadius)
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY), radius: topLeadingRadius)
        p.closeSubpath()
        return p
    }
}

extension Color {
    func mix(with other: Color, by fraction: Double) -> Color {
        let base = NSColor(self).usingColorSpace(.sRGB) ?? .black
        let target = NSColor(other).usingColorSpace(.sRGB) ?? .black
        return Color(nsColor: base.blended(withFraction: CGFloat(min(max(fraction, 0), 1)), of: target) ?? base)
    }
}
