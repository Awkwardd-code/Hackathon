import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["status", "button"]

  choose(event) {
    const choice = event.currentTarget.dataset.feedback
    this.buttonTargets.forEach((button) => {
      const selected = button === event.currentTarget
      button.setAttribute("aria-pressed", selected.toString())
    })
    this.statusTarget.textContent =
      `You selected “${choice}”. This response is only shown here and is not sent or stored.`
  }
}
