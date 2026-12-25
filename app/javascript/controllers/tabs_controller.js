import { Controller } from "@hotwired/stimulus"

// Tabs with the usual keyboard support: arrow keys, Home and End.
export default class extends Controller {
  static targets = ["tab", "panel"]

  select({ currentTarget }) {
    this.activate(currentTarget)
  }

  navigate(event) {
    const current = this.tabTargets.indexOf(event.currentTarget)
    const last = this.tabTargets.length - 1
    const next = {
      ArrowRight: current === last ? 0 : current + 1,
      ArrowLeft: current === 0 ? last : current - 1,
      Home: 0,
      End: last
    }[event.key]
    if (next === undefined) return

    event.preventDefault()
    this.activate(this.tabTargets[next])
    this.tabTargets[next].focus()
  }

  activate(active) {
    this.tabTargets.forEach((tab) => {
      const selected = tab === active
      tab.setAttribute("aria-selected", selected)
      tab.tabIndex = selected ? 0 : -1
    })
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.id !== active.getAttribute("aria-controls")
    })
  }
}
