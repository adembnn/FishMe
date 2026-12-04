import Foundation
import Testing
@testable import BuildChallenge

struct PaywallDurTests {
    @Test func lesDeuxNouveauxProduitsDonnentAcces() {
        #expect(IdentifiantsProduits.tousLesAbonnements.contains(IdentifiantsProduits.mensuelPro))
        #expect(IdentifiantsProduits.tousLesAbonnements.contains(IdentifiantsProduits.annuelPro))
        // Un abonné MWM reste abonné.
        #expect(IdentifiantsProduits.tousLesAbonnements.contains(IdentifiantsProduits.annuelFondateur))
    }

    @Test func lesOffresDuresSontLAnnuelEtLeMensuelPro() {
        #expect(OffresDures.annuel == IdentifiantsProduits.annuelPro)
        #expect(OffresDures.mensuel == IdentifiantsProduits.mensuelPro)
        #expect(OffresDures.produits.identifiants == [OffresDures.annuel, OffresDures.mensuel])
    }
}
