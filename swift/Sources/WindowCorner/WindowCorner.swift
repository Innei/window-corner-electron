import Cocoa
import Foundation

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
            appearanceObserver = NSApp.observe(\.effectiveAppearance, options: [.new, .initial]) { _, _ in
                updateAllBordersForCurrentTheme()
            }
        }
    }
    
    // Update all effect view borders based on current theme
    private static func updateAllBordersForCurrentTheme() {
        if #available(macOS 10.14, *) {
            let isDarkMode = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            
            for effectView in effectViews {
                if let layer = effectView.layer {
                    // border dark, white: 1, alpha: 0.2, width: 1
                    // border light, white: 0, alpha: 0.2, width: 0.5
                    // Update appearance
                    if isDarkMode {
                        effectView.appearance = NSAppearance(named: .darkAqua)
                        // White border for dark mode
                        layer.borderColor = NSColor(white: 1.0, alpha: 0.2).cgColor
                        layer.borderWidth = 1
                        print("WindowCorner: Updated to dark mode with white border")
                    } else {
                        effectView.appearance = NSAppearance(named: .aqua)
                        // Black border for light mode
                        layer.borderColor = NSColor(white: 0.0, alpha: 0.2).cgColor
                        layer.borderWidth = 0.5
                        print("WindowCorner: Updated to light mode with black border")
                    }
                }
            }
        }
    }
    
    // Recursive helper function to find WindowCornerEffectView
    private static func findWindowCornerEffectView(in view: NSView, maxDepth: Int = 5, currentDepth: Int = 0, debug: Bool = false) -> NSVisualEffectView? {
        // Check if we've reached maximum depth
        if currentDepth >= maxDepth {
            if debug {
                print("WindowCorner: Reached max depth \(maxDepth) while searching for effect view")
            }
            return nil
        }
        
        // Debug: Print current view info
        if debug {
            let indent = String(repeating: "  ", count: currentDepth)
            let className = String(describing: type(of: view))
            print("\(indent)Level \(currentDepth): \(className)")
            if let viewId = view.identifier?.rawValue {
                print("\(indent)  Identifier: \(viewId)")
            }
        }
        
        // Check if this view is our effect view
        if let effectView = view as? NSVisualEffectView,
           effectView.identifier?.rawValue == "WindowCornerEffectView" {
            if debug {
                print("WindowCorner: Found WindowCornerEffectView at depth \(currentDepth)")
            }
            return effectView
        }
        
        // Recursively search in subviews
        for subview in view.subviews {
            if let foundView = findWindowCornerEffectView(in: subview, maxDepth: maxDepth, currentDepth: currentDepth + 1, debug: debug) {
                return foundView
            }
        }
        
        return nil
    }
    
    // Create vibrancy effect with rounded corners
    @objc public static func setCornerRadiusWithVibrancy(_ viewPointer: UnsafeMutableRawPointer, 
                                                         radius: Double,
                                                         vibrancyMaterial: String?,
                                                         effectState: String?) -> Bool {
        let view = Unmanaged<NSView>.fromOpaque(viewPointer).takeUnretainedValue()
        
        guard let window = view.window else {
            print("WindowCorner: Failed to get window from view")
            return false
        }
        
        guard let contentView = window.contentView else {
            print("WindowCorner: Failed to get content view")
            return false
        }
        
        // Check if we already have our custom effect view using the recursive search
        if let existingEffectView = findWindowCornerEffectView(in: contentView, debug: debugMode) {
            print("WindowCorner: Found existing WindowCornerEffectView, updating its properties")
            
            // Update the existing effect view's properties
            if let layer = existingEffectView.layer {
                layer.cornerRadius = CGFloat(radius)
                layer.masksToBounds = true
                
                if #available(macOS 10.15, *) {
                    layer.cornerCurve = .continuous
                }
            }
            
            // Update vibrancy material if specified
            if let materialString = vibrancyMaterial {
                switch materialString {
                case "titlebar":
                    existingEffectView.material = .titlebar
                case "selection":
                    existingEffectView.material = .selection
                case "menu":
                    existingEffectView.material = .menu
                case "popover":
                    existingEffectView.material = .popover
                case "sidebar":
                    existingEffectView.material = .sidebar
                case "header-view":
                    existingEffectView.material = .headerView
                case "sheet":
                    existingEffectView.material = .sheet
                case "window-background":
                    existingEffectView.material = .windowBackground
                case "hudWindow":
                    existingEffectView.material = .hudWindow
                case "full-screen-ui":
                    existingEffectView.material = .fullScreenUI
                case "tool-tip":
                    existingEffectView.material = .toolTip
                case "content-background":
                    existingEffectView.material = .contentBackground
                case "under-window-background", "under-window":
                    existingEffectView.material = .underWindowBackground
                default:
                    existingEffectView.material = .underWindowBackground
                }
            }
            
            // Update effect state if specified
            if let stateString = effectState {
                switch stateString {
                case "active":
                    existingEffectView.state = .active
                case "inactive":
                    existingEffectView.state = .inactive
                case "followsWindowActiveState":
                    existingEffectView.state = .followsWindowActiveState
                default:
                    existingEffectView.state = .active
                }
            }
            
            print("WindowCorner: Successfully updated existing effect view with radius: \(radius)")
            return true
        }
        
        // If no vibrancy specified, we still need to create NSVisualEffectView for proper corner radius
        if vibrancyMaterial == nil {
            print("WindowCorner: No vibrancy material specified, NSVisualEffectView is required for corner radius")
            return false
        }
        
        // Create our own NSVisualEffectView
        let effectView = NSVisualEffectView(frame: contentView.bounds)
        effectView.identifier = NSUserInterfaceItemIdentifier("WindowCornerEffectView")
        effectView.autoresizingMask = [.width, .height]
        
        // Set vibrancy material
        if let materialString = vibrancyMaterial {
            switch materialString {
            case "titlebar":
                effectView.material = .titlebar
            case "selection":
                effectView.material = .selection
            case "menu":
                effectView.material = .menu
            case "popover":
                effectView.material = .popover
            case "sidebar":
                effectView.material = .sidebar
            case "header-view":
                effectView.material = .headerView
            case "sheet":
                effectView.material = .sheet
            case "window-background":
                effectView.material = .windowBackground
            case "hudWindow":
                effectView.material = .hudWindow
            case "full-screen-ui":
                effectView.material = .fullScreenUI
            case "tool-tip":
                effectView.material = .toolTip
            case "content-background":
                effectView.material = .contentBackground
            case "under-window-background", "under-window":
                effectView.material = .underWindowBackground
            default:
                effectView.material = .underWindowBackground
            }
        } else {
            effectView.material = .underWindowBackground
        }
        
        // Set visual effect state
        if let stateString = effectState {
            switch stateString {
            case "active":
                effectView.state = .active
            case "inactive":
                effectView.state = .inactive
            case "followsWindowActiveState":
                effectView.state = .followsWindowActiveState
            default:
                effectView.state = .active
            }
        } else {
            effectView.state = .active
        }
        
        // Set blending mode - this is key for vibrancy to work
        effectView.blendingMode = .behindWindow
        effectView.wantsLayer = true
        
        // Explicitly set appearance to nil to inherit system theme
        // This is crucial for correct border color in dark/light mode
        effectView.appearance = nil
        
        // Check if system is in dark mode and adjust accordingly
        if #available(macOS 10.14, *) {
            let isDarkMode = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            
            // Force the correct appearance based on system theme
            if isDarkMode {
                // In dark mode, explicitly set dark appearance
                effectView.appearance = NSAppearance(named: .darkAqua)
                print("WindowCorner: System is in dark mode, setting darkAqua appearance")
            } else {
                // In light mode, explicitly set light appearance
                effectView.appearance = NSAppearance(named: .aqua)
                print("WindowCorner: System is in light mode, setting aqua appearance")
            }
        }
        
        // Set corner radius - important to set during creation
        if let layer = effectView.layer {
            layer.cornerRadius = CGFloat(radius)
            layer.masksToBounds = true
            
            if #available(macOS 10.15, *) {
                layer.cornerCurve = .continuous
            }
            
            // Add manual border based on system theme
            if #available(macOS 10.14, *) {
                let isDarkMode = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                
                // Set border color based on theme
                if isDarkMode {
                    // White border for dark mode
                    layer.borderColor = NSColor(white: 1.0, alpha: 0.2).cgColor
                    layer.borderWidth = 1
                    print("WindowCorner: Applied white border for dark mode")
                } else {
                    // Black border for light mode
                    layer.borderColor = NSColor(white: 0.0, alpha: 0.2).cgColor
                    layer.borderWidth = 0.5
                    print("WindowCorner: Applied black border for light mode")
                }
            }
        }
        
        // Set maskImage as additional safeguard
        effectView.maskImage = createHighQualityRoundedRectMask(
            size: effectView.bounds.size,
            radius: CGFloat(radius)
        )
        
        // Find BridgedContentView - this is Electron's main content view
        var bridgedContentView: NSView? = nil
        for subview in contentView.subviews {
            let className = String(describing: type(of: subview))
            print("WindowCorner: Found subview: \(className)")
            if className.contains("BridgedContentView") {
                bridgedContentView = subview
                break
            }
        }
        
        if let bridgedView = bridgedContentView {
            print("WindowCorner: Found BridgedContentView, inserting NSVisualEffectView")
            
            // Save all subviews of BridgedContentView
            let bridgedSubviews = bridgedView.subviews.map { $0 }
            
            // Add NSVisualEffectView to BridgedContentView as first subview
            bridgedView.addSubview(effectView, positioned: .below, relativeTo: bridgedSubviews.first)
            effectView.frame = bridgedView.bounds
            effectView.autoresizingMask = [.width, .height]
            
            // Move original subviews (WebContentsViewCocoa etc) into NSVisualEffectView
            for subview in bridgedSubviews {
                let className = String(describing: type(of: subview))
                // ViewsCompositorSuperview and WebContentsViewCocoa should be moved into effectView
                if className.contains("ViewsCompositorSuperview") || className.contains("WebContentsView") {
                    subview.removeFromSuperview()
                    effectView.addSubview(subview)
                    subview.frame = effectView.bounds
                    subview.autoresizingMask = [.width, .height]
                }
            }
        } else {
            print("WindowCorner: Could not find BridgedContentView, trying alternative approach")
            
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
                print("WindowCorner: Using fallback - replacing contentView")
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
        
        print("WindowCorner: Successfully created vibrancy with corner radius")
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
              let contentView = window.contentView else {
            return -1.0
        }
        
        // Try to find our custom effect view first using recursive search
        if let effectView = findWindowCornerEffectView(in: contentView),
           let layer = effectView.layer {
            return Double(layer.cornerRadius)
        }
        
        // Fallback: Check if contentView itself is an NSVisualEffectView
        if let effectView = contentView as? NSVisualEffectView,
           let layer = effectView.layer {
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
        print("WindowCorner: Debug mode \(enabled ? "enabled" : "disabled")")
    }
    
    // Get current debug mode status
    @objc public static func getDebugMode() -> Bool {
        return debugMode
    }
    
    // Adjust border properties of the effect view layer
    @objc public static func adjustBorderProperties(_ viewPointer: UnsafeMutableRawPointer,
                                                   borderWidth: Double,
                                                   borderColorRed: Double,
                                                   borderColorGreen: Double,
                                                   borderColorBlue: Double,
                                                   borderColorAlpha: Double) -> Bool {
        let view = Unmanaged<NSView>.fromOpaque(viewPointer).takeUnretainedValue()
        
        guard let window = view.window else {
            print("WindowCorner: Failed to get window from view for border adjustment")
            return false
        }
        
        guard let contentView = window.contentView else {
            print("WindowCorner: Failed to get content view for border adjustment")
            return false
        }
        
        // Use recursive function to find the effect view (max 5 levels deep)
        guard let effectView = findWindowCornerEffectView(in: contentView, debug: debugMode),
              let layer = effectView.layer else {
            print("WindowCorner: Could not find effect view for border adjustment")
            if debugMode {
                print("WindowCorner: View hierarchy search failed. Enable debug mode to see the view tree.")
            }
            return false
        }
        
        // Create NSColor from the provided RGBA values
        let borderColor = NSColor(red: CGFloat(borderColorRed),
                                 green: CGFloat(borderColorGreen),
                                 blue: CGFloat(borderColorBlue),
                                 alpha: CGFloat(borderColorAlpha))
        
        // Apply the border properties
        layer.borderColor = borderColor.cgColor
        layer.borderWidth = CGFloat(borderWidth)
        
        print("WindowCorner: Successfully adjusted border - width: \(borderWidth), color: RGBA(\(borderColorRed), \(borderColorGreen), \(borderColorBlue), \(borderColorAlpha))")
        return true
    }
}