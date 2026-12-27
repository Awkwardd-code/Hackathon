import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tab", "panel"]

  select(event) {
    const selected = event.currentTarget.dataset.audience
    this.tabTargets.forEach((tab) => {
      const active = tab.dataset.audience === selected
      tab.setAttribute("aria-selected", active.toString())
      tab.tabIndex = active ? 0 : -1
      tab.classList.toggle("is-active", active)
    })
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.dataset.audiencePanel !== selected
    })
  }
}
