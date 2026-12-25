import { Controller } from "@hotwired/stimulus"

// Submits a filter form when a choice changes, or shortly after typing stops.
export default class extends Controller {
  static values = { delay: { type: Number, default: 300 } }

  disconnect() {
    clearTimeout(this.timer)
  }

  submit() {
    clearTimeout(this.timer)
    this.element.requestSubmit()
  }

  submitSoon() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.element.requestSubmit(), this.delayValue)
  }

  // For forms that only refresh a frame: puts the filters in the address, so reloading, sharing and
  // going back show the same list. Turbo's data-turbo-action would do this too, but it cancels the
  // page load when someone clicks a result while the list is still updating.
  updateAddress() {
    const filled = [...new FormData(this.element)].filter(([, value]) => value)
    const url = new URL(this.element.action)
    url.search = new URLSearchParams(filled)
    history.replaceState(history.state, "", url)
  }
}
