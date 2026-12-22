import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["title", "company", "description", "preview", "previewTitle", "previewCompany", "previewDescription", "aiNotice"]

  preview(event) {
    event.preventDefault()

    this.previewTitleTarget.textContent = this.titleTarget.value.trim()
    this.previewCompanyTarget.textContent = this.companyTarget.value.trim()
    this.previewDescriptionTarget.textContent = this.descriptionTarget.value.trim()
    this.previewTarget.hidden = false
    this.previewTarget.scrollIntoView({ behavior: "smooth", block: "nearest" })
  }

  showAiNotice() {
    this.aiNoticeTarget.hidden = false
  }
}
