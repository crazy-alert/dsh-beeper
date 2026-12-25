/**
 * Beeper — PC speaker alerts for DeepSeek Harness.
 *
 * Listens to the two Host waterfalls that represent human decisions and plays a
 * short tone through the motherboard PC speaker:
 *
 *   - approval/request        a tool or sandbox policy needs approval
 *   - user-questions/request  the agent asks a structured question
 *
 * Listeners are prepended so they run before the Remote Event bridge that
 * carries the prompt to the UI. The beep is spawned asynchronously and never
 * delays or changes the prompt.
 */
import { spawn } from 'node:child_process'
import { fileURLToPath } from 'node:url'

export const name = 'beeper'

const script = fileURLToPath(new URL('./pcspk.py', import.meta.url))

export function apply(ctx, config = {}) {
  config = config ?? {}
  const python = config.python || 'python'
  const debounceMs = Number.isFinite(config.debounceMs) ? config.debounceMs : 700
  const approvals = config.approvals !== false
  const questions = config.questions !== false

  let lastBeep = 0
  let usePathPython = python === 'python'

  function warn(message) {
    try { ctx.logger?.warn?.(message) } catch { /* a log failure must never break a prompt */ }
  }

  if (process.platform !== 'win32') {
    warn('beeper: PC speaker alerts are only supported on Windows; plugin is inactive')
    return
  }

  function launch(command, onError) {
    let child
    try {
      child = spawn(command, [script, 'notify'], {
        detached: true,
        stdio: 'ignore',
        windowsHide: true,
      })
    } catch (error) {
      onError(error)
      return
    }
    child.once('error', onError)
    child.unref()
  }

  function beep() {
    const now = Date.now()
    if (now - lastBeep < debounceMs) return
    lastBeep = now

    const command = usePathPython ? 'python' : python
    launch(command, (error) => {
      if (error?.code === 'ENOENT' && !usePathPython) {
        usePathPython = true
        launch('python', (nextError) => {
          if (nextError) warn(`beeper: cannot start python: ${nextError.message}`)
        })
        return
      }
      if (error) warn(`beeper: cannot start python: ${error.message}`)
    })
  }

  if (approvals) {
    ctx.on('approval/request', (_request, next) => {
      beep()
      return next()
    }, { prepend: true })
  }

  if (questions) {
    ctx.on('user-questions/request', (_request, next) => {
      beep()
      return next()
    }, { prepend: true })
  }
}
