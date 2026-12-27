import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["step", "stepButton", "progress", "progressText", "back", "next", "error", "previewTitle", "previewDescription", "previewDate", "previewMode", "previewTopics", "previewImage", "uploadedImage", "imageNotice", "slug", "notice"]

  connect() {
    this.index = 0
    this.saving = false
    this.pendingSave = false
    this.timer = null
    this.element.addEventListener("media-upload:uploaded", this.mediaUploaded)
    this.update()
  }

  disconnect() {
    window.clearTimeout(this.timer)
    this.element.removeEventListener("media-upload:uploaded", this.mediaUploaded)
  }

  changed = (event) => {
    this.updatePreview(event)
    if (this.readonly) {
      this.showNotice("This event is awaiting review or is already approved; its configuration is read-only.", true)
      return
    }
    this.queueSave()
  }

  next() {
    if (!this.validateCurrentStep()) return
    if (this.index < this.stepTargets.length - 1) {
      this.index += 1
      this.update()
      if (!this.readonly) this.saveDraft()
    }
  }

  back() {
    if (this.index > 0) {
      this.index -= 1
      this.update()
    }
  }

  goTo(event) {
    const nextIndex = Number(event.currentTarget.dataset.stepIndex)
    if (nextIndex <= this.index || (nextIndex === this.index + 1 && this.validateCurrentStep())) {
      this.index = nextIndex
      this.update()
    }
  }

  submit(event) {
    event.preventDefault()
    this.saveDraft()
  }

  async saveDraft(event) {
    event?.preventDefault()
    window.clearTimeout(this.timer)
    return this.save()
  }

  async preview(event) {
    event.preventDefault()
    if (!this.readonly && !await this.save()) return
    if (!this.element.dataset.previewUrl) {
      this.showNotice("Draft saved. Open this draft again to preview the saved public presentation.", false)
      return
    }
    window.location.assign(this.element.dataset.previewUrl)
  }

  async submitForApproval(event) {
    event.preventDefault()
    if (!await this.save()) return
    await this.transition("submit", "Hackathon submitted for approval.")
  }

  async publish(event) {
    event.preventDefault()
    await this.transition("publish", "Hackathon published.")
  }

  async transition(action, successMessage) {
    const url = this.element.dataset[`${action}Url`]
    if (!url) {
      this.showNotice("Save the draft before continuing.", true)
      return
    }

    try {
      const response = await fetch(url, {
        method: "POST",
        headers: this.requestHeaders()
      })
      const result = await this.readResponse(response)
      if (!response.ok) {
        this.showNotice(result.error || (result.errors || []).join(", ") || "The action could not be completed.", true)
        return
      }
      this.showNotice(result.message || successMessage, false)
      if (action === "publish" && result.public_url) {
        window.location.assign(result.public_url)
        return
      }
      this.element.dataset.status = result.status
      window.location.assign(this.element.dataset.recordUrl.replace(/\/$/, "") + "/edit")
    } catch (_error) {
      this.showNotice("The action could not be completed. Check your connection and try again.", true)
    }
  }

  queueSave() {
    window.clearTimeout(this.timer)
    this.showNotice("Unsaved changes…", false)
    this.timer = window.setTimeout(() => this.save(), 900)
  }

  async save() {
    if (this.readonly) return false
    if (this.saving) {
      this.pendingSave = true
      return false
    }

    this.saving = true
    this.showNotice("Saving draft…", false)
    const formData = new FormData(this.element)
    const values = Object.fromEntries(formData.entries())
    const method = this.element.dataset.method || "POST"
    try {
      const response = await fetch(this.element.dataset.recordUrl, {
        method,
        headers: { ...this.requestHeaders(), "Content-Type": "application/json" },
        body: JSON.stringify({ hackathon: values })
      })
      const result = await this.readResponse(response)
      if (!response.ok) {
        this.showNotice((result.errors || [result.error]).filter(Boolean).join(", ") || "Draft could not be saved.", true)
        return false
      }

      this.element.dataset.recordUrl = result.edit_url.replace(/\/edit$/, "")
      this.element.dataset.method = "PATCH"
      this.element.dataset.previewUrl = result.preview_url
      this.element.dataset.submitUrl = `${this.element.dataset.recordUrl}/submit`
      this.element.dataset.publishUrl = `${this.element.dataset.recordUrl}/publish`
      if (this.hasSlugTarget) this.slugTarget.textContent = result.slug
      this.showNotice(`Saved at ${new Intl.DateTimeFormat(undefined, { hour: "numeric", minute: "2-digit" }).format(new Date())}.`, false)
      return true
    } catch (_error) {
      this.showNotice("The draft could not be saved. Check your connection and try again.", true)
      return false
    } finally {
      this.saving = false
      if (this.pendingSave) {
        this.pendingSave = false
        this.queueSave()
      }
    }
  }

  requestHeaders() {
    return {
      "Accept": "application/json",
      "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || ""
    }
  }

  async readResponse(response) {
    const contentType = response.headers.get("content-type") || ""
    return contentType.includes("application/json") ? response.json() : {}
  }

  showNotice(message, isError) {
    this.noticeTarget.textContent = message
    this.noticeTarget.classList.toggle("wd-form-note--error", isError)
  }

  updatePreview(event) {
    const field = event.target
    if (field.name === "title" && this.hasPreviewTitleTarget) {
      this.previewTitleTargets.forEach((target) => { target.textContent = field.value || "Your event title" })
    }
    if (field.name === "short_description" && this.hasPreviewDescriptionTarget) {
      this.previewDescriptionTarget.textContent = field.value || "Your short description will appear here."
    }
    if (field.name === "format" && this.hasPreviewModeTarget) {
      this.previewModeTarget.textContent = { online: "Virtual", hybrid: "Hybrid" }[field.value] || "In person"
    }
    if (["starts_at", "ends_at"].includes(field.name)) this.updatePreviewDate()
    if (field.name === "tags" && this.hasPreviewTopicsTarget) {
      const topics = field.value.split(",").map((topic) => topic.trim()).filter(Boolean)
      this.previewTopicsTarget.replaceChildren(...topics.map((topic) => {
        const tag = document.createElement("span")
        tag.textContent = topic
        return tag
      }))
    }
  }

  mediaUploaded = (event) => {
    const asset = event.detail.asset
    if (asset.purpose === "hackathon_cover") {
      this.previewImageTargets.forEach((image) => {
        image.src = asset.secure_url
        image.hidden = false
      })
      if (this.hasImageNoticeTarget) this.imageNoticeTarget.textContent = "Cover image uploaded and shown in the public event preview."
    }
    this.queueSave()
  }

  updatePreviewDate() {
    const startValue = this.element.querySelector('[name="starts_at"]').value
    const endValue = this.element.querySelector('[name="ends_at"]').value
    const displayDate = (value) => value
      ? new Intl.DateTimeFormat(undefined, { month: "short", day: "numeric", year: "numeric" }).format(new Date(value))
      : ""
    const start = displayDate(startValue)
    const end = displayDate(endValue)
    const date = start && end ? `${start} – ${end}` : start || end || "Dates to be announced"
    this.previewDateTargets.forEach((target) => { target.textContent = date })
  }

  validateCurrentStep() {
    const requiredFields = [...this.stepTargets[this.index].querySelectorAll("[required]")]
    const invalidField = requiredFields.find((field) => !field.checkValidity())
    this.errorTarget.hidden = !invalidField
    if (invalidField) {
      this.errorTarget.textContent = "Complete the required fields in this step before continuing."
      invalidField.reportValidity()
      return false
    }
    return true
  }

  update() {
    this.stepTargets.forEach((step, index) => { step.hidden = index !== this.index })
    this.stepButtonTargets.forEach((button, index) => {
      button.classList.toggle("is-current", index === this.index)
      button.setAttribute("aria-current", index === this.index ? "step" : "false")
    })
    this.progressTarget.style.width = `${((this.index + 1) / this.stepTargets.length) * 100}%`
    this.progressTextTarget.textContent = `Step ${this.index + 1} of ${this.stepTargets.length}`
    this.backTarget.disabled = this.index === 0
    this.nextTarget.textContent = this.index === this.stepTargets.length - 1 ? "Finish review" : "Next step"
    this.errorTarget.hidden = true
  }

  get readonly() {
    return !["draft", "changes_requested"].includes(this.element.dataset.status)
  }
}
