import { Controller } from "@hotwired/stimulus"

// data-controller="autoresize" on a <textarea>
export default class extends Controller {
  connect() {
    this.resize = this.resize.bind(this)
    this.element.addEventListener("input", this.resize)
    requestAnimationFrame(this.resize)
  }

  disconnect() {
    this.element.removeEventListener("input", this.resize)
  }

  resize() {
    this.element.style.height = "auto"
    this.element.style.height = `${this.element.scrollHeight}px`
  }
}
