import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "toggle"]

  toggle() {
    const visible = this.inputTarget.type === "text"

    this.inputTarget.type = visible ? "password" : "text"
    this.toggleTarget.setAttribute("aria-pressed", String(!visible))
    this.toggleTarget.setAttribute(
      "aria-label",
      `${visible ? "Show" : "Hide"} ${this.inputTarget.labels[0]?.textContent.trim().toLowerCase() || "password"}`
    )
  }
}
