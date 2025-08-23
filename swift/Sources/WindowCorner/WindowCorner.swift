import Cocoa
import Foundation
import os.log

// MARK: - Modular Logger System
private struct WindowCornerLogger {
    private static let subsystem = "com.windowcorner.swift"

    static let main = OSLog(subsystem: subsystem, category: "main")
    static let vibrancy = OSLog(subsystem: subsystem, category: "vibrancy")
    static let theme = OSLog(subsystem: subsystem, category: "theme")
    static let border = OSLog(subsystem: subsystem, category: "border")
    static let debug = OSLog(subsystem: subsystem, category: "debug")

    static func log(_ message: String, category: OSLog = main, type: OSLogType = .default) {
        os_log("%@", log: category, type: type, message)
    }
}

// MARK: - Material Configuration
private enum VibrancyMaterial {
    case titlebar, selection, menu, popover, sidebar, headerView, sheet
    case windowBackground, hudWindow, fullScreenUI, toolTip, contentBackground
    case underWindowBackground

    static func from(string: String?) -> VibrancyMaterial {
        guard let materialString = string else { return .underWindowBackground }

        switch materialString {
        case "titlebar": return .titlebar
        case "selection": return .selection
        case "menu": return .menu
        case "popover": return .popover
        case "sidebar": return .sidebar
        case "header-view": return .headerView
        case "sheet": return .sheet
        case "window-background": return .windowBackground
        case "hudWindow": return .hudWindow
        case "full-screen-ui": return .fullScreenUI
        case "tool-tip": return .toolTip
        case "content-background": return .contentBackground
        case "under-window-background", "under-window": return .underWindowBackground
        default: return .underWindowBackground
        }
    }

    var nsValue: NSVisualEffectView.Material {
        switch self {
        case .titlebar: return .titlebar
        case .selection: return .selection
        case .menu: return .menu
        case .popover: return .popover
        case .sidebar: return .sidebar
        case .headerView: return .headerView
        case .sheet: return .sheet
        case .windowBackground: return .windowBackground
        case .hudWindow: return .hudWindow
        case .fullScreenUI: return .fullScreenUI
        case .toolTip: return .toolTip
        case .contentBackground: return .contentBackground
        case .underWindowBackground: return .underWindowBackground
        }
    }
}

// MARK: - Effect State Configuration
private enum EffectState {
    case active, inactive, followsWindowActiveState

    static func from(string: String?) -> EffectState {
        guard let stateString = string else { return .active }

        switch stateString {
        case "active": return .active
        case "inactive": return .inactive
        case "followsWindowActiveState": return .followsWindowActiveState
        default: return .active
        }
    }

    var nsValue: NSVisualEffectView.State {
        switch self {
        case .active: return .active
        case .inactive: return .inactive
        case .followsWindowActiveState: return .followsWindowActiveState
        }
    }
}

// MARK: - System Theme Configuration
private struct SystemTheme {
    let isDark: Bool

    var borderColor: NSColor {
        if #available(macOS 11.0, *) {
            return isDark
                ? NSColor.separatorColor.withAlphaComponent(0.3)
                : NSColor.separatorColor.withAlphaComponent(0.2)
        } else {
            return NSColor(white: isDark ? 1.0 : 0.0, alpha: 0.2)
        }
    }

    var borderWidth: CGFloat {
        return isDark ? 1.0 : 0.5
    }

    var appearance: NSAppearance? {
        return NSAppearance(named: isDark ? .darkAqua : .aqua)
    }

    static var current: SystemTheme {
        if #available(macOS 10.14, *) {
            let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return SystemTheme(isDark: isDark)
        }
        return SystemTheme(isDark: false)
    }
}

@objcMembers
@objc public class WindowCorner: NSObject {

    @objc public static let defaultRadius: Double = 32.0

    // Store references to effect views for theme updates
    private static var effectViews: [NSVisualEffectView] = []

    // Observer for appearance changes
    private static var appearanceObserver: NSKeyValueObservation?

    // Debug mode flag
    private static var debugMode: Bool = false

    // Setup appearance observer
    private static func setupAppearanceObserver() {
        if appearanceObserver == nil {
            appearanceObserver = NSApp.observe(\.effectiveAppearance, options: [.new, .initial]) {
                _, _ in
                updateAllBordersForCurrentTheme()
            }
        }

        updateAllBordersForCurrentTheme()
    }

    // Update all effect view borders based on current theme
    private static func updateAllBordersForCurrentTheme() {
        let theme = SystemTheme.current

        for effectView in effectViews {
            applyThemeToBorder(effectView: effectView, theme: theme)
        }
    }

    private static func applyThemeToBorder(effectView: NSVisualEffectView, theme: SystemTheme) {
        effectView.appearance = theme.appearance

        if let layer = effectView.layer {
            layer.borderColor = theme.borderColor.cgColor
            layer.borderWidth = theme.borderWidth

            WindowCornerLogger.log(
                "Applied \(theme.isDark ? "dark" : "light") theme border",
                category: WindowCornerLogger.theme
            )
        }
    }

    // Recursive helper function to find WindowCornerEffectView
    private static func findWindowCornerEffectView(
        in view: NSView, maxDepth: Int = 5, currentDepth: Int = 0, debug: Bool = false
    ) -> NSVisualEffectView? {
        // Check if we've reached maximum depth
        if currentDepth >= maxDepth {
            if debug {
                WindowCornerLogger.log(
                    "Reached max depth \(maxDepth) while searching for effect view",
                    category: WindowCornerLogger.debug
                )
            }
            return nil
        }

        // Debug: Print current view info
        if debug {
            let indent = String(repeating: "  ", count: currentDepth)
            let className = String(describing: type(of: view))
            WindowCornerLogger.log(
                "\(indent)Level \(currentDepth): \(className)",
                category: WindowCornerLogger.debug
            )
            if let viewId = view.identifier?.rawValue {
                WindowCornerLogger.log(
                    "\(indent)  Identifier: \(viewId)",
                    category: WindowCornerLogger.debug
                )
            }
        }

        // Check if this view is our effect view
        if let effectView = view as? NSVisualEffectView,
            effectView.identifier?.rawValue == "WindowCornerEffectView"
        {
            if debug {
                WindowCornerLogger.log(
                    "Found WindowCornerEffectView at depth \(currentDepth)",
                    category: WindowCornerLogger.debug
                )
            }
            return effectView
        }

        // Recursively search in subviews
        for subview in view.subviews {
            if let foundView = findWindowCornerEffectView(
                in: subview, maxDepth: maxDepth, currentDepth: currentDepth + 1, debug: debug)
            {
                return foundView
            }
        }

        return nil
    }

    // MARK: - Helper Methods
    private static func configureEffectViewProperties(
        effectView: NSVisualEffectView,
        radius: Double,
        material: VibrancyMaterial,
        state: EffectState
    ) {
        // Set vibrancy material and state
        effectView.material = material.nsValue
        effectView.state = state.nsValue
        effectView.blendingMode = .behindWindow
        effectView.wantsLayer = true

        // Apply system theme
        let theme = SystemTheme.current
        applyThemeToBorder(effectView: effectView, theme: theme)

        // Set corner radius
        if let layer = effectView.layer {
            layer.cornerRadius = CGFloat(radius)
            layer.masksToBounds = true

            if #available(macOS 10.15, *) {
                layer.cornerCurve = .continuous
            }

            layer.borderColor = theme.borderColor.cgColor
            layer.borderWidth = theme.borderWidth
        }

        // Set maskImage as additional safeguard
        if radius > 0 {
            effectView.maskImage = createHighQualityRoundedRectMask(
                size: effectView.bounds.size,
                radius: CGFloat(radius)
            )
        } else {
            effectView.maskImage = nil
        }
    }

    private static func updateExistingEffectView(
        _ effectView: NSVisualEffectView,
        radius: Double,
        material: VibrancyMaterial,
        state: EffectState
    ) -> Bool {
        WindowCornerLogger.log(
            "Found existing WindowCornerEffectView, updating properties",
            category: WindowCornerLogger.vibrancy
        )

        // Update the existing effect view's properties
        if let layer = effectView.layer {
            layer.cornerRadius = CGFloat(radius)
            layer.masksToBounds = true

            if #available(macOS 10.15, *) {
                layer.cornerCurve = .continuous
            }
        }

        // Update material and state
        effectView.material = material.nsValue
        effectView.state = state.nsValue

        WindowCornerLogger.log(
            "Successfully updated existing effect view with radius: \(radius)",
            category: WindowCornerLogger.vibrancy
        )
        return true
    }

    // Create vibrancy effect with rounded corners
    @objc public static func setCornerRadiusWithVibrancy(
        _ viewPointer: UnsafeMutableRawPointer,
        radius: Double,
        vibrancyMaterial: String?,
        effectState: String?
    ) -> Bool {
        let view = Unmanaged<NSView>.fromOpaque(viewPointer).takeUnretainedValue()

        guard let window = view.window else {
            WindowCornerLogger.log(
                "Failed to get window from view", category: WindowCornerLogger.vibrancy,
                type: .error)
            return false
        }

        guard let contentView = window.contentView else {
            WindowCornerLogger.log(
                "Failed to get content view", category: WindowCornerLogger.vibrancy, type: .error)
            return false
        }

        let material = VibrancyMaterial.from(string: vibrancyMaterial)
        let state = EffectState.from(string: effectState)

        // Check if we already have our custom effect view using the recursive search
        if let existingEffectView = findWindowCornerEffectView(in: contentView, debug: debugMode) {
            return updateExistingEffectView(
                existingEffectView, radius: radius, material: material, state: state)
        }

        // If no vibrancy specified, we still need to create NSVisualEffectView for proper corner radius
        if vibrancyMaterial == nil {
            WindowCornerLogger.log(
                "No vibrancy material specified, NSVisualEffectView is required for corner radius",
                category: WindowCornerLogger.vibrancy,
                type: .error
            )
            return false
        }

        // Create our own NSVisualEffectView
        let effectView = NSVisualEffectView(frame: contentView.bounds)
        effectView.identifier = NSUserInterfaceItemIdentifier("WindowCornerEffectView")
        effectView.autoresizingMask = [.width, .height]

        // Configure effect view properties using helper method
        configureEffectViewProperties(
            effectView: effectView,
            radius: radius,
            material: material,
            state: state
        )

        // Find BridgedContentView - this is Electron's main content view
        var bridgedContentView: NSView? = nil
        for subview in contentView.subviews {
            let className = String(describing: type(of: subview))
            WindowCornerLogger.log(
                "Found subview: \(className)", category: WindowCornerLogger.vibrancy)
            if className.contains("BridgedContentView") {
                bridgedContentView = subview
                break
            }
        }

        if let bridgedView = bridgedContentView {
            WindowCornerLogger.log(
                "Found BridgedContentView, inserting NSVisualEffectView",
                category: WindowCornerLogger.vibrancy
            )

            // Save all subviews of BridgedContentView
            let bridgedSubviews = bridgedView.subviews.map { $0 }

            // Add NSVisualEffectView to BridgedContentView as first subview
            bridgedView.addSubview(
                effectView, positioned: .below, relativeTo: bridgedSubviews.first)
            effectView.frame = bridgedView.bounds
            effectView.autoresizingMask = [.width, .height]

            // Move original subviews (WebContentsViewCocoa etc) into NSVisualEffectView
            for subview in bridgedSubviews {
                let className = String(describing: type(of: subview))
                // ViewsCompositorSuperview and WebContentsViewCocoa should be moved into effectView
                if className.contains("ViewsCompositorSuperview")
                    || className.contains("WebContentsView")
                {
                    subview.removeFromSuperview()
                    effectView.addSubview(subview)
                    subview.frame = effectView.bounds
                    subview.autoresizingMask = [.width, .height]
                }
            }
        } else {
            WindowCornerLogger.log(
                "Could not find BridgedContentView, trying alternative approach",
                category: WindowCornerLogger.vibrancy,
                type: .info
            )

            // Fallback: find view containing web content
            var webContentView: NSView? = nil
            for subview in contentView.subviews {
                let className = String(describing: type(of: subview))
                if !className.contains("NSTitlebar") {
                    webContentView = subview
                    break
                }
            }

            if let webView = webContentView {
                // Remove from original parent view
                webView.removeFromSuperview()

                // Add effectView to contentView
                contentView.addSubview(effectView, positioned: .below, relativeTo: nil)
                effectView.frame = contentView.bounds
                effectView.autoresizingMask = [.width, .height]

                // Add web content to effectView
                effectView.addSubview(webView)
                webView.frame = effectView.bounds
                webView.autoresizingMask = [.width, .height]
            } else {
                WindowCornerLogger.log(
                    "Using fallback - replacing contentView",
                    category: WindowCornerLogger.vibrancy,
                    type: .info
                )
                window.contentView = effectView
            }
        }

        // Set window properties
        window.backgroundColor = NSColor.clear
        window.isOpaque = false
        window.hasShadow = true
        window.invalidateShadow()

        // Store reference to effect view for theme updates
        effectViews.append(effectView)

        // Setup appearance observer for theme changes
        setupAppearanceObserver()

        WindowCornerLogger.log(
            "Successfully created vibrancy with corner radius: \(radius)",
            category: WindowCornerLogger.vibrancy
        )
        return true
    }

    // Create high quality rounded rect mask image
    private static func createHighQualityRoundedRectMask(size: NSSize, radius: CGFloat) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()

        // Enable antialiasing
        let context = NSGraphicsContext.current?.cgContext
        context?.setAllowsAntialiasing(true)
        context?.setShouldAntialias(true)

        // Create rounded path
        let rect = NSRect(origin: .zero, size: size)
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

        // Set to black for mask
        NSColor.black.set()
        path.fill()

        image.unlockFocus()

        // Set image capInsets and resizingMode to support window resizing
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch

        return image
    }

    // Get current corner radius
    @objc public static func getCornerRadius(_ viewPointer: UnsafeMutableRawPointer) -> Double {
        let view = Unmanaged<NSView>.fromOpaque(viewPointer).takeUnretainedValue()

        guard let window = view.window,
            let contentView = window.contentView
        else {
            return -1.0
        }

        // Try to find our custom effect view first using recursive search
        if let effectView = findWindowCornerEffectView(in: contentView),
            let layer = effectView.layer
        {
            return Double(layer.cornerRadius)
        }

        // Fallback: Check if contentView itself is an NSVisualEffectView
        if let effectView = contentView as? NSVisualEffectView,
            let layer = effectView.layer
        {
            return Double(layer.cornerRadius)
        }

        // Fallback: Check contentView's layer directly
        if let layer = contentView.layer {
            return Double(layer.cornerRadius)
        }

        return -1.0
    }

    // Enable or disable debug mode
    @objc public static func setDebugMode(_ enabled: Bool) {
        debugMode = enabled
        WindowCornerLogger.log(
            "Debug mode \(enabled ? "enabled" : "disabled")",
            category: WindowCornerLogger.debug
        )
    }

    // Get current debug mode status
    @objc public static func getDebugMode() -> Bool {
        return debugMode
    }

}
