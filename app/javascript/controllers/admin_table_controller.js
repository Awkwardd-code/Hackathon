import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["row", "search", "statusFilter", "count", "empty", "pageInfo", "previous", "next", "sort"]

  connect() {
    this.page = 1
    this.pageSize = 10
    this.sortKey = null
    this.sortDirection = "asc"
    this.render()
  }

  search() {
    this.page = 1
    this.render()
  }

  filter() {
    this.page = 1
    this.render()
  }

  sort(event) {
    const key = event.currentTarget.dataset.sortKey
    this.sortDirection = this.sortKey === key && this.sortDirection === "asc" ? "desc" : "asc"
    this.sortKey = key
    const columnIndex = this.sortTargets.indexOf(event.currentTarget)
    const rows = this.rowTargets.slice().sort((left, right) => {
      const leftText = left.cells[columnIndex].textContent.trim()
      const rightText = right.cells[columnIndex].textContent.trim()
      const leftDate = Date.parse(leftText)
      const rightDate = Date.parse(rightText)
      const isDateColumn = /date|time|created_at|last_activity/.test(key)
      const comparison =
        isDateColumn && !Number.isNaN(leftDate) && !Number.isNaN(rightDate)
          ? leftDate - rightDate
          : new Intl.Collator(undefined, { numeric: true, sensitivity: "base" }).compare(leftText, rightText)
      return this.sortDirection === "asc" ? comparison : -comparison
    })
    rows.forEach((row) => row.parentElement.append(row))
    this.sortTargets.forEach((button) => {
      button.closest("th").removeAttribute("aria-sort")
    })
    event.currentTarget.closest("th").setAttribute("aria-sort", this.sortDirection === "asc" ? "ascending" : "descending")
    this.page = 1
    this.render()
  }

  previous() {
    this.page = Math.max(1, this.page - 1)
    this.render()
  }

  next() {
    this.page += 1
    this.render()
  }

  render() {
    const query = this.searchTarget.value.trim().toLocaleLowerCase()
    const status = this.hasStatusFilterTarget ? this.statusFilterTarget.value : ""
    const matches = this.rowTargets.filter((row) => {
      const matchesQuery = row.dataset.search.toLocaleLowerCase().includes(query)
      const matchesStatus = status.length === 0 || row.dataset.status === status
      return matchesQuery && matchesStatus
    })
    const totalPages = Math.max(1, Math.ceil(matches.length / this.pageSize))
    this.page = Math.min(this.page, totalPages)
    const firstVisible = (this.page - 1) * this.pageSize
    const visibleRows = new Set(matches.slice(firstVisible, firstVisible + this.pageSize))

    this.rowTargets.forEach((row) => {
      row.hidden = !visibleRows.has(row)
    })
    this.countTarget.textContent = `${matches.length} ${matches.length === 1 ? "record" : "records"}`
    this.emptyTarget.hidden = matches.length > 0
    this.pageInfoTarget.textContent = `Page ${this.page} of ${totalPages}`
    this.previousTarget.disabled = this.page <= 1
    this.nextTarget.disabled = this.page >= totalPages
  }
}
