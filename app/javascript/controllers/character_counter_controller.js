import { Controller } from "@hotwired/stimulus"

// <div data-controller="character-counter" data-character-counter-max-value="280">
//   <textarea data-character-counter-target="input" data-action="input->character-counter#update"></textarea>
//   <span data-character-counter-target="counter"></span>
// </div>
export default class extends Controller {
  static targets = ["input", "counter"]
  static values = { max: Number }

  connect() { this.update() }

  update() {
    const remaining = this.maxValue - this.inputTarget.value.length
    this.counterTarget.textContent = remaining
    this.counterTarget.classList.toggle("over-limit", remaining < 0)
  }
}
