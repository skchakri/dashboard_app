import { Controller } from "@hotwired/stimulus"

// The initial theme is set in shared/_head before first paint.
export default class extends Controller {
  toggle() {
    const root = document.documentElement
    root.dataset.theme = root.dataset.theme === "dark" ? "light" : "dark"
    try {
      localStorage.setItem("theme", root.dataset.theme)
    } catch {
      // Private mode: the choice lasts until the next full page load.
    }
  }
}
