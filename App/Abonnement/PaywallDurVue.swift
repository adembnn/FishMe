import SwiftUI
import StoreKit
import Core

/// Le hard paywall : plein écran juste après l'onboarding, sans croix ni « plus tard ».
/// On n'entre dans l'app qu'en s'abonnant ou en restaurant un achat : `termine` n'est appelé que quand `etat.donneAcces` est vrai
/// (ou, en DEBUG seulement, quand StoreKit n'a aucun produit : aperçu sans achat).
@available(iOS 17.0, *)
struct PaywallDurVue: View {
    let achats: Achats
    let mesure: MesurePaywall
    let liens: LiensLegaux
    let surEtat: (EtatAchats) -> Void
    let termine: () -> Void

    @State private var modele = ModeleOffres(produits: OffresDures.produits)
    @State private var message: String?
    @State private var dejaMontre = false
    @State private var achatEnCours = false
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(\.locale) private var locale

    init(achats: Achats, mesure: MesurePaywall, liens: LiensLegaux,
         surEtat: @escaping (EtatAchats) -> Void, termine: @escaping () -> Void) {
        self.achats = achats
        self.mesure = mesure
        self.liens = liens
        self.surEtat = surEtat
        self.termine = termine
    }

    var body: some View {
        VStack(spacing: 0) {
            switch modele.etat {
            case .chargement:
                ChargementBouchon().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .indisponible:
                indisponible
            case .pret:
                ScrollView {
                    contenu
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                boutonContinuer
            }
            pied
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.fond.ignoresSafeArea())
        .accessibilityIdentifier("paywall-dur")
        .interactiveDismissDisabled()
        .task {
            if !dejaMontre {
                dejaMontre = true
                // Pas de déclencheur « premier lancement » dans l'enum (App/Mesure, hors de ce lot) : le plus proche est « autre spot », le paywall qui bloque.
                mesure.paywallMontre(declencheur: .autreSpot)
            }
            await modele.chargerDur(locale: locale)
        }
    }

    // MARK: Contenu

    private var contenu: some View {
        VStack(spacing: 0) {
            IconeFishMe(cote: 120)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: Palette.encre.opacity(0.18), radius: 16, y: 6)
                .padding(.top, 32)
                .accessibilityHidden(true)
            Text("FishMe Pro")
                .font(Police.grandTitre)
                .foregroundStyle(Palette.encre)
                .padding(.top, 16)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 14) {
                avantage("map.fill", "Les spots et leurs poissons")
                avantage("doc.text.fill", "La règle sourcée de chaque prise")
                avantage("book.fill", "Ton Pescedex qui se remplit")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.top, 24)
            VStack(spacing: 10) {
                carteOffre(id: OffresDures.annuel, titre: "Annuel", prix: modele.prixAnnuel,
                           detail: modele.prixAnnuelParMois.map { AnglaisE.f("soit %@ / mois", locale, $0) },
                           badge: true, identifiant: "paywall-dur.annuel")
                carteOffre(id: OffresDures.mensuel, titre: "Mensuel", prix: modele.prixMensuel,
                           detail: nil, badge: false, identifiant: "paywall-dur.mensuel")
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 16)
            if modele.enRepli {
                Text(AnglaisE.t("Aperçu : produits StoreKit absents", locale))
                    .font(Police.legende)
                    .foregroundStyle(Palette.encreDouce)
                    .padding(.bottom, 8)
            }
        }
    }

    private func avantage(_ icone: String, _ texte: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icone)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.marine)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Palette.marineDoux))
                .accessibilityHidden(true)
            Text(texte, tableName: AnglaisE.table)
                .font(Police.sousTitre)
                .foregroundStyle(Palette.encre)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func carteOffre(id: String, titre: LocalizedStringKey, prix: String?, detail: String?, badge: Bool, identifiant: String) -> some View {
        let coche = modele.choix == id
        return Button {
            modele.choix = id
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().strokeBorder(coche ? Palette.marine : Palette.filet, lineWidth: 2)
                    if coche { Circle().fill(Palette.marine).frame(width: 12, height: 12) }
                }
                .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(titre, tableName: AnglaisE.table)
                            .font(Police.taille(17, .heavy))
                            .foregroundStyle(Palette.encre)
                        if badge {
                            Text("Meilleur prix", tableName: AnglaisE.table)
                                .font(Police.taille(11, .heavy))
                                .foregroundStyle(Palette.surMarine)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Palette.marine))
                        }
                    }
                    if let detail {
                        Text(detail)
                            .font(Police.taille(13, .bold))
                            .foregroundStyle(Palette.encreDouce)
                    }
                }
                Spacer(minLength: 8)
                if let prix {
                    Text(prix)
                        .font(Police.taille(17, .heavy))
                        .foregroundStyle(Palette.encre)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(coche ? Palette.marine : Palette.filet, lineWidth: coche ? 2 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(coche ? .isSelected : [])
        .accessibilityIdentifier(identifiant)
    }

    private var boutonContinuer: some View {
        Button {
            Task { await continuer() }
        } label: {
            Group {
                if achatEnCours { ProgressView().tint(Palette.surMarine) } else { Text("Continuer", tableName: AnglaisE.table) }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.principal)
        .disabled(achatEnCours)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .accessibilityIdentifier("paywall-dur.continuer")
    }

    // MARK: Achat et restauration

    private func continuer() async {
        #if DEBUG
        // Aperçu sans produits StoreKit : on passe sans achat. Jamais compilé en Release.
        if modele.enRepli { termine(); return }
        #endif
        achatEnCours = true
        defer { achatEnCours = false }
        message = nil
        let etat = await achats.acheter(produit: modele.choix)
        surEtat(etat)
        if etat.donneAcces { termine() }
    }

    private func restaurer() async {
        let etat = await achats.restaurer()
        surEtat(etat)
        if etat.donneAcces {
            message = TextesPaywall.restaure
            termine()
        } else {
            message = TextesPaywall.rienARestaurer
        }
    }

    // MARK: Produit introuvable

    private var indisponible: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(AnglaisE.t(TextesPaywall.produitIntrouvable, locale))
                    .font(Police.sousTitre)
                    .foregroundStyle(Palette.encre)
                    .multilineTextAlignment(.center)
                Button { Task { await modele.chargerDur(locale: locale) } } label: { Text("Réessayer", tableName: AnglaisE.table) }
                    .buttonStyle(.principal)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: Pied

    private var pied: some View {
        VStack(spacing: 0) {
            if let message {
                Text(AnglaisE.t(message, locale)).font(Police.legende).foregroundStyle(Palette.encreDouce).multilineTextAlignment(.center)
                    .padding(.top, Espace.xs)
            }
            if modele.etat == .pret {
                Text(AnglaisE.t(TextesPaywall.renouvellementCourt, locale))
                    .font(Police.legende)
                    .foregroundStyle(Palette.encreDouce)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
            }
            Group {
                if tailleTexte >= .accessibility1 {
                    Menu { piedLiens } label: { Text("Plus", tableName: AnglaisE.table) }
                        .frame(minHeight: Gabarit.zoneTactile)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 4) { piedLiens }
                        VStack(spacing: 0) { piedLiens }
                    }
                }
            }
            .font(Police.taille(13, .heavy))
            .foregroundStyle(Palette.marine)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    @ViewBuilder private var piedLiens: some View {
        Button { Task { await restaurer() } } label: { Text("Restaurer les achats", tableName: AnglaisE.table) }
            .frame(minHeight: Gabarit.zoneTactile).padding(.horizontal, 6)
            .accessibilityIdentifier("paywall-dur.restaurer")
        Link(destination: liens.conditions) { Text("Conditions", tableName: AnglaisE.table) }
            .frame(minHeight: Gabarit.zoneTactile).padding(.horizontal, 6)
        Link(destination: liens.confidentialite) { Text("Confidentialité", tableName: AnglaisE.table) }
            .frame(minHeight: Gabarit.zoneTactile).padding(.horizontal, 6)
    }
}
