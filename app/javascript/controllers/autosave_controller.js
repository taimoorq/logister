import { Controller } from "@hotwired/stimulus"

const isToggle = (control) => control.type === "checkbox" || control.type === "radio"
const read = (control) => (isToggle(control) ? control.checked : control.value)
const write = (control, value) => {
  if (isToggle(control)) {
    control.checked = value
  } else {
    control.value = value
  }
}

// A switch or a list choice that saves the moment it changes. The control shows
// the new value at once; the server answers with a Turbo Stream that writes
// "Saved" into the row. If the save is refused or never arrives, the control
// goes back to what is saved and the row says so.
export default class extends Controller {
  static targets = ["control", "failure"]
  static values = { status: String }

  connect() {
    this.remember()
  }

  save() {
    this.status?.replaceChildren()
    this.element.requestSubmit()
  }

  begin(event) {
    this.submission = event.detail.formSubmission
    this.element.setAttribute("aria-busy", "true")
  }

  finish(event) {
    // A save that a newer one replaced is cancelled and ends here too; only
    // the latest one decides what the control shows.
    if (event.detail.formSubmission !== this.submission) return

    this.element.removeAttribute("aria-busy")

    if (event.detail.success) {
      this.remember()
      return
    }

    this.restore()
    if (!this.answeredInRow(event.detail.fetchResponse)) this.showFailure()
  }

  remember() {
    this.saved = this.controlTargets.map(read)
  }

  restore() {
    this.controlTargets.forEach((control, index) => write(control, this.saved[index]))
  }

  // A refusal that came back as a Turbo Stream has already written its own
  // message into the row.
  answeredInRow(fetchResponse) {
    const contentType = (fetchResponse && fetchResponse.contentType) || ""
    return contentType.startsWith("text/vnd.turbo-stream.html")
  }

  showFailure() {
    if (this.status && this.hasFailureTarget) {
      this.status.replaceChildren(this.failureTarget.content.cloneNode(true))
    }
  }

  get status() {
    return document.getElementById(this.statusValue)
  }
}
