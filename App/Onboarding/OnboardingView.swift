import Core
import SwiftUI

/// Le premier lancement, mené par Papy, en deux étapes, une seule chose à faire par page :
/// la zone (position ou carte), puis les poissons dont on rêve. La langue suit le téléphone (réglable dans Réglages) ;
/// le compte se crée plus tard, après le premier poisson scanné. « Passer » reste visible partout.
struct OnboardingView: View {
    enum Etape: Int, CaseIterable { case zone, reves }
    enum ChoixZone { case position, carte }

    @Environment(RegionCourante.self) private var region

    /// Les espèces proposées (courantes de la zone) ; 12 au plus sont montrées.
    let especes: [EspecePechable]
    let enregistrerEnvies: ([EspecePechable]) -> Void
    /// Appelé tout de suite au toucher de « Utiliser ma position » : c'est lui qui fait apparaître la fenêtre système.
    let utiliserMaPosition: () -> Void
    /// Appelé seulement à la fin de l'étape des poissons.
    let choisirSurLaCarte: () -> Void
    /// « Passer » sur l'étape de la zone : on entre dans l'app sans position (la carte la redemandera une fois).
    let passerLaZone: () -> Void

    @State private var etape: Etape = .zone
    @State private var choixZone: ChoixZone?
    @State private var cochees: Set<String> = []

    init(especes: [EspecePechable], enregistrerEnvies: @escaping ([EspecePechable]) -> Void,
         utiliserMaPosition: @escaping () -> Void, choisirSurLaCarte: @escaping () -> Void,
         passerLaZone: @escaping () -> Void) {
        self.especes = especes
        self.enregistrerEnvies = enregistrerEnvies
        self.utiliserMaPosition = utiliserMaPosition
        self.choisirSurLaCarte = choisirSurLaCarte
        self.passerLaZone = passerLaZone
    }

    private var langue: LangueApp { region.langue }
    private var textes: TextesOnboarding { TextesOnboarding(langue: langue) }
    private var proposees: [EspecePechable] { Array(especes.prefix(12)) }

    var body: some View {
        VStack(spacing: 0) {
            barre
            ScrollView {
                scene
                    .padding(.horizontal, Espace.bord)
                    .padding(.top, Espace.m)
                    .padding(.bottom, Espace.l)
            }
            .scrollIndicators(.hidden)
            choix
        }
        .background(
            LinearGradient(colors: [Palette.marineDoux, Palette.fond], startPoint: .top, endPoint: .center).ignoresSafeArea()
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("onboarding")
        .environment(\.locale, langue.locale)
    }

    // MARK: Scène

    @ViewBuilder private var scene: some View {
        switch etape {
        case .zone: sceneZone
        case .reves: sceneReves
        }
    }

    private var sceneZone: some View {
        VStack(alignment: .leading, spacing: Espace.m) {
            BulleDialogue(texte: textes.replique3, queueDepuisLaDroite: 70)
            HStack(alignment: .center, spacing: Espace.m) {
                symbolePosition
                Spacer(minLength: 0)
                PapyPersonnage(pose: .montre, hauteur: 260)
            }
            Text(textes.aideZone).font(Police.detail).foregroundStyle(Palette.encreDouce)
        }
    }

    /// Un grand pictogramme de position : de quoi on parle, sans lire.
    private var symbolePosition: some View {
        ZStack {
            Circle().fill(Palette.marineDoux)
            Circle().stroke(Palette.marine.opacity(0.25), lineWidth: 2)
            Image(systemName: "location.fill")
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.marine)
        }
        .frame(width: 150, height: 150)
        .accessibilityHidden(true)
    }

    private var sceneReves: some View {
        VStack(alignment: .leading, spacing: Espace.m) {
            HStack(alignment: .bottom, spacing: Espace.s) {
                BulleDialogue(texte: textes.replique4, queueDepuisLaDroite: 40)
                PapyPersonnage(pose: .pouce, hauteur: 130)
            }
            Text(textes.titreReves).font(Police.titre).foregroundStyle(Palette.encre)
            ChoixPoissonsReves(especes: proposees, cochees: $cochees)
        }
    }

    // MARK: Barre : progression et « Passer »

    private var barre: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(Etape.allCases, id: \.rawValue) { e in
                    Capsule()
                        .fill(e.rawValue <= etape.rawValue ? Palette.marine : Palette.filet)
                        .frame(width: e == etape ? 22 : 8, height: 8)
                }
            }
            .accessibilityHidden(true)
            Spacer()
            Button(textes.passer) { passer() }
                .font(Police.corps)
                .foregroundStyle(Palette.marine)
                .frame(minWidth: Gabarit.zoneTactile, minHeight: Gabarit.zoneTactile)
                .accessibilityIdentifier("onboarding.passer")
        }
        .padding(.horizontal, Espace.bord)
        .padding(.top, Espace.s)
    }

    // MARK: Les choix, fixés en bas

    @ViewBuilder private var choix: some View {
        VStack(spacing: Espace.s) {
            switch etape {
            case .zone:
                reponse(textes.maPosition, principal: true, id: "onboarding.position", icone: "location.fill") {
                    choixZone = .position
                    utiliserMaPosition()
                    etape = .reves
                }
                reponse(textes.surLaCarte, principal: false, id: "onboarding.carte", icone: "map") {
                    choixZone = .carte
                    etape = .reves
                }
            case .reves:
                reponse(textes.cestParti, principal: true, id: "onboarding.cestparti") { terminer() }
            }
        }
        .padding(.horizontal, Espace.bord)
        .padding(.bottom, Espace.l)
        .padding(.top, Espace.s)
    }

    /// Un choix : bouton arrondi, plein pour la réponse conseillée, cerné pour les autres.
    private func reponse(_ titre: String, principal: Bool, id: String, icone: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Espace.s) {
                if let icone { Image(systemName: icone) }
                Text(titre)
            }
            .font(Police.sousTitre)
            .foregroundStyle(principal ? Palette.surMarine : Palette.marine)
            .frame(maxWidth: .infinity, minHeight: Gabarit.bouton)
            .background(principal ? Palette.marine : Palette.surface, in: Capsule())
            .overlay(Capsule().stroke(principal ? Color.clear : Palette.marine.opacity(0.35), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: Actions

    private func passer() {
        switch etape {
        case .zone: passerLaZone()
        case .reves: terminer()
        }
    }

    private func terminer() {
        enregistrerEnvies(proposees.filter { cochees.contains($0.espece.id) })
        switch choixZone {
        case .position: break   // la fenêtre système a déjà été demandée à l'étape 1
        case .carte: choisirSurLaCarte()
        case nil: passerLaZone()
        }
    }
}
