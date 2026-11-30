import SwiftUI

enum PersonPalette {
    static func color(_ index: Int) -> Color {
        let colors: [Color] = [Color(.person1), Color(.person2), Color(.person3),
                               Color(.person4), Color(.person5), Color(.person6)]
        return colors[abs(index) % colors.count]
    }
}

/// Circle in the person's hue with initials, 2 pt canvas ring.
struct PersonAvatar: View {
    let name: String
    let hue: Int
    var size: CGFloat = 36

    var body: some View {
        Text(name.prefix(1).uppercased())
            .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
            .foregroundStyle(Color(.personInk))
            .frame(width: size, height: size)
            .background(PersonPalette.color(hue), in: .circle)
            .overlay { Circle().strokeBorder(Color(.canvas), lineWidth: 2) }
            .accessibilityHidden(true)
    }
}

/// Overlapped avatars (30 % overlap) with a +N overflow.
struct AvatarStack: View {
    let members: [(name: String, hue: Int)]
    var size: CGFloat = 32
    var limit = 5

    var body: some View {
        HStack(spacing: -size * 0.3) {
            ForEach(Array(members.prefix(limit).enumerated()), id: \.offset) { _, member in
                PersonAvatar(name: member.name, hue: member.hue, size: size)
            }
            if members.count > limit {
                Text("+\(members.count - limit)")
                    .font(.caption.bold())
                    .frame(width: size, height: size)
                    .background(Color(.fill2), in: .circle)
            }
        }
        .accessibilityHidden(true)
    }
}
