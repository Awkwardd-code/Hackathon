import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog", "closeButton", "modalContent"]

  open(event) {
    const paper = event.currentTarget.closest(".press-card").querySelector(".press-card__paper")

    this.modalContentTarget.replaceChildren(paper.cloneNode(true))
    this.element.classList.add("is-modal-open")
    this.dialogTarget.showModal()
    this.closeButtonTarget.focus()
  }

  closeModal() {
    this.dialogTarget.close()
  }

  closeOnEscape(event) {
    event.preventDefault()
    this.closeModal()
  }

  backdrop(event) {
    if (event.target === this.dialogTarget) this.closeModal()
  }

  clearModal() {
    this.modalContentTarget.replaceChildren()
    this.element.classList.remove("is-modal-open")
  }
}
