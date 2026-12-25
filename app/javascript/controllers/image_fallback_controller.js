import { Controller } from "@hotwired/stimulus"

// Swaps an image that fails to load for the placeholder next to it.
export default class extends Controller {
  static targets = ["image", "placeholder"]

  imageTargetConnected(image) {
    if (image.complete && image.naturalWidth === 0) this.show()
  }

  show() {
    this.imageTarget.hidden = true
    this.placeholderTarget.hidden = false
  }
}
