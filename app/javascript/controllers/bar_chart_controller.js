import { Controller } from "@hotwired/stimulus"

// Tooltip for the daily bar chart. The whole column is the hover target, and the chart is
// a single tab stop with arrow keys moving between days. The same numbers are in the table.
export default class extends Controller {
  static targets = ["column", "tooltip", "value", "label"]

  point(event) {
    const column = event.target.closest("[data-bar-chart-target=column]")
    if (column) this.show(column)
  }

  focus() {
    this.show(this.active || this.columnTargets.at(-1))
  }

  navigate(event) {
    const step = { ArrowLeft: -1, ArrowRight: 1 }[event.key]
    if (!step) return

    event.preventDefault()
    if (!this.active) return this.focus()

    const index = this.columnTargets.indexOf(this.active) + step
    if (this.columnTargets[index]) this.show(this.columnTargets[index])
  }

  show(column) {
    this.active?.removeAttribute("data-active")
    this.active = column
    column.dataset.active = ""

    this.valueTarget.textContent = column.dataset.value
    this.labelTarget.textContent = column.dataset.label
    this.tooltipTarget.hidden = false

    // Follow the column but stay inside the chart.
    const chart = this.tooltipTarget.offsetParent.getBoundingClientRect()
    const bar = column.getBoundingClientRect()
    const width = this.tooltipTarget.offsetWidth
    const left = bar.left - chart.left + bar.width / 2 - width / 2
    this.tooltipTarget.style.left = `${Math.min(Math.max(left, 0), chart.width - width)}px`
  }

  hide() {
    this.active?.removeAttribute("data-active")
    this.active = null
    this.tooltipTarget.hidden = true
  }
}
