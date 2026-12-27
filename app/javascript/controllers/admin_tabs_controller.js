import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tab", "panel"]

  select(event) {
    this.activate(event.currentTarget)
  }

  keydown(event) {
    const currentIndex = this.tabTargets.indexOf(event.currentTarget)
    let nextIndex
    if (event.key === "ArrowRight") nextIndex = (currentIndex + 1) % this.tabTargets.length
    if (event.key === "ArrowLeft") nextIndex = (currentIndex - 1 + this.tabTargets.length) % this.tabTargets.length
    if (event.key === "Home") nextIndex = 0
    if (event.key === "End") nextIndex = this.tabTargets.length - 1
    if (nextIndex === undefined) return

    event.preventDefault()
    this.activate(this.tabTargets[nextIndex])
    this.tabTargets[nextIndex].focus()
  }

  activate(selectedTab) {
    const panelId = selectedTab.getAttribute("aria-controls")
    this.tabTargets.forEach((tab) => {
      const active = tab === selectedTab
      tab.classList.toggle("is-active", active)
      tab.setAttribute("aria-selected", active.toString())
      tab.tabIndex = active ? 0 : -1
    })
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.id !== panelId
    })
  }
}
