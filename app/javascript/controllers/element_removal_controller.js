import { Controller } from "@hotwired/stimulus"

// data-controller="element-removal" data-element-removal-delay-value="2000"
export default class extends Controller {
  static values = { delay: { type: Number, default: 0 } }

  connect() {
    if (this.delayValue > 0) {
      this.timeout = setTimeout(() => this.remove(), this.delayValue)
    }
  }

  disconnect() {
    clearTimeout(this.timeout)
  }

  remove() {
    this.element.remove()
  }
}
