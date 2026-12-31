import { Controller } from "@hotwired/stimulus"

// The cost beside a choice of how long data is kept: picking another period
// asks the server what it would remove, and names the button after the choice.
export default class extends Controller {
  static targets = ["frame", "submit"]
  static values = { url: String }

  pick(event) {
    const { value, dataset } = event.target
    const url = new URL(this.urlValue, window.location.href)
    url.searchParams.set("days", value)

    this.frameTarget.src = url.toString()
    if (dataset.button) this.submitTarget.textContent = dataset.button
  }
}
