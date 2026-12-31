import { Controller } from "@hotwired/stimulus"

// A form that takes the person away from a page that also holds a draft, such
// as Archive beside the project's name. When something typed is unsaved, it
// asks the draft's own question first. Sent straight away, the change would go
// through and the draft would then hold the visit that shows its result.
export default class extends Controller {
  static outlets = ["draft"]

  check(event) {
    if (!this.hasDraftOutlet || !this.draftOutlet.asks) return

    event.preventDefault()
    const { submitter } = event

    this.draftOutlet.confirmLeave().then((leave) => {
      if (!leave) return

      this.forget(this.draftOutlet)
      this.element.requestSubmit(submitter)
    })
  }

  forget(draft) {
    // After a refused save the page doesn't hold the saved values to go back to.
    if (draft.dirtyValue) {
      draft.leaveConfirmed = true
      return
    }

    draft.element.reset()
    draft.render()
  }
}
