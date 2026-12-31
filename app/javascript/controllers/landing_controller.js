import { Controller } from "@hotwired/stimulus"

// Puts keyboard focus where a freshly drawn screen starts: on the message when
// a step or a save was refused, otherwise on the step's heading. A message that
// arrives later (a Turbo Stream, a morph) takes focus when it appears.
export default class extends Controller {
  static targets = ["heading", "message"]

  connect() {
    document.addEventListener("turbo:render", this.landAgain)
    if (!this.hasMessageTarget && this.hasHeadingTarget) this.land(this.headingTarget)
  }

  disconnect() {
    document.removeEventListener("turbo:render", this.landAgain)
  }

  // The same refusal twice: a morph keeps a message whose id is the same, such
  // as the error under a field, so it never connects again and focus would stay
  // on the button.
  landAgain = () => {
    if (this.hasMessageTarget) this.land(this.messageTarget)
  }

  messageTargetConnected(element) {
    this.land(element)
  }

  land(element) {
    if (!element.hasAttribute("tabindex")) element.setAttribute("tabindex", "-1")
    element.focus()
  }
}
