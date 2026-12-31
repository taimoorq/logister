import { Controller } from "@hotwired/stimulus"

// The repository list of the Connect GitHub task: filters by name as someone
// types, and names the button after how many are picked. What is picked stays
// in sight while filtering, so nothing is connected by surprise.
export default class extends Controller {
  static targets = ["search", "item", "choice", "shown", "submit"]

  connect() {
    this.filter()
    this.count()
  }

  filter() {
    if (!this.hasSearchTarget) return

    const words = this.searchTarget.value.trim().toLowerCase().split(/\s+/).filter(Boolean)
    this.itemTargets.forEach((item) => {
      const picked = item.querySelector("input:checked:not(:disabled)")
      item.hidden = !picked && !words.every((word) => item.dataset.name.includes(word))
    })

    const total = this.itemTargets.length
    const shown = this.itemTargets.filter((item) => !item.hidden).length
    this.shownTarget.textContent = shown === total ? `Showing all ${total}.` : `Showing ${shown} of ${total}.`
  }

  count() {
    if (!this.hasSubmitTarget) return

    const picked = this.choiceTargets.filter((choice) => choice.checked).length
    const { none, one, many } = this.submitTarget.dataset
    this.submitTarget.textContent = picked === 0 ? none : picked === 1 ? one : many.replace("%d", picked)
  }
}
