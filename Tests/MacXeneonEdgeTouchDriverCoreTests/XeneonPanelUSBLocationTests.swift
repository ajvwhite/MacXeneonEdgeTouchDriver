@testable import MacXeneonEdgeTouchDriverCore
import XCTest

final class XeneonPanelUSBLocationTests: XCTestCase {
    // Observed with two panels: hub, Corsair device and controller per bus.
    private let firstPanel: UInt32 = 0x0113_0000
    private let firstController: UInt32 = 0x0114_0000
    private let secondPanel: UInt32 = 0x0313_0000
    private let secondController: UInt32 = 0x0314_0000

    func testHubLocationClearsTheLastPortNumber() {
        XCTAssertEqual(XeneonPanelUSBLocation.hubLocation(of: firstController), 0x0110_0000)
        XCTAssertEqual(XeneonPanelUSBLocation.hubLocation(of: firstPanel), 0x0110_0000)
        XCTAssertEqual(XeneonPanelUSBLocation.hubLocation(of: 0x0224_0000), 0x0220_0000)
        XCTAssertEqual(XeneonPanelUSBLocation.hubLocation(of: 0x0110_0000), 0x0100_0000)
        XCTAssertEqual(XeneonPanelUSBLocation.hubLocation(of: 0x1412_3456), 0x1412_3450)
    }

    func testRootLocationHasNoHub() {
        XCTAssertNil(XeneonPanelUSBLocation.hubLocation(of: 0x0100_0000))
        XCTAssertNil(XeneonPanelUSBLocation.hubLocation(of: 0))
    }

    func testAcceptsOnlyTheControllerOnThePanelsHub() {
        XCTAssertEqual(
            XeneonPanelUSBLocation.decide(controllerLocation: firstController, panelLocations: [firstPanel]), .accept)
        XCTAssertEqual(
            XeneonPanelUSBLocation.decide(controllerLocation: secondController, panelLocations: [firstPanel]), .reject)
        XCTAssertEqual(
            XeneonPanelUSBLocation.decide(controllerLocation: secondController, panelLocations: [secondPanel]), .accept)
    }

    func testSamePortOnAnotherBusIsAnotherPanel() {
        XCTAssertEqual(
            XeneonPanelUSBLocation.decide(controllerLocation: 0x0214_0000, panelLocations: [firstPanel]), .reject)
    }

    func testMissingPanelIsReportedSeparatelyFromAMismatch() {
        XCTAssertEqual(
            XeneonPanelUSBLocation.decide(controllerLocation: firstController, panelLocations: []), .panelNotFound)
        XCTAssertEqual(
            XeneonPanelUSBLocation.decide(controllerLocation: nil, panelLocations: [firstPanel]), .reject)
    }
}
