import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["toggle"]

  connect() {
    this.sync()
  }

  disconnect() {
    document.body.classList.remove("menu-open")
  }

  sync() {
    const isOpen = this.element.open

    document.body.classList.toggle("menu-open", isOpen)
    this.toggleTarget.setAttribute("aria-expanded", String(isOpen))
    this.toggleTarget.setAttribute("aria-label", isOpen ? "Close navigation menu" : "Open navigation menu")
  }

  close(event) {
    event.preventDefault()
    this.element.open = false
    this.sync()
    this.toggleTarget.focus()
  }
}
