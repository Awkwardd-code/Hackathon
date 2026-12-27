import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  validate() {
    const password = this.element.querySelector("[data-auth-password]")
    const confirmation = this.element.querySelector("[data-auth-password-confirm]")

    if (password && confirmation) {
      confirmation.setCustomValidity(
        confirmation.value === password.value ? "" : "Passwords must match."
      )
    }
  }
}
