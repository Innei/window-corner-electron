#!/usr/bin/env node

import { app, BrowserWindow, ipcMain, nativeTheme } from 'electron'
import {
  WindowCorner,
  DEFAULT_RADIUS,
  VibrancyMaterial,
  EffectState,
} from './dist/index.js'

let testWindow = null

// IPC handlers for dynamic configuration
ipcMain.on('apply-window-corner', (event, { radius, vibrancy, effect }) => {
  console.log(
    `\n🔄 Applying settings: ${radius}px, ${vibrancy}, ${effect} on window ${testWindow.id}`,
  )
  if (testWindow) {
    const result = WindowCorner.setCornerRadius(
      testWindow,
      radius,
      vibrancy,
      effect,
    )
    console.log(`   Result: ${result ? '✓' : '✗'} ${result}`)
  }
})

ipcMain.on('theme-changed', (event, theme) => {
  console.log(`\n🎨 Theme changed to: ${theme}`)
  nativeTheme.themeSource = theme === 'dark' ? 'dark' : 'light'
})

async function runTests() {
  console.log('\n🧪 WindowCorner Dynamic Configuration Tool')
  console.log('==========================================')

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
  console.log(`   Default radius: ${DEFAULT_RADIUS}`)
  console.log(
    `   Vibrancy materials: ${Object.keys(VibrancyMaterial).length} available`,
  )
  console.log(`   Effect states: ${Object.keys(EffectState).length} available`)

  // Create a test window
  console.log('\n4. Creating interactive test window...')
  testWindow = new BrowserWindow({
    width: 800,
    height: 700,
    show: false,
    frame: false,
    transparent: true,
    titleBarStyle: 'hiddenInset',
    webPreferences: {
      nodeIntegration: true,
      contextIsolation: false,
    },
  })

  // Load interactive test interface
  testWindow.loadFile('test-ui.html')

  console.log('   ✓ Interactive test window created')

  // Set initial corner radius
  console.log('\n5. Setting initial corner radius...')
  const setResult = WindowCorner.setCornerRadius(
    testWindow,
    24,
    VibrancyMaterial.UNDER_WINDOW_BACKGROUND,
    EffectState.ACTIVE,
  )
  console.log(
    `   Initial corner radius result: ${setResult ? '✓' : '✗'} ${setResult}`,
  )

  // Show window after a brief delay
  setTimeout(() => {
    console.log('\n✅ Interactive test tool ready!')

    // Show window for interactive testing
    testWindow.show()
    testWindow.focus()

    // Handle closing
    testWindow.on('closed', () => {
      console.log('\n👋 Interactive test session ended')
      testWindow = null
      app.quit()
    })
  }, 500)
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
