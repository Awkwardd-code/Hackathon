import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["search", "topic", "event", "count", "empty", "modeButton", "section", "pastItem", "moreButton", "clear"]

  connect() {
    this.mode = "all"
    this.expandedPast = false
    this.filter()
  }

  selectMode(event) {
    this.mode = event.currentTarget.dataset.mode

    this.modeButtonTargets.forEach((button) => {
      const selected = button === event.currentTarget
      button.classList.toggle("is-active", selected)
      button.setAttribute("aria-pressed", String(selected))
    })

    this.filter()
  }

  filter() {
    const query = this.searchTarget.value.trim().toLocaleLowerCase()
    const topic = this.topicTarget.value.toLocaleLowerCase()
    let matchingCount = 0

    this.eventTargets.forEach((event) => {
      const matchesQuery = event.dataset.search.includes(query)
      const matchesTopic = topic === "all" || event.dataset.topics.split("|").includes(topic)
      const matchesMode = this.mode === "all" ||
        (this.mode === "open" ? event.dataset.status === "open" : event.dataset.mode === this.mode)
      const matches = matchesQuery && matchesTopic && matchesMode

      event.dataset.matchesFilters = String(matches)
      if (matches) matchingCount += 1
      this.updateEventVisibility(event)
    })

    this.sectionTargets.forEach((section) => {
      section.hidden = !section.querySelector('[data-hackathon-filter-target~="event"]:not([hidden])')
    })

    this.countTarget.textContent = matchingCount
    this.emptyTarget.hidden = matchingCount > 0
    this.clearTarget.hidden = this.mode === "all" && topic === "all" && query === ""
    this.moreButtonTarget.hidden = this.expandedPast || this.pastItemTargets.length <= 8 ||
      !this.pastItemTargets.some((item) => item.querySelector('[data-hackathon-filter-target~="event"]')?.dataset.matchesFilters === "true")
  }

  clear() {
    this.searchTarget.value = ""
    this.topicTarget.value = "all"
    this.mode = "all"
    this.modeButtonTargets.forEach((button) => {
      const selected = button.dataset.mode === "all"
      button.classList.toggle("is-active", selected)
      button.setAttribute("aria-pressed", String(selected))
    })
    this.filter()
  }

  showMore() {
    this.expandedPast = true
    this.filter()
  }

  updateEventVisibility(event) {
    const pastItem = event.closest('[data-hackathon-filter-target~="pastItem"]')
    const isCollapsedPastEvent = pastItem && !this.expandedPast && this.pastItemTargets.indexOf(pastItem) >= 8
    event.hidden = event.dataset.matchesFilters !== "true" || Boolean(isCollapsedPastEvent)
  }
}
