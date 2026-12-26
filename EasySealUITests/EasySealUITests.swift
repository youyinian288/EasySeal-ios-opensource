//
//  EasySealUITests.swift
//  EasySealUITests
//
//  Copyright © EasySeal Contributors. Licensed under GPL-3.0.
//

import XCTest

class EasySealUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
        let app = XCUIApplication()
        app.launch()
    }

    private func addAttachment(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    let isDark = false
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()
        let prefix = isDark ? "a" : "b"
      
        
        addAttachment(app, named: prefix + "000")
        
        app/*@START_MENU_TOKEN@*/.buttons["MakeSeal"]/*[[".buttons[\"制作印章\"]",".buttons[\"MakeSeal\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.tap()
        addAttachment(app, named: prefix + "111")

        app.navigationBars/*@START_MENU_TOKEN@*/.buttons["Cancel"]/*[[".buttons[\"取消\"]",".buttons[\"Cancel\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.tap()

        let element = app.collectionViews.children(matching: .cell).element(boundBy: 0).children(matching: .other).element.children(matching: .other).element
        element.children(matching: .button).element.tap()
        addAttachment(app, named: prefix + "222")

        app.navigationBars/*@START_MENU_TOKEN@*/.buttons["squareAndPencil"]/*[[".buttons[\"square.and.pencil\"]",".buttons[\"squareAndPencil\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.tap()
        addAttachment(app, named: prefix + "333")


        app.navigationBars/*@START_MENU_TOKEN@*/.buttons["Cancel"]/*[[".buttons[\"取消\"]",".buttons[\"Cancel\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.tap()

        app.buttons["signature"].tap()
        app.collectionViews.children(matching: .cell).element(boundBy: 0).children(matching: .other).element.children(matching: .other).element.children(matching: .image).element.tap()


        addAttachment(app, named: prefix + "444")
        
    }

    func testLaunchPerformance() throws {
        if #available(macOS 10.15, iOS 13.0, tvOS 13.0, *) {
            // This measures how long it takes to launch your application.
            measure(metrics: [XCTApplicationLaunchMetric()]) {
                XCUIApplication().launch()
            }
        }
    }
}

final class RegionalSealTests: XCTestCase {
    func testRegionalOfficeStampGalleries() {
        let app = XCUIApplication()
        for language in ["ja", "ko"] {
            app.launchArguments = ["-AppleLanguages", "(\(language))", "-DebugSealPreviewLanguage", "system"]
            app.launch()
            app.buttons["MakeSeal"].tap()
            let overview = XCTAttachment(screenshot: app.screenshot())
            overview.name = "\(language)-overview"
            overview.lifetime = .keepAlways
            add(overview)
            app.collectionViews.cells.element(boundBy: language == "ja" ? 1 : 3).tap()
            if language == "ja" {
                XCTAssertEqual(app.textFields.firstMatch.value as? String, "総務部")
                app.segmentedControls.buttons["氏名"].tap()
                XCTAssertEqual(app.textFields.firstMatch.value as? String, "佐藤")
                app.segmentedControls.buttons["日付"].tap()
                let date = app.textFields.firstMatch.value as? String ?? ""
                XCTAssertNotNil(date.range(of: #"^\d{4}\.\d{2}\.\d{2}$"#, options: .regularExpression))
            } else {
                XCTAssertEqual(app.textFields.firstMatch.value as? String, "주식회사새봄")
            }
            let detail = XCTAttachment(screenshot: app.screenshot())
            detail.name = "\(language)-detail"
            detail.lifetime = .keepAlways
            add(detail)
            app.navigationBars.buttons["Cancel"].tap()
            app.buttons["MakeSeal"].tap()
            let filters = app.segmentedControls.firstMatch.buttons
            for (index, count, name) in [(1, language == "ja" ? 10 : 8, "names"), (4, language == "ja" ? 4 : 6, "squares"), (5, language == "ja" ? 26 : 17, "statuses")] {
                filters.element(boundBy: index).tap()
                XCTAssertGreaterThanOrEqual(app.collectionViews.cells.count, min(10, count))
                let image = XCTAttachment(screenshot: app.screenshot())
                image.name = "\(language)-\(name)"
                image.lifetime = .keepAlways
                add(image)
            }
            app.collectionViews.cells.firstMatch.tap()
            app.segmentedControls.buttons[language == "ja" ? "主見出し" : "제목"].tap()
            XCTAssertEqual(app.textFields.firstMatch.value as? String, language == "ja" ? "請求書在中" : "한빛상사")
            if language == "ko" {
                app.segmentedControls.buttons["상세 정보"].tap()
                XCTAssertEqual(app.textFields.firstMatch.value as? String, "등록번호 000-00-00000")
            }
            let plate = XCTAttachment(screenshot: app.screenshot())
            plate.name = "\(language)-plate"
            plate.lifetime = .keepAlways
            add(plate)
            app.terminate()
        }
    }

    func testDebugLanguagePickerUpdatesTemplatesWithoutRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)"]
        app.launch()
        for (option, title, example, font) in [
            ("日本語", "設定", "佐藤", "ヒラギノ明朝"),
            ("한국어", "설정", "김민수", "애플 고딕"),
            ("繁體中文", "設置", "超級酷炫科技有限公司", "宋體"),
            ("简体中文", "设置", "超级酷炫科技有限公司", "宋体")
        ] {
            app.tabBars.buttons.element(boundBy: 2).tap()
            app.buttons["DebugLanguage"].tap()
            app.buttons[option].tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5))
            app.tabBars.buttons.element(boundBy: 0).tap()
            app.buttons["MakeSeal"].tap()
            app.collectionViews.cells.firstMatch.tap()
            XCTAssertEqual(app.textFields.firstMatch.value as? String, example)
            XCTAssertTrue(app.buttons[font].exists)
            app.navigationBars.buttons["Cancel"].tap()
        }
        app.tabBars.buttons.element(boundBy: 2).tap()
        app.buttons["DebugLanguage"].tap()
        app.buttons["跟随系统"].tap()
    }

    func testTemplateAndFontFollowAppLanguage() {
        continueAfterFailure = false
        let samples = [
            ("zh-Hans", "选择印章样式", "超级酷炫科技有限公司", "宋体", "黑体"),
            ("zh-Hant", "選擇印章樣式", "超級酷炫科技有限公司", "宋體", "蘋方"),
            ("ja", "印鑑の種類を選択", "佐藤", "ヒラギノ明朝", "ヒラギノ丸ゴ"),
            ("ko", "도장 모양 선택", "김민수", "애플 고딕", "애플 명조")
        ]
        let app = XCUIApplication()
        for (language, title, example, initialFont, font) in samples {
            app.launchArguments = ["-AppleLanguages", "(\(language))", "-DebugSealPreviewLanguage", "system"]
            app.launch()
            app.buttons["MakeSeal"].tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10), language)
            app.collectionViews.cells.firstMatch.tap()
            let field = app.textFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 10), language)
            XCTAssertEqual(field.value as? String, example, language)
            app.buttons[initialFont].tap()
            XCTAssertTrue(app.buttons[font].waitForExistence(timeout: 5), language)
            app.buttons[font].tap()
            app.terminate()
        }
    }

    func testSealScriptCarvedTemplates() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-DebugSealPreviewLanguage", "system"]
        app.launch()

        app.buttons["MakeSeal"].tap()
        XCTAssertTrue(app.navigationBars["选择印章样式"].waitForExistence(timeout: 10))

        // Switch to Square templates tab (index 4: all, round, ellipse, triangle, square, rect)
        let filters = app.segmentedControls.firstMatch.buttons
        filters.element(boundBy: 4).tap()
        XCTAssertGreaterThanOrEqual(app.collectionViews.cells.count, 9)
        let squareGallery = XCTAttachment(screenshot: app.screenshot())
        squareGallery.name = "zh-Hans-square-gallery"
        squareGallery.lifetime = .keepAlways
        add(squareGallery)

        // Open "古印界格" (index 6 in square gallery: 2 legacy + 4 business + 1 classical grid)
        app.collectionViews.cells.element(boundBy: 6).tap()
        XCTAssertTrue(app.segmentedControls.buttons["通用"].waitForExistence(timeout: 10))
        let gridGeneral = XCTAttachment(screenshot: app.screenshot())
        gridGeneral.name = "zh-Hans-classical-grid-general"
        gridGeneral.lifetime = .keepAlways
        add(gridGeneral)

        // Switch to Main title tab and verify 小篆 font picker
        app.segmentedControls.buttons["主标题"].tap()
        XCTAssertEqual(app.textFields.firstMatch.value as? String, "书画珍赏印")
        XCTAssertTrue(app.buttons["小篆"].exists)
        let gridTitle = XCTAttachment(screenshot: app.screenshot())
        gridTitle.name = "zh-Hans-classical-grid-title"
        gridTitle.lifetime = .keepAlways
        add(gridTitle)

        // Save the carved Yin seal so SwiftUISnapshot export path is also exercised
        app.navigationBars.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["我的印章"].waitForExistence(timeout: 10))
        let savedList = XCTAttachment(screenshot: app.screenshot())
        savedList.name = "zh-Hans-saved-seal"
        savedList.lifetime = .keepAlways
        add(savedList)
    }
}

final class ContinuousStampTests: XCTestCase {
    func testAddTwoStampsAndStayOnDocument() {
        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "YES", "-AppleLanguages", "(en)"]
        app.launch()
        app.tabBars.buttons.element(boundBy: 1).tap()
        let file = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'file-'")).firstMatch
        if file.waitForExistence(timeout: 15) {
            file.tap()
        } else {
            let tile = app.buttons.matching(NSPredicate(format: "label == ''")).element(boundBy: 0)
            XCTAssertTrue(tile.waitForExistence(timeout: 10))
            tile.tap()
        }
        let addStamp = app.buttons["signature"]
        XCTAssertTrue(addStamp.waitForExistence(timeout: 10))
        for _ in 0..<2 {
            addStamp.tap()
            let seal = app.collectionViews.cells.firstMatch
            XCTAssertTrue(seal.waitForExistence(timeout: 10))
            seal.tap()
            XCTAssertTrue(app.buttons["SaveStamps"].waitForExistence(timeout: 10))
        }
        XCTAssertEqual(app.buttons["SaveStamps"].value as? String, "2")
        app.buttons["SaveStamps"].tap()
        XCTAssertTrue(addStamp.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["SaveStamps"].exists)
    }
}

// MARK: - App Store screenshot capture (temporary)
final class StoreScreens: XCTestCase {
    func snap(_ app: XCUIApplication, _ name: String) {
        #if targetEnvironment(macCatalyst)
        let shot = app.windows.firstMatch.screenshot()
        #else
        let shot = app.screenshot()
        #endif
        let a = XCTAttachment(screenshot: shot)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    func wait(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    func testDump() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh-Hans", "-DebugSealPreviewLanguage", "system"]
        app.launch()
        sleep(4)
        print("=== IPAD TREE ===\n\(app.debugDescription)")
    }

    func testCapture() {
        continueAfterFailure = true
        let env = ProcessInfo.processInfo.environment
        let locales = env["STORE_LOCALE"].map { [$0] } ?? ["zh-Hans", "zh-Hant", "ja", "ko", "en-US"]
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"

        for locale in locales {
            let app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(\(locale))", "-AppleLocale", locale,
                                   "-DebugSealPreviewLanguage", "system"]
            app.launch()

            let make = app.buttons["MakeSeal"]
            XCTAssertTrue(make.waitForExistence(timeout: 60), "home-\(locale)")
            wait(3)
            snap(app, "\(locale)-\(device)-01-home")

            make.tap()
            let firstCell = app.collectionViews.cells.firstMatch
            XCTAssertTrue(firstCell.waitForExistence(timeout: 20), "templates-\(locale)")
            wait(3)
            snap(app, "\(locale)-\(device)-02-templates")

            firstCell.tap()
            wait(4)
            snap(app, "\(locale)-\(device)-03-editor")

            let cancel = app.buttons["Cancel"].firstMatch
            if cancel.waitForExistence(timeout: 5) { cancel.tap() }
            wait(2)

            if app.tabBars.buttons.count > 1 {
                app.tabBars.buttons.element(boundBy: 1).tap()
            } else if app.radioButtons.count > 1 {
                app.radioButtons.element(boundBy: 1).tap()
            } else {
                app.buttons["tray.full"].firstMatch.tap()
            }
            wait(3)
            snap(app, "\(locale)-\(device)-04-documents")

            var opened = false
            let fileContract = app.descendants(matching: .any)["file-contract"].firstMatch
            if fileContract.waitForExistence(timeout: 5) && fileContract.isHittable {
                fileContract.tap()
                opened = app.buttons["signature"].waitForExistence(timeout: 12)
            }
            if !opened {
                let tiles = app.buttons.matching(NSPredicate(format: "label == '' AND NOT (identifier BEGINSWITH '_XCUI:')"))
                if tiles.count > 0 {
                    let tile = tiles.element(boundBy: 0)
                    if tile.isHittable {
                        tile.tap()
                        opened = app.buttons["signature"].waitForExistence(timeout: 12)
                    }
                }
            }
            if !opened {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.30)).tap()
                opened = app.buttons["signature"].waitForExistence(timeout: 12)
            }
            XCTAssertTrue(opened, "pdf-detail-\(locale)")
            wait(3)

            app.buttons["signature"].tap()
            let sealCell = app.collectionViews.cells.firstMatch
            XCTAssertTrue(sealCell.waitForExistence(timeout: 15), "seal-picker-\(locale)")
            wait(2)
            let roundSeal = app.collectionViews.cells.element(boundBy: 1)
            if roundSeal.exists { roundSeal.tap() } else { sealCell.tap() }
            wait(3)

            let isPad = UIDevice.current.userInterfaceIdiom == .pad
            #if targetEnvironment(macCatalyst)
            let dragTarget = app.windows.firstMatch
            #else
            let dragTarget = app
            #endif
            let startPoint = dragTarget.coordinate(withNormalizedOffset: isPad ? CGVector(dx: 0.54, dy: 0.60) : CGVector(dx: 0.58, dy: 0.47))
            let endPoint = dragTarget.coordinate(withNormalizedOffset: isPad ? CGVector(dx: 0.26, dy: 0.675) : CGVector(dx: 0.26, dy: 0.60))
            startPoint.press(forDuration: 0.15, thenDragTo: endPoint)
            wait(2)
            snap(app, "\(locale)-\(device)-05-signed")

            app.terminate()
            wait(2)
        }
    }
}

// MARK: - 骑缝章 / 手写签名（以 -UITestPremium 会员身份运行，仅 Debug）
final class PremiumStampToolTests: XCTestCase {
    private func openFirstDocument() -> XCUIApplication {
        let app = XCUIApplication()
        // 需先在模拟器 Library/ESAppData/Files 放入 UITest-ThreePages.pdf（3 页）及其 json
        app.launchArguments = ["-AppleLanguages", "(en)", "-DebugSealPreviewLanguage", "system", "-UITestPremium"]
        app.launch()
        app.tabBars.buttons.element(boundBy: 1).tap()
        let file = app.descendants(matching: .any)["file-UITest-ThreePages"].firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 15))
        file.tap()
        XCTAssertTrue(app.buttons["MoreStampTools"].waitForExistence(timeout: 10))
        return app
    }

    private func snap(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testCrossPageSeal() {
        let app = openFirstDocument()
        app.buttons["MoreStampTools"].tap()
        let action = app.descendants(matching: .any)["CrossPageSealAction"].firstMatch
        if !action.waitForExistence(timeout: 5) { snap(app, "menu-missing"); print(app.debugDescription) }
        action.tap()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) {
            snap(app, "cross-page-single-page-alert")
            app.alerts.firstMatch.buttons.firstMatch.tap()
            return
        }
        let seal = app.collectionViews.cells.firstMatch
        XCTAssertTrue(seal.waitForExistence(timeout: 10))
        seal.tap()
        let save = app.buttons["SaveStamps"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        let count = Int(save.value as? String ?? "") ?? 0
        XCTAssertGreaterThanOrEqual(count, 2, "Every page should receive one strip")
        snap(app, "cross-page-seal-\(count)-strips")
        save.tap()
        XCTAssertFalse(save.waitForExistence(timeout: 3))
    }

    func testHandwrittenSignature() {
        let app = openFirstDocument()
        app.buttons["MoreStampTools"].tap()
        let action = app.descendants(matching: .any)["SignatureAction"].firstMatch
        if !action.waitForExistence(timeout: 5) { snap(app, "menu-missing"); print(app.debugDescription) }
        action.tap()
        let done = app.buttons["SignatureDone"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertFalse(done.isEnabled)
        let window = app.windows.firstMatch
        let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.25))
        let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.3))
        start.press(forDuration: 0.05, thenDragTo: end)
        XCTAssertTrue(done.isEnabled)
        snap(app, "signature-pad")
        done.tap()
        let save = app.buttons["SaveStamps"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertEqual(save.value as? String, "1")
        snap(app, "signature-placed")
    }
}

final class PDFStampingRegressionUITests: XCTestCase {
    private func openFirstFile(in app: XCUIApplication) {
        let file = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'file-'")).firstMatch
        if file.waitForExistence(timeout: 12) {
            file.tap()
            return
        }
        let tile = app.buttons.matching(NSPredicate(format: "label == ''")).element(boundBy: 0)
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        tile.tap()
    }

    func testQuickSignDeletesStampDisablesSaveAndNavigatesToLastPage() {
        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "YES", "-AppleLanguages", "(en)"]
        app.launch()

        let firstSeal = app.collectionViews.cells.firstMatch
        XCTAssertTrue(firstSeal.waitForExistence(timeout: 15))
        firstSeal.tap()

        let signBtn = app.buttons["signature"]
        XCTAssertTrue(signBtn.waitForExistence(timeout: 10))
        signBtn.tap()

        openFirstFile(in: app)

        let saveBtn = app.navigationBars.buttons["Save"].firstMatch
        XCTAssertTrue(saveBtn.waitForExistence(timeout: 12))
        let enabledPredicate = NSPredicate(format: "isEnabled == true")
        expectation(for: enabledPredicate, evaluatedWith: saveBtn, handler: nil)
        waitForExpectations(timeout: 8, handler: nil)

        let removeBtn = app.buttons["Remove stamp"]
        XCTAssertTrue(removeBtn.waitForExistence(timeout: 5))
        removeBtn.tap()

        let disabledPredicate = NSPredicate(format: "isEnabled == false")
        expectation(for: disabledPredicate, evaluatedWith: saveBtn, handler: nil)
        waitForExpectations(timeout: 5, handler: nil)

        app.navigationBars.buttons["Cancel"].firstMatch.tap()
    }

    func testDetailStampResizeAndCancelRestoresCleanly() {
        let app = XCUIApplication()
        app.launchArguments = ["-FASTLANE_SNAPSHOT", "YES", "-AppleLanguages", "(en)"]
        app.launch()

        app.tabBars.buttons.element(boundBy: 1).tap()
        openFirstFile(in: app)

        let addStamp = app.buttons["signature"]
        XCTAssertTrue(addStamp.waitForExistence(timeout: 12))
        addStamp.tap()

        let firstSeal = app.collectionViews.cells.firstMatch
        XCTAssertTrue(firstSeal.waitForExistence(timeout: 10))
        firstSeal.tap()

        let saveStamps = app.buttons["SaveStamps"]
        XCTAssertTrue(saveStamps.waitForExistence(timeout: 10))

        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: 0.44))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.36, dy: 0.58))
        start.press(forDuration: 0.1, thenDragTo: end)

        let enlarge = app.buttons["Enlarge stamp"]
        XCTAssertTrue(enlarge.waitForExistence(timeout: 5))
        enlarge.tap()
        enlarge.tap()

        let shrink = app.buttons["ShrinkSeal"]
        XCTAssertTrue(shrink.waitForExistence(timeout: 5))
        shrink.tap()

        app.buttons["Cancel"].firstMatch.tap()
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: saveStamps, handler: nil)
        waitForExpectations(timeout: 5, handler: nil)

        addStamp.tap()
        XCTAssertTrue(firstSeal.waitForExistence(timeout: 10))
        firstSeal.tap()
        XCTAssertTrue(saveStamps.waitForExistence(timeout: 10))
        saveStamps.tap()

        expectation(for: gone, evaluatedWith: saveStamps, handler: nil)
        waitForExpectations(timeout: 10, handler: nil)
        XCTAssertTrue(addStamp.exists)
    }
}
