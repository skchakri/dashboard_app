import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["main", "thumb"]

  show({ currentTarget }) {
    this.mainTarget.src = currentTarget.dataset.src
    this.mainTarget.alt = currentTarget.dataset.alt
    this.thumbTargets.forEach((thumb) => thumb.setAttribute("aria-pressed", thumb === currentTarget))
  }
}
