import { Controller } from "@hotwired/stimulus"

// Adds rows for nested attributes from a <template> whose field names contain NEW_ROW.
export default class extends Controller {
  static targets = ["list", "template"]

  add() {
    const html = this.templateTarget.innerHTML.replaceAll("NEW_ROW", Date.now())
    this.listTarget.insertAdjacentHTML("beforeend", html)
    this.listTarget.lastElementChild.querySelector("input:not([type=hidden])")?.focus()
  }

  remove(event) {
    event.target.closest("[data-row]").remove()
  }
}
