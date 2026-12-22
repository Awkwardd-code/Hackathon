import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["repository", "result"]

  preview(event) {
    event.preventDefault()
    this.resultTarget.textContent = `Local preview only: ${this.repositoryTarget.value.trim()} — not submitted for review.`
    this.resultTarget.hidden = false
  }
}
