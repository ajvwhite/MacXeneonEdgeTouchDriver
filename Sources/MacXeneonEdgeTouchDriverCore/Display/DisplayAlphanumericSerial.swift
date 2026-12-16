import CoreGraphics
import Darwin
import Foundation
import IOKit

/// Reads the alphanumeric EDID serial of a display.
///
/// Two Xeneon Edge panels report the same vendor, model and numeric serial, so
/// `CGDisplaySerialNumber` cannot tell them apart. The alphanumeric serial in
/// the EDID does differ. CoreGraphics does not expose it, and there is no public
/// path from a `CGDirectDisplayID` to its IORegistry entry on Apple silicon, so
/// the entry is located through CoreDisplay's info dictionary. The symbol is
/// resolved at run time: where it is missing the serial is simply unavailable
/// and a configured `display.alphanumericSerialNumber` matches nothing.
enum DisplayAlphanumericSerial {
    private typealias InfoDictionaryFunction = @convention(c) (CGDirectDisplayID) -> Unmanaged<CFDictionary>?

    private static let infoDictionary: InfoDictionaryFunction? = {
        guard let handle = dlopen("/System/Library/Frameworks/CoreDisplay.framework/CoreDisplay", RTLD_LAZY),
              let symbol = dlsym(handle, "CoreDisplay_DisplayCreateInfoDictionary") else { return nil }
        return unsafeBitCast(symbol, to: InfoDictionaryFunction.self)
    }()

    /// Returns the display's alphanumeric serial, or nil when it cannot be read.
    static func read(displayID: CGDirectDisplayID) -> String? {
        guard let info = infoDictionary?(displayID)?.takeRetainedValue() as? [String: Any],
              let location = info["IODisplayLocation"] as? String else { return nil }
        let entry = IORegistryEntryFromPath(kIOMainPortDefault, location)
        guard entry != 0 else { return nil }
        defer { IOObjectRelease(entry) }
        guard let attributes = IORegistryEntryCreateCFProperty(
                  entry, "DisplayAttributes" as CFString, kCFAllocatorDefault, 0
              )?.takeRetainedValue() as? [String: Any],
              let product = attributes["ProductAttributes"] as? [String: Any],
              let serial = product["AlphanumericSerialNumber"] as? String else { return nil }
        let trimmed = serial.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Compares two serials the way a person reading a label would.
    static func matches(_ lhs: String, _ rhs: String) -> Bool {
        lhs.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(rhs.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
    }
}
