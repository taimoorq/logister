import { Controller } from "@hotwired/stimulus"

const normalize = (address) => address.trim().toLowerCase()

// Asks for the current password only while the email field holds something other
// than the saved address, because an email change is the only edit that needs it.
export default class extends Controller {
  static targets = ["email", "confirmation"]
  static values = { saved: String }

  connect() {
    this.check()
  }

  check() {
    const changed = normalize(this.emailTarget.value) !== normalize(this.savedValue)

    this.confirmationTarget.hidden = !changed
    if (!changed) this.confirmationTarget.querySelectorAll("input").forEach((input) => { input.value = "" })
  }

  // A form fires reset before its fields go back to what is saved.
  afterReset(event) {
    if (event.target.contains(this.element)) setTimeout(() => this.check())
  }
}
