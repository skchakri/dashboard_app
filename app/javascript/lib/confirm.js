import { Turbo } from "@hotwired/turbo-rails"

// Asks in the in-page dialog from shared/_confirm_dialog. Resolves to true when confirmed.
export function ask({ title, detail = "", action = "Continue" }) {
  const dialog = document.getElementById("confirm-dialog")
  dialog.querySelector("[data-confirm-title]").textContent = title
  dialog.querySelector("[data-confirm-text]").textContent = detail
  dialog.querySelector("[value=confirm]").textContent = action

  dialog.returnValue = ""
  dialog.showModal()

  return new Promise((resolve) => {
    dialog.addEventListener("close", () => resolve(dialog.returnValue === "confirm"), { once: true })
  })
}

// Replaces the browser's confirm() for data-turbo-confirm. Optional extras on the form or button:
//   data-confirm-detail  what will happen, in a sentence
//   data-confirm-action  label for the confirming button
Turbo.config.forms.confirm = (title, form, submitter) => {
  const extra = (name) => submitter?.dataset[name] || form?.dataset[name]
  return ask({ title, detail: extra("confirmDetail"), action: extra("confirmAction") })
}
