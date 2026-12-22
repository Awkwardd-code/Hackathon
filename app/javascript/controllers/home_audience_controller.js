import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "heading", "description", "panel"]

  select(event) {
    const selectedButton = event.currentTarget

    this.buttonTargets.forEach((button) => {
      const isSelected = button === selectedButton

      button.setAttribute("aria-selected", String(isSelected))
      button.tabIndex = isSelected ? 0 : -1
    })

    this.headingTarget.textContent = selectedButton.dataset.heading
    this.descriptionTarget.textContent = selectedButton.dataset.description
    this.panelTarget.setAttribute("aria-labelledby", selectedButton.id)
  }

  navigate(event) {
    if (!["ArrowLeft", "ArrowRight"].includes(event.key)) return

    event.preventDefault()

    const currentIndex = this.buttonTargets.indexOf(event.target)
    if (currentIndex === -1) return

    const direction = event.key === "ArrowRight" ? 1 : -1
    const nextIndex = (currentIndex + direction + this.buttonTargets.length) % this.buttonTargets.length

    this.buttonTargets[nextIndex].focus()
    this.buttonTargets[nextIndex].click()
  }
}
