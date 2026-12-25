import { Controller } from "@hotwired/stimulus"

const VISIBLE_FOR = 5000

// Success messages leave on their own; errors stay until dismissed.
export default class extends Controller {
  static targets = ["item", "template"]

  itemTargetConnected(item) {
    if (item.dataset.type === "error") return
    item.timer = setTimeout(() => this.remove(item), VISIBLE_FOR)
  }

  itemTargetDisconnected(item) {
    clearTimeout(item.timer)
  }

  add({ detail: { message, type } }) {
    const template = this.templateTargets.find((element) => element.dataset.type === type)
    const item = template.content.firstElementChild.cloneNode(true)
    item.querySelector("[data-message]").textContent = message
    this.element.append(item)
  }

  dismiss(event) {
    this.remove(event.target.closest("[data-toasts-target=item]"))
  }

  // Keep a message on screen while someone is reading or tabbing through it.
  hold(event) {
    clearTimeout(event.currentTarget.timer)
  }

  release(event) {
    this.itemTargetConnected(event.currentTarget)
  }

  remove(item) {
    item.dataset.leaving = ""
    setTimeout(() => item.remove(), 200)
  }
}
