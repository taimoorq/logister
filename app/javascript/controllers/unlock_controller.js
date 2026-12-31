import { Controller } from "@hotwired/stimulus"

// Keeps a task's button locked until the phrase is typed, by the same rule the
// server checks it with. Without JavaScript the button is simply never locked.
export default class extends Controller {
  static targets = ["phrase", "button"]
  static values = { phrase: String }

  connect() {
    this.check()
  }

  check() {
    this.buttonTarget.disabled = this.phraseTarget.value.trim() !== this.phraseValue
  }
}
