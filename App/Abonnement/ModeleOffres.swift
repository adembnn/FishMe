import Foundation
import Observation
import StoreKit

/// Charge les produits montrés et prépare les deux phrases qui dépendent de StoreKit : le prix qui suit le prix de lancement,
/// et l'essai du mensuel (seulement si le compte y a droit). Rien n'est écrit en dur : tout est lu dans `Product`.
@MainActor @Observable
final class ModeleOffres {
    enum Etat: Equatable { case chargement, pret, indisponible }

    private(set) var etat: Etat = .chargement
    private(set) var phraseLancement: String?
    private(set) var phraseEssai: String?
    /// Prix affichés sur les lignes du paywall (P34 A), lus dans StoreKit : « 34,99 € » pour un compte français.
    private(set) var prixAnnuel: String?
    private(set) var prixMensuel: String?
    /// Hard paywall : l'annuel divisé par 12, formaté comme le prix StoreKit ; `nil` si le calcul n'est pas fait.
    private(set) var prixAnnuelParMois: String?
    /// Seulement en DEBUG : StoreKit ne rend aucun produit, les prix sont ceux de repli et « Continuer » n'achète rien.
    private(set) var enRepli = false
    /// L'offre cochée : l'annuel par défaut, comme sur la maquette.
    var choix: String

    @ObservationIgnored let produits: ProduitsMontres

    init(produits: ProduitsMontres) {
        self.produits = produits
        self.choix = produits.annuel
    }

    func charger(locale: Locale = Locale(identifier: "fr_FR")) async {
        etat = .chargement
        var demandes = produits.identifiants
        // Le produit à 49,99 n'est joint qu'en décembre : s'il manque, on n'affiche pas « Ensuite X ».
        demandes.append(IdentifiantsProduits.annuelApres)
        let trouves: [Product]
        do { trouves = try await Product.products(for: demandes) } catch { trouves = [] }

        guard trouves.contains(where: { $0.id == produits.annuel }) else {
            etat = .indisponible
            return
        }

        prixAnnuel = trouves.first(where: { $0.id == produits.annuel })?.displayPrice
        prixMensuel = produits.mensuel.flatMap { id in trouves.first(where: { $0.id == id })?.displayPrice }
        if prixMensuel == nil { choix = produits.annuel }

        if produits.tarifFondateur {
            let prixApres = trouves.first(where: { $0.id == IdentifiantsProduits.annuelApres })?.displayPrice
            phraseLancement = TextesPaywall.phraseLancement(prixApres: prixApres, locale: locale)
        } else {
            phraseLancement = nil
        }

        phraseEssai = nil
        if let idMensuel = produits.mensuel, let mensuel = trouves.first(where: { $0.id == idMensuel }),
           let abonnement = mensuel.subscription, let offre = abonnement.introductoryOffer, offre.paymentMode == .freeTrial {
            let eligible = await abonnement.isEligibleForIntroOffer
            phraseEssai = TextesPaywall.essaiMensuel(valeur: offre.period.value, unite: Self.unite(offre.period.unit),
                                                     prixParMois: mensuel.displayPrice, eligible: eligible, locale: locale)
        }
        etat = .pret
    }

    /// Le hard paywall : charge les deux offres (annuel et mensuel). En DEBUG, sans produit StoreKit, repli sur des prix fixes.
    func chargerDur(locale: Locale = Locale(identifier: "fr_FR")) async {
        etat = .chargement
        enRepli = false
        phraseLancement = nil
        phraseEssai = nil
        let trouves: [Product]
        do { trouves = try await Product.products(for: produits.identifiants) } catch { trouves = [] }
        let annuel = trouves.first(where: { $0.id == produits.annuel })
        let mensuel = produits.mensuel.flatMap { id in trouves.first(where: { $0.id == id }) }
        if let annuel, let mensuel {
            prixAnnuel = annuel.displayPrice
            prixMensuel = mensuel.displayPrice
            prixAnnuelParMois = annuel.priceFormatStyle.format(annuel.price / 12)
            etat = .pret
            return
        }
        #if DEBUG
        if trouves.isEmpty {
            let francais = locale.language.languageCode?.identifier == "fr"
            prixMensuel = francais ? "12,99 €" : "$12.99"
            prixAnnuel = francais ? "39,99 €" : "$39.99"
            prixAnnuelParMois = nil
            enRepli = true
            etat = .pret
            return
        }
        #endif
        etat = .indisponible
    }

    private static func unite(_ unite: Product.SubscriptionPeriod.Unit) -> UniteDuree {
        switch unite {
        case .day: return .jour
        case .week: return .semaine
        case .month: return .mois
        case .year: return .an
        @unknown default: return .jour
        }
    }
}
