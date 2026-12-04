import Foundation
import Observation
import Core

/// L'état d'abonné que l'app lit. A le branche : `moteur.abonne = suivi.abonne` à chaque changement.
@MainActor @Observable
final class SuiviAbonnement {
    private(set) var etat: EtatAchats = .nonAbonne
    /// Vrai dès que l'état a été lu une première fois : avant, « pas abonné » ne veut rien dire (le hard paywall attend).
    private(set) var lu = false
    var abonne: Bool { etat.donneAcces }

    @ObservationIgnored private let achats: Achats
    @ObservationIgnored private var tache: Task<Void, Never>?

    init(achats: Achats) { self.achats = achats }

    /// Lit l'état au lancement puis suit les changements (renouvellement, remboursement, achat sur un autre appareil).
    func demarrer() {
        guard tache == nil else { return }
        #if DEBUG
        // DEBUG seulement, avec -FishMeForcerPro YES : l'app passe en Pro sans achat (démo, comme le widget). Rien en Release.
        if UserDefaults.standard.bool(forKey: "FishMeForcerPro") { etat = .abonne; lu = true; return }
        #endif
        let source = achats
        tache = Task { [weak self] in
            let initial = await source.etat()
            self?.etat = initial
            self?.lu = true
            for await nouvel in source.modifications() { self?.etat = nouvel }
        }
    }

    func appliquer(_ nouvel: EtatAchats) { etat = nouvel; lu = true }
}
