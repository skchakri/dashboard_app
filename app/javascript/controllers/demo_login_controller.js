import { Controller } from "@hotwired/stimulus"

// Fills the sign-in form with a seeded account. Only rendered in development.
export default class extends Controller {
  static targets = ["email", "password"]

  fill({ params: { email, password } }) {
    this.emailTarget.value = email
    this.passwordTarget.value = password
    this.emailTarget.form.querySelector("[type=submit]").focus()
  }
}
