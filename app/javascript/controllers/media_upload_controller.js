import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "assetId", "preview", "status"]
  static values = { purpose: String, uploadUrl: String, successMessage: String }

  disconnect() {
    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
  }

  async upload() {
    const files = Array.from(this.inputTarget.files)
    if (files.length === 0) return

    this.assetIdTarget.value = ""
    this.element.querySelectorAll("[data-uploaded-media-id]").forEach((field) => field.remove())
    if (this.hasPreviewTarget && files[0].type.startsWith("image/")) {
      if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
      this.previewUrl = URL.createObjectURL(files[0])
      this.previewTarget.src = this.previewUrl
      this.previewTarget.hidden = false
    }
    this.statusTarget.textContent = files[0].type.startsWith("image/") ? "Uploading image securely..." : "Uploading document securely..."
    this.inputTarget.disabled = true

    try {
      const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
      if (!csrfToken) throw new Error("This page is missing its security token. Reload and try again.")

      for (const [index, file] of files.entries()) {
        const body = new FormData()
        body.append("file", file)
        body.append("purpose", this.purposeValue)

        const response = await fetch(this.uploadUrlValue, {
          method: "POST",
          headers: { "X-CSRF-Token": csrfToken, Accept: "application/json" },
          body,
          credentials: "same-origin"
        })
        const result = await response.json()
        if (!response.ok) throw new Error(result.message || "The file could not be uploaded.")

        if (index === 0) {
          this.assetIdTarget.value = result.id
          if (this.hasPreviewTarget && result.secure_url) {
            this.previewTarget.src = result.secure_url
            this.previewTarget.hidden = false
          }
        } else {
          const field = document.createElement("input")
          field.type = "hidden"
          field.name = this.assetIdTarget.name
          field.value = result.id
          field.dataset.uploadedMediaId = "true"
          this.assetIdTarget.after(field)
        }
        this.dispatch("uploaded", { detail: { asset: result } })
      }
      this.statusTarget.textContent = this.successMessageValue || "Image uploaded. Save the form to apply it."
    } catch (error) {
      this.statusTarget.textContent = error.message || "The file could not be uploaded. Try again."
    } finally {
      this.inputTarget.disabled = false
    }
  }
}
