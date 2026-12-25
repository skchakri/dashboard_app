import { Controller } from "@hotwired/stimulus"

// Shows what the chosen campaign context tells the writer.
export default class extends Controller {
  static targets = ["select", "description"]

  connect() {
    this.update()
  }

  update() {
    const text = this.selectTarget.selectedOptions[0]?.dataset.prompt || ""
    this.descriptionTarget.textContent = text
    this.descriptionTarget.hidden = !text
  }
}
