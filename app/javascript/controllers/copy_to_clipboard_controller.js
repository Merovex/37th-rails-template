import { Controller } from "@hotwired/stimulus"

// data-controller="copy-to-clipboard"
// data-copy-to-clipboard-content-value="text to copy"
// Optional: data-copy-to-clipboard-confirmation-value="Copied!"
export default class extends Controller {
  static values = { content: String, confirmation: { type: String, default: "Copied" } }
  static targets = ["button"]

  copy() {
    navigator.clipboard.writeText(this.contentValue).then(() => {
      if (this.hasButtonTarget) {
        const original = this.buttonTarget.textContent
        this.buttonTarget.textContent = this.confirmationValue
        setTimeout(() => this.buttonTarget.textContent = original, 1500)
      }
    })
  }
}
