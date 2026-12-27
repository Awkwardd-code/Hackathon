import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["notice", "file", "fileName"]

  validate() {
    if (!this.element.reportValidity()) return
    this.noticeTarget.textContent =
      "The form passed browser validation, but nothing was sent. Form delivery is not configured."
  }

  previewFile() {
    const file = this.fileTarget.files[0]
    this.fileNameTarget.textContent = file
      ? `${file.name} selected locally (${Math.ceil(file.size / 1024)} KB). It has not been uploaded.`
      : "No file selected."
  }
}
