import SwiftUI
import UIKit

enum Brand {
    // Darker orange from the contrast check in lesson 13.
    static let accent = Color(uiColor: UIColor { style in
        style.userInterfaceStyle == .dark
            ? UIColor(red: 1, green: 0.72, blue: 0.35, alpha: 1)
            : UIColor(red: 169/255, green: 87/255, blue: 0, alpha: 1)
    })
    static let action = Color(red: 169/255, green: 87/255, blue: 0)
    static let paper = Color(uiColor: UIColor { style in
        style.userInterfaceStyle == .dark
            ? UIColor(red: 0.18, green: 0.145, blue: 0.12, alpha: 1)
            : UIColor(red: 1, green: 247/255, blue: 232/255, alpha: 1)
    })
    static let late = Color(uiColor: UIColor { style in
        style.userInterfaceStyle == .dark
            ? UIColor(red: 1, green: 0.57, blue: 0.51, alpha: 1)
            : UIColor(red: 0.66, green: 0.19, blue: 0.15, alpha: 1)
    })
    static let finished = Color(uiColor: UIColor { style in
        style.userInterfaceStyle == .dark ? .systemMint : UIColor(red: 0.04, green: 0.39, blue: 0.28, alpha: 1)
    })
}

struct PrimaryAction: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 8)
            .background(Brand.action, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.78 : 1)
    }
}

struct TaskValueRow: View {
    let icon: String
    let title: String
    let value: String
    var editable = false

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Brand.accent)
                .frame(width: 40, height: 40)
                .background(Brand.paper, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.body.weight(.semibold))
                Text(value).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 2)
            if editable {
                Image(systemName: "chevron.right")
                    .font(.caption.bold()).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 52)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value))
    }
}

