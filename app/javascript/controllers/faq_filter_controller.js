import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["search", "category", "item", "count", "empty", "clear", "toggleAll"]

  connect() {
    this.category = "all"
    this.render()
  }

  setCategory(event) {
    this.category = event.currentTarget.dataset.category
    this.categoryTargets.forEach((button) => {
      const selected = button.dataset.category === this.category
      button.classList.toggle("is-active", selected)
      button.setAttribute("aria-pressed", selected.toString())
    })
    this.render()
  }

  search() {
    this.render()
  }

  clear() {
    this.searchTarget.value = ""
    this.category = "all"
    this.categoryTargets.forEach((button) => {
      const selected = button.dataset.category === "all"
      button.classList.toggle("is-active", selected)
      button.setAttribute("aria-pressed", selected.toString())
    })
    this.render()
    this.searchTarget.focus()
  }

  toggleAll() {
    const visibleItems = this.itemTargets.filter((item) => !item.hidden)
    const shouldExpand = visibleItems.some((item) => !item.open)
    visibleItems.forEach((item) => { item.open = shouldExpand })
    this.toggleAllTarget.textContent = shouldExpand ? "Collapse all" : "Expand all"
  }

  render() {
    const query = this.searchTarget.value.trim().toLocaleLowerCase()
    let visibleCount = 0
    this.itemTargets.forEach((item) => {
      const categoryMatches = this.category === "all" || item.dataset.category === this.category
      const queryMatches = item.dataset.search.includes(query)
      item.hidden = !(categoryMatches && queryMatches)
      if (!item.hidden) visibleCount += 1
    })
    this.countTarget.textContent = `${visibleCount} ${visibleCount === 1 ? "question" : "questions"}`
    this.emptyTarget.hidden = visibleCount > 0
    this.clearTarget.hidden = query.length === 0 && this.category === "all"
    this.toggleAllTarget.disabled = visibleCount === 0
  }
}
