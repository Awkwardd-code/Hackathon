import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["query", "status", "sort", "item", "previous", "next", "pageLabel"]

  connect() {
    this.page = 1
    this.render()
  }

  apply() {
    this.page = 1
    this.render()
  }

  previous() {
    if (this.page > 1) {
      this.page -= 1
      this.render()
    }
  }

  next() {
    if (this.page < this.pageCount) {
      this.page += 1
      this.render()
    }
  }

  render() {
    const query = this.hasQueryTarget ? this.queryTarget.value.trim().toLocaleLowerCase() : ""
    const status = this.hasStatusTarget ? this.statusTarget.value : ""
    const sort = this.hasSortTarget ? this.sortTarget.value : "newest"
    const matches = this.itemTargets.filter((item) =>
      (item.dataset.search || "").includes(query) && (!status || item.dataset.status === status)
    )
    matches.sort((first, second) => {
      if (sort === "name") return first.dataset.title.localeCompare(second.dataset.title)
      const dateOrder = Number(first.dataset.createdAt || 0) - Number(second.dataset.createdAt || 0)
      return sort === "oldest" ? dateOrder : -dateOrder
    })
    const list = this.element.querySelector(".wd-records")
    if (list) matches.forEach((item) => list.append(item))
    const pageSize = 10
    this.pageCount = Math.max(1, Math.ceil(matches.length / pageSize))
    this.page = Math.min(this.page, this.pageCount)
    const start = (this.page - 1) * pageSize
    const matchIndexes = new Map(matches.map((item, index) => [item, index]))

    this.itemTargets.forEach((item) => {
      const index = matchIndexes.get(item)
      item.hidden = index === undefined || index < start || index >= start + pageSize
    })
    if (this.hasPageLabelTarget) this.pageLabelTarget.textContent = `${matches.length} records · Page ${this.page} of ${this.pageCount}`
    if (this.hasPreviousTarget) this.previousTarget.disabled = this.page <= 1
    if (this.hasNextTarget) this.nextTarget.disabled = this.page >= this.pageCount
  }
}
