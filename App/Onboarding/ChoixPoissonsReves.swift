import Core
import SwiftUI

/// La grille des poissons de rêve : deux colonnes de cartes, un toucher coche ou décoche. Aucun nombre n'est exigé.
struct ChoixPoissonsReves: View {
    let especes: [EspecePechable]
    @Binding var cochees: Set<String>

    private let colonnes = [GridItem(.flexible(), spacing: Espace.m), GridItem(.flexible(), spacing: Espace.m)]

    var body: some View {
        LazyVGrid(columns: colonnes, spacing: Espace.m) {
            ForEach(especes, id: \.espece.id) { espece in
                CartePoissonReve(espece: espece, coche: cochees.contains(espece.espece.id)) {
                    if cochees.contains(espece.espece.id) { cochees.remove(espece.espece.id) } else { cochees.insert(espece.espece.id) }
                }
            }
        }
    }
}

private struct CartePoissonReve: View {
    let espece: EspecePechable
    let coche: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Espace.s) {
                Image(espece.image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 64)
                    .accessibilityHidden(true)
                Text(espece.nom)
                    .font(Police.detail)
                    .foregroundStyle(Palette.encre)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .padding(Espace.m)
            .background(coche ? Palette.marineDoux : Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(coche ? Palette.marine : Palette.filet, lineWidth: coche ? 3 : 1))
            .overlay(alignment: .topTrailing) {
                if coche {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.marine, Palette.surface)
                        .padding(Espace.s)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .scaleEffect(coche ? 1.03 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.4), value: coche)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: coche)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(espece.nom)
        .accessibilityAddTraits(coche ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("onboarding.reve.\(espece.espece.id)")
    }
}
