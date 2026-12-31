import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import { askDialog } from "controllers/dialog_controller"

const UNTRACKED_TYPES = ["hidden", "submit", "button", "reset", "image"]

const tracked = (field) =>
  field.name && !field.disabled && !UNTRACKED_TYPES.includes(field.type) && !("draftIgnore" in field.dataset)

function selectChanged(select) {
  const options = Array.from(select.options)

  if (select.multiple || options.some((option) => option.defaultSelected)) {
    return options.some((option) => option.selected !== option.defaultSelected)
  }

  // No option is marked selected, so the page showed the first one that can be chosen.
  return select.selectedIndex !== options.findIndex((option) => !option.disabled)
}

// A field differs from what the server rendered, which is what is saved.
function fieldChanged(field) {
  if (field.type === "checkbox" || field.type === "radio") return field.checked !== field.defaultChecked
  if (field.tagName === "SELECT") return selectChanged(field)
  if (field.type === "file") return field.files.length > 0

  return field.value !== field.defaultValue
}

function fieldLabel(field) {
  if (field.dataset.draftLabel) return field.dataset.draftLabel

  const text = field.labels && field.labels[0] ? field.labels[0].textContent.trim() : ""
  if (!text) return "a field"

  // "Description" reads as "the description"; "API key name" keeps its capitals.
  return `the ${/^[A-Z][a-z]/.test(text) ? text.charAt(0).toLowerCase() + text.slice(1) : text}`
}

function summarize(fields) {
  const labels = Array.from(new Map(fields.map((field) => [field.name, fieldLabel(field)])).values())

  if (labels.length === 1) return `You changed ${labels[0]}.`
  if (labels.length === 2) return `You changed ${labels[0]} and ${labels[1]}.`
  return `You changed ${labels.length} fields.`
}

// A form whose typed fields are a draft. It shows the Unsaved changes bar while
// the fields differ from what is saved, and asks before the page is left with a
// draft: through its leave dialog for a Turbo visit, through the browser for a
// reload or a closed tab. Going Back through history cannot be held, so that
// one way out is not asked about.
export default class extends Controller {
  static targets = ["bar", "summary", "announcement", "leaveDialog"]
  static values = {
    // Set by the server when a refused save re-rendered the form: what the
    // fields show is then not what is saved, even before anything is typed.
    dirty: Boolean,
    // A task's address when the server keeps what earlier steps typed (dirty):
    // going to another of its steps loses nothing, so only leaving it is asked.
    within: String,
    leaveMessage: { type: String, default: "Leave without saving? What you typed on this page has not been saved." }
  }

  connect() {
    this.wasDirty = false
    this.render()
  }

  changed() {
    this.render()
  }

  render() {
    const fields = this.changedFields
    const dirty = this.dirtyValue || fields.length > 0

    if (this.hasBarTarget) this.barTarget.hidden = !dirty
    if (this.hasSummaryTarget && fields.length > 0) this.summaryTarget.textContent = summarize(fields)

    if (dirty && !this.wasDirty) {
      this.announce(`Unsaved changes. ${fields.length > 0 ? summarize(fields) : ""}`.trim())
    }
    this.wasDirty = dirty
  }

  discard(event) {
    // After a refused save the fields hold what was sent, not what is saved,
    // so the link reloads the page instead.
    if (this.dirtyValue) {
      this.leaveConfirmed = true
      return
    }

    event.preventDefault()

    const first = this.changedFields[0]
    this.element.reset()
    this.render()
    this.announce("Changes discarded.")
    if (first) first.focus()
  }

  saving() {
    this.submitting = true
  }

  // A refused save, or an answer written into this page instead of leading to
  // another one (a Turbo Stream with the result of a check), leaves the draft as
  // it was.
  submitted(event) {
    const { success, fetchResponse } = event.detail
    if (!success || !(fetchResponse && fetchResponse.isHTML)) this.submitting = false
  }

  leaving(event) {
    const url = event.detail.url
    if (this.changedFields.length === 0 && this.staysWithin(url)) return
    if (!this.asks) return

    event.preventDefault()

    this.confirmLeave().then((leave) => {
      if (!leave) return

      this.leaveConfirmed = true
      Turbo.visit(url)
    })
  }

  unloading(event) {
    if (this.changedFields.length === 0 && this.withinValue) return
    if (!this.asks) return

    event.preventDefault()
    event.returnValue = ""
  }

  confirmLeave() {
    if (this.hasLeaveDialogTarget && typeof this.leaveDialogTarget.showModal === "function") {
      return askDialog(this.leaveDialogTarget)
    }

    return Promise.resolve(window.confirm(this.leaveMessageValue))
  }

  staysWithin(url) {
    if (!this.withinValue) return false

    const { origin, pathname } = new URL(url, window.location.href)
    return origin === window.location.origin && (pathname === this.withinValue || pathname.startsWith(`${this.withinValue}/`))
  }

  announce(text) {
    if (this.hasAnnouncementTarget) this.announcementTarget.textContent = text
  }

  get changedFields() {
    return Array.from(this.element.elements).filter((field) => tracked(field) && fieldChanged(field))
  }

  get asks() {
    return (this.dirtyValue || this.changedFields.length > 0) && !this.submitting && !this.leaveConfirmed
  }
}
