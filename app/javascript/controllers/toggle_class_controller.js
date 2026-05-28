import { Controller } from "@hotwired/stimulus"

// data-controller="toggle-class"
// data-toggle-class-toggle-class="is-open"
// data-action="click->toggle-class#toggle"
export default class extends Controller {
  static classes = ["toggle"]
  static targets = ["item"]

  toggle() {
    const targets = this.hasItemTarget ? this.itemTargets : [this.element]
    targets.forEach(item => item.classList.toggle(this.toggleClass))
  }
}
