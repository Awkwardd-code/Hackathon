import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["job", "search", "type", "skill", "sort", "count", "empty"]

  filter() {
    const query = this.searchTarget.value.trim().toLocaleLowerCase()
    const type = this.typeTarget.value
    const skill = this.skillTarget.value
    let visibleCount = 0

    this.jobTargets.forEach((job) => {
      const matchesQuery = job.dataset.search.includes(query)
      const matchesType = type === "all" || job.dataset.type === type
      const matchesSkill = skill === "all" || job.dataset.skills.split("|").includes(skill)
      const visible = matchesQuery && matchesType && matchesSkill

      job.hidden = !visible
      if (visible) visibleCount += 1
    })

    this.countTarget.textContent = visibleCount
    this.emptyTarget.hidden = visibleCount > 0
  }

  sort() {
    const jobs = [...this.jobTargets]

    jobs.sort((left, right) => {
      const leftOrder = Number(left.dataset[this.sortTarget.value])
      const rightOrder = Number(right.dataset[this.sortTarget.value])

      return leftOrder - rightOrder
    })

    jobs.forEach((job) => this.element.querySelector(".careers-grid").append(job))
  }
}
