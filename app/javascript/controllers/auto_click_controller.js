import { Controller } from "@hotwired/stimulus"

// data-controller="auto-click" data-auto-click-delay-value="500"
export default class extends Controller {
  static values = { delay: { type: Number, default: 0 } }

  connect() {
    this.timeout = setTimeout(() => this.element.click(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }
}
