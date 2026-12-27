import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["sidebar", "collapse", "backdrop", "mobileToggle", "loading", "loadError", "main"]

  disconnect() {
    document.body.classList.remove("pd-drawer-open")
  }

  toggleCollapse() {
    const collapsed = this.element.classList.toggle("is-collapsed")
    this.collapseTarget.setAttribute("aria-label", collapsed ? "Expand sidebar" : "Collapse sidebar")
    this.collapseTarget.querySelector("span").textContent = collapsed ? "›" : "‹"
  }

  open() {
    this.element.classList.add("is-drawer-open")
    document.body.classList.add("pd-drawer-open")
    this.mobileToggleTarget.setAttribute("aria-expanded", "true")
    this.sidebarTarget.querySelector("a")?.focus()
  }

  close() {
    this.element.classList.remove("is-drawer-open")
    document.body.classList.remove("pd-drawer-open")
    this.mobileToggleTarget.setAttribute("aria-expanded", "false")
    this.mobileToggleTarget.focus()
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
}
