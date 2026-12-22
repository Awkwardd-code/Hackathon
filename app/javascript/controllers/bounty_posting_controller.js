import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "title", "organizer", "kind", "timeRequired", "audience", "prize", "currency",
    "prizeDescription", "prizeHelp", "summary", "preview", "previewTitle",
    "previewMeta", "previewPrize", "previewExtra", "previewSummary", "previewDetails",
    "deadline", "location", "entryUrl", "details"
  ]

  currencyChanged() {
    const inr = this.currencyTarget.value === "INR"
    this.prizeTarget.min = inr ? "85000" : "1000"
    this.prizeTarget.placeholder = inr ? "e.g. 85000" : "e.g. 1000"
    this.prizeHelpTarget.textContent = inr
      ? "For money prizes, enter at least ₹85,000 (about $1,000). Leave blank for a non-cash prize."
      : "For money prizes, enter at least $1,000 (about ₹85,000). Leave blank for a non-cash prize."
  }

  preview(event) {
    event.preventDefault()

    const symbol = this.currencyTarget.value === "INR" ? "₹" : "$"
    const prizeAmount = this.prizeTarget.value
    const prize = prizeAmount ? `${symbol}${Number(prizeAmount).toLocaleString()} · ` : ""

    this.previewTitleTarget.textContent = this.titleTarget.value.trim()
    this.previewMetaTarget.textContent = `${this.organizerTarget.value.trim()} · ${this.kindTarget.value} · ${this.timeRequiredTarget.value} · ${this.audienceTarget.value}`
    this.previewPrizeTarget.textContent = `${prize}${this.prizeDescriptionTarget.value.trim()}`
    const deadline = this.deadlineTarget.value ? `Deadline: ${this.deadlineTarget.value}` : "No deadline entered"
    const entryUrl = this.entryUrlTarget.value.trim()
    this.previewExtraTarget.textContent = `${this.locationTarget.value} · ${deadline}${entryUrl ? ` · Entry: ${entryUrl}` : ""}`
    this.previewSummaryTarget.textContent = this.summaryTarget.value.trim()
    this.previewDetailsTarget.textContent = this.detailsTarget.value.trim()
    this.previewTarget.hidden = false
    this.previewTarget.scrollIntoView({ behavior: "smooth", block: "nearest" })
  }
}
