import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["search", "link", "group", "searchStatus"]

  connect() {
    this.groupTargets.forEach((group) => {
      group.dataset.initiallyOpen = group.open.toString()
    })
  }

  toggle(event) {
    if (window.matchMedia("(max-width: 900px)").matches) {
      this.element.classList.toggle("admin-shell--mobile-open")
      event.currentTarget.setAttribute("aria-expanded", this.element.classList.contains("admin-shell--mobile-open").toString())
    } else {
      this.element.classList.toggle("admin-shell--collapsed")
      event.currentTarget.setAttribute("aria-expanded", (!this.element.classList.contains("admin-shell--collapsed")).toString())
    }
  }

  closeMobile() {
    this.element.classList.remove("admin-shell--mobile-open")
    const toggle = this.element.querySelector(".admin-menu-toggle")
    if (toggle) toggle.setAttribute("aria-expanded", "false")
  }

  filter(event) {
    const query = event.currentTarget.value.trim().toLocaleLowerCase()
    this.searchTargets.forEach((input) => {
      if (input !== event.currentTarget) input.value = event.currentTarget.value
    })

    let visibleCount = 0
    this.groupTargets.forEach((group) => {
      const links = Array.from(group.querySelectorAll("[data-admin-navigation-target~='link']"))
      let groupHasMatch = false
      links.forEach((link) => {
        const visible = query.length === 0 || link.dataset.search.includes(query)
        link.hidden = !visible
        if (visible) {
          visibleCount += 1
          groupHasMatch = true
        }
      })
      group.hidden = !groupHasMatch
      if (query.length > 0 && groupHasMatch) group.open = true
      if (query.length === 0) group.open = group.dataset.initiallyOpen === "true"
    })

    this.searchStatusTarget.textContent =
      query.length > 0 && visibleCount === 0
        ? "No pages match this search."
        : query.length > 0
          ? `${visibleCount} matching pages`
          : ""
  }
}
