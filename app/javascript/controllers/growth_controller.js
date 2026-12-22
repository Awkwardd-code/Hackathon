import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog"]

  openPro() {
    this.dialogTarget.showModal()
  }

  closePro() {
    this.dialogTarget.close()
  }
}
