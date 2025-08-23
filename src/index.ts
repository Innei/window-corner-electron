import path from 'node:path'
import os from 'node:os'
import { fileURLToPath } from 'node:url'
import { createRequire } from 'node:module'

// Get __dirname equivalent for ES modules
const __filename = fileURLToPath(import.meta.url)
const __dirname = path.dirname(__filename)
const require = createRequire(import.meta.url)

// Define types for better type safety
export type VibrancyMaterial =
  | 'titlebar'
  | 'selection'
  | 'menu'
  | 'popover'
  | 'sidebar'
  | 'header-view'
  | 'sheet'
  | 'window-background'
  | 'hudWindow'
  | 'full-screen-ui'
  | 'tool-tip'
  | 'content-background'
  | 'under-window-background'

export type EffectState = 'active' | 'inactive' | 'followsWindowActiveState'

export interface BrowserWindow {
  id?: number
  webContents?: {
    id: number
  }
  getBounds(): { x: number; y: number; width: number; height: number }
  constructor: { name: string }
}

interface NativeModule {
  setCornerRadiusWithVibrancy(
    viewPointer: Buffer,
    radius: number,
    vibrancyMaterial: VibrancyMaterial,
    effectState: EffectState,
  ): boolean
  getCornerRadius(viewPointer: Buffer): number
  setDebugMode(enabled: boolean): void
  getDebugMode(): boolean
  adjustBorderProperties(
    viewPointer: Buffer,
    borderWidth: number,
    r: number,
    g: number,
    b: number,
    a: number,
  ): boolean
}

let nativeModule: NativeModule | null = null

// Initialize native module
function initNativeModule(): NativeModule {
  try {
    // Try to load the native module
    const modulePath = path.join(
      __dirname,
      '..',
      'build',
      'Release',
      'window_corner_native.node',
    )
    // Use require for native modules as they don't support ES import
    return require(modulePath)
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error)
    console.warn('WindowCorner native module not available:', errorMessage)

    // Fallback: create mock implementation for non-macOS platforms
    return {
      setCornerRadiusWithVibrancy: () => false,
      getCornerRadius: () => -1,
      setDebugMode: () => {},
      getDebugMode: () => false,
      adjustBorderProperties: () => false,
    }
  }
}

// Initialize on module load
nativeModule = initNativeModule()

// Helper to get the native content view from a BrowserWindow
function getContentViewPointer(browserWindow: BrowserWindow): Buffer {
  if (!browserWindow || browserWindow.constructor.name !== 'BrowserWindow') {
    throw new Error('Invalid BrowserWindow object')
  }

  try {
    // Try multiple approaches to get a unique window identifier
    let windowId = 0

    // Method 1: Try to get window ID as number
    if (typeof browserWindow.id === 'number') {
      windowId = browserWindow.id
    }
    // Method 2: Try webContents ID
    else if (
      browserWindow.webContents &&
      typeof browserWindow.webContents.id === 'number'
    ) {
      windowId = browserWindow.webContents.id
    }
    // Method 3: Use a hash based on window properties
    else {
      // Create a pseudo-ID based on window properties
      const bounds = browserWindow.getBounds()
      windowId = (bounds.x + bounds.y + bounds.width + bounds.height) % 65536
    }

    const buffer = Buffer.alloc(8)
    buffer.writeBigUInt64LE(BigInt(windowId), 0)
    return buffer
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error)
    throw new Error(`Unable to create view pointer: ${errorMessage}`)
  }
}

// Enhanced API with better error handling and defaults
export interface WindowCornerAPI {
  /**
   * Set corner radius with vibrancy effect
   * @param view - Electron BrowserWindow or view
   * @param radius - Corner radius in pixels (default: 32)
   * @param vibrancyMaterial - Vibrancy material (default: 'under-window-background')
   * @param effectState - Effect state (default: 'active')
   * @returns Success status
   */
  setCornerRadius(
    view: BrowserWindow,
    radius?: number,
    vibrancyMaterial?: VibrancyMaterial,
    effectState?: EffectState,
  ): boolean

  /**
   * Get current corner radius
   * @param view - Electron BrowserWindow or view
   * @returns Current corner radius (-1 if not set or error)
   */
  getCornerRadius(view: BrowserWindow): number

  /**
   * Set debug mode for detailed logging
   * @param enabled - Enable or disable debug mode
   */
  setDebugMode(enabled: boolean): void

  /**
   * Get current debug mode status
   * @returns Debug mode status
   */
  getDebugMode(): boolean

  /**
   * Adjust border properties
   * @param view - Electron BrowserWindow or view
   * @param borderWidth - Border width in pixels
   * @param r - Red component (0-1)
   * @param g - Green component (0-1)
   * @param b - Blue component (0-1)
   * @param a - Alpha component (0-1)
   * @returns Success status
   */
  adjustBorderProperties(
    view: BrowserWindow,
    borderWidth: number,
    r: number,
    g: number,
    b: number,
    a: number,
  ): boolean

  /**
   * Check if the native module is available
   * @returns Availability status
   */
  isAvailable(): boolean

  // Constants
  readonly DEFAULT_RADIUS: number
  readonly VibrancyMaterial: Record<string, VibrancyMaterial>
  readonly EffectState: Record<string, EffectState>
}

export const WindowCorner: WindowCornerAPI = {
  /**
   * Set corner radius with vibrancy effect
   */
  setCornerRadius(
    view: BrowserWindow,
    radius = 32,
    vibrancyMaterial: VibrancyMaterial = 'under-window-background',
    effectState: EffectState = 'active',
  ): boolean {
    if (os.platform() !== 'darwin') {
      console.log('WindowCorner: Corner radius is only supported on macOS')
      return false
    }

    if (!nativeModule) {
      console.error('WindowCorner: Native module not available')
      return false
    }

    try {
      const viewPointer = getContentViewPointer(view)
      return nativeModule.setCornerRadiusWithVibrancy(
        viewPointer,
        radius,
        vibrancyMaterial,
        effectState,
      )
    } catch (error) {
      const errorMessage =
        error instanceof Error ? error.message : String(error)
      console.error('WindowCorner: Failed to set corner radius:', errorMessage)
      return false
    }
  },

  /**
   * Get current corner radius
   */
  getCornerRadius(view: BrowserWindow): number {
    if (os.platform() !== 'darwin') {
      return -1
    }

    if (!nativeModule) {
      return -1
    }

    try {
      const viewPointer = getContentViewPointer(view)
      return nativeModule.getCornerRadius(viewPointer)
    } catch (error) {
      const errorMessage =
        error instanceof Error ? error.message : String(error)
      console.error('WindowCorner: Failed to get corner radius:', errorMessage)
      return -1
    }
  },

  /**
   * Set debug mode for detailed logging
   */
  setDebugMode(enabled: boolean): void {
    if (os.platform() !== 'darwin') {
      return
    }

    if (!nativeModule) {
      return
    }

    nativeModule.setDebugMode(enabled)
  },

  /**
   * Get current debug mode status
   */
  getDebugMode(): boolean {
    if (os.platform() !== 'darwin') {
      return false
    }

    if (!nativeModule) {
      return false
    }

    return nativeModule.getDebugMode()
  },

  /**
   * Adjust border properties
   */
  adjustBorderProperties(
    view: BrowserWindow,
    borderWidth: number,
    r: number,
    g: number,
    b: number,
    a: number,
  ): boolean {
    if (os.platform() !== 'darwin') {
      return false
    }

    if (!nativeModule) {
      return false
    }

    try {
      const viewPointer = getContentViewPointer(view)
      return nativeModule.adjustBorderProperties(
        viewPointer,
        borderWidth,
        r,
        g,
        b,
        a,
      )
    } catch (error) {
      const errorMessage =
        error instanceof Error ? error.message : String(error)
      console.error(
        'WindowCorner: Failed to adjust border properties:',
        errorMessage,
      )
      return false
    }
  },

  /**
   * Check if the native module is available
   */
  isAvailable(): boolean {
    return os.platform() === 'darwin' && nativeModule !== null
  },

  // Constants
  DEFAULT_RADIUS: 32,

  // Vibrancy materials
  VibrancyMaterial: {
    TITLEBAR: 'titlebar',
    SELECTION: 'selection',
    MENU: 'menu',
    POPOVER: 'popover',
    SIDEBAR: 'sidebar',
    HEADER_VIEW: 'header-view',
    SHEET: 'sheet',
    WINDOW_BACKGROUND: 'window-background',
    HUD_WINDOW: 'hudWindow',
    FULL_SCREEN_UI: 'full-screen-ui',
    TOOL_TIP: 'tool-tip',
    CONTENT_BACKGROUND: 'content-background',
    UNDER_WINDOW_BACKGROUND: 'under-window-background',
  } as const,

  // Effect states
  EffectState: {
    ACTIVE: 'active',
    INACTIVE: 'inactive',
    FOLLOWS_WINDOW_ACTIVE_STATE: 'followsWindowActiveState',
  } as const,
}
