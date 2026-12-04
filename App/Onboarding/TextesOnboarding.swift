import Foundation

/// Les textes de l'onboarding en français et en anglais, dans la langue CHOISIE (pas celle de la région).
/// Les répliques de Papy : affectueuses, un peu d'humour, aucune promesse de capture, jamais « autorisé » ni « allowed ».
nonisolated struct TextesOnboarding: Sendable, Equatable {
    let langue: LangueApp

    private var fr: Bool { langue == .francais }
    private func t(_ francais: String, _ anglais: String) -> String { fr ? francais : anglais }

    // Papy : une réplique par étape (zone, poissons de rêve).
    var replique3: String { t("Où traînes-tu ta ligne ? Pas de promesse : même moi, certains jours, je ne prends rien.",
                              "Where do you wet a line? No promises: some days even I come home empty-handed.") }
    var replique4: String { t("Dis-moi les poissons dont tu rêves, petit. Touche ceux qui te font envie.",
                              "Tell me the fish you dream of, kid. Tap the ones you fancy.") }
    var titreReves: String { t("Les poissons que tu rêves de pêcher", "The fish you dream of catching") }

    var papy: String { "Papy" }

    var passer: String { t("Passer la présentation", "Skip intro") }

    // Étape 1 : zone
    var aideZone: String { t("Pour voir les poissons et les règles près de toi.", "To see the fish and the rules near you.") }
    var maPosition: String { t("Utiliser ma position", "Use my location") }
    var surLaCarte: String { t("Choisir sur la carte", "Choose on the map") }

    var cestParti: String { t("C'est parti", "Let's go") }

    // Réglages
    var langueReglage: String { t("Langue", "Language") }
}
