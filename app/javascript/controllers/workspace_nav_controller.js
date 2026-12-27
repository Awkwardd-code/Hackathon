import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["sidebar", "toggle", "backdrop", "collapse", "loading", "main", "loadError"]

  collapse() {
    const collapsed = this.element.classList.toggle("is-collapsed")
    this.collapseTarget.setAttribute("aria-label", collapsed ? "Expand navigation" : "Collapse navigation")
    this.collapseTarget.querySelector("span").textContent = collapsed ? "›" : "‹"
  }

  open() {
    this.element.classList.add("is-drawer-open")
    document.body.classList.add("wd-drawer-open")
    this.toggleTarget.setAttribute("aria-expanded", "true")
    this.sidebarTarget.querySelector("a")?.focus()
  }

  close() {
    this.element.classList.remove("is-drawer-open")
    document.body.classList.remove("wd-drawer-open")
    this.toggleTarget.setAttribute("aria-expanded", "false")
    this.toggleTarget.focus()
  }

  keydown(event) {
    if (event.key === "Escape" && this.element.classList.contains("is-drawer-open")) this.close()
  }

  startLoading() {
    this.loadingTarget.hidden = false
    this.loadErrorTarget.hidden = true
    this.mainTarget.setAttribute("aria-busy", "true")
  }

  finishLoading() {
    this.loadingTarget.hidden = true
    this.mainTarget.setAttribute("aria-busy", "false")
  }

  requestFailed() {
    this.loadingTarget.hidden = true
    this.loadErrorTarget.hidden = false
    this.mainTarget.setAttribute("aria-busy", "false")
  }

  retry() {
    window.location.reload()
  }

  disconnect() {
    document.body.classList.remove("wd-drawer-open")
  }
}
