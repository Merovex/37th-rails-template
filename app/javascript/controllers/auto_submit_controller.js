import { Controller } from "@hotwired/stimulus"

// data-controller="auto-submit" data-auto-submit-delay-value="300"
// On a <form>; submits debounced when any input changes.
export default class extends Controller {
  static values = { delay: { type: Number, default: 300 } }

  connect() {
    this.submit = this.submit.bind(this)
    this.element.addEventListener("input", this.scheduleSubmit)
  }

  disconnect() {
    this.element.removeEventListener("input", this.scheduleSubmit)
    clearTimeout(this.timeout)
  }

  scheduleSubmit = () => {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(this.submit, this.delayValue)
  }

  submit() {
    this.element.requestSubmit()
  }
}
