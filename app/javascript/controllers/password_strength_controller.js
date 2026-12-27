import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "label", "meter", "requirement"]

  update() {
    const password = this.inputTarget.value
    const checks = {
      length: password.length >= 8,
      case: /[a-z]/.test(password) && /[A-Z]/.test(password),
      number: /\d/.test(password),
      symbol: /[^A-Za-z0-9]/.test(password)
    }
    const score = Object.values(checks).filter(Boolean).length
    const labels = ["Not entered", "Weak", "Fair", "Good", "Strong"]

    this.labelTarget.textContent = labels[score]
    this.meterTarget.dataset.strength = labels[score].toLowerCase().replace(" ", "-")
    this.meterTarget.dataset.level = score.toString()

    this.requirementTargets.forEach((requirement) => {
      const met = checks[requirement.dataset.requirement]

      requirement.classList.toggle("is-met", met)
      requirement.setAttribute("aria-label", `${requirement.textContent.trim()}${met ? ", met" : ", not met"}`)
    })
  }
}
