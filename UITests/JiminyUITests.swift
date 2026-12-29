import XCTest

final class JiminyUITests: XCTestCase {
    @MainActor
    func testTypefacePersistsOnDevice() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-previewJournal", "-previewEight", "-AppleLanguages", "(en)"]
        app.launch()
        let cloud = app.buttons["cloud-status"]
        let options = ["fraunces", "bricolage", "newsreader", "caprasimo"].map { app.buttons["typeface-\($0)"] }
        XCTAssertTrue(cloud.waitForExistence(timeout: 10))
        let mark = app.buttons["mark-Water-1"]
        let originalMark = try XCTUnwrap(mark.value as? String)
        cloud.tap()
        XCTAssertTrue(app.staticTexts["Journal typeface"].waitForExistence(timeout: 5))
        let original = try XCTUnwrap(options.first { $0.isSelected })
        for option in options {
            XCTAssertTrue(option.isHittable)
            option.tap()
            XCTAssertTrue(option.isSelected)
            XCTAssertEqual(options.filter { $0.isSelected }.count, 1)
            app.buttons["Done"].tap()
            XCTAssertTrue(mark.waitForExistence(timeout: 5))
            XCTAssertEqual(mark.value as? String, originalMark)
            XCTAssertLessThan(app.staticTexts["month-year"].frame.maxX, app.buttons["Previous month"].frame.minX)
            XCTAssertTrue(app.buttons["habit-Practice"].isHittable)
            cloud.tap()
        }
        app.buttons["Done"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(cloud.waitForExistence(timeout: 10))
        cloud.tap()
        XCTAssertTrue(options[3].waitForExistence(timeout: 5))
        XCTAssertTrue(options[3].isSelected)
        original.tap()
        app.buttons["Done"].tap()
    }

    @MainActor
    func testAdaptiveStartup() {
        let app = XCUIApplication()
        app.launchArguments = ["-previewStartup"]
        app.launch()
        defer { XCUIDevice.shared.orientation = .portrait }
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            let logo = app.images["Opening Jiminy"]
            XCTAssertTrue(logo.waitForExistence(timeout: 8))
            let frame = logo.frame
            XCTAssertTrue(app.frame.contains(frame))
            XCTAssertEqual(frame.width, frame.height, accuracy: 1)
            XCTAssertLessThanOrEqual(frame.width, 321)
            XCTAssertGreaterThan(frame.width, 100)
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = orientation == .portrait ? "Launch portrait" : "Launch landscape"
            shot.lifetime = .keepAlways
            add(shot)
        }
    }

    @MainActor
    func testPhoneWorkflow() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-previewJournal", "-previewEight", "-AppleLanguages", "(en)"]
        app.launch()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        let day = calendar.component(.day, from: .now)
        let end = try XCTUnwrap(calendar.range(of: .day, in: .month, for: .now)).count
        let box = app.buttons["mark-Water-\(day)"]
        XCTAssertTrue(box.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["mark-Water-1"].isHittable)
        XCTAssertTrue(app.buttons["mark-Practice-\(end)"].isHittable)

        for removed in ["Today", "Bar graph", "Line graph", "Dates across", "Daily total"] {
            XCTAssertFalse(app.buttons[removed].exists)
        }
        let memory = app.buttons["memory-\(day)"]
        XCTAssertTrue(memory.isHittable)
        let rating = app.buttons["plot-day-\(day)"]
        let sleep = app.buttons["plot-sleep-\(day)"]
        let initial = try XCTUnwrap(box.value as? String)
        let date = app.buttons["date-\(day)"].frame
        let pageLeft = date.minX
        let gridEnd = app.buttons["mark-Practice-\(day)"].frame.maxX
        let pageWidth = sleep.frame.maxX - pageLeft
        XCTAssertEqual((gridEnd - pageLeft) / pageWidth, 2.0 / 3, accuracy: 0.015)
        XCTAssertEqual(memory.frame.minX, date.maxX, accuracy: 4)
        XCTAssertGreaterThan(memory.frame.width, pageWidth * 0.12)
        let portrait = app.frame.height > app.frame.width && app.frame.width < 620
        let controls = app.buttons["Add habit"].frame
        let firstRow = app.buttons["mark-Water-1"].frame
        XCTAssertGreaterThan(firstRow.height, 15)
        XCTAssertEqual(firstRow.maxY, app.buttons["mark-Water-2"].frame.minY, accuracy: 1)
        let cloud = app.buttons["cloud-status"]
        XCTAssertTrue(cloud.isHittable)
        XCTAssertTrue(app.buttons["Add habit"].isHittable)
        XCTAssertGreaterThan(controls.minX, pageLeft + 0.5 * pageWidth)
        XCTAssertGreaterThanOrEqual(cloud.frame.minX, controls.maxX - 1)
        XCTAssertEqual(cloud.label, "iCloud")
        let back = app.buttons["Previous month"].frame
        let forward = app.buttons["Next month"].frame
        XCTAssertEqual(back.maxX, forward.minX, accuracy: 1)
        XCTAssertEqual(forward.maxX, controls.minX, accuracy: 1)
        XCTAssertEqual(back.midY, controls.midY, accuracy: 1)
        let nameFrame = app.staticTexts["month-title"].frame
        let year = app.staticTexts["month-year"].frame
        XCTAssertEqual(app.staticTexts["month-title"].label,
                       calendar.standaloneMonthSymbols[calendar.component(.month, from: .now) - 1])
        XCTAssertEqual(app.staticTexts["month-year"].label, String(calendar.component(.year, from: .now)))
        XCTAssertLessThan(nameFrame.maxX, year.minX)
        XCTAssertLessThan(year.maxX, back.minX)
        XCTAssertLessThan(year.midY, nameFrame.maxY)
        if portrait {
            XCTAssertEqual(cloud.frame.maxX, sleep.frame.maxX, accuracy: 2)
            let logo = app.images["Jiminy"].frame
            XCTAssertLessThanOrEqual(firstRow.minY - controls.minY, 90)
            XCTAssertEqual(logo.midY, controls.midY, accuracy: 2)
        }
        XCTAssertEqual(cloud.frame.midY, controls.midY, accuracy: 1)
        XCTAssertLessThan(cloud.frame.maxY, firstRow.minY)
        XCTAssertFalse(app.staticTexts["Scorecard"].exists)
        XCTAssertFalse(app.staticTexts["Memory"].exists)
        cloud.tap()
        XCTAssertTrue(app.staticTexts["Journal typeface"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        var previous = memory.frame
        for name in ["Water", "Cycle", "Lift", "Fruit", "Read", "Meditate", "Stretch", "Practice"] {
            let square = app.buttons["mark-\(name)-\(day)"].frame
            let heading = app.buttons["habit-\(name)"]
            XCTAssertTrue(heading.isHittable)
            XCTAssertEqual(heading.frame.midX, square.midX, accuracy: 1)
            XCTAssertGreaterThanOrEqual(heading.frame.minY, controls.maxY - 1)
            XCTAssertEqual(heading.frame.maxY, firstRow.minY, accuracy: 1)
            if name == "Water" {
                XCTAssertLessThanOrEqual(previous.maxX, square.minX + 1)
            } else {
                XCTAssertEqual(previous.maxX, square.minX, accuracy: 1)
            }
            XCTAssertEqual(heading.frame.width, square.width, accuracy: 1)
            XCTAssertEqual(previous.midY, square.midY, accuracy: 1)
            previous = square
        }
        XCTAssertLessThanOrEqual(previous.maxX, rating.frame.minX)
        XCTAssertEqual(previous.midY, date.midY, accuracy: 1)
        XCTAssertFalse(app.buttons["assessment-0"].exists)
        XCTAssertFalse(app.buttons["progress-day-1"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Day Rating"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Sleep Score"].exists)
        XCTAssertGreaterThan(rating.frame.minX, date.maxX)
        XCTAssertGreaterThan(sleep.frame.minX, rating.frame.maxX)
        XCTAssertEqual(rating.frame.midY, date.midY, accuracy: 1)
        XCTAssertEqual(sleep.frame.midY, date.midY, accuracy: 1)
        XCTAssertEqual(app.buttons["plot-day-1"].frame.minY, firstRow.minY, accuracy: 1)
        XCTAssertEqual(app.buttons["plot-sleep-\(end)"].frame.maxY, app.buttons["date-\(end)"].frame.maxY, accuracy: 1)
        if day < end {
            XCTAssertFalse(app.buttons["plot-day-\(end)"].isEnabled)
        }
        let newDay = rating.value as? String == "2 out of 5" ? 5 : 2
        let newSleep = sleep.value as? String == "1 out of 5" ? 4 : 1
        rating.tap()
        let choice = app.buttons["score-day-\(newDay)"]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        choice.tap()
        XCTAssertTrue(choice.isSelected)
        app.buttons["score-sleep-\(newSleep)"].tap()
        app.buttons["Done"].tap()
        XCTAssertEqual(rating.value as? String, "\(newDay) out of 5")
        XCTAssertEqual(sleep.value as? String, "\(newSleep) out of 5")
        sleep.tap()
        choice.tap()
        app.buttons["Done"].tap()
        XCTAssertEqual(rating.value as? String, "Unrated")
        XCTAssertEqual(sleep.value as? String, "\(newSleep) out of 5")
        box.tap()
        let check = app.buttons["check-Water"]
        XCTAssertTrue(check.waitForExistence(timeout: 4))
        check.tap()
        app.buttons["Done"].tap()
        XCTAssertNotEqual(box.value as? String, initial)
        XCTAssertEqual(rating.value as? String, "Unrated")
        box.tap()
        check.tap()
        app.buttons["Done"].tap()
        XCTAssertEqual(box.value as? String, initial)
        XCTAssertEqual(sleep.value as? String, "\(newSleep) out of 5")
        let firstMemory = app.buttons["memory-1"]
        firstMemory.tap()
        let field = app.textViews["memory-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("Saw a shooting star")
        app.buttons["save-memory"].tap()
        XCTAssertEqual(firstMemory.value as? String, "Saw a shooting star")
        if day > 1 {
            app.buttons["date-\(day)"].tap()
            XCTAssertTrue(memory.isHittable)
            XCTAssertTrue(firstMemory.exists)
        }
        app.buttons["Previous month"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Locked"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Add habit"].exists)
        XCTAssertFalse(app.buttons["mark-Water-1"].isEnabled)
        XCTAssertFalse(rating.isEnabled)
        XCTAssertFalse(sleep.isEnabled)
        XCTAssertEqual(sleep.value as? String, "Unrated")
        app.buttons["date-1"].tap()
        XCTAssertFalse(app.buttons["memory-1"].isEnabled)
        app.buttons["Next month"].tap()
        XCTAssertEqual(sleep.value as? String, "\(newSleep) out of 5")
        app.buttons["habit-Water"].tap()
        let aqua = app.buttons["Aqua"]
        XCTAssertTrue(aqua.waitForExistence(timeout: 4))
        XCTAssertTrue(aqua.isSelected)
        XCTAssertFalse(app.buttons["Coral"].isEnabled)
        app.buttons["Cancel"].tap()
        app.buttons["Add habit"].tap()
        XCTAssertTrue(aqua.waitForExistence(timeout: 4))
        XCTAssertTrue(aqua.isSelected)
        XCTAssertTrue(app.buttons["Coral"].isEnabled)
        let name = app.textFields["Habit name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        name.tap()
        name.typeText("Cook more")
        XCTAssertFalse(app.buttons["save-habit"].isEnabled)
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        app.buttons["save-habit"].tap()
        XCTAssertTrue(app.buttons["habit-Cook"].waitForExistence(timeout: 4))
        app.buttons["First habits"].tap()
        XCTAssertTrue(box.isHittable)
        app.buttons["More habits"].tap()
        XCTAssertTrue(app.buttons["habit-Cook"].isHittable)
    }
}
