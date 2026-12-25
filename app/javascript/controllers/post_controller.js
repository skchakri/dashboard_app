import { Controller } from "@hotwired/stimulus"
import { ask } from "lib/confirm"
import { toast } from "lib/toast"

// One generated post: edit the text, pick an image, and see the result in the preview.
export default class extends Controller {
  static targets = [
    "text", "count", "status", "title", "previewText", "previewImage",
    "hashtags", "hashtagTemplate", "images", "imageTemplate", "imageActions", "download", "open", "draftNotice"
  ]
  static values = {
    platform: String,
    platformName: String,
    limit: Number,
    params: Object,
    textUrl: String,
    imagesUrl: String,
    draftKey: String
  }

  connect() {
    this.original = this.textTarget.value
    const draft = this.readDraft()
    this.draftNoticeTarget.hidden = !draft || draft === this.original
    this.refresh()
    this.showImage()
  }

  // Text -------------------------------------------------------------------

  refresh() {
    const length = [...this.textTarget.value].length
    const over = length - this.limitValue
    this.countTarget.textContent = `${length.toLocaleString()} of ${this.limitValue.toLocaleString()} characters`
    this.statusTarget.textContent = over > 0 ? `${over.toLocaleString()} over the limit` : ""
    this.textTarget.setAttribute("aria-invalid", over > 0)
    this.previewTextTarget.textContent = this.textTarget.value
    this.refreshHashtags()
  }

  insertEmoji({ params: { emoji } }) {
    this.textTarget.setRangeText(emoji, this.textTarget.selectionStart, this.textTarget.selectionEnd, "end")
    this.textTarget.focus()
    this.refresh()
  }

  toggleHashtag({ currentTarget }) {
    const tag = currentTarget.dataset.tag
    if (this.uses(tag)) {
      this.textTarget.value = this.textTarget.value.replace(this.pattern(tag), "").trimEnd()
    } else {
      const text = this.textTarget.value.trimEnd()
      const separator = !text ? "" : /#[\p{L}\p{N}_-]+$/u.test(text) ? " " : "\n\n"
      this.textTarget.value = `${text}${separator}#${tag}`
    }
    this.refresh()
  }

  async copy() {
    try {
      await navigator.clipboard.writeText(this.textTarget.value)
      toast("Text copied. Paste it into your post.")
    } catch {
      this.textTarget.select()
      toast("Your browser blocked copying. The text is selected, so press Ctrl+C or Cmd+C.", "error")
    }
  }

  reset() {
    this.textTarget.value = this.original
    this.refresh()
    toast("Edits undone. This is the generated text again.")
  }

  // Drafts -----------------------------------------------------------------

  saveDraft() {
    try {
      localStorage.setItem(this.draftKeyValue, this.textTarget.value)
      this.draftNoticeTarget.hidden = true
      toast("Draft saved in this browser.")
    } catch {
      toast("The draft couldn't be saved because this browser blocks storage. Copy the text instead.", "error")
    }
  }

  restoreDraft() {
    this.textTarget.value = this.readDraft()
    this.draftNoticeTarget.hidden = true
    this.refresh()
    this.textTarget.focus()
  }

  discardDraft() {
    localStorage.removeItem(this.draftKeyValue)
    this.draftNoticeTarget.hidden = true
    this.textTarget.focus()
  }

  readDraft() {
    try {
      return localStorage.getItem(this.draftKeyValue)
    } catch {
      return null
    }
  }

  // New versions -----------------------------------------------------------

  async rewrite({ currentTarget }) {
    if (this.textTarget.value !== this.original && !(await this.confirmReplacing())) return

    const data = await this.request(currentTarget, this.textUrlValue)
    if (!data) return

    this.original = data.text
    this.textTarget.value = data.text
    this.titleTarget.textContent = data.title
    this.renderHashtags(data.hashtags)
    this.refresh()
    toast(`New ${this.platformNameValue} text is ready.`)
  }

  confirmReplacing() {
    return ask({
      title: "Replace your edits?",
      detail: "The new version takes the place of the text you changed.",
      action: "Replace text"
    })
  }

  // Replaces the suggestions. The product's own photos stay, and so does the choice if it is one of them.
  async newImages({ currentTarget }) {
    const data = await this.request(currentTarget, this.imagesUrlValue)
    if (!data) return

    this.imagesTarget.querySelectorAll("[data-image-choice]:not([data-product-photo])").forEach((choice) => choice.remove())
    const kept = this.imagesTarget.children.length
    const added = data.images.map((image, index) => this.buildImage(image, kept + index + 1))
    this.imagesTarget.append(...added)
    if (!this.imagesTarget.querySelector("input:checked")) added[0].querySelector("input").checked = true
    this.showImage()
    toast(`New ${this.platformNameValue} images are ready.`)
  }

  async request(button, url) {
    if (button.getAttribute("aria-busy") === "true") return null

    button.setAttribute("aria-busy", "true")
    try {
      const response = await fetch(url, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content
        },
        body: JSON.stringify({ ...this.paramsValue, platform: this.platformValue })
      })
      const data = await response.json()
      if (data.success) return data

      toast(data.error, "error")
    } catch {
      toast("That didn't go through. Check your connection and try again.", "error")
    } finally {
      button.removeAttribute("aria-busy")
    }
    return null
  }

  // Images -----------------------------------------------------------------

  showImage() {
    const selected = this.imagesTarget.querySelector("input:checked")
    this.previewImageTarget.hidden = !selected
    this.imageActionsTarget.hidden = !selected
    if (!selected) return

    this.previewImageTarget.src = selected.value
    this.openTarget.href = selected.value
  }

  // A picture that fails to load can't be chosen; move on to the next one.
  imageFailed({ target }) {
    const choice = target.closest("[data-image-choice]")
    const input = choice.querySelector("input")
    const wasSelected = input.checked
    input.checked = false
    input.disabled = true
    choice.querySelector("[data-image-error]").hidden = false
    target.hidden = true
    if (!wasSelected) return

    const next = this.imagesTarget.querySelector("input:not(:disabled)")
    if (next) next.checked = true
    this.showImage()
  }

  async download() {
    const { value: url, dataset } = this.imagesTarget.querySelector("input:checked")
    this.downloadTarget.setAttribute("aria-busy", "true")
    try {
      const response = await fetch(url)
      if (!response.ok) throw new Error(response.status)

      const file = await response.blob()
      const extension = { "image/png": "png", "image/webp": "webp", "image/gif": "gif", "image/svg+xml": "svg" }[file.type] || "jpg"
      const link = document.createElement("a")
      link.href = URL.createObjectURL(file)
      link.download = `${dataset.filename}.${extension}`
      link.click()
      setTimeout(() => URL.revokeObjectURL(link.href), 10_000) // Safari needs it a little longer
    } catch {
      toast("This image can't be downloaded directly. Use “Open image” and save it from there.", "error")
    } finally {
      this.downloadTarget.removeAttribute("aria-busy")
    }
  }

  buildImage(image, number) {
    const choice = this.imageTemplateTarget.content.firstElementChild.cloneNode(true)
    const input = choice.querySelector("input")
    input.value = image.url
    input.dataset.filename = `${this.platformValue}-${image.variant}`
    input.setAttribute("aria-label", `Image ${number}, ${image.source}`)
    choice.querySelector("img").src = image.url
    choice.querySelector("[data-image-source]").textContent = image.source
    return choice
  }

  // Hashtags ---------------------------------------------------------------

  renderHashtags(hashtags) {
    this.hashtagsTarget.replaceChildren(...hashtags.map((tag) => {
      const chip = this.hashtagTemplateTarget.content.firstElementChild.cloneNode(true)
      chip.dataset.tag = tag
      chip.textContent = `#${tag}`
      return chip
    }))
  }

  refreshHashtags() {
    this.hashtagsTarget.querySelectorAll("[data-tag]").forEach((chip) => {
      chip.setAttribute("aria-pressed", this.uses(chip.dataset.tag))
    })
  }

  uses(tag) {
    return this.pattern(tag).test(this.textTarget.value)
  }

  pattern(tag) {
    const escaped = tag.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
    return new RegExp(`\\s*#${escaped}(?![\\p{L}\\p{N}_-])`, "iu")
  }
}
