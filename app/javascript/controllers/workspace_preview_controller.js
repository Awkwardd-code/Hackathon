import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["notice"]

  submit(event) {
    event.preventDefault()
    if (this.element instanceof HTMLFormElement && !this.element.reportValidity()) return
    this.noticeTarget.textContent = "Preview only: this action is not connected to a backend and no changes were saved or sent."
  }
}
