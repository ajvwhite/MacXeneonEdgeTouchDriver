import Foundation
import IOKit

/// Ties a touchscreen controller to one physical panel.
///
/// Every Xeneon Edge contains a USB hub with two devices behind it: the Corsair
/// device, whose USB serial equals the panel's alphanumeric EDID serial, and the
/// WCH touchscreen controller, whose own serial is the same on every panel. A
/// controller therefore belongs to the panel whose Corsair device shares its hub.
enum XeneonPanelUSBLocation {
    /// Outcome of checking one controller against the configured panel.
    enum Decision: Equatable {
        /// The controller sits on the configured panel's hub.
        case accept
        /// The configured panel is connected and this controller is on another hub.
        case reject
        /// The configured panel's USB device has not appeared (yet).
        case panelNotFound
    }

    /// Location of the hub a device is plugged into. A location ID holds one port
    /// number per nibble below the bus byte; clearing the last one gives the parent.
    static func hubLocation(of locationID: UInt32) -> UInt32? {
        for shift in stride(from: 0, to: 24, by: 4) where (locationID >> UInt32(shift)) & 0xF != 0 {
            return locationID & ~(UInt32(0xF) << UInt32(shift))
        }
        return nil
    }

    /// Decides whether a controller at `controllerLocation` belongs to a panel
    /// whose USB device was found at any of `panelLocations`.
    static func decide(controllerLocation: UInt32?, panelLocations: [UInt32]) -> Decision {
        let panelHubs = panelLocations.compactMap(hubLocation)
        guard !panelHubs.isEmpty else { return .panelNotFound }
        guard let controllerLocation, let hub = hubLocation(of: controllerLocation) else { return .reject }
        return panelHubs.contains(hub) ? .accept : .reject
    }

    /// Location IDs of the connected USB devices that report `serial`.
    static func locations(ofDevicesWithSerial serial: String) -> [UInt32] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault, IOServiceMatching("IOUSBHostDevice"), &iterator
        ) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }

        var locations: [UInt32] = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard let found = property(service, "USB Serial Number") as? String,
                  DisplayAlphanumericSerial.matches(found, serial),
                  let location = property(service, "locationID") as? NSNumber else { continue }
            locations.append(location.uint32Value)
        }
        return locations
    }

    private static func property(_ service: io_service_t, _ key: String) -> Any? {
        IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }
}
