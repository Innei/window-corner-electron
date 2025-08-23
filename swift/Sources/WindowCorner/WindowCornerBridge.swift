import Foundation
import Cocoa

// C bridge functions for WindowCorner
@_cdecl("window_corner_init")
public func window_corner_init() -> Bool {
    return true
}

@_cdecl("window_corner_set_radius_with_vibrancy")
public func window_corner_set_radius_with_vibrancy(window_id_pointer: UnsafeRawPointer,
                                                  radius: Double,
                                                  vibrancy_material: UnsafePointer<CChar>?,
                                                  effect_state: UnsafePointer<CChar>?) -> Bool {
    // Extract window ID from the pointer
    let windowId = window_id_pointer.load(as: UInt64.self)
    
    // Find the window with the given ID
    guard let window = findWindowById(windowId),
          let contentView = window.contentView else {
        print("WindowCorner: Could not find window with ID \(windowId)")
        return false
    }
    
    let materialString: String? = vibrancy_material != nil ? String(cString: vibrancy_material!) : nil
    let stateString: String? = effect_state != nil ? String(cString: effect_state!) : nil
    
    // Create a managed pointer for the content view
    let viewPointer = Unmanaged.passUnretained(contentView).toOpaque()
    
    return WindowCorner.setCornerRadiusWithVibrancy(
        viewPointer,
        radius: radius,
        vibrancyMaterial: materialString,
        effectState: stateString
    )
}

@_cdecl("window_corner_get_radius")
public func window_corner_get_radius(window_id_pointer: UnsafeRawPointer) -> Double {
    // Extract window ID from the pointer
    let windowId = window_id_pointer.load(as: UInt64.self)
    
    // Find the window with the given ID
    guard let window = findWindowById(windowId),
          let contentView = window.contentView else {
        print("WindowCorner: Could not find window with ID \(windowId)")
        return -1.0
    }
    
    // Create a managed pointer for the content view
    let viewPointer = Unmanaged.passUnretained(contentView).toOpaque()
    
    return WindowCorner.getCornerRadius(viewPointer)
}

@_cdecl("window_corner_set_debug_mode")
public func window_corner_set_debug_mode(enabled: Bool) {
    WindowCorner.setDebugMode(enabled)
}

@_cdecl("window_corner_get_debug_mode")
public func window_corner_get_debug_mode() -> Bool {
    return WindowCorner.getDebugMode()
}

@_cdecl("window_corner_adjust_border_properties")
public func window_corner_adjust_border_properties(window_id_pointer: UnsafeRawPointer,
                                                  border_width: Double,
                                                  border_color_red: Double,
                                                  border_color_green: Double,
                                                  border_color_blue: Double,
                                                  border_color_alpha: Double) -> Bool {
    // Extract window ID from the pointer
    let windowId = window_id_pointer.load(as: UInt64.self)
    
    // Find the window with the given ID
    guard let window = findWindowById(windowId),
          let contentView = window.contentView else {
        print("WindowCorner: Could not find window with ID \(windowId)")
        return false
    }
    
    // Create a managed pointer for the content view
    let viewPointer = Unmanaged.passUnretained(contentView).toOpaque()
    
    return WindowCorner.adjustBorderProperties(
        viewPointer,
        borderWidth: border_width,
        borderColorRed: border_color_red,
        borderColorGreen: border_color_green,
        borderColorBlue: border_color_blue,
        borderColorAlpha: border_color_alpha
    )
}

// Helper function to find a window by a pseudo-ID
// Since we can't reliably map Electron window IDs to NSWindows,
// we'll use a more robust approach
private func findWindowById(_ windowId: UInt64) -> NSWindow? {
    let windows = NSApplication.shared.windows
    
    // Debug: Print all windows
    print("WindowCorner: Searching among \(windows.count) windows for ID \(windowId)")
    for (index, window) in windows.enumerated() {
        print("WindowCorner: Window \(index): \(window.className), visible: \(window.isVisible), canBecomeKey: \(window.canBecomeKey), isSheet: \(window.isSheet), level: \(window.level.rawValue)")
    }
    
    // Strategy 1: Simply use the first visible window
    for window in windows {
        if window.isVisible {
            print("WindowCorner: Using first visible window - \(window.className)")
            return window
        }
    }
    
    // Strategy 2: Use any window
    if let firstWindow = windows.first {
        print("WindowCorner: Using first window (may not be visible) - \(firstWindow.className)")
        return firstWindow
    }
    
    print("WindowCorner: No windows found at all")
    return nil
}