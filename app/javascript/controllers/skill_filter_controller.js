import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["skill", "search", "count", "empty", "categoryButton", "viewButton", "yourEmpty", "goalDialog", "goalMessage"]

  connect() {
    this.activeCategory = "all"
    this.activeView = "all"
  }

  openGoal() {
    this.goalDialogTarget.showModal()
  }

  closeGoal() {
    this.goalDialogTarget.close()
  }

  selectGoal(event) {
    this.activeCategory = event.currentTarget.dataset.category
    this.activeView = "all"
    this.searchTarget.value = ""
    this.goalMessageTarget.textContent = event.currentTarget.dataset.category === "all"
      ? "All paths are ready to explore. Pick a skill and start with one small project."
      : `Your goal: ${event.currentTarget.dataset.goal}. Related skills are filtered below.`
    this.selectActiveButton(this.categoryButtonTargets, this.activeCategory, "category")
    this.selectActiveButton(this.viewButtonTargets, this.activeView, "view")
    this.closeGoal()
    this.filter()
  }

  selectCategory(event) {
    this.activeCategory = event.currentTarget.dataset.category
    this.activeView = "all"

    this.selectActiveButton(this.categoryButtonTargets, this.activeCategory, "category")
    this.selectActiveButton(this.viewButtonTargets, this.activeView, "view")
    this.filter()
  }

  selectView(event) {
    this.activeView = event.currentTarget.dataset.view
    this.selectActiveButton(this.viewButtonTargets, this.activeView, "view")
    this.filter()
  }

  selectAll() {
    this.activeCategory = "all"
    this.activeView = "all"
    this.searchTarget.value = ""
    this.goalMessageTarget.textContent = "Where are you heading? Pick a goal and the catalogue turns into an order."
    this.selectActiveButton(this.categoryButtonTargets, this.activeCategory, "category")
    this.selectActiveButton(this.viewButtonTargets, this.activeView, "view")
    this.filter()
  }

  filter() {
    const query = this.searchTarget.value.trim().toLocaleLowerCase()
    let visibleCount = 0

    this.skillTargets.forEach((skill) => {
      const matchesQuery = skill.dataset.search.includes(query)
      const matchesCategory = this.activeCategory === "all" || skill.dataset.category === this.activeCategory
      const visible = this.activeView === "all" && matchesQuery && matchesCategory

      skill.hidden = !visible
      if (visible) visibleCount += 1
    })

    this.countTarget.textContent = visibleCount
    this.emptyTarget.hidden = visibleCount > 0 || this.activeView === "yours"
    this.yourEmptyTarget.hidden = this.activeView !== "yours"
  }

  selectActiveButton(buttons, activeValue, datasetKey) {
    buttons.forEach((button) => {
      const selected = button.dataset[datasetKey] === activeValue
      button.classList.toggle("is-active", selected)
      button.setAttribute("aria-pressed", String(selected))
    })
  }
}
