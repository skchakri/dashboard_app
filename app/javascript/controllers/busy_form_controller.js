import { Controller } from "@hotwired/stimulus"

// For slow, full-page form posts: shows progress and stops double submits.
export default class extends Controller {
  static targets = ["button", "label", "note"]
  static values = { label: String }

  start(event) {
    if (this.busy) return event.preventDefault()

    this.busy = true
    this.idleLabel = this.labelTarget.textContent
    this.labelTarget.textContent = this.labelValue
    this.buttonTarget.setAttribute("aria-busy", "true")
    if (this.hasNoteTarget) this.noteTarget.hidden = false
  }

  // The browser's back button can restore the page exactly as we left it: still busy.
  reset() {
    if (!this.busy) return

    this.busy = false
    this.labelTarget.textContent = this.idleLabel
    this.buttonTarget.removeAttribute("aria-busy")
    if (this.hasNoteTarget) this.noteTarget.hidden = true
  }
}
