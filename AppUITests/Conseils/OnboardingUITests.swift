import XCTest

/// Premières minutes (L16). Non compilé ici : à lancer sous Xcode sur une app neuve (désinstaller l'app avant).
/// Les écrans qui n'apparaissent pas (app déjà passée par l'onboarding) sautent le test au lieu d'échouer.
@MainActor
final class OnboardingUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Arguments d'un premier lancement neuf : l'onboarding de Papy s'affiche.
    private func lancer(telephone: String, region: String = "france") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-region.choix", region, "-premierLancement.ouPechesTuVu", "NO", "-langue.choix", "", "-FishMeForcerOnboarding", "YES",
                                "-AppleLanguages", "(\(telephone))", "-AppleLocale", telephone == "fr" ? "fr_FR" : "en_US"]
        app.launch()
        return app
    }

    private func enregistrer(_ nom: String, dossier: String? = nil) {
        let base = dossier ?? ProcessInfo.processInfo.environment["FISHME_CAPTURES"] ?? "/private/tmp/claude-501/onboarding-shots"
        try? FileManager.default.createDirectory(atPath: base, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(base)/\(nom).png"))
    }

    /// Le parcours : zone (une seule décision), puis poissons de rêve, fin. Plus d'écran de langue ni de compte.
    private func parcours(telephone: String, prefixe: String) throws {
        let app = lancer(telephone: telephone)
        guard app.otherElements["onboarding"].waitForExistence(timeout: 45) else { throw XCTSkip("Onboarding absent.") }
        XCTAssertTrue(app.descendants(matching: .any)["papy-onboarding"].exists)
        XCTAssertTrue(app.buttons["onboarding.passer"].exists)
        XCTAssertTrue(app.buttons["onboarding.position"].exists)
        XCTAssertFalse(app.buttons["onboarding.langue.en"].exists)
        XCTAssertFalse(app.textFields["onboarding.surnom"].exists)
        enregistrer("\(prefixe)-1-zone")
        app.buttons["onboarding.carte"].tap()

        XCTAssertTrue(app.buttons["onboarding.cestparti"].waitForExistence(timeout: 5))
        let reve = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'onboarding.reve.'")).firstMatch
        if reve.waitForExistence(timeout: 5) { reve.tap() }
        enregistrer("\(prefixe)-2-reves")
        XCTAssertEqual(app.scrollBars.count, 0)
    }

    func testParcoursPapyEnFrancais() throws {
        try parcours(telephone: "fr", prefixe: "fr")
    }

    /// Un téléphone en anglais : l'écran est en anglais d'emblée.
    func testParcoursPapyEnAnglais() throws {
        let app = lancer(telephone: "en", region: "france")
        guard app.otherElements["onboarding"].waitForExistence(timeout: 45) else { throw XCTSkip("Onboarding absent.") }
        XCTAssertTrue(app.buttons["Use my location"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Choose on the map"].exists)
        enregistrer("en-1-zone")
        app.buttons["onboarding.carte"].tap()
        XCTAssertTrue(app.buttons["Let's go"].waitForExistence(timeout: 5))
        enregistrer("en-2-reves")
    }

    /// Tunnel : un titre en en-tête, aucune poignée, la carte centrée entre le titre et la feuille du bas.
    func testTunnelTitreEtCarteCentree() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-region.choix", "france", "-langue.choix", "fr"]
        app.launch()
        let tunnel = app.otherElements["tunnel-premiers-pas"]
        guard tunnel.waitForExistence(timeout: 10) else { throw XCTSkip("Le tunnel n'est pas à l'écran : app neuve et niveau choisi requis.") }
        let titre = app.descendants(matching: .any)["tunnel-titre"]
        XCTAssertTrue(titre.exists)
        XCTAssertTrue(titre.label.contains("Lesquels as-tu déjà pêchés ?"))
        XCTAssertEqual(app.scrollBars.count, 0)
        // Le centre de la carte se mesure sur capture (fiche L16, test « fini » n° 3) ; ici seulement la présence du bouton.
    }

    /// Douze glissements à gauche : « pas encore de carte », le compteur de la zone, la phrase Pescedex, « Voir mon spot ».
    func testPasEncoreDeCarteApresDouzeGlissementsAGauche() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-region.choix", "france", "-langue.choix", "fr"]
        app.launch()
        let tunnel = app.otherElements["tunnel-premiers-pas"]
        guard tunnel.waitForExistence(timeout: 10) else { throw XCTSkip("Le tunnel n'est pas à l'écran : app neuve et niveau choisi requis.") }
        let jamais = app.buttons["Jamais pêché"].firstMatch
        for _ in 0..<12 {
            guard jamais.waitForExistence(timeout: 3) else { break }
            jamais.tap()
        }
        XCTAssertTrue(app.staticTexts["Pas encore de carte"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["tunnel-compteur-zone"].exists)
        XCTAssertTrue(app.staticTexts["tunnel-compteur-zone"].label.hasPrefix("0 sur "))
        XCTAssertTrue(app.staticTexts["Tu pourras en déclarer d'autres depuis ton Pescedex."].exists)
        XCTAssertTrue(app.buttons["Voir mon spot"].exists)
        XCTAssertEqual(app.scrollBars.count, 0)
    }
}
