import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "zone", "name"]

  over(event) {
    event.preventDefault()
    this.zoneTarget.dataset.over = ""
  }

  leave() {
    delete this.zoneTarget.dataset.over
  }

  drop(event) {
    event.preventDefault()
    this.leave()
    if (!event.dataTransfer.files.length) return

    this.inputTarget.files = event.dataTransfer.files
    this.showName()
  }

  showName() {
    const file = this.inputTarget.files[0]
    this.nameTarget.textContent = file ? `${file.name} (${Math.max(1, Math.round(file.size / 1024))} KB)` : ""
    this.nameTarget.hidden = !file
  }
}
