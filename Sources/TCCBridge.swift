import Foundation

enum AuthState: Hashable {
    case notSet, allowed, denied
}

struct TCCEntry {
    let identifier: String
    let state: AuthState
    let bundleURL: URL?
}

/// Thin wrapper around the private TCC.framework. Needs the
/// `com.apple.private.tcc.manager` entitlement (see Resources/App.entitlements).
enum TCCBridge {
    private typealias InfoFn = @convention(c) (CFString) -> Unmanaged<CFArray>?
    private typealias SetFn = @convention(c) (CFString, CFBundle, Bool) -> Int32
    private typealias ResetFn = @convention(c) (CFString, CFBundle) -> Int32

    private static let handle = dlopen(
        "/System/Library/PrivateFrameworks/TCC.framework/Versions/A/TCC", RTLD_LAZY)

    private static func symbol<T>(_ name: String, as _: T.Type) -> T? {
        guard let h = handle, let p = dlsym(h, name) else { return nil }
        return unsafeBitCast(p, to: T.self)
    }

    static var isAvailable: Bool {
        symbol("TCCAccessCopyInformation", as: InfoFn.self) != nil
            && symbol("TCCAccessSetForBundle", as: SetFn.self) != nil
    }

    /// Every client TCC knows about for a service (granted or denied).
    static func entries(for service: String) -> [TCCEntry] {
        guard let fn = symbol("TCCAccessCopyInformation", as: InfoFn.self),
              let arr = fn("kTCCService\(service)" as CFString)?.takeRetainedValue() as? [[String: Any]]
        else { return [] }

        return arr.compactMap { d in
            guard let ident = (d["kTCCInfoSubjectIdentityDictionary"] as? [String: Any])?["kTCCCodeIdentityIdentifier"] as? String
            else { return nil }
            let granted = (d["kTCCInfoGranted"] as? NSNumber)?.boolValue ?? false
            var url: URL?
            if let b = d["kTCCInfoBundle"], CFGetTypeID(b as CFTypeRef) == CFBundleGetTypeID() {
                url = CFBundleCopyBundleURL((b as! CFBundle)) as URL?
            }
            return TCCEntry(identifier: ident, state: granted ? .allowed : .denied, bundleURL: url)
        }
    }

    @discardableResult
    static func set(service: String, appURL: URL, allow: Bool) -> Bool {
        guard let fn = symbol("TCCAccessSetForBundle", as: SetFn.self),
              let bundle = CFBundleCreate(nil, appURL as CFURL) else { return false }
        _ = fn("kTCCService\(service)" as CFString, bundle, allow)
        return true
    }

    @discardableResult
    static func reset(service: String, appURL: URL) -> Bool {
        guard let fn = symbol("TCCAccessResetForBundle", as: ResetFn.self),
              let bundle = CFBundleCreate(nil, appURL as CFURL) else { return false }
        _ = fn("kTCCService\(service)" as CFString, bundle)
        return true
    }
}
