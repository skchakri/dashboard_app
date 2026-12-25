// Shows a message in the page's toast stack (see toasts_controller).
export function toast(message, type = "success") {
  window.dispatchEvent(new CustomEvent("toast", { detail: { message, type } }))
}
