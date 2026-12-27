import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["score", "total"]

  calculate() {
    const total = this.scoreTargets.reduce((sum, input) => {
      const value = Number(input.value)
      const maximum = Number(input.max)
      if (!Number.isFinite(value) || !Number.isFinite(maximum)) return sum
      const boundedValue = Math.min(maximum, Math.max(Number(input.min || 0), value))
      input.value = boundedValue.toString()
      return sum + boundedValue
    }, 0)
    this.totalTarget.textContent = Number.isInteger(total) ? total.toString() : total.toFixed(1)
  }
}
