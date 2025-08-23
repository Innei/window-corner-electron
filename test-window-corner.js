#!/usr/bin/env node

import { app, BrowserWindow } from 'electron'
import { WindowCorner } from './dist/index.js'

async function runTests() {
  console.log('\n🧪 WindowCorner Native Module Tests')
  console.log('=====================================')

  // Basic availability test
  console.log('\n1. Testing module availability...')
  const isAvailable = WindowCorner.isAvailable()
  console.log(`   Module available: ${isAvailable ? '✓' : '✗'} ${isAvailable}`)

  if (!isAvailable) {
    console.log('   ⚠️  Tests skipped - module not available on this platform')
    return
  }

  // Debug mode tests
  console.log('\n2. Testing debug mode...')
  WindowCorner.setDebugMode(true)
  const debugMode = WindowCorner.getDebugMode()
  console.log(`   Debug mode enabled: ${debugMode ? '✓' : '✗'} ${debugMode}`)

  // Constants test
  console.log('\n3. Testing constants...')
  console.log(`   Default radius: ${WindowCorner.DEFAULT_RADIUS}`)
  console.log(
    `   Vibrancy materials: ${
      Object.keys(WindowCorner.VibrancyMaterial).length
    } available`,
  )
  console.log(
    `   Effect states: ${
      Object.keys(WindowCorner.EffectState).length
    } available`,
  )

  // Create a test window
  console.log('\n4. Creating test window...')
  const win = new BrowserWindow({
    width: 800,
    height: 600,
    show: false,

    frame: false,
    transparent: true,
    titleBarStyle: 'hiddenInset',

    webPreferences: {
      nodeIntegration: true,
      contextIsolation: false,
    },
  })

  // Load a simple HTML page
  win.loadURL(
    'data:text/html,<html style="-webkit-app-region: drag;"><body><h1 style="text-align:center;margin-top:200px;font-family:system-ui;">WindowCorner Test Window</h1><p style="text-align:center">Check the window corners for rounded edges!</p></body></html>',
  )

  console.log('   ✓ Test window created')

  // Test corner radius setting
  console.log('\n5. Testing corner radius setting...')
  const setResult = WindowCorner.setCornerRadius(
    win,
    24,
    WindowCorner.VibrancyMaterial.UNDER_WINDOW_BACKGROUND,
    WindowCorner.EffectState.ACTIVE,
  )
  console.log(
    `   Set corner radius result: ${setResult ? '✓' : '✗'} ${setResult}`,
  )

  // Wait a moment and test getting corner radius
  setTimeout(() => {
    console.log('\n6. Testing corner radius getting...')
    const currentRadius = WindowCorner.getCornerRadius(win)
    console.log(
      `   Current radius: ${currentRadius >= 0 ? '✓' : '✗'} ${currentRadius}`,
    )

    // Test border adjustment
    console.log('\n7. Testing border adjustment...')
    const borderResult = WindowCorner.adjustBorderProperties(
      win,
      1.5,
      1,
      1,
      1,
      0.3,
    )
    console.log(
      `   Border adjustment result: ${
        borderResult ? '✓' : '✗'
      } ${borderResult}`,
    )

    console.log('\n✅ Tests completed!')
    console.log('\n📖 Visual Verification:')
    console.log('   - Check that the window has rounded corners (24px radius)')
    console.log(
      '   - Check that there is a subtle white border around the window',
    )
    console.log('   - The window should have a vibrancy effect background')
    console.log('\n💡 Press any key to close...')

    // Show window for visual verification
    win.show()
    win.focus()

    // Handle closing
    win.on('closed', () => {
      console.log('Window closed')
      app.quit()
    })

    // Close on any keyboard input (only in terminal environment)
    if (process.stdin.isTTY) {
      try {
        process.stdin.setRawMode(true)
        process.stdin.resume()
        process.stdin.on('data', () => {
          win.close()
        })
      } catch {
        console.log('Note: Keyboard input not available in this environment')
      }
    }
  }, 1000)
}

// Run tests when Electron is ready
app.whenReady().then(runTests).catch(console.error)

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') {
    app.quit()
  }
})

app.on('activate', () => {
  // On macOS it's common to re-create a window in the app when the
  // dock icon is clicked and there are no other windows open
  if (BrowserWindow.getAllWindows().length === 0) {
    runTests()
  }
})
