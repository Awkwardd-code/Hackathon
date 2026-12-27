import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "value", "count", "timer", "status"]
  static values = { expirySeconds: { type: Number, default: 600 } }

  connect() {
    this.remainingSeconds = this.expirySecondsValue
    this.renderCountdown()
    this.countdown = window.setInterval(() => {
      this.remainingSeconds = Math.max(0, this.remainingSeconds - 1)
      this.renderCountdown()
    }, 1000)
  }

  disconnect() {
    window.clearInterval(this.countdown)
  }

  input(event) {
    const currentIndex = this.inputTargets.indexOf(event.currentTarget)
    const characters = event.currentTarget.value.toUpperCase().replace(/[^A-Z0-9]/g, "")

    if (characters.length > 1) {
      this.fillFrom(currentIndex, characters)
      return
    }

    event.currentTarget.value = characters
    if (characters && this.inputTargets[currentIndex + 1]) {
      this.inputTargets[currentIndex + 1].focus()
    }
    this.updateCode()
  }

  keydown(event) {
    const currentIndex = this.inputTargets.indexOf(event.currentTarget)

    if (event.key === "ArrowLeft" && this.inputTargets[currentIndex - 1]) {
      event.preventDefault()
      this.inputTargets[currentIndex - 1].focus()
    } else if (event.key === "ArrowRight" && this.inputTargets[currentIndex + 1]) {
      event.preventDefault()
      this.inputTargets[currentIndex + 1].focus()
    } else if (event.key === "Backspace" && !event.currentTarget.value && this.inputTargets[currentIndex - 1]) {
      event.preventDefault()
      this.inputTargets[currentIndex - 1].value = ""
      this.inputTargets[currentIndex - 1].focus()
      this.updateCode()
    }
  }

  paste(event) {
    event.preventDefault()
    const index = this.inputTargets.indexOf(event.currentTarget)
    const pasted = event.clipboardData.getData("text").toUpperCase().replace(/[^A-Z0-9]/g, "")

    this.fillFrom(index, pasted)
  }

  fillFrom(startIndex, text) {
    const characters = text.slice(0, this.inputTargets.length - startIndex)

    characters.split("").forEach((character, offset) => {
      this.inputTargets[startIndex + offset].value = character
    })

    this.updateCode()
    const nextIndex = startIndex + characters.length
    this.inputTargets[Math.min(nextIndex, this.inputTargets.length - 1)]?.focus()
  }

  updateCode() {
    const code = this.inputTargets.map((input) => input.value).join("")

    this.valueTarget.value = code
    this.countTarget.textContent = `${code.length} of ${this.inputTargets.length} characters entered`
  }

  renderCountdown() {
    const minutes = Math.floor(this.remainingSeconds / 60).toString().padStart(2, "0")
    const seconds = (this.remainingSeconds % 60).toString().padStart(2, "0")

    this.timerTarget.textContent = this.remainingSeconds > 0
      ? `Code expires in ${minutes}:${seconds}`
      : "Code expired. Request a new code."
  }
}
