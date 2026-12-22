import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["article", "search", "category", "count", "empty"]

  filter() {
    const query = this.searchTarget.value.trim().toLocaleLowerCase()
    const category = this.categoryTarget.value
    let visibleCount = 0

    this.articleTargets.forEach((article) => {
      const matchesQuery = article.dataset.search.includes(query)
      const matchesCategory = category === "all" || article.dataset.category === category
      const visible = matchesQuery && matchesCategory

      article.hidden = !visible
      if (visible) visibleCount += 1
    })

    this.countTarget.textContent = visibleCount
    this.emptyTarget.hidden = visibleCount > 0
  }
}
