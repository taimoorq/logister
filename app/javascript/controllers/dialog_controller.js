import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Opens a <dialog> as a modal and answers true when its confirm button closed
// it, false for the other button, Escape or the backdrop. Keyboard focus moves
// into the dialog when it opens and back to whatever opened it when it closes.
export function askDialog(dialog) {
  if (dialog.open) return Promise.resolve(false)

  const opener = document.activeElement

  // The browser reports a close on its next frame. Asked again before that, the
  // earlier question gets its answer now, so the late report can't answer this one.
  dialog.dispatchEvent(new Event("close"))

  return new Promise((resolve) => {
    const closed = () => {
      if (dialog.open) return

      dialog.removeEventListener("close", closed)
      returnFocus(opener)
      resolve(dialog.returnValue === "confirm")
    }

    dialog.addEventListener("close", closed)
    dialog.returnValue = ""
    dialog.showModal()
  })
}

// The browser gives focus back itself as the dialog closes, and reports the
// close a moment later. By then focus may be in a field someone went on to, so
// it is only moved when it was left nowhere.
function returnFocus(opener) {
  if (document.activeElement && document.activeElement !== document.body) return

  if (opener && opener.isConnected && typeof opener.focus === "function") opener.focus()
}

// Turbo asks this before it submits a form that carries data-turbo-confirm. A
// form that also names a dialog (data-confirm-dialog="its-id") is asked through
// that dialog; every other form keeps the browser's own confirm.
function confirmSubmission(message, form, submitter) {
  const id = (submitter && submitter.dataset.confirmDialog) || (form && form.dataset.confirmDialog)
  const dialog = id ? document.getElementById(id) : null

  if (dialog && typeof dialog.showModal === "function") return askDialog(dialog)
  return Promise.resolve(window.confirm(message))
}

const normalize = (text) => text.trim().toLowerCase()

// A removal's dialog: two buttons, an optional phrase that has to be typed
// before the confirm button works, and Escape or a click outside to cancel.
export default class extends Controller {
  static targets = ["phrase", "confirm", "cancel"]
  static values = { phrase: String }

  static afterLoad() {
    Turbo.config.forms.confirm = confirmSubmission
  }

  confirm() {
    if (this.ready) this.element.close("confirm")
  }

  cancel() {
    this.element.close("cancel")
  }

  confirmWhenReady(event) {
    event.preventDefault()
    this.confirm()
  }

  check() {
    if (this.hasConfirmTarget && this.phraseValue) this.confirmTarget.disabled = !this.ready
  }

  // The dialog element itself is only hit by clicks on the backdrop around its
  // panel. Both ends of the click have to land there, so a drag that starts on
  // the panel's text does not close it.
  press(event) {
    this.pressedBackdrop = event.target === this.element
  }

  backdrop(event) {
    if (this.pressedBackdrop && event.target === this.element) this.cancel()
    this.pressedBackdrop = false
  }

  closed() {
    if (this.hasPhraseTarget) this.phraseTarget.value = ""
    this.check()
  }

  // Before Turbo caches the page, so Back never restores an open dialog.
  dismiss() {
    if (this.element.open) this.cancel()
  }

  get ready() {
    if (!this.phraseValue) return true

    return this.hasPhraseTarget && normalize(this.phraseTarget.value) === normalize(this.phraseValue)
  }
}
