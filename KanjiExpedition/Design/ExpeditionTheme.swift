import SwiftUI

enum ExpeditionTheme {
    static let paper = Color(red: 0.965, green: 0.949, blue: 0.902)
    static let raisedPaper = Color(red: 0.985, green: 0.976, blue: 0.945)
    static let insetPaper = Color(red: 0.925, green: 0.906, blue: 0.852)
    static let ink = Color(red: 0.075, green: 0.12, blue: 0.16)
    static let inkSecondary = Color(red: 0.25, green: 0.29, blue: 0.31)
    static let inkTertiary = Color(red: 0.42, green: 0.44, blue: 0.43)
    static let inkMuted = Color(red: 0.58, green: 0.57, blue: 0.53)
    static let indigo = Color(red: 0.075, green: 0.22, blue: 0.32)
    static let indigoSoft = Color(red: 0.73, green: 0.80, blue: 0.80)
    static let vermilion = Color(red: 0.73, green: 0.19, blue: 0.12)
    static let matcha = Color(red: 0.33, green: 0.45, blue: 0.24)
    static let brass = Color(red: 0.65, green: 0.48, blue: 0.19)
    static let border = ink.opacity(0.13)
    static let softBorder = ink.opacity(0.07)
}

struct PaperBackground: View {
    var body: some View {
        ExpeditionTheme.paper
            .overlay {
                Canvas { context, size in
                    for index in 0..<110 {
                        let x = (Double(index * 47 % 109) / 109.0) * size.width
                        let y = (Double(index * 71 % 113) / 113.0) * size.height
                        let length = CGFloat(5 + index % 9)
                        var path = Path()
                        path.move(to: CGPoint(x: x, y: y))
                        path.addLine(to: CGPoint(x: x + length, y: y + 0.5))
                        context.stroke(path, with: .color(ExpeditionTheme.ink.opacity(0.025)), lineWidth: 0.5)
                    }
                }
                .allowsHitTesting(false)
            }
            .ignoresSafeArea()
    }
}

private struct InkCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .background(ExpeditionTheme.raisedPaper)
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(ExpeditionTheme.border, lineWidth: 1)
            }
            .clipShape(.rect(cornerRadius: 20))
    }
}

extension View {
    func inkCard() -> some View {
        modifier(InkCardModifier())
    }
}

struct VermilionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(ExpeditionTheme.vermilion)
            .clipShape(.rect(cornerRadius: 14))
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.smooth(duration: 0.18), value: configuration.isPressed)
    }
}

